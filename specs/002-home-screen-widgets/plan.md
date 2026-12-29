# Implementation Plan: Home Screen Widgets for Balance and Budget

**Branch**: `002-home-screen-widgets` | **Date**: 2026-12-28 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/002-home-screen-widgets/spec.md`

## Summary

Add two Android home-screen widget types to CheapCheap: a **Month balance** widget showing the current calendar month's net balance, and a configurable **Budget** widget showing one user-selected enabled budget per widget instance. Each Budget widget can be displayed as a **percentage bar** or a **semicircular fuel-gauge dial with tick marks and a needle/indicator**, turning red with visible alarm signs when spending strictly exceeds the limit. Users configure a budget and representation when placing the widget from the launcher and can edit them later from a new Widgets section in Settings; multiple budget widgets are independent. When any widget is resized, its content scales to fit the available launcher area and remains centered; the fuel-gauge semicircle always stays fully inside the widget bounds without clipping.

The implementation uses `home_widget ^0.11.0` as the Flutter-to-Android bridge and native `HomeWidgetProvider`/`RemoteViews` widgets in Kotlin (no Compose/Glance UI). All financial rules stay in a single Dart domain layer. Flutter precomputes a versioned, localized `WidgetSnapshot` (current month + next 24 months for balance/monthly budgets; current year + next 2 years for annual budgets) with formatted display strings, clamped progress values, accessibility descriptions, and theme palettes; native providers only select the entry matching the current local date and render it. This lets widgets update within one minute of app changes, work offline, and roll over at month/year boundaries without opening the app or starting a background Flutter engine. Tapping opens the home view or the selected budget's stats screen.

## Technical Context

**Language/Version**: Dart stable (`sdk: ^3.10.7`), Flutter stable (CI uses `3.41.6`), Kotlin `2.2.20`, Android Gradle Plugin `8.11.1`, Java 17

**Primary Dependencies**: existing `provider`, `intl ^0.20.2`, `shared_preferences ^2.3.2`, `flex_color_scheme ^8.2.0`; new `home_widget ^0.11.0` (BSD-3; brings Jetpack Glance/WorkManager/coroutines transitively but the app uses only its XML `HomeWidgetProvider` and method-channel APIs); Android framework `AppWidgetProvider`, `RemoteViews`, `Canvas` bitmap drawing, `java.time`

**Storage**: existing app `SharedPreferences` (expenses, budgets, settings, etc.) is unchanged and backward compatible; new widget snapshot (`widget.snapshot.v1`) and per-instance configs (`widget.budget.config.<appWidgetId>`) live in the app-private `HomeWidgetPreferences` managed by `home_widget`. No database or network storage; no account required.

**Testing**: `flutter_test` unit tests (shared finance helper parity, snapshot builder with injected clock, localization/theme/accessibility, ARB ↔ Android label parity) and Flutter widget tests with a fake `WidgetBridge` for Widgets screen/configuration form/states; `flutter analyze` and `flutter test` locally or in GitHub Actions CI (Flutter `3.41.6`); native providers and Android config/pin/alarm/resize flows validated by the manual device checklist in [quickstart.md](./quickstart.md).

**Target Platform**: Android smartphones, API 30+ (`minSdk = 30`), portrait primary and resizable home-screen widgets on API 30–36+ launchers; iOS/desktop/web out of scope.

**Project Type**: mobile-app (single Flutter project with native Android widget components in `android/app/src/main`)

**Performance Goals**: App changes reflected on widgets within 60 seconds (implementation target: immediate local broadcast, typically < a few seconds); snapshot rebuild under ~100 ms for typical data; native widget update renders from cached snapshot in < 300 ms with no Flutter engine startup; widget reads no network and starts no background Dart isolate.

**Constraints**: Offline-first and no account/network required; single domain layer for financial calculations (no budget/balance math in Kotlin); no hardcoded user-facing strings (both ARB files, Android chooser labels generated from ARB); Android-only platform metadata; existing persisted app data formats unchanged; no logs of amounts/financial data; exact alarm permission (`SCHEDULE_EXACT_ALARM`) already declared, inexact fallback accepted; no Compose/Glance widgets introduced in app module; resized widget content scales and remains centered within widget bounds, and the fuel-gauge semicircle is never clipped; test APKs are built by a GitHub Actions workflow whose build job is read-only and whose publish job only maintains the rolling `test-latest` pre-release without touching stable tags/releases; code, comments, docs, tests in English.

**Scale/Scope**: 2 widget providers (1 balance, 1 budget, multiple budget instances), 1 configurable FlutterActivity + `configureMain` entrypoint, 1 Settings entry + `WidgetsScreen` + shared budget widget config form, 1 snapshot builder + shared finance calculator, 2 JSON contracts in `HomeWidgetPreferences`; snapshot horizon 25 months / 3 years; responsive provider handling of app-widget resize options and gauge bounds; typical local data sizes (dozens of transactions, several budgets).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|---|---|---|
| I. Offline-First, Cloud as an Extension | Widgets read local snapshot only; no account, sign-in, or network; app remains fully usable without widgets; platform failures degrade to placeholder/ignored sync errors | PASS |
| II. Monthly View as the Primary Path | No visual noise added to the monthly view; widget management and config live in Settings/dedicated screens; tapping balance returns to monthly home view; daily flows unchanged | PASS |
| III. Derived and Consistent Statistics | Extract a pure Dart finance helper shared by app and widget snapshot; snapshot values tested to match monthly `Net` and budget progress; Kotlin performs no financial arithmetic; refunds/splits/categories handled identically | PASS |
| IV. Privacy and Security of Financial Data | Data stays in app-private preferences; no network transmission, no amounts/tokens/emails in logs; no secrets added; widgets are read-only and user opts in by placing them | PASS |
| V. Controlled Updates and Traceable Releases | No changes to update checker/release pipeline; feature ships through existing signed APK pipeline | PASS |
| VI. English as the Working Language | All code, tests, docs, comments in English; new user-facing text in both `app_en.arb` and `app_it.arb`; Android chooser labels generated from ARB; no hardcoded widget strings | PASS |
| Technical constraints | New dependency `home_widget` justified in research (maintenance, BSD-3 license, size, offline, avoids hand-rolled channel); existing stack preferred otherwise; persisted models unchanged; new financial helpers have tests; `flutter analyze`/`flutter test` gates in CI | PASS |
| Development workflow / Definition of Done | Tests cover financial logic and UI states; explicit empty/loading/unavailable/no-limit/refresh states; accessibility descriptions and non-color-only alarm; no offline regressions | PASS |

No violations: `Complexity Tracking` is empty.

**Post-design re-evaluation (after Phase 1)**: still PASS. The design keeps all financial calculation in Dart, adds only a justified bridge dependency, does not alter existing persistence formats, localizes all new strings, includes empty/error/accessibility handling and tests, and renders resized layouts from existing snapshot data without network or new persisted state.

## Project Structure

### Documentation (this feature)

```text
specs/002-home-screen-widgets/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   └── home-widget-contract.md   # Phase 1 output
└── tasks.md             # /speckit.tasks output (not created here)
```

### Source Code (repository root)

```text
.github/
└── workflows/
    ├── android-release-build.yml          # existing stable release pipeline (unchanged)
    ├── flutter-check.yml                  # existing analyze/test CI (unchanged)
    └── android-test-build.yml             # NEW test APK workflow (artifact + rolling pre-release)

