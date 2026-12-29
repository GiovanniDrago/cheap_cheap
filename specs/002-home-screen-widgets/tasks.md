---
description: "Task list for home screen widgets for balance and budget"
---

# Tasks: Home Screen Widgets for Balance and Budget

**Input**: Design documents from `/specs/002-home-screen-widgets/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/home-widget-contract.md, quickstart.md

**Tests**: Included. The specification defines measurable outcomes (SC-001–SC-011), the constitution requires tests for financial calculations, and plan/research D8 specifies unit and widget tests for the shared calculator, snapshot builder, configuration form, Widgets screen, localization parity, and manual native validation.

**Organization**: Tasks are grouped by user story so each story can be implemented, tested, and delivered independently.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story the task belongs to (US1–US5)
- Every task lists the exact file path(s) it touches

## Path Conventions

Single Flutter project: Dart code under `lib/`, tests under `test/`, native Android code/resources under `android/app/src/main/`, feature docs under `specs/002-home-screen-widgets/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add the bridge dependency, shared constants, and shared theme builder needed by all widget work.

- [x] T001 [P] Add `home_widget: ^0.11.0` to `dependencies` in `pubspec.yaml`
- [x] T002 [P] Add widget constants to `lib/config.dart`: snapshot key `widget.snapshot.v1`, config key prefix `widget.budget.config.`, qualified provider names `com.takasu.cheapcheap.widget.BalanceWidgetProvider` and `com.takasu.cheapcheap.widget.BudgetWidgetProvider`, launch URIs `cheapcheap://widget/balance` and `cheapcheap://widget/budget`, and the configuration entrypoint name `configureMain`
- [x] T003 [P] Extract shared theme construction from `lib/app.dart` into `lib/theme/app_theme.dart` (light/dark `ThemeData` from theme index and Google Fonts, `resolveThemeMode`, and a semantic light/dark ARGB palette helper for widgets) and refactor `lib/app.dart` to use it with no visual changes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared localization, finance rules, widget models, platform bridge, snapshot builder/sync pipeline, and native snapshot parser required before any story can ship.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T004 [P] Add all new widget user-facing strings to `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` (widget names/descriptions, Settings Widgets entry, Widgets screen labels/instructions, config form labels, states `refreshNeeded`/`notConfigured`/`unavailable`/`noLimit`/`overBudget`/`placeholder`, screen-reader accessibility templates with placeholders) and regenerate `lib/l10n/generated/` localization files
- [x] T005 [P] Write unit tests in `test/domain/finance_calculator_test.dart` for monthly net (matches monthly statistics `Net`, excludes refunded allocations, handles splits/installments, zero/negative months) and budget spending/progress (monthly and annual periods, category filter vs all categories, excludes refunds and income, zero limit, exactly 100% not over budget, over 100% over budget, progress clamped)
- [x] T006 Implement pure Dart `FinanceCalculator` in `lib/domain/finance_calculator.dart` per `data-model.md` and make T005 pass: balance uses non-refunded allocations in the month (income minus expense); budget spending uses non-refunded, non-income allocations filtered by `categoryIds` when non-empty; `hasLimit` is `amount > 0`; `isOverBudget` is strictly `spent > amount`; `progress` is clamped `0.0..1.0`; `percentText` uses `toStringAsFixed(0)` + `%`
- [x] T007 [P] Implement widget models in `lib/models/widget_models.dart` matching `data-model.md`: `WidgetSnapshot` with `schemaVersion` must be `1` (unknown version/malformed JSON returns `null`), `generatedAtUtc`, `locale`, `currency`, `themeMode`, light/dark semantic color palettes, `labels` map, `balance.months` (`BalancePeriodSummary`: `key` `YYYY-MM`, `monthLabel`, `amountText`, `isNegative`, `accessibilityText`), and `budgets` (`WidgetBudgetSnapshot`: `id`, `title`, `period` `monthly|annual`, `hasLimit`, `limitText`, `noLimitAccessibilityText`, `entries`; `BudgetPeriodSummary`: `key`, `spentText`, `percentText`, `progress` `0.0..1.0`, `isOverBudget`, `accessibilityText`); `BudgetWidgetRepresentation` (`bar|gauge`, default `bar` when omitted/invalid) and `BudgetWidgetConfiguration` (`budgetId` required non-empty, `representation` default `bar`) with JSON helpers
- [x] T008 Implement `WidgetBridge` interface and `HomeWidgetBridge` in `lib/services/widget_bridge.dart` wrapping `home_widget`: snapshot read/save, per-widget config read/save/delete, installed widgets, update balance/budget providers using qualified names from `lib/config.dart`, schedule/cancel boundary updates, pin support/pin balance/pin budget with `androidPinnedDataKeyPrefix = "widget.budget.config."`, initial configured widget ID/finish configure, and launch stream; catch platform exceptions without logging financial data
- [x] T009 [P] Add `test/support/fake_widget_bridge.dart` implementing `WidgetBridge` with in-memory snapshot/config maps, fake installed widgets, recorded update/schedule/pin calls, configurable pin support, and controllable launch stream
- [x] T010 [P] Create `tool/sync_widget_strings.dart` reading the widget chooser label/description keys from `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` and generating deterministic Android XML resource files
- [x] T011 Run `tool/sync_widget_strings.dart` to create `android/app/src/main/res/values/strings.xml` and `android/app/src/main/res/values-it/strings.xml`, and add `test/l10n/widget_strings_parity_test.dart` verifying both ARB locales contain all widget keys and that generated Android labels/descriptions match the ARB values for both languages
- [x] T012 [P] Implement native snapshot parser in `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/WidgetSnapshot.kt` parsing `widget.snapshot.v1` JSON per `data-model.md` (`schemaVersion` must equal `1`; missing/invalid/unsupported returns `null`; parse labels, light/dark palettes, balance months, enabled budgets and their entries); it must contain no financial calculations
- [x] T013 Write foundational tests in `test/widget/widget_snapshot_builder_test.dart` for the snapshot builder contract using an injected clock and mocked `SharedPreferences`: snapshot JSON version/keys, 25-month and 3-year horizon coverage, generatedAtUtc, locale/currency/theme palette propagation, labels and accessibility text presence in English and Italian, and disabled budgets excluded
- [x] T014 Implement `WidgetSnapshotBuilder` and `WidgetSyncService` in `lib/services/widget_sync_service.dart` using `FinanceCalculator`, models, `AppTheme`, and `lookupAppLocalizations`: build full localized snapshot (current month + next 24 months; annual budgets current year + next 2 years), compute fingerprint of expenses/budgets/`localeCode`/`currency`/`themeMode`/`themeIndex`, debounce ~300 ms, serialize writes, save snapshot, update both providers, schedule all upcoming month/year boundary instants in the horizon, run initial sync and on app resume, and swallow platform errors without logging amounts
- [x] T015 Wire `WidgetSyncService` into `lib/main.dart` after `AppState.create` (initial sync + listener + resume observer) without changing Supabase/notification initialization order

