/// Represents an amount taken/withdrawn from accumulated savings.
class SavingsWithdrawal {
  const SavingsWithdrawal({
    required this.id,
    required this.amount,
    required this.reason,
    required this.category,
    required this.date,
  });

  final String id;
  final double amount;
  final String reason;
  final String category;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'reason': reason,
    'category': category,
    'date': date.toIso8601String(),
  };

  factory SavingsWithdrawal.fromJson(Map<String, dynamic> json) {
    return SavingsWithdrawal(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      reason: json['reason'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      date: DateTime.parse(json['date'] as String),
    );
  }
}
