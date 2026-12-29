import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_sync_service.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/widget/widget_launch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_widget_bridge.dart';

Budget _budget(String id, {bool enabled = true}) {
  return Budget(
    id: id,
    title: id,
    description: '',
    amount: 300,
    isEnabled: enabled,
    period: BudgetPeriod.monthly,
    categoryIds: const [],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  test(
    'per-widget configs are independent and stored under distinct keys',
    () async {
      final bridge = FakeWidgetBridge();
      const first = BudgetWidgetConfiguration(
        budgetId: 'food',
        representation: BudgetWidgetRepresentation.bar,
      );
      const second = BudgetWidgetConfiguration(
        budgetId: 'travel',
        representation: BudgetWidgetRepresentation.gauge,
      );
      await bridge.saveBudgetConfig(1, first);
      await bridge.saveBudgetConfig(2, second);

      expect(bridge.budgetConfigs.keys, containsAll([1, 2]));
      expect(bridge.budgetConfigs[1]!.budgetId, 'food');
      expect(
        bridge.budgetConfigs[2]!.representation,
        BudgetWidgetRepresentation.gauge,
      );

      await bridge.saveBudgetConfig(
        1,
        first.copyWith(representation: BudgetWidgetRepresentation.gauge),
      );
      expect(bridge.budgetConfigs[2], second);

      await bridge.deleteBudgetConfig(1);
      expect(bridge.budgetConfigs.containsKey(1), isFalse);
      expect(bridge.budgetConfigs[2], second);
    },
  );

  test('two widgets may reference the same budget independently', () async {
    final bridge = FakeWidgetBridge();
    const config = BudgetWidgetConfiguration(budgetId: 'food');
    await bridge.saveBudgetConfig(10, config);
    await bridge.saveBudgetConfig(11, config);
    expect(bridge.budgetConfigs[10]!.budgetId, 'food');
    expect(bridge.budgetConfigs[11]!.budgetId, 'food');
  });

  test('launch routing resolves the budget per widget ID', () async {
    final bridge = FakeWidgetBridge();
    bridge.budgetConfigs[1] = const BudgetWidgetConfiguration(budgetId: 'food');
    bridge.budgetConfigs[2] = const BudgetWidgetConfiguration(
      budgetId: 'travel',
    );
    final budgets = [_budget('food'), _budget('travel')];

    final first = await resolveWidgetLaunch(
      uri: Uri.parse('cheapcheap://widget/budget?widgetId=1'),
      bridge: bridge,
      budgets: budgets,
    );
    final second = await resolveWidgetLaunch(
      uri: Uri.parse('cheapcheap://widget/budget?widgetId=2'),
      bridge: bridge,
      budgets: budgets,
    );
    expect(first.budget?.id, 'food');
    expect(second.budget?.id, 'travel');
  });

  test(
    'WidgetSyncService saves snapshot, updates providers and schedules boundaries',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = await AppState.create();
      final bridge = FakeWidgetBridge();
      final service = WidgetSyncService(
        state: state,
        bridge: bridge,
        now: () => DateTime(2026, 12, 15, 10),
      );
      addTearDown(service.dispose);

      await service.syncNow();

      expect(bridge.saveSnapshotCalls, 1);
      expect(WidgetSnapshot.tryDecode(bridge.snapshot), isNotNull);
      expect(
        bridge.updatedProviders,
        containsAll(['balance', 'balanceQuickAdd', 'quickAdd', 'budget']),
      );
      expect(bridge.scheduledUpdates['balance'], hasLength(24));
      expect(bridge.scheduledUpdates['balanceQuickAdd'], hasLength(24));
      expect(bridge.scheduledUpdates['budget'], hasLength(24));
      expect(bridge.scheduledUpdates['balance']!.first, DateTime(2027, 1, 1));
      expect(
        bridge.scheduledUpdates['balanceQuickAdd']!.first,
        DateTime(2027, 1, 1),
      );
      expect(bridge.scheduledUpdates['budget']!.first, DateTime(2027, 1, 1));
    },
  );
}
