import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readArb(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  return Map<String, dynamic>.from(decoded as Map);
}

Map<String, String> _readAndroidStrings(String path) {
  final content = File(path).readAsStringSync();
  final pattern = RegExp(r'<string name="([^"]+)">(.*?)</string>');
  return {
    for (final match in pattern.allMatches(content))
      match.group(1)!: match.group(2)!,
  };
}

String _escapeAndroidString(String value) {
  return value
      .replaceAll('\\', r'\\')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', r'\"')
      .replaceAll("'", r"\'");
}

void main() {
  final en = _readArb('lib/l10n/app_en.arb');
  final it = _readArb('lib/l10n/app_it.arb');

  test('all widget ARB keys exist in both English and Italian', () {
    final widgetKeys = en.keys
        .where((key) => !key.startsWith('@') && key.startsWith('widget'))
        .toList();
    expect(widgetKeys, isNotEmpty);
    for (final key in widgetKeys) {
      expect(en[key], isA<String>(), reason: 'Missing English value for $key');
      expect(
        (en[key] as String).isNotEmpty,
        isTrue,
        reason: 'Empty $key in en',
      );
      expect(it[key], isA<String>(), reason: 'Missing Italian value for $key');
      expect(
        (it[key] as String).isNotEmpty,
        isTrue,
        reason: 'Empty $key in it',
      );
    }
  });

  test('Android widget chooser strings match ARB values for both locales', () {
    const mappings = <String, String>{
      'widget_month_balance_label': 'widgetMonthBalanceName',
      'widget_month_balance_quick_add_label':
          'widgetMonthBalanceQuickAddName',
      'widget_quick_add_label': 'widgetQuickAddName',
      'widget_budget_label': 'widgetBudgetName',
      'widget_month_balance_description': 'widgetMonthBalanceDescription',
      'widget_month_balance_quick_add_description':
          'widgetMonthBalanceQuickAddDescription',
      'widget_quick_add_description': 'widgetQuickAddDescription',
      'widget_budget_description': 'widgetBudgetDescription',
      'widget_add_expense_a11y': 'widgetAddExpenseA11y',
      'widget_preview_sample_month': 'widgetPreviewSampleMonth',
      'widget_preview_sample_positive_amount':
          'widgetPreviewSamplePositiveAmount',
      'widget_preview_sample_budget_title': 'widgetPreviewSampleBudgetTitle',
      'widget_preview_sample_budget_spent': 'widgetPreviewSampleBudgetSpent',
      'widget_preview_sample_budget_limit': 'widgetPreviewSampleBudgetLimit',
      'widget_preview_sample_budget_percent':
          'widgetPreviewSampleBudgetPercent',
    };
    final androidEn = _readAndroidStrings(
      'android/app/src/main/res/values/strings.xml',
    );
    final androidIt = _readAndroidStrings(
      'android/app/src/main/res/values-it/strings.xml',
    );
    for (final entry in mappings.entries) {
      expect(
        androidEn[entry.key],
        _escapeAndroidString(en[entry.value] as String),
        reason: 'English Android resource mismatch for ${entry.key}',
      );
      expect(
        androidIt[entry.key],
        _escapeAndroidString(it[entry.value] as String),
        reason: 'Italian Android resource mismatch for ${entry.key}',
      );
    }
  });
}
