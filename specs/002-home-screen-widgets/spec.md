# Feature Specification: Home Screen Widgets for Balance, Budget, and Quick Actions

**Feature Branch**: `002-home-screen-widgets`

**Created**: 2026-12-28

**Status**: Draft

**Input**: User description (translated from Italian): "Possibility to add widgets to the smartphone home screen, starting with one that allows seeing the month's balance and one that allows seeing a budget with the choice of which budget to use. The widget that will show the budget — one single budget chosen by the user, but there may be multiple different widgets — can be represented either as a bar that fills in percentage or as a gauge similar to a car's fuel gauge, which fills as the end of the budget is approached, turning red with alarm signs when the budget is exceeded."

## Clarifications

### Session 2026-12-28

- Q: When adding a Budget widget from the phone's widget chooser, when should the user choose its budget and visual representation? → A: Configure budget and representation when placing the widget from the widget chooser; editable later in the app's Widgets section.
- Q: How should the fuel-gauge budget representation look so acceptance checks match the intended style? → A: Semicircular dial with tick marks and a needle/indicator sweeping from empty to full.

### Session 2026-12-29

- Q: When a widget is resized, should its content adapt to the available area and stay centered for both widget types and both Budget representations? → A: Yes — Month balance and Budget (both percentage bar and fuel gauge) must scale their content to fit the available area and remain centered; the fuel-gauge semicircle must always stay fully inside the widget bounds.
- Q: What should the "+" button on the balance-with-plus widget and the small quick-add widget open when tapped? → A: Open the existing "Add expense" form directly with the current month preselected, matching the Home screen add button.
- Q: What should widget previews in the phone's widget chooser show? → A: Static representative previews with realistic sample values matching each widget's real layout, localized in English and Italian and adapted to light/dark themes; previews must not expose real user data.
- Q: How should positive or negative month balance be emphasized in the balance widgets? → A: Positive: green + explicit "+" sign + upward directional icon; negative: red + explicit "−" sign + downward directional icon; zero neutral; accessible description announces positive/negative/zero, not color alone, with accessible contrast in light/dark appearance.
- Q: What should the tiny quick-add widget show and how small should it be? → A: A 1×1 widget with one large centered "+" icon and no visible text, with a localized accessible description naming "Add expense"; tapping opens the Add expense form.
- Q: Under what conditions does the black screen after tapping a widget occur? → A: Only when the app is opened by tapping a widget (Month balance, Month balance with "+", or tiny quick-add shortcut); launching normally from the app icon works.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Current-month balance on the home screen (Priority: P1)

A user wants to check how much money is left for the current month without opening CheapCheap. They add the Month balance widget to the smartphone home screen. The widget shows the current calendar month's net balance, formatted in the app's active currency and locale, and keeps itself up to date when the user records or edits transactions in the app.

**Why this priority**: Seeing the month's balance at a glance is the simplest standalone value of the feature and delivers a useful widget even before the budget widget exists.

**Independent Test**: Add the Month balance widget to the home screen and confirm that the value and month label match the app's current-month statistics; then add, edit, and delete an income and an expense and confirm the widget updates on its own.

**Acceptance Scenarios**:

1. **Given** the current month has income and expenses, **When** the user adds the Month balance widget to the home screen, **Then** the widget displays the current month's net balance (total income minus total expenses), the month it refers to, and the amount in the app's active currency and locale, matching the app's monthly statistics.
2. **Given** the Month balance widget is on the home screen, **When** the user adds, edits, refunds, or deletes an income or expense in the app, **Then** the widget shows the updated balance within one minute without the user manually refreshing it.
3. **Given** the current month has no transactions, **When** the widget displays, **Then** it shows a clear zero balance in the active currency rather than a blank or erroneous value.
4. **Given** the account becomes negative for the month, **When** the widget displays, **Then** the negative balance is clearly indicated with a minus sign.
5. **Given** the calendar moves from one month to the next, **When** the widget refreshes at the new month, **Then** it shows the new month's balance (zero if no entries exist) and the new month label without the user opening the app.
6. **Given** the Month balance widget is visible, **When** the user taps it, **Then** the app opens on the monthly home view.
7. **Given** the Month balance widget is displayed, **When** the user resizes it to any supported widget size, **Then** its content scales to fit the available area and remains centered without clipping.
8. **Given** the Month balance widget displays a positive, negative, or zero balance, **When** it is rendered, **Then** positive amounts use green emphasis with an explicit "+" sign and upward icon, negative amounts use red emphasis with an explicit "−" sign and downward icon, zero uses neutral styling with no sign/icon, and assistive technology announces the balance sign/state (not color alone).

