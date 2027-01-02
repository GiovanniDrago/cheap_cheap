import 'package:cheapcheap/domain/recurrence_calculator.dart';
import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

Expense _expense({
  required String id,
  required DateTime date,
  Recurrence? recurrence,
  double amount = 100,
  bool isIncome = false,
  DateTime? refundDate,
}) {
  return Expense(
    id: id,
    date: date,
    name: id,
    amount: amount,
    isIncome: isIncome,
    iconId: 'wallet',
    recurrence: recurrence,
    refundDate: refundDate,
  );
}

void main() {
  group('RecurrenceCalculator previews', () {
    test('shows monthly preview in next month on configured day', () {
      final expenses = [
        _expense(
          id: 'rent',
          date: DateTime(2027, 1, 15),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 15),
        ),
      ];

      final previews = RecurrenceCalculator.previewOccurrencesForMonth(
        expenses,
        DateTime(2027, 2, 1),
        now: DateTime(2027, 1, 2),
      );

      expect(previews, hasLength(1));
      expect(previews.single.source.id, 'rent');
      expect(previews.single.date, DateTime(2027, 2, 15));
    });

    test('shows daily preview for each eligible day in future month', () {
      final expenses = [
        _expense(
          id: 'coffee',
          date: DateTime(2027, 1, 10),
          recurrence: Recurrence(type: RecurrenceType.daily),
        ),
      ];

      final previews = RecurrenceCalculator.previewOccurrencesForMonth(
        expenses,
        DateTime(2027, 2, 1),
        now: DateTime(2027, 1, 2),
      );

      expect(previews, hasLength(28));
      expect(previews.first.date, DateTime(2027, 2, 28));
      expect(previews.last.date, DateTime(2027, 2, 1));
    });

    test('shows yearly preview only in matching month and day', () {
      final expenses = [
        _expense(
          id: 'insurance',
          date: DateTime(2026, 3, 10),
          recurrence: Recurrence(
            type: RecurrenceType.yearly,
            monthOfYear: 3,
            dayOfMonth: 10,
          ),
        ),
      ];

      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 3, 1),
          now: DateTime(2027, 1, 2),
        ).single.date,
        DateTime(2027, 3, 10),
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 4, 1),
          now: DateTime(2027, 1, 2),
        ),
        isEmpty,
      );
    });

    test('clamps day 31 to month length and returns to 31 later', () {
      final expenses = [
        _expense(
          id: 'bill',
          date: DateTime(2027, 1, 31),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 31),
        ),
      ];
      final now = DateTime(2027, 1, 2);

      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 2, 1),
          now: now,
        ).single.date,
        DateTime(2027, 2, 28),
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 3, 1),
          now: now,
        ).single.date,
        DateTime(2027, 3, 31),
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 4, 1),
          now: now,
        ).single.date,
        DateTime(2027, 4, 30),
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2028, 2, 1),
          now: now,
        ).single.date,
        DateTime(2028, 2, 29),
      );
    });

    test('clamps yearly February 29 to February 28 in non-leap years', () {
      final expenses = [
        _expense(
          id: 'leap',
          date: DateTime(2024, 2, 29),
          recurrence: Recurrence(
            type: RecurrenceType.yearly,
            monthOfYear: 2,
            dayOfMonth: 29,
          ),
        ),
      ];

      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2025, 2, 1),
          now: DateTime(2025, 1, 1),
        ).single.date,
        DateTime(2025, 2, 28),
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2028, 2, 1),
          now: DateTime(2028, 1, 1),
        ).single.date,
        DateTime(2028, 2, 29),
      );
    });

    test(
      'does not emit source date or preview before configured day if before source',
      () {
        final expenses = [
          _expense(
            id: 'rent',
            date: DateTime(2027, 1, 20),
            recurrence: Recurrence(
              type: RecurrenceType.monthly,
              dayOfMonth: 10,
            ),
          ),
        ];
        final now = DateTime(2027, 1, 2);

        final sameMonth = RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 1, 1),
          now: now,
        );
        expect(sameMonth, isEmpty);

        final nextMonth = RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 2, 1),
          now: now,
        );
        expect(nextMonth.single.date, DateTime(2027, 2, 10));
      },
    );

    test('filters current month past dates and past months', () {
      final expenses = [
        _expense(
          id: 'daily',
          date: DateTime(2026, 12, 1),
          recurrence: Recurrence(type: RecurrenceType.daily),
        ),
      ];
      final now = DateTime(2027, 1, 15);

      final current = RecurrenceCalculator.previewOccurrencesForMonth(
        expenses,
        DateTime(2027, 1, 1),
        now: now,
      );
      expect(current, hasLength(17));
      expect(current.last.date, DateTime(2027, 1, 15));
      expect(current.first.date, DateTime(2027, 1, 31));

      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2026, 12, 1),
          now: now,
        ),
        isEmpty,
      );
      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 2, 1),
          now: DateTime(2027, 3, 20),
        ),
        isEmpty,
      );
    });

    test('excludes inactive recurrences and none type', () {
      final expenses = [
        _expense(
          id: 'disabled',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(
            type: RecurrenceType.monthly,
            dayOfMonth: 5,
            isActive: false,
          ),
        ),
        _expense(
          id: 'none',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(type: RecurrenceType.none),
        ),
      ];

      expect(
        RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 2, 1),
          now: DateTime(2027, 1, 2),
        ),
        isEmpty,
      );
    });

    test(
      'keeps previews for refunded source and supports recurring income',
      () {
        final expenses = [
          _expense(
            id: 'refunded',
            date: DateTime(2027, 1, 1),
            refundDate: DateTime(2027, 1, 2),
            recurrence: Recurrence(
              type: RecurrenceType.monthly,
              dayOfMonth: 10,
            ),
          ),
          _expense(
            id: 'salary',
            date: DateTime(2027, 1, 1),
            amount: 2000,
            isIncome: true,
            recurrence: Recurrence(
              type: RecurrenceType.monthly,
              dayOfMonth: 27,
            ),
          ),
        ];

        final previews = RecurrenceCalculator.previewOccurrencesForMonth(
          expenses,
          DateTime(2027, 2, 1),
          now: DateTime(2027, 1, 2),
        );

        expect(previews, hasLength(2));
        expect(
          previews.map((p) => p.source.id),
          containsAll(['refunded', 'salary']),
        );
        expect(previews.any((p) => p.source.isIncome), isTrue);
      },
    );

    test(
      'returns no previews for deleted sources and deduplicates entries',
      () {
        expect(
          RecurrenceCalculator.previewOccurrencesForMonth(
            const [],
            DateTime(2027, 2, 1),
            now: DateTime(2027, 1, 2),
          ),
          isEmpty,
        );

        final duplicate = _expense(
          id: 'dup',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 10),
        );
        final previews = RecurrenceCalculator.previewOccurrencesForMonth(
          [duplicate, duplicate],
          DateTime(2027, 2, 1),
          now: DateTime(2027, 1, 2),
        );
        expect(previews, hasLength(1));
      },
    );

    test('orders deterministically by date descending then source id', () {
      final expenses = [
        _expense(
          id: 'b',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 10),
        ),
        _expense(
          id: 'a',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 10),
        ),
        _expense(
          id: 'c',
          date: DateTime(2027, 1, 1),
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 20),
        ),
      ];

      final previews = RecurrenceCalculator.previewOccurrencesForMonth(
        expenses,
        DateTime(2027, 2, 1),
        now: DateTime(2027, 1, 2),
      );

      expect(previews.map((p) => p.source.id), ['c', 'a', 'b']);
      expect(previews.first.date, DateTime(2027, 2, 20));
    });

    test('computes signed preview total for expenses and income', () {
      final expenses = [
        _expense(
          id: 'expense',
          date: DateTime(2027, 1, 1),
          amount: 100,
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 10),
        ),
        _expense(
          id: 'income',
          date: DateTime(2027, 1, 1),
          amount: 250,
          isIncome: true,
          recurrence: Recurrence(type: RecurrenceType.monthly, dayOfMonth: 10),
        ),
      ];
      final previews = RecurrenceCalculator.previewOccurrencesForMonth(
        expenses,
        DateTime(2027, 2, 1),
        now: DateTime(2027, 1, 2),
      );

      expect(RecurrenceCalculator.signedPreviewTotal(previews), 150);
      expect(RecurrenceCalculator.signedPreviewTotal(const []), 0);
    });
  });
}
