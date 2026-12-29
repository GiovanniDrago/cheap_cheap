# Phase 0 Research: Home Screen Widgets for Balance and Budget

**Feature**: 002-home-screen-widgets
**Date**: 2026-12-28

## Problem statement

The app needs Android home-screen widgets for (1) the current calendar month's net balance and (2) one user-selected budget per widget instance, shown as either a percentage bar or a semicircular fuel-gauge dial with tick marks and a needle/indicator. Budget widgets must be configurable before placement, support multiple independent instances, update automatically when app data changes, roll over at month/year boundaries without opening the app, stay offline-first, and turn red with alarm signs when spending exceeds the limit strictly (`spent > limit`).

## Evidence collected from the repository

- Single Flutter project with Android target only (`android/`; no `ios/` directory). CI uses Flutter `3.41.6` (`.github/workflows/flutter-check.yml`, `android-release-build.yml`); Dart SDK constraint is `^3.10.7`.
- Android configuration: `applicationId`/namespace `com.takasu.cheapcheap`, `minSdk = 30`, AGP `8.11.1`, Kotlin `2.2.20`, Java 17. There is no Compose setup or Jetpack Glance usage in the app module.
- `MainActivity` is a plain `FlutterActivity`. The manifest already declares `INTERNET`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and `SCHEDULE_EXACT_ALARM`.
- Local data lives in `SharedPreferences` through `StorageService`; models are JSON-compatible (`Expense`, `Budget`, `Settings`). `AppState` owns all mutations and calls `_persist()` plus `notifyListeners()`.
- Existing derived logic:
  - Monthly statistics totals are computed in `monthly_stats_screen.dart` (`_MonthlyTotals.fromAllocations`: ignore refunded allocations, income sum minus expense sum) from `AppState.expenseAllocationsForMonth`.
  - Budget spending is computed in `AppState.calculateBudgetSpent` (monthly = current calendar month; annual = current calendar year; exclude refunded and income allocations; filter by selected categories, or all categories when empty).
  - Payment splits have 2–24 installments (`Expense.allocations()`); recurring metadata is stored on expenses but allocations are not expanded into recurring entries by the current app.
- There is no Flutter/Dart SDK installed on the development VM, so `flutter analyze` and `flutter test` run in GitHub Actions as the quality gate.
- Existing tests are widget tests under `test/ui/` and `test/widget_test.dart`; `flutter_test` is the only test dependency.

## External research: `home_widget` and Android home-screen widgets

