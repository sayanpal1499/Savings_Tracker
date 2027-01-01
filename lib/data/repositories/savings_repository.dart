import 'package:intl/intl.dart';

import '../../domain/models/challenge_config.dart';
import '../../domain/models/savings_day.dart';
import '../../domain/models/savings_summary.dart';
import '../../domain/models/savings_withdrawal.dart';
import '../services/local_storage_service.dart';

/// Single source of truth for the 365-day savings challenge state.
class SavingsRepository {
  SavingsRepository({SavingsStorage? storage})
    : _storage = storage ?? LocalStorageService();

  final SavingsStorage _storage;

  ChallengeConfig _config = ChallengeConfig.default2027();
  List<SavingsDay> _days = [];
  List<SavingsWithdrawal> _withdrawals = [];

  ChallengeConfig get config => _config;
  List<SavingsDay> get days => List.unmodifiable(_days);
  List<SavingsWithdrawal> get withdrawals => List.unmodifiable(_withdrawals);

  /// Loads persisted days, config, and withdrawals, or initializes a fresh 365-day schedule.
  Future<void> load() async {
    final savedConfig = await _storage.loadConfig();
    if (savedConfig != null) {
      _config = savedConfig;
    }

    final savedDays = await _storage.loadDays();
    if (savedDays != null && savedDays.length == 365) {
      _days = savedDays;
      if (_reconcileTargets()) {
        await _storage.saveDays(_days);
      }
    } else {
      _days = _generateDays(_config);
      await _storage.saveDays(_days);
    }

    _withdrawals = await _storage.loadWithdrawals();
  }

  /// Ensures any already-saved day whose savedAmount matches an unsaved future
  /// day's target swaps targets so no duplicate target remains in the 1–365 grid.
  bool _reconcileTargets() {
    var changed = false;
    for (var i = 0; i < _days.length; i++) {
      final day = _days[i];
      if (!day.isSaved || day.savedAmount <= 0) continue;
      if (day.savedAmount == day.targetAmount) continue;

      final matchIndex = _days.indexWhere(
        (d) =>
            d.dayNumber > day.dayNumber &&
            !d.isSaved &&
            d.targetAmount == day.savedAmount,
      );
      if (matchIndex != -1) {
        final matched = _days[matchIndex];
        _days[matchIndex] = matched.copyWith(targetAmount: day.targetAmount);
        _days[i] = day.copyWith(targetAmount: matched.targetAmount);
        changed = true;
      }
    }
    return changed;
  }

  List<SavingsDay> _generateDays(ChallengeConfig config) {
    return List<SavingsDay>.generate(365, (index) {
      final dayNumber = index + 1;
      final date = config.startDate.add(Duration(days: index));
      return SavingsDay(
        dayNumber: dayNumber,
        date: date,
        targetAmount: config.targetForDay(dayNumber),
      );
    });
  }

  /// Returns the day matching [referenceDate], or Day 1 / Day 365 if outside range.
  SavingsDay getDayForDate(DateTime referenceDate) {
    final normalizedRef = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final normalizedStart = DateTime(
      _config.startDate.year,
      _config.startDate.month,
      _config.startDate.day,
    );
    final diff = normalizedRef.difference(normalizedStart).inDays;
    if (diff < 0) return _days.first;
    if (diff >= _days.length) return _days.last;
    return _days[diff];
  }

  /// Logs an amount saved for [dayNumber]. Only today's record can be modified.
  Future<bool> logSavings({
    required int dayNumber,
    required double amount,
    String? note,
    bool accumulate = false,
    DateTime? referenceDate,
  }) async {
    final index = dayNumber - 1;
    if (index < 0 || index >= _days.length) return false;

    final current = _days[index];
    if (!current.isToday(referenceDate ?? DateTime.now())) return false;

    final nextAmount = accumulate ? current.savedAmount + amount : amount;
    final clampedAmount = nextAmount < 0 ? 0.0 : nextAmount;

    var updatedTarget = current.targetAmount;
    if (clampedAmount > 0 && clampedAmount != current.targetAmount) {
      final matchIndex = _days.indexWhere(
        (d) =>
            d.dayNumber > dayNumber &&
            !d.isSaved &&
            d.targetAmount == clampedAmount,
      );
      if (matchIndex != -1) {
        final matchedDay = _days[matchIndex];
        _days[matchIndex] = matchedDay.copyWith(
          targetAmount: current.targetAmount,
        );
        updatedTarget = matchedDay.targetAmount;
      }
    }

    _days[index] = current.copyWith(
      targetAmount: updatedTarget,
      savedAmount: clampedAmount,
      isSaved: clampedAmount > 0,
      note: note ?? current.note,
    );
    await _storage.saveDays(_days);
    return true;
  }

  /// Toggles a day between saved (at its target amount) and unsaved (₹0).
  /// Only today's record can be modified.
  Future<bool> toggleDay(int dayNumber, {DateTime? referenceDate}) async {
    final index = dayNumber - 1;
    if (index < 0 || index >= _days.length) return false;

    final current = _days[index];
    if (!current.isToday(referenceDate ?? DateTime.now())) return false;

    final nextSaved = !current.isSaved;
    _days[index] = current.copyWith(
      isSaved: nextSaved,
      savedAmount: nextSaved ? current.targetAmount : 0,
    );
    await _storage.saveDays(_days);
    return true;
  }

