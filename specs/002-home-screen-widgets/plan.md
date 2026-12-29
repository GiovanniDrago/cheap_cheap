# Implementation Plan: Home Screen Widgets for Balance, Budget, and Quick Actions

**Branch**: `002-home-screen-widgets` | **Date**: 2026-12-28 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/002-home-screen-widgets/spec.md`

## Summary

Add Android home-screen widget entries to CheapCheap: a **Month balance** widget showing the current calendar month's net balance with positive/negative emphasis, a **Month balance with quick-add "+"** variant, a configurable **Budget** widget, and a **tiny 1×1 quick-add expense shortcut**. Each Budget widget can be displayed as a **percentage bar** or a **semicircular fuel-gauge dial with tick marks and a needle/indicator**, turning red with visible alarm signs when spending strictly exceeds the limit. Both balance widgets emphasize positive values with green styling, an explicit "+" sign, and an upward icon, negative values with red styling, an explicit "−" sign, and a downward icon, and zero neutrally, without relying on color alone. Users configure a budget and representation when placing the widget from the launcher and can edit them later from a new Widgets section in Settings; multiple budget widgets are independent. When any widget is resized, its content scales to fit the available launcher area and remains centered; the fuel-gauge semicircle always stays fully inside the widget bounds without clipping. Every widget entry shows a representative static preview (localized and light/dark-aware, with sample data only) in the device widget chooser.

The implementation uses `home_widget ^0.11.0` as the Flutter-to-Android bridge and native `HomeWidgetProvider`/`RemoteViews` widgets in Kotlin (no Compose/Glance UI). All financial rules stay in a single Dart domain layer. Flutter precomputes a versioned, localized `WidgetSnapshot` (current month + next 24 months for balance/monthly budgets; current year + next 2 years for annual budgets) with formatted signed display strings, positive/negative metadata, clamped progress values, accessibility descriptions, and theme palettes; native providers only select the entry matching the current local date and render it. This lets widgets update within one minute of app changes, work offline, and roll over at month/year boundaries without opening the app or starting a background Flutter engine. Tapping opens the home view, the selected budget's stats screen, or the existing Add expense form with the current month preselected for the quick-add entries; Flutter Android automatic deep linking is disabled so widget launch URIs are handled only by `home_widget` and never become invalid `MaterialApp` initial routes.

## Technical Context

**Language/Version**: Dart stable (`sdk: ^3.10.7`), Flutter stable (CI uses `3.41.6`), Kotlin `2.2.20`, Android Gradle Plugin `8.11.1`, Java 17

**Primary Dependencies**: existing `provider`, `intl ^0.20.2`, `shared_preferences ^2.3.2`, `flex_color_scheme ^8.2.0`; new `home_widget ^0.11.0` (BSD-3; brings Jetpack Glance/WorkManager/coroutines transitively but the app uses only its XML `HomeWidgetProvider` and method-channel APIs); Android framework `AppWidgetProvider`, `RemoteViews`, `Canvas` bitmap drawing, `java.time`

**Storage**: existing app `SharedPreferences` (expenses, budgets, settings, etc.) is unchanged and backward compatible; new widget snapshot (`widget.snapshot.v1`) and per-instance configs (`widget.budget.config.<appWidgetId>`) live in the app-private `HomeWidgetPreferences` managed by `home_widget`. No database or network storage; no account required.

**Testing**: `flutter_test` unit tests (shared finance helper parity, snapshot builder with injected clock including signed balance/positive-negative metadata and accessibility, launch routing for add-expense URIs, manifest metadata regression for disabled Flutter deep linking, localization/theme/accessibility, ARB ↔ Android chooser/preview string parity) and Flutter widget tests with a fake `WidgetBridge` for app cold-start routing from widget URIs, Widgets screen (all four entries), configuration form/states; `flutter analyze` and `flutter test` locally or in GitHub Actions CI (Flutter `3.41.6`); native providers, previews, quick-add launches, and Android config/pin/alarm/resize flows validated by the manual device checklist in [quickstart.md](./quickstart.md).

**Target Platform**: Android smartphones, API 30+ (`minSdk = 30`), portrait primary and resizable home-screen widgets on API 30–36+ launchers; iOS/desktop/web out of scope.

**Project Type**: mobile-app (single Flutter project with native Android widget components in `android/app/src/main`)

**Performance Goals**: App changes reflected on widgets within 60 seconds (implementation target: immediate local broadcast, typically < a few seconds); snapshot rebuild under ~100 ms for typical data; native widget update renders from cached snapshot in < 300 ms with no Flutter engine startup; widget reads no network and starts no background Dart isolate.

**Constraints**: Offline-first and no account/network required; single domain layer for financial calculations (no budget/balance math in Kotlin); no hardcoded user-facing strings (both ARB files, Android chooser labels and preview sample strings generated from ARB); Android-only platform metadata; existing persisted app data formats unchanged; no logs of amounts/financial data; exact alarm permission (`SCHEDULE_EXACT_ALARM`) already declared, inexact fallback accepted; no Compose/Glance widgets introduced in app module; resized widget content scales and remains centered within widget bounds, and the fuel-gauge semicircle is never clipped; previews use static sample values only and never expose real user financial data; positive/negative emphasis is not color-only; quick-add widgets open the existing Add expense form and never write data themselves; Flutter automatic Android deep linking is disabled for widget-launch activities and initial app routing always reaches the home shell even if an unknown route arrives; test APKs are built by a GitHub Actions workflow whose build job is read-only and whose publish job only maintains the rolling `test-latest` pre-release without touching stable tags/releases; code, comments, docs, tests in English.

**Scale/Scope**: 4 widget providers (standard balance, balance with quick-add "+", budget with multiple instances, tiny 1×1 quick-add shortcut), 1 configurable FlutterActivity + `configureMain` entrypoint, 1 Settings entry + `WidgetsScreen` + shared budget widget config form, 1 snapshot builder + shared finance calculator, 2 JSON contracts in `HomeWidgetPreferences`; new add-expense launch URI; snapshot horizon 25 months / 3 years; responsive provider handling of app-widget resize options and gauge bounds; 4 preview layouts + fallback preview images; typical local data sizes (dozens of transactions, several budgets).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|---|---|---|
| I. Offline-First, Cloud as an Extension | Widgets read local snapshot only; no account, sign-in, or network; app remains fully usable without widgets; platform failures degrade to placeholder/ignored sync errors | PASS |
| II. Monthly View as the Primary Path | No visual noise added to the monthly view; widget management and config live in Settings/dedicated screens; tapping balance returns to monthly home view; daily flows unchanged | PASS |
| III. Derived and Consistent Statistics | Extract a pure Dart finance helper shared by app and widget snapshot; snapshot values tested to match monthly `Net` and budget progress; Kotlin performs no financial arithmetic; refunds/splits/categories handled identically | PASS |
| IV. Privacy and Security of Financial Data | Data stays in app-private preferences; no network transmission, no amounts/tokens/emails in logs; no secrets added; widgets are read-only and user opts in by placing them; chooser previews use static sample data and never real financial values | PASS |
| V. Controlled Updates and Traceable Releases | No changes to update checker/release pipeline; feature ships through existing signed APK pipeline | PASS |
| VI. English as the Working Language | All code, tests, docs, comments in English; new user-facing text in both `app_en.arb` and `app_it.arb`; Android chooser labels and preview sample strings generated from ARB; no hardcoded widget strings | PASS |
| Technical constraints | New dependency `home_widget` justified in research (maintenance, BSD-3 license, size, offline, avoids hand-rolled channel); existing stack preferred otherwise; persisted models unchanged; new financial helpers have tests; `flutter analyze`/`flutter test` gates in CI | PASS |
| Development workflow / Definition of Done | Tests cover financial logic and UI states; explicit empty/loading/unavailable/no-limit/refresh states; accessibility descriptions and non-color-only alarm; no offline regressions | PASS |

No violations: `Complexity Tracking` is empty.

**Post-design re-evaluation (after Phase 1)**: still PASS. The design keeps all financial calculation in Dart, adds only a justified bridge dependency, does not alter existing persistence formats, localizes all new strings including previews, includes empty/error/accessibility handling and tests, renders resized layouts from existing snapshot data without network or new persisted state, keeps previews/quick-add widgets privacy-safe and read-only, and guarantees widget taps reach the intended destination via the `home_widget` bridge without Flutter deep-link interception.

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
├── app.dart                               # root navigator key, explicit initial home route, widget launch routing (home/budget/Add expense)
├── config.dart                            # existing AppConfig; add widget snapshot/config/provider/launch URI constants
├── domain/
│   └── finance_calculator.dart            # NEW pure monthly net + budget spending/progress rules
├── models/
│   └── widget_models.dart                 # NEW WidgetSnapshot, signed BalancePeriodSummary/positive color, Budget models/config
├── services/
│   ├── widget_bridge.dart                 # NEW abstract bridge + HomeWidget implementation (fake for tests), update/pin/schedule all providers
│   └── widget_sync_service.dart           # NEW fingerprint/debounce listener, snapshot build/save, provider updates, boundary schedules
├── state/
│   └── app_state.dart                     # reuse finance calculator; keep existing persistence API unchanged
├── theme/
│   └── app_theme.dart                     # NEW extracted light/dark theme builder + palette extraction (incl. positive color)
├── widget/
│   ├── widget_configure_main.dart         # NEW configuration app UI launched by configureMain in lib/main.dart
│   └── widget_launch.dart                 # NEW URI decoding/routing for balance, budget, add-expense taps
├── ui/
│   ├── settings_screen.dart               # add Widgets entry
│   ├── widgets_screen.dart                # NEW all four widget types, pin actions/instructions, installed budget widgets list/edit
│   ├── budgets_screen.dart                # existing; optionally reused in empty-state path
│   └── widgets/
│       ├── budget_widget_config_form.dart # NEW shared budget/style configuration form
│       └── month_year_picker_dialog.dart  # existing
└── l10n/
    ├── app_en.arb                         # new widget/preview/quick-add/positive-negative strings (English)
    └── app_it.arb                         # new widget/preview/quick-add/positive-negative strings (Italian)

tool/
└── sync_widget_strings.dart               # NEW generator: ARB widget label/description/preview sample keys -> Android strings.xml

android/app/src/main/
├── AndroidManifest.xml                    # receivers for all 4 providers, config activity, scheduled receiver, MainActivity LAUNCH filter, flutter_deeplinking_enabled=false metadata
├── kotlin/com/takasu/cheapcheap/
│   ├── MainActivity.kt                    # existing FlutterActivity; widget launch handled by home_widget, not Flutter deep links
│   ├── WidgetConfigurationActivity.kt     # NEW FlutterActivity -> configureMain
│   └── widget/
│       ├── WidgetSnapshot.kt              # NEW JSON parser/data classes (incl. positive color/signed balance; no finance math)
│       ├── BalanceWidgetProvider.kt       # balance widget (positive/negative emphasis + centered layout)
│       ├── BalanceQuickAddWidgetProvider.kt # NEW balance + "+" widget with separate balance/add-expense tap targets
│       ├── QuickAddWidgetProvider.kt      # NEW 1×1 quick-add shortcut (large centered "+")
│       ├── BudgetWidgetProvider.kt        # budget widget (bar/gauge)
│       ├── WidgetRenderers.kt             # shared RemoteViews text/theme/background/click/positive-negative helpers
│       ├── BudgetGaugeRenderer.kt         # Canvas bitmap dial/needle and bar rendering
│       └── WidgetPreviews.kt              # preview sample layouts/fallback image resources (static, no user data)
└── res/
    ├── layout/widget_balance.xml, widget_balance_quick_add.xml, widget_quick_add.xml, widget_budget.xml, widget_budget_wide.xml
    ├── layout/widget_balance_preview.xml, widget_balance_quick_add_preview.xml, widget_quick_add_preview.xml, widget_budget_preview.xml
    ├── xml/month_balance_widget_info.xml, month_balance_quick_add_widget_info.xml, quick_add_widget_info.xml, budget_widget_info.xml
    ├── drawable/widget_background.xml, widget_warning.xml, widget_trend_up.xml, widget_trend_down.xml, widget_add_expense.xml, widget_quick_add_background.xml, preview fallback drawables
    ├── values/strings.xml                 # widget chooser labels/descriptions + preview sample strings (generated from ARB)
    ├── values-it/strings.xml              # Italian equivalents (generated from ARB)
    ├── values/colors.xml, values-night/colors.xml # preview/static widget colors for light/dark
    └── values/styles.xml                  # existing; reuse/extend as needed

test/
├── support/fake_widget_bridge.dart        # NEW in-memory WidgetBridge fake
├── state/app_state_config_startup_test.dart # NEW config-isolate startup/notification-skip test
├── domain/finance_calculator_test.dart    # NEW parity tests for monthly net and budget spending
├── models/widget_models_test.dart         # NEW widget model/representation invariant tests
├── widget/widget_launch_test.dart         # NEW widget tap URI routing tests + Android manifest deep-link metadata regression
├── widget/app_launch_test.dart            # NEW cold/background CheapCheapApp launch routing tests with FakeWidgetBridge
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
5. **Update pipeline**: `WidgetSyncService` listens to `AppState` with a relevant-field fingerprint and ~300 ms debounce, serializes snapshot writes, updates data-bearing providers (standard balance, balance quick-add, budget) and refreshes the static quick-add shortcut on locale/theme sync, and schedules all upcoming month/year boundary instants via `scheduleWidgetUpdates` for balance variants and budget; manifest registers `HomeWidgetScheduledUpdateReceiver`; `updatePeriodMillis=1800000` provides a periodic fallback; initial sync runs on startup and resume.
6. **Tap routing**: `home_widget` launch URIs `cheapcheap://widget/balance`, `cheapcheap://widget/budget?widgetId=<id>`, and `cheapcheap://widget/add-expense` with `MainActivity` `LAUNCH` intent filter; balance opens monthly home, budget opens `BudgetStatsScreen` when the referenced budget is enabled (otherwise home), add-expense opens the existing `ExpenseFormScreen` with the current month preselected. Balance quick-add root opens home while its "+" opens add-expense; tiny quick-add root opens add-expense directly.
7. **Theme/localization/accessibility**: Extract shared theme builder to produce light/dark palettes in snapshot including an accessible positive/success color; add all strings to both ARB files, generate Android widget chooser labels/descriptions and static preview sample strings from ARB via `tool/sync_widget_strings.dart` and verify parity in tests; root widget `contentDescription` uses snapshot accessibility text with positive/negative/zero announcement; over-budget and balance emphasis include icons/signs/text, not color alone.
8. **Tests**: Dart unit tests cover financial parity, period horizon/rollover, disabled/deleted budgets, no-limit, exactly-100% vs over-budget, signed balance formatting/positive-negative-zero metadata and accessibility, quick-add launch URI decoding/routing, localization/currency/theme; widget tests cover Widgets screen (all four widget entries)/config form/empty/cancel/accessibility with a fake bridge; manual quickstart covers native layouts, chooser previews, quick-add launches, launcher config/pinning, reboot, alarms, TalkBack, resize, and offline behavior.
9. **Test build workflow**: Add `.github/workflows/android-test-build.yml`, triggered by `workflow_dispatch` and pushes to `002-home-screen-widgets`. The build job has `contents: read`, runs analyze/tests, computes a test version above the latest `vX.Y.Z` tag (with arm64 versionCode using the release ABI formula `base*10+2`), builds an arm64 split release-signed APK using existing keystore secrets, and uploads the APK + SHA-256 with `actions/upload-artifact@v4` (14-day retention). A separate publish job (`contents: write`) updates only the rolling pre-release with tag `test-latest` (not matching `v*`, so the stable release workflow is not triggered; `--prerelease --latest=false`), never modifying stable releases. Lower Gradle/Kotlin memory limits in `android/gradle.properties` so CI and local builds stay within moderate RAM.
10. **Budget configuration startup hardening (Pixel 11 validation)**: Skip notification rescheduling in the configuration isolate (`AppState.create(syncNotifications: false)`), do not run snapshot sync before the first frame, and wrap `runWidgetConfigurationApp` in a localized error fallback. See research D9 and tasks T047–T051.
11. **Responsive widget sizing and gauge bounds (FR-031/SC-013)**: Make all widgets use centered content containers instead of top-aligned child stacks. Providers read current app-widget options (min/max width and height, plus API 31+ size options when available) and rebuild views on `onAppWidgetOptionsChanged` so content scales with the launcher cell instead of remaining fixed at the top-left. `BudgetGaugeRenderer` computes the dial center, radius, and stroke inset from the actual bitmap bounds with padding on every side (including half the stroke width) so the entire semicircular arc, tick marks, and needle stay inside the bitmap and `fitCenter` view at compact, wide, and tall sizes; the percentage bar uses the available content width. No snapshot schema, routing, taps, or financial calculations change. See research D10 and quickstart resize checks.
12. **Representative widget chooser previews (FR-034/SC-015)**: Replace the runtime widget layouts as `previewLayout` targets with dedicated static preview layouts for all four providers (`*_preview.xml`) that have explicit opaque/rounded backgrounds, localized sample content from ARB-generated string resources, and light/dark resource colors. Provide static `previewImage` fallback drawables for hosts that do not use `previewLayout` (API 30). Previews use sample values only and never read the snapshot or user data. See research D11.
13. **Quick-add balance variant and tiny quick-add widget (FR-032/FR-033/SC-014/SC-017)**: Add `BalanceQuickAddWidgetProvider` and `QuickAddWidgetProvider` with dedicated provider-info XML, layouts, string resources, previews, manifest receivers, and bridge update/pin methods. The balance variant renders the current-month signed balance plus a visible "+" affordance; the balance body keeps the balance URI, while "+" uses the new `cheapcheap://widget/add-expense` URI. The tiny 1×1 widget renders a large centered "+" icon with no visible text and uses the same add-expense URI plus a localized accessibility description. `WidgetLaunch` gains an `addExpense` kind; `CheapCheapApp` routes it to `AppRouter.showExpenseForm` with `initialMonth: DateTime.now()`. `WidgetsScreen` exposes add/pin controls for all four entries and `WidgetSyncService` updates the new providers. See research D12.
14. **Positive/negative balance emphasis (FR-035/SC-016)**: Extend `WidgetPalette` with an accessible `positive` color (light/dark tuned) and `BalancePeriodSummary` with positive/negative/zero classification; generate signed display text (`+` prefix for positive, explicit `−` for negative, neutral zero) and localized accessible descriptions announcing positive/negative/zero. Native balance providers apply green/red foregrounds plus upward/downward vector icons and visible signs, keeping contrast in light/dark and never relying on color alone; both standard and quick-add balance widgets use the same renderer/helper. Update Dart/Kotlin snapshot parsing with backward-safe defaults and existing snapshot tests. See research D13.
15. **Widget-tap launch routing hardening (FR-036/SC-018)**: Disable Flutter's automatic Android deep-link handling for `MainActivity` (and `WidgetConfigurationActivity` for consistency) with `flutter_deeplinking_enabled=false` metadata, so the widget PendingIntent data URI (`cheapcheap://widget/...`) is not converted into an invalid `MaterialApp` initial route. Keep widget navigation exclusively in the Dart `HomeWidgetBridge`/`WidgetLaunch` pipeline; add an explicit `onGenerateInitialRoutes` in `CheapCheapApp` that always creates the `MainShell` home route (unknown platform routes cannot throw/black-screen), while named routes remain available through `onGenerateRoute`. Add manifest metadata and cold/background widget-launch widget tests plus quickstart regression steps. See research D14.

## Complexity Tracking

> No constitution violations. No complexity to justify.
