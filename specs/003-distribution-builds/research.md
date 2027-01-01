# Research and Decisions: Dual Distribution Builds

**Feature**: 003-distribution-builds
**Date**: 2027-01-01

## Context and findings

- The app already works offline without login: local expenses, budgets, categories, profile, widgets, notifications, CSV import/export, and settings are stored in local `SharedPreferences`. Supabase login/sync was optional in Settings > Account / Cloud Sync.
- The previous F-Droid metadata draft (`v2.5.1`) declared `AntiFeatures: NonFreeNet` because Supabase was a hardcoded optional hosted service and fonts had previously been fetched online. Google Fonts were already removed and Space Grotesk was bundled locally.
- The shared database repository `GiovanniDrago/application-database` is private. The Supabase publishable/anon key is public by design and protected by authentication and Row Level Security; it is not a secret. No database repository changes or self-hosting documentation are required for the offline variant.
- F-Droid distinguishes `NonFreeNet` (proprietary network service) from `TetheredNet` (non-replaceable instance). An offline variant with no network permissions and no cloud feature avoids both for the built APK.
- Splitting into two builds was chosen over making Supabase configurable: it gives F-Droid a genuinely offline APK without exposing backend configuration or requiring schema/self-hosting documentation, while preserving the existing GitHub cloud experience.

## Decisions

### D1 — Distribution strategy: two variants, one source tag

- Use Android product flavor dimension `distribution` with flavors `github` and `fdroid`.
- Keep the same `applicationId` (`com.takasu.cheapcheap`), namespace, version code/ABI mapping, and release signing identity.
- Accept that both variants are alternative installs of the same package and that replacing one with the other preserves local data but changes cloud availability; document export-first guidance.

### D2 — Dart composition roots

- `lib/main.dart`: initializes `Supabase` using `CloudConfig`, creates `SupabaseService`, configures `GithubUpdateService`, and calls shared `runCheapCheapApp`.
- `lib/main_fdroid.dart`: calls `runCheapCheapApp` with no cloud service and `FdroidUpdateService`; imports no Supabase package/configuration.
- Move shared initialization (date formatting, notifications, `AppState`, widget sync, `runApp`) to `lib/bootstrap.dart`.
- Both entry points define `@pragma('vm:entry-point') configureMain()` for `WidgetConfigurationActivity`.

### D3 — Cloud interface isolation

- Add `CloudSyncService` in `lib/services/cloud_sync_service.dart` with the operations used by `AppState` and `AccountScreen`.
- `SupabaseService` implements it; `AppState` depends on the interface and exposes `cloudEnabled` / `cloudService`.
- `SettingsScreen` shows Account/Cloud Sync only when `state.cloudEnabled` is true.
- Move cloud-only values (`supabaseUrl`, `supabaseAnonKey`, `emailRedirectUrl`, `appKey`) to `lib/cloud/cloud_config.dart`, imported only by `main.dart` and `SupabaseService`.
- Offline APK verification showed no occurrences of the hosted Supabase URL, publishable key, or Netlify redirect string.

### D4 — Update channels

- Replace the previous runtime installer-store detection with explicit update strategies selected by the entry point.
- `GithubUpdateService` queries `https://api.github.com/repos/GiovanniDrago/cheap_cheap/releases/latest` and selects only `app-<abi>-release.apk` cloud assets; it ignores `cheapcheap-offline-*` assets.
- `FdroidUpdateService` has no `http` import and opens `https://f-droid.org/packages/com.takasu.cheapcheap/` using `url_launcher` in external browser mode.
- `NoopUpdateService` is used by test/default app compositions where no production channel is needed.

### D5 — Offline manifest permissions

- Main manifest retains `INTERNET` for the GitHub cloud variant.
- `android/app/src/fdroid/AndroidManifest.xml` uses `tools:node="remove"` for `android.permission.INTERNET` and `android.permission.ACCESS_NETWORK_STATE`.
- Plugin manifests (including notification-related plugins) contributed `ACCESS_NETWORK_STATE`; removal was verified with `aapt2 dump permissions`.
- Remaining permissions in the offline APK are non-network app capabilities: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `VIBRATE`, `WAKE_LOCK`, `FOREGROUND_SERVICE`, and the app's dynamic receiver permission.

