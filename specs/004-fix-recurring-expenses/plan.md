# Implementation Plan: Recurring Expense Previews and Edit Controls

**Branch**: `004-fix-recurring-expenses` | **Date**: 2027-01-02 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/004-fix-recurring-expenses/spec.md`

## Summary

Fix recurring expenses so future occurrences appear as clearly marked preview entries in the monthly view, restore the month header's parenthesized final-balance preview including recurring occurrences, and expose recurrence controls when editing an existing transaction. All recurrence projection logic lives in a new pure Dart domain helper that computes non-persisted preview occurrences for a requested month from active `Recurrence` metadata. Recorded primary totals, statistics, budgets, home-screen widgets, and exports keep using recorded allocations only; the monthly header's parenthesized final-balance preview is the single display projection that combines recorded full-month allocations with signed preview occurrences. The monthly view merges recorded allocations with preview occurrences by day, renders previews with a localized badge/icon, and opens the source transaction's edit screen on tap without creating a new transaction. The edit screen gains a recurrence section initialized from the transaction's current recurrence, supporting frequency/day/month changes and an active/disabled toggle for future payments, persisted through the existing expense JSON with a backward-compatible default.

## Technical Context

**Language/Version**: Dart stable (`sdk: ^3.10.7`), Flutter stable (CI uses `3.41.6`)

**Primary Dependencies**: existing `flutter`, `provider`, `intl ^0.20.2`, `shared_preferences ^2.3.2`, `flex_color_scheme ^8.2.0`; no new dependencies

**Storage**: existing app `SharedPreferences` expense JSON via `Expense.toJson()`/`Expense.fromJson()` and `Recurrence.toJson()`/`Recurrence.fromJson()`; additive optional `active` boolean on recurrence with default `true` for existing data; preview occurrences are never stored

**Testing**: `flutter_test` unit tests for recurrence projection and date edge cases, model JSON backward compatibility tests, widget tests for monthly preview rendering/tap behavior and the edit-screen recurrence controls; `flutter analyze` and `flutter test`

**Target Platform**: Flutter app (Android primary, Linux and web builds remain functional); no platform-specific changes

**Project Type**: single-project mobile/desktop/web Flutter app

**Performance Goals**: Preview calculation and month view update complete within a single frame for typical local datasets (dozens of transactions and several recurring schedules); preview lists remain responsive with daily recurring entries over long time ranges

**Constraints**: offline-first and no network; single domain layer; recorded primary totals, statistics, budgets, widgets, and exports MUST stay unchanged by previews; only the monthly header's parenthesized final-balance preview includes preview occurrences (FR-023); existing persisted JSON and CSV formats remain backward compatible; no hardcoded user-facing strings; all new strings in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`; dates use local calendar rules and injectable clock in tests

**Scale/Scope**: up to dozens of transactions per month, a handful of recurring schedules, 1 new domain helper, 1 new transient occurrence model, 1 additive persisted field, monthly view preview rendering, edit-screen recurrence section, ~3 new localized strings per language, unit + widget tests

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
|---|---|---|
| I. Offline-First, Cloud as an Extension | Previews are computed locally from existing persisted expenses; no account or network is required; saving recurrence edits uses the existing local persistence path and existing cloud sync JSON | PASS |
| II. Monthly View as the Primary Path | Previews appear in the existing month list with a compact badge, adding no new screens or navigation steps; tapping a preview opens the existing edit screen | PASS |
| III. Derived and Consistent Statistics | A single pure Dart recurrence calculator computes previews; recorded primary totals, statistics, budgets, and widget snapshots continue to consume recorded allocations only. The month header's parenthesized final-balance preview is an explicitly specified display projection combining recorded full-month allocations with signed preview occurrences (FR-023) | PASS |
| IV. Privacy and Security of Financial Data | No new network calls, secrets, logs, or analytics; recurrence metadata stays in local expense data and existing sync behavior | PASS |
| V. Controlled Updates and Traceable Releases | No changes to update checks, release scripts, or distribution metadata; feature ships through existing pipeline | PASS |
| VI. English as the Working Language | All code, identifiers, comments, tests, and docs in English; new user-facing labels added to both ARB files; Italian only in `app_it.arb` | PASS |
| Technical constraints | No new dependencies; persisted model change is additive and backward compatible; recurrence logic is tested; no network calls in rendering/calculation paths; `flutter analyze` and `flutter test` apply | PASS |
| Development workflow / Definition of Done | Domain and UI tests cover all acceptance scenarios and edge cases; empty/loading/error states remain unchanged; accessible preview label and controls; offline behavior preserved | PASS |

No violations: **Complexity Tracking** is empty.

**Post-design re-evaluation (after Phase 1)**: still PASS. The design keeps previews as transient display projections, restores the existing parenthesized header preview by adding signed preview totals only to that display value, adds only an optional backward-compatible field to recurrence JSON, leaves all recorded financial calculations untouched, localizes all new UI strings, and adds deterministic unit/widget tests for date rules, header preview, and edit flows.

## Project Structure

### Documentation (this feature)

```text
specs/004-fix-recurring-expenses/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   └── recurrence-preview-contract.md   # Phase 1 output
└── tasks.md             # /speckit.tasks output (not created here)
```

### Source Code (repository root)

