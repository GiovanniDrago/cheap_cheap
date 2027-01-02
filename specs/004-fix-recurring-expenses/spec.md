# Feature Specification: Recurring Expense Previews and Edit Controls

**Feature Branch**: `004-fix-recurring-expenses`

**Created**: 2027-01-02

**Status**: Draft

**Input**: User description (translated from Italian): "A fix is needed for recurring expenses. Even when a monthly recurring expense is entered, in the following month the 'preview' of the expense that will occur that month does not appear. Also, when editing a recurring expense, the section that lets me change its frequency and disable it for future payments is missing."

## Clarifications

### Session 2027-01-02

- Q: Should preview entries affect the month total, statistics, budgets, and widgets, or should they stay display-only projections? → A: Display-only projections; they do not affect recorded totals, statistics, budgets, widgets, or past/recorded data.
- Q: When the user taps a preview entry in the month list, what should happen? → A: Open the edit screen of the source recurring transaction; never create a new recorded transaction.
- Q: Should the month header keep the final-balance preview shown in parentheses next to the month total, including recurring previews? → A: Yes. The primary/effective total stays recorded-only, while the parenthesized final-balance preview MUST include active recurring preview occurrences; statistics, budgets, widgets, and exports remain recorded-only.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See upcoming recurring entries in future months (Priority: P1)

A user records an expense (or income) and marks it as recurring — for example, a monthly rent on the 15th. When the user navigates to the following month, the expected occurrence is visible in that month's list on the scheduled date, clearly identified as a preview of the upcoming transaction. The user can immediately understand what will happen in that month without creating any additional transaction manually.

**Why this priority**: The reported defect is that previews of recurring entries do not appear in the next month. Without them, the user cannot plan upcoming months and the recurring setting appears to have no effect.

**Independent Test**: Create a monthly recurring expense dated in the current month, navigate to the next month, and confirm that the upcoming occurrence appears on the scheduled date as a clearly marked preview with the same details as the source entry and that the month header shows the parenthesized final-balance preview including it.

**Acceptance Scenarios**:

1. **Given** a saved expense with an active monthly recurrence on day 15, **When** the user opens the next month's view, **Then** an entry appears on day 15 as a preview with the same name, amount, category, icon, note, and expense/income type as the source entry.
2. **Given** a saved recurring expense, **When** the user navigates through several future months, **Then** each month shows the preview occurrences that fall in that month according to the recurrence frequency.
3. **Given** a daily recurring entry, **When** the user opens a future month, **Then** a preview appears for each day of that month that follows the source entry date.
4. **Given** a yearly recurring entry, **When** the user opens the month in which the next yearly occurrence falls, **Then** a preview appears on the configured month and day.
5. **Given** a preview entry, **When** the user looks at the month list, **Then** the preview is visually and textually distinguishable from recorded transactions without relying on color alone.
6. **Given** an existing recurring entry created before this fix, **When** the user opens subsequent months after updating the app, **Then** its upcoming previews appear without requiring the user to re-enter the entry.
7. **Given** a preview entry is displayed in a future month, **When** the user taps it, **Then** the edit screen of the source recurring transaction opens so the user can review or change its recurrence, and no new recorded transaction is created.
8. **Given** a month has active recurring preview occurrences, **When** the user views the month header, **Then** the primary total remains based on recorded transactions only and the parenthesized final-balance preview includes the recurring preview occurrences and is shown whenever it differs from the primary total.

---

### User Story 2 - Change the recurrence frequency while editing (Priority: P1)

A user opens an existing expense for editing and wants to change how often it repeats — for example, from monthly to yearly, or to another monthly day. The edit screen includes a recurrence section pre-filled with the current recurrence setting, allows choosing the new frequency and schedule details, and saves the change so future previews follow the new schedule.

**Why this priority**: The edit screen currently has no recurrence section at all for existing expenses. Users cannot correct or change a recurring entry without deleting it and creating a new one.

**Independent Test**: Open an existing recurring expense for editing, confirm the recurrence section shows its current frequency and schedule, change the frequency (for example, from monthly to yearly), save, and confirm that future previews follow the new frequency.

**Acceptance Scenarios**:

1. **Given** an existing recurring expense, **When** the user opens its edit screen, **Then** a recurrence section is present and pre-filled with the current frequency and schedule details.
2. **Given** the recurrence section is open, **When** the user selects a different frequency (none, daily, monthly, or yearly), **Then** the controls relevant to the chosen frequency are shown and can be edited.
3. **Given** the user changes the frequency or schedule details, **When** the user saves the expense, **Then** the new recurrence is stored and future previews immediately reflect the new schedule.
4. **Given** the user changes the recurrence frequency multiple times, **When** the user saves each change, **Then** no duplicate previews or duplicate recorded transactions are produced.
5. **Given** an expense without recurrence, **When** the user opens its edit screen, **Then** the recurrence section is available and the user can enable a recurrence type and schedule.

