/// Represents an amount taken/withdrawn from accumulated savings.
class SavingsWithdrawal {
  const SavingsWithdrawal({
    required this.id,
    required this.amountPaise,
    required this.reason,
    required this.category,
    required this.date,
    this.fromExtraPaise = 0,
  });

  final String id;
  final int amountPaise;
  final String reason;
  final String category;
  final DateTime date;

  /// Portion of this withdrawal taken from additional savings (`extra`).
  final int fromExtraPaise;

  double get amount => amountPaise / 100.0;
  double get fromExtra => fromExtraPaise / 100.0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountPaise': amountPaise,
    'amount': amount,
    'reason': reason,
    'category': category,
    'date': date.toIso8601String(),
    'fromExtraPaise': fromExtraPaise,
  };

  factory SavingsWithdrawal.fromJson(Map<String, dynamic> json) {
    final paise = json['amountPaise'] as int? ??
        (((json['amount'] as num?)?.toDouble() ?? 0) * 100).round();
    return SavingsWithdrawal(
      id: json['id'] as String,
      amountPaise: paise,
      reason: json['reason'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      date: DateTime.parse(json['date'] as String),
      fromExtraPaise: json['fromExtraPaise'] as int? ?? 0,
    );
  }
}