android/
└── gradle.properties                     # lower Gradle/Kotlin daemon memory limits for reliable builds

lib/
├── main.dart                              #  widget sync/launch init + @pragma('vm:entry-point') configureMain entrypoint
├── app.dart                               # root navigator key, shared theme builder, widget launch routing hook
├── config.dart                            # existing AppConfig; add widget snapshot/config key constants
├── domain/
│   └── finance_calculator.dart            # NEW pure monthly net + budget spending/progress rules
├── models/
│   └── widget_models.dart                 # NEW WidgetSnapshot, BalancePeriodSummary, Budget snapshot/entry, BudgetWidgetConfiguration
├── services/
│   ├── widget_bridge.dart                 # NEW abstract bridge + HomeWidget implementation (fake for tests)
│   └── widget_sync_service.dart           # NEW fingerprint/debounce listener, snapshot build/save, provider updates, boundary schedules
├── state/
│   └── app_state.dart                     # reuse finance calculator; keep existing persistence API unchanged
├── theme/
│   └── app_theme.dart                     # NEW extracted light/dark theme builder + palette extraction for widgets
├── widget/
│   ├── widget_configure_main.dart         # NEW configuration app UI launched by configureMain in lib/main.dart
│   └── widget_launch.dart                 # NEW URI decoding/routing for widget taps
├── ui/
│   ├── settings_screen.dart               # add Widgets entry
│   ├── widgets_screen.dart                # NEW widget types, pin actions/instructions, installed budget widgets list/edit
│   ├── budgets_screen.dart                # existing; optionally reused in empty-state path
│   └── widgets/
│       ├── budget_widget_config_form.dart # NEW shared budget/style configuration form
│       └── month_year_picker_dialog.dart  # existing
└── l10n/
    ├── app_en.arb                         # new widget strings (English)
    └── app_it.arb                         # new widget strings (Italian)