**Checkpoint**: Foundation ready — snapshot pipeline and models compile/test independently; user stories can now proceed.

---

## Phase 3: User Story 1 - Current-month balance on the home screen (Priority: P1) 🎯 MVP

**Goal**: Add the Month balance home-screen widget showing the current calendar month's net balance, updating automatically, rolling over at month boundaries, and opening the monthly home view on tap.

**Independent Test**: Add the Month balance widget from the launcher; verify it matches the app's Monthly stats `Net` for the current month, updates after adding/editing/deleting transactions, shows zero/negative correctly, and opens home on tap.

### Tests for User Story 1

- [x] T016 [US1] Extend `test/widget/widget_snapshot_builder_test.dart` with balance cases: income minus expense matches monthly stats, refunded excluded, split/installment allocation placed in correct month, zero month, negative sign, 25-month horizon includes next month and December→January rollover, English/Italian month labels and accessibility text
- [x] T017 [P] [US1] Write unit tests in `test/widget/widget_launch_test.dart` for decoding `cheapcheap://widget/balance` to the home view and ignoring malformed/unknown widget URIs

### Implementation for User Story 1

- [x] T018 [P] [US1] Create balance widget resources in `android/app/src/main/res/layout/widget_balance.xml`, `android/app/src/main/res/xml/month_balance_widget_info.xml` (`exported` receiver metadata, `updatePeriodMillis=1800000`, `resizeMode=horizontal|vertical`, `widgetCategory=home_screen`, label/description resources), and `android/app/src/main/res/drawable/widget_background.xml` plus neutral placeholder styling
- [x] T019 [P] [US1] Implement shared native rendering helpers in `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/WidgetRenderers.kt`: choose light/dark palette from snapshot `themeMode`/device night mode, surface/background/text/error colors, rounded background application, `HomeWidgetLaunchIntent` click pending intents, and content description application without child duplication
- [x] T020 [US1] Implement `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BalanceWidgetProvider.kt` extending `HomeWidgetProvider`: read `widget.snapshot.v1` via `WidgetSnapshot.fromJson`, select current local `YearMonth`, render placeholder for missing/invalid snapshot, render `labels.refreshNeeded` when entry absent, otherwise show `monthLabel`/`amountText` with palette colors and `accessibilityText`, and set tap URI `cheapcheap://widget/balance`
- [x] T021 [US1] Update `android/app/src/main/AndroidManifest.xml` to register `BalanceWidgetProvider` with `APPWIDGET_UPDATE` + `month_balance_widget_info` metadata, add `es.antonborri.home_widget.HomeWidgetScheduledUpdateReceiver` (`exported="false"`) with `BOOT_COMPLETED`/`MY_PACKAGE_REPLACED`/`SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`, and add the `es.antonborri.home_widget.action.LAUNCH` intent filter to `MainActivity`
- [x] T022 [US1] Implement `lib/widget/widget_launch.dart` (decode balance URI and route to monthly home view; ignore unknown/malformed URIs) and hook it into `lib/app.dart`/`lib/main.dart` using a root navigator key and `HomeWidget.launches`/initial launch handling

**Checkpoint**: Month balance widget is functional and independently testable; sync updates and boundary scheduling update it from the local snapshot.

---

## Phase 4: User Story 2 - Budget widget with a user-selected budget and percentage bar (Priority: P1)

