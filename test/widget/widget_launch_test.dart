import 'dart:io';

import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/widget/widget_launch.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_widget_bridge.dart';

Budget _budget(String id, {bool enabled = true}) {
  return Budget(
    id: id,
    title: id,
    description: '',
    amount: 100,
    isEnabled: enabled,
    period: BudgetPeriod.monthly,
    categoryIds: const [],
  );
}

void main() {
  test('Android manifest disables Flutter deep linking for widget launch', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    for (final activity in ['.MainActivity', '.WidgetConfigurationActivity']) {
      final start = manifest.indexOf('android:name="$activity"');
      expect(start, greaterThan(-1), reason: 'Missing activity $activity');
      final end = manifest.indexOf('</activity>', start);
      expect(end, greaterThan(start));
      final block = manifest.substring(start, end);
      expect(
        block,
        matches(
          RegExp(
            r'android:name="flutter_deeplinking_enabled"[\s\S]*?'
            r'android:value="false"',
          ),
        ),
        reason: 'Deep linking must be disabled for $activity widget launches',
      );
    }
  });

  group('WidgetLaunch decoding', () {
    test('decodes balance and budget URIs', () {
      final balance = WidgetLaunch.decode(
        Uri.parse('cheapcheap://widget/balance'),
      );
      expect(balance?.kind, WidgetLaunchKind.balance);
      expect(balance?.widgetId, isNull);

      final budget = WidgetLaunch.decode(
        Uri.parse('cheapcheap://widget/budget?widgetId=42'),
      );
      expect(budget?.kind, WidgetLaunchKind.budget);
      expect(budget?.widgetId, 42);

      final addExpense = WidgetLaunch.decode(
        Uri.parse('cheapcheap://widget/add-expense'),
      );
      expect(addExpense?.kind, WidgetLaunchKind.addExpense);
      expect(addExpense?.widgetId, isNull);
    });

    test('ignores malformed and unknown URIs', () {
      expect(WidgetLaunch.decode(null), isNull);
      expect(WidgetLaunch.decode(Uri.parse('https://example.com')), isNull);
      expect(
        WidgetLaunch.decode(Uri.parse('cheapcheap://widget/unknown')),
        isNull,
      );
      expect(
        WidgetLaunch.decode(Uri.parse('cheapcheap://widget/budget')),
        isNull,
      );
      expect(
        WidgetLaunch.decode(Uri.parse('cheapcheap://widget/budget?widgetId=x')),
        isNull,
      );
    });
  });

  group('resolveWidgetLaunch', () {
    test('balance URI opens the home view', () async {
      final bridge = FakeWidgetBridge();
      final result = await resolveWidgetLaunch(
        uri: Uri.parse('cheapcheap://widget/balance'),
        bridge: bridge,
        budgets: const [],
      );
      expect(result.destination, WidgetLaunchDestination.home);
      expect(result.budget, isNull);
    });

    test('unknown URI returns none', () async {
      final bridge = FakeWidgetBridge();
      final result = await resolveWidgetLaunch(
        uri: Uri.parse('cheapcheap://other'),
        bridge: bridge,
        budgets: const [],
      );
      expect(result.destination, WidgetLaunchDestination.none);
    });

    test('add-expense URI opens the Add expense destination', () async {
      final bridge = FakeWidgetBridge();
      final result = await resolveWidgetLaunch(
        uri: Uri.parse('cheapcheap://widget/add-expense'),
        bridge: bridge,
        budgets: const [],
      );
      expect(result.destination, WidgetLaunchDestination.addExpense);
      expect(result.budget, isNull);
    });

    test(
      'budget URI resolves the enabled budget from the widget config',
      () async {
        final bridge = FakeWidgetBridge();
        bridge.budgetConfigs[7] = const BudgetWidgetConfiguration(
          budgetId: 'food',
        );
        final budget = _budget('food');
        final result = await resolveWidgetLaunch(
          uri: Uri.parse('cheapcheap://widget/budget?widgetId=7'),
          bridge: bridge,
          budgets: [budget],
        );
        expect(result.destination, WidgetLaunchDestination.budget);
        expect(result.budget?.id, 'food');
      },
    );

    test('missing config or disabled budget falls back to home', () async {
      final bridge = FakeWidgetBridge();
      final resultMissing = await resolveWidgetLaunch(
        uri: Uri.parse('cheapcheap://widget/budget?widgetId=1'),
        bridge: bridge,
        budgets: [_budget('food')],
      );
      expect(resultMissing.destination, WidgetLaunchDestination.home);

      bridge.budgetConfigs[1] = const BudgetWidgetConfiguration(
        budgetId: 'food',
      );
      final resultDisabled = await resolveWidgetLaunch(
        uri: Uri.parse('cheapcheap://widget/budget?widgetId=1'),
        bridge: bridge,
        budgets: [_budget('food', enabled: false)],
      );
      expect(resultDisabled.destination, WidgetLaunchDestination.home);
    });
  });
}
