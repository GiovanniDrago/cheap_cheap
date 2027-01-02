---
description: "Task list for recurring expense previews and edit controls"
---

# Tasks: Recurring Expense Previews and Edit Controls

**Input**: Design documents from `/specs/004-fix-recurring-expenses/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/recurrence-preview-contract.md, quickstart.md

**Tests**: Included because the constitution requires tests for financial/calculation changes and the plan specifies unit and widget test coverage.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Single Flutter project at repository root: `lib/` for source, `test/` for tests.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add all user-facing text required by the feature before implementing UI.

- [X] T001 Add localization keys for the preview badge, preview accessibility label, recurrence frequency/day/month controls, and disable-future-payments control to `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`, then regenerate generated localizations with the existing l10n tooling

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core shared model and domain projection support required by all user stories.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [X] T002 [P] Write unit tests for `Recurrence` JSON round-trip and legacy missing-`active` default in `test/models/recurrence_test.dart`
- [X] T003 Extend `Recurrence` in `lib/models/recurrence.dart` with `bool isActive` defaulting to `true`, JSON key `active` written on save and defaulting to `true` when absent/null on read, and `copyWith` support that allows setting fields explicitly (including clearing nullable day/month values as needed)
- [X] T004 [P] Create the transient `RecurringOccurrence` model in `lib/models/recurring_occurrence.dart` with `source` (`Expense`) and date-only `date` (`DateTime`), never persisted
- [X] T005 Write unit tests for `RecurrenceCalculator.previewOccurrencesForMonth(expenses, month, {now})` in `test/domain/recurrence_calculator_test.dart` covering: next-month monthly preview, daily occurrences each eligible day, yearly matching month, month-end clamping (31 → 28/29/30 and back to 31), Feb 29 yearly fallback to Feb 28 in non-leap years, source-date exclusion, configured day before source date, current/past-date filtering, past-month exclusion, inactive recurrence exclusion, refunded source inclusion, deleted source absence, recurring income, duplicates, and deterministic ordering
- [X] T006 Implement `RecurrenceCalculator.previewOccurrencesForMonth` in `lib/domain/recurrence_calculator.dart` with pure local-calendar date rules, injectable `now` (defaulting to current local day at call site), active/type filtering, clamping rules, strict-after-source-date rule, not-before-today rule, and deterministic descending date ordering; do not modify `lib/domain/finance_calculator.dart` recorded allocation rules
- [X] T007 Add `previewOccurrencesForMonth(DateTime month, {DateTime? now})` to `AppState` in `lib/state/app_state.dart` delegating to `RecurrenceCalculator` over `expenses`, leaving `expenseAllocationsForMonth` and all recorded-total/statistics/budget/widget/export paths unchanged

**Checkpoint**: Recurrence projection, backward-compatible active state, and localized strings are ready; user stories can now start.

---

## Phase 3: User Story 1 - See upcoming recurring entries in future months (Priority: P1) 🎯 MVP

**Goal**: Active recurring expenses/income show clearly marked preview entries on their scheduled dates in future months, and tapping a preview opens the source transaction's edit screen without creating a transaction.

**Independent Test**: Create a monthly recurring expense dated in the current month, navigate to the next month, verify the preview appears on the scheduled date with the source details and a localized preview badge, and tap it to open the source edit screen while totals remain unchanged.

### Tests for User Story 1

- [X] T008 [US1] Write widget tests in `test/ui/screens/home_screen_recurring_preview_test.dart` for: next-month preview visibility on the scheduled day with source name/amount/note/icon; localized "Preview"/"Anteprima" badge and semantic label; preview-only month not showing the empty state; tapping a preview opening `ExpenseDetailScreen` for the source expense; recorded month total unchanged by previews; no duplicate on the source date

### Implementation for User Story 1

- [X] T009 [US1] Update `lib/ui/home_screen.dart` to fetch recorded allocations and preview occurrences for each displayed month via `AppState`, merge them into day groups, render preview cards with the localized preview badge, recurring icon, source details, signed amount formatting, semantic label, and tap handler opening `AppRouter.showExpenseDetails` for the source expense; exclude previews from day/empty-state total logic and do not add previews to long-press action menus

**Checkpoint**: User Story 1 is fully functional and testable independently (MVP).

---

## Phase 4: User Story 2 - Change the recurrence frequency while editing (Priority: P1)

**Goal**: The existing transaction edit screen exposes a recurrence section pre-filled from the transaction's current recurrence, allowing frequency and schedule changes that persist and immediately affect future previews.

**Independent Test**: Open an existing recurring expense, verify the recurrence section shows its current frequency/day/month, change the frequency (for example monthly to yearly), save, and confirm the stored recurrence and future previews follow the new schedule while historical transactions stay unchanged.

### Tests for User Story 2

- [X] T010 [US2] Write widget tests in `test/ui/screens/expense_detail_recurrence_test.dart` for: recurrence section present and pre-filled for existing recurring expense; frequency dropdown offers none/daily/monthly/yearly; monthly and yearly schedule controls appear with correct prefilled values; editing frequency marks the screen dirty and Save persists via `AppState.updateExpense`; selecting none clears recurrence; enabling recurrence on a non-recurring expense saves it; all new labels use localized strings; historical recorded transactions are unchanged; updated recurrence produces previews matching the new schedule

### Implementation for User Story 2

- [X] T011 [US2] Add the recurrence section to `lib/ui/expense_detail_screen.dart` initialized from `widget.expense.recurrence` (frequency, day, month, defaults from source date), including frequency dropdown and conditional day/month selectors with localized labels; track recurrence state, include recurrence changes in `_hasChanges()`/`_markDirty()`, and update `_buildExpense()` to emit `null` when frequency is none or a `Recurrence` preserving existing reminder metadata and current active state

**Checkpoint**: User Story 2 is functional and can be tested independently; saving changes updates future previews.

---

## Phase 5: User Story 3 - Disable a recurring entry for future payments (Priority: P1)

**Goal**: Users can disable future payments for a recurring transaction from the edit screen; no future previews appear while the original transaction and history remain intact, and re-enabling resumes future previews.

**Independent Test**: Open a recurring expense, use the disable-future-payments control, save, confirm no previews appear in later months and the original transaction remains, restart the app to confirm persistence, then re-enable and confirm future previews resume without backfilling the disabled period.

### Tests for User Story 3

- [X] T012 [US3] Extend `test/ui/screens/expense_detail_recurrence_test.dart` with tests for: disable-future-payments control visibility and label; disabling marks dirty and persists `isActive = false`; no future previews appear in `HomeScreen` after disabling; original recorded transaction remains; disabled state persists after recreating `AppState` from stored preferences; re-enabling persists `isActive = true` and resumes previews from the next eligible date without recreating missed dates

### Implementation for User Story 3

- [X] T013 [US3] Add the disable-future-payments control to the recurrence section in `lib/ui/expense_detail_screen.dart`, wired to recurrence active state (`isActive`), contributing to dirty detection and saved through `Recurrence.copyWith`/`_buildExpense`; ensure toggling preserves frequency/day/month fields for re-enabling and does not mutate `widget.expense` or historical data

**Checkpoint**: All three user stories are functional and independently testable.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Final verification, localization parity, and validation across stories.

- [X] T014 [P] Add a localization parity test in `test/l10n/recurring_strings_parity_test.dart` verifying every new recurring/preview key exists in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` and that Italian translations are non-empty
- [X] T015 Run `flutter analyze` and `flutter test` from the repository root and fix all errors/failures in the files touched by this feature
- [X] T016 Run the validation scenarios in `specs/004-fix-recurring-expenses/quickstart.md` and confirm all automated checks pass; record any manual-only validation gaps in `specs/004-fix-recurring-expenses/tasks.md` notes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately.
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories. T003 depends on T002; T005 depends on T003 and T004; T006 depends on T005; T007 depends on T006.
- **User Stories (Phases 3–5)**: Depend on Foundational completion.
  - US1: T008 → T009.
  - US2: T010 → T011 (can start after Foundational; its preview integration check assumes US1 for preview assertions).
  - US3: T012 → T013 (depends on US2's recurrence section in `lib/ui/expense_detail_screen.dart` and on Foundational; full preview-absence test may use US1's month view).
