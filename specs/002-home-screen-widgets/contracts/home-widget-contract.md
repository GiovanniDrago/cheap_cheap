# Contract: Home Screen Widgets (Android)

**Feature**: 002-home-screen-widgets
**Date**: 2026-12-28

This contract fixes the boundary between the Flutter app and the Android widget platform so implementation and tests share one vocabulary. Data structures are defined in [data-model.md](../data-model.md).

## 1. Widget providers and metadata

| Widget | Provider class (qualified) | Provider info XML | Layouts | Configuration activity |
|---|---|---|---|---|
| Month balance | `com.takasu.cheapcheap.widget.BalanceWidgetProvider` | `res/xml/month_balance_widget_info.xml` | `res/layout/widget_balance.xml` (responsive 2x1+) | none |
| Month balance with "+" | `com.takasu.cheapcheap.widget.BalanceQuickAddWidgetProvider` | `res/xml/month_balance_quick_add_widget_info.xml` | `res/layout/widget_balance_quick_add.xml` (responsive 2x1+) | none |
| Budget | `com.takasu.cheapcheap.widget.BudgetWidgetProvider` | `res/xml/budget_widget_info.xml` | `res/layout/widget_budget.xml` (+ wide variant) | `com.takasu.cheapcheap.WidgetConfigurationActivity` |
| Tiny quick-add shortcut | `com.takasu.cheapcheap.widget.QuickAddWidgetProvider` | `res/xml/quick_add_widget_info.xml` | `res/layout/widget_quick_add.xml` (1×1) | none |

Provider metadata rules:
- Chooser labels/descriptions for all four entries: generated from ARB keys into `res/values/strings.xml` (English) and `res/values-it/strings.xml` (Italian) and verified with `test/l10n/widget_strings_parity_test.dart`.
- All four providers are `android:exported="true"` receivers with an `APPWIDGET_UPDATE` intent filter and `android:widgetCategory="home_screen"`.
- Balance, balance-quick-add, and budget providers support `android:resizeMode="horizontal|vertical"` and `updatePeriodMillis=1800000` fallback; the tiny quick-add provider targets a 1×1 cell (`targetCellWidth=1`, `targetCellHeight=1`, compact min sizes, non-resizable) and relies on app sync broadcasts for theme/locale/a11y updates.
- `budget_widget_info.xml` sets `android:configure="com.takasu.cheapcheap.WidgetConfigurationActivity"` and `android:widgetFeatures="reconfigurable"` (no `configuration_optional` so placement opens configuration on all supported API levels).
- Sizes: balance and balance-quick-add widgets support compact 2x1 and wider/taller resizes; budget widget minimum compact 2x2 with wide/expanded variants selectable from `AppWidgetManager` options; tiny quick-add is a 1×1 tile. Essential values remain visible; long title truncates with ellipsis.
- Previews: each provider info XML sets `android:previewLayout` to a dedicated static preview layout (`widget_balance_preview.xml`, `widget_balance_quick_add_preview.xml`, `widget_budget_preview.xml`, `widget_quick_add_preview.xml`) and `android:previewImage` to a static fallback drawable for hosts that do not support `previewLayout` (API 30). Preview layouts use visible rounded/opaque backgrounds, sample values/progress/plus icons, ARB-generated localized sample strings, and light/dark resource colors; they never read the snapshot or real user data. Budget preview shows the default percentage-bar style with sample values.
- `WidgetConfigurationActivity` is declared with `APPWIDGET_CONFIGURE` intent filter, `android:exported="true"`, and the same Flutter embedding config/theme pattern as `MainActivity`.
- Both `MainActivity` and `WidgetConfigurationActivity` declare `<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />` so Flutter does not turn `home_widget` widget-launch data URIs into Flutter Navigator initial routes.

## 2. Dart entry points

