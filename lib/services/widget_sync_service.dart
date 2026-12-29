import 'dart:async';
import 'dart:convert';

import 'package:cheapcheap/domain/finance_calculator.dart';
import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/settings.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/theme/app_theme.dart';
import 'package:cheapcheap/utils/formatters.dart';
import 'package:flutter/widgets.dart';

final class WidgetSnapshotBuilder {
  WidgetSnapshotBuilder._();

  static WidgetSnapshot build({
    required List<Expense> expenses,
    required List<Budget> budgets,
    required Settings settings,
    required DateTime now,
  }) {
    final locale = Locale(settings.localeCode);
    final localeCode = locale.toString();
    final strings = lookupAppLocalizations(locale);
    final currency = settings.currency;

    final lightPalette = AppTheme.palette(
      themeIndex: settings.themeIndex,
      brightness: Brightness.light,
    );
    final darkPalette = AppTheme.palette(
      themeIndex: settings.themeIndex,
      brightness: Brightness.dark,
    );

    final balanceMonths = <BalancePeriodSummary>[];
    for (var index = 0; index < 25; index++) {
      final month = DateTime(now.year, now.month + index, 1);
      final totals = FinanceCalculator.monthlyTotals(expenses, month);
      final monthLabel = formatMonthYear(month, localeCode);
      final absoluteText = formatCurrency(
        totals.net.abs(),
        currency,
        localeCode,
      );
      final isPositive = totals.net > 0;
      final isNegative = totals.net < 0;
      final String amountText;
      final String accessibilityText;
      if (isPositive) {
        amountText = '+$absoluteText';
        accessibilityText = strings.widgetBalancePositiveA11y(
          monthLabel,
          amountText,
        );
      } else if (isNegative) {
        amountText = '−$absoluteText';
        accessibilityText = strings.widgetBalanceNegativeA11y(
          monthLabel,
          amountText,
        );
      } else {
        amountText = formatCurrency(0, currency, localeCode);
        accessibilityText = strings.widgetBalanceZeroA11y(
          monthLabel,
          amountText,
        );
      }
      balanceMonths.add(
        BalancePeriodSummary(
          key: WidgetSnapshot.monthKey(month),
          monthLabel: monthLabel,
          amountText: amountText,
          isNegative: isNegative,
          isPositive: isPositive,
          accessibilityText: accessibilityText,
        ),
      );
    }

    final budgetSnapshots = <WidgetBudgetSnapshot>[];
    for (final budget in budgets.where((budget) => budget.isEnabled)) {
      final hasLimit = budget.amount > 0;
      final limitText = formatCurrency(budget.amount, currency, localeCode);
      final noLimitAccessibility = strings.widgetBudgetNoLimitA11y(
        budget.title,
      );
      final entries = <BudgetPeriodSummary>[];
      if (budget.period == BudgetPeriod.monthly) {
        for (var index = 0; index < 25; index++) {
          final month = DateTime(now.year, now.month + index, 1);
          entries.add(
            _buildBudgetEntry(
              budget: budget,
              expenses: expenses,
              referenceDate: month,
              key: WidgetSnapshot.monthKey(month),
              currency: currency,
              localeCode: localeCode,
              strings: strings,
              limitText: limitText,
              hasLimit: hasLimit,
              noLimitAccessibility: noLimitAccessibility,
            ),
          );
        }
      } else {
        for (var index = 0; index < 3; index++) {
          final year = now.year + index;
          entries.add(
            _buildBudgetEntry(
              budget: budget,
              expenses: expenses,
              referenceDate: DateTime(year, 1, 1),
              key: WidgetSnapshot.yearKey(DateTime(year, 1, 1)),
              currency: currency,
              localeCode: localeCode,
              strings: strings,
              limitText: limitText,
              hasLimit: hasLimit,
              noLimitAccessibility: noLimitAccessibility,
            ),
          );
        }
      }
      budgetSnapshots.add(
        WidgetBudgetSnapshot(
          id: budget.id,
          title: budget.title,
          period: budget.period,
          hasLimit: hasLimit,
          limitText: limitText,
          noLimitAccessibilityText: noLimitAccessibility,
          entries: entries,
        ),
      );
    }

    return WidgetSnapshot(
      schemaVersion: WidgetSnapshot.currentSchemaVersion,
      generatedAtUtc: now.toUtc(),
      locale: settings.localeCode,
      currency: currency,
      themeMode: settings.themeMode,
      light: lightPalette,
      dark: darkPalette,
      labels: WidgetSnapshotLabels(
        refreshNeeded: strings.widgetRefreshNeeded,
        notConfigured: strings.widgetNotConfigured,
        unavailable: strings.widgetBudgetUnavailable,
        noLimit: strings.widgetNoLimit,
        overBudget: strings.widgetOverBudget,
        spent: strings.spent,
        limit: strings.widgetLimit,
        placeholder: strings.widgetPlaceholder,
        addExpenseA11y: strings.widgetAddExpenseA11y,
      ),
      balanceMonths: balanceMonths,
      budgets: budgetSnapshots,
    );
  }