- **Polish (Phase 6)**: T014 depends on T001; T015 depends on all implementation tasks; T016 depends on T015.

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational. No dependency on US2/US3.
- **User Story 2 (P1)**: Core edit-screen functionality can start after Foundational; end-to-end preview-after-edit assertions rely on US1 being complete.
- **User Story 3 (P1)**: Depends on the edit-screen recurrence section from US2 and the preview filtering from Foundational/US1 for its acceptance verification.

### Within Each User Story

- Tests are written before implementation and must fail first.
- Foundational models before domain calculator before state helper.
- UI changes after domain/model support.
- Story complete before moving to the next priority when executed sequentially.

### Parallel Opportunities

- T002 and T004 touch separate files (`test/models/recurrence_test.dart`, `lib/models/recurring_occurrence.dart`) and can run in parallel.
- T014 is independent of UI implementation once T001 is complete.
- Once Foundational is complete, US1 and US2 can be developed in parallel by different developers; US3 starts after US2's edit section exists.
- Widget tests for US1 and US2 target different files and can be authored in parallel.

---

## Parallel Example: User Story 1

```bash
# Author the widget test file for the monthly preview behavior:
Task: "Write widget tests in test/ui/screens/home_screen_recurring_preview_test.dart ..."
# After tests are in place, implement preview rendering:
Task: "Update lib/ui/home_screen.dart to render recurring previews ..."
```

