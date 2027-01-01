# Phase 1 Data Model: Distribution Variants and Build Artifacts

**Feature**: 003-distribution-builds
**Date**: 2027-01-01

This feature does not change persisted user data or financial models. It defines the build/configuration model for distribution variants, optional cloud services, update strategies, and F-Droid metadata.

## Distribution variant

| Field | `github` | `fdroid` |
|---|---|---|
| Android flavor | `github` | `fdroid` |
| Dart entry point | `lib/main.dart` | `lib/main_fdroid.dart` |
| Flutter build command | `flutter build apk --release --flavor github --target lib/main.dart ...` | `flutter build apk --release --flavor fdroid --target lib/main_fdroid.dart ...` |
| Package ID / namespace | `com.takasu.cheapcheap` | `com.takasu.cheapcheap` |
| Cloud service | `SupabaseService` initialized | none (`null`) |
| Cloud config | `lib/cloud/cloud_config.dart` | not referenced |
| Account/Cloud Sync UI | visible | hidden |
| Update strategy | `GithubUpdateService` | `FdroidUpdateService` |
| `INTERNET` permission | present | removed |
| `ACCESS_NETWORK_STATE` permission | present (via merged plugin manifest) | removed |
| Release asset names | `app-<abi>-release.apk` | `cheapcheap-offline-<abi>-release.apk` |
| Signing identity | release key `c7491a8f...` | release key `c7491a8f...` |

## Build variant contract

- **Versioning**: `pubspec.yaml` version `<major>.<minor>.<patch>+<baseCode>` where `baseCode = major*10000 + minor*100 + patch`; Gradle overrides ABI codes as `baseCode * 10 + ABI` (`armeabi-v7a=1`, `arm64-v8a=2`, `x86_64=3`).
- **Targets**: both variants compile for `android-arm`, `android-arm64`, and `android-x64`.
- **Widget configuration**: both entry points export `main()` and `configureMain()`; `configureMain` runs local widget configuration without cloud initialization.
- **Offline variant invariants**: no Supabase import in entry point, no cloud config strings in APK, no `INTERNET` or `ACCESS_NETWORK_STATE` permission, no in-app HTTP in update path.
- **Cloud variant invariants**: Supabase initialization remains before `runCheapCheapApp`, Account/Cloud Sync visible, GitHub cloud asset selection excludes offline assets, `INTERNET` retained.

## Service interfaces

### CloudSyncService

Operations used by `AppState`/`AccountScreen`:

- `isSignedIn`, `currentUserEmail`
- `signUp`, `signIn`, `signOut`
- `getApplicationId`, `registerAppLink`
- `hasCloudData`, `pushPreferences`, `pullPreferences`, `pushAppData`, `pullAppData`

`SupabaseService` is the only implementation importing `supabase_flutter` and `CloudConfig`; `AppState.create` accepts an optional `CloudSyncService? cloudService`; `cloudEnabled` is true only when a service is present.

### UpdateService

- `currentVersion` returns the installed version string.
- `check(context, silent)` performs the variant-specific action:
  - GitHub: release API check, cloud asset selection, update dialog/snackbar.
  - F-Droid: external F-Droid listing open; no HTTP client/import in the implementation.

## F-Droid metadata mapping

| Build element | Value |
|---|---|
| Metadata path | `fdroid/metadata/com.takasu.cheapcheap.yml` |
| Package | `com.takasu.cheapcheap` |
| ABI blocks | 3: `2050x1` armeabi-v7a, `2050x2` arm64-v8a, `2050x3` x86_64 (for version `2.5.x`) |
| Source commit | 40-character tag commit |
| Submodule | `.flutter` Flutter `3.41.6` pinned gitlink |
| Output | `build/app/outputs/flutter-apk/app-<abi>-fdroid-release.apk` |
| Binary | `https://github.com/GiovanniDrago/cheap_cheap/releases/download/v%v/cheapcheap-offline-<abi>-release.apk` |
| Signing fingerprint | `AllowedAPKSigningKeys` lowercase SHA-256 certificate |
| Anti-features | none (`NonFreeNet`/`TetheredNet` rejected by validator) |
| Reproducible build | `SOURCE_DATE_EPOCH` from tag commit; workspace `/home/vagrant/build/com.takasu.cheapcheap` |

## Release asset matrix

For each supported ABI (`armeabi-v7a`, `arm64-v8a`, `x86_64`):

- Cloud: `app-<abi>-release.apk`
- Offline/F-Droid: `cheapcheap-offline-<abi>-release.apk`

Each asset has exactly one signing certificate; package ID and versionName match `pubspec.yaml`/tag; versionCode matches ABI mapping.

## Validation states

| Check | Owner | Evidence |
|---|---|---|
| Analyze/tests | CI/local | `flutter analyze`, `flutter test` |
| Variant build and permission split | GitHub `Flutter Check` | both arm64 APK builds, manifest permission check |
| Release assets and metadata | GitHub `F-Droid Metadata Check` + local validator | `fdroid readmeta/rewritemeta/lint`, `validate_fdroid_metadata.py` with downloads |
| Full F-Droid build/reproducibility | Buildserver/fork pipeline | pending manual/CI evidence |
| Physical-device offline test | User/maintainer | quickstart checklist results |
| Draft F-Droid MR | Maintainer after explicit approval | not opened |
