import 'dart:async';

import 'package:cheapcheap/app.dart';
import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/services/notification_service.dart';
import 'package:cheapcheap/services/supabase_service.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/services/widget_sync_service.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/widget/widget_configure_main.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> configureMain() async {
  await runWidgetConfigurationApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );

  await NotificationService.initialize();
  final supabaseService = SupabaseService();
  final state = await AppState.create(supabaseService: supabaseService);
  const bridge = HomeWidgetBridge();
  final widgetSyncService = WidgetSyncService(state: state, bridge: bridge);
  unawaited(widgetSyncService.start());
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: CheapCheapApp(widgetBridge: bridge),
    ),
  );
}
