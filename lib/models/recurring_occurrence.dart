import 'package:cheapcheap/models/expense.dart';

/// A computed, non-persisted preview of a future recurring transaction.
class RecurringOccurrence {
  const RecurringOccurrence({required this.source, required this.date});

  final Expense source;
  final DateTime date;
}
