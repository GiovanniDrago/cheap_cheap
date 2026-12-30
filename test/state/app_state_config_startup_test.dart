import 'dart:convert';

import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/reminder.dart';
import 'package:cheapcheap/models/settings.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'widget configuration state loads without syncing notifications',
    () async {
      final settings = Settings(
        reminders: [
          Reminder(
            id: 'reminder-1',
            frequency: ReminderFrequency.daily,
            hour: 9,
            minute: 0,
            message: 'Check budget',
            notificationsEnabled: true,
          ),
        ],
      );
      final expenses = [
        Expense(
          id: 'expense-1',
          date: DateTime(2026, 12, 1),
          name: 'Groceries',
          amount: 12,
          isIncome: false,
          iconId: 'wallet',
          reminderEnabled: true,
          reminderHour: 9,
          reminderMinute: 0,
        ),
      ];
      final budgets = [
        Budget(
          id: 'budget-1',
          title: 'Groceries',
          description: '',
          amount: 300,
          isEnabled: true,
          period: BudgetPeriod.monthly,
          categoryIds: const [],
        ),
      ];

      SharedPreferences.setMockInitialValues({
        AppConfig.keySettings: jsonEncode(settings.toJson()),
        AppConfig.keyExpenses: jsonEncode(
          expenses.map((expense) => expense.toJson()).toList(),
        ),
        AppConfig.keyBudgets: jsonEncode(
          budgets.map((budget) => budget.toJson()).toList(),
        ),
      });

      final state = await AppState.create(syncNotifications: false);

      expect(state.cloudEnabled, isFalse);
      expect(state.isSignedIn, isFalse);
      expect(state.settings.reminders, hasLength(1));
      expect(state.expenses, hasLength(1));
      expect(state.budgets.where((budget) => budget.isEnabled), hasLength(1));
    },
  );
}
