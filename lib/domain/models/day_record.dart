enum DayRecordStatus { paid, owed }

enum DayRecordSource { manual, split, auto }

/// Links one calendar date to at most one [SavingsTile].
class DayRecord {
  const DayRecord({
    required this.date,
    required this.tileId,
    required this.status,
    required this.source,
    this.owedPaise = 0,
  });

  final DateTime date;
  final String tileId;
  final DayRecordStatus status;
  final DayRecordSource source;
  final int owedPaise;

  DateTime get normalizedDate => DateTime(date.year, date.month, date.day);

  DayRecord copyWith({
    DateTime? date,
    String? tileId,
    DayRecordStatus? status,
    DayRecordSource? source,
    int? owedPaise,
  }) {
    return DayRecord(
      date: date ?? this.date,
      tileId: tileId ?? this.tileId,
      status: status ?? this.status,
      source: source ?? this.source,
      owedPaise: owedPaise ?? this.owedPaise,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': normalizedDate.toIso8601String(),
    'tileId': tileId,
    'status': status.name,
    'source': source.name,
    'owedPaise': owedPaise,
  };

  factory DayRecord.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? DayRecordStatus.paid.name;
    final sourceName = json['source'] as String? ?? DayRecordSource.manual.name;
    return DayRecord(
      date: DateTime.parse(json['date'] as String),
      tileId: json['tileId'] as String,
      status: DayRecordStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => DayRecordStatus.paid,
      ),
      source: DayRecordSource.values.firstWhere(
        (s) => s.name == sourceName,
        orElse: () => DayRecordSource.manual,
      ),
      owedPaise: json['owedPaise'] as int? ?? 0,
    );
  }
}
