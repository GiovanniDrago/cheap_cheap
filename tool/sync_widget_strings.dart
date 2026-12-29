import 'dart:convert';
import 'dart:io';

/// Generates Android string resources for widget chooser metadata from ARB.
///
/// Usage: dart run tool/sync_widget_strings.dart
Future<void> main() async {
  const mappings = <String, String>{
    'widget_month_balance_label': 'widgetMonthBalanceName',
    'widget_month_balance_quick_add_label': 'widgetMonthBalanceQuickAddName',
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
    'widget_preview_sample_budget_percent': 'widgetPreviewSampleBudgetPercent',
  };

  final en = await _readArb('lib/l10n/app_en.arb');
  final it = await _readArb('lib/l10n/app_it.arb');

  await _writeResourceFile(
    path: 'android/app/src/main/res/values/strings.xml',
    entries: mappings,
    arb: en,
    commentLanguage: 'English',
  );
  await _writeResourceFile(
    path: 'android/app/src/main/res/values-it/strings.xml',
    entries: mappings,
    arb: it,
    commentLanguage: 'Italian',
  );
}

Future<Map<String, dynamic>> _readArb(String path) async {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('Missing ARB file: $path');
  }
  final decoded = jsonDecode(await file.readAsString());
  if (decoded is! Map<String, dynamic>) {
    throw StateError('Invalid ARB object in $path');
  }
  return decoded;
}

Future<void> _writeResourceFile({
  required String path,
  required Map<String, String> entries,
  required Map<String, dynamic> arb,
  required String commentLanguage,
}) async {
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="utf-8"?>')
    ..writeln(
      '<!-- Generated from lib/l10n/app_*.arb by tool/sync_widget_strings.dart '
      '($commentLanguage). Do not edit manually. -->',
    )
    ..writeln('<resources>');
  for (final entry in entries.entries) {
    final value = arb[entry.value];
    if (value is! String || value.isEmpty) {
      throw StateError('Missing or empty ARB key: ${entry.value}');
    }
    buffer.writeln(
      '    <string name="${entry.key}">${_escapeAndroidString(value)}</string>',
    );
  }
  buffer.writeln('</resources>');

  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsString(buffer.toString());
  stdout.writeln('Wrote $path');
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
