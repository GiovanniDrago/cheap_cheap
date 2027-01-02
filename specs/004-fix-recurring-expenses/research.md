# Research: Recurring Expense Previews and Edit Controls

**Date**: 2027-01-02 | **Plan**: [plan.md](./plan.md) | **Spec**: [spec.md](./spec.md)

## Current State Findings

- `Recurrence` already persists `type` (`none`, `daily`, `monthly`, `yearly`), `dayOfMonth`, `monthOfYear`, and reminder metadata, but has no active/disabled flag.
- `ExpenseFormScreen` can set recurrence while creating an expense, but `ExpenseDetailScreen` has no recurrence controls and `_buildExpense()` never updates `recurrence`.
- `FinanceCalculator.expenseAllocationsForMonth()` only expands split installments (`Expense.allocations()`); recurring metadata is ignored, so future months show no recurring entries at all.
- Monthly totals, statistics, budgets, home-screen widgets, and exports all consume recorded allocations from the same domain layer.
- The monthly view (`HomeScreen`) groups `ExpenseAllocation` items by day and opens `ExpenseDetailScreen` on tap.

## Decisions

### D1 — Keep preview occurrences out of recorded allocations

**Decision**: Add a separate pure Dart `RecurrenceCalculator` that returns transient preview occurrences for a month. Leave `FinanceCalculator.expenseAllocationsForMonth()` and every recorded-total/statistics/budget/widget/export path untouched.

**Rationale**: The clarified behavior says previews are display-only and must not change recorded primary totals, statistics, budgets, widgets, or past/recorded data. Keeping projections in a separate domain API makes that invariant structural rather than relying on filters in many consumers. The single specified display projection that includes previews is the month header's parenthesized final-balance preview (see D7).

**Alternatives considered**:
- Add `isPreview` allocations into `expenseAllocationsForMonth()` and filter them everywhere: rejected because every existing consumer (statistics, budgets, widget snapshot, exports, trophies) would need changes and could silently count projections.
- Store generated recurring expenses: rejected because it would duplicate data, create background mutation complexity, and violate the clarification that no transactions are auto-created.

### D2 — Backward-compatible `isActive` flag on recurrence

**Decision**: Add `bool isActive` to `Recurrence`, defaulting to `true`. Serialize as `active` in `Recurrence.toJson()`; parse missing values as `true`. Disabling future payments sets `isActive = false` without discarding frequency/day/month, so re-enabling restores the schedule.

**Rationale**: Existing saved expenses contain recurrence JSON without an active field; defaulting to `true` preserves their behavior and triggers previews after the fix with no migration. Retaining schedule fields makes "disable future payments" reversible per FR-016.

**Alternatives considered**:
- Set `type = none` when disabling: simpler, but loses the original schedule and makes re-enabling require re-entering frequency/day/month.
- Add an end date: more complex than required; there is no specified end date and a single active flag covers cancellation.

### D3 — Deterministic local-date recurrence projection

**Decision**: `RecurrenceCalculator.previewOccurrencesForMonth(expenses, month, now)` processes each expense with a recurrence whose type is not `none` and whose `isActive` is true. For each:
- Daily: every calendar day in the target month strictly after the source transaction date and not before `dateOnly(now)`.
- Monthly: the configured day (fallback: source date day) clamped to the target month's last day; included only when strictly after the source date and not before `dateOnly(now)`.
- Yearly: only when the target month matches `monthOfYear` (fallback: source date month), using the configured day clamped to that month's length (Feb 29 → Feb 28 in non-leap years); same date filters.
- Never emit the source transaction date; past months/filters exclude missed dates before today.

Use local calendar dates and an injectable `now` (default `DateTime.now()` at the call site) for deterministic tests.

**Rationale**: This directly encodes FR-003–FR-007 and the edge cases without changing persisted transaction dates. Computing per requested month avoids materializing unbounded future schedules and keeps navigation fast.

**Alternatives considered**:
- Generate all occurrences from anchor to month: rejected because it is unnecessary work and complicates the "not before today" filter; direct candidate calculation for the target month is O(recurring expenses) per month.
- Use UTC/time math: rejected because the app displays local calendar dates and DST shifts must not move an occurrence to another day.

### D4 — Preview presentation and tap behavior in the monthly view