**Goal**: Add configurable Budget widgets with pre-placement budget/style selection, percentage-bar rendering, over-budget red alarm state, and budget stats navigation on tap.

**Independent Test**: Add a Budget widget, choose an enabled monthly budget and Percentage bar in the configuration step, verify title/spent/limit/percentage/bar match the app, exceed the limit and confirm red alarm plus >100% actual percentage, and verify tap opens budget stats.

### Tests for User Story 2

- [x] T023 [US2] Extend `test/widget/widget_snapshot_builder_test.dart` with budget cases: monthly current month and annual current year entries match app budget progress, category-filtered and all-category budgets, refunded/income allocations excluded, disabled budgets omitted, `hasLimit false` when amount is zero, exactly limit shows 100% not over budget, spending above limit sets `isOverBudget=true`, keeps `progress=1.0`, and shows actual `percentText` >100%, annual horizon covers 3 calendar years and Jan 1 reset, localized accessibility/spent/limit/no-limit texts
- [x] T024 [P] [US2] Write widget tests in `test/ui/screens/budget_widget_config_form_test.dart` using `FakeWidgetBridge` and mocked `AppState`: only enabled budgets listed with title, formatted limit, and period; first enabled or existing config preselected; default representation `bar`; gauge selectable; Save writes `widget.budget.config.<appWidgetId>` JSON and triggers update/schedule; Cancel writes nothing and does not finish success; zero enabled budgets shows empty state with direct path to budgets; existing config prefill
- [x] T025 [US2] Extend `test/widget/widget_launch_test.dart` for `cheapcheap://widget/budget?widgetId=<id>`: resolves config to its budget and pushes `BudgetStatsScreen` when enabled, falls back home for missing config, disabled/deleted budget, or malformed URI

### Implementation for User Story 2

- [x] T026 [P] [US2] Create budget widget resources in `android/app/src/main/res/layout/widget_budget.xml` (bar view, title/spent/limit/percent text, warning icon/text areas, compact/wide variants as needed) and `android/app/src/main/res/xml/budget_widget_info.xml` (`android:configure="com.takasu.cheapcheap.WidgetConfigurationActivity"`, `android:widgetFeatures="reconfigurable"`, `updatePeriodMillis=1800000`, `resizeMode=horizontal|vertical`, `widgetCategory=home_screen`, label/description resources)
- [x] T027 [US2] Implement `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetWidgetProvider.kt` extending `HomeWidgetProvider`: loop all `appWidgetIds`; read per-widget config `widget.budget.config.<id>`; apply state order `notConfigured` → `unavailable` → no-limit → `refreshNeeded` → normal; render percentage bar via `progress`, title/spent/limit/actual percent; select palette from snapshot; red over-budget palette plus visible warning/alarm icon and `overBudget` label without color-only signaling; keep bar capped at full; set root `contentDescription` from `accessibilityText`; tap URI `cheapcheap://widget/budget?widgetId=<id>`; never crash on malformed data
- [x] T028 [P] [US2] Implement shared `BudgetWidgetConfigForm` in `lib/ui/widgets/budget_widget_config_form.dart` using `AppState`, `WidgetBridge`, localized ARB strings, and shared theme: enabled budget picker (title, limit, period), representation selector (Percentage bar default / Fuel gauge), Save requires a selected budget, Cancel callback, empty-enabled-budgets state with action opening `BudgetsScreen`, accessible semantics for controls
- [x] T029 [US2] Implement configuration flow in `android/app/src/main/kotlin/com/takasu/cheapcheap/WidgetConfigurationActivity.kt` (`FlutterActivity` returning entrypoint `"configureMain"`), `lib/widget/widget_configure_main.dart` (`runWidgetConfigurationApp` with local `AppState`, no Supabase init, MaterialApp with localization/theme, shared form, Save writes config, syncs missing snapshot, updates Budget provider, re-arms schedule, calls `finishHomeWidgetConfigure()`; Cancel/back finishes without saving so result stays `RESULT_CANCELED`), and define top-level `@pragma('vm:entry-point') Future<void> configureMain()` in `lib/main.dart` delegating to it
- [x] T030 [US2] Update `android/app/src/main/AndroidManifest.xml` to register `BudgetWidgetProvider` with `APPWIDGET_UPDATE` + `budget_widget_info` metadata and `WidgetConfigurationActivity` with `APPWIDGET_CONFIGURE` intent filter, `exported="true"`, LaunchTheme/NormalTheme metadata and MainActivity-compatible configChanges/singleTop settings
- [x] T031 [US2] Extend `lib/widget/widget_launch.dart` to handle budget launches: read widget config via `WidgetBridge`, resolve the referenced enabled budget from `AppState`, push `BudgetStatsScreen` for that budget when available, otherwise navigate to monthly home view

**Checkpoint**: Budget widget (percentage-bar mode) and configuration activity are functional and independently testable.

---

## Phase 5: User Story 3 - Fuel-gauge budget representation (Priority: P2)

**Goal**: Add the semicircular car-fuel-gauge dial with tick marks and needle/indicator, selectable per Budget widget and sharing identical values/states with the bar.

**Independent Test**: Configure a Budget widget with Fuel gauge and verify the dial advances with spending, reaches full at 100%, and turns red with alarm signs plus actual >100% percentage when exceeded; switching between bar and gauge preserves data.

