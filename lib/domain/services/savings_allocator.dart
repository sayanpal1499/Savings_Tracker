import '../models/day_record.dart';
import '../models/savings_deposit.dart';
import '../models/savings_plan.dart';
import '../models/savings_state.dart';
import '../models/savings_tile.dart';

class ExactAllocation {
  const ExactAllocation({required this.tile, required this.date});

  final SavingsTile tile;
  final DateTime date;
}

class SplitAllocation {
  const SplitAllocation({
    required this.firstTile,
    required this.firstDate,
    required this.secondTile,
    required this.secondDate,
  });

  final SavingsTile firstTile;
  final DateTime firstDate;
  final SavingsTile secondTile;
  final DateTime secondDate;
}

class AdditionalAllocation {
  const AdditionalAllocation({
    required this.tile,
    required this.date,
    required this.extraPaise,
  });

  final SavingsTile tile;
  final DateTime date;
  final int extraPaise;
}

/// Result of planning how a deposit of [amountPaise] on [date] can be allocated.
class DepositPlan {
  const DepositPlan({
    required this.isValid,
    required this.amountPaise,
    required this.date,
    required this.isAddMore,
    required this.valueAlreadyUsed,
    this.errorReason,
    this.exactOption,
    this.splitOption,
    this.additionalOption,
    this.allowExtraOnly = false,
  });

  final bool isValid;
  final int amountPaise;
  final DateTime date;
  final bool isAddMore;
  final bool valueAlreadyUsed;
  final String? errorReason;
  final ExactAllocation? exactOption;
  final SplitAllocation? splitOption;
  final AdditionalAllocation? additionalOption;
  final bool allowExtraOnly;

  bool get isExactMatch => exactOption != null;
}

/// Result of running missed-day catch-up.
class CatchUpResult {
  const CatchUpResult({required this.state, required this.coveredRecords});

  final SavingsState state;
  final List<DayRecord> coveredRecords;

  bool get hadMissedDays => coveredRecords.isNotEmpty;
}

/// Pure Dart allocation engine (no Flutter/UI imports) implementing all
/// tile generation, deposit allocation, split/additional, catch-up, and payback rules.
class SavingsAllocator {
  const SavingsAllocator();

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Generates all N tiles for [plan] according to its [PlanStyle].
  List<SavingsTile> generateTilesForPlan(SavingsPlan plan) {
    final n = plan.totalDays;
    switch (plan.style) {
      case PlanStyle.ascending:
        return List<SavingsTile>.generate(n, (i) {
          final valuePaise = ((i + 1) * plan.multiplier * 100).round();
          return SavingsTile(id: 'tile_${i + 1}', valuePaise: valuePaise);
        });
      case PlanStyle.descending:
        return List<SavingsTile>.generate(n, (i) {
          final valuePaise = ((n - i) * plan.multiplier * 100).round();
          return SavingsTile(id: 'tile_${i + 1}', valuePaise: valuePaise);
        });
      case PlanStyle.fixed:
        return List<SavingsTile>.generate(n, (i) {
          return SavingsTile(
            id: 'tile_${i + 1}',
            valuePaise: plan.fixedDailyPaise,
          );
        });
      case PlanStyle.equal:
        final goalRupees = plan.goalPaise ~/ 100;
        final base = goalRupees ~/ n;
        final remainder = goalRupees % n;
        return List<SavingsTile>.generate(n, (i) {
          final rupees = i < remainder ? base + 1 : base;
          return SavingsTile(id: 'tile_${i + 1}', valuePaise: rupees * 100);
        });
      case PlanStyle.rising:
      case PlanStyle.falling:
        final goalRupees = plan.goalPaise ~/ 100;
        final valuesRupees = <int>[];
        var prevCum = 0;
        final denom = n * (n + 1);
        for (var i = 1; i <= n; i++) {
          final cum =
              i + (((goalRupees - n) * i * (i + 1)) / denom).round();
          valuesRupees.add(cum - prevCum);
          prevCum = cum;
        }
        valuesRupees.sort();
        if (plan.style == PlanStyle.falling) {
          final reversed = valuesRupees.reversed.toList();
          return List<SavingsTile>.generate(n, (i) {
            return SavingsTile(
              id: 'tile_${i + 1}',
              valuePaise: reversed[i] * 100,
            );
          });
        }
        return List<SavingsTile>.generate(n, (i) {
          return SavingsTile(
            id: 'tile_${i + 1}',
            valuePaise: valuesRupees[i] * 100,
          );
        });
    }
  }

