import 'dart:convert';

import 'package:cheapcheap/models/budget.dart';

enum BudgetWidgetRepresentation { bar, gauge }

class BudgetWidgetConfiguration {
  const BudgetWidgetConfiguration({
    required this.budgetId,
    this.representation = BudgetWidgetRepresentation.bar,
  });

  final String budgetId;
  final BudgetWidgetRepresentation representation;

  BudgetWidgetConfiguration copyWith({
    String? budgetId,
    BudgetWidgetRepresentation? representation,
  }) {
    return BudgetWidgetConfiguration(
      budgetId: budgetId ?? this.budgetId,
      representation: representation ?? this.representation,
    );
  }

  Map<String, dynamic> toJson() {
    return {'budgetId': budgetId, 'representation': representation.name};
  }

  String encode() => jsonEncode(toJson());

  factory BudgetWidgetConfiguration.fromJson(Map<String, dynamic> json) {
    final budgetId = json['budgetId'];
    if (budgetId is! String || budgetId.isEmpty) {
      throw const FormatException('budgetId must be a non-empty string');
    }
    final rawRepresentation = json['representation'];
    final representation =
        rawRepresentation == BudgetWidgetRepresentation.gauge.name
        ? BudgetWidgetRepresentation.gauge
        : BudgetWidgetRepresentation.bar;
    return BudgetWidgetConfiguration(
      budgetId: budgetId,
      representation: representation,
    );
  }

  static BudgetWidgetConfiguration? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return BudgetWidgetConfiguration.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    } on Object {
      return null;
    }
  }
}

class WidgetPalette {
  const WidgetPalette({
    required this.surface,
    required this.onSurface,
    required this.primary,
    required this.onPrimary,
    required this.error,
    required this.onError,
    required this.outline,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.positive,
  });

  final int surface;
  final int onSurface;
  final int primary;
  final int onPrimary;
  final int error;
  final int onError;
  final int outline;
  final int warning;
  final int warningContainer;
  final int onWarningContainer;
  final int positive;

  Map<String, dynamic> toJson() {
    return {
      'surface': surface,
      'onSurface': onSurface,
      'primary': primary,
      'onPrimary': onPrimary,
      'error': error,
      'onError': onError,
      'outline': outline,
      'warning': warning,
      'warningContainer': warningContainer,
      'onWarningContainer': onWarningContainer,
      'positive': positive,
    };
  }

  factory WidgetPalette.fromJson(Map<String, dynamic> json) {
    return WidgetPalette(
      surface: _readInt(json, 'surface'),
      onSurface: _readInt(json, 'onSurface'),
      primary: _readInt(json, 'primary'),
      onPrimary: _readInt(json, 'onPrimary'),
      error: _readInt(json, 'error'),
      onError: _readInt(json, 'onError'),
      outline: _readInt(json, 'outline'),
      warning: _readInt(json, 'warning'),
      warningContainer: _readInt(json, 'warningContainer'),
      onWarningContainer: _readInt(json, 'onWarningContainer'),
      positive: _readIntOrDefault(json, 'positive', 0xFF1B5E20),
    );
  }
}

class BalancePeriodSummary {
  const BalancePeriodSummary({
    required this.key,
    required this.monthLabel,
    required this.amountText,
    required this.isNegative,
    required this.isPositive,
    required this.accessibilityText,
  });

  final String key;
  final String monthLabel;
  final String amountText;
  final bool isNegative;
  final bool isPositive;
  final String accessibilityText;

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'monthLabel': monthLabel,
      'amountText': amountText,
      'isNegative': isNegative,
      'isPositive': isPositive,
      'accessibilityText': accessibilityText,
    };
  }

  factory BalancePeriodSummary.fromJson(Map<String, dynamic> json) {
    return BalancePeriodSummary(
      key: _readString(json, 'key'),
      monthLabel: _readString(json, 'monthLabel'),
      amountText: _readString(json, 'amountText'),
      isNegative: _readBool(json, 'isNegative'),
      isPositive: json['isPositive'] is bool
          ? json['isPositive'] as bool
          : false,
      accessibilityText: _readString(json, 'accessibilityText'),
    );
  }
}

class BudgetPeriodSummary {
  const BudgetPeriodSummary({
    required this.key,
    required this.spentText,
    required this.percentText,
    required this.progress,
    required this.isOverBudget,
    required this.accessibilityText,
  });

