import 'package:cheapcheap/domain/finance_calculator.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:flutter_test/flutter_test.dart';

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
  required double amount,
  BudgetPeriod period = BudgetPeriod.monthly,
  List<String> categoryIds = const [],
  bool isEnabled = true,
}) {
  return Budget(
    id: id,
    title: id,
    description: '',
    amount: amount,
    isEnabled: isEnabled,
    period: period,
    categoryIds: categoryIds,
  );
}

void main() {
  group('FinanceCalculator monthly totals', () {
    test('computes net as income minus expenses for the month', () {
      final expenses = [
        _expense(
          id: 'income',
          date: DateTime(2026, 12, 1),
          amount: 2000,
          isIncome: true,
        ),
        _expense(
          id: 'expense',
          date: DateTime(2026, 12, 10),
          amount: 750,
          categoryId: 'food',
        ),
      ];
      final totals = FinanceCalculator.monthlyTotals(
        expenses,
        DateTime(2026, 12, 1),
      );
      expect(totals.income, 2000);
      expect(totals.expense, 750);
      expect(totals.net, 1250);
    });

    test('excludes refunded expenses and handles zero and negative months', () {
      final expenses = [
        _expense(
          id: 'refunded',
          date: DateTime(2026, 12, 2),
          amount: 500,
          refundDate: DateTime(2026, 12, 3),
        ),
        _expense(id: 'spent', date: DateTime(2026, 12, 4), amount: 100),
      ];
      final december = FinanceCalculator.monthlyTotals(
        expenses,
        DateTime(2026, 12, 1),
      );
      expect(december.expense, 100);
      expect(december.net, -100);

      final january = FinanceCalculator.monthlyTotals(
        expenses,
        DateTime(2027, 1, 1),
      );
      expect(january.income, 0);
      expect(january.expense, 0);
      expect(january.net, 0);
    });

    test('allocates split installments to their months', () {
      final expenses = [
        _expense(
          id: 'split',
          date: DateTime(2026, 12, 15),
          amount: 300,
          splitPlan: SplitPlan(
            totalPayments: 3,
            frequency: SplitFrequency.monthly,
          ),
        ),
      ];
      expect(
        FinanceCalculator.monthlyTotals(
          expenses,
          DateTime(2026, 12, 1),
        ).expense,
        100,
      );
      expect(
        FinanceCalculator.monthlyTotals(expenses, DateTime(2027, 1, 1)).expense,
        100,
      );
      expect(
        FinanceCalculator.monthlyTotals(expenses, DateTime(2027, 2, 1)).expense,
        100,
      );
      expect(
        FinanceCalculator.monthlyTotals(expenses, DateTime(2027, 3, 1)).expense,
        0,
      );
    });
  });

  group('FinanceCalculator budget progress', () {
    final expenses = [
      _expense(
        id: 'groceries-dec',
        date: DateTime(2026, 12, 5),
        amount: 120,
        categoryId: 'food',
      ),
      _expense(
        id: 'taxi-dec',
        date: DateTime(2026, 12, 6),
        amount: 30,
        categoryId: 'transport',
      ),
      _expense(
        id: 'income-dec',
        date: DateTime(2026, 12, 7),
        amount: 1000,
        isIncome: true,
        categoryId: 'food',
      ),
      _expense(
        id: 'refunded-dec',
        date: DateTime(2026, 12, 8),
        amount: 50,
        categoryId: 'food',
        refundDate: DateTime(2026, 12, 9),
      ),
      _expense(
        id: 'groceries-jan',
        date: DateTime(2027, 1, 5),
        amount: 80,
        categoryId: 'food',
      ),
    ];

    test('monthly budget uses current month and category filter', () {
      final budget = _budget(
        id: 'groceries',
        amount: 300,
        categoryIds: ['food'],
      );
      final spent = FinanceCalculator.budgetSpent(
        expenses,
        budget,
        DateTime(2026, 12, 15),
      );
      expect(spent, 120);
      final progress = FinanceCalculator.budgetProgress(budget, spent);
      expect(progress.hasLimit, isTrue);
      expect(progress.isOverBudget, isFalse);
      expect(progress.progress, closeTo(0.4, 0.0001));
      expect(progress.percentText, '40%');
    });

    test('budget without categories counts all expense categories', () {
      final budget = _budget(id: 'all', amount: 300);
      final spent = FinanceCalculator.budgetSpent(
        expenses,
        budget,
        DateTime(2026, 12, 15),
      );
      expect(spent, 150);
    });

    test('annual budget sums all months of the calendar year', () {
      final budget = _budget(
        id: 'food-year',
        amount: 1000,
        period: BudgetPeriod.annual,
        categoryIds: ['food'],
      );
      final spent = FinanceCalculator.budgetSpent(
        expenses,
        budget,
        DateTime(2026, 6, 1),
      );
      expect(spent, 120);
      final januarySpent = FinanceCalculator.budgetSpent(
        expenses,
        budget,
        DateTime(2027, 1, 1),
      );
      expect(januarySpent, 80);
    });

    test('zero limit has no percentage or over-budget state', () {
      final budget = _budget(id: 'zero', amount: 0);
      final progress = FinanceCalculator.budgetProgress(budget, 120);
      expect(progress.hasLimit, isFalse);
      expect(progress.isOverBudget, isFalse);
      expect(progress.progress, 0);
      expect(progress.percentText, '—');
    });

    test('exactly 100 percent is not over budget; over 100 percent is', () {
      final budget = _budget(id: 'exact', amount: 300);
      final exact = FinanceCalculator.budgetProgress(budget, 300);
      expect(exact.isOverBudget, isFalse);
      expect(exact.progress, 1);
      expect(exact.percentText, '100%');

      final over = FinanceCalculator.budgetProgress(budget, 330);
      expect(over.isOverBudget, isTrue);
      expect(over.progress, 1);
      expect(over.percentText, '110%');
    });

    test('progress is clamped for negative and large values', () {
      final budget = _budget(id: 'clamp', amount: 100);
      expect(FinanceCalculator.budgetProgress(budget, -20).progress, 0);
      expect(FinanceCalculator.budgetProgress(budget, 500).progress, 1);
    });
  });
}
