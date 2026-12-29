import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/expense.dart';

class MonthlyTotals {
  const MonthlyTotals({required this.income, required this.expense});

  final double income;
  final double expense;

  double get net => income - expense;
}

class BudgetProgress {
  const BudgetProgress({
    required this.spent,
    required this.hasLimit,
    required this.isOverBudget,
    required this.progress,
    required this.percentText,
  });

  final double spent;
  final bool hasLimit;
  final bool isOverBudget;
  final double progress;
  final String percentText;
}

/// Single domain layer for monthly and budget calculations shared by the app
/// screens and the home-screen widget snapshot.
final class FinanceCalculator {
  FinanceCalculator._();

  static List<ExpenseAllocation> expenseAllocationsForMonth(
    List<Expense> expenses,
    DateTime month,
  ) {
    final allocations =
        expenses
            .expand((expense) => expense.allocations())
            .where(
              (allocation) =>
                  allocation.date.year == month.year &&
                  allocation.date.month == month.month,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return allocations;
  }

  static MonthlyTotals monthlyTotals(List<Expense> expenses, DateTime month) {
    return monthlyTotalsFromAllocations(
      expenseAllocationsForMonth(expenses, month),
    );
  }

  static MonthlyTotals monthlyTotalsFromAllocations(
    Iterable<ExpenseAllocation> allocations,
  ) {
    var income = 0.0;
    var expense = 0.0;
    for (final allocation in allocations) {
      if (allocation.expense.isRefunded) {
        continue;
      }
      if (allocation.expense.isIncome) {
        income += allocation.amount;
      } else {
        expense += allocation.amount;
      }
    }
    return MonthlyTotals(income: income, expense: expense);
  }

  static List<ExpenseAllocation> budgetAllocations(
    List<Expense> expenses,
    Budget budget,
    DateTime referenceDate,
  ) {
    final result = <ExpenseAllocation>[];
    if (budget.period == BudgetPeriod.monthly) {
      final month = DateTime(referenceDate.year, referenceDate.month, 1);
      result.addAll(_filterBudgetAllocations(expenses, month, budget));
    } else {
      for (var month = 1; month <= 12; month++) {
        result.addAll(
          _filterBudgetAllocations(
            expenses,
            DateTime(referenceDate.year, month, 1),
            budget,
          ),
        );
      }
    }
    return result;
  }

  static double budgetSpent(
    List<Expense> expenses,
    Budget budget,
    DateTime referenceDate,
  ) {
    return budgetAllocations(
      expenses,
      budget,
      referenceDate,
    ).fold<double>(0, (sum, allocation) => sum + allocation.amount);
  }

  static BudgetProgress budgetProgress(Budget budget, double spent) {
    final hasLimit = budget.amount > 0;
    if (!hasLimit) {
      return BudgetProgress(
        spent: spent,
        hasLimit: false,
        isOverBudget: false,
        progress: 0,
        percentText: '—',
      );
    }
    final rawRatio = spent / budget.amount;
    final progress = rawRatio.clamp(0.0, 1.0).toDouble();
    final isOverBudget = spent > budget.amount;
    final percentText = '${(rawRatio * 100).toStringAsFixed(0)}%';
    return BudgetProgress(
      spent: spent,
      hasLimit: true,
      isOverBudget: isOverBudget,
      progress: progress,
      percentText: percentText,
    );
  }

  static Iterable<ExpenseAllocation> _filterBudgetAllocations(
    List<Expense> expenses,
    DateTime month,
    Budget budget,
  ) {
    final allocations = expenseAllocationsForMonth(expenses, month).where(
      (allocation) =>
          !allocation.expense.isRefunded &&
          !allocation.expense.isIncome &&
          (budget.categoryIds.isEmpty ||
              budget.categoryIds.contains(allocation.expense.categoryId)),
    );
    return allocations;
  }
}
