# Implementation Plan: Dual Distribution Builds (GitHub Cloud and F-Droid Offline)

**Branch**: `003-distribution-builds` | **Date**: 2027-01-01 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/003-distribution-builds/spec.md`

## Summary

Split the single Android app into two build variants from the same tagged source:

- **github**: initializes Supabase, exposes optional Account/Cloud Sync, checks GitHub releases for updates, and keeps the existing cloud behavior.
- **fdroid**: uses a separate Dart entry point that never imports or initializes Supabase, hides Account/Cloud Sync, removes `INTERNET` and `ACCESS_NETWORK_STATE` from the merged manifest, and opens the F-Droid package listing from the manual update action.

The core app depends on a `CloudSyncService` interface instead of the concrete Supabase implementation. Update checks use variant-specific `UpdateService` implementations. Android product flavors select the Dart target and manifest overlay. The release workflow builds both flavors for all three ABIs, publishes cloud APKs under the existing names and offline APKs under distinct names, and a validator plus CI check the F-Droid metadata, assets, signing certificate, and offline permissions. F-Droid metadata points to the developer-signed offline assets for reproducible builds and removes `NonFreeNet`/`TetheredNet`.

## Technical Context

**Language/Version**: Dart stable (`sdk: ^3.10.7`), Flutter `3.41.6` (pinned in workflow and `.flutter` submodule), Kotlin `2.2.20`, Android Gradle Plugin `8.11.1`, Java 17

**Primary Dependencies**: existing Flutter app stack plus `supabase_flutter` in the GitHub-only cloud service, `http` for the GitHub update service, `package_info_plus`/`url_launcher` for update/version UI, `shared_preferences`, `home_widget`, and existing notification/widget plugins

**Storage**: unchanged local `SharedPreferences` data and existing widget storage. No new persisted user data. Cloud data remains in the existing hosted Supabase backend only for the GitHub variant; no backend configuration is exposed to users.

**Testing**: `flutter analyze`, `flutter test` (unit/widget tests for cloud abstraction, update channels, offline settings behavior, widget configuration entry points), GitHub Actions variant build/permission check, F-Droid metadata validator with downloaded APK inspection, `fdroid readmeta`/`rewritemeta`/`lint -f`, and manual device/buildserver checks listed in [quickstart.md](./quickstart.md)

**Target Platform**: Android API 30+ phones; three ABI splits (`armeabi-v7a`, `arm64-v8a`, `x86_64`) for both variants

**Project Type**: mobile-app (single Flutter project with Android flavors and CI/metadata tooling)

**Performance Goals**: offline local app behavior unchanged; no cloud initialization in the offline variant; no in-app network calls in the offline update action; build/release automation deterministic

**Constraints**: 
- Two variants from one source tag; same package ID and signing identity.
- F-Droid variant has no network permissions, no cloud UI, and no cloud endpoint strings.
- GitHub variant preserves existing Supabase and GitHub update behavior.
- No configurable Supabase backend, no public database repository changes, and no service-role secrets.
- F-Droid recipe must build `--flavor fdroid --target lib/main_fdroid.dart`, match the release asset path `/home/vagrant/build/com.takasu.cheapcheap`, and keep reproducible-build fields accurate.
- All repository content and user-facing strings follow the English/ARB policy.
- No GitLab `fdroiddata` merge request is opened without explicit user instruction.

**Scale/Scope**: 2 product flavors, 2 Dart entry points (each exposing `main` and `configureMain`), 1 cloud service interface, 2 update strategies, 2 Android manifest overlays/merged permission profiles, 1 release workflow producing 6 APK assets, 1 metadata validator and 2 CI workflows, Fastlane metadata updates, and Spec Kit/README documentation.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|---|---|---|
| I. Offline-First, Cloud as an Extension | F-Droid variant is fully offline; GitHub variant keeps cloud optional/additive; local data path unchanged; no network required for core features | PASS |
| II. Monthly View as the Primary Path | No change to home/monthly flows; Account section hidden only in offline variant; no visual noise added | PASS |
| III. Derived and Consistent Statistics | No financial calculation changes; snapshot/finance tests unchanged; offline variant uses same local domain layer | PASS |
| IV. Privacy and Security of Financial Data | Publishable Supabase key remains public by design; no secret/service-role key added; database repo stays private; offline APK contains no cloud endpoint/config strings; no new logging of financial data | PASS |
| V. Controlled Updates and Traceable Releases | Updated constitution principle: GitHub variant checks GitHub releases over HTTPS; F-Droid variant performs no in-app network update check and opens the F-Droid listing externally; releases remain tagged/signed with release notes | PASS (after constitution clarification) |
| VI. English as the Working Language | All code/docs/metadata/commit content in English; no new user-facing hardcoded strings; existing ARB English/Italian parity preserved | PASS |
| Technical constraints | No new proprietary dependency; Flutter/Android flavors are standard; persisted formats unchanged; analyze/tests and offline checks required | PASS |
| Development workflow / Definition of Done | Retroactive Spec Kit artifacts added; tests cover cloud/offline behavior; empty/error/offline state behavior preserved; manual device and buildserver checks explicitly tracked | PASS with pending manual validation |

No unresolved violations. Complexity Tracking is empty.

**Post-design re-evaluation**: Still PASS. The design isolates cloud code behind an interface, keeps the offline variant free of network permissions and cloud UI, makes release artifacts and F-Droid metadata deterministic, and records remaining buildserver/device/MR checks as explicit pending tasks.

## Project Structure

### Documentation (this feature)

```text
specs/003-distribution-builds/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── checklists/
│   └── requirements.md
├── contracts/
│   └── distribution-build-contract.md
└── tasks.md
```

### Source Code (repository root)

```text
lib/
├── bootstrap.dart                 # Shared app startup for both entry points
├── config.dart                    # Non-cloud app constants/storage keys
├── main.dart                      # GitHub entry point: Supabase + GitHub updates
├── main_fdroid.dart               # F-Droid entry point: no Supabase, F-Droid updates
├── cloud/
│   └── cloud_config.dart          # Cloud-only URL/key/redirect/app key
├── services/
│   ├── cloud_sync_service.dart    # Abstract cloud sync interface
│   ├── supabase_service.dart      # Supabase implementation (GitHub only)
│   ├── update_service.dart         # Update strategy interface/no-op
│   ├── github_update_service.dart  # GitHub release checks/cloud asset selector
│   ├── fdroid_update_service.dart  # External F-Droid listing opener
│   ├── widget_bridge.dart
│   └── widget_sync_service.dart
├── state/app_state.dart           # Depends on CloudSyncService? and cloudEnabled
└── ui/
    ├── account_screen.dart
    └── settings_screen.dart       # Hides Account section when cloud unavailable