---

### User Story 2 - Budget widget with a user-selected budget and percentage bar (Priority: P1)

A user wants to keep a specific budget visible on the home screen. They add a Budget widget, choose which of their enabled budgets it represents, and view it as a percentage bar that fills from empty toward full as spending approaches the limit. The widget shows the budget title, amount spent, limit, and percentage used. When spending goes over the limit, the widget turns red and shows alarm signs.

**Why this priority**: The budget widget with a selectable budget is the core requested capability; the percentage bar gives a complete, immediately usable version of it.

**Independent Test**: Add a Budget widget, select an enabled budget, choose the percentage-bar representation, and verify that the displayed title, spent amount, limit, percentage, and bar fill match the app; then exceed the limit and confirm the red alarm state.

**Acceptance Scenarios**:

1. **Given** an enabled budget exists with a limit and current-period spending, **When** the user adds a Budget widget, selects that budget, and chooses the percentage-bar representation, **Then** the widget shows the budget title, amount spent, limit, percentage used, and a horizontal bar filled proportionally (for example, 120 of 300 shows 40% and a 40% filled bar).
2. **Given** the Budget widget is on the home screen, **When** the user adds, edits, deletes, or refunds a transaction affecting the budget, or changes the budget's limit, categories, period, or enabled state, **Then** the widget updates within one minute without the user manually refreshing it.
3. **Given** spending exceeds the budget limit (for example, 330 of 300), **When** the widget displays, **Then** it switches to a red warning style with one or more visible alarm signs, shows the real percentage greater than 100% (for example, 110%), indicates that the budget is exceeded, and keeps the graphical bar capped at full instead of overflowing.
4. **Given** spending equals the budget limit exactly (100%), **When** the widget displays, **Then** the bar is full and shows 100% without the red over-budget alarm state.
5. **Given** the selected budget is annual rather than monthly, **When** the widget displays, **Then** its spending and percentage cover the current calendar year; for a monthly budget they cover the current calendar month, consistent with the app.
6. **Given** the user adds a Budget widget from the device's widget chooser, **When** the widget is being placed, **Then** a configuration step lets the user choose an enabled budget and a visual representation before the widget appears; if the user cancels that step, no widget is placed.
7. **Given** the user adds a Budget widget on a supported Android device, **When** the configuration step opens, **Then** the form appears without an indefinite black screen or app crash; if the local data cannot be loaded, a localized error state is shown with a way to close it without placing a widget.
8. **Given** a Budget widget in either the percentage-bar or fuel-gauge representation is displayed, **When** the user resizes it to any supported widget size, **Then** its content scales to fit the available area and remains centered, and the fuel-gauge semicircle remains entirely inside the widget bounds without clipping.

---

### User Story 3 - Fuel-gauge budget representation (Priority: P2)

A user prefers a more visual, automotive-style budget display. When configuring a Budget widget, they choose the fuel-gauge representation instead of the percentage bar. The representation is a semicircular dial with tick marks and a needle/indicator that sweeps from empty to full as the budget is consumed and reaches full when the budget ends; if the budget is exceeded, the gauge turns red and shows alarm signs.

**Why this priority**: The user explicitly asked for two possible budget representations; the fuel-gauge style adds the second requested visual without changing how budgets are calculated or selected.

**Independent Test**: Configure a Budget widget with the fuel-gauge representation, verify that the gauge advances in proportion to spending and displays the same numbers as the percentage-bar version, then exceed the budget and confirm the gauge is full, red, and accompanied by alarm signs.