  /// Updates a specific day's saved amount, completion flag, or note.
  /// Only today's record can be modified.
  Future<bool> updateDay(
    int dayNumber, {
    double? savedAmount,
    bool? isSaved,
    String? note,
    DateTime? referenceDate,
  }) async {
    final index = dayNumber - 1;
    if (index < 0 || index >= _days.length) return false;

    final current = _days[index];
    if (!current.isToday(referenceDate ?? DateTime.now())) return false;

    final nextAmount = savedAmount ?? current.savedAmount;
    final nextIsSaved = isSaved ?? (nextAmount > 0);
    _days[index] = current.copyWith(
      savedAmount: nextIsSaved ? nextAmount : 0,
      isSaved: nextIsSaved,
      note: note ?? current.note,
    );
    await _storage.saveDays(_days);
    return true;
  }

  /// Applies a new challenge configuration, optionally preserving existing saved days.
  Future<void> applyConfig(
    ChallengeConfig newConfig, {
    bool resetProgress = false,
  }) async {
    _config = newConfig;
    await _storage.saveConfig(_config);

    if (resetProgress) {
      _days = _generateDays(_config);
    } else {
      _days = List<SavingsDay>.generate(365, (index) {
        final dayNumber = index + 1;
        final existing = index < _days.length ? _days[index] : null;
        return SavingsDay(
          dayNumber: dayNumber,
          date: _config.startDate.add(Duration(days: index)),
          targetAmount: _config.targetForDay(dayNumber),
          savedAmount: existing?.savedAmount ?? 0,
          isSaved: existing?.isSaved ?? false,
          note: existing?.note ?? '',
        );
      });
    }
    await _storage.saveDays(_days);
  }

  /// Withdraws [amount] from available savings with a [reason] and [category].
  /// Returns false if [amount] <= 0 or exceeds available net savings.
  Future<bool> withdrawFromSavings({
    required double amount,
    required String reason,
    String category = 'Other',
    DateTime? date,
  }) async {
    if (amount <= 0) return false;
    final currentStats = computeStats(referenceDate: date);
    if (amount > currentStats.totalSaved) return false;

    final withdrawal = SavingsWithdrawal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      amount: amount,
      reason: reason.trim(),
      category: category,
      date: date ?? DateTime.now(),
    );
    _withdrawals = [withdrawal, ..._withdrawals];
    await _storage.saveWithdrawals(_withdrawals);
    return true;
  }

  Future<bool> loadRemindersEnabled() => _storage.loadRemindersEnabled();

  Future<void> saveRemindersEnabled(bool enabled) =>
      _storage.saveRemindersEnabled(enabled);

  /// Resets all 365 days and withdrawals back to ₹0.
  Future<void> resetAll() async {
    _days = _generateDays(_config);
    _withdrawals = [];
    await _storage.saveDays(_days);
    await _storage.saveWithdrawals(_withdrawals);
  }

  /// Computes dashboard totals, streaks, cumulative series, and monthly summaries.
  SavingsStats computeStats({DateTime? referenceDate}) {
    var totalGoal = 0.0;
    var grossSaved = 0.0;
    var daysCompleted = 0;
    var runningCumulative = 0.0;
    final cumulativeByDay = <int, double>{};

    // Group by (year, month) in chronological order.
    final monthBuckets = <String, List<SavingsDay>>{};
    final monthFormat = DateFormat('MMMM');

    var longestStreak = 0;
    var activeRun = 0;

    for (final day in _days) {
      totalGoal += day.targetAmount;
      final effectiveSaved = day.isSaved ? day.savedAmount : 0.0;
      grossSaved += effectiveSaved;
      if (day.isSaved) {
        daysCompleted++;
        activeRun++;
        if (activeRun > longestStreak) longestStreak = activeRun;
      } else {
        activeRun = 0;
      }
      runningCumulative += effectiveSaved;
      cumulativeByDay[day.dayNumber] = runningCumulative;

      final key =
          '${day.date.year}-${day.date.month.toString().padLeft(2, '0')}';
      monthBuckets.putIfAbsent(key, () => []).add(day);
    }

    final totalWithdrawn = _withdrawals.fold<double>(
      0.0,
      (sum, w) => sum + w.amount,
    );
    final netSaved = (grossSaved - totalWithdrawn).clamp(0.0, double.infinity);

    // Current streak: count backwards from today (or latest saved day if today isn't saved yet).
    final todayDay = getDayForDate(referenceDate ?? DateTime.now());
    var currentStreak = 0;
    var cursor = todayDay.dayNumber - 1;
    if (cursor >= 0 && cursor < _days.length && !_days[cursor].isSaved) {
      cursor--;
    }
    while (cursor >= 0 && _days[cursor].isSaved) {
      currentStreak++;
      cursor--;
    }

    final monthlySummaries = monthBuckets.values.map((bucket) {
      final first = bucket.first.date;
      var target = 0.0;
      var saved = 0.0;
      var completed = 0;
      for (final d in bucket) {
        target += d.targetAmount;
        if (d.isSaved) {
          saved += d.savedAmount;
          completed++;
        }
      }
      return MonthlySummary(
        year: first.year,
        month: first.month,
        monthName: monthFormat.format(first),
        targetAmount: target,
        savedAmount: saved,
        daysCompleted: completed,
        totalDays: bucket.length,
      );
    }).toList();

    return SavingsStats(
      totalGoal: totalGoal,
      totalSaved: netSaved,
      grossSaved: grossSaved,
      totalWithdrawn: totalWithdrawn,
      daysCompleted: daysCompleted,
      totalDays: _days.length,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      monthlySummaries: monthlySummaries,
      cumulativeByDay: cumulativeByDay,
      withdrawals: List.unmodifiable(_withdrawals),
    );
  }
}
