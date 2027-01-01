/// Real money saved by the user on a specific date.
class SavingsDeposit {
  const SavingsDeposit({
    required this.id,
    required this.date,
    required this.amountPaise,
    this.note = '',
  });

  final String id;
  final DateTime date;
  final int amountPaise;
  final String note;

  double get amountRupees => amountPaise / 100.0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'amountPaise': amountPaise,
    'note': note,
  };

  factory SavingsDeposit.fromJson(Map<String, dynamic> json) {
    return SavingsDeposit(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      amountPaise: json['amountPaise'] as int,
      note: json['note'] as String? ?? '',
    );
  }
}
