# Feature Specification: Dual Distribution Builds (GitHub Cloud and F-Droid Offline)

**Feature Branch**: `003-distribution-builds`

**Created**: 2027-01-01

**Status**: Implemented, pre-submission validation pending

**Input**: User description: "Have two builds from the same app: one for GitHub that keeps using Supabase as it does today, and one for F-Droid that is completely offline. Do not include hosted network service anti-features in the F-Droid build, keep the database private, do not make the backend configurable, and do not open any F-Droid merge request until explicitly requested."

## Clarifications

### Session 2026-12-30

- Q: Should the Supabase backend become configurable/self-hosted instead of splitting builds? → A: No. Keep the current hosted Supabase backend only in the GitHub cloud build; the F-Droid build is fully offline and has no cloud feature.
- Q: Is the hardcoded Supabase publishable key a security issue? → A: No. The publishable/anon key is designed for public client distribution and protected by authentication and Row Level Security; it is not a secret. Private keys and the database repository remain private.
- Q: Should the F-Droid build keep the same package ID and signing identity as the GitHub build? → A: Yes, keep `com.takasu.cheapcheap` and the release signing key so the existing F-Droid metadata and reproducible-build flow remain valid.
- Q: Should the repository contain the F-Droid metadata and validation automation? → A: Yes, keep a metadata copy and validation in the app repository, but do not open a GitLab merge request on `fdroiddata` without explicit approval.

### Session 2027-01-01

- Q: What should happen when the user checks for updates in each variant? → A: The GitHub build checks GitHub releases; the F-Droid build opens the public F-Droid listing externally and performs no in-app network request.
- Q: What should be validated before opening the F-Droid merge request? → A: Automated tests and both builds must pass; F-Droid metadata must pass canonical formatting and lint; the offline APK must have no network permissions; the offline release asset must be verified against the F-Droid build recipe/reproducibility pipeline; and a physical-device offline test must be recorded.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - GitHub cloud build keeps current functionality (Priority: P1)

A user who installs CheapCheap from GitHub continues to receive the full app, including optional account sign-in, Supabase cloud sync, and GitHub release update checks. Local data remains usable without signing in.

**Why this priority**: The GitHub distribution is the existing user channel and must not regress while adding F-Droid support.

**Independent Test**: Build the `github` flavor, install it, confirm the Account/Cloud Sync settings entry and Supabase sync flow remain available, and confirm update checks query GitHub releases rather than F-Droid.

**Acceptance Scenarios**:

1. **Given** the GitHub build is installed, **When** the user opens Settings, **Then** the Account/Cloud Sync entry is visible and opens the existing sign-in/sync flow.
2. **Given** the user has not signed in, **When** the user creates expenses, budgets, categories, widgets, notifications, and CSV exports offline, **Then** all local features work without requiring an account or network.
3. **Given** the user taps Check for updates in the GitHub build, **When** the check runs, **Then** the app queries GitHub release metadata and offers only the GitHub cloud APK assets.

### User Story 2 - F-Droid build is fully offline (Priority: P1)

A user who installs CheapCheap from F-Droid receives a build that works completely offline and does not depend on or promote the hosted Supabase service. The build has no account/cloud UI, no network permissions, and no in-app network requests.

**Why this priority**: This is the purpose of the distribution split and the condition for avoiding `NonFreeNet`/`TetheredNet` anti-features on F-Droid.

**Independent Test**: Build the `fdroid` flavor, install it in airplane mode, confirm all core local features work, confirm no Account/Cloud Sync entry exists, inspect permissions to confirm no `INTERNET` or `ACCESS_NETWORK_STATE`, and confirm Check for updates opens the F-Droid listing in the browser.

**Acceptance Scenarios**:

1. **Given** the F-Droid build is installed, **When** the app launches, **Then** no Supabase client or hosted endpoint is initialized and no login screen is required.
2. **Given** the F-Droid build is installed, **When** the user opens Settings, **Then** the Account/Cloud Sync section is absent.
3. **Given** the F-Droid APK is inspected, **When** its manifest permissions are read, **Then** it does not request `INTERNET` or `ACCESS_NETWORK_STATE`.
4. **Given** the device is in airplane mode, **When** the user uses core finance features, widgets, reminders, and CSV export/import, **Then** they work normally without error states caused by missing cloud services.
5. **Given** the user taps Check for updates in the F-Droid build, **When** the action runs, **Then** the external browser opens `https://f-droid.org/packages/com.takasu.cheapcheap/` and the app performs no in-app network request.
6. **Given** the F-Droid APK is inspected, **Then** it contains no Supabase URL, publishable key, or cloud configuration strings from the GitHub flavor.

