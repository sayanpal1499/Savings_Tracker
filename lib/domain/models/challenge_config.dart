/// Supported savings challenge calculation modes.
enum ChallengeType {
  ascending('1 to 365 (Ascending)', 'Save ₹1 on Day 1 up to ₹365 on Day 365'),
  descending('365 to 1 (Descending)', 'Start big with ₹365 and taper down to ₹1'),
  fixed('Fixed Daily', 'Save the exact same amount every single day');

  const ChallengeType(this.label, this.description);

  final String label;
  final String description;
}

/// Configuration for generating the 365-day savings schedule.
class ChallengeConfig {
  const ChallengeConfig({
    this.type = ChallengeType.ascending,
    this.multiplier = 1.0,
    this.fixedDailyAmount = 100.0,
    required this.startDate,
  });

  factory ChallengeConfig.default2027() => ChallengeConfig(
    type: ChallengeType.ascending,
    multiplier: 1.0,
    fixedDailyAmount: 100.0,
    startDate: DateTime(2027, 1, 1),
  );

  final ChallengeType type;
  final double multiplier;
  final double fixedDailyAmount;
  final DateTime startDate;

  /// Computes the target amount for a given 1-based [dayNumber] (1..365).
  double targetForDay(int dayNumber) {
    switch (type) {
      case ChallengeType.ascending:
        return dayNumber * multiplier;
      case ChallengeType.descending:
        return (366 - dayNumber) * multiplier;
      case ChallengeType.fixed:
        return fixedDailyAmount;
    }
  }

  /// Total goal across all 365 days.
  double get totalGoal {
    var sum = 0.0;
    for (var day = 1; day <= 365; day++) {
      sum += targetForDay(day);
    }
    return sum;
  }

  ChallengeConfig copyWith({
    ChallengeType? type,
    double? multiplier,
    double? fixedDailyAmount,
    DateTime? startDate,
  }) {
    return ChallengeConfig(
      type: type ?? this.type,
      multiplier: multiplier ?? this.multiplier,
      fixedDailyAmount: fixedDailyAmount ?? this.fixedDailyAmount,
      startDate: startDate ?? this.startDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'multiplier': multiplier,
    'fixedDailyAmount': fixedDailyAmount,
    'startDate': startDate.toIso8601String(),
  };

  factory ChallengeConfig.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? ChallengeType.ascending.name;
    final type = ChallengeType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ChallengeType.ascending,
    );
    return ChallengeConfig(
      type: type,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1.0,
      fixedDailyAmount: (json['fixedDailyAmount'] as num?)?.toDouble() ?? 100.0,
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'] as String)
          : DateTime(2027, 1, 1),
    );
  }
}
