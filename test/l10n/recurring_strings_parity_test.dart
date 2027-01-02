import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readArb(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  return Map<String, dynamic>.from(decoded as Map);
}

void main() {
  final en = _readArb('lib/l10n/app_en.arb');
  final it = _readArb('lib/l10n/app_it.arb');

  const keys = [
    'recurrencePreview',
    'recurrencePreviewA11y',
    'recurrenceDisableFuturePayments',
  ];

  test('new recurring preview keys exist in English and Italian', () {
    for (final key in keys) {
      expect(en[key], isA<String>(), reason: 'Missing English value for $key');
      expect(
        (en[key] as String).isNotEmpty,
        isTrue,
        reason: 'Empty English value for $key',
      );
      expect(it[key], isA<String>(), reason: 'Missing Italian value for $key');
      expect(
        (it[key] as String).isNotEmpty,
        isTrue,
        reason: 'Empty Italian value for $key',
      );
    }
  });
}
