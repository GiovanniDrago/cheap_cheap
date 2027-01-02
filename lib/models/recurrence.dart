enum RecurrenceType { none, daily, monthly, yearly }

const Object _unsetRecurrenceValue = Object();

class Recurrence {
  Recurrence({
    required this.type,
    this.dayOfMonth,
    this.monthOfYear,
    this.reminderEnabled = false,
    this.reminderDaysBefore = 1,
    this.reminderMessage = '',
    this.isActive = true,
  });

  final RecurrenceType type;
  final int? dayOfMonth;
  final int? monthOfYear;
  final bool reminderEnabled;
  final int reminderDaysBefore;
  final String reminderMessage;
  final bool isActive;

  Recurrence copyWith({
    RecurrenceType? type,
    Object? dayOfMonth = _unsetRecurrenceValue,
    Object? monthOfYear = _unsetRecurrenceValue,
    bool? reminderEnabled,
    int? reminderDaysBefore,
    String? reminderMessage,
    bool? isActive,
  }) {
    return Recurrence(
      type: type ?? this.type,
      dayOfMonth: identical(dayOfMonth, _unsetRecurrenceValue)
          ? this.dayOfMonth
          : dayOfMonth as int?,
      monthOfYear: identical(monthOfYear, _unsetRecurrenceValue)
          ? this.monthOfYear
          : monthOfYear as int?,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      reminderMessage: reminderMessage ?? this.reminderMessage,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'dayOfMonth': dayOfMonth,
      'monthOfYear': monthOfYear,
      'reminderEnabled': reminderEnabled,
      'reminderDaysBefore': reminderDaysBefore,
      'reminderMessage': reminderMessage,
      'active': isActive,
    };
  }

  factory Recurrence.fromJson(Map<String, dynamic> json) {
    return Recurrence(
      type: RecurrenceType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => RecurrenceType.none,
      ),
      dayOfMonth: json['dayOfMonth'] as int?,
      monthOfYear: json['monthOfYear'] as int?,
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      reminderDaysBefore: json['reminderDaysBefore'] as int? ?? 1,
      reminderMessage: json['reminderMessage'] as String? ?? '',
      isActive: json['active'] as bool? ?? true,
    );
  }
}
