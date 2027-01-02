import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/recurrence.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/ui/expense_detail_screen.dart';
import 'package:cheapcheap/ui/home_screen.dart';
import 'package:cheapcheap/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpHome(
  WidgetTester tester,
  AppState state, {
  Locale locale = const Locale('en'),
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const HomeScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _goToNextMonth(WidgetTester tester) async {
  await tester.drag(find.byType(PageView), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

Expense _monthlyExpense(DateTime sourceDate) {
  return Expense(
    id: 'rent',
    date: sourceDate,
    name: 'Rent',
    amount: 800,
    isIncome: false,
    iconId: 'wallet',
    note: 'Monthly rent',
    recurrence: Recurrence(
      type: RecurrenceType.monthly,
      dayOfMonth: sourceDate.day,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows monthly recurring preview in next month with details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month, now.day);
    state.expenses = [_monthlyExpense(sourceDate)];

    await _pumpHome(tester, state);
    expect(find.text('Preview'), findsNothing);

    await _goToNextMonth(tester);

    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Monthly rent'), findsOneWidget);
    expect(find.byIcon(Icons.repeat), findsOneWidget);
    expect(
      find.text(formatCurrency(-800, state.settings.currency, 'en')),
      findsOneWidget,
    );
    expect(find.text('No expenses for this month.'), findsNothing);
    expect(
      find.text(
        '${formatCurrency(0, state.settings.currency, 'en')} '
        '(${formatCurrency(-800, state.settings.currency, 'en')})',
      ),
      findsOneWidget,
    );
    expect(state.expenses, hasLength(1));

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('Preview of Rent')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('preview opens source transaction edit and creates no record', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month, now.day);
    state.expenses = [_monthlyExpense(sourceDate)];

    await _pumpHome(tester, state);
    await _goToNextMonth(tester);
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.byType(ExpenseDetailScreen), findsOneWidget);
    expect(state.expenses, hasLength(1));
    expect(state.expenses.single.id, 'rent');
  });

  testWidgets('uses localized preview label in Italian', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    state.settings = state.settings.copyWith(localeCode: 'it');
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month, now.day);
    state.expenses = [_monthlyExpense(sourceDate)];

    await _pumpHome(tester, state, locale: const Locale('it'));
    await _goToNextMonth(tester);

    expect(find.text('Anteprima'), findsOneWidget);
    expect(
      find.text(
        '${formatCurrency(0, state.settings.currency, 'it')} '
        '(${formatCurrency(-800, state.settings.currency, 'it')})',
      ),
      findsOneWidget,
    );
  });

  testWidgets('omits header parentheses when projected total matches', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();

    await _pumpHome(tester, state);
    await _goToNextMonth(tester);

    expect(
      find.text(formatCurrency(0, state.settings.currency, 'en')),
      findsOneWidget,
    );
    expect(find.textContaining('('), findsNothing);
  });
}