### User Story 3 - Traceable releases for both variants (Priority: P2)

A maintainer can publish one signed release tag that contains both cloud and offline APK assets, with deterministic names, ABI version codes, signing identity, and reproducible-build metadata for F-Droid.

**Why this priority**: F-Droid needs stable, verifiable upstream artifacts and metadata; releases must remain traceable and automatable.

**Independent Test**: Push a `vX.Y.Z` tag, confirm GitHub Actions publishes three cloud APKs and three offline APKs, confirm all versions/codes/signatures, and confirm the F-Droid metadata points to the offline assets and passes validation.

**Acceptance Scenarios**:

1. **Given** a version tag is pushed, **When** the release workflow runs, **Then** it publishes cloud assets named `app-<abi>-release.apk` and offline assets named `cheapcheap-offline-<abi>-release.apk` for all three supported ABIs.
2. **Given** an offline APK is inspected, **When** its package, version name, version code, and signing certificate are checked, **Then** they match the release metadata and the F-Droid metadata block.
3. **Given** the F-Droid metadata is checked, **When** `fdroid rewritemeta` and `fdroid lint -f` run, **Then** there is no formatting diff or lint error, and no `NonFreeNet`/`TetheredNet` anti-feature is declared.
4. **Given** the offline release asset and the F-Droid recipe build are compared, **When** the build is reproducible, **Then** the artifacts match apart from the signature and F-Droid can publish the developer-signed APK; otherwise the fallback policy is documented.

### User Story 4 - Documented validation and maintainability (Priority: P3)

A maintainer or future contributor can understand the distribution architecture, repeat all validation, and see which manual checks remain before an F-Droid merge request is opened.

**Why this priority**: The project requires Spec-Driven Development and verifiable pre-submission evidence, especially when an explicit "no merge request yet" gate is active.

**Independent Test**: Read the feature specification, plan, quickstart, and tasks; run the listed commands; confirm each automated check passes and every pending manual check is clearly listed.

**Acceptance Scenarios**:

1. **Given** a contributor checks out the repository, **When** they run the quickstart commands, **Then** they can validate both variants, metadata, Fastlane content, and offline behavior.
2. **Given** the F-Droid merge request has not been approved, **When** the repository is inspected, **Then** the documentation and tasks clearly state that no GitLab merge request has been opened.
3. **Given** a release metadata or build command changes, **When** the repository checks run, **Then** the validator fails unless metadata, asset names, permissions, signing fingerprint, and version codes remain consistent.

### Edge Cases

- Installing the offline variant over the cloud variant with the same package ID and signing key replaces the app; local data is retained, but the cloud UI disappears. Users must be warned to export data first if needed.
- If a device installs the offline APK from a sideload source, the update action still opens the F-Droid listing; it never queries GitHub.
- If the F-Droid reproducible build cannot match the offline asset, the metadata fallback removes `binary:`/`AllowedAPKSigningKeys` and lets F-Droid sign the offline APK; this is documented rather than hidden.
- If the F-Droid buildserver has no Android SDK/JDK matching the GitHub build, the recipe or build environment must be aligned or reproducibility falls back as above.
- If a release tag is missing a Fastlane changelog for a new ABI version code, the default changelog must exist as a fallback.
- If the private application database repository is unavailable, the offline F-Droid build and app must still work; cloud sync remains limited to the GitHub build with its existing hosted backend.
- If a future auto-update creates new version codes, `UpdateCheckData` and `VercodeOperation` must remain valid; `fdroid checkupdates` must be verified in the F-Droid environment.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST produce two signed Android distribution variants from the same source tag: a GitHub cloud variant and an F-Droid offline variant.
- **FR-002**: The GitHub variant MUST retain optional Supabase sign-in and cloud sync, using the existing hosted backend and no configurable backend setting.
- **FR-003**: The F-Droid variant MUST NOT initialize Supabase or import/expose cloud account UI or cloud configuration endpoints.
- **FR-004**: The F-Droid variant MUST NOT request `android.permission.INTERNET` or `android.permission.ACCESS_NETWORK_STATE` in the packaged manifest.
- **FR-005**: All core local features (expenses, income, budgets, categories, statistics, widgets, notifications, CSV import/export, settings) MUST work offline without login in both variants.
- **FR-006**: The GitHub update check MUST query GitHub releases over HTTPS, remain manual/non-blocking, and select only cloud APK assets.
- **FR-007**: The F-Droid update check MUST perform no in-app network request and MUST open the public F-Droid package listing in an external browser.
- **FR-008**: Widget configuration entry points MUST work in both variants without initializing cloud services.
- **FR-009**: The release workflow MUST build, sign, and publish three cloud APKs and three distinct offline APKs per release, preserving ABI version-code mapping.
- **FR-010**: The offline assets MUST use the release signing key and expose package/version data matching the F-Droid metadata.
- **FR-011**: The F-Droid metadata MUST reference the offline target/flavor, offline release assets, and omit `NonFreeNet`/`TetheredNet`.
- **FR-012**: The F-Droid metadata validator MUST verify required fields, tag/commit, Fastlane metadata, asset URLs, APK package/version/signature, and absence of network permissions in offline APKs.
- **FR-013**: CI MUST run analyze/tests, build both variants, enforce the network-permission split, and run F-Droid metadata static validation.
- **FR-014**: Fastlane metadata MUST include title, short and full descriptions, 512x512 icon, phone screenshots, per-version changelogs, and a default changelog fallback; the F-Droid description MUST clarify the offline variant.
- **FR-015**: All repository content MUST be in English; user-facing strings MUST remain in both ARB localization files.
- **FR-016**: The publishable Supabase key MUST remain the only client-side cloud credential; no private/service-role key or database secret may enter the repository or offline APK.
- **FR-017**: Documentation MUST include a Spec Kit feature record, quickstart validation commands, and explicit pending manual checks before an F-Droid merge request is opened.
- **FR-018**: No GitLab merge request or fork push for F-Droid submission may occur unless explicitly requested by the user.

