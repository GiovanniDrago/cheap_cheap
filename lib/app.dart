import 'dart:async';

import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/navigation/app_router.dart';
import 'package:cheapcheap/services/update_service.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/ui/budget_stats_screen.dart';
import 'package:cheapcheap/ui/expense_form_screen.dart';
import 'package:cheapcheap/ui/main_shell.dart';
import 'package:cheapcheap/widget/widget_launch.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CheapCheapApp extends StatefulWidget {
  const CheapCheapApp({super.key, this.widgetBridge, this.updateService});

  final WidgetBridge? widgetBridge;
  final UpdateService? updateService;

  @override
  State<CheapCheapApp> createState() => _CheapCheapAppState();
}

class _CheapCheapAppState extends State<CheapCheapApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final MainShellController _mainShellController = MainShellController();
  late final WidgetBridge _widgetBridge =
      widget.widgetBridge ?? HomeWidgetBridge();
  late final UpdateService _updateService =
      widget.updateService ?? const NoopUpdateService();
  StreamSubscription<Uri?>? _launchSubscription;
  bool _launchHandlingStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_launchHandlingStarted) {
      _launchHandlingStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startWidgetLaunchHandling();
      });
    }
  }

  @override
  void dispose() {
    _launchSubscription?.cancel();
    _mainShellController.dispose();
    super.dispose();
  }

  Future<void> _startWidgetLaunchHandling() async {
    if (!mounted) return;
    try {
      final initialUri = await _widgetBridge.initialLaunchUri();
      if (!mounted) return;
      await _handleLaunchUri(initialUri);
      _launchSubscription = _widgetBridge.launchUris.listen(
        _handleLaunchUri,
        onError: (_) {},
      );
    } on Object {
      // Widget launch detection is optional; the app still starts normally.
    }
  }

  Future<void> _handleLaunchUri(Uri? uri) async {
    if (uri == null || !mounted) return;
    final state = context.read<AppState>();
    final result = await resolveWidgetLaunch(
      uri: uri,
      bridge: _widgetBridge,
      budgets: state.budgets,
    );
    if (!mounted) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    switch (result.destination) {
      case WidgetLaunchDestination.none:
        return;
      case WidgetLaunchDestination.home:
        _mainShellController.select(0);
        navigator.popUntil((route) => route.isFirst);
        return;
      case WidgetLaunchDestination.budget:
        final budget = result.budget;
        if (budget == null) {
          _mainShellController.select(0);
          navigator.popUntil((route) => route.isFirst);
          return;
        }
        navigator.popUntil((route) => route.isFirst);
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => BudgetStatsScreen(budget: budget),
          ),
        );
        return;
      case WidgetLaunchDestination.addExpense:
        _mainShellController.select(0);
        navigator.popUntil((route) => route.isFirst);
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => ExpenseFormScreen(initialMonth: DateTime.now()),
          ),
        );
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<WidgetBridge>.value(value: _widgetBridge),
        Provider<UpdateService>.value(value: _updateService),
      ],
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final themeIndex = state.settings.themeIndex;
          final themeMode = AppTheme.resolveMode(state.settings.themeMode);
          return MaterialApp(
            title: 'CheapCheap',
            navigatorKey: _navigatorKey,
            theme: AppTheme.light(themeIndex: themeIndex),
            darkTheme: AppTheme.dark(themeIndex: themeIndex),
            themeMode: themeMode,
            locale: state.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              ...AppLocalizations.localizationsDelegates,
            ],
            onGenerateRoute: AppRouter.onGenerateRoute,
            onGenerateInitialRoutes: (initialRoute) => [
              MaterialPageRoute<void>(
                settings: const RouteSettings(
                  name: Navigator.defaultRouteName,
                ),
                builder: (_) =>
                    MainShell(controller: _mainShellController),
              ),
            ],
          );
        },
      ),
    );
  }
}
