import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/update_service.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/ui/budgets_screen.dart';
import 'package:cheapcheap/ui/settings_screen.dart';
import 'package:cheapcheap/ui/widgets_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_widget_bridge.dart';

Budget _budget(String id, {required String title, bool isEnabled = true}) {
  return Budget(
    id: id,
    title: title,
    description: '',
    amount: 300,
    isEnabled: isEnabled,
    period: BudgetPeriod.monthly,
    categoryIds: const [],
  );
}

const _budgetProviderClass =
    'com.takasu.cheapcheap.widget.BudgetWidgetProvider';

Future<AppState> _stateWithBudgets(List<Budget> budgets) async {
  SharedPreferences.setMockInitialValues({});
  final state = await AppState.create();
  for (final budget in budgets) {
    state.addBudget(budget);
  }
  return state;
}

Future<void> _pumpWidgetsScreen(
  WidgetTester tester, {
  required AppState state,
  required FakeWidgetBridge bridge,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light(),
        home: WidgetsScreen(bridge: bridge),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows all widget types and pins when supported', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    final bridge = FakeWidgetBridge()..pinSupported = true;
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(find.text('Month balance'), findsWidgets);
    expect(find.text('Month balance with +'), findsWidgets);
    expect(find.text('Add expense shortcut'), findsWidgets);
    expect(find.text('Budget'), findsWidgets);
    expect(find.byKey(const ValueKey('add-balance-widget')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('add-balance-quick-add-widget')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('add-quick-add-widget')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('add-budget-widget')), findsOneWidget);
    expect(
      find.text(
        'This launcher does not support adding widgets from the app. Long-press an empty area of the home screen, choose Widgets, then CheapCheap.',
      ),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('add-balance-widget')));
    await tester.pumpAndSettle();
    expect(bridge.pinBalanceCalls, 1);

    await tester.tap(
      find.byKey(const ValueKey('add-balance-quick-add-widget')),
    );
    await tester.pumpAndSettle();
    expect(bridge.pinBalanceQuickAddCalls, 1);

    await tester.tap(find.byKey(const ValueKey('add-quick-add-widget')));
    await tester.pumpAndSettle();
    expect(bridge.pinQuickAddCalls, 1);
  });

  testWidgets('configures and pins a budget widget', (tester) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget('travel', title: 'Travel'),
    ]);
    final bridge = FakeWidgetBridge()..pinSupported = true;
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    await tester.tap(find.byKey(const ValueKey('add-budget-widget')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('budget-option-travel')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('budget-option-travel')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('representation-gauge')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(bridge.pinnedBudgetConfigs, hasLength(1));
    expect(bridge.pinnedBudgetConfigs.single.budgetId, 'travel');
    expect(
      bridge.pinnedBudgetConfigs.single.representation,
      BudgetWidgetRepresentation.gauge,
    );
  });

  testWidgets('shows instructions and disables add when pinning is unsupported', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    final bridge = FakeWidgetBridge()..pinSupported = false;
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(
      find.text(
        'This launcher does not support adding widgets from the app. Long-press an empty area of the home screen, choose Widgets, then CheapCheap.',
      ),
      findsOneWidget,
    );
    final balanceButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('add-balance-widget')),
    );
    final quickAddBalanceButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('add-balance-quick-add-widget')),
    );
    final quickAddButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('add-quick-add-widget')),
    );
    final budgetButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('add-budget-widget')),
    );
    expect(balanceButton.onPressed, isNull);
    expect(quickAddBalanceButton.onPressed, isNull);
    expect(quickAddButton.onPressed, isNull);
    expect(budgetButton.onPressed, isNull);
  });

  testWidgets('lists placed budget widgets and edits one independently', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget('travel', title: 'Travel'),
    ]);
    final bridge = FakeWidgetBridge()
      ..pinSupported = true
      ..installedWidgets.add(
        const InstalledWidgetInfo(
          widgetId: 5,
          androidClassName: _budgetProviderClass,
        ),
      )
      ..budgetConfigs[5] = const BudgetWidgetConfiguration(budgetId: 'food');
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Percentage bar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-widget-5')));
    await tester.pumpAndSettle();
    expect(find.text('Edit budget widget'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('budget-option-travel')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('representation-gauge')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(bridge.budgetConfigs[5]!.budgetId, 'travel');
    expect(
      bridge.budgetConfigs[5]!.representation,
      BudgetWidgetRepresentation.gauge,
    );
    expect(bridge.updatedProviders, contains('budget'));
    expect(find.text('Travel'), findsOneWidget);
    expect(find.text('Fuel gauge'), findsOneWidget);
  });

  testWidgets('shows unavailable and not-configured states and allows recovery', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    final bridge = FakeWidgetBridge()
      ..pinSupported = true
      ..installedWidgets.addAll(const [
        InstalledWidgetInfo(
          widgetId: 1,
          androidClassName: _budgetProviderClass,
        ),
        InstalledWidgetInfo(
          widgetId: 2,
          androidClassName: _budgetProviderClass,
        ),
      ])
      ..budgetConfigs[1] = const BudgetWidgetConfiguration(budgetId: 'deleted');
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(find.text('Budget unavailable'), findsOneWidget);
    expect(find.text('Not configured'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('edit-widget-1')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The selected budget was disabled or deleted. Edit the widget to choose another budget.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('budget-option-food')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(bridge.budgetConfigs[1]!.budgetId, 'food');
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('shows empty state with path to budgets when none enabled', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('disabled', title: 'Disabled', isEnabled: false),
    ]);
    final bridge = FakeWidgetBridge()..pinSupported = true;
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(
      find.text(
        'No enabled budget is available. Create or enable a budget to use this widget.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('widgets-open-budgets')));
    await tester.pumpAndSettle();
    expect(find.byType(BudgetsScreen), findsOneWidget);
  });

  testWidgets('applies pending pinned configuration to a newly placed widget', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    const configuration = BudgetWidgetConfiguration(
      budgetId: 'food',
      representation: BudgetWidgetRepresentation.gauge,
    );
    final bridge = FakeWidgetBridge()
      ..pinSupported = true
      ..pendingBudgetConfig = configuration
      ..installedWidgets.add(
        const InstalledWidgetInfo(
          widgetId: 9,
          androidClassName: _budgetProviderClass,
        ),
      );
    await _pumpWidgetsScreen(tester, state: state, bridge: bridge);

    expect(bridge.budgetConfigs[9]!.budgetId, 'food');
    expect(
      bridge.budgetConfigs[9]!.representation,
      BudgetWidgetRepresentation.gauge,
    );
    expect(bridge.pendingBudgetConfig, isNull);
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('Settings opens the Widgets screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    final bridge = FakeWidgetBridge()..pinSupported = true;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppState>.value(value: state),
          Provider<WidgetBridge>.value(value: bridge),
          Provider<UpdateService>.value(value: const NoopUpdateService()),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-widgets-screen')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('open-widgets-screen')));
    await tester.pumpAndSettle();
    expect(find.byType(WidgetsScreen), findsOneWidget);
    expect(find.text('Month balance'), findsWidgets);
  });

  testWidgets('uses Italian strings and exposes button semantics', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    final bridge = FakeWidgetBridge()..pinSupported = true;
    const locale = Locale('it');
    final strings = lookupAppLocalizations(locale);
    await _pumpWidgetsScreen(
      tester,
      state: state,
      bridge: bridge,
      locale: locale,
    );

    expect(find.text(strings.widgetsDescription), findsOneWidget);
    expect(find.text(strings.widgetAddMonthBalance), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(strings.widgetAddMonthBalance), findsWidgets);
    semantics.dispose();
  });
}