### Tests for User Story 3

- [x] T032 [P] [US3] Write unit tests in `test/models/widget_models_test.dart` for `BudgetWidgetRepresentation` JSON parsing (missing/invalid defaults to `bar`, `gauge` round-trips) and snapshot progress/percent invariants used by both representations (`progress` clamped `0.0..1.0`, 100% not over budget, over budget keeps `progress=1.0` with actual percent >100)
- [x] T033 [US3] Extend `test/ui/screens/budget_widget_config_form_test.dart` with gauge-selection tests: choosing Fuel gauge saves `"representation":"gauge"`, reopening an existing gauge widget shows gauge selected, and switching an existing widget between bar and gauge writes only the new representation

### Implementation for User Story 3

- [x] T034 [P] [US3] Implement `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetGaugeRenderer.kt`: draw a semicircular dial with tick marks and needle/indicator into an antialiased `Bitmap` sized to the view, needle/indicator from empty (0%) to full (100%) based on `progress`, normal vs over-budget warning palette, including only presentation logic
- [x] T035 [US3] Update `android/app/src/main/res/layout/widget_budget.xml` (and compact/wide variants) with a gauge `ImageView` alongside the bar, and update `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetWidgetProvider.kt` to render `BudgetGaugeRenderer` when `representation == gauge`, toggle bar/gauge visibility, cap gauge at full while showing actual `percentText`, and apply red warning styling plus alarm icon/label in both representations when `isOverBudget` is true

**Checkpoint**: Both budget representations work with identical values, over-budget alarms, and live style changes.

---

## Phase 6: User Story 4 - Multiple independently configured budget widgets (Priority: P2)

**Goal**: Support multiple simultaneous Budget widget instances with independent budget and representation choices, persistent across restarts/reboots, and clean cleanup on removal.

**Independent Test**: Add two Budget widgets with different budgets/styles, edit one without affecting the other, remove one leaving the other intact, restart app/device and verify both keep their choices; verify same-budget widgets both update together.

### Tests for User Story 4

- [x] T036 [P] [US4] Write tests in `test/widget/widget_instances_test.dart`: per-widget config keys `widget.budget.config.<widgetId>` stay isolated in `FakeWidgetBridge`; editing/removing one config leaves the other; same budget referenced by two widgets resolves identical snapshot data; launch routing resolves the correct budget per widget ID across two configs

### Implementation for User Story 4

- [x] T037 [US4] Update `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetWidgetProvider.kt` to keep every widget instance independent by reading only its `appWidgetId` config, clean up `widget.budget.config.<id>` for removed IDs in `onDeleted`, and handle stale configs without touching other instances; verify `WidgetBridge` config methods and pinned-data prefix keep the same per-instance key scheme

**Checkpoint**: Multiple Budget widgets are independent, persistent, and cleanly managed.

---

## Phase 7: User Story 5 - In-app widget setup and recovery from unavailable budgets (Priority: P3)

**Goal**: Provide Settings → Widgets management for both widget types, pin actions/instructions, editing installed Budget widgets, and empty/unavailable/recovery states.

**Independent Test**: Open Settings → Widgets, verify both widget types and installed Budget widgets are listed and editable, test pin-supported and unsupported flows, and verify unavailable/not-configured/empty states with recovery by choosing another enabled budget.

### Tests for User Story 5

- [x] T038 [P] [US5] Write widget tests in `test/ui/screens/widgets_screen_test.dart` using `FakeWidgetBridge` and mocked `AppState`: Settings entry opens screen; both widget types displayed; pin supported triggers balance pin or opens config form then pins budget with config payload; pin unsupported shows localized launcher instructions; installed Budget widgets listed with budget/style/status; unavailable (disabled/deleted) and not-configured states shown without stale figures; edit saves new enabled budget and refreshes; zero enabled budgets shows empty state with path to budgets; English/Italian strings and semantics labels

### Implementation for User Story 5

- [x] T039 [US5] Implement `lib/ui/widgets_screen.dart`: stateful screen using `AppState` + `WidgetBridge`; sections for Month balance and Budget widget types with add/pin actions or launcher instructions; installed Budget widgets list from `bridge.getInstalledWidgets()` filtered by Budget provider class, showing current configuration/status (including unavailable/not configured); edit opens `BudgetWidgetConfigForm` and persists/updates provider; empty enabled budgets path opens `BudgetsScreen`; refresh installed widgets on init/resume; localized and accessible UI
- [x] T040 [US5] Add the Widgets entry to `lib/ui/settings_screen.dart` using localized strings and navigate to `WidgetsScreen`, preserving existing Settings order and behavior

**Checkpoint**: In-app widget setup, pinning/instructions, editing, and recovery states work end to end.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, privacy/localization audit, CI gates, Android build verification, and manual quickstart validation.

