---
description: "Task list for dual distribution builds (GitHub cloud and F-Droid offline)"
---

# Tasks: Dual Distribution Builds

**Input**: Design documents from `/specs/003-distribution-builds/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/distribution-build-contract.md, quickstart.md

**Tests**: Included for sync abstraction, update strategy, offline/cloud settings, and build/permission checks per the specification and constitution.

**Organization**: Tasks are grouped by user story. Implementation tasks are complete; pre-MR validation tasks that require a device, F-Droid buildserver, fork pipeline, or explicit user approval remain open.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story (US1–US4)
- Every task lists the exact file path(s) it touches

## Path Conventions

Single Flutter project: Dart under `lib/`, tests under `test/`, Android under `android/app/`, Flutter workflows under `.github/workflows/`, F-Droid metadata under `fdroid/metadata/`, validation scripts under `scripts/`, feature docs under `specs/003-distribution-builds/`.

---

## Phase 1: Setup, Documentation, and Governance

**Purpose**: Record the retroactive Spec Kit feature, align constitution/governance, and prepare metadata/documentation.

- [x] T001 Create the feature specification in `specs/003-distribution-builds/spec.md`, including clarifications, user stories, edge cases, requirements FR-001–FR-018, success criteria SC-001–SC-008, assumptions, and out-of-scope constraints
- [x] T002 Create the implementation plan in `specs/003-distribution-builds/plan.md`, including constitution check, technical context, project structure, and design decisions
- [x] T003 [P] Record decisions and evidence in `specs/003-distribution-builds/research.md` and data/variant model in `specs/003-distribution-builds/data-model.md` (two variants, public publishable key/private database, offline permissions, reproducibility path, JDK 17 CI fix, Fastlane findings)
- [x] T004 [P] Add the build/release/validation contract in `specs/003-distribution-builds/contracts/distribution-build-contract.md` and the validation guide in `specs/003-distribution-builds/quickstart.md`
- [x] T005 [P] Add the specification quality checklist in `specs/003-distribution-builds/checklists/requirements.md`
- [x] T006 Update `.specify/feature.json` to point to `specs/003-distribution-builds`
- [x] T007 Update `.specify/memory/constitution.md` Principle V and version to cover GitHub release checks and the separate F-Droid offline update path (v1.2.0, 2027-01-01)
- [x] T008 Update `README.md` with distribution build commands, offline/cloud behavior, F-Droid metadata location, validation commands/workflows, and pre-MR validation requirements
- [x] T009 Fix Fastlane metadata: remove the trailing period from `fastlane/metadata/android/en-US/short_description.txt` and add `fastlane/metadata/android/en-US/changelogs/default.txt`

---

## Phase 2: Foundational — Cloud and Update Abstractions

**Purpose**: Isolate cloud sync and update behavior so the offline variant can compile without Supabase.

- [x] T010 Add `lib/services/cloud_sync_service.dart` defining `CloudSyncService` with the session, auth, app lookup, preferences, and app-data operations used by `AppState` and `AccountScreen`
- [x] T011 Move cloud-only constants (`supabaseUrl`, `supabaseAnonKey`, `emailRedirectUrl`, `appKey`) from `lib/config.dart` to `lib/cloud/cloud_config.dart`, keeping non-cloud constants in `lib/config.dart`
- [x] T012 Make `lib/services/supabase_service.dart` implement `CloudSyncService`, expose `currentUserEmail`, and import `lib/cloud/cloud_config.dart` only
- [x] T013 Refactor `lib/state/app_state.dart` to depend on `CloudSyncService?`, expose `cloudEnabled`/`cloudService`, and keep local data paths working with a null service; update `lib/ui/account_screen.dart` references
- [x] T014 Replace the static runtime updater with `lib/services/update_service.dart` (`UpdateService` interface/noop), `lib/services/github_update_service.dart` (GitHub API, cloud-asset selection), and `lib/services/fdroid_update_service.dart` (external F-Droid listing, no HTTP import)
- [x] T015 Add `lib/bootstrap.dart` for shared startup and update `lib/app.dart` to accept/provide `UpdateService`; update `lib/ui/settings_screen.dart` to use the injected update service and hide the Account section when `cloudEnabled` is false

---

## Phase 3: User Story 1 — GitHub cloud build preserves current behavior (Priority: P1) 🎯 MVP

**Goal**: Keep Supabase cloud sync, Account UI, and GitHub update checks in the `github` variant.

**Independent Test**: Build/install the `github` flavor, confirm Account/Cloud Sync is available, cloud sync tests pass, and update selection chooses cloud assets only.

- [x] T016 [US1] Keep `lib/main.dart` as the GitHub cloud entry point: initialize Supabase with `CloudConfig`, pass `SupabaseService` and `GithubUpdateService` to `runCheapCheapApp`, and expose `configureMain`
- [x] T017 [US1] Add unit test `test/services/update_service_test.dart` covering GitHub cloud asset selection (ignoring offline assets), missing cloud assets, and the F-Droid listing URL
- [x] T018 [US1] Add sync abstraction tests in `test/state/app_state_cloud_sync_test.dart` with `test/support/fake_cloud_sync_service.dart` verifying offline no-op sync and cloud push/pull through `CloudSyncService`
- [x] T019 [US1] Update `android/app/build.gradle.kts` with `distribution` flavor dimension and `github` flavor while preserving `applicationId`, ABI version-code mapping, release signing fallback, and dependenciesInfo suppression
- [x] T020 [US1] Update `.github/workflows/android-test-build.yml` to build the `github` flavor/entry point so test builds continue exercising cloud behavior

**Checkpoint**: GitHub flavor builds, tests pass, cloud sync remains available, update checks use GitHub cloud assets.

---

## Phase 4: User Story 2 — F-Droid offline build is fully offline (Priority: P1)

**Goal**: Provide a fully offline F-Droid variant with no cloud UI, no network permissions, and no in-app network update check.

**Independent Test**: Build the `fdroid` flavor, install in airplane mode, confirm no Account/Cloud Sync UI, no network permissions, no cloud strings, and F-Droid external update action.

- [x] T021 [US2] Add `lib/main_fdroid.dart` with no Supabase import/initialization, pass no cloud service and `FdroidUpdateService`, and expose `configureMain`
- [x] T022 [US2] Add `android/app/src/fdroid/AndroidManifest.xml` removing `android.permission.INTERNET` and `android.permission.ACCESS_NETWORK_STATE` with `tools:node="remove"`, and add `fdroid` product flavor in `android/app/build.gradle.kts`
- [x] T023 [US2] Add settings/offline tests: `test/ui/screens/settings_screen_test.dart` verifies Account/Cloud Sync hidden without cloud service and visible with it; `test/state/app_state_config_startup_test.dart` verifies offline startup; update `test/ui/screens/widgets_screen_test.dart` provider setup
- [x] T024 [US2] Verify widget configuration works in both entry points by keeping `configureMain` in `lib/main.dart` and `lib/main_fdroid.dart` delegating to `runWidgetConfigurationApp` without cloud initialization
- [x] T025 [US2] Verify offline APK surfaces: no Supabase URL/key/Netlify strings, no `INTERNET`/`ACCESS_NETWORK_STATE` permission, F-Droid update action uses only external browser URL

**Checkpoint**: F-Droid offline flavor builds and has no hosted/network dependency.

---

## Phase 5: User Story 3 — Traceable releases and F-Droid metadata (Priority: P2)

**Goal**: Publish both variants with deterministic names/signatures and provide validated F-Droid metadata without anti-features.

**Independent Test**: Tag release publishes 6 assets; metadata validator and F-Droid static checks pass; offline assets match metadata and signing fingerprint.

- [x] T026 [US3] Update `.github/workflows/android-release-build.yml` to build/sign both flavors for all ABIs in `/home/vagrant/build/com.takasu.cheapcheap` with `SOURCE_DATE_EPOCH`, staging cloud `app-<abi>-release.apk` and offline `cheapcheap-offline-<abi>-release.apk` assets
- [x] T027 [US3] Update `.github/workflows/flutter-check.yml` to add `verify-variants` with Java 17, build both arm64 variants, and assert offline APK lacks `INTERNET`/`ACCESS_NETWORK_STATE` while cloud APK has `INTERNET`
- [x] T028 [US3] Update `fdroid/metadata/com.takasu.cheapcheap.yml` for the offline flavor, three ABI blocks, offline asset URLs, `AllowedAPKSigningKeys`, removed `NonFreeNet`, and canonical `rewritemeta` formatting
- [x] T029 [US3] Update `scripts/validate_fdroid_metadata.py` to reject `NonFreeNet`/`TetheredNet`, require `--flavor fdroid`/`--target lib/main_fdroid.dart`/offline asset URLs/outputs, validate APK package/version/signature, and reject `INTERNET` in offline APKs
- [x] T030 [US3] Update `.github/workflows/fdroid-check.yml` (main branch trigger, fdroidserver static checks, validator) and document Fastlane description note in `fastlane/metadata/android/en-US/full_description.txt` plus `205021/205022/205023.txt` changelogs
- [x] T031 [US3] Publish and validate release `v2.5.2` with six assets; run full metadata validator with downloads (all offline APKs package/version/signature/no-INTERNET verified)
- [x] T032 [US3] Publish an alignment release containing the Fastlane fixes (`v2.5.3`) with both cloud and offline assets and update `fdroid/metadata/com.takasu.cheapcheap.yml` to its tag commit/version codes; validate metadata/assets and push `main` with green GitHub workflows

**Checkpoint**: Release assets and F-Droid metadata are internally consistent and validated by repository/CI checks.

---

## Phase 6: User Story 4 — Documented validation and maintainability (Priority: P3)

**Goal**: Ensure contributors can reproduce validation and pending manual gates are explicit.

- [x] T033 [US4] Add `specs/003-distribution-builds/quickstart.md` with automated/local checks, metadata checks, buildserver commands, release asset check, offline device test, and pre-MR gate checklist
- [x] T034 [US4] Run `flutter analyze`, `flutter test` and verify both variant builds on CI with permission checks; ensure Spec Kit artifacts and README are English-only and consistent with code/metadata
- [x] T035 [US4] Run full F-Droid recipe validation with Docker buildserver or `fdroiddata` fork pipeline: local Docker buildserver (`fdroidserver` `08c94c9`, Java 21, platform 36/build-tools 36) on 2027-01-01 built all three blocks (`205031`/`205032`/`205033`) after removing non-existent `rm` entries from the metadata; scanner passed, `fdroid build -t com.takasu.cheapcheap` compared each rebuilt binary with the supplied reference binary successfully, and all reference APKs had allowed signer `c7491a8fdc34d68221923ed96b569ee3c36cf344531f002514c8021dc1cd4e2e`
- [x] T036 [US4] Confirm `fdroid checkupdates --allow-dirty com.takasu.cheapcheap` reports the latest tag version and does not propose different build blocks/version codes; local fdroidserver 2.4.6 run with `serverwebroot=/tmp` and `rsync` exited 0 with no metadata diff and the fork pipeline `checkupdates` job also passed with no metadata changes
- [X] T037 [US2] Install the latest offline release APK on a physical Android device and execute the quickstart offline check in airplane mode; user-reported PASS on 2027-01-01 (local features, no cloud UI, no network permissions, offline use); device/Android version details not recorded
- [x] T038 [US4] After T035–T037 passed and explicit user approval, created fork branch `com.takasu.cheapcheap-2.5.3` from upstream `fdroiddata:master` with only `metadata/com.takasu.cheapcheap.yml`, verified fork pipeline https://gitlab.com/gdrago279/fdroiddata-cheapcheap/-/pipelines/3271680216 (all 9 jobs green, including `fdroid build`, `checkupdates` and `check apk`), and opened https://gitlab.com/fdroid/fdroiddata/-/merge_requests/65435 with the updated v2.5.3 offline-build evidence on 2027-01-01

---

## Dependencies & Execution Order

- Phase 1 documentation/governance is independent of runtime code and completed alongside the retroactive feature record.
- Phase 2 foundational abstractions block both distribution variants.
- Phases 3 and 4 both depend on Phase 2 and are independently testable.
- Phase 5 depends on Phases 3 and 4 and on published release assets.
- Phase 6 automated quickstart/CI work, T035 local buildserver validation and T038 submission are complete; the new F-Droid merge request is https://gitlab.com/fdroid/fdroiddata/-/merge_requests/65435.
- No GitLab `fdroiddata` merge request was opened by T001–T037; T038 was completed only after explicit user approval.

## Implementation Strategy

Validate the offline APK and GitHub variant independently at the unit/CI level, keep release metadata traceable, and stop before the F-Droid merge request until buildserver reproducibility, `checkupdates`, device testing, and explicit approval are all recorded.