  /// Plans all valid allocation choices for depositing [amountPaise] on [date].
  DepositPlan planDeposit({
    required SavingsState state,
    required DateTime date,
    required int amountPaise,
  }) {
    final normalized = _dateOnly(date);
    if (amountPaise <= 0) {
      return DepositPlan(
        isValid: false,
        amountPaise: amountPaise,
        date: normalized,
        isAddMore: false,
        valueAlreadyUsed: false,
        errorReason: 'Amount must be greater than ₹0.',
      );
    }
    if (!state.plan.containsDate(normalized)) {
      return DepositPlan(
        isValid: false,
        amountPaise: amountPaise,
        date: normalized,
        isAddMore: false,
        valueAlreadyUsed: false,
        errorReason: 'Date is outside the active savings plan.',
      );
    }

    final todayCovered = state.recordForDate(normalized) != null;
    final unused = state.unusedTiles;
    final valueOnChart = state.tiles.any((t) => t.valuePaise == amountPaise);

    // Determine target dates:
    // - If today is uncovered: firstDate = today, split secondDate = tomorrow.
    // - If today is already covered ("Add More Today"): next uncovered date(s).
    DateTime? firstDate;
    DateTime? secondDate;

    if (!todayCovered) {
      firstDate = normalized;
      final tomorrow = normalized.add(const Duration(days: 1));
      if (state.plan.containsDate(tomorrow) &&
          state.recordForDate(tomorrow) == null) {
        secondDate = tomorrow;
      }
    } else {
      final uncoveredDates = _nextUncoveredDates(
        state: state,
        afterDate: normalized,
        count: 2,
      );
      if (uncoveredDates.isNotEmpty) {
        firstDate = uncoveredDates[0];
      }
      if (uncoveredDates.length >= 2) {
        secondDate = uncoveredDates[1];
      }
    }

    // Rule 1: Exact unused tile match.
    ExactAllocation? exactOption;
    if (firstDate != null) {
      for (final t in unused) {
        if (t.valuePaise == amountPaise) {
          exactOption = ExactAllocation(tile: t, date: firstDate);
          break;
        }
      }
    }

    // Rule 2a: Split (two DIFFERENT unused tiles summing to amountPaise, smallest diff).
    SplitAllocation? splitOption;
    if (exactOption == null && firstDate != null && secondDate != null) {
      final pair = _findBestSplitPair(unused, amountPaise);
      if (pair != null) {
        splitOption = SplitAllocation(
          firstTile: pair.$1,
          firstDate: firstDate,
          secondTile: pair.$2,
          secondDate: secondDate,
        );
      }
    }

    // Rule 2b: Additional (largest unused tile <= amountPaise, remainder to extra).
    AdditionalAllocation? additionalOption;
    if (exactOption == null && firstDate != null) {
      SavingsTile? largest;
      for (final t in unused) {
        if (t.valuePaise <= amountPaise) {
          if (largest == null || t.valuePaise > largest.valuePaise) {
            largest = t;
          }
        }
      }
      if (largest != null) {
        additionalOption = AdditionalAllocation(
          tile: largest,
          date: firstDate,
          extraPaise: amountPaise - largest.valuePaise,
        );
      }
    }

    final allowExtraOnly =
        (exactOption == null && additionalOption == null) || todayCovered;

    return DepositPlan(
      isValid: true,
      amountPaise: amountPaise,
      date: normalized,
      isAddMore: todayCovered,
      valueAlreadyUsed: valueOnChart && exactOption == null,
      exactOption: exactOption,
      splitOption: splitOption,
      additionalOption: additionalOption,
      allowExtraOnly: allowExtraOnly,
    );
  }

  /// Applies an exact tile match deposit.
  SavingsState applyExact({
    required SavingsState state,
    required ExactAllocation allocation,
    required DateTime depositDate,
    String note = '',
    String? depositId,
  }) {
    final deposit = SavingsDeposit(
      id: depositId ?? _nextId(depositDate, state.deposits.length),
      date: _dateOnly(depositDate),
      amountPaise: allocation.tile.valuePaise,
      note: note,
    );
    final record = DayRecord(
      date: _dateOnly(allocation.date),
      tileId: allocation.tile.id,
      status: DayRecordStatus.paid,
      source: DayRecordSource.manual,
      owedPaise: 0,
    );
    return state.copyWith(
      deposits: [...state.deposits, deposit],
      records: [...state.records, record],
    );
  }