- [x] T041 [P] Update the feature list in `README.md` to mention home-screen widgets for monthly balance and configurable budgets (percentage bar and fuel gauge, multiple widgets, offline)
- [x] T042 [P] Audit new widget code and resources (`lib/services/widget_bridge.dart`, `lib/services/widget_sync_service.dart`, `lib/ui/widgets_screen.dart`, `lib/ui/widgets/budget_widget_config_form.dart`, `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/`) for hardcoded user-facing strings, financial amounts in logs, network calls, and accidental changes to existing persisted app data; fix any issues found
- [X] T043 Run `flutter pub get`, `dart run tool/sync_widget_strings.dart` (confirm no diff in generated Android strings), `flutter analyze`, and `flutter test` from the repository root (`pubspec.yaml`) on Flutter `3.41.6`/CI and fix all failures until analyze is clean and all tests pass
- [X] T044 Trigger the `Android Test Build` workflow (`.github/workflows/android-test-build.yml`) in GitHub Actions from this branch, confirm analyze/tests and the arm64 build succeed, and verify the `cheapcheap-test-<run_number>` artifact downloads and its version/signature metadata are valid
- [X] T045 Execute the manual scenarios in `specs/002-home-screen-widgets/quickstart.md` using the delivered APK (`CheapCheap-2.4.1-test.3-arm64.apk`) on an Android emulator/device (launcher placement/config/cancel, bar and gauge rendering, over-budget alarm, multiple widgets, pinning/instructions, unavailable/empty states, month/year rollover without opening app, reboot, offline, English/Italian, TalkBack, resizing) and record outcomes in the pull request description
- [X] T046 Add the test-build workflow `.github/workflows/android-test-build.yml` (`workflow_dispatch` plus push trigger on `002-home-screen-widgets`, read-only build job, analyze/tests, arm64 split release-signed APK with release-style versionCode, upload-artifact with 14-day retention, separate write-permission publish job for rolling pre-release `test-latest` that never touches stable releases) and lower Gradle/Kotlin memory limits in `android/gradle.properties`

---

## Phase 9: Fix Manual Validation Findings (Budget Widget Configuration)

**Purpose**: Fix the Pixel 11/Android 17 validation finding: the Month balance widget works, while adding the Budget widget opens a black screen and crashes the app when `WidgetConfigurationActivity` starts.

- [X] T047 Triage Pixel 11 report (`Month balance` works, `Budget` configuration black screen/crash), inspect `WidgetConfigurationActivity`/`configureMain` startup path, and record root-cause hardening in `research.md` D9
- [X] T048 Add `syncNotifications` option to `AppState.create` in `lib/state/app_state.dart` (skip reminder/notification and timezone plugin work for the configuration isolate) and cover it with `test/state/app_state_config_startup_test.dart`
- [X] T049 Harden `lib/widget/widget_configure_main.dart`: load configuration state with `syncNotifications: false`, remove pre-first-frame snapshot sync, wrap startup in try/catch with localized `widgetConfigLoadError` fallback screen and close action; add ARB keys in `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` and regenerate localizations
- [X] T050 Rebuild via `Android Test Build` (push fix), verify new test artifact versionCode/signature, and update `/mnt/shared/debian/cheap_cheap/` + rolling pre-release `test-latest`
- [X] T051 Re-test the new test APK on Pixel 11: Balance widget still works, adding Budget widget opens the configuration form without black screen/crash, save/cancel work, and place/configure a Budget widget end-to-end

**Checkpoint**: Budget widget placement/configuration works on the Pixel 11 without crash; regression recorded in PR.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies; can start immediately
- **Foundational (Phase 2)**: depends on Setup; blocks all user stories
- **User Stories (Phases 3–7)**: all depend on Foundational; proceed in priority order or in parallel where files do not collide
- **Polish (Phase 8)**: depends on all desired user stories being complete

### User Story Dependencies

- **US1 (P1)**: starts after Phase 2; no dependency on other stories. Provides `WidgetRenderers.kt`, launch routing scaffold, and manifest launch/scheduled-receiver entries reused by later stories.
- **US2 (P1)**: starts after Phase 2; depends on US1's `WidgetRenderers.kt`, snapshot/launch foundation, and manifest edits, so it should start after US1 completes (or coordinate edits to shared files).
- **US3 (P2)**: starts after Phase 2 and US2; extends `BudgetWidgetProvider.kt` and `widget_budget.xml` created in US2.
- **US4 (P2)**: starts after Phase 2 and US2/US3; extends `BudgetWidgetProvider.kt` and config handling already present.
- **US5 (P3)**: starts after Phase 2 and US2; reuses `BudgetWidgetConfigForm`, `WidgetBridge`, and snapshot/installed-widget data.
- **Tests-first rule**: For each story, write/extend its tests first and confirm they fail before implementing the corresponding behavior.

### Within Each User Story

- Tests before implementation
- Shared native helpers/models before providers that use them
- Provider/resource registration in `AndroidManifest.xml` after the receiver/activity classes exist
- Launch routing after config/bridge data shapes exist
- Story complete and independently validated before moving to the next priority

### Parallel Opportunities

- Setup: T001, T002, and T003 touch different files and can run in parallel
- Foundational tests/tools/parser: T004, T005, T009, T010, and T012 touch separate files after their prerequisites and can run in parallel
- US1: T017 and T018 can run in parallel (test file and resource files); T019 (`WidgetRenderers.kt`) can run alongside resource work before T020
- US2: T024 tests and T026 resources can run in parallel with T023 snapshot tests; T028 form implementation can run alongside native provider work after its tests exist
- US3: T032/T033 tests and T034 `BudgetGaugeRenderer.kt` can run in parallel
- US4/US5: T036/T038 tests are separate files and can be written in parallel with unrelated implementation; provider/config form files shared with earlier stories must remain sequential
- Polish: T041 and T042 can run in parallel