### D6 — Release assets and reproducibility

- Release workflow builds offline variant first from a fresh workspace under `/home/vagrant/build/com.takasu.cheapcheap` (matching F-Droid buildserver path), copying outputs to `dist-offline/cheapcheap-offline-<abi>-release.apk`.
- It then prepares a fresh workspace and builds the GitHub variant, staging cloud assets as `dist-github/app-<abi>-release.apk` to preserve existing asset names and update-checker compatibility.
- Both variants use Java 17, Flutter `3.41.6`, `--split-per-abi`, explicit `--build-name`/`--build-number`, and `SOURCE_DATE_EPOCH` from the tag commit.
- F-Droid metadata uses the offline assets for `binary:` and the release certificate `c7491a8f...` in `AllowedAPKSigningKeys`. If reproducibility cannot be achieved on the buildserver, metadata fallback is to remove `binary:`/`AllowedAPKSigningKeys` and let F-Droid sign with its own key; the choice must be documented in the MR.

### D7 — F-Droid metadata and validation

- Keep metadata copy in `fdroid/metadata/com.takasu.cheapcheap.yml` with three ABI blocks and canonical `rewritemeta` wrapping.
- Remove `AntiFeatures: NonFreeNet`; validator rejects `NonFreeNet`/`TetheredNet` for the offline variant.
- Metadata uses `--flavor fdroid --target lib/main_fdroid.dart`, output `build/app/outputs/flutter-apk/app-<abi>-fdroid-release.apk`, and binary URLs to `cheapcheap-offline-<abi>-release.apk`.
- `scripts/validate_fdroid_metadata.py` checks metadata fields, tag/commit match, Fastlane metadata, APK download/package/version/signature, and absence of `INTERNET` permission.
- GitHub `F-Droid Metadata Check` workflow runs `fdroid readmeta`, `fdroid rewritemeta` diff, `fdroid lint -f`, and the validator. Locally, `fdroid checkupdates --allow-dirty com.takasu.cheapcheap` with fdroidserver 2.4.6 confirmed the latest tag/version codes were up to date and produced no metadata diff (using `serverwebroot=/tmp` and `rsync` for status output); the F-Droid fork pipeline/upstream environment should still confirm the same.

### D8 — Buildserver checks and environment observations

- F-Droid buildserver documentation uses `/home/vagrant/build/<package-id>` as the build checkout path; the release workflow's `REPRO_BUILD_DIR` is `/home/vagrant/build/com.takasu.cheapcheap`, matching the standard buildserver path. No custom `sudo`/`mv` block is currently needed, but the real F-Droid build must confirm it.
- Local environment lacks Docker; full `fdroid build` cannot be run here. GitHub CI builds both variants and verifies permissions, but it does not run the F-Droid buildserver/scanner/reproducibility comparison. This remains a manual/pipeline gate.
- GitHub Actions default JDK 25 broke Kotlin/Gradle (`25.0.5.1`); `actions/setup-java@v4` with Java 17 was added to `verify-variants`. `Android Publish Build` and `Android Test Build` workflows already used Java 17.
- Release `v2.5.2` successfully published six assets; repository validator passed all three offline APKs with signature/certificate checks and no `INTERNET` permission.

### D9 — Fastlane and documentation observations

- Current Fastlane `short_description.txt` was 79 characters and ended with a period; remove trailing period to match F-Droid style guidance.
- Add `fastlane/metadata/android/en-US/changelogs/default.txt` as fallback for future version codes.
- Fastlane changes must be included in a new tagged release so the F-Droid metadata's commit includes them; otherwise F-Droid checks out the old tag's Fastlane tree.
- README was updated with build commands/variant asset names; it still needs the explicit F-Droid validation section and reference to the feature quickstart.

### D10 — Private database and security

- `application-database` stays private and unchanged; no self-hosted backend settings are added.
- Only the publishable Supabase key is in the client; no service-role/secret key is in repo or APK.
- No new financial logging or network calls are added to pure rendering/calculation paths.