```text
lib/
├── domain/
│   ├── finance_calculator.dart          # unchanged recorded allocation/total rules
│   └── recurrence_calculator.dart       # NEW pure preview occurrence rules (daily/monthly/yearly, active filter, date clamp, today filter)
├── models/
│   ├── recurrence.dart                  # add active flag (default true) with backward-compatible JSON
│   └── expense.dart                     # keep Expense/ExpenseAllocation recorded semantics; add transient RecurringOccurrence model or place in new file
├── state/
│   └── app_state.dart                   # expose preview occurrences for a month via RecurrenceCalculator using current clock
├── ui/
│   ├── home_screen.dart                 # merge recorded allocations + previews by day; render distinct preview cards; tap opens source edit screen
│   └── expense_detail_screen.dart       # add recurrence expansion section (frequency, day/month, disable-future-payments switch), prefill, dirty tracking, save
└── l10n/
    ├── app_en.arb                       # preview label and recurrence control strings
    └── app_it.arb                       # Italian equivalents

test/
├── domain/
│   └── recurrence_calculator_test.dart  # NEW daily/monthly/yearly projection, clamping, leap day, source-date/today/past filters, inactive
├── models/
│   └── recurrence_test.dart             # NEW JSON backward compatibility and active flag round-trip
└── ui/screens/
    ├── home_screen_recurring_preview_test.dart  # NEW preview visible in next month, distinct label, tap opens source edit, totals unchanged
    └── expense_detail_recurrence_test.dart      # NEW edit section prefill, frequency change, disable future payments, persistence
```

**Structure Decision**: Single Flutter project. Recurrence date projection belongs in `lib/domain/` next to `FinanceCalculator`, keeping all financial/date rules out of widgets. Persisted model changes stay additive in `lib/models/recurrence.dart`; transient preview occurrences are computed on demand and never persisted. UI changes are limited to the existing monthly view and the existing transaction edit screen, with strings in both ARB files and mirrored tests under `test/`.

## Design Decisions Summary

Full trade-offs are recorded in [research.md](./research.md); the data contract is in [data-model.md](./data-model.md), the interface/UI contract is in [contracts/recurrence-preview-contract.md](./contracts/recurrence-preview-contract.md), and the validation guide is in [quickstart.md](./quickstart.md).

1. **Separate preview projection from recorded allocations**: Create `RecurrenceCalculator` returning transient `RecurringOccurrence` items (source `Expense` + occurrence `DateTime`). Do not modify `FinanceCalculator.expenseAllocationsForMonth`, so recorded primary totals, statistics, budgets, widget snapshots, and CSV exports remain recorded-only per the clarification. Add a pure signed-preview helper used only by the monthly header's parenthesized final-balance preview.
2. **Backward-compatible active flag**: Add `bool isActive` (default `true`) to `Recurrence`, serialized as optional `active` in JSON and defaulting to `true` when absent. Disabling future payments sets `isActive = false` while preserving frequency/day/month; re-enabling restores them. `copyWith` must support explicitly setting fields and clearing recurrence when the edit screen selects none.
3. **Date rules**: Use local calendar dates with injectable "now" for tests. Daily emits every day strictly after the source date; monthly clamps the configured day to the month's last day without drifting; yearly clamps Feb 29 to Feb 28 in non-leap years. Exclude dates on or before the source date, exclude dates before the current calendar day, and never emit on the source date. Past months therefore show no missed previews.
4. **Monthly view rendering**: Merge recorded allocations and preview occurrences into day groups; render preview cards with a localized "Preview" badge plus a recurring icon and muted/outlined styling (not color alone). Show the same name, amount sign/formatting, note, icon, and category presentation as the source. Preview cards have no separate edit/delete menu; tapping opens `ExpenseDetailScreen` for the source expense. Empty months with only previews are not treated as empty.
5. **Edit-screen recurrence controls**: Add a recurrence section to `ExpenseDetailScreen` initialized from `widget.expense.recurrence` (default `none`, source date day/month, active `true`). Expose frequency dropdown (none/daily/monthly/yearly), day/month controls for monthly/yearly, and a clearly labelled "Disable future payments" switch (or active toggle) for recurring entries. Changes update `_dirty`; saving builds the updated `Recurrence` (or `null` when frequency is none) while preserving existing reminder metadata fields. Existing expenses without recurrence can enable one.
6. **Localization and accessibility**: Add ARB keys for the preview label, future-payments toggle, and any recurrence helper labels in both `app_en.arb` and `app_it.arb`; provide semantic labels for preview cards (announcing that the entry is a preview and its source name/amount/date) and ensure switches/dropdowns have accessible labels. Regenerate localizations via the repository's existing l10n tooling.
7. **Month header final-balance preview (FR-023/SC-008)**: In `HomeScreen`, keep `effectiveMonthTotal` and all recorded-primary calculations unchanged, compute the signed sum of preview occurrences for the displayed month (source amount signed by `isIncome`), and pass `fullMonthTotal + previewSignedTotal` as the parenthesized `fullTotal` to `_formatMonthTotalLabel`. The existing formatting logic omits parentheses when projected and effective totals match; past months have no previews and keep existing behavior; future months with only recurring previews show the recorded primary total with the parenthesized projected balance. Add unit tests for the signed preview total and widget tests for the parenthesized English/Italian label.
8. **Tests and gates**: Unit tests cover every date rule and projection filter with fixed clocks; model tests cover JSON round-trip and legacy data defaulting to active; widget tests cover next-month preview visibility, distinction, tap-to-edit, unchanged recorded primary totals, parenthesized header preview including previews, edit prefill/change/disable/re-enable flows, and localization parity. Run `flutter analyze` and `flutter test` locally per repository policy when resources allow.
