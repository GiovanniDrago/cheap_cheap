import 'dart:convert';

import 'package:cheapcheap/models/widget_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetWidgetConfiguration', () {
    test('defaults representation to bar when missing or invalid', () {
      final missing = BudgetWidgetConfiguration.fromJson({'budgetId': 'food'});
      expect(missing.representation, BudgetWidgetRepresentation.bar);
      final invalid = BudgetWidgetConfiguration.fromJson({
        'budgetId': 'food',
        'representation': 'pie',
      });
      expect(invalid.representation, BudgetWidgetRepresentation.bar);
    });

    test('round-trips gauge representation', () {
      const configuration = BudgetWidgetConfiguration(
        budgetId: 'groceries',
        representation: BudgetWidgetRepresentation.gauge,
      );
      final decoded = BudgetWidgetConfiguration.tryDecode(
        configuration.encode(),
      );
      expect(decoded, isNotNull);
      expect(decoded!.budgetId, 'groceries');
      expect(decoded.representation, BudgetWidgetRepresentation.gauge);
      expect(jsonDecode(configuration.encode()), {
        'budgetId': 'groceries',
        'representation': 'gauge',
      });
    });

    test('rejects missing/empty budgetId and malformed JSON', () {
      expect(BudgetWidgetConfiguration.tryDecode(null), isNull);
      expect(BudgetWidgetConfiguration.tryDecode(''), isNull);
      expect(BudgetWidgetConfiguration.tryDecode('not json'), isNull);
      expect(BudgetWidgetConfiguration.tryDecode('{"budgetId":""}'), isNull);
      expect(
        BudgetWidgetConfiguration.tryDecode('{"representation":"bar"}'),
        isNull,
      );
    });
  });

  group('snapshot invariants', () {
    test('BudgetPeriodSummary clamps progress into 0..1', () {
      final below = BudgetPeriodSummary.fromJson({
        'key': '2026-12',
        'spentText': '€0.00',
        'percentText': '0%',
        'progress': -0.5,
        'isOverBudget': false,
        'accessibilityText': 'x',
      });
      expect(below.progress, 0);
      final above = BudgetPeriodSummary.fromJson({
        'key': '2026-12',
        'spentText': '€330.00',
        'percentText': '110%',
        'progress': 2.0,
        'isOverBudget': true,
        'accessibilityText': 'x',
      });
      expect(above.progress, 1);
      expect(above.percentText, '110%');
      expect(above.isOverBudget, isTrue);
    });

    test('WidgetSnapshot rejects unsupported schema versions', () {
      final snapshot = WidgetSnapshot(
        generatedAtUtc: DateTime.utc(2026, 12, 1),
        locale: 'en',
        currency: 'EUR',
        themeMode: 'system',
        light: const WidgetPalette(
          surface: 1,
          onSurface: 2,
          primary: 3,
          onPrimary: 4,
          error: 5,
          onError: 6,
          outline: 7,
          warning: 8,
          warningContainer: 9,
          onWarningContainer: 10,
          positive: 21,
        ),
        dark: const WidgetPalette(
          surface: 11,
          onSurface: 12,
          primary: 13,
          onPrimary: 14,
          error: 15,
          onError: 16,
          outline: 17,
          warning: 18,
          warningContainer: 19,
          onWarningContainer: 20,
          positive: 22,
        ),
        labels: const WidgetSnapshotLabels(
          refreshNeeded: 'Refresh',
          notConfigured: 'Not configured',
          unavailable: 'Unavailable',
          noLimit: 'No limit',
          overBudget: 'Over budget',
          spent: 'Spent',
          limit: 'Limit',
          placeholder: '—',
          addExpenseA11y: 'Add expense',
        ),
        balanceMonths: const [],
        budgets: const [],
      );
      expect(snapshot.schemaVersion, 1);
      expect(WidgetSnapshot.tryDecode(snapshot.encode())?.schemaVersion, 1);
      final map = snapshot.toJson();
      map['schemaVersion'] = 2;
      expect(WidgetSnapshot.tryDecode(jsonEncode(map)), isNull);
    });

    test('legacy balance and label JSON use safe defaults', () {
      final legacy = BalancePeriodSummary.fromJson({
        'key': '2026-12',
        'monthLabel': 'December 2026',
        'amountText': '€0.00',
        'isNegative': false,
        'accessibilityText': 'zero',
      });
      expect(legacy.isPositive, isFalse);
      final labels = WidgetSnapshotLabels.fromJson({
        'refreshNeeded': 'Refresh',
        'notConfigured': 'Not configured',
        'unavailable': 'Unavailable',
        'noLimit': 'No limit',
        'overBudget': 'Over budget',
        'spent': 'Spent',
        'limit': 'Limit',
        'placeholder': '—',
      });
      expect(labels.addExpenseA11y, 'Add expense');
    });

    test('InstalledWidgetInfo identifies provider classes', () {
      const budget = InstalledWidgetInfo(
        widgetId: 1,
        androidClassName: 'com.takasu.cheapcheap.widget.BudgetWidgetProvider',
      );
      const balance = InstalledWidgetInfo(
        widgetId: 2,
        androidClassName: 'com.takasu.cheapcheap.widget.BalanceWidgetProvider',
      );
      expect(budget.isBudgetWidget, isTrue);
      expect(budget.isBalanceWidget, isFalse);
      expect(balance.isBalanceWidget, isTrue);
      expect(balance.isBudgetWidget, isFalse);
    });
  });
}