android/app/
├── build.gradle.kts               # github/fdroid product flavors
└── src/
    ├── main/AndroidManifest.xml
    └── fdroid/AndroidManifest.xml # Removes INTERNET/ACCESS_NETWORK_STATE

.github/workflows/
├── android-release-build.yml      # Builds/signs/publishes cloud + offline assets
├── android-test-build.yml         # Test builds use github flavor
├── flutter-check.yml              # analyze/test + both variant builds/permissions
└── fdroid-check.yml               # fdroidserver static checks + metadata validator

fdroid/metadata/com.takasu.cheapcheap.yml
scripts/validate_fdroid_metadata.py
fastlane/metadata/android/en-US/
test/
```

**Structure Decision**: Single Flutter project with Android product flavors and separate Dart composition roots. No separate repository or cloud backend configuration is required.

## Design Decisions

1. **Two flavors, two entry points**: `github` uses `lib/main.dart`; `fdroid` uses `lib/main_fdroid.dart`. Both expose `main()` and `configureMain()` because `WidgetConfigurationActivity` resolves the configuration entry point by name.
2. **Cloud interface boundary**: `AppState` depends on `CloudSyncService?`; `SupabaseService` is the only implementation importing `supabase_flutter` and `CloudConfig`. Moving cloud constants to `lib/cloud/cloud_config.dart` prevents them from appearing in the offline APK.
3. **Variant-specific update strategies**: `GithubUpdateService` selects only cloud release assets (`app-<abi>-release.apk`), ignoring offline assets; `FdroidUpdateService` opens `https://f-droid.org/packages/com.takasu.cheapcheap/` via external browser and makes no in-app HTTP request.
4. **Offline manifest overlay**: `android/app/src/fdroid/AndroidManifest.xml` removes `INTERNET` and `ACCESS_NETWORK_STATE` with `tools:node="remove"`; permissions are verified in CI and by the metadata validator.
5. **Same identity**: Both variants retain `applicationId` `com.takasu.cheapcheap` and release signing key; users switching variants must reinstall/export data as documented, and the offline variant is a replacement build.
6. **Release workflow**: Builds both flavors in the reproducible workspace `/home/vagrant/build/com.takasu.cheapcheap`, preserving `/home/vagrant/build/...` paths for F-Droid reproducibility. Cloud assets keep existing names `app-<abi>-release.apk`; offline assets use `cheapcheap-offline-<abi>-release.apk`.
7. **F-Droid metadata**: Uses three ABI blocks, `--flavor fdroid --target lib/main_fdroid.dart`, `submodules: true`, canonical `rewritemeta` layout, `binary:` URLs pointing to offline release assets, `AllowedAPKSigningKeys` matching the release certificate, and no `NonFreeNet`/`TetheredNet`.
8. **Validation**: Repository validator checks metadata fields, tag/commit, Fastlane presence/descriptions/screenshots/changelogs, asset URLs, APK package/version/signature, and absence of `INTERNET` in offline APKs. GitHub Actions runs both metadata and variant-build permissions checks.
9. **No backend configurability**: Hosted Supabase stays private to the GitHub build; the existing `application-database` repository remains private and unchanged. The publishable key is documented as public-by-design, protected by RLS.
10. **Submission gate**: All automated gates and documented manual/buildserver checks must be complete before a draft F-Droid merge request is opened; the MR itself is outside this feature until explicit user approval.
