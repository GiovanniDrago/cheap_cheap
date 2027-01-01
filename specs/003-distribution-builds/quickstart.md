# Quickstart: Validate Dual Distribution Builds

**Feature**: 003-distribution-builds
**Date**: 2027-01-01

This guide validates the two build variants, release assets, F-Droid metadata, and the offline APK behavior. It also records the manual checks that remain before a draft F-Droid merge request can be opened.

## Prerequisites

- Flutter `3.41.6` (pinned in workflows and `.flutter` submodule), Dart SDK `^3.10.7`.
- Android SDK and Java 17 for local Android builds; CI handles this on GitHub Actions.
- Optional F-Droid tooling: `fdroidserver` (including `androguard`) in a virtual environment for `scripts/validate_fdroid_metadata.py`, and a clone of `fdroiddata` for `fdroid readmeta/rewritemeta/lint`.
- For full F-Droid build validation: Docker with the F-Droid buildserver image, or a branch pushed to the public `fdroiddata` fork pipeline.
- A physical Android device (API 30+) for the offline APK test.

## Automated validation (local or GitHub Actions)

```bash
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

Expected:
- `flutter analyze` reports no issues.
- All tests pass, including `test/services/update_service_test.dart`, `test/state/app_state_cloud_sync_test.dart`, `test/state/app_state_config_startup_test.dart`, `test/ui/screens/settings_screen_test.dart`, and widget tests.

GitHub Actions workflow equivalents:
- `Flutter Check` (`.github/workflows/flutter-check.yml`): analyze/tests plus `verify-variants` builds arm64 for both flavors and asserts offline APK has no `INTERNET`/`ACCESS_NETWORK_STATE` while GitHub APK has `INTERNET`.
- `F-Droid Metadata Check` (`.github/workflows/fdroid-check.yml`): runs `fdroid readmeta`, canonical `fdroid rewritemeta` diff, `fdroid lint -f`, and `scripts/validate_fdroid_metadata.py` with asset downloads.

### Build variants locally

```bash
# GitHub cloud build (arm64 example)
flutter build apk --release --flavor github --target lib/main.dart \
  --split-per-abi --target-platform android-arm64

# F-Droid offline build (arm64 example)
flutter build apk --release --flavor fdroid --target lib/main_fdroid.dart \
  --split-per-abi --target-platform android-arm64
```

Expected outputs:
- `build/app/outputs/flutter-apk/app-arm64-v8a-github-release.apk`
- `build/app/outputs/flutter-apk/app-arm64-v8a-fdroid-release.apk`

Inspect merged permissions with Android build tools:

```bash
aapt2 dump permissions build/app/outputs/flutter-apk/app-arm64-v8a-github-release.apk
aapt2 dump permissions build/app/outputs/flutter-apk/app-arm64-v8a-fdroid-release.apk
```

Expected: GitHub APK contains `android.permission.INTERNET`; F-Droid APK contains neither `android.permission.INTERNET` nor `android.permission.ACCESS_NETWORK_STATE`.

## F-Droid metadata validation

From the app repository root, using a Python environment with `fdroidserver`/`androguard`:

```bash
python3 scripts/validate_fdroid_metadata.py \
  --metadata fdroid/metadata/com.takasu.cheapcheap.yml \
  --repo-root .
```

Expected: tag/commit, Fastlane metadata, all three offline APK downloads, package IDs, version codes, signing certificate, URLs, and absence of `INTERNET` permission are validated. Use `--skip-download` only for a fast offline syntax check before release assets exist.

Static checks inside a fresh `fdroiddata` clone (metadata only, no MR required):

```bash
cd /path/to/fdroiddata
mkdir -p metadata
cp /path/to/cheap_cheap/fdroid/metadata/com.takasu.cheapcheap.yml metadata/
fdroid readmeta
fdroid rewritemeta com.takasu.cheapcheap
git diff --exit-code metadata/com.takasu.cheapcheap.yml
fdroid lint -f com.takasu.cheapcheap
```

Expected: no errors and no `rewritemeta` diff. `serverwebroot=/tmp fdroid checkupdates --allow-dirty com.takasu.cheapcheap` should confirm the latest tagged version/version codes and leave the metadata unchanged (locally validated with fdroidserver 2.4.6; `rsync` must be available for status output). Confirm the same in the fork pipeline/F-Droid environment; the repository validator independently checks tag/version/commit consistency.

### Full F-Droid build and reproducibility (pending environment)

With Docker and the F-Droid buildserver image (or in the public fork pipeline):

```bash
git clone --depth=1 https://gitlab.com/fdroid/fdroidserver ~/fdroidserver
sudo docker run --rm -itu vagrant --entrypoint /bin/bash \
  -v "$PWD":/build:z \
  -v ~/fdroidserver:/home/vagrant/fdroidserver:Z \
  registry.gitlab.com/fdroid/fdroidserver:buildserver