**Acceptance Scenarios**:

1. **Given** a budget is at 40% usage, **When** the user configures its Budget widget with the fuel-gauge representation, **Then** the widget shows a semicircular dial with tick marks and a needle/indicator advanced to approximately 40% of its scale, together with the budget title, spent amount, limit, and numeric percentage.
2. **Given** the fuel-gauge widget reaches the budget limit exactly, **When** the widget displays, **Then** the needle/indicator is at full scale (100%) without the over-budget alarm state.
3. **Given** spending exceeds the budget limit, **When** the fuel-gauge widget displays, **Then** the needle/indicator stays at full scale, the widget turns red with visible alarm signs, and the numeric percentage and exceeded-limit indication show the real value above 100%.
4. **Given** the same budget data is shown once as a percentage bar and once as a fuel gauge, **When** the user compares them, **Then** both show the same title, spent amount, limit, percentage, and over-budget status; only the visual representation differs.
5. **Given** an existing Budget widget, **When** the user changes its representation between percentage bar and fuel gauge, **Then** the widget updates to the new representation without requiring the budget or transactions to change.

---

### User Story 4 - Multiple independently configured budget widgets (Priority: P2)

A user tracks more than one budget on the home screen, for example monthly groceries as a bar and annual travel as a fuel gauge. They add multiple Budget widgets; each widget represents one selected budget and one selected representation, and each keeps its own choices.

**Why this priority**: The user expects more than one widget to coexist; independent configurations make the feature useful for real multi-budget tracking without coupling one widget to another.

**Independent Test**: Add two Budget widgets with different budgets and different representations, verify both display correctly, change one widget's configuration and confirm only that widget changes, then restart the app and device and verify both configurations persist.

**Acceptance Scenarios**:

1. **Given** the user wants to monitor two different budgets, **When** they add two Budget widgets and configure each with its own budget and representation, **Then** each widget displays the budget and representation assigned to it.
2. **Given** two Budget widgets exist, **When** the user changes the selected budget or representation of one widget, **Then** only that widget changes and the other keeps its existing budget and representation.
3. **Given** two Budget widgets exist, **When** the user removes one of them from the home screen, **Then** the other continues to display correctly and no app data is changed.
4. **Given** two Budget widgets display the same budget, **When** that budget's spending or limit changes, **Then** both widgets show the same updated figures.
5. **Given** configured Budget widgets exist, **When** the app is closed and reopened or the device restarts, **Then** each widget retains its selected budget and representation.

---

### User Story 5 - In-app widget setup and recovery from unavailable budgets (Priority: P3)

A user can find widget setup and management inside the app rather than remembering how the device's widget chooser works. They can see which budget widgets are configured, change their choices, and recover if a selected budget is deleted, disabled, or never created.

**Why this priority**: This makes the feature discoverable and resilient in everyday use and covers empty and error states required by the project's quality standards.

**Independent Test**: Open the app's widget settings, verify the available widget types and configured budget widgets are visible and editable; delete or disable a budget used by a widget and verify the widget shows a clear unavailable state instead of stale figures and can be pointed to another budget.

**Acceptance Scenarios**:

1. **Given** the user opens the app's Settings, **When** they look for widget options, **Then** a Widgets entry is available that presents all widget types (Month balance, Month balance with "+", Budget, and the tiny quick-add shortcut), explains or provides access to adding them to the home screen, and lists configured Budget widgets with the ability to edit their budget and representation.
2. **Given** a budget used by a Budget widget is disabled or deleted, **When** the widget next displays, **Then** it shows a clear unavailable or inactive state without stale spending figures, and the user can select another enabled budget.
3. **Given** no enabled budget exists when the user configures a Budget widget, **When** the configuration screen opens, **Then** it shows an explanatory empty state with a direct path to create or enable a budget, instead of an unusable picker.
4. **Given** the app has no local data yet (for example, fresh installation before the app is first opened), **When** the widget is displayed, **Then** it shows a neutral empty/placeholder state without inventing amounts and updates once data becomes available.
5. **Given** the user changes the app language between English and Italian or changes the app currency, **When** the widgets refresh, **Then** all widget text appears in the active language and amounts use the active currency and locale.

