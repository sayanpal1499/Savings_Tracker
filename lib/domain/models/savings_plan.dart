/// Supported plan styles: classic 365 presets + custom plans.
enum PlanStyle {
  ascending('1 to 365 (Ascending)', 'Save ₹1 on Day 1 up to ₹365 on Day 365'),
  descending('365 to 1 (Descending)', 'Start big with ₹365 and taper down to ₹1'),
  fixed('Fixed Daily', 'Save the exact same amount every single day'),
  equal('Equal', 'Divide your goal evenly across all days'),
  rising('Rising', 'Start small and gradually increase each day'),
  falling('Falling', 'Start higher and gradually decrease each day');

  const PlanStyle(this.label, this.description);

  final String label;
  final String description;
}

/// Configuration and metadata for a single active savings plan.
/// All money amounts are stored in integer paise (₹1 = 100 paise).
class SavingsPlan {
  const SavingsPlan({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.goalPaise,
    required this.style,
    this.multiplier = 1.0,
    this.fixedDailyPaise = 10000,
  });

  factory SavingsPlan.classic2027() => SavingsPlan(
    id: 'classic_2027',
    name: '365-Day Challenge (2027)',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 12, 31),
    goalPaise: 6679500, // ₹66,795
    style: PlanStyle.ascending,
    multiplier: 1.0,
    fixedDailyPaise: 10000,
  );

  final String id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int goalPaise;
  final PlanStyle style;
  final double multiplier;
  final int fixedDailyPaise;

  /// Total number of calendar days N in this plan (inclusive).
  int get totalDays {
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    final e = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = e.difference(s).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  bool containsDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    final e = DateTime(endDate.year, endDate.month, endDate.day);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  SavingsPlan copyWith({
    String? id,
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    int? goalPaise,
    PlanStyle? style,
    double? multiplier,
    int? fixedDailyPaise,
  }) {
    return SavingsPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      goalPaise: goalPaise ?? this.goalPaise,
      style: style ?? this.style,
      multiplier: multiplier ?? this.multiplier,
      fixedDailyPaise: fixedDailyPaise ?? this.fixedDailyPaise,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'goalPaise': goalPaise,
    'style': style.name,
    'multiplier': multiplier,
    'fixedDailyPaise': fixedDailyPaise,
  };

  factory SavingsPlan.fromJson(Map<String, dynamic> json) {
    final styleName = json['style'] as String? ?? PlanStyle.ascending.name;
    final style = PlanStyle.values.firstWhere(
      (s) => s.name == styleName,
      orElse: () => PlanStyle.ascending,
    );
    return SavingsPlan(
      id: json['id'] as String? ?? 'classic_2027',
      name: json['name'] as String? ?? '365-Day Challenge',
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      goalPaise: json['goalPaise'] as int? ?? 6679500,
      style: style,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1.0,
      fixedDailyPaise: json['fixedDailyPaise'] as int? ?? 10000,
    );
  }
}