```

Inside the container:

```bash
. /etc/profile
export PATH="$HOME/fdroidserver:$PATH" PYTHONPATH="$HOME/fdroidserver"
export JAVA_HOME=$(java -XshowSettings:properties -version 2>&1 > /dev/null \
  | grep 'java.home' | awk -F'=' '{print $2}' | tr -d ' ')
cd /build
fdroid readmeta
fdroid rewritemeta com.takasu.cheapcheap
fdroid lint -f com.takasu.cheapcheap
fdroid build -t -l com.takasu.cheapcheap
```

Verify that the recipe builds all ABI blocks in `/home/vagrant/build/com.takasu.cheapcheap`, scanner accepts the source with the configured `scanignore`/`scandelete`, and the rebuilt unsigned content matches the developer-signed offline release assets (`binary:` comparison). If reproducibility cannot be achieved, remove `binary:` and `AllowedAPKSigningKeys` from the metadata, document the reason, and accept F-Droid signing with its own key.

Do not open a draft MR until all gates below are complete and the user explicitly approves.

## Release asset check (GitHub)

For a published `vX.Y.Z` tag:

```bash
gh release view vX.Y.Z --json assets --jq '.assets[].name'
```

Expected six assets:

- `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk`, `app-x86_64-release.apk`
- `cheapcheap-offline-armeabi-v7a-release.apk`, `cheapcheap-offline-arm64-v8a-release.apk`, `cheapcheap-offline-x86_64-release.apk`

The offline APK is suitable for direct device testing. It uses the same package ID and signing key as the cloud GitHub APK, so installing it replaces the cloud variant; local data is retained but Account/Cloud Sync is removed. Export CSV first if cloud data must be migrated.

## Manual device validation — F-Droid offline variant

1. Install the offline APK matching the device ABI (normally `cheapcheap-offline-arm64-v8a-release.apk` from the latest GitHub release).
2. Put the device in airplane mode and launch the app. Confirm it starts and all core features work: add/edit/delete expenses and income, budgets, categories, statistics, profile/quests, reminders/notifications, widgets, CSV export/import.
3. Open Settings. Confirm there is no Account/Cloud Sync entry.
4. Check Android app info/permissions. Confirm neither `INTERNET` nor `ACCESS_NETWORK_STATE` is listed.
5. Tap Check for updates. Confirm an external browser opens `https://f-droid.org/packages/com.takasu.cheapcheap/` and the app does not perform an in-app network request.
6. Add/configure widgets and confirm widget configuration continues to work offline.
7. Confirm the Settings version/versionCode matches the installed release.
8. Record pass/fail and device/Android version in `specs/003-distribution-builds/tasks.md` (manual validation task).

## Pre-MR gate

- [ ] `flutter analyze` and `flutter test` pass on the release commit.
- [ ] `Flutter Check` and `F-Droid Metadata Check` are green on `main`.
- [ ] F-Droid static checks and repository validator pass with downloaded assets.
- [ ] Full buildserver/fork pipeline build and reproducibility result recorded (or documented fallback).
- [ ] `fdroid checkupdates` confirmed in F-Droid environment/pipeline.
- [x] Physical-device offline validation recorded as passing (user-reported on 2027-01-01; device/Android version details not recorded).
- [ ] Fork branch created from current upstream `fdroid/fdroiddata:master`, only `metadata/com.takasu.cheapcheap.yml` changed, fork public/branch unprotected.
- [ ] Draft MR body filled with evidence; **do not open it without explicit user approval**.

## References

- Requirements: [spec.md](./spec.md)
- Plan: [plan.md](./plan.md)
- Research/decisions: [research.md](./research.md)
- Data/build model: [data-model.md](./data-model.md)
- Build contract: [contracts/distribution-build-contract.md](./contracts/distribution-build-contract.md)
- F-Droid metadata copy: `fdroid/metadata/com.takasu.cheapcheap.yml`
- Validator: `scripts/validate_fdroid_metadata.py`
- Workflows: `.github/workflows/flutter-check.yml`, `.github/workflows/fdroid-check.yml`, `.github/workflows/android-release-build.yml`