| Entry point | File/constraint | Behavior |
|---|---|---|
| `main()` | `lib/main.dart` | Normal app startup; after `AppState.create`, starts `WidgetSyncService` (initial sync + listener) and widget launch listener. Initializes Supabase/notifications as today. `CheapCheapApp` explicitly generates the `MainShell` initial route regardless of platform route data; widget navigation is performed only after the first frame by `HomeWidgetBridge.initialLaunchUri()`/`launchUris`. |
| `configureMain()` | Top-level `@pragma('vm:entry-point')` function in `lib/main.dart` delegating to `runWidgetConfigurationApp()` in `lib/widget/widget_configure_main.dart` | Calls `WidgetsFlutterBinding.ensureInitialized()`, then resolves `HomeWidget.initiallyLaunchedFromHomeWidgetConfigure()`. If no widget ID is returned, exits safely. Otherwise loads local `AppState` with notification/reminder syncing skipped (`AppState.create(syncNotifications: false)`, no Supabase initialization), shows the localized `BudgetWidgetConfigForm` for that `appWidgetId`, and completes via Save/Cancel flow. Startup failures are caught and show a localized error screen with a Close action instead of a black screen; the activity result remains cancelled and no widget is placed. |

## 3. Storage keys (all in `HomeWidgetPreferences`)

| Key | Value | Writer | Reader |
|---|---|---|---|
| `widget.snapshot.v1` | JSON `WidgetSnapshot` string | Flutter `WidgetSyncService` | Balance/Budget providers, config form, Widgets screen |
| `widget.budget.config.<appWidgetId>` | JSON `BudgetWidgetConfiguration` string | Config form, in-app edit, pending pin application | Budget provider, config form, Widgets screen |
| `widget.budget.pendingConfig` | JSON `BudgetWidgetConfiguration` string (transient) | In-app pin action | Widgets screen on resume |

Rules:
- Keys are app-private; no financial data in logs or network. Balance, balance-quick-add, tiny quick-add, and previews have no per-instance stored configuration.
- `widget.snapshot.v1` stays schema version 1; new palette/balance fields are additive and both Dart/Kotlin parsers provide safe defaults for legacy snapshots (e.g., missing `positive` color or `isPositive`).
- `HomeWidget.saveWidgetData` writes are serialized (await each save before triggering provider update).
- Published `home_widget 0.11.0` does not expose pinned initial-data parameters. In-app pinning stores `widget.budget.pendingConfig` before `requestPinWidget`; when the app resumes after the launcher pin dialog, `WidgetsScreen` assigns that config to the newly installed unconfigured budget widget (or clears it if none appeared).
- Removing a budget widget deletes its config key in `BudgetWidgetProvider.onDeleted`.

## 4. Snapshot and configuration parsing contract

- Flutter writes valid JSON with `schemaVersion: 1` and all snapshot fields from `data-model.md`.
- Native parser reads UTF-8 string JSON with `org.json`; any missing/invalid/unsupported schema yields the neutral placeholder or `refreshNeeded` state; it never throws/crashes the launcher update.
- Config values: `budgetId` non-empty string; `representation` is `bar` or `gauge` (anything else defaults to `bar`).

## 5. Rendering contract (states and rules)

### Month balance and balance-with-"+" widgets

1. Read `widget.snapshot.v1`; if missing/unparseable/unsupported or no entry for current local `YearMonth`:
   - Missing snapshot -> neutral placeholder (app mark + `—`/localized placeholder from ARB-generated resource or snapshot) with tap opening home.
   - Entry absent in valid snapshot -> `labels.refreshNeeded` state with tap opening home.
2. Found entry -> display `monthLabel` and `amountText` (formatted by Dart with explicit `+` for positive, explicit `−` for negative, neutral zero), positive green/`colors.positive`, negative red/`colors.error`, zero neutral onSurface; show matching upward/downward vector icon (`widget_trend_up`/`widget_trend_down`, hidden for zero) plus the explicit sign. Root content description is the sign-aware `accessibilityText` announcing positive/negative/zero; never rely on color alone.
3. Standard balance widget tap -> `cheapcheap://widget/balance` opens monthly home.
4. Balance-with-"+" widget: balance body tap -> `cheapcheap://widget/balance`; separate "+" affordance tap -> `cheapcheap://widget/add-expense`; the "+" affordance exposes a localized Add expense accessibility label and has a comfortable touch target. Both content and "+" scale/center per FR-031.