  final String key;
  final String spentText;
  final String percentText;
  final double progress;
  final bool isOverBudget;
  final String accessibilityText;

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'spentText': spentText,
      'percentText': percentText,
      'progress': progress,
      'isOverBudget': isOverBudget,
      'accessibilityText': accessibilityText,
    };
  }

  factory BudgetPeriodSummary.fromJson(Map<String, dynamic> json) {
    final progress = _readDouble(json, 'progress').clamp(0.0, 1.0).toDouble();
    return BudgetPeriodSummary(
      key: _readString(json, 'key'),
      spentText: _readString(json, 'spentText'),
      percentText: _readString(json, 'percentText'),
      progress: progress,
      isOverBudget: _readBool(json, 'isOverBudget'),
      accessibilityText: _readString(json, 'accessibilityText'),
    );
  }
}

class WidgetBudgetSnapshot {
  const WidgetBudgetSnapshot({
    required this.id,
    required this.title,
    required this.period,
    required this.hasLimit,
    required this.limitText,
    required this.noLimitAccessibilityText,
    required this.entries,
  });

  final String id;
  final String title;
  final BudgetPeriod period;
  final bool hasLimit;
  final String limitText;
  final String noLimitAccessibilityText;
  final List<BudgetPeriodSummary> entries;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'period': period.name,
      'hasLimit': hasLimit,
      'limitText': limitText,
      'noLimitAccessibilityText': noLimitAccessibilityText,
      'entries': entries.map((entry) => entry.toJson()).toList(),
    };
  }

  factory WidgetBudgetSnapshot.fromJson(Map<String, dynamic> json) {
    final periodName = _readString(json, 'period');
    final period = BudgetPeriod.values.firstWhere(
      (value) => value.name == periodName,
      orElse: () => throw FormatException('Unknown budget period: $periodName'),
    );
    final entriesJson = json['entries'];
    if (entriesJson is! List) {
      throw const FormatException('entries must be a list');
    }
    return WidgetBudgetSnapshot(
      id: _readString(json, 'id'),
      title: _readString(json, 'title'),
      period: period,
      hasLimit: _readBool(json, 'hasLimit'),
      limitText: _readString(json, 'limitText'),
      noLimitAccessibilityText: _readString(json, 'noLimitAccessibilityText'),
      entries: entriesJson
          .map(
            (entry) => BudgetPeriodSummary.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList(),
    );
  }
}

class WidgetSnapshotLabels {
  const WidgetSnapshotLabels({
    required this.refreshNeeded,
    required this.notConfigured,
    required this.unavailable,
    required this.noLimit,
    required this.overBudget,
    required this.spent,
    required this.limit,
    required this.placeholder,
    required this.addExpenseA11y,
  });

  final String refreshNeeded;
  final String notConfigured;
  final String unavailable;
  final String noLimit;
  final String overBudget;
  final String spent;
  final String limit;
  final String placeholder;
  final String addExpenseA11y;

  Map<String, dynamic> toJson() {
    return {
      'refreshNeeded': refreshNeeded,
      'notConfigured': notConfigured,
      'unavailable': unavailable,
      'noLimit': noLimit,
      'overBudget': overBudget,
      'spent': spent,
      'limit': limit,
      'placeholder': placeholder,
      'addExpenseA11y': addExpenseA11y,
    };
  }

  factory WidgetSnapshotLabels.fromJson(Map<String, dynamic> json) {
    return WidgetSnapshotLabels(
      refreshNeeded: _readString(json, 'refreshNeeded'),
      notConfigured: _readString(json, 'notConfigured'),
      unavailable: _readString(json, 'unavailable'),
      noLimit: _readString(json, 'noLimit'),
      overBudget: _readString(json, 'overBudget'),
      spent: _readString(json, 'spent'),
      limit: _readString(json, 'limit'),
      placeholder: _readString(json, 'placeholder'),
      addExpenseA11y: json['addExpenseA11y'] is String
          ? json['addExpenseA11y'] as String
          : 'Add expense',
    );
  }
}