### Key Entities

- **Distribution Variant**: A build flavor/target pair (`github` or `fdroid`) with distinct entry point, features, permissions, update strategy, and release artifact names.
- **Cloud Sync Service**: The optional interface used by the GitHub variant to implement account/sync operations; unavailable in the F-Droid variant.
- **Update Service**: The manual update-check strategy selected by variant (`GitHub` API vs external F-Droid listing).
- **Release Asset**: A signed APK per ABI per variant, with deterministic name, versionName, versionCode, and signing certificate.
- **F-Droid Metadata Record**: The metadata file describing source commit, build commands, ABI outputs, offline binaries, signing fingerprint, and update configuration.
- **Validation Task**: An automated or manual check with a recorded result, including pending device/buildserver checks.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Both variants build successfully for `armeabi-v7a`, `arm64-v8a`, and `x86_64`, and a tagged release publishes exactly six APK assets with expected names.
- **SC-002**: `flutter analyze` reports zero issues and `flutter test` passes 100% of tests (including offline/cloud abstraction and update-selector tests).
- **SC-003**: The F-Droid APK requests zero network permissions and contains zero occurrences of the hosted Supabase URL/publishable key/Netlify redirect configuration.
- **SC-004**: The GitHub APK retains `INTERNET`, Account/Cloud Sync UI, and GitHub update behavior.
- **SC-005**: F-Droid metadata passes canonical `rewritemeta`, `lint -f`, and the repository validator with all three offline assets downloaded and verified.
- **SC-006**: A physical-device offline test records successful launch, local CRUD, widgets/notifications if applicable, CSV import/export, absent cloud UI, no network permissions, and F-Droid external update link.
- **SC-007**: Full F-Droid buildserver/pipeline validation records either a reproducible match for all offline assets or an explicit documented fallback to F-Droid signing; no unverified claim is made.
- **SC-008**: All Spec Kit artifacts and documentation are present, English-only, internally consistent, and leave the F-Droid merge request explicitly unopened until user approval.

## Assumptions

- The user is the upstream author and can approve the release tag and future F-Droid merge request.
- The existing hosted Supabase project and shared private database remain unchanged and are not required for the offline variant.
- The release signing keystore remains available through GitHub Actions secrets and is the same identity for cloud and offline variants.
- F-Droid buildserver or an equivalent fork pipeline is available outside this local environment for final build/reproducibility validation.
- Physical-device verification is performed by the user on a real Android device; the repository records the expected checks and leaves the task open until a result is reported.
- No backend configurability or public self-hosting documentation is in scope for this feature.

## Out of Scope

- Making Supabase URL/key user-configurable or adding self-hosted backend settings.
- Publishing the private shared database repository or publishing shared schema documentation.
- Opening or merging a GitLab merge request on `fdroiddata`.
- Changing financial calculations, persistence formats, widget behavior, or UI design beyond hiding cloud/account features in the offline variant.
- Automatically installing updates or adding background update downloads.
