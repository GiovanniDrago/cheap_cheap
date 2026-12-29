import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/ui/widgets/budget_widget_config_form.dart';
import 'package:cheapcheap/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_widget_bridge.dart';

Budget _budget(
  String id, {
  required String title,
  double amount = 300,
  BudgetPeriod period = BudgetPeriod.monthly,
  bool isEnabled = true,
}) {
  return Budget(
    id: id,
    title: title,
    description: '',
    amount: amount,
    isEnabled: isEnabled,
    period: period,
    categoryIds: const [],
  );
}

Future<AppState> _stateWithBudgets(List<Budget> budgets) async {
  SharedPreferences.setMockInitialValues({});
  final state = await AppState.create();
  for (final budget in budgets) {
    state.addBudget(budget);
  }
  return state;
}

Future<void> _pumpForm(
  WidgetTester tester, {
  required AppState state,
  required Future<void> Function(BudgetWidgetConfiguration) onSave,
  VoidCallback? onCancel,
  VoidCallback? onOpenBudgets,
  BudgetWidgetConfiguration? initialConfiguration,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light(),
        home: BudgetWidgetConfigForm(
          initialConfiguration: initialConfiguration,
          onSave: onSave,
          onCancel: onCancel ?? () {},
          onOpenBudgets: onOpenBudgets,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('lists only enabled budgets with title, limit and period', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget(
        'travel',
        title: 'Travel',
        amount: 1200,
        period: BudgetPeriod.annual,
      ),
      _budget('disabled', title: 'Disabled', isEnabled: false),
    ]);
    await _pumpForm(tester, state: state, onSave: (_) async {});

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Travel'), findsOneWidget);
    expect(find.text('Disabled'), findsNothing);
    expect(find.textContaining(formatCurrency(300, 'EUR', 'en')), findsWidgets);
    expect(find.textContaining('Monthly'), findsWidgets);
    expect(find.textContaining('Annual'), findsWidgets);
  });

  testWidgets('defaults to first enabled budget and percentage bar', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget('travel', title: 'Travel'),
    ]);
    final bridge = FakeWidgetBridge();
    BudgetWidgetConfiguration? saved;
    await _pumpForm(
      tester,
      state: state,
      onSave: (config) async {
        saved = config;
        await bridge.saveBudgetConfig(42, config);
      },
    );

    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.budgetId, 'food');
    expect(saved!.representation, BudgetWidgetRepresentation.bar);
    expect(bridge.budgetConfigs[42]!.budgetId, 'food');
  });

  testWidgets('allows selecting another budget and fuel gauge', (tester) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget('travel', title: 'Travel'),
    ]);
    BudgetWidgetConfiguration? saved;
    await _pumpForm(
      tester,
      state: state,
      onSave: (config) async => saved = config,
    );

    await tester.tap(find.byKey(const ValueKey('budget-option-travel')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('representation-gauge')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(saved!.budgetId, 'travel');
    expect(saved!.representation, BudgetWidgetRepresentation.gauge);
  });

  testWidgets('prefills existing configuration', (tester) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
      _budget('travel', title: 'Travel'),
    ]);
    BudgetWidgetConfiguration? saved;
    await _pumpForm(
      tester,
      state: state,
      initialConfiguration: const BudgetWidgetConfiguration(
        budgetId: 'travel',
        representation: BudgetWidgetRepresentation.gauge,
      ),
      onSave: (config) async => saved = config,
    );

    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();

    expect(saved!.budgetId, 'travel');
    expect(saved!.representation, BudgetWidgetRepresentation.gauge);
  });

  testWidgets('cancel does not save', (tester) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    var cancelled = false;
    var saved = false;
    await _pumpForm(
      tester,
      state: state,
      onSave: (_) async => saved = true,
      onCancel: () => cancelled = true,
    );

    await tester.tap(find.byKey(const ValueKey('widget-config-cancel')));
    await tester.pump();

    expect(cancelled, isTrue);
    expect(saved, isFalse);
  });

  testWidgets('shows empty state when no enabled budget exists', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('disabled', title: 'Disabled', isEnabled: false),
    ]);
    var openedBudgets = false;
    await _pumpForm(
      tester,
      state: state,
      onSave: (_) async {},
      onOpenBudgets: () => openedBudgets = true,
    );

    expect(
      find.text(
        'No enabled budget is available. Create or enable a budget to use this widget.',
      ),
      findsOneWidget,
    );
    final saveButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('widget-config-save')),
    );
    expect(saveButton.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('open-budgets-button')));
    await tester.pump();
    expect(openedBudgets, isTrue);
  });

  testWidgets('unavailable initial budget requires choosing an enabled one', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    BudgetWidgetConfiguration? saved;
    await _pumpForm(
      tester,
      state: state,
      initialConfiguration: const BudgetWidgetConfiguration(
        budgetId: 'deleted',
      ),
      onSave: (config) async => saved = config,
    );

    expect(
      find.text(
        'The selected budget was disabled or deleted. Edit the widget to choose another budget.',
      ),
      findsOneWidget,
    );
    var saveButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('widget-config-save')),
    );
    expect(saveButton.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('budget-option-food')));
    await tester.pump();
    saveButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('widget-config-save')),
    );
    expect(saveButton.onPressed, isNotNull);
    await tester.tap(find.byKey(const ValueKey('widget-config-save')));
    await tester.pumpAndSettle();
    expect(saved!.budgetId, 'food');
  });

  testWidgets('shows localized Italian labels and accessible budget options', (
    tester,
  ) async {
    final state = await _stateWithBudgets([
      _budget('food', title: 'Groceries'),
    ]);
    await _pumpForm(
      tester,
      state: state,
      locale: const Locale('it'),
      onSave: (_) async {},
    );

    expect(find.text('Seleziona budget'), findsOneWidget);
    expect(find.text('Barra percentuale'), findsOneWidget);
    expect(find.text('Indicatore carburante'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('Groceries')), findsWidgets);
    semantics.dispose();
  });
}