class WidgetSnapshot {
  const WidgetSnapshot({
    this.schemaVersion = currentSchemaVersion,
    required this.generatedAtUtc,
    required this.locale,
    required this.currency,
    required this.themeMode,
    required this.light,
    required this.dark,
    required this.labels,
    required this.balanceMonths,
    required this.budgets,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime generatedAtUtc;
  final String locale;
  final String currency;
  final String themeMode;
  final WidgetPalette light;
  final WidgetPalette dark;
  final WidgetSnapshotLabels labels;
  final List<BalancePeriodSummary> balanceMonths;
  final List<WidgetBudgetSnapshot> budgets;

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'generatedAtUtc': generatedAtUtc.toUtc().toIso8601String(),
      'locale': locale,
      'currency': currency,
      'themeMode': themeMode,
      'colors': {'light': light.toJson(), 'dark': dark.toJson()},
      'labels': labels.toJson(),
      'balance': {
        'months': balanceMonths.map((entry) => entry.toJson()).toList(),
      },
      'budgets': budgets.map((budget) => budget.toJson()).toList(),
    };
  }

  String encode() => jsonEncode(toJson());

  factory WidgetSnapshot.fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version is! int || version != currentSchemaVersion) {
      throw FormatException('Unsupported widget snapshot version: $version');
    }
    final colors = json['colors'];
    if (colors is! Map) {
      throw const FormatException('colors must be an object');
    }
    final lightJson = colors['light'];
    final darkJson = colors['dark'];
    if (lightJson is! Map || darkJson is! Map) {
      throw const FormatException('colors.light and colors.dark are required');
    }
    final labelsJson = json['labels'];
    if (labelsJson is! Map) {
      throw const FormatException('labels must be an object');
    }
    final balanceJson = json['balance'];
    if (balanceJson is! Map) {
      throw const FormatException('balance must be an object');
    }
    final monthsJson = balanceJson['months'];
    if (monthsJson is! List) {
      throw const FormatException('balance.months must be a list');
    }
    final budgetsJson = json['budgets'];
    if (budgetsJson is! List) {
      throw const FormatException('budgets must be a list');
    }
    return WidgetSnapshot(
      schemaVersion: version,
      generatedAtUtc: DateTime.parse(_readString(json, 'generatedAtUtc'))
          .toUtc(),
      locale: _readString(json, 'locale'),
      currency: _readString(json, 'currency'),
      themeMode: _readString(json, 'themeMode'),
      light: WidgetPalette.fromJson(Map<String, dynamic>.from(lightJson)),
      dark: WidgetPalette.fromJson(Map<String, dynamic>.from(darkJson)),
      labels: WidgetSnapshotLabels.fromJson(
        Map<String, dynamic>.from(labelsJson),
      ),
      balanceMonths: monthsJson
          .map(
            (entry) => BalancePeriodSummary.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList(),
      budgets: budgetsJson
          .map(
            (entry) => WidgetBudgetSnapshot.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList(),
    );
  }

  static WidgetSnapshot? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return WidgetSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } on Object {
      return null;
    }
  }

  BalancePeriodSummary? balanceForMonth(DateTime month) {
    final key = monthKey(month);
    for (final entry in balanceMonths) {
      if (entry.key == key) {
        return entry;
      }
    }
    return null;
  }

  WidgetBudgetSnapshot? budgetById(String id) {
    for (final budget in budgets) {
      if (budget.id == id) {
        return budget;
      }
    }
    return null;
  }

  static String monthKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  static String yearKey(DateTime date) => date.year.toString().padLeft(4, '0');
}

class InstalledWidgetInfo {
  const InstalledWidgetInfo({this.widgetId, this.androidClassName, this.label});

  final int? widgetId;
  final String? androidClassName;
  final String? label;

  bool get isBudgetWidget =>
      androidClassName?.endsWith('BudgetWidgetProvider') ?? false;

  bool get isBalanceWidget =>
      androidClassName?.endsWith('BalanceWidgetProvider') ?? false;
}

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected string for "$key"');
  }
  return value;
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected integer for "$key"');
  }
  return value;
}

int _readIntOrDefault(Map<String, dynamic> json, String key, int fallback) {
  final value = json[key];
  return value is int ? value : fallback;
}

double _readDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num) {
    throw FormatException('Expected number for "$key"');
  }
  return value.toDouble();
}

bool _readBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Expected boolean for "$key"');
  }
  return value;
}
