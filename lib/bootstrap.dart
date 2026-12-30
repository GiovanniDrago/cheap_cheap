import 'dart:async';

import 'package:cheapcheap/app.dart';
import 'package:cheapcheap/services/cloud_sync_service.dart';
import 'package:cheapcheap/services/notification_service.dart';
import 'package:cheapcheap/services/update_service.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/services/widget_sync_service.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

/// Shared application bootstrap for every distribution variant.
Future<void> runCheapCheapApp({
  CloudSyncService? cloudService,
  required UpdateService updateService,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await NotificationService.initialize();

  final state = await AppState.create(cloudService: cloudService);
  const bridge = HomeWidgetBridge();
  final widgetSyncService = WidgetSyncService(state: state, bridge: bridge);
  unawaited(widgetSyncService.start());
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: CheapCheapApp(
        widgetBridge: bridge,
        updateService: updateService,
      ),
    ),
  );
}
