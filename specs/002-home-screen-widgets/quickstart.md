# Quickstart: Validate Home Screen Widgets for Balance and Budget

**Feature**: 002-home-screen-widgets
**Date**: 2026-12-28

This guide proves the feature end to end. The bridge contract lives in [contracts/home-widget-contract.md](./contracts/home-widget-contract.md) and the snapshot/configuration model in [data-model.md](./data-model.md).

## Prerequisites

- Flutter stable `3.41.6` (or compatible `>=3.38.1`) with Dart SDK `^3.10.7`.
- Dependencies resolved: `flutter pub get` (adds `home_widget ^0.11.0`).
- Android device or emulator with API 30+ (emulator with Google APIs launcher supports widget pinning; a launcher that supports home-screen widgets is required).
- Do **not** need any account or network connection; test in airplane mode after setup where noted.

> The development VM does not have the Flutter SDK installed. Run automated gates in GitHub Actions or on a machine with Flutter; the manual scenarios below define the expected device behavior.

## Automated validation

```bash
flutter pub get
flutter analyze
flutter test
```

Expected outcome:
- `flutter analyze` reports no issues.
- All existing tests pass, including the new unit tests for the shared finance calculator and widget snapshot builder, widget tests for the Widgets screen and budget configuration form, and the ARB/Android widget label parity test.
- No `NEEDS CLARIFICATION` or hardcoded user-facing strings in code; all new strings exist in both `app_en.arb` and `app_it.arb`.

## Downloading a test build from GitHub Actions / pre-release

The `Android Test Build` workflow (`.github/workflows/android-test-build.yml`) produces a temporary arm64 test APK without modifying stable tags or the latest stable release:

1. Push the `002-home-screen-widgets` branch to GitHub (the push trigger starts the build) or, once the workflow is on the default branch, open the repository's **Actions** tab, select **Android Test Build**, and choose **Run workflow** for the desired branch.
2. Wait for `flutter analyze`, `flutter test`, and the release-signed APK build to finish.
3. Download `CheapCheap-<version>-test.<run_number>-arm64.apk` either from the artifact `cheapcheap-test-<run_number>` of the run or from the rolling pre-release **CheapCheap test build** (`test-latest`, marked Pre-release, never Latest). The pre-release also includes the `.sha256` file.
4. Install it on an arm64 Android phone. The test build derives the next patch from the latest `vX.Y.Z` tag (for example above `v2.4.0` it builds `2.4.1-test.<run>` with base build `20401`; the arm64 split versionCode is `204012` using the release pipeline's `base*10 + ABI code`, with arm64 = 2), so with the same release signing key it can update the existing `v2.4.0` app while keeping local data; the next official patch release (`v2.4.1`, arm64 versionCode `204012`) can replace it.
5. If the keystore secrets are missing or the workflow fails, inspect the workflow logs before downloading; stable release assets are unaffected by a failed test build.

## Manual validation — Month balance widget

1. Install a debug/release build on the emulator (`flutter run`).
2. Record income and expenses in the current month (include one split/installment expense and one refunded expense), then open Monthly stats and note the current month's `Net` value.
3. Long-press the home screen → Widgets → CheapCheap → add **Month balance**.
4. Verify the widget shows the current month label and the same net amount as Monthly stats, formatted in the active currency/locale.
5. Add/edit/delete an income and an expense in the app; return to the home screen and verify the widget updates within 60 seconds without manual refresh.
6. Set a month with no transactions; verify it shows zero formatted amount, not blank.
7. Create a month with expenses greater than income; verify the negative balance has a minus sign.
8. Tap the widget; verify the app opens on the monthly home view.
9. Put the app offline and sign out; verify the widget still shows correct values.
10. Resize the Month balance widget from compact to wide, tall, and large launcher cells; verify its content scales to fit the available area, stays centered horizontally and vertically, and is not clipped or packed in the top-left.
11. Verify balance emphasis: positive balance shows green styling, an explicit `+` sign, and an upward directional icon; negative balance shows red styling, an explicit `−` sign, and a downward icon; zero shows neutral styling without sign/icon. Check both light and dark appearance for accessible contrast and confirm TalkBack announces positive/negative/zero rather than relying on color.

## Manual validation — Budget widget (percentage bar)

1. Enable a monthly budget with a limit and category filter (or all categories), with known spending. Also enable an annual budget with known spending.
2. Long-press home screen → Widgets → CheapCheap → add **Budget**.
3. Verify the configuration screen opens promptly before placement, with no indefinite black screen or app crash (Pixel 11/Android 17 regression). Confirm the enabled budgets list shows title, limit, and period; verify existing disabled budgets are not selectable. If configuration startup fails, a localized error message with a Close action must appear instead of a black screen.
4. Select the monthly budget and **Percentage bar**, then Save.
5. Verify the widget shows the budget title, spent, limit, percentage, and bar fill matching the Budgets screen (for example 120 of 300 → 40%).
6. Add/edit/delete/refund a transaction affecting the budget, and edit the budget limit/category/period; verify the widget updates within 60 seconds.
7. Raise spending above the limit (for example 330 of 300); verify the widget turns red, shows an alarm/warning sign and `Over budget`, the bar is capped full, and the percentage reads 110% (actual value >100%).
8. Set spending exactly equal to the limit (100%); verify no red alarm state and no warning sign.
9. Configure an annual budget widget; verify spending covers the current calendar year and matches the app.
10. Configure a budget with limit 0; verify a no-limit state appears with no percentage or false alarm.
11. Tap the widget; verify it opens the selected budget's stats screen.
12. Resize the percentage-bar Budget widget from compact to wide, tall, and large launcher cells; verify its content scales to fit the available area, stays centered horizontally and vertically, and the bar spans the available content width without clipping.

## Manual validation — Budget widget (fuel gauge)

1. Add a second Budget widget; configure a different (or same) budget and choose **Fuel gauge**.
2. Verify a semicircular dial with tick marks and a needle/indicator appears at the fraction corresponding to spending; numeric title, spent, limit, and percentage match the bar version for the same budget data.
3. Verify 100% shows a full needle/indicator without alarm; exceeding the limit keeps the needle at full scale, turns the widget red, shows visible alarm signs, and displays the real percentage >100%.
4. Change the widget representation between bar and gauge from the launcher reconfigure flow or the in-app Widgets screen; verify it updates without changing budget data.
5. Restart the app and reboot the device; verify both widgets keep their own selected budget and representation.
6. Remove one widget from the home screen; verify the other continues working and app transactions/budgets are unchanged.
7. At the minimum compact widget size, verify the entire fuel-gauge semicircle, tick marks, needle, and hub are visible inside the widget bounds with visible padding; nothing is cut off at the top, sides, or bottom.
8. Resize the fuel-gauge widget to wide, tall, and large square/rectangular launcher cells; verify the gauge and supporting text scale to use the available area and remain centered, and the semicircle stays fully contained without clipping.

## Manual validation — widget chooser previews (FR-034/SC-015)

1. Ensure the app has recognizable real data (for example a distinctive balance and a named budget) and open the device widget chooser.
2. Verify all four CheapCheap entries (Month balance, Month balance with "+", Budget, and tiny quick-add shortcut) show a visible representative preview rather than a blank/transparent card; each preview should match the corresponding placed widget's layout/control (including the "+" affordance and Budget bar style).
3. Verify the previews never display the real balance, budget title, or transaction values from step 1; they must use static sample values.
4. Switch the device/app language between English and Italian and toggle light/dark appearance; reopen the chooser and verify preview labels are localized and the preview background/text remain legible in both themes.
5. Check on an API 30 host or resource fallback path that `previewImage` provides a visible fallback when `previewLayout` is unavailable.

## Manual validation — quick-add balance variant and tiny shortcut (FR-032/FR-033/SC-014/SC-017)

1. Add the Month balance with "+" widget from the widget chooser and verify it shows the current month balance plus a visible "+" affordance with accessible contrast.
2. Tap the balance body: verify the app opens on the monthly home view. Return to home screen and tap "+": verify the existing Add expense form opens with the current month preselected.
3. Add expense from that form; return to home screen and verify the balance updates within 60 seconds. Cancel the form on another tap and verify no transaction is created.
4. Add the tiny quick-add widget: verify it occupies a 1×1 tile, shows one large centered "+" icon with no clipped/visible text, and remains legible in light/dark themes.
5. With TalkBack enabled, focus the tiny widget and the "+" affordance and verify the localized Add expense description is announced; tap each and verify the Add expense form opens with the current month preselected.
6. Verify both quick-add widgets never modify transactions or budgets until the user saves the existing Add expense form; verify the tiny widget has no visible label overflow or clipped plus icon.

## Manual validation — widget-tap launch from cold/background app (FR-036/SC-018)

1. Force-stop CheapCheap, return to the home screen, tap the Month balance widget: verify the app opens on the monthly home view with no black/blank screen; repeat for Month balance with "+" (balance body) and Budget widgets.
2. Force-stop CheapCheap again, tap the "+" on the Balance with "+" widget and then tap the tiny quick-add shortcut: verify each opens the existing Add expense form with the current month preselected and no black screen.
3. Open CheapCheap normally, send it to the background, then tap the Month balance and quick-add widgets from the home screen: verify the same destinations appear without black/blank screens.
4. Re-open the app from its launcher icon after these tests: verify normal startup still works and named in-app navigation (stats/config) is unaffected.

## Manual validation — responsive sizing and centering (FR-031/SC-013)

1. Place a Month balance widget, a Budget widget with Percentage bar, and a Budget widget with Fuel gauge on a launcher that supports resizing.
2. Set each widget to its minimum compact size: verify content is centered horizontally and vertically, not compressed in the top-left, and essential values remain readable; the fuel gauge is fully visible within bounds.
3. Resize each widget to wide, tall, and large square/rectangular cells: verify content scales to use the available area and remains centered; text is not stuck in a corner; the gauge grows within bounds without clipping; the bar spans the available content width.
4. Change app data, budget, language, or theme and trigger a widget update/resume: verify resized widgets stay centered and the gauge remains unclipped with updated values.
5. Restart the app and launcher/device: verify widget size, centering, and gauge bounds remain correct after recreation.

## Manual validation — Widgets screen, empty/error states, pinning

1. Open app Settings → Widgets.
2. Verify all four widget types (Month balance, Month balance with "+", Budget, tiny quick-add) are described and add actions/instructions are visible.
3. Verify installed Budget widgets are listed; edit one and confirm only that widget changes.
4. In the launcher config flow, press Back/Cancel; verify no widget is placed on a new placement and existing config is unchanged on reconfigure.
5. Disable or delete the budget used by a placed widget; verify the widget shows an unavailable/inactive state without stale figures; choose another enabled budget via edit/reconfigure and verify recovery.
6. Disable all budgets and start adding a Budget widget; verify the empty state explains a budget is needed and offers a direct path to create/enable one; cancel placement and confirm no widget is placed.
7. If the launcher supports pinning, use the in-app Add action; verify the configuration choices are requested before placement and the widget appears with the chosen budget/style. If pinning is unsupported, verify the screen shows instructions instead of failing.
8. Fresh installation: add a widget from the launcher before opening the app; verify a neutral placeholder (no invented numbers), then open the app and verify it updates.
9. Toggle device dark/light mode and app theme/language/currency between English and Italian; verify widget text, amounts, and palette update and remain legible.

## Manual validation — period rollover, accessibility, offline

1. Set emulator date to the last minutes of a month (for example Dec 31 23:58) with existing transactions; wait past midnight without opening the app (or use adb/device time change and allow the scheduled/periodic update). Verify the balance widget shows the new month (zero if empty), monthly budget spending resets, annual budget resets on January 1, and labels/percentages are correct.
2. Reopen the app after changing device timezone or clock; verify widgets resync and remain correct.
3. Enable TalkBack; focus all widget types and verify the month/budget title, signed balance (positive/negative/zero), amounts, percentage, over-budget/unavailable/no-limit status, and quick-add Add expense action are announced from the snapshot/accessibility text.
4. Resize the widgets (if launcher supports) and use a long budget title / large amounts; verify titles ellipsize but percentages, spent/limit, and over-budget status remain readable and no essential value is clipped.
5. Toggle airplane mode and sign out; repeat a balance update in app and verify widgets still refresh and show correct local data.
6. Inspect logs and the network: verify no financial amounts or tokens are logged and widgets perform no network calls.

## References

- Behavior requirements: [spec.md](./spec.md) (FR-001 to FR-036, SC-001 to SC-018)
- Design decisions and dependency research: [research.md](./research.md)
- Implementation plan and source layout: [plan.md](./plan.md)
- Native/Flutter contract: [contracts/home-widget-contract.md](./contracts/home-widget-contract.md)
- Data schema: [data-model.md](./data-model.md)