tool/
└── sync_widget_strings.dart               # NEW generator: ARB widget label keys -> Android strings.xml

android/app/src/main/
├── AndroidManifest.xml                    # receivers, config activity, scheduled update receiver, MainActivity LAUNCH filter
├── kotlin/com/takasu/cheapcheap/
│   ├── MainActivity.kt                    # existing; launch mode/filter verification
│   ├── WidgetConfigurationActivity.kt     # NEW FlutterActivity -> configureMain
│   └── widget/
│       ├── WidgetSnapshot.kt              # NEW JSON parser/data classes (no finance math)
│       ├── BalanceWidgetProvider.kt       # NEW HomeWidgetProvider for balance
│       ├── BudgetWidgetProvider.kt        # NEW HomeWidgetProvider for budget
│       ├── WidgetRenderers.kt             # NEW shared RemoteViews text/theme/background/click helpers
│       └── BudgetGaugeRenderer.kt         # NEW Canvas bitmap dial/needle and bar rendering
└── res/
    ├── layout/widget_balance.xml, widget_budget.xml (+ compact/wide variants)
    ├── xml/month_balance_widget_info.xml, budget_widget_info.xml
    ├── drawable/widget_background.xml, widget_warning.xml, (other vector icons)
    ├── values/strings.xml                 # widget chooser labels/descriptions (generated from ARB)
    ├── values-it/strings.xml              # Italian equivalents (generated from ARB)
    └── values/colors.xml, values/styles.xml # existing; reuse/extend as needed