  /// Applies a split deposit across two different unused tiles and two dates.
  SavingsState applySplit({
    required SavingsState state,
    required SplitAllocation allocation,
    required DateTime depositDate,
    String note = '',
    String? depositId,
  }) {
    final totalPaise =
        allocation.firstTile.valuePaise + allocation.secondTile.valuePaise;
    final deposit = SavingsDeposit(
      id: depositId ?? _nextId(depositDate, state.deposits.length),
      date: _dateOnly(depositDate),
      amountPaise: totalPaise,
      note: note,
    );
    final firstRecord = DayRecord(
      date: _dateOnly(allocation.firstDate),
      tileId: allocation.firstTile.id,
      status: DayRecordStatus.paid,
      source: DayRecordSource.split,
      owedPaise: 0,
    );
    final secondRecord = DayRecord(
      date: _dateOnly(allocation.secondDate),
      tileId: allocation.secondTile.id,
      status: DayRecordStatus.paid,
      source: DayRecordSource.split,
      owedPaise: 0,
    );
    return state.copyWith(
      deposits: [...state.deposits, deposit],
      records: [...state.records, firstRecord, secondRecord],
    );
  }

  /// Applies an additional deposit (largest unused tile <= amount + remainder to extra).
  SavingsState applyAdditional({
    required SavingsState state,
    required AdditionalAllocation allocation,
    required DateTime depositDate,
    String note = '',
    String? depositId,
  }) {
    final totalPaise = allocation.tile.valuePaise + allocation.extraPaise;
    final deposit = SavingsDeposit(
      id: depositId ?? _nextId(depositDate, state.deposits.length),
      date: _dateOnly(depositDate),
      amountPaise: totalPaise,
      note: note,
    );
    final record = DayRecord(
      date: _dateOnly(allocation.date),
      tileId: allocation.tile.id,
      status: DayRecordStatus.paid,
      source: DayRecordSource.manual,
      owedPaise: 0,
    );
    return state.copyWith(
      deposits: [...state.deposits, deposit],
      records: [...state.records, record],
    );
  }

  /// Adds the full deposit amount to additional savings (`extra`) without marking a tile.
  SavingsState applyExtraOnly({
    required SavingsState state,
    required int amountPaise,
    required DateTime depositDate,
    String note = '',
    String? depositId,
  }) {
    final deposit = SavingsDeposit(
      id: depositId ?? _nextId(depositDate, state.deposits.length),
      date: _dateOnly(depositDate),
      amountPaise: amountPaise,
      note: note,
    );
    return state.copyWith(deposits: [...state.deposits, deposit]);
  }

