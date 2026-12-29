import 'package:cheapcheap/config.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:home_widget/home_widget.dart';

/// Platform boundary for Android home-screen widgets.
abstract class WidgetBridge {
  Future<void> saveSnapshot(String json);

  Future<String?> readSnapshot();

  Future<void> saveBudgetConfig(int widgetId, BudgetWidgetConfiguration config);

  Future<BudgetWidgetConfiguration?> readBudgetConfig(int widgetId);

  Future<void> deleteBudgetConfig(int widgetId);

  Future<List<InstalledWidgetInfo>> getInstalledWidgets();

  Future<void> updateBalanceWidget();

  Future<void> updateBalanceQuickAddWidget();

  Future<void> updateQuickAddWidget();

  Future<void> updateBudgetWidget();

  Future<void> scheduleBalanceWidgetUpdates(List<DateTime> times);

  Future<void> scheduleBalanceQuickAddWidgetUpdates(List<DateTime> times);

  Future<void> scheduleBudgetWidgetUpdates(List<DateTime> times);

  Future<bool> isPinWidgetSupported();

  Future<void> pinBalanceWidget();

  Future<void> pinBalanceQuickAddWidget();

  Future<void> pinQuickAddWidget();

  Future<void> pinBudgetWidget(BudgetWidgetConfiguration config);

  Future<BudgetWidgetConfiguration?> readPendingBudgetConfig();

  Future<void> clearPendingBudgetConfig();

  Future<int?> initiallyLaunchedWidgetId();

  Future<void> finishWidgetConfiguration();

  Future<Uri?> initialLaunchUri();

  Stream<Uri?> get launchUris;
}

class HomeWidgetBridge implements WidgetBridge {
  const HomeWidgetBridge();

  @override
  Future<void> saveSnapshot(String json) async {
    await HomeWidget.saveWidgetData<String>(AppConfig.keyWidgetSnapshot, json);
  }

  @override
  Future<String?> readSnapshot() async {
    return HomeWidget.getWidgetData<String>(AppConfig.keyWidgetSnapshot);
  }

  @override
  Future<void> saveBudgetConfig(
    int widgetId,
    BudgetWidgetConfiguration config,
  ) async {
    await HomeWidget.saveWidgetData<String>(
      _configKey(widgetId),
      config.encode(),
    );
  }

  @override
  Future<BudgetWidgetConfiguration?> readBudgetConfig(int widgetId) async {
    final raw = await HomeWidget.getWidgetData<String>(_configKey(widgetId));
    return BudgetWidgetConfiguration.tryDecode(raw);
  }

  @override
  Future<void> deleteBudgetConfig(int widgetId) async {
    await HomeWidget.saveWidgetData<String>(_configKey(widgetId), null);
  }

  @override
  Future<List<InstalledWidgetInfo>> getInstalledWidgets() async {
    final widgets = await HomeWidget.getInstalledWidgets();
    return widgets
        .map(
          (widget) => InstalledWidgetInfo(
            widgetId: widget.androidWidgetId,
            androidClassName: widget.androidClassName,
            label: widget.androidLabel,
          ),
        )
        .toList();
  }

  @override
  Future<void> updateBalanceWidget() async {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: AppConfig.widgetBalanceProvider,
    );
  }

  @override
  Future<void> updateBalanceQuickAddWidget() async {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: AppConfig.widgetBalanceQuickAddProvider,
    );
  }

  @override
  Future<void> updateQuickAddWidget() async {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: AppConfig.widgetQuickAddProvider,
    );
  }

  @override
  Future<void> updateBudgetWidget() async {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: AppConfig.widgetBudgetProvider,
    );
  }

  @override
  Future<void> scheduleBalanceWidgetUpdates(List<DateTime> times) async {
    await HomeWidget.scheduleWidgetUpdates(
      times,
      qualifiedAndroidName: AppConfig.widgetBalanceProvider,
    );
  }

  @override
  Future<void> scheduleBalanceQuickAddWidgetUpdates(List<DateTime> times) async {
    await HomeWidget.scheduleWidgetUpdates(
      times,
      qualifiedAndroidName: AppConfig.widgetBalanceQuickAddProvider,
    );
  }

  @override
  Future<void> scheduleBudgetWidgetUpdates(List<DateTime> times) async {
    await HomeWidget.scheduleWidgetUpdates(
      times,
      qualifiedAndroidName: AppConfig.widgetBudgetProvider,
    );
  }

  @override
  Future<bool> isPinWidgetSupported() async {
    return await HomeWidget.isRequestPinWidgetSupported() ?? false;
  }

  @override
  Future<void> pinBalanceWidget() async {
    await HomeWidget.requestPinWidget(
      qualifiedAndroidName: AppConfig.widgetBalanceProvider,
    );
  }

  @override
  Future<void> pinBalanceQuickAddWidget() async {
    await HomeWidget.requestPinWidget(
      qualifiedAndroidName: AppConfig.widgetBalanceQuickAddProvider,
    );
  }

  @override
  Future<void> pinQuickAddWidget() async {
    await HomeWidget.requestPinWidget(
      qualifiedAndroidName: AppConfig.widgetQuickAddProvider,
    );
  }

  @override
  Future<void> pinBudgetWidget(BudgetWidgetConfiguration config) async {
    await HomeWidget.saveWidgetData<String>(
      AppConfig.keyWidgetPendingBudgetConfig,
      config.encode(),
    );
    await HomeWidget.requestPinWidget(
      qualifiedAndroidName: AppConfig.widgetBudgetProvider,
    );
  }

  @override
  Future<BudgetWidgetConfiguration?> readPendingBudgetConfig() async {
    final raw = await HomeWidget.getWidgetData<String>(
      AppConfig.keyWidgetPendingBudgetConfig,
    );
    return BudgetWidgetConfiguration.tryDecode(raw);
  }

  @override
  Future<void> clearPendingBudgetConfig() async {
    await HomeWidget.saveWidgetData<String>(
      AppConfig.keyWidgetPendingBudgetConfig,
      null,
    );
  }

  @override
  Future<int?> initiallyLaunchedWidgetId() async {
    final raw = await HomeWidget.initiallyLaunchedFromHomeWidgetConfigure();
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  @override
  Future<void> finishWidgetConfiguration() async {
    await HomeWidget.finishHomeWidgetConfigure();
  }

  @override
  Future<Uri?> initialLaunchUri() {
    return HomeWidget.initiallyLaunchedFromHomeWidget();
  }

  @override
  Stream<Uri?> get launchUris => HomeWidget.widgetClicked;

  String _configKey(int widgetId) {
    return '${AppConfig.widgetBudgetConfigPrefix}$widgetId';
  }
}
