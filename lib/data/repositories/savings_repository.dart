import 'package:intl/intl.dart';

import '../../domain/models/challenge_config.dart';
import '../../domain/models/day_record.dart';
import '../../domain/models/multi_plan_store.dart';
import '../../domain/models/savings_day.dart';
import '../../domain/models/savings_deposit.dart';
import '../../domain/models/savings_plan.dart';
import '../../domain/models/savings_state.dart';
import '../../domain/models/savings_summary.dart';
import '../../domain/models/savings_tile.dart';
import '../../domain/models/savings_withdrawal.dart';
import '../../domain/services/savings_allocator.dart';
import '../services/local_storage_service.dart';

/// Single source of truth for all saved plans and the currently active plan.
class SavingsRepository {
  SavingsRepository({
    SavingsStorage? storage,
    SavingsAllocator? allocator,
  }) : _storage = storage ?? LocalStorageService(),
       _allocator = allocator ?? const SavingsAllocator();

  final SavingsStorage _storage;
  final SavingsAllocator _allocator;

  late MultiPlanStore _store;
  bool _loaded = false;

  SavingsState get _state => _store.activeState;

  SavingsState get state => _state;
  List<SavingsState> get allPlanStates => List.unmodifiable(_store.plans);
  String get activePlanId => _store.activePlanId;
  SavingsAllocator get allocator => _allocator;
  SavingsPlan get plan => _state.plan;
  List<SavingsTile> get tiles => List.unmodifiable(_state.tiles);
  List<DayRecord> get records => List.unmodifiable(_state.records);
  List<SavingsDeposit> get deposits => List.unmodifiable(_state.deposits);
  List<SavingsWithdrawal> get withdrawals =>
      List.unmodifiable(_state.withdrawals);

  Future<void> _updateActiveState(SavingsState nextState) async {
    final updatedPlans = _store.plans
        .map((p) => p.plan.id == _store.activePlanId ? nextState : p)
        .toList();
    _store = _store.copyWith(plans: updatedPlans);
    await _storage.saveMultiPlanStore(_store);
  }

  /// Legacy [ChallengeConfig] view for existing Calculator UI until Phase 4.
  ChallengeConfig get config {
    final p = _state.plan;
    final type = switch (p.style) {
      PlanStyle.descending || PlanStyle.falling => ChallengeType.descending,
      PlanStyle.fixed || PlanStyle.equal => ChallengeType.fixed,
      PlanStyle.ascending || PlanStyle.rising => ChallengeType.ascending,
    };
    return ChallengeConfig(
      type: type,
      multiplier: p.multiplier,
      fixedDailyAmount: p.fixedDailyPaise / 100.0,
      startDate: p.startDate,
    );
  }