### Tiny quick-add widget

- 1×1 tile with one large centered "+" icon, no visible text, explicit/app theme background and accessible contrast in light/dark. Content description uses the localized Add expense accessibility label (`labels.addExpenseA11y` or ARB-generated fallback).
- Tap -> `cheapcheap://widget/add-expense` via `HomeWidgetLaunchIntent.getActivity`.
- No snapshot data or per-instance configuration is required; the provider still updates on app sync for theme/locale changes.

### Widget chooser previews

- All four provider-info XMLs point `android:previewLayout` to dedicated static preview layouts with explicit background/colors, localized sample strings (from ARB-generated Android resources), sample balance/budget values or "+" icon, clear theme light/dark resource variants, and `android:previewImage` fallback.
- Previews never read `widget.snapshot.v1` or real user data; they remain visually representative of the placed widget (positive/negative sample balance, percentage-bar sample budget, quick-add "+").

### Budget widget

Resolve state in this order:

1. Config missing/invalid -> `labels.notConfigured` (title placeholder/`,`, tap opens home); no fake progress.
2. Budget ID absent from snapshot (disabled/deleted) -> `labels.unavailable` (budget title if known, no stale numbers); tap opens home.
3. `hasLimit == false` -> no-limit state: budget title + `labels.noLimit`; no percentage, no over-budget alarm; `progress` graphic absent/dimmed.
4. Current period entry missing -> `labels.refreshNeeded`.
5. Entry found ->
   - Always show budget title, spent amount (`labels.spent` + `spentText`), limit (`labels.limit` + `limitText`), and `percentText`.
   - `representation == bar`: horizontal bar filled by `progress` (0–100%).
   - `representation == gauge`: semicircular dial with tick marks and needle/indicator at `progress` (empty at 0%, full at 100%), rendered as a `Bitmap` via Canvas into an `ImageView`.
   - `isOverBudget == false`: normal palette, no alarm sign. At exactly 100% (`spent == limit`): full bar/gauge but no alarm.
   - `isOverBudget == true`: red warning palette (`error`/`warning` colors from snapshot), visible warning/alarm icon (and `labels.overBudget` text), graphic capped at full, `percentText` shows real value >100% (e.g. `110%`). Not color-only.
   - Set root `contentDescription` from entry `accessibilityText`; child text views not individually duplicated to TalkBack.
6. Tap -> `cheapcheap://widget/budget?widgetId=<appWidgetId>` via `HomeWidgetLaunchIntent.getActivity`.

Theme palette selection:
- `themeMode == light` -> `colors.light`; `dark` -> `colors.dark`; `system` -> choose light/dark from device `Configuration.UI_MODE_NIGHT_MASK`.
- Colors/text contrast remains legible in both; widget background uses palette surface with rounded corners.

### Resize and centering (all widgets)

- At every launcher-supported size, widget content is centered horizontally and vertically within the widget bounds and scales to use the available area; it must not remain packed at the top-left when resized larger.
- Providers read current `AppWidgetManager.getAppWidgetOptions(widgetId)` (minimum/maximum width and height, and API 31+ size options when available) and handle `onAppWidgetOptionsChanged` to rebuild/update views and bitmaps for the new size.
- Layouts use centered root/content containers (`android:gravity="center"` and centered wrapper) rather than top-aligned fixed child stacks; text blocks expand/adapt to available width without losing essential values.
- `BudgetGaugeRenderer` computes its center, radius, tick/needle geometry, and stroke inset from the actual rendered bitmap/content bounds, reserving padding for the full stroke width on all sides. The entire semicircular dial (arc, tick marks, needle, hub) and the percentage bar must stay entirely inside the widget bounds without clipping at compact and resized sizes; the gauge `ImageView` uses `fitCenter`.