---

### User Story 6 - Quick-add balance widget and tiny expense shortcut (Priority: P2)

A user wants to record an expense straight from the home screen. They can use a Month balance widget variant that shows the balance together with a visible "+" action, or a tiny widget whose only purpose is to jump straight to adding an expense. Tapping the "+" or the tiny widget opens the app's existing "Add expense" form with the current month preselected; tapping the balance itself still opens the monthly home view.

**Why this priority**: Recording a daily expense is the most frequent action, and home-screen shortcuts reduce the time to add it without changing the existing expense form.

**Independent Test**: Place both quick-add widgets, tap "+" on the balance variant and tap the tiny shortcut, and verify the existing Add expense form opens with the current month preselected; save an expense and verify the balance widget updates.

**Acceptance Scenarios**:

1. **Given** the user places the Month balance widget variant with "+", **When** it displays, **Then** it shows the current month balance plus a visible "+" action; tapping the balance opens the monthly home view, while tapping "+" opens the existing Add expense form with the current month preselected.
2. **Given** the user places the tiny quick-add widget, **When** it is displayed and tapped, **Then** it shows a 1×1 tile with one large centered "+" icon and no visible text, exposes a localized "Add expense" accessibility description, and opens the existing Add expense form directly with the current month preselected.
3. **Given** the user saves an expense opened from either quick-add widget, **When** they return to the home screen, **Then** the Month balance widgets reflect the updated balance within one minute.

---

### User Story 7 - Representative previews in the widget chooser (Priority: P2)

A user browsing the phone's widget chooser wants to see what each CheapCheap widget will look like before placing it. Every widget entry shows a representative preview with realistic sample values matching its real layout, including the quick-add "+" affordance for its variant and the selected visual style of the Budget widget, localized in English and Italian and adapted to light/dark appearance.

**Why this priority**: Missing previews make the widgets harder to recognize and choose; representative previews reduce guesswork without exposing real financial data.

**Independent Test**: Open the device widget chooser, verify each CheapCheap widget entry displays a representative preview (not a blank card), and verify localization and light/dark adaptation.

**Acceptance Scenarios**:

1. **Given** the device widget chooser is opened, **When** the user browses the CheapCheap widget entries, **Then** each widget type (Month balance, Month balance with "+", Budget, and tiny quick-add) shows a representative preview matching its real layout and controls.
2. **Given** the app language is English or Italian or the device uses light or dark appearance, **When** the widget chooser previews are displayed, **Then** previews show localized labels and an appropriate light/dark appearance.
3. **Given** real user financial data exists in the app, **When** the widget chooser previews are displayed, **Then** previews use static sample values and do not expose real balances, budgets, or transactions.

---

### Edge Cases

