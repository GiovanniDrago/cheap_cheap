import 'dart:convert';

import 'package:cheapcheap/app.dart';
import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/models/settings.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/ui/expense_form_screen.dart';
import 'package:cheapcheap/ui/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_widget_bridge.dart';

Future<AppState> _readyState() async {
  SharedPreferences.setMockInitialValues({
    AppConfig.keySettings: jsonEncode(
      Settings(hasSeenWelcome: true).toJson(),
    ),
  });
  return AppState.create();
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required AppState state,
  required FakeWidgetBridge bridge,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: CheapCheapApp(widgetBridge: bridge),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('widget balance URI cold-starts on the monthly home view', (
    tester,
  ) async {
    final state = await _readyState();
    final bridge = FakeWidgetBridge()
      ..initialUri = Uri.parse('cheapcheap://widget/balance');
    addTearDown(bridge.dispose);

    await _pumpApp(tester, state: state, bridge: bridge);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ExpenseFormScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('widget add-expense URI cold-starts on Add expense form', (
    tester,
  ) async {
    final state = await _readyState();
    final bridge = FakeWidgetBridge()
      ..initialUri = Uri.parse('cheapcheap://widget/add-expense');
    addTearDown(bridge.dispose);

    await _pumpApp(tester, state: state, bridge: bridge);

    expect(find.byType(ExpenseFormScreen), findsOneWidget);
    expect(
      find.byType(HomeScreen, skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown widget launch URI falls back to home safely', (
    tester,
  ) async {
    final state = await _readyState();
    final bridge = FakeWidgetBridge()
      ..initialUri = Uri.parse('cheapcheap://widget/unknown');
    addTearDown(bridge.dispose);

    await _pumpApp(tester, state: state, bridge: bridge);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ExpenseFormScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('platform widget URI does not become an invalid initial route', (
    tester,
  ) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        'cheapcheap://widget/balance';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final state = await _readyState();
    final bridge = FakeWidgetBridge();
    addTearDown(bridge.dispose);

    await _pumpApp(tester, state: state, bridge: bridge);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