## 6. Configuration activity contract

- Opened by the launcher when adding a Budget widget (`ACTION_APPWIDGET_CONFIGURE` with `EXTRA_APPWIDGET_ID`) or when editing via `reconfigurable`.
- On entry, plugin sets activity result to `RESULT_CANCELED` until Dart calls `HomeWidget.finishHomeWidgetConfigure()`.
- Form contents:
  - Title/description (ARB localized).
  - Enabled budget picker: each option shows budget title, formatted limit, and period ("Monthly"/"Annual"); selected by default only when editing existing valid config, otherwise first enabled budget or no selection requiring user choice (design: preselect first enabled budget for speed, user can change).
  - Representation picker: Percentage bar (default) and Fuel gauge; live preview allowed.
  - Save button enabled when an enabled budget is selected. On Save: write config key for widgetId, run `WidgetSyncService.syncNow()` (writes snapshot, updates providers, re-arms boundary schedules), then `await HomeWidget.finishHomeWidgetConfigure()` (returns `RESULT_OK`).
  - Cancel/back: finish activity without writing config and without success call -> result stays `RESULT_CANCELED`; for reconfigure, existing config remains unchanged.
- No enabled budgets: show localized empty state explaining a budget must be created/enabled, with a direct action to open the budgets screen (pushing `BudgetsScreen` inside the config app) and a Cancel action; Save disabled. Returning after enabling/creating a budget refreshes the available list. No widget is placed if the user cancels.

## 7. In-app Widgets screen contract

- Settings screen adds a `Widgets` entry navigating to `WidgetsScreen`.
- Screen displays:
  - Month balance widget card: explanation + Add action (calls pin if supported; otherwise shows launcher instructions).
  - Month balance with "+" widget card: explanation + Add action (calls pin for `BalanceQuickAddWidgetProvider` if supported; otherwise shows launcher instructions).
  - Tiny quick-add shortcut card: explanation + Add action (calls pin for `QuickAddWidgetProvider` if supported; otherwise shows launcher instructions).
  - Budget widget card: explanation + Add action (opens config form; when saved and pin is supported, stores `widget.budget.pendingConfig` and calls `requestPinWidget(BudgetWidgetProvider)`, applying the pending config to the new unconfigured widget on the next resume; when pin is unsupported, shows launcher instructions instead).
  - Installed Budget widgets list (from `HomeWidget.getInstalledWidgets()` filtered by provider class): shows budget title/state and an Edit action opening the same config form with current values. Reconfiguration writes the config key, updates provider, refreshes list. Widgets whose budget is unavailable/not configured show matching status and can be edited.
- All actions are no-ops-safe if the platform bridge is unavailable (tests use fake bridge); user sees localized messages.

## 8. Update and scheduling contract

- `WidgetSyncService`:
  - Relevant-change fingerprint: canonical JSON of `expenses`, `budgets`, `settings.localeCode`, `settings.currency`, `settings.themeMode`, `settings.themeIndex`.
  - Debounce ~300 ms; serialize sync runs; recompute snapshot with current time; save `widget.snapshot.v1`; update all data-bearing/static providers (`BalanceWidgetProvider`, `BalanceQuickAddWidgetProvider`, `BudgetWidgetProvider`, `QuickAddWidgetProvider`); schedule boundary updates for the balance and budget providers.
  - Triggered: after app startup, when fingerprint changes on `AppState` notification, on app resume, and from config save if snapshot is missing.
  - Failure of platform calls is caught and ignored (app keeps working offline); no financial data logged.
- Boundary schedule via `HomeWidget.scheduleWidgetUpdates`:
  - Standard balance and balance-with-"+" providers: local first-of-month midnight instants for months in snapshot (excluding current/past).
  - Budget provider: union of month-start instants (for monthly budgets) and local January 1 midnight instants (for annual budgets) within snapshot horizon.
  - Tiny quick-add provider requires no boundary schedule; app sync updates its localized/theme resources.
  - List is replaced on each sync; plugin prunes after last widget removal.