- A month has no income or expenses: the balance widget shows zero in the active currency; a budget widget shows 0% spent (unless the budget has no limit set).
- The month ends and a new month starts, or a year ends and a new year starts: the balance and budget progress must switch to the new period without showing the previous period's figures as current.
- Transactions with installments or split payments: only the allocation falling in the active period counts toward that period's balance and budget progress.
- Recurring transactions: generated entries are counted in the periods where they apply, consistent with the app.
- Refunded expenses: excluded from both monthly balance spending and budget spending, consistent with the app.
- Income transactions: included in the month balance, never counted as budget spending.
- Budgets with no category filter count all expense categories; budgets with selected categories count only those categories.
- Spending exactly equal to the limit is not over budget; spending greater than the limit is over budget.
- Over-budget amounts greater than 100%: the graphic indicator stays inside its full boundary while numeric text communicates the actual percentage and that the budget is exceeded.
- A budget with a zero limit or no limit set: no percentage can be computed; the widget shows an unconfigured/no-limit state and never shows a false over-budget alarm.
- Selected budget disabled or deleted after placement: widget shows an unavailable/inactive state and offers recovery; it never shows stale progress as if current.
- Cancelling the configuration step while placing a Budget widget: no widget is placed and no configuration is stored.
- Two or more Budget widgets referencing the same budget: all update together from the same data.
- Long budget titles, very large currency amounts, small widget sizes, and large system font/text scaling: essential information (title, percentage, over-budget status) stays readable; non-essential text may be abbreviated or truncated.
- Resizing a widget to a larger or smaller supported size: content scales to use the available area while staying horizontally and vertically centered; the fuel-gauge semicircle and essential values remain fully visible inside the widget bounds without clipping.
- Device restart, app killed, or no network: widgets retain the last saved values and resume automatic updates without user intervention.
- Opening the app by tapping a widget while the app is closed or in the background: the app MUST reach the intended destination (monthly home view or Add expense form) and MUST NOT remain on a blank/black launch screen; launching from the app icon remains unaffected.
- App language, currency, or theme changes: widget labels, formatting, and legibility adapt accordingly.
- Screen reader active: month/budget title, amounts, percentage, and over-budget or unavailable state are announced.
- Adding or configuring a widget fails to load local data: the app MUST NOT crash or stay on an indefinite black screen; the Budget configuration shows a localized error state with a close action and does not place the widget.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Users MUST be able to add all offered widget types to the smartphone home screen from the device's widget chooser: a Month balance widget, a Month balance widget with quick-add "+", a Budget widget, and a tiny quick-add expense shortcut widget.
- **FR-002**: The Month balance widget MUST display the current calendar month's net balance, calculated as total income minus total expenses for that month, exactly matching the value shown by the app's monthly statistics for the same month.
- **FR-003**: Widget balance and budget calculations MUST follow the app's rules for allocating split payments and installments to periods, expanding recurring entries, and excluding refunded expenses from spending.
- **FR-004**: The Month balance widget MUST show the month the balance refers to, format the amount using the app's active currency and locale, show zero for months with no transactions, and clearly show a negative sign when the balance is negative.
- **FR-005**: Users MUST be able to place one or more Budget widgets on the home screen, with each Budget widget representing exactly one budget and one visual representation chosen by the user.
- **FR-006**: When the user adds a Budget widget from the device's widget chooser, a configuration step MUST open before the widget is placed, allowing the user to choose one of the app's enabled budgets (with at least the budget title and limit visible to distinguish them) and one visual representation (percentage bar or fuel gauge), with the percentage bar selected unless changed. Cancelling this step MUST NOT place a widget. The chosen budget and representation MUST remain editable later from the app's Widgets section. If no enabled budget exists, the configuration MUST show an explanatory empty state with a direct path to create or enable a budget.
- **FR-007**: Each Budget widget MUST show the budget title, amount spent, budget limit, percentage used, and a visual progress representation.
- **FR-008**: Budget widget spending MUST match the app's budget progress for the selected budget, following the budget's period (current calendar month for monthly budgets, current calendar year for annual budgets), its selected categories (or all expense categories when none are selected), and excluding income and refunded expenses.
- **FR-009**: For each Budget widget, the user MUST be able to choose between two visual representations: a horizontal percentage bar that fills proportionally from 0% to 100%, and a fuel-gauge-style semicircular dial with tick marks and a needle/indicator that sweeps from empty at 0% to full at 100%. The percentage bar MUST be the default representation when the user does not choose otherwise.
- **FR-010**: Both budget representations MUST display the numeric percentage used alongside the graphical progress.
- **FR-011**: When spending exceeds the budget limit, both budget representations MUST switch to an over-budget state with red warning styling, one or more visible alarm/warning signs, and an indication that the budget is exceeded, showing the real percentage above 100%. The graphical fill or dial indicator MUST stay within its full boundary while the numeric information reflects the actual overage.
- **FR-012**: When spending equals the budget limit exactly (100%), the widget MUST show a full progress indicator and 100% without the over-budget alarm state. The over-budget state applies only when spending is strictly greater than the limit.
- **FR-013**: When a budget has a zero limit or no limit set, the widget MUST show an unconfigured/no-limit state, without invalid percentages or a false over-budget alarm.
- **FR-014**: Over-budget status MUST NOT be communicated by color alone; it MUST include a visible alarm symbol or text and be exposed to assistive technologies.
- **FR-015**: Multiple Budget widgets MUST be supported simultaneously; each widget instance MUST retain its own selected budget and visual representation independently, configuring or removing one MUST NOT affect the others, and the same budget MAY be displayed by multiple widgets.
- **FR-016**: Users MUST be able to change the selected budget and visual representation of an already placed Budget widget, and the widget MUST update to the new configuration.
- **FR-017**: The app MUST provide a discoverable in-app Widgets section (within Settings) where users can see all CheapCheap widget types, find instructions or an action to add them to the home screen, and view and edit the configuration of each existing Budget widget.
- **FR-018**: If a selected budget is disabled or deleted after the widget was configured, the widget MUST show a clear unavailable or inactive state instead of stale or fabricated figures, and the user MUST be able to select another enabled budget.
- **FR-019**: Tapping the Month balance widget MUST open the app on the monthly home view; tapping a Budget widget MUST open the selected budget's details/statistics when available and otherwise open the app's home view.
- **FR-020**: Widgets MUST use the app's local on-device data and MUST work without an account, sign-in, or network connection, consistent with the app's offline-first behavior.
- **FR-021**: Widgets MUST automatically update after any app change that affects their displayed content — including adding, editing, deleting, refunding, or splitting transactions; changing a budget's amount, categories, period, or enabled state; and changing app language, currency, or theme — without manual widget refresh, with the updated content visible within one minute of the change being saved.
- **FR-022**: Widget content MUST automatically advance to the current period at calendar month and year boundaries — the balance and monthly budget progress start again for the new month and annual budget progress starts again for the new year — without requiring the user to open the app.
- **FR-023**: Widgets MUST continue showing the most recently saved data after the app is closed, the device restarts, or an update cannot complete, and MUST resume automatic updates without user action.
- **FR-024**: Before the app has local data available for the first time, widgets MUST show a neutral empty/placeholder state without inventing values and update once data becomes available.
- **FR-025**: All user-facing widget text — labels, month names, alarm/over-budget notices, and empty/unavailable states — MUST be provided in both supported languages (English and Italian) and follow the app's active language; amounts and currency MUST follow the app's active locale and currency settings.
- **FR-026**: Widgets MUST remain legible at each widget size offered by the device's widget chooser, including with long budget titles or large amounts (truncating or abbreviating non-essential text if needed while keeping percentage and over-budget status visible), and in both light and dark appearance with accessible contrast.
- **FR-027**: Each widget MUST expose accessible descriptions for screen readers containing its key information: widget type, month or budget title, relevant amounts, percentage used, and over-budget or unavailable status.
- **FR-028**: Widgets MUST NOT transmit financial data over the network, log amounts or financial details, or require account credentials; adding, reconfiguring, or removing widgets MUST NOT modify existing transactions or budgets.
- **FR-029**: Widget functionality and configuration MUST preserve compatibility with existing app data: adding, updating, or removing widgets MUST NOT alter or lose existing budget or transaction data.
- **FR-030**: Opening the Budget widget configuration MUST NOT leave the user on an indefinite black screen or crash the app. If local configuration cannot be loaded, it MUST show a localized error screen with a close action instead of a blank black screen.
- **FR-031**: When any CheapCheap widget is resized to any size supported by the launcher, its content MUST scale to fit the available widget area and remain centered horizontally and vertically. For the Budget fuel-gauge representation, the entire semicircular dial, including tick marks and needle/indicator, MUST stay fully inside the widget bounds without clipping.
- **FR-032**: The app MUST provide a Month balance widget variant that shows the current month balance together with a visible "+" action; tapping the balance MUST open the monthly home view, and tapping "+" MUST open the existing "Add expense" form with the current month preselected.
- **FR-033**: The app MUST provide a tiny quick-add widget sized for a 1×1 launcher cell that shows one large centered "+" icon and no visible text, exposes a localized accessibility description naming the "Add expense" action in English and Italian, and when tapped opens the existing "Add expense" form directly with the current month preselected.
- **FR-034**: Every CheapCheap widget entry offered in the device's widget chooser MUST display a representative preview before placement, using realistic sample values that match the widget's real layout (including the "+" action on the quick-add balance variant and the Budget visual style), localized in English and Italian and adapted to light/dark appearance; previews MUST NOT expose real user financial data.
- **FR-035**: Both Month balance widget variants MUST emphasize the balance sign: positive values use green styling, an explicit "+" sign, and an upward directional icon; negative values use red styling, an explicit "−" sign, and a downward directional icon; zero is neutral with no sign or direction icon. Emphasis MUST NOT rely on color alone, MUST use accessible contrast in light and dark appearance, and the accessibility description MUST announce whether the balance is positive, negative, or zero.
- **FR-036**: Opening the app from any widget tap MUST navigate to the intended destination (monthly home view for Month balance or its "+" balance body, Add expense form for the quick-add "+" or tiny quick-add shortcut, and Budget stats where available) whether the app was closed or already backgrounded; the app MUST NOT remain on a blank/black screen during or after launch.