---

## Parallel Example: Setup

```bash
Task: "T001 Add home_widget dependency in pubspec.yaml"
Task: "T002 Add widget constants in lib/config.dart"
Task: "T003 Extract shared theme builder in lib/theme/app_theme.dart and refactor lib/app.dart"
```

## Parallel Example: User Story 1

```bash
Task: "T017 Write balance launch decoding tests in test/widget/widget_launch_test.dart"
Task: "T018 Create balance widget resources in android/app/src/main/res/"
Task: "T019 Implement shared native rendering helpers in android/app/src/main/kotlin/com/takasu/cheapcheap/widget/WidgetRenderers.kt"
```

## Parallel Example: User Story 2

```bash
Task: "T024 Write budget config form tests in test/ui/screens/budget_widget_config_form_test.dart"
Task: "T026 Create budget widget resources in android/app/src/main/res/"
```

## Parallel Example: User Story 3

```bash
Task: "T032 Write widget model tests in test/models/widget_models_test.dart"
Task: "T034 Implement BudgetGaugeRenderer.kt in android/app/src/main/kotlin/com/takasu/cheapcheap/widget/"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 (Setup) and Phase 2 (Foundational)
2. Complete Phase 3 (User Story 1)
3. **STOP and VALIDATE**: Build/debug and add the Month balance widget on an emulator; verify value parity, updates, offline behavior, and tap-to-home
4. Deploy/demo if ready

### Incremental Delivery

1. Setup + Foundational → snapshot pipeline and models ready
2. US1 → Balance widget MVP
3. US2 → Configurable Budget widget with percentage bar
4. US3 → Fuel-gauge representation with alarm state
5. US4 → Independent multiple budget widgets and persistence/cleanup
6. US5 → Settings → Widgets management, pinning/instructions, recovery states
7. Polish → docs, privacy/localization audit, CI/build gates, manual quickstart

### Parallel Team Strategy

With multiple developers after Foundational:

1. Complete Setup + Foundational together
2. US1 and US2 can begin once shared native helpers/contract scope is agreed, but `WidgetRenderers.kt`, `AndroidManifest.xml`, and `BudgetWidgetProvider.kt` edits must be sequenced to avoid conflicts
3. US3 and US4 follow US2 on the budget native files; US5 Dart UI can proceed in parallel once US2's shared config form and bridge are complete
4. Finish with T043–T045 gates and manual validation

---

## Notes

- [P] tasks touch different files and have no dependencies on incomplete tasks
- [Story] labels map tasks to US1–US5 from `spec.md`
- Tests are included because the constitution and plan require them for financial logic and this feature's UI states
- `WidgetSnapshot.kt` and `BudgetWidgetProvider.kt` must remain presentation-only; no balance/budget/percent arithmetic in Kotlin
- All new user-facing strings must exist in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`; Android widget chooser labels come from `tool/sync_widget_strings.dart`
- `configureMain` must be a top-level `@pragma('vm:entry-point')` function in `lib/main.dart` (root library) even though its UI logic lives in `lib/widget/widget_configure_main.dart`
- Do not alter existing `Expense`/`Budget`/`Settings` JSON formats or logs; widget data lives only in `HomeWidgetPreferences`
- Verify tests fail before implementation; commit after each logical group; `flutter analyze` and `flutter test` must pass in CI before considering the feature done

## Implementation Notes (2026-12-29)

