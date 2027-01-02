# Data Model: Recurring Expense Previews and Edit Controls

**Feature**: `004-fix-recurring-expenses` | **Plan**: [plan.md](./plan.md) | **Spec**: [spec.md](./spec.md)

## Persisted Entities

### Recurrence (existing, extended)

Attached to a recorded `Expense` when `recurrence` is not null. Persisted inside the existing expense JSON under the `recurrence` key.

| Field | Type | Rules |
|---|---|---|
| `type` | enum `RecurrenceType` (`none`, `daily`, `monthly`, `yearly`) | Existing values; `none` means no recurrence. |
| `dayOfMonth` | integer 1–31, nullable | Used for `monthly`; also used as the day for `yearly` and fallback day for legacy/incomplete data. Values above the target month's length are clamped for that occurrence only. |
| `monthOfYear` | integer 1–12, nullable | Used for `yearly`; fallback to the source transaction month when absent. |
| `reminderEnabled` | boolean, default `false` | Existing reminder metadata preserved when editing recurrence. |
| `reminderDaysBefore` | integer, default `1` | Existing reminder metadata preserved. |
| `reminderMessage` | string, default `''` | Existing reminder metadata preserved. |
| `active` | boolean, default `true` | NEW. `true` means future occurrences generate previews; `false` means future payments are disabled while the schedule fields are preserved for re-enabling. |

#### JSON contract (backward compatible)

```json
{
  "type": "monthly",
  "dayOfMonth": 15,
  "monthOfYear": null,
  "reminderEnabled": false,
  "reminderDaysBefore": 1,
  "reminderMessage": "",
  "active": true
}
```

- Writing always includes `active`.
- Reading missing/null `active` defaults to `true`, so all existing stored expenses become active recurring schedules with no migration.
- Reading an unknown `type` keeps the existing fallback to `none`.
- Existing CSV/JSON export/import columns and cloud sync payloads remain valid; the extra boolean is additive.

#### State rules

- Active schedule: `type != none && active == true` → eligible to produce previews.
- Disabled future payments: `active = false`, `type` and schedule fields retained; no previews are generated.
- Re-enable: set `active = true`; previews resume from the next eligible date relative to the current calendar day, without backfilling dates from the disabled period.
- Set frequency to `none`: recurrence becomes `null` on the expense; no previews are generated.
- Deleting the source expense removes the schedule and its previews.

### Expense (existing, unchanged except recurrence editability)

| Field | Notes |
|---|---|
| `id` | Stable source identity; previews reference their source via this entity. |
| `date` | Source transaction date; anchor for recurrence projections. |
| `name`, `amount`, `isIncome`, `iconId`, `categoryId`, `note` | Copied to preview display. |
| `recurrence` | The extended `Recurrence` above or null. |
| `splitPlan`, `refundDate`, `refundNote`, reminder fields | Unchanged; recorded allocations and reminders continue to use existing rules. |

## Transient Entities (never persisted)

### RecurringOccurrence

A computed preview of one future repetition for display in a specific month.

| Field | Type | Rules |
|---|---|---|
| `source` | `Expense` | The recorded transaction that owns the active recurrence. |
| `date` | local calendar `DateTime` | Scheduled occurrence date in the requested month (time-of-day normalized to date only). |

**Identity/uniqueness**: identified by `(source.id, date)`. For each source schedule at most one preview may exist per calendar date in a requested month.

**Validation/invariants**:
- `source.recurrence` is non-null, `type != none`, and `active == true`.
- `date` is strictly after `dateOnly(source.date)`.
- `date` is not before `dateOnly(now)` (current local calendar day).
- `date` falls within the requested month's year/month and is a valid calendar date.
- The source date is never emitted as a preview.
- Past months (all dates before today) produce no previews.

### Derived header preview values (computed, never persisted)

| Value | Definition |
|---|---|
| `effectiveMonthTotal` | Existing recorded total through today (or full recorded total for past months, zero for future months). Unchanged by previews. |
| `fullMonthTotal` | Existing recorded full-month allocation total (refunds excluded). Unchanged by previews. |
| `previewSignedTotal` | Sum of `occurrence.source.amount * (occurrence.source.isIncome ? 1 : -1)` over the month's preview occurrences. |
| `projectedFullMonthTotal` | `fullMonthTotal + previewSignedTotal`, displayed only as the parenthesized value next to the month total when it differs from `effectiveMonthTotal`. |

These values are computed in the UI/domain display path only; none are stored, synced, exported, or fed into statistics, budgets, or widgets.

## Derived Data Flow

```text
Recorded Expense (persisted, with Recurrence)
        │
        ├── recorded allocations (existing) ──► FinanceCalculator ──► totals, statistics, budgets, widgets, exports
        │                                                        (UNCHANGED; previews excluded)
        │
        └── active recurrence metadata ──► RecurrenceCalculator(month, now) ──► List<RecurringOccurrence>
                                                                                   │
                                                                                   ├──► HomeScreen month list (display-only)
                                                                                   │    + tap → source ExpenseDetailScreen
                                                                                   │
                                                                                   └──► signed preview total + fullMonthTotal
                                                                                        → parenthesized header final-balance preview
```

## UI State (edit screen)

| State | Initial value | Notes |
|---|---|---|
| recurrence frequency | existing `recurrence?.type ?? none` | Drives visible schedule controls. |
| recurrence day | existing `recurrence?.dayOfMonth ?? source.date.day` | Used for monthly and yearly. |
| recurrence month | existing `recurrence?.monthOfYear ?? source.date.month` | Used for yearly. |
| future payments enabled | existing `recurrence?.active ?? true` | Shown as disable/enable control for recurring entries; persisted as `active`. |
| dirty flag | existing `_hasChanges()` comparison | Must account for recurrence changes so Save appears after edits. |
| reminder metadata | existing recurrence reminder fields | Preserved when frequency/schedule/active changes; default values for newly enabled recurrence. |

## Existing Data Compatibility

- No migration step or new storage key is required.
- Legacy expenses with recurrence JSON lacking `active` parse as active and immediately produce previews.
- Legacy expenses with no recurrence parse unchanged and produce no previews.
- No preview occurrences are written to storage, so restarting or syncing cannot duplicate them.
- Derived header preview values are recomputed from current expenses and the current local date; they are never persisted.
