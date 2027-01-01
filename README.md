# CheapCheap

CheapCheap is a gamified personal finance tracker built with Flutter. It helps you log expenses and income, review monthly spending patterns, manage categories, and stay engaged with lightweight RPG-style profile stats and quests.

## Features

- Monthly navigation for browsing past and future budgets from a single timeline
- Expense and income tracking with category, icon, note, and date metadata
- Recurring entries for daily, monthly, and yearly cash flows
- Split payments/installments with generated allocations across future weeks or months
- Refund support so reimbursed purchases do not distort active stats
- Monthly statistics with separate income and expense totals for each month
- Current expense statistics with category breakdowns shown in a donut chart
- Category management with default and custom categories plus cloning support
- CSV import/export for backup and migration workflows
- Reminder scheduling with local notifications for recurring finance habits
- Profile progression with quests, experience points, and stat changes tied to spending
- Android home-screen widgets for the current month's balance and configurable budgets (percentage bar or fuel-gauge representation with over-budget alerts), with independent multiple budget widgets and offline updates
- App personalization through theme, theme mode, language, and currency settings

## Running the App

```bash
flutter pub get
# GitHub cloud build
flutter run --flavor github --target lib/main.dart
# Offline F-Droid build
flutter run --flavor fdroid --target lib/main_fdroid.dart
```

## Distribution builds

CheapCheap ships two Android variants from the same source tag:

- **GitHub (`github` flavor)**: includes optional Supabase cloud sync and checks for updates on GitHub. Build with `--flavor github --target lib/main.dart`.
- **F-Droid (`fdroid` flavor)**: works fully offline, includes no cloud/account UI, removes network permissions, and opens the F-Droid listing for updates. Build with `--flavor fdroid --target lib/main_fdroid.dart`.

## Releasing Android APKs

```bash
./scripts/tag-release.sh vX.Y.Z
```

That command updates `pubspec.yaml`, pushes the version bump commit, creates an annotated tag, and pushes the tag. GitHub Actions then builds and publishes signed cloud APKs (`app-<abi>-release.apk`) and offline F-Droid APKs (`cheapcheap-offline-<abi>-release.apk`) for that tag.

The release workflow expects these GitHub secrets:

- `KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_PASSWORD`
- `KEY_ALIAS`

## F-Droid metadata and validation

The F-Droid metadata copy lives at `fdroid/metadata/com.takasu.cheapcheap.yml`. It targets the offline `fdroid` flavor and the developer-signed `cheapcheap-offline-<abi>-release.apk` assets; no `NonFreeNet` or `TetheredNet` anti-feature is declared.

The F-Droid offline APK requests neither `INTERNET` nor `ACCESS_NETWORK_STATE` and exposes no Account/Cloud Sync UI. The GitHub cloud APK keeps Supabase cloud sync and GitHub release update checks. Both variants use the same package ID and signing key, so installing one variant replaces the other.

Validation layers:

- `Flutter Check` GitHub workflow runs `flutter analyze`, `flutter test`, builds arm64 for both flavors, and verifies the offline APK has no network permissions while the cloud APK has `INTERNET`.
- `F-Droid Metadata Check` GitHub workflow runs `fdroid readmeta`, canonical `fdroid rewritemeta`, `fdroid lint -f`, and `scripts/validate_fdroid_metadata.py` with asset downloads.
- Local metadata/asset validator (requires Python with `fdroidserver`/`androguard`):

```bash
# Full validation (downloads and inspects the release APK assets)
python3 scripts/validate_fdroid_metadata.py \
  --metadata fdroid/metadata/com.takasu.cheapcheap.yml \
  --repo-root .

# Syntax/tag/fastlane-only check before release assets exist (optional)
python3 scripts/validate_fdroid_metadata.py \
  --metadata fdroid/metadata/com.takasu.cheapcheap.yml \
  --repo-root . --skip-download
```

- Full F-Droid recipe validation and reproducible-build comparison require the F-Droid buildserver or a `fdroiddata` fork pipeline; `fdroid build -t -l com.takasu.cheapcheap` is not run by the GitHub workflows.
- For future metadata updates, copy only `metadata/com.takasu.cheapcheap.yml` into a fresh branch of `fdroiddata` from current upstream `master`, verify the fork pipeline, and record the validation in `specs/003-distribution-builds/quickstart.md` and `specs/003-distribution-builds/tasks.md`. The current F-Droid submission is tracked in https://gitlab.com/fdroid/fdroiddata/-/merge_requests/65435.

See `specs/003-distribution-builds/` for the complete specification, design decisions, build contract, and validation quickstart.
