import 'dart:convert';

import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/settings.dart';
import 'package:cheapcheap/services/cloud_sync_service.dart';
import 'package:cheapcheap/services/update_service.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_cloud_sync_service.dart';

Future<void> _pumpSettings(
  WidgetTester tester, {
  CloudSyncService? cloudService,
}) async {
  SharedPreferences.setMockInitialValues({
    AppConfig.keySettings: jsonEncode(Settings(hasSeenWelcome: true).toJson()),
  });
  final state = await AppState.create(cloudService: cloudService);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('hides the account section when cloud sync is unavailable', (
    tester,
  ) async {
    await _pumpSettings(tester);

    await tester.scrollUntilVisible(
      find.text('Check for updates'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('open-account-screen')), findsNothing);
    expect(find.text('Account'), findsNothing);
  });

  testWidgets('shows the account section when cloud sync is available', (
    tester,
  ) async {
    await _pumpSettings(tester, cloudService: FakeCloudSyncService());

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-account-screen')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('open-account-screen')), findsOneWidget);
    expect(find.text('Cloud Sync'), findsOneWidget);
  });
}
