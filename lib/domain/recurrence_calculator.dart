import 'package:cheapcheap/models/expense.dart';
import 'package:cheapcheap/models/recurrence.dart';
import 'package:cheapcheap/models/recurring_occurrence.dart';
import 'package:cheapcheap/utils/date_utils.dart';

/// Computes display-only recurring transaction previews for a month.
final class RecurrenceCalculator {
  RecurrenceCalculator._();

  static double signedPreviewTotal(Iterable<RecurringOccurrence> occurrences) {
    var total = 0.0;
    for (final occurrence in occurrences) {
      total += occurrence.source.amount * (occurrence.source.isIncome ? 1 : -1);
    }
    return total;
  }

  static List<RecurringOccurrence> previewOccurrencesForMonth(
    List<Expense> expenses,
    DateTime month, {
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final result = <RecurringOccurrence>[];
    final seen = <String>{};

    for (final expense in expenses) {
      final recurrence = expense.recurrence;
      if (recurrence == null ||
          recurrence.type == RecurrenceType.none ||
          !recurrence.isActive) {
        continue;
      }

      final sourceDate = dateOnly(expense.date);
      switch (recurrence.type) {
        case RecurrenceType.none:
          continue;
        case RecurrenceType.daily:
          for (var day = 1; day <= daysInMonth; day++) {
            final candidate = DateTime(month.year, month.month, day);
            _addIfEligible(
              expense: expense,
              candidate: candidate,
              sourceDate: sourceDate,
              today: today,
              seen: seen,
              result: result,
            );
          }
        case RecurrenceType.monthly:
          final configuredDay = recurrence.dayOfMonth ?? sourceDate.day;
          final day = configuredDay.clamp(1, daysInMonth).toInt();
          final candidate = DateTime(month.year, month.month, day);
          _addIfEligible(
            expense: expense,
            candidate: candidate,
            sourceDate: sourceDate,
            today: today,
            seen: seen,
            result: result,
          );
        case RecurrenceType.yearly:
          final configuredMonth = recurrence.monthOfYear ?? sourceDate.month;
          if (configuredMonth < 1 ||
              configuredMonth > 12 ||
              configuredMonth != month.month) {
            continue;
          }
          final configuredDay = recurrence.dayOfMonth ?? sourceDate.day;
          final day = configuredDay.clamp(1, daysInMonth).toInt();
          final candidate = DateTime(month.year, month.month, day);
          _addIfEligible(
            expense: expense,
            candidate: candidate,
            sourceDate: sourceDate,
            today: today,
            seen: seen,
            result: result,
          );
      }
    }

    result.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return a.source.id.compareTo(b.source.id);
    });
    return result;
  }

  static void _addIfEligible({
    required Expense expense,
    required DateTime candidate,
    required DateTime sourceDate,
    required DateTime today,
    required Set<String> seen,
    required List<RecurringOccurrence> result,
  }) {
    final date = DateTime(candidate.year, candidate.month, candidate.day);
    if (!date.isAfter(sourceDate) || date.isBefore(today)) {
      return;
    }
    final key =
        '${expense.id}|${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    if (!seen.add(key)) return;
    result.add(RecurringOccurrence(source: expense, date: date));
  }
}
