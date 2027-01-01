/// One amount slot on the savings chart.
/// Always identified by [id] (never by value), since custom plans can repeat values.
class SavingsTile {
  const SavingsTile({required this.id, required this.valuePaise});

  final String id;
  final int valuePaise;

  double get valueRupees => valuePaise / 100.0;

  Map<String, dynamic> toJson() => {'id': id, 'valuePaise': valuePaise};

  factory SavingsTile.fromJson(Map<String, dynamic> json) {
    return SavingsTile(
      id: json['id'] as String,
      valuePaise: json['valuePaise'] as int,
    );
  }
}