  /// Projected per-date list derived from [_state] for existing screens.
  List<SavingsDay> get days {
    if (!_loaded) return const [];
    final n = _state.plan.totalDays;
    final tileMap = _state.tileById;
    final unusedQueue = List<SavingsTile>.from(_state.unusedTiles);
    var unusedCursor = 0;

    return List<SavingsDay>.generate(n, (index) {
      final date = _dateOnly(_state.plan.startDate).add(Duration(days: index));
      final record = _state.recordForDate(date);
      final dayDeposits = _state.deposits.where(
        (d) =>
            d.date.year == date.year &&
            d.date.month == date.month &&
            d.date.day == date.day,
      );
      final note = dayDeposits
          .map((d) => d.note)
          .where((s) => s.isNotEmpty)
          .join('; ');

      if (record != null) {
        final tile = tileMap[record.tileId];
        final tileValuePaise = tile?.valuePaise ?? 0;
        final paidPaise = tileValuePaise - record.owedPaise;
        return SavingsDay(
          dayNumber: index + 1,
          date: date,
          targetAmount: tileValuePaise / 100.0,
          savedAmount: paidPaise / 100.0,
          isSaved: record.status == DayRecordStatus.paid,
          note: note,
        );
      }

      final fallbackTile = unusedCursor < unusedQueue.length
          ? unusedQueue[unusedCursor++]
          : _state.tiles[index < _state.tiles.length ? index : 0];
      return SavingsDay(
        dayNumber: index + 1,
        date: date,
        targetAmount: fallbackTile.valueRupees,
        savedAmount: 0,
        isSaved: false,
        note: note,
      );
    });
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Loads v3 multi-plan store, or migrates v2/v1 data once (keeping old keys as backup),
  /// or initializes a fresh classic 2027 plan.
  Future<void> load({DateTime? referenceDate}) async {
    final now = _dateOnly(referenceDate ?? DateTime.now());

    final existingV3 = await _storage.loadMultiPlanStore();
    if (existingV3 != null && existingV3.plans.isNotEmpty) {
      _store = existingV3;
      _loaded = true;
      return;
    }

    final existingV2 = await _storage.loadStateV2();
    if (existingV2 != null) {
      _store = MultiPlanStore(
        activePlanId: existingV2.plan.id,
        plans: [existingV2],
      );
      await _storage.saveMultiPlanStore(_store);
      _loaded = true;
      return;
    }

    // One-time migration from v1 storage (keep old keys intact as backup).
    final v1Days = await _storage.loadDays();
    final v1Config = await _storage.loadConfig();
    final v1Withdrawals = await _storage.loadWithdrawals();

    if (v1Days != null && v1Days.isNotEmpty) {
      final migrated = _migrateFromV1(
        v1Days: v1Days,
        v1Config: v1Config ?? ChallengeConfig.default2027(),
        v1Withdrawals: v1Withdrawals,
        upgradeDate: now,
      );
      _store = MultiPlanStore(
        activePlanId: migrated.plan.id,
        plans: [migrated],
      );
      await _storage.saveMultiPlanStore(_store);
      _loaded = true;
      return;
    }

    // Fresh install: default classic 2027 plan.
    final defaultPlan = SavingsPlan.classic2027();
    final generatedTiles = _allocator.generateTilesForPlan(defaultPlan);
    final initialState = SavingsState(
      plan: defaultPlan,
      tiles: generatedTiles,
      records: const [],
      deposits: const [],
      withdrawals: const [],
      lastProcessedDate: now,
    );
    _store = MultiPlanStore(
      activePlanId: defaultPlan.id,
      plans: [initialState],
    );
    await _storage.saveMultiPlanStore(_store);
    _loaded = true;
  }

  SavingsState _migrateFromV1({
    required List<SavingsDay> v1Days,
    required ChallengeConfig v1Config,
    required List<SavingsWithdrawal> v1Withdrawals,
    required DateTime upgradeDate,
  }) {
    final style = switch (v1Config.type) {
      ChallengeType.ascending => PlanStyle.ascending,
      ChallengeType.descending => PlanStyle.descending,
      ChallengeType.fixed => PlanStyle.fixed,
    };
    final start = _dateOnly(v1Config.startDate);
    final end = start.add(const Duration(days: 364));
    final plan = SavingsPlan(
      id: 'migrated_v1',
      name: '365-Day Challenge',
      startDate: start,
      endDate: end,
      goalPaise: (v1Config.totalGoal * 100).round(),
      style: style,
      multiplier: v1Config.multiplier,
      fixedDailyPaise: (v1Config.fixedDailyAmount * 100).round(),
    );

    final generatedTiles = _allocator.generateTilesForPlan(plan);
    final remainingTiles = List<SavingsTile>.from(generatedTiles);
    final deposits = <SavingsDeposit>[];
    final records = <DayRecord>[];

    var seq = 0;
    for (final day in v1Days) {
      if (!day.isSaved || day.savedAmount <= 0) continue;
      final amountPaise = (day.savedAmount * 100).round();
      final dDate = _dateOnly(day.date);

      deposits.add(
        SavingsDeposit(
          id: 'migrated_${seq++}',
          date: dDate,
          amountPaise: amountPaise,
          note: day.note,
        ),
      );

      // Mark matching unused tile, otherwise largest unused tile <= savedAmount.
      var matchIdx = remainingTiles.indexWhere(
        (t) => t.valuePaise == amountPaise,
      );
      if (matchIdx == -1) {
        var bestIdx = -1;
        var bestVal = -1;
        for (var i = 0; i < remainingTiles.length; i++) {
          final v = remainingTiles[i].valuePaise;
          if (v <= amountPaise && v > bestVal) {
            bestVal = v;
            bestIdx = i;
          }
        }
        matchIdx = bestIdx;
      }

      if (matchIdx != -1) {
        final tile = remainingTiles.removeAt(matchIdx);
        records.add(
          DayRecord(
            date: dDate,
            tileId: tile.id,
            status: DayRecordStatus.paid,
            source: DayRecordSource.manual,
            owedPaise: 0,
          ),
        );
      }
    }

    return SavingsState(
      plan: plan,
      tiles: generatedTiles,
      records: records,
      deposits: deposits,
      withdrawals: List<SavingsWithdrawal>.from(v1Withdrawals),
      lastProcessedDate: upgradeDate,
    );
  }

  /// Returns the projected day matching [referenceDate], or first/last if outside range.
  SavingsDay getDayForDate(DateTime referenceDate) {
    final projected = days;
    final normalizedRef = _dateOnly(referenceDate);
    final normalizedStart = _dateOnly(_state.plan.startDate);
    final diff = normalizedRef.difference(normalizedStart).inDays;
    if (diff < 0) return projected.first;
    if (diff >= projected.length) return projected.last;
    return projected[diff];
  }

  /// Plans allocation options for a deposit of [amountPaise] on [date].
  DepositPlan planDeposit({
    required DateTime date,
    required int amountPaise,
  }) {
    return _allocator.planDeposit(
      state: _state,
      date: date,
      amountPaise: amountPaise,
    );
  }

  Future<void> applyExactDeposit({
    required ExactAllocation allocation,
    required DateTime depositDate,
    String note = '',
  }) async {
    await _updateActiveState(
      _allocator.applyExact(
        state: _state,
        allocation: allocation,
        depositDate: depositDate,
        note: note,
      ),
    );
  }

  Future<void> applySplitDeposit({
    required SplitAllocation allocation,
    required DateTime depositDate,
    String note = '',
  }) async {
    await _updateActiveState(
      _allocator.applySplit(
        state: _state,
        allocation: allocation,
        depositDate: depositDate,
        note: note,
      ),
    );
  }

  Future<void> applyAdditionalDeposit({
    required AdditionalAllocation allocation,
    required DateTime depositDate,
    String note = '',
  }) async {
    await _updateActiveState(
      _allocator.applyAdditional(
        state: _state,
        allocation: allocation,
        depositDate: depositDate,
        note: note,
      ),
    );
  }

  Future<void> applyExtraOnlyDeposit({
    required int amountPaise,
    required DateTime depositDate,
    String note = '',
  }) async {
    await _updateActiveState(
      _allocator.applyExtraOnly(
        state: _state,
        amountPaise: amountPaise,
        depositDate: depositDate,
        note: note,
      ),
    );
  }

  /// Logs an amount saved for [dayNumber]. Only today's date inside the plan can be logged.
  /// Never duplicates an already-used tile.
  Future<bool> logSavings({
    required int dayNumber,
    required double amount,
    String? note,
    bool accumulate = false,
    DateTime? referenceDate,
  }) async {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final targetDate = _dateOnly(
      _state.plan.startDate,
    ).add(Duration(days: dayNumber - 1));
    if (targetDate != today) return false;

    final amountPaise = (amount * 100).round();
    final depositPlan = _allocator.planDeposit(
      state: _state,
      date: today,
      amountPaise: amountPaise,
    );
    if (!depositPlan.isValid) return false;

    if (depositPlan.isExactMatch) {
      await applyExactDeposit(
        allocation: depositPlan.exactOption!,
        depositDate: today,
        note: note ?? '',
      );
      return true;
    }

    if (depositPlan.additionalOption != null) {
      await applyAdditionalDeposit(
        allocation: depositPlan.additionalOption!,
        depositDate: today,
        note: note ?? '',
      );
      return true;
    }

    await applyExtraOnlyDeposit(
      amountPaise: amountPaise,
      depositDate: today,
      note: note ?? '',
    );
    return true;
  }

  /// Toggles today's date (used in unit tests). Only today inside the plan can be modified.
  Future<bool> toggleDay(int dayNumber, {DateTime? referenceDate}) async {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final targetDate = _dateOnly(
      _state.plan.startDate,
    ).add(Duration(days: dayNumber - 1));
    if (targetDate != today || !_state.plan.containsDate(today)) return false;

    final existing = _state.recordForDate(today);
    if (existing != null) {
      return false; // Already logged; never silently reset.
    }

    final projected = getDayForDate(today);
    return logSavings(
      dayNumber: dayNumber,
      amount: projected.targetAmount,
      referenceDate: today,
    );
  }

  /// Updates today's date (guarded so past and upcoming days can never be edited).
  Future<bool> updateDay(
    int dayNumber, {
    double? savedAmount,
    bool? isSaved,
    String? note,
    DateTime? referenceDate,
  }) async {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final targetDate = _dateOnly(
      _state.plan.startDate,
    ).add(Duration(days: dayNumber - 1));
    if (targetDate != today || !_state.plan.containsDate(today)) return false;
    if (savedAmount == null || savedAmount <= 0 || isSaved == false) {
      return false;
    }
    return logSavings(
      dayNumber: dayNumber,
      amount: savedAmount,
      note: note,
      referenceDate: today,
    );
  }

  /// Runs missed-day catch-up for uncovered dates before [today].
  Future<CatchUpResult> runCatchUp({DateTime? today}) async {
    final result = _allocator.runCatchUp(
      state: _state,
      today: today ?? DateTime.now(),
    );
    if (result.state != _state) {
      await _updateActiveState(result.state);
    }
    return result;
  }

  /// Pays back owed records oldest-first.
  Future<bool> payBackOwed({
    required int amountPaise,
    DateTime? today,
    String note = 'Owed payback',
  }) async {
    if (amountPaise <= 0) return false;
    await _updateActiveState(
      _allocator.payBackOwed(
        state: _state,
        today: today ?? DateTime.now(),
        amountPaise: amountPaise,
        note: note,
      ),
    );
    return true;
  }

  /// Switches the active plan to [planId] without modifying any other plan's logs.
  Future<bool> selectPlan(String planId) async {
    final exists = _store.plans.any((p) => p.plan.id == planId);
    if (!exists) return false;
    _store = _store.copyWith(activePlanId: planId);
    await _storage.saveMultiPlanStore(_store);
    return true;
  }

  /// Adds a new [SavingsPlan] to the store and makes it active, keeping all
  /// previous plans and their logs intact.
  Future<void> applyPlan(SavingsPlan newPlan, {DateTime? referenceDate}) async {
    final tiles = _allocator.generateTilesForPlan(newPlan);
    final actualGoal = tiles.fold<int>(0, (sum, t) => sum + t.valuePaise);
    var uniqueId = newPlan.id;
    if (_store.plans.any((p) => p.plan.id == uniqueId)) {
      uniqueId = '${newPlan.id}_${DateTime.now().microsecondsSinceEpoch}';
    }
    final normalizedPlan = newPlan.copyWith(
      id: uniqueId,
      goalPaise: actualGoal,
    );
    final newState = SavingsState(
      plan: normalizedPlan,
      tiles: tiles,
      records: const [],
      deposits: const [],
      withdrawals: const [],
      lastProcessedDate: _dateOnly(referenceDate ?? DateTime.now()),
    );
    _store = _store.copyWith(
      activePlanId: normalizedPlan.id,
      plans: [..._store.plans, newState],
    );
    await _storage.saveMultiPlanStore(_store);
  }

  /// Renames an existing plan while preserving all of its logs and progress.
  Future<bool> renamePlan(String planId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    var found = false;
    final updated = _store.plans.map((s) {
      if (s.plan.id == planId) {
        found = true;
        return s.copyWith(plan: s.plan.copyWith(name: trimmed));
      }
      return s;
    }).toList();
    if (!found) return false;
    _store = _store.copyWith(plans: updated);
    await _storage.saveMultiPlanStore(_store);
    return true;
  }

  /// Deletes a plan by [planId]. Returns false if it is the last remaining plan.
  Future<bool> deletePlan(String planId) async {
    if (_store.plans.length <= 1) return false;
    final remaining = _store.plans.where((s) => s.plan.id != planId).toList();
    if (remaining.length == _store.plans.length) return false;
    final nextActive = _store.activePlanId == planId
        ? remaining.first.plan.id
        : _store.activePlanId;
    _store = MultiPlanStore(activePlanId: nextActive, plans: remaining);
    await _storage.saveMultiPlanStore(_store);
    return true;
  }

  /// Adds a classic [ChallengeConfig] as a new plan (preserving previous plans).
  Future<void> applyConfig(
    ChallengeConfig newConfig, {
    bool resetProgress = true,
    DateTime? referenceDate,
  }) async {
    final style = switch (newConfig.type) {
      ChallengeType.ascending => PlanStyle.ascending,
      ChallengeType.descending => PlanStyle.descending,
      ChallengeType.fixed => PlanStyle.fixed,
    };
    final start = _dateOnly(newConfig.startDate);
    final end = start.add(const Duration(days: 364));
    final newPlan = SavingsPlan(
      id: 'plan_${DateTime.now().microsecondsSinceEpoch}',
      name: newConfig.type.label,
      startDate: start,
      endDate: end,
      goalPaise: (newConfig.totalGoal * 100).round(),
      style: style,
      multiplier: newConfig.multiplier,
      fixedDailyPaise: (newConfig.fixedDailyAmount * 100).round(),
    );
    await applyPlan(newPlan, referenceDate: referenceDate);
  }

  /// Withdraws [amount] from available savings with a [reason] and [category].
  /// Tracks [fromExtraPaise] when additional savings are used.
  Future<bool> withdrawFromSavings({
    required double amount,
    required String reason,
    String category = 'Other',
    DateTime? date,
  }) async {
    final amountPaise = (amount * 100).round();
    if (amountPaise <= 0) return false;
    if (amountPaise > _state.totalSavedPaise) return false;

    final availableExtra = _state.extraPaise > 0 ? _state.extraPaise : 0;
    final fromExtra = amountPaise < availableExtra
        ? amountPaise
        : availableExtra;

    final withdrawal = SavingsWithdrawal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      amountPaise: amountPaise,
      fromExtraPaise: fromExtra,
      reason: reason.trim(),
      category: category,
      date: date ?? DateTime.now(),
    );
    await _updateActiveState(
      _state.copyWith(withdrawals: [withdrawal, ..._state.withdrawals]),
    );
    return true;
  }

