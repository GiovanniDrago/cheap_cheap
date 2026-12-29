import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/services/widget_sync_service.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/ui/widgets/budget_widget_config_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

/// Entry point body used by the Android widget configuration activity
/// (`configureMain` in `lib/main.dart`).
Future<void> runWidgetConfigurationApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  const bridge = HomeWidgetBridge();
  final widgetId = await bridge.initiallyLaunchedWidgetId();
  if (widgetId == null) {
    SystemNavigator.pop();
    return;
  }

  final state = await AppState.create();
  final initialConfiguration = await bridge.readBudgetConfig(widgetId);
  final syncService = WidgetSyncService(state: state, bridge: bridge);
  await syncService.syncNow();

  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: _WidgetConfigurationApp(
        bridge: bridge,
        widgetId: widgetId,
        initialConfiguration: initialConfiguration,
        syncService: syncService,
      ),
    ),
  );
}

class _WidgetConfigurationApp extends StatelessWidget {
  const _WidgetConfigurationApp({
    required this.bridge,
    required this.widgetId,
    required this.initialConfiguration,
    required this.syncService,
  });

  final WidgetBridge bridge;
  final int widgetId;
  final BudgetWidgetConfiguration? initialConfiguration;
  final WidgetSyncService syncService;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final themeMode = AppTheme.resolveMode(state.settings.themeMode);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: state.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light(themeIndex: state.settings.themeIndex),
          darkTheme: AppTheme.dark(themeIndex: state.settings.themeIndex),
          themeMode: themeMode,
          home: BudgetWidgetConfigForm(
            initialConfiguration: initialConfiguration,
            onSave: (configuration) async {
              await bridge.saveBudgetConfig(widgetId, configuration);
              await syncService.syncNow();
              await bridge.finishWidgetConfiguration();
            },
            onCancel: () {
              SystemNavigator.pop();
            },
          ),
        );
      },
    );
  }
}