- Manifest adds `es.antonborri.home_widget.HomeWidgetScheduledUpdateReceiver` (`exported="false"`) with `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`; `RECEIVE_BOOT_COMPLETED` already present.
- Provider `updatePeriodMillis=1800000` ensures periodic fallback updates when alarms are delayed or timezone/DST shifts.

## 9. Launch and click contract

- `MainActivity` adds intent filter:
  ```xml
  <intent-filter>
    <action android:name="es.antonborri.home_widget.action.LAUNCH" />
  </intent-filter>
  ```
- Launch URIs:
  - `cheapcheap://widget/balance` -> open app on monthly home view (pop to root/home tab).
  - `cheapcheap://widget/budget?widgetId=<id>` -> read config; if referenced enabled budget exists in current `AppState`, push `BudgetStatsScreen` for that budget; otherwise open home view.
  - `cheapcheap://widget/add-expense` -> pop to root, select home tab, and push the existing `ExpenseFormScreen` via `AppRouter.showExpenseForm(initialMonth: DateTime.now())` (current month preselected). Used by the balance-with-"+" button and tiny quick-add widget.
- `WidgetLaunch` decodes `balance`, `budget`, and `add-expense`; unknown/malformed URIs are ignored safely.
- `HomeWidget.launches` is subscribed once at app root with a navigator key; handles initial and subsequent clicks.
- Flutter automatic Android deep linking is disabled via `flutter_deeplinking_enabled=false`; `CheapCheapApp` sets `onGenerateInitialRoutes` to always start on `MainShell` and never throws for an invalid platform initial route. Thus widget taps from cold or background state reach the intended destination per FR-036/SC-018 without a black screen; normal launcher-icon launch remains unchanged.

## 10. Localization, theme, accessibility verification contract

- All new user-facing strings exist in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`, and snapshot text is generated using the app's active locale/currency.
- Android chooser labels/descriptions and static preview sample strings match ARB values (parity test); preview layouts provide English/Italian and light/dark resource variants.
- Balance accessibility text explicitly announces positive, negative, or zero; quick-add controls/accessibility labels name the Add expense action in both languages.
- Native widgets expose the snapshot `accessibilityText` as the root content description; essential status (over budget/unavailable/no limit/refresh needed) is not conveyed by color alone.
- Widget colors adapt to light/dark and app theme setting from snapshot palette; legibility verified on supported sizes in quickstart.

## 11. Failure handling

| Failure | Behavior |
|---|---|
| Platform bridge throws during sync | Ignore; log no financial data; app remains functional; widgets keep previous snapshot |
| Snapshot missing/corrupt | Native placeholder; app start regenerates |
| Config corrupt/missing | Budget widget shows not-configured state; editable in app |
| Configuration startup fails | Localized error screen with Close action; activity result remains `RESULT_CANCELED`; no config written; new widget not placed |
| Widget resized | Provider rebuilds views/bitmaps from new app-widget options; content scales and stays centered; gauge/bar remain unclipped |
| Widget tap from cold/background app | Flutter deep linking is disabled; `home_widget` delivers URI after first frame and app navigates to monthly home / Add expense / budget stats without black screen |
| Unknown/invalid platform initial route | Explicit `onGenerateInitialRoutes` opens `MainShell` home instead of throwing or showing black screen |
| Budget disabled/deleted | Unavailable state; no stale values; can select another |
| Exact alarm permission absent | Plugin uses inexact alarms; periodic 30-min update covers; no crash |
| Launcher cannot pin | Show instructions for adding from launcher (config activity) |
| App process killed / reboot | Native providers read persisted snapshot; scheduled receiver re-arms alarms |
| Timezone/DST change | Periodic provider update picks entry for current local date; app resume resyncs horizon/schedule |