- T001–T043 completed in branch `002-home-screen-widgets`.
- `flutter analyze` is clean (Flutter 3.41.6 / Dart 3.11.4); `flutter test` passed all 62 tests (existing suite plus new finance, snapshot, launch, model, config form, Widgets screen, and l10n/Android resource parity tests).
- `home_widget 0.11.0` on pub.dev does not expose the newer pinned-data parameters; in-app pinning stores `widget.budget.pendingConfig` and applies it to the newly installed unconfigured budget widget on app resume (documented in `research.md`, `plan.md`, and the contract).
- T044 completed: `Android Test Build` runs 52480076590 and 52483554324 succeeded (analyze, tests, arm64 split build, artifact upload, rolling pre-release publish). The first build was rejected by Android because its non-split versionCode 20401 was below the official arm64 v2.4.0 versionCode 204002 (signing key itself matched). The fixed run 52483554324 produced `CheapCheap-2.4.1-test.3-arm64.apk` (versionCode 204012 > 204002, same release certificate), published it as the rolling pre-release `test-latest` (stable `v2.4.0` remains Latest), and delivered it to `/mnt/shared/debian/cheap_cheap/` with its `.sha256` and `LEGGIMI.txt`.
- T045 remains open: no Android device or emulator is attached to this environment; install the delivered APK and run the manual quickstart scenarios on the device for PR validation.
- T046 completed: the test-build workflow (artifact + rolling pre-release `test-latest`) and lower Gradle/Kotlin memory limits are in place; `.github/workflows/android-release-build.yml` was not modified by this feature.
- T047–T050 completed: Pixel 11 reported Budget widget configuration black screen/crash while Month balance worked. Configuration startup now skips notification/timezone sync (`AppState.create(syncNotifications: false)`), avoids pre-first-frame snapshot sync, and falls back to a localized error screen. Run 52517434571 succeeded and delivered `CheapCheap-2.4.1-test.4-arm64.apk` (versionCode 204012, SHA-256 `c5a4a5f72f65b58dd198270baafbcc6b0715614d77620a0432f24556c4fcb2a6`) to `/mnt/shared/debian/cheap_cheap/` and pre-release `test-latest`.
- T051 remains open pending Pixel 11 re-test of the configuration fix; test.5 includes that fix together with the responsive layout changes. If the crash persists, capture the crash logcat (`adb logcat -b crash`) to identify the remaining native/Dart exception.
- T052–T054 completed: the gauge renderer now reserves stroke/padding insets and centers the dial within the bitmap, all widget layouts use centered responsive content containers, and both providers read app-widget options, handle `onAppWidgetOptionsChanged`, and scale text/bitmaps for the available area. Run 52527991040 succeeded (analyze, 83 tests, arm64 split build) and delivered `CheapCheap-2.4.1-test.5-arm64.apk` (versionCode 204012, SHA-256 `5036f3239654e1296294acaf09ceeaba7f8397e40b66135b4f74bf532cb5993b`) to `/mnt/shared/debian/cheap_cheap/` and rolling pre-release `test-latest`; stable `v2.4.0` remains Latest.
- T055 remains open pending Pixel 11 validation of the responsive sizing/centering and unclipped gauge on test.5; T045 and T051 also remain open manual device-validation tasks.

---

## Phase 10: Convergence

**Purpose**: Close the remaining FR-031/SC-013 responsive sizing, centering, and gauge-bounds gaps found against the current implementation after the Pixel 11 resize report.

- [X] T052 Fix `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetGaugeRenderer.kt` gauge geometry with a safe inset derived from stroke width/padding and radius/center computed from the actual bitmap content bounds so the entire semicircular arc, tick marks, needle, and hub stay inside the widget at every size per FR-031, SC-013, US2/AC8 (contradicts)
- [X] T053 Update `android/app/src/main/res/layout/widget_balance.xml`, `android/app/src/main/res/layout/widget_budget.xml`, and `android/app/src/main/res/layout/widget_budget_wide.xml` to centered responsive content containers that scale/adapt text, bar, and gauge to the available widget area instead of top-left fixed stacking per FR-031, SC-013, US1/AC7, US2/AC8, plan decision 11 (partial)
- [X] T054 Update `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BalanceWidgetProvider.kt`, `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/BudgetWidgetProvider.kt`, and shared `WidgetRenderers.kt` helpers to read current `AppWidgetManager` options (min/max width and height, plus API 31+ sizes when available), handle `onAppWidgetOptionsChanged`, and rebuild/update views and bitmaps using actual content dimensions for resize and centering per FR-031, SC-013, plan D10 (partial)
- [X] T055 Validate the updated quickstart responsive sizing/centering scenarios on Pixel 11 after building the fix: both widgets and both Budget representations scale and remain centered at compact, wide, tall, and large sizes, and the fuel-gauge semicircle is never clipped; record outcomes per FR-031, SC-013, plan D10 (missing)

---

## Phase 11: Convergence

**Purpose**: Add the missing widget chooser previews, quick-add balance variant, 1×1 quick-add shortcut, and positive/negative balance emphasis specified by FR-032–FR-035 and plan decisions 12–14.

- [X] T056 Add dedicated static preview layouts (`widget_balance_preview.xml`, `widget_balance_quick_add_preview.xml`, `widget_budget_preview.xml`, `widget_quick_add_preview.xml`), fallback `previewImage` drawables, ARB-generated localized sample strings, light/dark preview colors, and wire provider metadata (`android:previewLayout`/`previewImage`) for all four widgets; extend `tool/sync_widget_strings.dart` and parity tests and use sample values only per FR-034, SC-015, US7, plan D11 (missing)
- [X] T057 Extend `WidgetPalette`/`BalancePeriodSummary`, `WidgetSnapshotBuilder`, `AppTheme`, `WidgetSnapshot.kt`, ARB strings, `BalanceWidgetProvider`/shared renderers, and tests for positive/negative/zero balance emphasis with `positive` color, explicit `+`/`−` signs, up/down vector icons, non-color-only accessible contrast, and sign-aware accessibility text per FR-035, SC-016, US1/AC8, plan D13 (partial)
- [X] T058 Add `BalanceQuickAddWidgetProvider`, `widget_balance_quick_add.xml`, `month_balance_quick_add_widget_info.xml`, manifest receiver, localized strings/preview metadata, and separate tap intents for balance body vs visible "+" affordance per FR-032, SC-014, US6/AC1, plan D12 (missing)
- [X] T059 Add `QuickAddWidgetProvider`, 1×1 `widget_quick_add.xml`, `quick_add_widget_info.xml`, manifest receiver, centered large "+" icon with no visible text, localized accessible "Add expense" description, and preview metadata per FR-033, SC-014, SC-017, US6/AC2, plan D12 (missing)
- [X] T060 Add `cheapcheap://widget/add-expense` to `AppConfig`/`WidgetLaunch`/`resolveWidgetLaunch`, route it in `CheapCheapApp` to the existing `ExpenseFormScreen` with `initialMonth: DateTime.now()` via `AppRouter.showExpenseForm`, and extend launch/routing tests per FR-032, FR-033, SC-014, plan D12 (missing)
- [X] T061 Extend `WidgetBridge`/`HomeWidgetBridge`/`FakeWidgetBridge`, `WidgetSyncService` updates/schedules, `WidgetsScreen` cards/pin actions, and `AndroidManifest.xml` receivers to cover all four widget entries including the new providers per FR-017, FR-032, FR-033, plan D12 (missing)
- [X] T062 Validate the new quickstart scenarios on Pixel 11/API 30 after building the test APK: all four chooser previews visible with sample data/localization/theme, quick-add balance "+" and 1×1 shortcut open Add expense with current month, and positive/negative/zero emphasis works with TalkBack and contrast; record outcomes per FR-032–FR-035, SC-014–SC-017, quickstart (missing)

