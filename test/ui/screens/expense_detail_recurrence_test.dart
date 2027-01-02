import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/recurrence.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/ui/expense_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const MethodChannel _notificationsChannel = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

Future<AppState> _stateWith(Expense expense) async {
  SharedPreferences.setMockInitialValues({});
  final state = await AppState.create();
  state.expenses = [expense];
  return state;
}

Future<void> _pumpDetail(
  WidgetTester tester,
  AppState state,
  Expense expense, {
  Locale locale = const Locale('en'),
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ExpenseDetailScreen(expense: expense),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Expense _expense({
  String id = 'expense-1',
  required DateTime date,
  Recurrence? recurrence,
}) {
  return Expense(
    id: id,
    date: date,
    name: 'Rent',
    amount: 800,
    isIncome: false,
    iconId: 'wallet',
    note: 'Monthly rent',
    recurrence: recurrence,
  );
}

Future<void> _save(WidgetTester tester) async {
  final save = find.byIcon(Icons.save);
  expect(save, findsOneWidget);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_notificationsChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_notificationsChannel, null);
  });

  testWidgets('prefills recurrence and changes frequency while editing', (
    tester,
  ) async {
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month - 1, 15);
    final original = _expense(
      date: sourceDate,
      recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15),
    );
    final state = await _stateWith(original);

    await _pumpDetail(tester, state, original);

    expect(
      find.byKey(const ValueKey('detail-recurrence-section')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('detail-recurrence-type-monthly')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('detail-recurrence-day-15')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('detail-recurrence-type-monthly')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yearly').last);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('detail-recurrence-type-yearly')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('detail-recurrence-month-${sourceDate.month}')),
      findsOneWidget,
    );

    await _save(tester);

    final saved = state.expenses.single;
    expect(saved.recurrence!.type, RecurrenceType.yearly);
    expect(saved.recurrence!.monthOfYear, sourceDate.month);
    expect(saved.recurrence!.dayOfMonth, 15);
    expect(saved.recurrence!.isActive, isTrue);
    expect(saved.date, sourceDate);
    expect(saved.amount, 800);

    final nextYear = DateTime(now.year + 1, sourceDate.month, 1);
    final previews = state.previewOccurrencesForMonth(
      nextYear,
      now: DateTime(now.year, now.month, 1),
    );
    expect(
      previews.any(
        (p) =>
            p.source.id == original.id &&
            p.date == DateTime(now.year + 1, sourceDate.month, 15),
      ),
      isTrue,
    );
  });

  testWidgets('selecting none clears recurrence', (tester) async {
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month - 1, 15);
    final original = _expense(
      date: sourceDate,
      recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15),
    );
    final state = await _stateWith(original);

    await _pumpDetail(tester, state, original);
    await tester.tap(
      find.byKey(const ValueKey('detail-recurrence-type-monthly')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('None').last);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(state.expenses.single.recurrence, isNull);
  });

  testWidgets('enables recurrence on a non-recurring expense', (tester) async {
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month - 1, 15);
    final original = _expense(date: sourceDate);
    final state = await _stateWith(original);

    await _pumpDetail(tester, state, original);

    expect(
      find.byKey(const ValueKey('detail-recurrence-type-none')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('detail-recurrence-type-none')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly').last);
    await tester.pumpAndSettle();
    await _save(tester);

    final saved = state.expenses.single.recurrence!;
    expect(saved.type, RecurrenceType.monthly);
    expect(saved.dayOfMonth, sourceDate.day);
    expect(saved.isActive, isTrue);
  });

  testWidgets('disables future payments, persists, and re-enables', (
    tester,
  ) async {
    final now = DateTime.now();
    final sourceDate = DateTime(now.year, now.month - 1, 15);
    final original = _expense(
      date: sourceDate,
      recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15),
    );
    final state = await _stateWith(original);
    final nextMonth = DateTime(now.year, now.month + 1, 1);

    expect(state.previewOccurrencesForMonth(nextMonth, now: now), isNotEmpty);

    await _pumpDetail(tester, state, original);
    expect(find.text('Disable future payments'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('detail-recurrence-future-payments')),
    );
    await tester.pumpAndSettle();
    await _save(tester);

    final disabled = state.expenses.single;
    expect(disabled.recurrence!.isActive, isFalse);
    expect(disabled.recurrence!.type, RecurrenceType.monthly);
    expect(disabled.recurrence!.dayOfMonth, 15);
    expect(disabled.date, sourceDate);
    expect(disabled.amount, 800);
    expect(state.previewOccurrencesForMonth(nextMonth, now: now), isEmpty);

    final reloaded = await AppState.create();
    expect(reloaded.expenses.single.recurrence!.isActive, isFalse);

    await _pumpDetail(tester, reloaded, reloaded.expenses.single);
    await tester.tap(
      find.byKey(const ValueKey('detail-recurrence-future-payments')),
    );
    await tester.pumpAndSettle();
    await _save(tester);

    final reenabled = reloaded.expenses.single;
    expect(reenabled.recurrence!.isActive, isTrue);
    expect(
      reloaded.previewOccurrencesForMonth(nextMonth, now: now),
      isNotEmpty,
    );
    final pastMonth = DateTime(now.year, now.month - 1, 1);
    expect(reloaded.previewOccurrencesForMonth(pastMonth, now: now), isEmpty);
  });

  testWidgets('uses localized recurrence labels in Italian', (tester) async {
    final now = DateTime.now();
    final original = _expense(
      date: DateTime(now.year, now.month - 1, 15),
      recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15),
    );
    final state = await _stateWith(original);

    await _pumpDetail(tester, state, original, locale: const Locale('it'));

    expect(find.text('Disattiva pagamenti futuri'), findsOneWidget);
    expect(find.text('Ricorrenza'), findsOneWidget);
  });
}