### Key Entities *(include if feature involves data)*

- **Month balance**: A derived value for the current calendar month equal to total income minus total expenses, calculated with the app's allocation and refund rules. Not user-edited.
- **Budget**: An existing user-defined limit with a title, amount, period (monthly or annual), category selection, and enabled state. A Budget widget references exactly one enabled budget.
- **Budget progress**: A derived view of a budget for its active period, consisting of the spent amount, the limit, the percentage used, and whether the budget is exceeded or has no limit set.
- **Widget type**: The launcher entries offered by CheapCheap: Month balance, Month balance with quick-add "+", Budget, and the tiny quick-add shortcut. Only Budget widgets require a per-instance configuration; the quick-add widgets open the existing Add expense form rather than editing data themselves.
- **Widget configuration**: The local settings for a widget instance: widget type (Month balance types or Budget); for Budget widgets, the referenced budget and selected representation (percentage bar or semicircular fuel-gauge dial with needle/indicator). Each Budget widget configuration references exactly one budget, while several configurations may reference the same budget.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of verification cases covering income, expenses, split/installment transactions, recurring entries, refunded entries, negative months, and an empty month, the Month balance widget shows the same amount as the app's monthly statistics for the current month.
- **SC-002**: In 100% of verification cases, each Budget widget shows spent amount, limit, and percentage matching the app's budget progress for the selected budget and active period.
- **SC-003**: A user can add and configure a Budget widget for a chosen budget and visual representation in under 30 seconds after placing it, without consulting documentation.
- **SC-004**: 100% of tested changes to transactions or budgets in the app are reflected on affected widgets within 60 seconds without the user opening or manually refreshing the widget.
- **SC-005**: Whenever spending exceeds a budget limit, 100% of Budget widgets in both representations display red warning styling with visible alarm signs and the real percentage above 100%; 0% display the over-budget alarm when spending is at or below the limit, including exactly 100%.
- **SC-006**: Two or more Budget widgets with different budgets and representations retain independent configurations in 100% of tests across app restarts and device restarts, and reconfiguring one changes 0 other widgets.
- **SC-007**: In 100% of tested calendar month and year boundary cases, widgets display the new period's figures without the user opening the app.
- **SC-008**: Both widgets display correct values in 100% of tests performed in airplane mode and while signed out; no account or network connection is required to use them.
- **SC-009**: All widget text appears correctly in both English and Italian, and in both light and dark appearance; 0 essential values (budget title, percentage, over-budget status) are clipped at any widget size offered by the device.
- **SC-010**: In screen-reader verification, 100% of key widget information (month or budget title, amounts, percentage, over-budget or unavailable status) is announced.
- **SC-011**: Widget operations modify 0 existing transactions, budgets, or unrelated app settings.
- **SC-012**: In 100% of test runs on the supported Android test device (including Pixel 11/Android 17), adding the Month balance widget succeeds and opening the Budget widget configuration shows the form without black screen or crash; when startup fails it shows the localized error screen with a working close action.
- **SC-013**: In 100% of tested launcher sizes for all CheapCheap widget entries and both Budget representations, content is centered and fully contained within the widget bounds; 0% of tested sizes clip the fuel-gauge semicircle or essential values.
- **SC-014**: In 100% of verification runs, touching "+" on the quick-add balance widget or touching the tiny quick-add widget opens the Add expense form with the current month preselected; the quick-add widgets never place or edit a transaction by themselves.
- **SC-015**: In 100% of widget-chooser checks across all four CheapCheap widget entries, in English and Italian and in light/dark appearance, a representative preview is visible; 0% of previews are blank or display real user financial data.
- **SC-016**: In 100% of positive/negative/zero balance cases, both Month balance widget variants show the correct color, explicit sign, direction icon (or neutral zero state), sufficient contrast in light/dark appearance, and an accessibility description announcing positive/negative/zero; 0% rely on color alone.
- **SC-017**: In 100% of checks, the tiny quick-add widget renders as a 1×1 tile with one large centered "+" icon and no visible/clipped text, has accessible contrast in light and dark appearance, exposes the localized "Add expense"/"Aggiungi spesa" accessibility description, and opens the Add expense form on tap.
- **SC-018**: In 100% of widget-tap launch checks from a closed or backgrounded app, the app displays the intended destination (monthly home view or Add expense form) without remaining on a blank/black screen.

