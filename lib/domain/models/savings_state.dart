import 'day_record.dart';
import 'savings_deposit.dart';
import 'savings_plan.dart';
import 'savings_tile.dart';
import 'savings_withdrawal.dart';

/// Complete immutable snapshot of the active savings plan and its ledger.
class SavingsState {
  const SavingsState({
    required this.plan,
    required this.tiles,
    required this.records,
    required this.deposits,
    required this.withdrawals,
    this.lastProcessedDate,
  });

  final SavingsPlan plan;
  final List<SavingsTile> tiles;
  final List<DayRecord> records;
  final List<SavingsDeposit> deposits;
  final List<SavingsWithdrawal> withdrawals;
  final DateTime? lastProcessedDate;

  /// Lookup map from tile id to tile.
  Map<String, SavingsTile> get tileById => {
    for (final t in tiles) t.id: t,
  };

  /// Set of tile IDs already assigned to a date.
  Set<String> get usedTileIds => {
    for (final r in records) r.tileId,
  };

  /// Unused tiles in chart order.
  List<SavingsTile> get unusedTiles {
    final used = usedTileIds;
    return tiles.where((t) => !used.contains(t.id)).toList();
  }

  /// Sum of all tile values (base plan goal).
  int get baseGoalPaise => tiles.fold<int>(0, (sum, t) => sum + t.valuePaise);

  /// Sum of all real deposits made by the user.
  int get totalDepositsPaise =>
      deposits.fold<int>(0, (sum, d) => sum + d.amountPaise);

  /// Sum of all withdrawals.
  int get totalWithdrawalsPaise =>
      withdrawals.fold<int>(0, (sum, w) => sum + w.amountPaise);

  /// Sum of withdrawal portions taken from extra savings.
  int get totalFromExtraPaise =>
      withdrawals.fold<int>(0, (sum, w) => sum + w.fromExtraPaise);

  /// Total money actually paid into tiles across all DayRecords.
  int get moneyPaidIntoTilesPaise {
    final map = tileById;
    var paid = 0;
    for (final r in records) {
      final tile = map[r.tileId];
      if (tile != null) {
        paid += (tile.valuePaise - r.owedPaise);
      }
    }
    return paid;
  }

  /// Rule 3: extra = deposits − money paid into tiles − sum of fromExtra.
  int get extraPaise =>
      totalDepositsPaise - moneyPaidIntoTilesPaise - totalFromExtraPaise;

  /// Sum of unpaid owed amounts across all owed DayRecords.
  int get totalOwedPaise =>
      records.fold<int>(0, (sum, r) => sum + r.owedPaise);

  /// Rule 4: balance = extra − total owed (can be negative).
  int get balancePaise => extraPaise - totalOwedPaise;

  /// Rule 5: totalGoal = sum of tile values + extra.
  int get totalGoalPaise => baseGoalPaise + extraPaise;

  /// Rule 6: totalSaved = deposits − withdrawals. Owed money is never counted.
  int get totalSavedPaise {
    final net = totalDepositsPaise - totalWithdrawalsPaise;
    return net > 0 ? net : 0;
  }

  DayRecord? recordForDate(DateTime date) {
    for (final r in records) {
      if (r.date.year == date.year &&
          r.date.month == date.month &&
          r.date.day == date.day) {
        return r;
      }
    }
    return null;
  }

  SavingsState copyWith({
    SavingsPlan? plan,
    List<SavingsTile>? tiles,
    List<DayRecord>? records,
    List<SavingsDeposit>? deposits,
    List<SavingsWithdrawal>? withdrawals,
    DateTime? lastProcessedDate,
  }) {
    return SavingsState(
      plan: plan ?? this.plan,
      tiles: tiles ?? this.tiles,
      records: records ?? this.records,
      deposits: deposits ?? this.deposits,
      withdrawals: withdrawals ?? this.withdrawals,
      lastProcessedDate: lastProcessedDate ?? this.lastProcessedDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'plan': plan.toJson(),
    'tiles': tiles.map((t) => t.toJson()).toList(),
    'records': records.map((r) => r.toJson()).toList(),
    'deposits': deposits.map((d) => d.toJson()).toList(),
    'withdrawals': withdrawals.map((w) => w.toJson()).toList(),
    'lastProcessedDate': lastProcessedDate?.toIso8601String(),
  };

  factory SavingsState.fromJson(Map<String, dynamic> json) {
    return SavingsState(
      plan: SavingsPlan.fromJson(json['plan'] as Map<String, dynamic>),
      tiles: (json['tiles'] as List<dynamic>)
          .map((e) => SavingsTile.fromJson(e as Map<String, dynamic>))
          .toList(),
      records: (json['records'] as List<dynamic>)
          .map((e) => DayRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      deposits: (json['deposits'] as List<dynamic>)
          .map((e) => SavingsDeposit.fromJson(e as Map<String, dynamic>))
          .toList(),
      withdrawals: (json['withdrawals'] as List<dynamic>)
          .map((e) => SavingsWithdrawal.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastProcessedDate: json['lastProcessedDate'] != null
          ? DateTime.parse(json['lastProcessedDate'] as String)
          : null,
    );
  }
}
