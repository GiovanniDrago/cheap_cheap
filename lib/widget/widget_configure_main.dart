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
  try {
    await initializeDateFormatting();
    const bridge = HomeWidgetBridge();
    final widgetId = await bridge.initiallyLaunchedWidgetId();
    if (widgetId == null) {
      SystemNavigator.pop();
      return;
    }

    // The configuration isolate only needs local data; skip notification
    // rescheduling so it does not depend on notification/timezone plugins.
    final state = await AppState.create(syncNotifications: false);
    final initialConfiguration = await bridge.readBudgetConfig(widgetId);
    final syncService = WidgetSyncService(state: state, bridge: bridge);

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
  } on Object catch (error, stackTrace) {
    debugPrint('Widget configuration startup failed: ${error.runtimeType}');
    debugPrintStack(stackTrace: stackTrace);
    runApp(const _WidgetConfigurationErrorApp());
  }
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

class _WidgetConfigurationErrorApp extends StatelessWidget {
  const _WidgetConfigurationErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          final strings = AppLocalizations.of(context)!;
          return Scaffold(
            appBar: AppBar(title: Text(strings.widgetConfigTitle)),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  strings.widgetConfigLoadError,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: () => SystemNavigator.pop(),
                  child: Text(strings.close),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
