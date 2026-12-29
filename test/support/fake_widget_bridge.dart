import 'dart:async';

import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_bridge.dart';

class FakeWidgetBridge implements WidgetBridge {
  String? snapshot;
  final Map<int, BudgetWidgetConfiguration> budgetConfigs = {};
  final List<InstalledWidgetInfo> installedWidgets = [];
  final List<String> updatedProviders = [];
  final Map<String, List<DateTime>> scheduledUpdates = {};
  bool pinSupported = true;
  int pinBalanceCalls = 0;
  int pinBalanceQuickAddCalls = 0;
  int pinQuickAddCalls = 0;
  final List<BudgetWidgetConfiguration> pinnedBudgetConfigs = [];
  BudgetWidgetConfiguration? pendingBudgetConfig;
  int? configuredWidgetId;
  Uri? initialUri;
  bool finishConfigurationCalled = false;
  int saveSnapshotCalls = 0;

  final StreamController<Uri?> _launchController =
      StreamController<Uri?>.broadcast();

  void emitLaunch(Uri? uri) {
    _launchController.add(uri);
  }

  Future<void> dispose() => _launchController.close();

  @override
  Future<void> saveSnapshot(String json) async {
    snapshot = json;
    saveSnapshotCalls += 1;
  }

  @override
  Future<String?> readSnapshot() async => snapshot;

  @override
  Future<void> saveBudgetConfig(
    int widgetId,
    BudgetWidgetConfiguration config,
  ) async {
    budgetConfigs[widgetId] = config;
  }

  @override
  Future<BudgetWidgetConfiguration?> readBudgetConfig(int widgetId) async {
    return budgetConfigs[widgetId];
  }

  @override
  Future<void> deleteBudgetConfig(int widgetId) async {
    budgetConfigs.remove(widgetId);
  }

  @override
  Future<List<InstalledWidgetInfo>> getInstalledWidgets() async {
    return List<InstalledWidgetInfo>.unmodifiable(installedWidgets);
  }

  @override
  Future<void> updateBalanceWidget() async {
    updatedProviders.add('balance');
  }

  @override
  Future<void> updateBalanceQuickAddWidget() async {
    updatedProviders.add('balanceQuickAdd');
  }

  @override
  Future<void> updateQuickAddWidget() async {
    updatedProviders.add('quickAdd');
  }

  @override
  Future<void> updateBudgetWidget() async {
    updatedProviders.add('budget');
  }

  @override
  Future<void> scheduleBalanceWidgetUpdates(List<DateTime> times) async {
    scheduledUpdates['balance'] = List<DateTime>.of(times);
  }

  @override
  Future<void> scheduleBalanceQuickAddWidgetUpdates(List<DateTime> times) async {
    scheduledUpdates['balanceQuickAdd'] = List<DateTime>.of(times);
  }

  @override
  Future<void> scheduleBudgetWidgetUpdates(List<DateTime> times) async {
    scheduledUpdates['budget'] = List<DateTime>.of(times);
  }

  @override
  Future<bool> isPinWidgetSupported() async => pinSupported;

  @override
  Future<void> pinBalanceWidget() async {
    pinBalanceCalls += 1;
  }

  @override
  Future<void> pinBalanceQuickAddWidget() async {
    pinBalanceQuickAddCalls += 1;
  }

  @override
  Future<void> pinQuickAddWidget() async {
    pinQuickAddCalls += 1;
  }

  @override
  Future<void> pinBudgetWidget(BudgetWidgetConfiguration config) async {
    pinnedBudgetConfigs.add(config);
    pendingBudgetConfig = config;
  }

  @override
  Future<BudgetWidgetConfiguration?> readPendingBudgetConfig() async {
    return pendingBudgetConfig;
  }

  @override
  Future<void> clearPendingBudgetConfig() async {
    pendingBudgetConfig = null;
  }

  @override
  Future<int?> initiallyLaunchedWidgetId() async => configuredWidgetId;

  @override
  Future<void> finishWidgetConfiguration() async {
    finishConfigurationCalled = true;
  }

  @override
  Future<Uri?> initialLaunchUri() async => initialUri;

  @override
  Stream<Uri?> get launchUris => _launchController.stream;
}
