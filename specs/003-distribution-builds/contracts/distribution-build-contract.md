# Contract: Distribution Builds, Releases, and F-Droid Validation

**Feature**: 003-distribution-builds
**Date**: 2027-01-01

This contract defines the invariants that CI, release workflows, the F-Droid metadata validator, and maintainers must preserve.

## 1. Build commands and entry points

GitHub cloud variant:

```text
flutter build apk --release --flavor github --target lib/main.dart \
  --split-per-abi --build-name <version> --build-number <baseCode>
```

F-Droid offline variant:

```text
flutter build apk --release --flavor fdroid --target lib/main_fdroid.dart \
  --split-per-abi --target-platform="<android-arm|android-arm64|android-x64>" \
  --build-name <version> --build-number <baseCode>
```

- Both `lib/main.dart` and `lib/main_fdroid.dart` MUST expose `main()` and `configureMain()`.
- `github` variant MUST initialize Supabase from `lib/cloud/cloud_config.dart`; `fdroid` variant MUST NOT import or initialize Supabase.
- `flutter analyze` MUST report zero issues and `flutter test` MUST pass.

## 2. Manifest permission contract

| Permission | GitHub APK | F-Droid APK |
|---|---|---|
| `android.permission.INTERNET` | required | forbidden |
| `android.permission.ACCESS_NETWORK_STATE` | present via merged manifests | forbidden |
| Notification/alarm/widget permissions | allowed | allowed |

`android/app/src/fdroid/AndroidManifest.xml` removes `INTERNET` and `ACCESS_NETWORK_STATE` with `tools:node="remove"`.

## 3. Update service contract

- GitHub variant: manual/automatic check uses GitHub API `releases/latest`, selects only `app-<abi>-release.apk` cloud assets, never selects `cheapcheap-offline-*` assets, and never installs automatically.
- F-Droid variant: update action opens `https://f-droid.org/packages/com.takasu.cheapcheap/` externally; no in-app HTTP request, no GitHub API import in its implementation.

## 4. Release contract

A `v<version>` tag triggers `.github/workflows/android-release-build.yml` and MUST publish six assets:

```text
app-armeabi-v7a-release.apk
app-arm64-v8a-release.apk
app-x86_64-release.apk
cheapcheap-offline-armeabi-v7a-release.apk
cheapcheap-offline-arm64-v8a-release.apk
cheapcheap-offline-x86_64-release.apk
```

- Build workspace path MUST be `/home/vagrant/build/com.takasu.cheapcheap`.
- `SOURCE_DATE_EPOCH` MUST be the tag commit timestamp.
- Cloud and offline APKs MUST use the release signing identity, package `com.takasu.cheapcheap`, versionName from the tag, and ABI versionCode `baseCode * 10 + {1,2,3}`.
- Offline APKs MUST pass the permission checks and contain no hosted Supabase endpoint/key/redirect strings.

## 5. F-Droid metadata contract

`fdroid/metadata/com.takasu.cheapcheap.yml` MUST:

- contain three ABI build blocks using the release tag commit hash (40 lowercase hex);
- use `submodules: true`, `--flavor fdroid`, `--target lib/main_fdroid.dart`, and target-platform flags matching each ABI;
- set `output:` to `build/app/outputs/flutter-apk/app-<abi>-fdroid-release.apk`;
- set `binary:` to `https://github.com/GiovanniDrago/cheap_cheap/releases/download/v%v/cheapcheap-offline-<abi>-release.apk`;
- set `AllowedAPKSigningKeys` to the release certificate SHA-256 when reproducible publication is intended;
- omit `NonFreeNet` and `TetheredNet`;
- use `rm` for unused platforms, `prebuild` with `SOURCE_DATE_EPOCH`, `PUB_CACHE`, `.flutter/bin/flutter config --no-analytics`, `pub get --enforce-lockfile`, `scanignore: .flutter/bin/cache`, and `scandelete: .flutter, .pub-cache`;
- keep `rewritemeta` canonical formatting and pass `fdroid lint -f`.

If reproducibility against the offline release asset cannot be achieved, remove `binary:` and `AllowedAPKSigningKeys` and document the fallback to F-Droid signing before submission.

## 6. Validator and CI contract

`python3 scripts/validate_fdroid_metadata.py --metadata fdroid/metadata/com.takasu.cheapcheap.yml --repo-root .` MUST verify:

- required fields, categories, anti-features absent, 3 ABI blocks, `VercodeOperation` length and current version code;
- tag exists on GitHub and points to the metadata commit;
- Fastlane title, short/full descriptions, icon, phone screenshots, and current changelog;
- offline asset URLs download successfully, APK package/versionCode signing certificate match, and offline APK has no `INTERNET` permission.

GitHub workflows MUST run:

- `Flutter Check`: `flutter analyze`, `flutter test`, build both arm64 variants, verify offline APK has neither `INTERNET` nor `ACCESS_NETWORK_STATE`, and cloud APK has `INTERNET`.
- `F-Droid Metadata Check`: `fdroid readmeta`, `fdroid rewritemeta` no diff, `fdroid lint -f`, and the repository validator with asset downloads.

## 7. Submission gate

Do not open a GitLab `fdroiddata` merge request until:

1. automated tests, both variant builds, metadata checks, and validator pass;
2. a full `fdroid build` on a buildserver or fdroiddata fork pipeline validates the recipe and reproducibility (or documented fallback);
3. `fdroid checkupdates` confirms the release version in the F-Droid environment;
4. physical-device offline validation is recorded in `specs/003-distribution-builds/quickstart.md`/`tasks.md`;
5. the user explicitly approves opening the draft MR.

Only `metadata/com.takasu.cheapcheap.yml` belongs in the eventual fdroiddata MR; the fork branch must start from current upstream `fdroid/fdroiddata:master`.
