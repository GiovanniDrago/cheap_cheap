import 'package:cheapcheap/models/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults isActive to true', () {
    final recurrence = Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15);

    expect(recurrence.isActive, isTrue);
  });

  test('fromJson defaults missing active field to true for legacy data', () {
    final recurrence = Recurrence.fromJson(<String, dynamic>{
      'type': 'monthly',
      'dayOfMonth': 15,
      'monthOfYear': null,
      'reminderEnabled': false,
      'reminderDaysBefore': 1,
      'reminderMessage': '',
    });

    expect(recurrence.isActive, isTrue);
  });

  test('fromJson defaults explicit null active field to true', () {
    final recurrence = Recurrence.fromJson(<String, dynamic>{
      'type': 'daily',
      'active': null,
    });

    expect(recurrence.isActive, isTrue);
  });

  test('toJson includes active and round-trips false', () {
    final recurrence = Recurrence(
      type: RecurrenceType.yearly,
      dayOfMonth: 31,
      monthOfYear: 12,
      isActive: false,
    );

    final json = recurrence.toJson();
    expect(json['active'], isFalse);

    final restored = Recurrence.fromJson(json);
    expect(restored.type, RecurrenceType.yearly);
    expect(restored.dayOfMonth, 31);
    expect(restored.monthOfYear, 12);
    expect(restored.isActive, isFalse);
  });

  test('copyWith can change active state and clear nullable fields', () {
    final recurrence = Recurrence(
      type: RecurrenceType.monthly,
      dayOfMonth: 15,
      monthOfYear: 6,
    );

    final updated = recurrence.copyWith(
      type: RecurrenceType.daily,
      dayOfMonth: null,
      monthOfYear: null,
      isActive: false,
    );

    expect(updated.type, RecurrenceType.daily);
    expect(updated.dayOfMonth, isNull);
    expect(updated.monthOfYear, isNull);
    expect(updated.isActive, isFalse);
  });
}