---

### User Story 3 - Disable a recurring entry for future payments (Priority: P1)

A user no longer expects a recurring payment to continue, such as a cancelled subscription. While editing the recurring expense, the user disables it for future payments. Once saved, no future previews appear for that entry, while the historical recorded transaction and previously recorded months remain unchanged.

**Why this priority**: Without a way to stop future occurrences, users cannot terminate a recurring commitment and would keep seeing unwanted previews indefinitely.

**Independent Test**: Open an existing recurring expense, disable future payments, save, and confirm that no previews appear in any later month while the original recorded transaction remains intact.

**Acceptance Scenarios**:

1. **Given** an existing recurring expense, **When** the user opens its edit screen, **Then** a control to disable future payments is available and clearly labelled.
2. **Given** the user disables future payments and saves, **When** the user opens the next month and later months, **Then** no preview occurrences appear for that entry.
3. **Given** future payments were disabled, **When** the user checks the original recorded transaction and past months, **Then** the original transaction and all previously recorded data are unchanged and nothing was deleted.
4. **Given** future payments were disabled, **When** the user later re-enables the recurrence and saves, **Then** future previews resume from the next scheduled date without recreating missed dates from the disabled period.
5. **Given** a recurring entry is disabled for future payments, **When** the app is restarted, **Then** the disabled state persists and future previews remain absent.

---

### Edge Cases

- **Month-end clamping**: A monthly recurrence configured for day 31 must fall on the last day of shorter months (for example, 28 or 29 in February, 30 in April) and must return to day 31 in months that have it, without drifting permanently to an earlier day.
- **Leap-day yearly recurrence**: A yearly recurrence configured for February 29 must fall on February 28 in non-leap years and on February 29 in leap years.
- **Schedule day different from the source date**: A monthly or yearly schedule whose configured day is earlier than the source transaction date must not create a preview before the source transaction; the first preview is the next scheduled date strictly after the source transaction.
- **Current-month previews**: In the current month, only preview dates that are not in the past may appear; dates already passed without a recorded transaction are not shown as previews.
- **Past months**: Browsing a month in the past shows recorded transactions only, not missed recurring previews.
- **Duplicate prevention**: The date of the source recorded transaction must never also appear as a separate preview for the same schedule.
- **Recurring income**: Income entries support the same recurrence previews and schedule editing as expenses.
- **Source deletion**: Deleting the source recurring entry removes its future previews.
- **Source refund**: Refunding the source transaction does not by itself disable its future recurring previews.
- **Time zones and daylight-saving changes**: Occurrence dates are determined by the local calendar date and must not shift to another day.
- **Empty state**: A future month containing only previews must still display them; a future month with neither recorded transactions nor previews keeps the existing empty state.
- **Header preview with only recurring entries**: A future month with no recorded transactions but active recurring previews shows the recorded primary total (zero) and the parenthesized final-balance preview reflecting the signed preview amounts.
- **Header preview in past months**: Past months have no preview occurrences and keep the existing recorded full-month total behavior unchanged.
- **No parentheses when totals match**: When the projected final balance equals the effective total, the existing behavior of omitting the parenthesized preview is preserved.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST compute and display preview occurrences for every saved expense or income whose recurrence is active.
- **FR-002**: Preview occurrences MUST appear in the month list of the month containing their scheduled date.
- **FR-003**: Daily recurrence MUST produce one preview on every calendar day strictly after the source transaction date.
- **FR-004**: Monthly recurrence MUST produce one preview per month on the configured day of month; when that day does not exist in a month, the occurrence MUST use that month's last day without changing the configured day for later months.
- **FR-005**: Yearly recurrence MUST produce one preview per year on the configured month and day; February 29 MUST fall back to February 28 in non-leap years.
- **FR-006**: Preview occurrences MUST only be generated for dates strictly after the source transaction date and not earlier than the current calendar day.
- **FR-007**: The source transaction date MUST NOT be displayed twice (as a recorded transaction and as a preview) for the same recurring entry.
- **FR-008**: A preview occurrence MUST display the same name, amount, category, icon, note, and expense/income type as its source recurring entry.
- **FR-009**: Preview occurrences MUST be clearly distinguishable from recorded transactions through a visible textual label or badge plus a visual cue, not through color alone.
- **FR-010**: Preview occurrences MUST NOT be stored as independent transactions; viewing or navigating months repeatedly MUST NOT create duplicates, and previews MUST NOT alter recorded primary monthly totals, statistics, budgets, home-screen widget values, or exported transaction data. The parenthesized final-balance preview in the month header is a display projection and MUST include preview occurrences as specified in FR-023.
- **FR-011**: The edit screen for an existing transaction MUST include a recurrence section that is pre-filled with the transaction's current recurrence state.
- **FR-012**: The recurrence section MUST allow selecting none, daily, monthly, or yearly recurrence and editing the schedule details relevant to the selected frequency (day of month for monthly; month and day for yearly).
- **FR-013**: Saving the edit screen MUST persist the chosen recurrence frequency and schedule details and MUST immediately update future previews everywhere they are displayed.
- **FR-014**: The recurrence section MUST provide a clearly labelled control to disable the entry for future payments.
- **FR-015**: Disabling future payments MUST stop all future previews for that entry while preserving the original recorded transaction and all historical data.
- **FR-016**: Re-enabling a disabled recurrence MUST resume previews from the next scheduled date without generating previews for the disabled period.
- **FR-017**: Changes to recurrence frequency or schedule details MUST NOT modify or delete already recorded historical transactions.
- **FR-018**: Deleting the source transaction MUST remove all of its future previews.
- **FR-019**: All previews and recurrence controls MUST work offline, persist across app restarts, and display immediately when the user navigates between months or saves changes.
- **FR-020**: All new user-facing text (preview label, recurrence controls, edit section) MUST be available in both supported languages, English and Italian, and MUST be exposed correctly to screen readers.
- **FR-021**: Existing recurring transactions created before this feature MUST produce previews without requiring data re-entry or manual migration.
- **FR-022**: Tapping a preview occurrence MUST open the edit screen of its source recurring transaction and MUST NOT create, convert, or modify a separate recorded transaction.
- **FR-023**: The month header MUST keep showing a parenthesized final-balance preview next to the month total whenever the projected final balance differs from the effective total; the projected final balance MUST combine recorded full-month allocations with the signed amounts of that month's preview occurrences, while the primary/effective total and all non-header calculations remain recorded-only and the parenthesized preview is omitted when both values match.

