/// Represents a single day in the 365-day savings challenge.
class SavingsDay {
  const SavingsDay({
    required this.dayNumber,
    required this.date,
    required this.targetAmount,
    this.savedAmount = 0,
    this.isSaved = false,
    this.note = '',
  });

  final int dayNumber;
  final DateTime date;
  final double targetAmount;
  final double savedAmount;
  final bool isSaved;
  final String note;

  /// Whether the user has met or exceeded the day's target.
  bool get isTargetMet => isSaved && savedAmount >= targetAmount;

  /// Returns true if this record's calendar date matches [referenceDate].
  bool isToday(DateTime referenceDate) {
    return date.year == referenceDate.year &&
        date.month == referenceDate.month &&
        date.day == referenceDate.day;
  }

  /// Returns true if this record's calendar date is strictly before [referenceDate].
  bool isPastDay(DateTime referenceDate) {
    final dayOnly = DateTime(date.year, date.month, date.day);
    final refOnly = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    return dayOnly.isBefore(refOnly);
  }

  /// Returns true if this record's calendar date is strictly after [referenceDate].
  bool isFutureDay(DateTime referenceDate) {
    final dayOnly = DateTime(date.year, date.month, date.day);
    final refOnly = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    return dayOnly.isAfter(refOnly);
  }

  SavingsDay copyWith({
    int? dayNumber,
    DateTime? date,
    double? targetAmount,
    double? savedAmount,
    bool? isSaved,
    String? note,
  }) {
    return SavingsDay(
      dayNumber: dayNumber ?? this.dayNumber,
      date: date ?? this.date,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      isSaved: isSaved ?? this.isSaved,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
    'dayNumber': dayNumber,
    'date': date.toIso8601String(),
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'isSaved': isSaved,
    'note': note,
  };

  factory SavingsDay.fromJson(Map<String, dynamic> json) {
    return SavingsDay(
      dayNumber: json['dayNumber'] as int,
      date: DateTime.parse(json['date'] as String),
      targetAmount: (json['targetAmount'] as num).toDouble(),
      savedAmount: (json['savedAmount'] as num?)?.toDouble() ?? 0,
      isSaved: json['isSaved'] as bool? ?? false,
      note: json['note'] as String? ?? '',
    );
  }
}