**Decision**: Extend the monthly view data to carry both recorded allocations and preview occurrences; group both by local day. Preview rows render a localized badge/text (for example "Preview"/"Anteprima") and a recurring icon in addition to a subtle visual treatment, show the same source details and signed amount formatting, and open the source transaction's `ExpenseDetailScreen` on tap. Preview rows do not appear in long-press action menus and never create/modify a separate transaction. An otherwise empty month containing only previews displays them instead of the empty-state message.

**Rationale**: Matches US1, FR-008–FR-010, FR-022, and the clarification that tapping opens the source edit screen. Text plus icon avoids relying on color alone.

**Alternatives considered**:
- Show previews only as a separate non-interactive banner: rejected because the spec requires them on their scheduled date in the month list and tappable to edit the source.
- Add a "make actual" action: rejected as out of scope and would introduce transaction creation.

### D7 — Restore month header final-balance preview including recurring occurrences

**Decision**: Keep `HomeScreen`'s primary `effectiveMonthTotal` and recorded allocations unchanged. For the header label, compute `previewSignedTotal` from the month's preview occurrences (`source.amount` signed by `source.isIncome`) and pass `fullMonthTotal + previewSignedTotal` as the parenthesized `fullTotal` to the existing `_formatMonthTotalLabel`. Preserve the existing rule that omits parentheses when projected and effective totals match. Past months produce no previews, so behavior is unchanged; future months with only recurring previews show the recorded primary total (typically zero) with the parenthesized projected balance. Add a pure helper on `RecurrenceCalculator` for the signed preview total and cover both unit and widget behavior.

**Rationale**: The clarified requirement (FR-023/SC-008) explicitly asks to restore the parenthesized final-balance preview next to the month total, including recurring previews. This reuses the existing header formatting contract without changing recorded totals, statistics, budgets, widgets, or exports, and naturally handles current, future, and past months.

**Alternatives considered**:
- Add previews to `FinanceCalculator` recorded allocations/totals: rejected because it would leak projections into statistics, budgets, widgets, and exports and contradict recorded-total invariants.
- Always show parentheses even when totals match: rejected because the existing UI hides identical values and the clarified requirement preserves current formatting behavior.
- Replace the primary total with the projected total: rejected because the user asked for the preview in parentheses next to the month total, keeping the recorded total primary.

### D5 — Recurrence section on the existing edit screen

**Decision**: Add a recurrence `ExpansionTile`/card to `ExpenseDetailScreen`, initialized from the expense's current recurrence:
- frequency dropdown: none, daily, monthly, yearly;
- day-of-month selector for monthly, month + day selectors for yearly;
- a clearly labelled toggle/switch to disable future payments (active/inactive) for recurring entries;
- all changes call `_markDirty()` and participate in `_hasChanges()`;
- `_buildExpense()` builds `null` when frequency is none, otherwise a `Recurrence` preserving existing reminder metadata (`reminderEnabled`, `reminderDaysBefore`, `reminderMessage`) and setting `isActive`.

The create form continues to create active recurrences by default (`isActive: true`).

**Rationale**: Directly satisfies US2/US3 and FR-011–FR-017. Using the existing edit screen and save FAB avoids adding a new screen or navigation path and guarantees persistence through the existing `AppState.updateExpense`/`_persist` path.

**Alternatives considered**:
- Make recurrence editable only in a new dedicated screen: rejected for scope and UX overhead; the existing screen already owns transaction editing and dirty/save state.
- Automatically disable recurrence when the transaction date changes: not required and could surprise users; users explicitly control frequency and future payments.

### D6 — Localization, accessibility, and verification

**Decision**: Add all new labels to `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` and regenerate localization code. Provide semantic labels for preview entries and recurrence controls. Add unit tests for `RecurrenceCalculator` (including the signed preview total) and `Recurrence` JSON, plus widget tests covering preview rendering/tap, the parenthesized header preview including previews, and edit-screen controls. Run `flutter analyze` and `flutter test`.

**Rationale**: Required by the constitution (English working language, ARB localization, tests for financial/date logic, Definition of Done including accessibility) and verifies the clarified behavior end-to-end.

**Alternatives considered**:
- Hardcode labels: rejected by the constitution.
- Only manual device testing: rejected because date calculations must be covered by deterministic unit tests and the repository requires tests for financial/calculation changes.