- `home_widget` latest stable is `0.11.0` (published 2026-12-14, BSD-3-Clause), requiring Dart `>=3.10.0` and Flutter `>=3.38.1` — compatible with this project's SDK and CI Flutter version.
- Since `0.9.1`, `home_widget` supports configurable Android widgets: a dedicated `FlutterActivity` with a second Dart entry point (`configureMain`), `HomeWidget.initiallyLaunchedFromHomeWidgetConfigure()`, per-widget keys, and `HomeWidget.finishHomeWidgetConfigure()`. The plugin sets the configuration activity result to `RESULT_CANCELED` until `finishHomeWidgetConfigure()` is called, so cancelling/back leaves the widget unplaced.
- `HomeWidget.scheduleWidgetUpdates` schedules `AlarmManager` broadcasts for exact future instants; it uses exact alarms only when the app holds `SCHEDULE_EXACT_ALARM` (already declared) and falls back to inexact alarms otherwise. It requires the plugin's non-exported `HomeWidgetScheduledUpdateReceiver` in the app manifest with `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, and `SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` to survive reboot/updates. Times are absolute instants, so timezone/DST drift must be covered by another update trigger.
- `HomeWidget.requestPinWidget` supports in-app pinning on API 26+ launchers and can store initial per-instance data via `androidPinnedDataKeyPrefix` + `androidPinnedData` for a pinned widget (the plugin's pinned receiver stores it under `<prefix><appWidgetId>`).
- `HomeWidget.getInstalledWidgets()` returns installed instances with `androidWidgetId`, `androidClassName`, and label, allowing an in-app list of configured widgets.
- `HomeWidget.launches` / `initialLaunch` decode widget tap URIs from `HomeWidgetLaunchIntent` intents (`es.antonborri.home_widget.action.LAUNCH`).
- For Android XML widgets, `HomeWidgetProvider` exposes the plugin's `HomeWidgetPreferences` to `onUpdate`; `HomeWidget.saveWidgetData` stores strings/primitives there.
- `home_widget` 0.11.0 brings Jetpack Glance 1.2.0, WorkManager, and coroutines transitively (minSdk 23, below the project's minSdk 30), but XML `RemoteViews` widgets remain supported and do not require enabling Compose in the app module.
- Android `RemoteViews` does not provide an arc/needle widget. Custom gauge rendering requires drawing a `Bitmap` with `Canvas` in Kotlin and setting it on an `ImageView` via `setImageViewBitmap`. Horizontal bars can use a `ProgressBar` or a similarly drawn bitmap. `minSdk 30` provides `java.time` (`YearMonth`, `Year`) for period selection.
- Android widget chooser labels (`android:label` in `appwidget-provider`) must be Android string resources; Flutter ARB files are not compiled into Android resources. A small generator/parity test is needed so ARB remains the canonical source.

## Decisions

### D1 — Use `home_widget: ^0.11.0` as the platform bridge

**Decision**: Add `home_widget: ^0.11.0` to `pubspec.yaml` and wrap calls behind an injectable `WidgetBridge` abstraction.

**Rationale**: It is a maintained BSD-3 plugin whose API covers every platform interaction this feature needs (configurable activity flow, per-widget storage, provider broadcast updates, scheduled boundary updates with reboot re-arm, widget pinning with initial data, installed-widget discovery, launch URI decoding). The existing stack has no widget bridge; hand-rolling equivalent Kotlin/Flutter channels would duplicate subtle activity-result, alarm, and reboot logic. The plugin makes no network calls and works offline.

**Alternatives considered**:
- *Hand-written MethodChannel + Kotlin plugin*: rejected for maintenance and lifecycle risk (config activity result, pin callback receiver, alarm reboot handling, method-channel serialization).
- *`home_widget_generator`/`home_widget_cli` + Jetpack Glance*: rejected because the app has no Compose setup and the custom semicircular gauge still needs custom drawing; codegen adds a build-time toolchain and generated native sources for limited benefit. The hand-written XML widget path is smaller and easier to test against existing Android conventions.
- *Use `renderFlutterWidget` to snapshot a Flutter widget*: rejected because it requires a running Flutter engine/rendering pass for updates, complicates background/boundary rendering, and produces raster images that can bloat storage and blur on resize.

### D2 — Native Android XML widgets with Canvas-drawn gauge

**Decision**: Implement two `HomeWidgetProvider` subclasses in Kotlin with `RemoteViews` XML layouts:
- `BalanceWidgetProvider` (`widget_balance.xml`) for the month balance widget.
- `BudgetWidgetProvider` (`widget_budget.xml`, with compact/wide layout variants) for budget widgets.
- The fuel gauge is drawn in Kotlin (`Canvas`): semicircular arc with tick marks, needle/indicator rotating from empty (0%) to full (100%), red coloring and a warning icon/text when over budget. The percentage bar uses a native horizontal progress indicator and the same red/warning treatment. All text, amounts, percentages, labels, and colors come from the precomputed snapshot; native code only selects the current period entry and draws it.

**Rationale**: XML widgets render immediately without starting a Flutter engine and work when the app process is dead. A native Canvas bitmap gives exact control over the requested car-fuel-gauge look and stays lightweight. No Compose/Glance stack is introduced into the app module.

**Alternatives considered**:
- *Glance widget*: would introduce Compose compiler/plugin setup and still need `ImageProvider`/bitmap or custom drawable for the semicircular needle; more build surface for no functional gain.
- *Native calculation in Kotlin*: rejected to preserve the single Dart domain layer and avoid drift from app totals (Constitution III).

### D3 — Dart-computed period snapshot for offline rollover and a single domain layer

**Decision**: Add a pure Dart domain helper for monthly net and budget spending/progress, used by both existing app logic and a `WidgetSnapshotBuilder`. On every relevant data/theme/locale change (debounced, fingerprinted), on app start and resume, the builder computes a compact `WidgetSnapshot` JSON containing precomputed, localized entries for:
- balance for the current month plus the next 24 months (25 month entries);
- each enabled monthly budget for the current month plus the next 24 months (25 entries);
- each enabled annual budget for the current year plus the next 2 calendar years (3 year entries).

The snapshot is saved as a single string key (`widget.snapshot.v1`) through `home_widget`. Native providers select the entry matching the device's current local date; if no entry exists (snapshot missing, schema incompatible, or horizon expired) they show a localized refresh/placeholder state. A `WidgetSnapshot` schema version guards future changes.

**Rationale**: Only Dart computes money metrics, satisfying Constitution III and the tests requirement. Precomputed future periods let widgets advance across month and year boundaries while the app is closed, with no background Flutter engine, no duplicate Kotlin math, and no network. The 25-month horizon covers the app's 24-payment split range plus margin; regenerating on app open keeps it fresh. Typical snapshot size is small (tens of KB for normal budget counts).

**Alternatives considered**:
- *Native provider reads expenses/budgets from `FlutterSharedPreferences` and calculates*: rejected (duplicate financial domain layer, fragile dependency on `shared_preferences` internals).
- *Store only the current period and schedule a Flutter background engine via WorkManager at midnight*: rejected (heavier, unreliable under doze/battery restrictions, extra plugin/test surface, violates offline-simplicity goal).
- *Store raw allocations and let native sum*: rejected (still duplicates domain rules and increases native complexity).

### D4 — Dedicated configuration activity plus in-app widget management

**Decision**:
- Add `WidgetConfigurationActivity : FlutterActivity` overriding `getDartEntrypointFunctionName()` to `configureMain`. It is registered as the `android:configure` activity of the Budget widget with `android:widgetFeatures="reconfigurable"`, so adding from the widget chooser opens configuration before placement and existing widgets can be reconfigured from the launcher.
- `configureMain` is a `@pragma('vm:entry-point')` Dart entry point. It loads local `AppState` (without Supabase initialization), opens the shared `BudgetWidgetConfigForm`: choose an enabled budget (title + limit + period) and representation (percentage bar default, or fuel gauge). Save persists `widget.budget.config.<appWidgetId>` as JSON, triggers the provider update/schedule, and calls `HomeWidget.finishHomeWidgetConfigure()`. Cancel/back finishes without calling it, so Android keeps `RESULT_CANCELED` and does not place the widget. When no enabled budget exists, the form shows an empty state with a direct action to create/enable a budget (budgets screen) and a cancel path.
- Add a Widgets section under Settings (`WidgetsScreen`) listing all widget entries (Month balance, Month balance with "+", Budget, tiny quick-add) with add actions/instructions, and installed Budget widgets (via `HomeWidget.getInstalledWidgets`) with edit actions using the same form. If pinning is supported, the non-configurable widgets pin directly and the Budget widget opens the form first, stores the chosen config under `widget.budget.pendingConfig`, and requests pinning. (The published `home_widget 0.11.0` API does not expose the newer pinned-data parameters, so on the next app resume `WidgetsScreen` applies the pending config to the newly installed unconfigured budget widget and clears the pending key.) If pinning is not supported, show launcher instructions (launcher placement opens the configuration activity).
- The balance widget has no configuration and can be placed directly.

**Rationale**: Matches the clarified requirement to configure before placement and edit later. Keeps one Flutter form and one config schema across launcher configuration, in-app edit, and in-app pinning.

**Alternatives considered**:
- *Point `android:configure` at `MainActivity` and handle everything in `main()`*: rejected; `main()` runs once per process and activity re-creation/re-entry is error-prone (documented warning in `home_widget` docs).
- *No configuration activity; place with first enabled budget, edit only in app*: rejected because the clarified spec requires configuration before placement.

### D5 — Update pipeline and boundary scheduling

**Decision**:
- Attach a `WidgetSyncService` to `AppState`'s listener in `main.dart`: on notifications, compare a fingerprint of widget-relevant data (expenses, budgets, `localeCode`, `currency`, `themeMode`, `themeIndex`) and, after a short debounce (~300 ms), rebuild/save the snapshot, broadcast updates for all data-bearing/static providers, and re-arm boundary update schedules. Run an initial sync after startup and on app resume.
- Each provider broadcasts via `HomeWidget.updateWidget(qualifiedAndroidName: ...)`. Native provider reads the snapshot and renders using the device's current date.
- Schedule all upcoming boundary instants within the snapshot horizon (`HomeWidget.scheduleWidgetUpdates`) per provider: month starts for Balance and Budget providers, plus January 1 year starts for the Budget provider. Register `HomeWidgetScheduledUpdateReceiver` (with existing `RECEIVE_BOOT_COMPLETED`) so alarms survive reboot/update/permission change.
- Set `android:updatePeriodMillis="1800000"` (30 minutes, the platform minimum) on both provider info XMLs as a fallback for timezone/DST drift and missed alarms.
- Cancel/avoid scheduling when no widget instances exist is handled by the plugin's own pruning; no extra permission is added (`SCHEDULE_EXACT_ALARM` already exists; if not granted, plugin uses inexact alarms and the periodic fallback covers delivery delay).

**Rationale**: Meets the 1-minute update outcome with immediate local broadcasts, survives process death/reboot, and updates at period boundaries without opening the app. The absolute-instant schedule limitation (timezone/DST) is covered by periodic refreshes and app-resume sync.

**Alternatives considered**:
- *Only update on app open*: rejected (fails automatic update and rollover requirements).
- *WorkManager periodic work*: rejected (minimum 15-minute interval, extra dependency; cannot guarantee boundary refresh as directly as alarms).
- *Use `USE_EXACT_ALARM`*: rejected; Google Play restricts it to alarm/calendar core apps.

### D6 — Tap launches and routing

**Decision**:
- Native widgets set `PendingIntent`s via `HomeWidgetLaunchIntent.getActivity` targeting `MainActivity` with URIs `cheapcheap://widget/balance` and `cheapcheap://widget/budget?widgetId=<appWidgetId>`.
- Add the `es.antonborri.home_widget.action.LAUNCH` intent filter to `MainActivity` (already `singleTop`); listen through `HomeWidget.launches` from app startup using a root navigator key. Balance launches open the monthly home view; budget launches resolve the widget configuration and open `BudgetStatsScreen` for the selected enabled budget when present, otherwise show the home view.

**Rationale**: Uses the plugin's supported click detection; supports cold and warm launches; matches FR-019.

**Alternatives considered**:
- *Interactive widget buttons/background callbacks*: out of scope (read-only widgets; tapping opens app).
- *Deep link via custom scheme only*: home_widget's action + URI combination handles cold/warm launch deduplication safely; an explicit `ACTION_LAUNCH` filter is required.

### D7 — Localization, theme palette, and accessibility data

**Decision**:
- Add all new user-facing strings (widget names/descriptions, Widgets screen, config form, statuses, accessibility templates) to both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`.
- Extract the theme construction currently private in `CheapCheapApp` into a shared theme module; the snapshot carries semantic color palettes for light and dark themes (surface, onSurface, primary, onPrimary, error, onError, outline, warning). Native rendering chooses palette based on the app's `themeMode` (`light`/`dark`/`system` resolved against the device night mode).
- Snapshot entries include localized display strings and a localized accessibility description built from ARB templates. Providers set the widget root `contentDescription` from the snapshot and suppress duplicate child accessibility focus.
- Android widget chooser labels/descriptions are generated from ARB into `res/values/strings.xml` and `res/values-it/strings.xml` by a small Dart tool/parity test, keeping ARB as the source of truth.

**Rationale**: Satisfies Constitution VI, localization, screen-reader, and light/dark contrast requirements without duplicating copy logic in Kotlin. The native fallback for a missing snapshot uses only neutral symbols/app name, no untranslated sentences.

**Alternatives considered**:
- *Keep widget strings in Android `strings.xml` only*: rejected; violates the ARB-only rule and splits localization sources.
- *Let native provider format currency/percentages*: rejected; duplicate formatting rules and risk divergence from `intl` output.

### D8 — Testing and validation strategy

**Decision**:
- Dart unit tests for the extracted finance helper and snapshot builder with injected clock: parity with app monthly net and budget spending, refunded/installment/all-categories/category-filter cases, enabled/disabled budgets, no-limit, exactly-100% vs over-budget, negative/zero balances, 25-month/3-year horizon coverage including December→January and year rollover, localization/currency/theme/accessibility text.
- Flutter widget tests for `WidgetsScreen`, `BudgetWidgetConfigForm`, Settings entry, empty enabled-budget state, unavailable budget, pinning supported/unsupported, cancel behavior, localization, and semantics that use an injected fake `WidgetBridge` (no platform channels in tests).
- ARB/Android resource parity test and existing localization checks.
- Native widget rendering and Android configuration/pinning/reboot/alarm flows are validated by the manual emulator/device scenarios in `quickstart.md`; native code stays presentation-only and has no financial logic.

**Rationale**: Financial calculations are the critical correctness surface and are fully covered by Dart tests; platform rendering is verified end-to-end where the Android launcher is required. Fits the CI setup (Flutter 3.41.6 runs `flutter analyze` and `flutter test`).

**Alternatives considered**:
- *Instrumented/Robolectric tests for RemoteViews*: possible but adds Android test infrastructure and does not improve financial correctness coverage; manual emulator checklist suffices for this feature's native surface. Can be added later if regressions appear.

### D9 — Harden Budget widget configuration startup after Pixel 11 validation

**Finding**: Manual validation on Pixel 11/Android 17 showed the Month balance widget works, while adding the Budget widget produced an indefinite black screen and app crash when Android launched `WidgetConfigurationActivity` (`configureMain`).

**Decision**: Isolate configuration startup from unrelated plugin side effects and make failures visible:
- add `syncNotifications: false` to `AppState.create` and skip `_syncReminders`/`_syncExpenseReminders` in the configuration isolate (those paths touch notification/timezone plugins that are initialized only by the main app, and `timezone`'s `tz.local` is a late variable before `initializeTimeZones()`);
- remove the `WidgetSyncService.syncNow()` call before the first frame in `runWidgetConfigurationApp` (it is not needed to render the form and only adds platform-channel work before UI);
- wrap configuration startup in try/catch and show a localized error screen (`widgetConfigLoadError`) with a close action instead of a black screen;
- keep the provider update and snapshot sync after Save, and cover the notification skip path with a unit test.

**Rationale**: An exception in `configureMain` before `runApp` leaves the FlutterActivity on its splash/black window. The configuration engine must only load local state and render the form; notification scheduling belongs to the main app lifecycle.

### D10 — Responsive widget layout and unclipped gauge bounds (Pixel 11 validation)

**Finding**: On Pixel 11, adding a Budget widget with the fuel-gauge representation showed the semicircular dial clipped by the widget boundary; resizing the widget to a larger launcher area left the content compressed in the top-left instead of scaling and centering. The current layouts use top-aligned `LinearLayout` roots with fixed child sizes, the providers size bitmaps only from `OPTION_APPWIDGET_MIN_WIDTH` (ignoring height and resize options), and `BudgetGaugeRenderer` places the arc center near the bottom edge with radius calculated without reserving stroke width, so the arc/ticks/needle can extend outside the bitmap.

**Decision**:
- Use centered content containers in `widget_balance.xml`, `widget_budget.xml`, and `widget_budget_wide.xml` (`gravity="center"` / centered wrapper) so content is centered both horizontally and vertically at every widget size; avoid top-left child stacking and allow width/height to adapt to the launcher cell.
- In `BalanceWidgetProvider` and `BudgetWidgetProvider`, read the current options from `AppWidgetManager.getAppWidgetOptions(widgetId)` (min/max width and height, and API 31+ size options when present) and handle `onAppWidgetOptionsChanged` to rebuild/update views and bitmaps for the new dimensions rather than relying on stale layout sizes.
- In `BudgetGaugeRenderer.renderGauge`, derive a safe inset from stroke width and padding, compute the center and radius from the actual bitmap content bounds (accounting for the semicircle height and bottom baseline), and keep the arc, tick marks, hub, and needle inside the bitmap; `ImageView` uses `fitCenter` inside the centered content box. The percentage bar similarly renders against the available content width.
- Validate resize behavior for all widget types and both Budget representations at compact, wide, tall, and large sizes on the device, per quickstart FR-031/SC-013 steps.

**Rationale**: Android `RemoteViews` layouts are fixed XML resources and bitmap widgets are pre-rendered; without explicit centered containers, resize option handling, and inset-aware canvas geometry, content stays top-left and the gauge is clipped at small sizes. This preserves the existing snapshot schema, offline behavior, and native presentation-only boundary while meeting FR-031/SC-013.

**Alternatives considered**:
- *Rely only on `scaleType="fitCenter"` with a fixed-size bitmap*: rejected; it can letterbox/scale a bitmap whose aspect ratio or geometry still overflows, and does not fix top-left text/content alignment on resize.
- *Use a fixed gauge height and ignore widget height options*: rejected; large or tall resized widgets still look top-aligned and small widgets still clip.
- *Move gauge rendering to a Flutter/Glance widget*: rejected; earlier decisions keep XML `RemoteViews` widgets for immediate rendering without an engine, and the fix is geometric/layout-only.
- *Add new persisted layout preferences*: rejected; sizing is derived from launcher options at render time and should not change data contracts.

### D11 — Representative widget chooser previews

**Finding**: Pixel 11's widget chooser showed CheapCheap entries with names/sizes/descriptions but no visible preview. The current `appwidget-provider` metadata points `android:previewLayout` at the runtime widget layouts (`widget_balance.xml`, `widget_budget.xml`), whose root/background is transparent (`widget_background.xml` solid color `#00000000`) and whose text/bitmap content is populated only by the provider at runtime. No `android:previewImage` fallback exists, so launchers have no visible preview content to display.

**Decision**:
- Add dedicated static preview layouts for all four widget entries: `widget_balance_preview.xml`, `widget_balance_quick_add_preview.xml`, `widget_budget_preview.xml` (representative percentage-bar/default style with sample values), and `widget_quick_add_preview.xml`. Each has an opaque/rounded background, visible sample labels/amounts/progress or "+" icon, and explicit light/dark colors via `values`/`values-night` resources.
- Point each provider's `appwidget-provider` XML `android:previewLayout` at its preview layout, and provide static `android:previewImage` fallback drawables for hosts that ignore `previewLayout` (API 30).
- Add preview sample strings to both ARB files and extend `tool/sync_widget_strings.dart` + `test/l10n/widget_strings_parity_test.dart` to generate/verify Android `@string/...` sample values; previews use static sample values only and never read `widget.snapshot.v1` or real user data.
- Preview layouts reuse the same visual vocabulary as the runtime widgets (positive/negative emphasis, budget bar, quick-add "+") so the chooser accurately represents what will be placed.

**Rationale**: Android widget hosts render previews before placement and therefore cannot rely on provider-populated runtime views. Dedicated resource-backed previews fix the invisible preview on Pixel launchers while keeping localization and light/dark support via Android resource qualifiers and satisfying privacy requirements.

**Alternatives considered**:
- *Keep runtime layouts as `previewLayout` and give them hardcoded placeholder text/icons*: rejected; runtime providers override text/bitmap/background, and a transparent root still fails on hosts; also risks confusing actual widget state with preview state.
- *Ship only static PNG `previewImage` assets*: rejected as the primary solution because one image cannot adapt cleanly to both languages and light/dark themes; retained only as fallback for hosts without `previewLayout` support.
- *Show live snapshot data in the chooser*: rejected; chooser previews must not expose real financial data and do not have a guaranteed snapshot before placement.

### D12 — Quick-add balance variant and tiny quick-add expense widget

**Finding**: The existing widget set has only Month balance (tap opens monthly home) and Budget (tap opens budget stats). The clarified requests add two separate launcher entries that route to the existing Add expense form with the current month preselected: a Month balance variant with a visible "+" action, and a 1×1 shortcut with a large centered "+" icon and localized accessibility description.

**Decision**:
- Add `BalanceQuickAddWidgetProvider` with `month_balance_quick_add_widget_info.xml`, layout `widget_balance_quick_add.xml`, and preview. Render the same signed/emphasized current-month balance as the standard balance widget; attach the balance-home click intent to the root and a separate add-expense click intent to the "+" view (`balance_add_expense`). Give the "+" view its own localized contentDescription and accessible touch target.
- Add `QuickAddWidgetProvider` with `quick_add_widget_info.xml`, a 1×1 layout `widget_quick_add.xml` (large centered "+" icon, no visible text), preview, and localized accessibility label from generated string resources/snapshot; attach the add-expense click intent to the root.
- Add launch URI `cheapcheap://widget/add-expense`, extend `WidgetLaunchKind`/`WidgetLaunch.decode`/`resolveWidgetLaunch`/`WidgetLaunchDestination` with `addExpense`, and handle it in `CheapCheapApp._handleLaunchUri` by popping to root and pushing `ExpenseFormScreen(initialMonth: DateTime.now())` via `AppRouter.showExpenseForm`. Keep malformed/unknown URI handling safe.
- Extend `WidgetBridge`/`HomeWidgetBridge` with update/pin methods and `AppConfig` constants for the new providers; update `WidgetSyncService` to broadcast the new providers on sync (and schedule month boundaries for the balance quick-add variant), `WidgetsScreen` to show/pin all four widget entries, `AndroidManifest.xml` to register both receivers, and `WidgetRenderers` for shared click/icon/emphasis helpers.
- Add ARB strings for chooser labels/descriptions, preview samples, quick-add accessibility labels, and positive/negative/zero balance accessibility; extend string generation/parity tests.
- Add/extend Dart tests for add-expense URI decoding/resolution, WidgetsScreen four entries/pinning, snapshot balance emphasis/accessibility, and l10n parity.

**Rationale**: Android exposes one chooser entry per `appwidget-provider` receiver, so separate providers are required for independent entries and previews. Reusing the existing expense form preserves the single expense-entry flow and avoids duplicating form validation or local persistence logic; the widget only launches the app, keeping the constitution's offline-first/read-only widget boundary.

**Alternatives considered**:
- *Put "+" inside the standard balance widget only*: rejected; the clarified request asks for a separate variant and a distinct tiny shortcut entry in the chooser, and separate providers keep both independently placeable.
- *Build a new in-widget quick-entry form*: rejected; complex RemoteViews/text input, duplicates expense validation/state, and diverges from the existing Add expense flow.
- *Use a separate configuration activity for quick-add*: rejected; quick-add has no per-instance settings and should open the form immediately.

### D13 — Positive/negative balance emphasis

**Finding**: The balance snapshot carries `amountText`, `isNegative`, and a generic accessibility sentence, while the widget renders all values with the normal surface text color and no directional icon. The clarified requirement asks to emphasize positive/negative status with green/red styling, explicit "+"/"−" signs, directional icons, neutral zero, accessible contrast, and accessibility text announcing the sign/state.

**Decision**:
- Extend `WidgetPalette` with a semantic `positive` color chosen with accessible contrast in light and dark palettes (light/dark green variants), keeping existing `error`/warning red for negative; include the color in the snapshot JSON and Kotlin parser with backward-compatible fallback defaults.
- Extend `BalancePeriodSummary` with positive/negative/zero classification (`isPositive` boolean alongside existing `isNegative`, with zero when both false; Kotlin parser defaults safely for older snapshots). Keep all sign/formatting decisions in Dart: `amountText` is generated with an explicit "+" prefix for positive values, an explicit "−" sign for negative values, and neutral currency zero; add localized ARB accessibility templates that explicitly say positive, negative, or zero in both languages.
- Add vector drawables `widget_trend_up.xml` and `widget_trend_down.xml` (tinted from the snapshot palette). Standard balance and quick-add balance providers render the amount in positive green/negative red/neutral onSurface, show the matching sign in the formatted text, show the corresponding up/down icon (hidden for zero), and set the root contentDescription to the sign-aware accessibility text. Keep visual emphasis non-color-only and verify contrast in both brightness modes.
- Update snapshot builder tests for positive/negative/zero signs, colors, icons/accessibility metadata, backward-compatible parsing, and both languages.

**Rationale**: Precomputing signed text and semantic metadata in the single Dart snapshot builder preserves Constitution III and avoids duplicating formatting/money logic in Kotlin; icons plus explicit signs satisfy accessibility and non-color-only requirements. Additive palette/field support keeps existing v1 snapshots parseable during upgrades.

**Alternatives considered**:
- *Use color alone (green/red) without sign/icon*: rejected; fails non-color-only accessibility requirement and screen-reader communication.
- *Reuse theme `primary` as positive color*: rejected; several app themes use non-green primaries, which would not communicate positive/negative as requested or contrast consistently.
- *Compute sign/formatting in Kotlin*: rejected; duplicates formatting rules and risks divergence from the Dart domain/snapshot layer.

### D14 — Disable Flutter deep-link interception for widget launch URIs

**Finding**: On test.6, tapping a widget (quick-add "+" or Month balance) opened the main app but left it on a black screen, while launching normally from the app icon worked. The widget PendingIntent created by `HomeWidgetLaunchIntent.getActivity` sets `Intent.action = es.antonborri.home_widget.action.LAUNCH` and `Intent.data = cheapcheap://widget/...`. Flutter's Android embedding enables deep-link handling by default (`FlutterActivityLaunchConfigs.deepLinkEnabled` defaults `true` when `flutter_deeplinking_enabled` metadata is absent). `FlutterActivityAndFragmentDelegate.maybeGetInitialRouteFromIntent` therefore treats the widget URI as the Flutter initial route (`cheapcheap://widget/balance` or `cheapcheap://widget/add-expense`). `CheapCheapApp`'s `MaterialApp` has a `home` and `onGenerateRoute` (`AppRouter.onGenerateRoute`) that throws `StateError('Unknown route: ...')` for unknown routes, so the first frame fails and the app stays on the black launch window. Normal launcher-icon launches have no data URI and use the default `/` route, so they work.

**Decision**:
- Add `<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />` to `MainActivity` in `AndroidManifest.xml` (and to `WidgetConfigurationActivity` for consistency) so Flutter does not derive an initial route from widget intent data. `home_widget` remains the sole owner of widget launch URI delivery (`initialLaunchUri()`/`launchUris`), and Dart routes the app after the first frame as already implemented.
- Make `CheapCheapApp` explicitly supply `onGenerateInitialRoutes` that always builds the `MainShell` home route; keep named routes via `onGenerateRoute` for in-app navigation. This guarantees a malformed/unknown platform initial route cannot throw or leave a blank/black screen.
- Add regression coverage: AndroidManifest metadata assertion in `test/widget/widget_launch_test.dart`; Flutter widget tests in `test/widget/app_launch_test.dart` that pump `CheapCheapApp` with a `FakeWidgetBridge` initial URI for balance, add-expense, and malformed/unknown widget data and verify home/Add expense UI renders; extend quickstart with cold/background widget-tap checks (including normal launcher-icon startup).
- Keep no change to the widget snapshot/config schema; this is native launch/metadata + initial-route handling only.

**Rationale**: Flutter's automatic deep linking is incompatible with `home_widget`'s custom scheme URI because the app already handles widget taps through the plugin and has no named route matching `cheapcheap://widget/...`. Disabling deep linking at the Activity metadata level prevents the failing initial route before Dart starts; explicit `onGenerateInitialRoutes` provides defense-in-depth if any other intent data reaches the app.

**Alternatives considered**:
- *Add `cheapcheap://widget/...` routes to Flutter's Navigator*: rejected; duplicates the existing `home_widget` launch pipeline, makes cold-start routing depend on two mechanisms, and still risks black screens for malformed/unexpected intents.
- *Remove the URI data from PendingIntents and use extras only*: rejected; breaks `home_widget` launch URI decoding and would require replacing the plugin's launch integration.
- *Only override `shouldHandleDeeplinking()` in `MainActivity.kt`*: works but is less visible than manifest metadata; metadata is the documented Flutter configuration and is easy to assert in tests. (Metadata plus explicit initial-route handling is preferred.)
- *Catch/ignore route errors in `AppRouter.onGenerateRoute` only*: rejected; the engine's initial route would still be an invalid URL-like route rather than `/`, and the failure occurs during app startup before normal navigation.

## Open questions

None. All technical unknowns are resolved; no `NEEDS CLARIFICATION` items remain.

## References

- Feature specification: `specs/002-home-screen-widgets/spec.md`
- `home_widget` package: https://pub.dev/packages/home_widget (0.11.0 changelog and docs)
- `home_widget` configurable widgets guide: https://docs.page/ABausG/home_widget/features/configurable-widgets
- `home_widget` update scheduling guide: https://docs.page/ABausG/home_widget/usage/update-widget
- `home_widget` Android XML setup: https://docs.page/ABausG/home_widget/android-xml/setup
- `home_widget` pin widget guide: https://docs.page/ABausG/home_widget/features/pin-widget
- Existing app files: `lib/state/app_state.dart`, `lib/ui/monthly_stats_screen.dart`, `lib/ui/home_screen.dart`, `lib/models/expense.dart`, `lib/models/budget.dart`, `lib/utils/formatters.dart`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `.github/workflows/flutter-check.yml`