  Future<bool> loadRemindersEnabled() => _storage.loadRemindersEnabled();

  Future<void> saveRemindersEnabled(bool enabled) =>
      _storage.saveRemindersEnabled(enabled);

  /// Resets all records, deposits, and withdrawals for the active plan back to ₹0.
  Future<void> resetAll({DateTime? referenceDate}) async {
    final tiles = _allocator.generateTilesForPlan(_state.plan);
    await _updateActiveState(
      SavingsState(
        plan: _state.plan,
        tiles: tiles,
        records: const [],
        deposits: const [],
        withdrawals: const [],
        lastProcessedDate: _dateOnly(referenceDate ?? DateTime.now()),
      ),
    );
  }

  /// Computes dashboard totals, streaks, cumulative series, and monthly summaries.
  SavingsStats computeStats({DateTime? referenceDate}) {
    final projectedDays = days;
    var daysCompleted = 0;
    var runningCumulative = 0.0;
    final cumulativeByDay = <int, double>{};

    final monthBuckets = <String, List<SavingsDay>>{};
    final monthFormat = DateFormat('MMMM');

    var longestStreak = 0;
    var activeRun = 0;

    for (final day in projectedDays) {
      final effectiveSaved = day.isSaved ? day.savedAmount : 0.0;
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

    final todayDay = getDayForDate(referenceDate ?? DateTime.now());
    var currentStreak = 0;
    var cursor = todayDay.dayNumber - 1;
    if (cursor >= 0 &&
        cursor < projectedDays.length &&
        !projectedDays[cursor].isSaved) {
      cursor--;
    }
    while (cursor >= 0 && projectedDays[cursor].isSaved) {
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
      totalGoal: _state.totalGoalPaise / 100.0,
      totalSaved: _state.totalSavedPaise / 100.0,
      grossSaved: _state.totalDepositsPaise / 100.0,
      totalWithdrawn: _state.totalWithdrawalsPaise / 100.0,
      daysCompleted: daysCompleted,
      totalDays: projectedDays.length,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      monthlySummaries: monthlySummaries,
      cumulativeByDay: cumulativeByDay,
      withdrawals: List.unmodifiable(_state.withdrawals),
    );
  }
}
