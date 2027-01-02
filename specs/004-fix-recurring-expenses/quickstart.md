# Quickstart: Validate Recurring Expense Previews and Edit Controls

**Feature**: `004-fix-recurring-expenses` | **Plan**: [plan.md](./plan.md) | **Spec**: [spec.md](./spec.md)

This guide verifies the feature end-to-end after implementation. It complements, and does not replace, the automated tests.

## Prerequisites

- Flutter stable SDK matching `pubspec.yaml` (`^3.10.7`), with project dependencies resolved (`flutter pub get`).
- No account or network connection is required; all scenarios work offline.
- For manual UI validation: a device/emulator or desktop/web run target supported by the project.

## Automated Checks

Run from the repository root:

```bash
flutter analyze
flutter test
```

Expected: no analyzer errors; all tests pass, including the new domain/model/widget tests covering:
- `test/domain/recurrence_calculator_test.dart`
- `test/models/recurrence_test.dart`
- `test/ui/screens/home_screen_recurring_preview_test.dart`
- `test/ui/screens/expense_detail_recurrence_test.dart`

Localization regeneration is part of implementation; verify `lib/l10n/generated/` is up to date and both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` contain every new key.

## Manual Validation Scenarios

### 1. Monthly recurring preview appears next month (US1, FR-001–FR-009)

1. Launch the app and add an expense dated today with recurrence **Monthly** on day 15, name "Rent", amount 800.
2. Navigate to the next month.
3. Expected: on day 15 a preview card appears for "Rent" with amount `-800` in the active currency, the source icon/category/note, a visible "Preview"/"Anteprima" label and recurring icon.
4. Navigate several months forward: the preview appears on the 15th of each future month.

### 2. Date edge cases (FR-003–FR-007)

1. Create a monthly recurrence for day 31 in a month with 31 days; check February/April/June: preview should appear on the last day of the short month, and return to the 31st in a 31-day month.
2. Create a yearly recurrence for February 29; check a non-leap year (preview February 28) and a leap year (preview February 29).
3. Browse a month in the past and the current month's already-passed dates: no missed previews appear there.
4. Confirm the source transaction's own date never shows a duplicate preview.

### 3. Display-only behavior and header final-balance preview (clarification, FR-010, FR-023, SC-008)

1. Note the recorded primary total, monthly statistics, any budget progress, and any home-screen widget values before adding a recurring expense.
2. Add a monthly recurring expense (for example 800) and navigate to the next month.
3. Expected: previews appear in the month list; the primary header total remains recorded-only (for example zero in a month with only previews), while the parenthesized final-balance preview next to it includes the recurring preview (for example `€0.00 (−€800.00)` in the active currency/locale). If projected and effective totals match, no parentheses are shown.
4. Expected: monthly statistics, budgets, widget values, and exported CSV data continue to include recorded transactions only.

### 4. Preview tap opens source edit (clarification, FR-022)

1. Tap a preview card in a future month.
2. Expected: the edit screen for the source recurring transaction opens; no new transaction is created or stored.
3. Return to the month list: the preview remains a preview and no duplicate recorded transaction appears.

### 5. Change recurrence frequency while editing (US2, FR-011–FR-013, FR-017)

1. Open the source recurring expense for editing.
2. Expected: a recurrence section is visible and pre-filled with the current frequency and day.
3. Change frequency from Monthly to Yearly (or Daily), adjust the month/day controls, and save.
4. Expected: the edit screen marks changes and the Save action appears; after saving, future previews follow the new schedule; historical recorded transactions are unchanged.

### 6. Disable future payments and re-enable (US3, FR-014–FR-016)

1. Open a recurring expense, use the disable-future-payments control, and save.
2. Expected: no previews appear in the next or later months; the original recorded transaction and past months remain intact.
3. Restart the app and browse future months: previews remain absent.
4. Re-open the expense, re-enable recurrence, and save: previews resume from the next eligible date without backfilling missed dates from the disabled period.

### 7. Localization and accessibility (FR-020)

1. Switch the app language between English and Italian.
2. Expected: preview badge and recurrence controls are translated ("Preview"/"Anteprima", etc.); no untranslated text appears.
3. Enable screen-reader/TalkBack: preview cards announce that they are previews with the source name/amount/date; recurrence controls are announced with labels.

### 8. Existing data (FR-021)

1. If prior app data contains an expense with recurrence set before this feature (no `active` field in stored JSON), open the app and browse the next month.
2. Expected: its preview appears without re-entering the expense.