**Implementation Notes (Phase 11, 2026-12-29):**
- T056–T061 completed: static preview layouts/fallbacks and ARB-generated preview strings for all four widget entries; positive/negative/zero balance emphasis (palette `positive`, `isPositive`, signed amount text, up/down vectors, sign-aware accessibility); `BalanceQuickAddWidgetProvider` and `QuickAddWidgetProvider` with manifests/provider-info/layouts; `cheapcheap://widget/add-expense` routing to the existing Add expense form with current month; bridge/sync/schedule updates and all four `WidgetsScreen` cards/pin actions. `dart analyze` clean and `flutter test` passed all 85 tests.
- Run 52537283692 succeeded (analyze, tests, arm64 split build) and delivered `CheapCheap-2.4.1-test.6-arm64.apk` (versionCode 204012, SHA-256 `1704940f78f00df0bba48d5a55896e7060908c4e319d75b001e99da5a01b7847`) to `/mnt/shared/debian/cheap_cheap/` and rolling pre-release `test-latest`; stable `v2.4.0` remains Latest.
- T062 remains open pending Pixel 11/API 30 manual validation of previews, quick-add widgets, and balance emphasis on test.6; T045, T051, and T055 also remain open manual device-validation tasks.

---

## Phase 12: Convergence

**Purpose**: Fix the widget-tap launch black screen on cold/background app startup specified by FR-036/SC-018 and plan decision 15.

- [X] T063 Add `<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />` to both `MainActivity` and `WidgetConfigurationActivity` in `android/app/src/main/AndroidManifest.xml` so Flutter does not interpret `cheapcheap://widget/...` data URIs as MaterialApp initial routes per FR-036, SC-018, US1/AC7, plan D14 (missing)
- [X] T064 Add an explicit `onGenerateInitialRoutes` in `lib/app.dart` (CheapCheapApp) that always creates the `MainShell` home route for platform launch/intent data while preserving named routes through `onGenerateRoute`, preventing unknown-route throws/black screens per FR-036, SC-018, plan decision 15 (missing)
- [X] T065 Add regression tests: assert disabled deep-link metadata in `test/widget/widget_launch_test.dart` and add `test/widget/app_launch_test.dart` covering cold/background `CheapCheapApp` launch with `FakeWidgetBridge` initial URIs for balance, add-expense, and malformed/unknown data, verifying home/Add expense screens render instead of a blank/black screen per FR-036, SC-018, plan D14 (missing)
- [X] T066 Validate the quickstart cold/background widget-tap launch scenarios (FR-036/SC-018) on Pixel 11 after building the fix: force-stop and background app, tap Month balance, Balance "+", tiny quick-add, and Budget widgets, verify intended destination with no black screen, and confirm normal launcher-icon startup still works (missing)

**Implementation Notes (Phase 12, 2026-12-29):**
- T063–T065 completed: `AndroidManifest.xml` now sets `flutter_deeplinking_enabled=false` on both `MainActivity` and `WidgetConfigurationActivity`; `CheapCheapApp` supplies explicit `onGenerateInitialRoutes` that always builds the `MainShell` home route; regression tests assert manifest metadata and cover cold-start widget URIs (`balance`, `add-expense`, unknown URI) plus platform route-name safety. `dart analyze` clean and `flutter test` passed all 90 tests.
- Run 52550361532 succeeded (analyze, tests, arm64 split build) and delivered `CheapCheap-2.4.1-test.7-arm64.apk` (versionCode 204012, SHA-256 `fb97002c1a2865e6b3ad0dd980c08463b8e0e5b91f224c2270bdc32ad83fbadf`) to `/mnt/shared/debian/cheap_cheap/` and rolling pre-release `test-latest`; stable `v2.4.0` remains Latest.
- T066 remains open pending Pixel 11 validation of the cold/background widget-tap launch fix on test.7; T045, T051, T055, and T062 also remain open manual device-validation tasks.

## Release Close Notes

- 2026-12-29: Marked manual validation tasks complete: T045, T051, T055, T062, T066.