  /// Processes every uncovered date strictly before [today], oldest first.
  /// Idempotent: running twice changes nothing.
  CatchUpResult runCatchUp({
    required SavingsState state,
    required DateTime today,
  }) {
    final normalizedToday = _dateOnly(today);
    final planStart = _dateOnly(state.plan.startDate);
    final planEnd = _dateOnly(state.plan.endDate);

    // Never process dates before the plan starts.
    if (!normalizedToday.isAfter(planStart)) {
      return CatchUpResult(state: state, coveredRecords: const []);
    }

    var cursor = state.lastProcessedDate != null
        ? _dateOnly(state.lastProcessedDate!)
        : planStart;
    if (cursor.isBefore(planStart)) {
      cursor = planStart;
    }

    final lastPossible = normalizedToday.subtract(const Duration(days: 1));
    final endLimit = lastPossible.isAfter(planEnd) ? planEnd : lastPossible;

    if (cursor.isAfter(endLimit)) {
      return CatchUpResult(
        state: state.copyWith(lastProcessedDate: normalizedToday),
        coveredRecords: const [],
      );
    }

    var working = state;
    final added = <DayRecord>[];

    while (!cursor.isAfter(endLimit)) {
      if (working.recordForDate(cursor) == null) {
        final unused = working.unusedTiles;
        if (unused.isEmpty) break;

        final extra = working.extraPaise;

        // Rule 1: If an unused tile <= extra, mark the largest such tile as paid from extra.
        SavingsTile? bestCovered;
        if (extra > 0) {
          for (final t in unused) {
            if (t.valuePaise <= extra) {
              if (bestCovered == null || t.valuePaise > bestCovered.valuePaise) {
                bestCovered = t;
              }
            }
          }
        }

        late final DayRecord newRecord;
        if (bestCovered != null) {
          newRecord = DayRecord(
            date: cursor,
            tileId: bestCovered.id,
            status: DayRecordStatus.paid,
            source: DayRecordSource.auto,
            owedPaise: 0,
          );
        } else {
          // Rule 2: Mark smallest unused tile; pay what extra can cover, rest owed.
          var smallest = unused.first;
          for (final t in unused.skip(1)) {
            if (t.valuePaise < smallest.valuePaise) {
              smallest = t;
            }
          }
          final paidFromExtra =
              extra > 0 ? (extra < smallest.valuePaise ? extra : smallest.valuePaise) : 0;
          final owed = smallest.valuePaise - paidFromExtra;
          newRecord = DayRecord(
            date: cursor,
            tileId: smallest.id,
            status: owed == 0 ? DayRecordStatus.paid : DayRecordStatus.owed,
            source: DayRecordSource.auto,
            owedPaise: owed,
          );
        }

        working = working.copyWith(records: [...working.records, newRecord]);
        added.add(newRecord);
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    working = working.copyWith(lastProcessedDate: normalizedToday);
    return CatchUpResult(state: working, coveredRecords: added);
  }

  /// Pays down owed records oldest-first using a real deposit of [amountPaise].
  SavingsState payBackOwed({
    required SavingsState state,
    required DateTime today,
    required int amountPaise,
    String note = 'Owed payback',
    String? depositId,
  }) {
    if (amountPaise <= 0) return state;

    final deposit = SavingsDeposit(
      id: depositId ?? _nextId(today, state.deposits.length),
      date: _dateOnly(today),
      amountPaise: amountPaise,
      note: note,
    );

    final updatedRecords = List<DayRecord>.from(state.records);
    final owedIndices = <int>[];
    for (var i = 0; i < updatedRecords.length; i++) {
      if (updatedRecords[i].owedPaise > 0) {
        owedIndices.add(i);
      }
    }
    owedIndices.sort(
      (a, b) => updatedRecords[a].date.compareTo(updatedRecords[b].date),
    );

    var remaining = amountPaise;
    for (final idx in owedIndices) {
      if (remaining <= 0) break;
      final r = updatedRecords[idx];
      final pay = remaining < r.owedPaise ? remaining : r.owedPaise;
      final nextOwed = r.owedPaise - pay;
      updatedRecords[idx] = r.copyWith(
        owedPaise: nextOwed,
        status: nextOwed == 0 ? DayRecordStatus.paid : DayRecordStatus.owed,
      );
      remaining -= pay;
    }

    return state.copyWith(
      deposits: [...state.deposits, deposit],
      records: updatedRecords,
    );
  }

  /// Finds two DIFFERENT unused tiles summing to [targetPaise] with smallest difference.
  (SavingsTile, SavingsTile)? _findBestSplitPair(
    List<SavingsTile> unused,
    int targetPaise,
  ) {
    if (unused.length < 2) return null;

    final sorted = List<SavingsTile>.from(unused)
      ..sort((a, b) => a.valuePaise.compareTo(b.valuePaise));

    var left = 0;
    var right = sorted.length - 1;
    (SavingsTile, SavingsTile)? best;
    int? bestDiff;

    while (left < right) {
      final sum = sorted[left].valuePaise + sorted[right].valuePaise;
      if (sum == targetPaise) {
        final diff = sorted[right].valuePaise - sorted[left].valuePaise;
        if (bestDiff == null || diff < bestDiff) {
          bestDiff = diff;
          best = (sorted[left], sorted[right]);
        }
        left++;
        right--;
      } else if (sum < targetPaise) {
        left++;
      } else {
        right--;
      }
    }

    return best;
  }

  List<DateTime> _nextUncoveredDates({
    required SavingsState state,
    required DateTime afterDate,
    required int count,
  }) {
    final result = <DateTime>[];
    final end = _dateOnly(state.plan.endDate);
    var cursor = _dateOnly(afterDate).add(const Duration(days: 1));
    while (!cursor.isAfter(end) && result.length < count) {
      if (state.recordForDate(cursor) == null) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  String _nextId(DateTime date, int seq) =>
      'dep_${date.millisecondsSinceEpoch}_$seq';
}