test/
├── support/fake_widget_bridge.dart        # NEW in-memory WidgetBridge fake
├── state/app_state_config_startup_test.dart # NEW config-isolate startup/notification-skip test
├── domain/finance_calculator_test.dart    # NEW parity tests for monthly net and budget spending
├── models/widget_models_test.dart         # NEW widget model/representation invariant tests
├── widget/widget_launch_test.dart         # NEW widget tap URI routing tests
├── widget/widget_instances_test.dart      # NEW per-instance config isolation tests
├── widget/widget_snapshot_builder_test.dart # NEW horizon/rollover/localization/state tests
├── ui/screens/widgets_screen_test.dart    # NEW UI tests with fake bridge
├── ui/screens/budget_widget_config_form_test.dart # NEW form/empty/unavailable/cancel tests
└── l10n/widget_strings_parity_test.dart   # NEW ARB both locales + Android labels parity
```

**Structure Decision**: Single Flutter project. Domain logic stays in `lib/domain/`, shared widget snapshot/config models in `lib/models/`, platform-facing code behind `lib/services/widget_bridge.dart`, UI under `lib/ui/`, separate widget entrypoint under `lib/widget/` (kept reachable from `main.dart` for AOT tree shaking). Native Android widget sources live in `android/app/src/main/kotlin/com/takasu/cheapcheap/widget/` with resources under `android/app/src/main/res/`; tests mirror source layout under `test/`.

## Design Decisions Summary

Full trade-offs are recorded in [research.md](./research.md); the external interface contract is in [contracts/home-widget-contract.md](./contracts/home-widget-contract.md); the persisted schema is in [data-model.md](./data-model.md).

1. **Bridge dependency**: Add `home_widget ^0.11.0` behind an injectable `WidgetBridge`; avoids hand-rolling ActivityResult, alarm, pin-callback, and reboot logic while staying offline and BSD-3.
2. **Native widgets**: Use Kotlin `HomeWidgetProvider` + `RemoteViews` XML, not Glance/Compose or Flutter-rendered screenshots; draw the semicircular tick-mark/needle gauge to a `Bitmap` with Android `Canvas`.
3. **Single Dart domain layer + precomputed snapshot**: Extract shared pure Dart finance helpers (monthly net, budget spending/progress) and reuse them in `AppState`, monthly stats, and `WidgetSnapshotBuilder`. Snapshot entries cover 25 months / 3 years with localized strings, clamped progress, over-budget flags, accessibility text, and light/dark palettes; native providers only pick entries by current local date and render.
4. **Configuration**: Dedicated `WidgetConfigurationActivity` (`configureMain` entrypoint) opens a localized form when adding a Budget widget and on reconfigure; Save writes per-instance JSON config and calls `finishHomeWidgetConfigure()`, Cancel/back leaves `RESULT_CANCELED`. In-app Settings → Widgets lists installed budget widgets and edits them with the same form; pinning from the app uses `requestPinWidget` plus a transient `widget.budget.pendingConfig` key applied to the new widget on resume (the published `home_widget 0.11.0` API lacks newer pinned-data parameters), otherwise shows launcher instructions.
5. **Update pipeline**: `WidgetSyncService` listens to `AppState` with a relevant-field fingerprint and ~300 ms debounce, serializes snapshot writes, updates both providers, and schedules all upcoming month/year boundary instants via `scheduleWidgetUpdates`; manifest registers `HomeWidgetScheduledUpdateReceiver`; `updatePeriodMillis=1800000` provides a periodic fallback; initial sync runs on startup and resume.
6. **Tap routing**: `home_widget` launch URIs `cheapcheap://widget/balance` and `cheapcheap://widget/budget?widgetId=<id>` with `MainActivity` `LAUNCH` intent filter; balance opens monthly home, budget opens `BudgetStatsScreen` when the referenced budget is enabled, otherwise home.
7. **Theme/localization/accessibility**: Extract shared theme builder to produce light/dark palettes in snapshot; add all strings to both ARB files, generate Android widget chooser labels from ARB via `tool/sync_widget_strings.dart` and verify parity in tests; root widget `contentDescription` uses snapshot accessibility text; over-budget state includes warning icon/text, not color alone.
8. **Tests**: Dart unit tests cover financial parity, period horizon/rollover, disabled/deleted budgets, no-limit, exactly-100% vs over-budget, localization/currency/theme; widget tests cover Widgets screen/config form/empty/cancel/accessibility with a fake bridge; manual quickstart covers native layouts, launcher config/pinning, reboot, alarms, TalkBack, and offline behavior.
9. **Test build workflow**: Add `.github/workflows/android-test-build.yml`, triggered by `workflow_dispatch` and pushes to `002-home-screen-widgets`. The build job has `contents: read`, runs analyze/tests, computes a test version above the latest `vX.Y.Z` tag (with arm64 versionCode using the release ABI formula `base*10+2`), builds an arm64 split release-signed APK using existing keystore secrets, and uploads the APK + SHA-256 with `actions/upload-artifact@v4` (14-day retention). A separate publish job (`contents: write`) updates only the rolling pre-release with tag `test-latest` (not matching `v*`, so the stable release workflow is not triggered; `--prerelease --latest=false`), never modifying stable releases. Lower Gradle/Kotlin memory limits in `android/gradle.properties` so CI and local builds stay within moderate RAM.
10. **Budget configuration startup hardening (Pixel 11 validation)**: Skip notification rescheduling in the configuration isolate (`AppState.create(syncNotifications: false)`), do not run snapshot sync before the first frame, and wrap `runWidgetConfigurationApp` in a localized error fallback. See research D9 and tasks T047–T051.
11. **Responsive widget sizing and gauge bounds (FR-031/SC-013)**: Make both widget layouts use centered content containers instead of top-aligned child stacks. Providers read current app-widget options (min/max width and height, plus API 31+ size options when available) and rebuild views on `onAppWidgetOptionsChanged` so content scales with the launcher cell instead of remaining fixed at the top-left. `BudgetGaugeRenderer` computes the dial center, radius, and stroke inset from the actual bitmap bounds with padding on every side (including half the stroke width) so the entire semicircular arc, tick marks, and needle stay inside the bitmap and `fitCenter` view at compact, wide, and tall sizes; the percentage bar uses the available content width. No snapshot schema, routing, taps, or financial calculations change. See research D10 and quickstart resize checks.

## Complexity Tracking

> No constitution violations. No complexity to justify.