## Assumptions

- Android smartphones are the target platform for home-screen widgets, consistent with Android being the primary release target; widgets for other platforms are out of scope.
- "Month balance" means the current calendar month's net balance (income minus expenses), matching the app's existing monthly statistics "Net" value; it is not an all-time balance or a bank-account balance.
- Widgets read the app's local data and work offline; they do not require an account or network connection. Cloud-synced changes appear in widgets only after the normal app sync stores them locally.
- Only the app's enabled budgets are offered for selection in a Budget widget; a disabled budget is treated as unavailable. Both monthly and annual budgets are supported, with progress following the app's existing period rules.
- Multiple Budget widget instances may be added, each independently configured with one budget and one representation; the same budget may be shown on more than one widget. Both Month balance widget variants and the tiny quick-add shortcut require no configuration.
- Adding a Budget widget opens a configuration step before placement; cancelling it does not place a widget. Placed Budget widgets can be reconfigured later from the app's Widgets section.
- The percentage bar is the default representation when the user does not explicitly choose the fuel gauge.
- A budget counts as over budget only when spending is strictly greater than its limit; spending equal to the limit is exactly 100% and not in alarm.
- A zero or unset budget limit means no progress or percentage can be shown; the widget presents a no-limit state instead.
- Widget visual styling follows the app's visual identity and remains legible in both light and dark device appearances.
- Placing a widget on the home screen displays financial amounts to anyone who can see the unlocked device; masking or hiding amounts on the widget is not part of this initial version.
- Widgets are read-only displays; adding, editing, or deleting transactions and budgets happens inside the app.
- Widget setup and configuration are reachable from a Widgets section under the app's Settings.
- The tiny quick-add widget is a compact 1×1 shortcut with a large centered "+" icon and no visible label; its localized accessibility description names the Add expense action.
- Exact home-screen cell dimensions and resizing behavior vary by device launcher; widgets must remain readable, centered, and unclipped at the sizes their chooser offers.

## Out of Scope

- Widgets for iOS, iPadOS, desktop, or web platforms.
- Interactive actions on widgets such as quickly adding a transaction, editing a budget, or issuing a refund; tapping opens the app.
- Lock-screen widgets, notification widgets, Wear OS tiles, or live wallpapers.
- Additional widget types beyond Month balance (including its quick-add variant), Budget, and the tiny quick-add shortcut (for example category charts, statistics, reminders, or quests).
- Per-widget themes, fonts, or colors; widget-specific currency overrides (the app's active currency is always used).
- Cloud synchronization or sharing of widget configurations across devices or accounts.
- Masking, PIN protection, or privacy-mode hiding of amounts on the widget.
- Widgets that show data for a month or year other than the current one.