## Parallel Example: User Story 2

```bash
# Author edit-screen recurrence tests while another developer works on US1 widget rendering:
Task: "Write widget tests in test/ui/screens/expense_detail_recurrence_test.dart ..."
Task: "Update lib/ui/home_screen.dart for recurring previews ..."
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (localization strings).
2. Complete Phase 2: Foundational (Recurrence active flag, transient occurrence model, `RecurrenceCalculator`, `AppState` helper).
3. Complete Phase 3: User Story 1 (monthly view preview rendering and tap behavior).
4. **STOP and VALIDATE**: Run the US1 widget tests and manually verify a monthly recurring expense appears in the next month while totals remain unchanged.

### Incremental Delivery

1. Setup + Foundational → recurrence projections and persistent active state ready.
2. Add US1 → previews visible in future months; validate and demo (MVP).
3. Add US2 → edit existing recurrence frequency/schedule; validate.
4. Add US3 → disable/re-enable future payments; validate.
5. Polish → localization parity, full analyze/test, quickstart validation.

### Parallel Team Strategy

1. Complete Setup + Foundational together.
2. After Foundational:
   - Developer A: US1 monthly view previews.
   - Developer B: US2 edit-screen recurrence section.
   - Developer C: US3 tests/spec scaffolding after US2's shared edit-screen section is available.
3. Integrate and run Phase 6 checks.

---

## Notes

- [P] tasks = different files, no dependencies.
- [Story] labels map each story task to US1/US2/US3.
- Preview occurrences are never persisted and must never feed recorded totals, statistics, budgets, widgets, or exports.
- All new user-facing strings live in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`; no hardcoded labels.
- Commit after each task or logical group; stop at checkpoints to validate stories independently.
- T016 validation notes: `flutter analyze` passed with no issues and the full `flutter test` suite passed (122 tests). On-device manual quickstart scenarios were not executed in this environment; automated widget/unit tests cover the preview, edit-frequency, disable/re-enable, localization, and persistence flows.

---

## Phase 7: Convergence

- [ ] T017 Add a pure signed preview total helper in `lib/domain/recurrence_calculator.dart` and wire it into `lib/ui/home_screen.dart` so the parenthesized header final-balance preview combines recorded full-month allocations with preview occurrences while keeping the primary/effective total and all non-header calculations recorded-only per FR-023/SC-008 (missing)
- [ ] T018 Add unit tests for the signed preview total in `test/domain/recurrence_calculator_test.dart` and widget tests in `test/ui/screens/home_screen_recurring_preview_test.dart` covering the parenthesized header preview in English and Italian, future months with previews only, omission when projected and effective totals match, and unchanged recorded primary totals; update the existing header expectation as needed per SC-008/plan D7 (partial)