  static BudgetPeriodSummary _buildBudgetEntry({
    required Budget budget,
    required List<Expense> expenses,
    required DateTime referenceDate,
    required String key,
    required String currency,
    required String localeCode,
    required AppLocalizations strings,
    required String limitText,
    required bool hasLimit,
    required String noLimitAccessibility,
  }) {
    final spent = FinanceCalculator.budgetSpent(
      expenses,
      budget,
      referenceDate,
    );
    final progress = FinanceCalculator.budgetProgress(budget, spent);
    final spentText = formatCurrency(progress.spent, currency, localeCode);
    final String accessibilityText;
    if (!hasLimit) {
      accessibilityText = noLimitAccessibility;
    } else if (progress.isOverBudget) {
      accessibilityText = strings.widgetBudgetOverA11y(
        budget.title,
        spentText,
        limitText,
        progress.percentText,
      );
    } else {
      accessibilityText = strings.widgetBudgetA11y(
        budget.title,
        spentText,
        limitText,
        progress.percentText,
      );
    }
    return BudgetPeriodSummary(
      key: key,
      spentText: spentText,
      percentText: progress.percentText,
      progress: progress.progress,
      isOverBudget: progress.isOverBudget,
      accessibilityText: accessibilityText,
    );
  }
}

class WidgetSyncService with WidgetsBindingObserver {
  WidgetSyncService({
    required AppState state,
    required WidgetBridge bridge,
    DateTime Function()? now,
    Duration debounce = const Duration(milliseconds: 300),
  }) : _state = state,
       _bridge = bridge,
       _now = now ?? DateTime.now,
       _debounce = debounce;

  final AppState _state;
  final WidgetBridge _bridge;
  final DateTime Function() _now;
  final Duration _debounce;

  Timer? _debounceTimer;
  Future<void> _syncChain = Future<void>.value();
  String? _lastFingerprint;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _lastFingerprint = _computeFingerprint();
    _state.addListener(_onStateChanged);
    WidgetsBinding.instance.addObserver(this);
    await syncNow();
  }

  void dispose() {
    _debounceTimer?.cancel();
    if (_started) {
      _state.removeListener(_onStateChanged);
      WidgetsBinding.instance.removeObserver(this);
    }
    _started = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(syncNow());
    }
  }

  void _onStateChanged() {
    final fingerprint = _computeFingerprint();
    if (fingerprint == _lastFingerprint) return;
    _lastFingerprint = fingerprint;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () {
      unawaited(syncNow());
    });
  }

  Future<void> syncNow() {
    _syncChain = _syncChain.then((_) async {
      try {
        await _performSync();
      } on Object {
        // Widget sync failures must never affect the app or log financial data.
      }
    });
    return _syncChain;
  }

  Future<void> _performSync() async {
    final now = _now();
    final snapshot = WidgetSnapshotBuilder.build(
      expenses: _state.expenses,
      budgets: _state.budgets,
      settings: _state.settings,
      now: now,
    );
    await _safe(() => _bridge.saveSnapshot(snapshot.encode()));
    await _safe(_bridge.updateBalanceWidget);
    await _safe(_bridge.updateBalanceQuickAddWidget);
    await _safe(_bridge.updateQuickAddWidget);
    await _safe(_bridge.updateBudgetWidget);
    final monthBoundaries = buildMonthBoundaries(now);
    final yearBoundaries = buildYearBoundaries(now);
    final budgetBoundaries = <DateTime>[...monthBoundaries, ...yearBoundaries]
      ..sort();
    final dedupedBudgetBoundaries = <DateTime>[];
    int? lastMillis;
    for (final time in budgetBoundaries) {
      final millis = time.millisecondsSinceEpoch;
      if (millis == lastMillis) continue;
      dedupedBudgetBoundaries.add(time);
      lastMillis = millis;
    }
    await _safe(() => _bridge.scheduleBalanceWidgetUpdates(monthBoundaries));
    await _safe(
      () => _bridge.scheduleBalanceQuickAddWidgetUpdates(monthBoundaries),
    );
    await _safe(
      () => _bridge.scheduleBudgetWidgetUpdates(dedupedBudgetBoundaries),
    );
    _lastFingerprint = _computeFingerprint();
  }

  String _computeFingerprint() {
    final settings = _state.settings;
    return jsonEncode({
      'expenses': _state.expenses.map((expense) => expense.toJson()).toList(),
      'budgets': _state.budgets.map((budget) => budget.toJson()).toList(),
      'locale': settings.localeCode,
      'currency': settings.currency,
      'themeMode': settings.themeMode,
      'themeIndex': settings.themeIndex,
    });
  }

  static List<DateTime> buildMonthBoundaries(DateTime now) {
    return List<DateTime>.generate(
      24,
      (index) => DateTime(now.year, now.month + index + 1, 1),
    );
  }

  static List<DateTime> buildYearBoundaries(DateTime now) {
    return List<DateTime>.generate(
      2,
      (index) => DateTime(now.year + index + 1, 1, 1),
    );
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Platform bridge errors are non-fatal for the app.
    }
  }
}