### Key Entities *(include if feature involves data)*

- **Recurrence schedule**: The rule attached to a recorded transaction describing whether and how it repeats; includes the recurrence type (none, daily, monthly, yearly), the relevant day and/or month, and whether future repetitions are active.
- **Recorded transaction**: An actual saved expense or income with its date, name, amount, category, icon, note, and income/expense type; serves as the source for a recurrence schedule.
- **Preview occurrence**: A computed, non-stored projection of a future repetition of a recurring transaction, tied to its source transaction and displayed on its scheduled date in the month view.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of verification cases for active daily, monthly, and yearly recurrences, navigating to the next applicable month shows the expected preview occurrence on the correct date.
- **SC-002**: In 100% of date-edge verification cases (day 31 in short months, February 29 in non-leap years, schedule day before source date, current month with past dates), previews fall on the correct date with no duplicate on the source date.
- **SC-003**: Repeated month navigation, reopening the app, and restarting the app produce 0 duplicate previews and 0 automatically created recorded transactions.
- **SC-004**: In 100% of verification cases, previews leave recorded primary monthly totals, statistics, budgets, widget values, and exported data unchanged, while remaining clearly distinguishable from recorded transactions.
- **SC-008**: In 100% of verification cases where active recurring previews change the projected final balance, the month header shows the parenthesized final-balance preview including those previews next to the recorded effective total; when a future month contains only an 800 monthly expense preview, the parenthesized preview shows the negative projected balance alongside the recorded zero primary total.
- **SC-005**: Users can open an existing recurring transaction and change its frequency in at most 4 interactions before saving, with the save persisting across app restarts.
- **SC-006**: Users can disable future payments for an existing recurring transaction in at most 3 interactions before saving; after saving, 0 previews appear in future months and the original transaction remains present.
- **SC-007**: In 100% of checks in English and Italian, preview labels and recurrence controls are localized and usable with a screen reader.

## Assumptions

- Preview occurrences are informational projections only. Actual transactions are never created automatically, and recorded primary totals, statistics, budgets, widgets, and exports continue to include only recorded transactions. The month header's parenthesized final-balance preview is the single display projection that includes preview occurrences.
- Previews are displayed in the existing monthly view where transactions are listed; a separate upcoming-transactions screen is out of scope.
- Supported recurrence frequencies remain the existing choices: none, daily, monthly, and yearly. Weekly or custom intervals are out of scope.
- Recurrence is anchored to the source recorded transaction's date; there is no separate start date or end date other than the ability to disable future payments.
- Existing recurring entries are reused as-is; no data re-entry or manual migration is required.
- Both expenses and income support recurrence previews and the same edit controls.
