import 'package:cheapcheap/domain/finance_calculator.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/settings.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_sync_service.dart';
import 'package:cheapcheap/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Expense _expense({
  required String id,
  required DateTime date,
  required double amount,
  bool isIncome = false,
  String? categoryId,
  SplitPlan? splitPlan,
  DateTime? refundDate,
}) {
  return Expense(
    id: id,
    date: date,
    name: id,
    amount: amount,
    isIncome: isIncome,
    iconId: 'wallet',
    categoryId: categoryId,
    splitPlan: splitPlan,
    refundDate: refundDate,
  );
}

Budget _budget({
  required String id,
  required String title,
  required double amount,
  BudgetPeriod period = BudgetPeriod.monthly,
  List<String> categoryIds = const [],
  bool isEnabled = true,
}) {
  return Budget(
    id: id,
    title: title,
    description: '',
    amount: amount,
    isEnabled: isEnabled,
    period: period,
    categoryIds: categoryIds,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  final fixedNow = DateTime(2026, 12, 15, 10, 30);

  group('WidgetSnapshotBuilder foundation', () {
    test('builds schema version 1 with horizons and localized metadata', () {
      final expenses = [
        _expense(
          id: 'salary',
          date: DateTime(2026, 12, 1),
          amount: 2000,
          isIncome: true,
        ),
        _expense(
          id: 'groceries',
          date: DateTime(2026, 12, 5),
          amount: 120,
          categoryId: 'food',
        ),
      ];
      final budgets = [
        _budget(
          id: 'monthly',
          title: 'Groceries',
          amount: 300,
          categoryIds: ['food'],
        ),
        _budget(
          id: 'annual',
          title: 'Travel',
          amount: 1200,
          period: BudgetPeriod.annual,
        ),
        _budget(
          id: 'disabled',
          title: 'Disabled',
          amount: 100,
          isEnabled: false,
        ),
      ];
      final settings = Settings(
        localeCode: 'en',
        currency: 'EUR',
        themeMode: 'light',
        themeIndex: 1,
      );
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: expenses,
        budgets: budgets,
        settings: settings,
        now: fixedNow,
      );

      expect(snapshot.schemaVersion, 1);
      expect(snapshot.generatedAtUtc, fixedNow.toUtc());
      expect(snapshot.locale, 'en');
      expect(snapshot.currency, 'EUR');
      expect(snapshot.themeMode, 'light');
      expect(snapshot.balanceMonths, hasLength(25));
      expect(snapshot.budgets, hasLength(2));
      expect(snapshot.budgetById('disabled'), isNull);
      expect(snapshot.budgetById('monthly')!.entries, hasLength(25));
      expect(snapshot.budgetById('annual')!.entries, hasLength(3));
      expect(snapshot.labels.overBudget, 'Over budget');
      expect(snapshot.labels.spent, 'Spent');
      expect(snapshot.labels.limit, 'Limit');
      expect(snapshot.labels.noLimit, 'No limit set');
      expect(snapshot.labels.refreshNeeded, isNotEmpty);
      expect(snapshot.labels.placeholder, '—');
      expect(snapshot.labels.addExpenseA11y, 'Add expense');
      expect(snapshot.light.surface, isNot(snapshot.dark.surface));
      expect(snapshot.light.positive, isNot(snapshot.dark.positive));

      final decoded = WidgetSnapshot.tryDecode(snapshot.encode());
      expect(decoded, isNotNull);
      expect(decoded!.schemaVersion, 1);
      expect(decoded.balanceMonths, hasLength(25));
      expect(WidgetSnapshot.tryDecode('{"schemaVersion":2}'), isNull);
      expect(WidgetSnapshot.tryDecode('not json'), isNull);
    });

    test('uses Italian strings and formatting when locale is it', () {
      final settings = Settings(localeCode: 'it', currency: 'EUR');
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: [
          _expense(
            id: 'income',
            date: DateTime(2026, 12, 1),
            amount: 1500,
            isIncome: true,
          ),
        ],
        budgets: [_budget(id: 'b', title: 'Spesa', amount: 300)],
        settings: settings,
        now: fixedNow,
      );
      expect(snapshot.locale, 'it');
      expect(snapshot.labels.overBudget, 'Budget superato');
      expect(snapshot.labels.noLimit, 'Nessun limite impostato');
      expect(
        snapshot.balanceMonths.first.amountText,
        '+${formatCurrency(1500, 'EUR', 'it')}',
      );
    });
  });

  group('US1 balance snapshot', () {
    test('matches monthly net totals including refunds and splits', () {
      final expenses = [
        _expense(
          id: 'income',
          date: DateTime(2026, 12, 1),
          amount: 2000,
          isIncome: true,
        ),
        _expense(
          id: 'groceries',
          date: DateTime(2026, 12, 5),
          amount: 750,
          categoryId: 'food',
        ),
        _expense(
          id: 'refunded',
          date: DateTime(2026, 12, 6),
          amount: 100,
          refundDate: DateTime(2026, 12, 7),
        ),
        _expense(
          id: 'split',
          date: DateTime(2026, 12, 10),
          amount: 300,
          splitPlan: SplitPlan(
            totalPayments: 3,
            frequency: SplitFrequency.monthly,
          ),
        ),
      ];
      final settings = Settings(localeCode: 'en', currency: 'EUR');
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: expenses,
        budgets: const [],
        settings: settings,
        now: fixedNow,
      );

      final expectedTotals = FinanceCalculator.monthlyTotals(
        expenses,
        DateTime(2026, 12, 1),
      );
      final december = snapshot.balanceForMonth(DateTime(2026, 12, 1))!;
      expect(december.key, '2026-12');
      expect(
        december.amountText,
        '+${formatCurrency(expectedTotals.net, 'EUR', 'en')}',
      );
      expect(december.isNegative, isFalse);
      expect(december.isPositive, isTrue);
      expect(december.monthLabel, formatMonthYear(DateTime(2026, 12, 1), 'en'));
      expect(december.accessibilityText, contains(december.amountText));
      expect(december.accessibilityText, contains(december.monthLabel));
      expect(december.accessibilityText, contains('positive'));

      final nextMonth = snapshot.balanceForMonth(DateTime(2027, 1, 1))!;
      expect(nextMonth.key, '2027-01');
      expect(nextMonth.amountText, '−${formatCurrency(100, 'EUR', 'en')}');
      expect(nextMonth.isNegative, isTrue);
      expect(nextMonth.isPositive, isFalse);
      expect(nextMonth.accessibilityText, contains('negative'));
    });

    test('includes empty months and covers December to January rollover', () {
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: const [],
        budgets: const [],
        settings: Settings(localeCode: 'en', currency: 'EUR'),
        now: fixedNow,
      );
      final first = snapshot.balanceForMonth(DateTime(2026, 12, 1))!;
      final last = snapshot.balanceForMonth(DateTime(2028, 12, 1))!;
      expect(first.amountText, formatCurrency(0, 'EUR', 'en'));
      expect(first.isNegative, isFalse);
      expect(first.isPositive, isFalse);
      expect(first.accessibilityText, contains('zero'));
      expect(first.accessibilityText, isNot(contains('positive')));
      expect(last.key, '2028-12');
      expect(snapshot.balanceMonths.last.key, '2028-12');
      expect(snapshot.balanceForMonth(DateTime(2027, 1, 1))!.key, '2027-01');
    });
  });

  group('US2 budget snapshot', () {
    test('matches app budget progress for monthly and annual budgets', () {
      final expenses = [
        _expense(
          id: 'food-dec',
          date: DateTime(2026, 12, 5),
          amount: 120,
          categoryId: 'food',
        ),
        _expense(
          id: 'transport-dec',
          date: DateTime(2026, 12, 6),
          amount: 30,
          categoryId: 'transport',
        ),
        _expense(
          id: 'income-dec',
          date: DateTime(2026, 12, 7),
          amount: 500,
          isIncome: true,
          categoryId: 'food',
        ),
        _expense(
          id: 'refunded-dec',
          date: DateTime(2026, 12, 8),
          amount: 40,
          categoryId: 'food',
          refundDate: DateTime(2026, 12, 9),
        ),
        _expense(
          id: 'food-jan',
          date: DateTime(2027, 1, 2),
          amount: 90,
          categoryId: 'food',
        ),
      ];
      final foodBudget = _budget(
        id: 'food-month',
        title: 'Groceries',
        amount: 300,
        categoryIds: ['food'],
      );
      final annualBudget = _budget(
        id: 'year',
        title: 'Year',
        amount: 1200,
        period: BudgetPeriod.annual,
        categoryIds: ['food'],
      );
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: expenses,
        budgets: [foodBudget, annualBudget],
        settings: Settings(localeCode: 'en', currency: 'EUR'),
        now: fixedNow,
      );

      final monthly = snapshot.budgetById('food-month')!;
      final monthlyEntry = monthly.entries.firstWhere(
        (entry) => entry.key == '2026-12',
      );
      final expectedSpent = FinanceCalculator.budgetSpent(
        expenses,
        foodBudget,
        DateTime(2026, 12, 1),
      );
      expect(expectedSpent, 120);
      expect(
        monthlyEntry.spentText,
        formatCurrency(expectedSpent, 'EUR', 'en'),
      );
      expect(monthlyEntry.progress, closeTo(0.4, 0.0001));
      expect(monthlyEntry.percentText, '40%');
      expect(monthlyEntry.isOverBudget, isFalse);
      expect(monthly.entries, hasLength(25));
      expect(monthly.hasLimit, isTrue);

      final januaryEntry = monthly.entries.firstWhere(
        (entry) => entry.key == '2027-01',
      );
      expect(januaryEntry.spentText, formatCurrency(90, 'EUR', 'en'));

      final annual = snapshot.budgetById('year')!;
      expect(annual.entries, hasLength(3));
      expect(annual.entries.map((entry) => entry.key), [
        '2026',
        '2027',
        '2028',
      ]);
      final annualEntry = annual.entries.first;
      expect(
        annualEntry.spentText,
        formatCurrency(
          FinanceCalculator.budgetSpent(
            expenses,
            annualBudget,
            DateTime(2026, 1, 1),
          ),
          'EUR',
          'en',
        ),
      );
    });

    test('handles zero limit, exact limit and over budget', () {
      final expenses = [
        _expense(id: 'exact', date: DateTime(2026, 12, 5), amount: 300),
        _expense(id: 'more', date: DateTime(2026, 12, 6), amount: 30),
      ];
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: expenses,
        budgets: [
          _budget(id: 'zero', title: 'Zero', amount: 0),
          _budget(id: 'limit', title: 'Limit', amount: 300),
        ],
        settings: Settings(localeCode: 'en', currency: 'EUR'),
        now: fixedNow,
      );

      final zero = snapshot.budgetById('zero')!;
      expect(zero.hasLimit, isFalse);
      expect(zero.entries.first.isOverBudget, isFalse);
      expect(zero.entries.first.progress, 0);
      expect(zero.entries.first.percentText, '—');
      expect(zero.noLimitAccessibilityText, contains('Zero'));
      expect(zero.entries.first.accessibilityText, contains('Zero'));

      final limit = snapshot.budgetById('limit')!;
      final entry = limit.entries.first;
      expect(limit.hasLimit, isTrue);
      expect(entry.isOverBudget, isTrue);
      expect(entry.progress, 1);
      expect(entry.percentText, '110%');
      expect(entry.spentText, formatCurrency(330, 'EUR', 'en'));
      expect(entry.accessibilityText, contains('over budget'));
      expect(entry.accessibilityText, contains('110%'));
    });

    test('exactly at limit is 100% and not flagged over budget', () {
      final snapshot = WidgetSnapshotBuilder.build(
        expenses: [
          _expense(id: 'exact', date: DateTime(2026, 12, 5), amount: 300),
        ],
        budgets: [_budget(id: 'limit', title: 'Limit', amount: 300)],
        settings: Settings(localeCode: 'en', currency: 'EUR'),
        now: fixedNow,
      );
      final entry = snapshot.budgetById('limit')!.entries.first;
      expect(entry.isOverBudget, isFalse);
      expect(entry.progress, 1);
      expect(entry.percentText, '100%');
      expect(entry.accessibilityText, isNot(contains('over budget')));
    });
  });
}
