# Contract: Recurring Preview Projection and Edit Controls

**Feature**: `004-fix-recurring-expenses` | **Plan**: [plan.md](../plan.md) | **Data Model**: [data-model.md](../data-model.md)

This is an internal UI/domain contract for the Flutter app; there is no external network API.

## 1. Recurrence Persistence Contract

`Recurrence.toJson()` emits all existing keys plus `active` (boolean). `Recurrence.fromJson()` reads `active` and defaults to `true` when the key is missing or null. Round-tripping any existing expense without `active` must remain valid and must not alter recorded financial fields.

`Expense` copy/update paths must allow:
- setting a new `Recurrence` when enabling or changing recurrence;
- clearing recurrence to `null` when selecting frequency `none`;
- preserving existing reminder metadata (`reminderEnabled`, `reminderDaysBefore`, `reminderMessage`) when editing schedule fields.

## 2. Domain Projection Contract

A pure domain function computes previews for a month:

```text
previewOccurrencesForMonth(
  List<Expense> expenses,
  DateTime month,
  {DateTime? now}
) -> List<RecurringOccurrence>
```

Where `RecurringOccurrence` exposes its source `Expense` and scheduled `DateTime` date.

Guarantees:
- Inputs are not mutated; no storage or network access occurs.
- Only expenses with `recurrence != null`, `recurrence.type != none`, and `recurrence.active == true` contribute previews.
- Requested `month` is matched by year and month; returned dates have normalized local date-only values within that month.
- Daily: one occurrence per calendar day in the month strictly after the source date and not before `dateOnly(now)`.
- Monthly: one occurrence in the month on the configured day (fallback source day) clamped to the month length; included only if strictly after the source date and not before `dateOnly(now)`.
- Yearly: occurs only in the month matching configured month (fallback source month), on configured day (fallback source day) clamped to that month length (Feb 29 → Feb 28 in non-leap years); same date filters.
- Never emit an occurrence on the source transaction date; no duplicates for the same `(source.id, date)`.
- Past months (when all candidate dates precede `dateOnly(now)`) yield no previews.
- Sorting: deterministic descending by date to match the monthly transaction list ordering, with stable source ordering.

`FinanceCalculator.expenseAllocationsForMonth()` and all recorded calculations remain unchanged and are the sole input for totals, statistics, budgets, widget snapshots, and exports.

## 3. Monthly View UI Contract

- Month day sections merge recorded allocations and preview occurrences by local calendar day, ordered newest first consistent with today.
- Each preview card displays:
  - the source name, note (when present), category/icon presentation, and signed formatted amount matching the source;
  - a visible localized preview badge/label (En: `Preview`, It: `Anteprima`) plus a recurring icon; distinction is not color-only;
  - semantic accessibility label identifying the entry as a preview with source name and amount/date.
- Tapping a preview opens the existing transaction edit screen for its source expense. It does not create, convert, or modify a separate transaction.
- Preview cards do not expose separate edit/delete menus.
- A month containing only previews shows those previews, not the empty-state message. A month with neither shows the existing empty state.
- Preview inclusion must not change the primary/effective recorded header total, statistics, budgets, widgets, or exports.
- **Parenthesized header final-balance preview (FR-023)**: the existing label must keep showing the parenthesized projected value next to the primary total whenever `projectedFullMonthTotal` differs from `effectiveMonthTotal`. `projectedFullMonthTotal` equals recorded `fullMonthTotal` plus the signed sum of preview occurrences for that month (`amount * (isIncome ? 1 : -1)`); when equal, parentheses are omitted. Past months have no previews and retain existing header behavior. This is the only display total that includes previews.

## 4. Edit Screen Recurrence Controls Contract

The existing transaction edit screen includes a recurrence section reachable without leaving the screen:

- **Frequency selector**: `None`, `Daily`, `Monthly`, `Yearly`, pre-filled with the source recurrence type (or `None`).
- **Monthly**: day-of-month selector pre-filled from the recurrence day or source transaction day.
- **Yearly**: month selector and day selector pre-filled from recurrence month/day or source transaction month/day.
- **Future payments control**: labelled control (En/It localized) to disable future payments for a recurring entry; changing it updates the in-memory active state. Selecting frequency `None` also ends recurrence.
- Any change updates the dirty state so the existing Save action becomes available; cancelling/leaving without saving discards changes.
- Saving persists the updated recurrence/active state via existing `AppState.updateExpense` and immediately refreshes previews when returning to the monthly view.
- Disabling future payments keeps the original recorded transaction and historical data untouched; re-enabling resumes future previews from the next eligible date.
- The section and its controls expose localized labels and accessible semantics.

## 5. Localization Contract

New keys must exist in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` (and generated localizations), including at minimum:
- preview badge/label (En: `Preview`, It: `Anteprima`);
- disable-future-payments label/hint;
- accessible preview label pattern including source name/amount/date.

No user-facing string may be hardcoded in widgets or domain code.

## 6. Verification Contract

Required automated coverage:
- Unit tests for all projection rules with fixed `now`: next-month monthly preview, daily multiple days, yearly matching month, month-end clamping (31 → 28/29/30 and back to 31), Feb 29 yearly fallback, source-date exclusion, same-month schedule before source date, past month exclusion, inactive recurrence exclusion, refunded source inclusion, deleted source absence, deterministic duplicates, and signed preview total for expenses/income.
- Model tests for `Recurrence` JSON round-trip including missing `active` defaulting true.
- Widget tests: next-month preview visible with badge and source details; preview tap opens source edit screen; recorded primary totals unchanged; month header shows parenthesized final-balance preview including recurring previews (and omits parentheses when totals match); edit screen prefill, frequency change, disable future payments, re-enable, save persistence, and localization/accessibility labels.
