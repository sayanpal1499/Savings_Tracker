import 'package:flutter/material.dart';

import '../../../../data/repositories/savings_repository.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/challenge_config.dart';
import '../../../../domain/models/day_record.dart';
import '../../../../domain/models/savings_day.dart';
import '../../../../domain/models/savings_plan.dart';
import '../../../../domain/models/savings_state.dart';
import '../../../../domain/models/savings_summary.dart';
import '../../../../domain/models/savings_tile.dart';
import '../../../../domain/models/savings_withdrawal.dart';
import '../../../../domain/services/savings_allocator.dart';

/// ViewModel managing the 365-day savings challenge state across all tabs.
class SavingsViewModel extends ChangeNotifier {
  SavingsViewModel({
    required SavingsRepository repository,
    SavingsReminderScheduler? reminderScheduler,
    DateTime? Function()? nowProvider,
  }) : _repository = repository,
       _reminderScheduler = reminderScheduler ?? NotificationService(),
       _nowProvider = nowProvider ?? DateTime.now;

  final SavingsRepository _repository;
  final SavingsReminderScheduler _reminderScheduler;
  final DateTime? Function() _nowProvider;

  bool _remindersEnabled = true;
  bool get remindersEnabled => _remindersEnabled;
  bool get isTodayReminderPaused =>
      _repository.state.recordForDate(todayDate) != null;

  CatchUpResult? _pendingCatchUpSummary;
  CatchUpResult? get pendingCatchUpSummary => _pendingCatchUpSummary;

  SavingsPlan get plan => _repository.plan;
  List<SavingsState> get allPlans => _repository.allPlanStates;
  String get activePlanId => _repository.activePlanId;
  List<SavingsTile> get tiles => _repository.tiles;
  List<DayRecord> get records => _repository.records;
  SavingsAllocator get allocator => _repository.allocator;

  int get baseGoalPaise => _repository.state.baseGoalPaise;
  int get extraPaise => _repository.state.extraPaise;
  int get totalOwedPaise => _repository.state.totalOwedPaise;
  int get balancePaise => _repository.state.balancePaise;
  Map<String, int> get tileValuesById => {
    for (final t in _repository.tiles) t.id: t.valuePaise,
  };

  DayRecord? recordForDate(DateTime date) =>
      _repository.state.recordForDate(date);

  DayRecord? recordForTileId(String tileId) {
    for (final r in _repository.records) {
      if (r.tileId == tileId) return r;
    }
    return null;
  }

  void clearCatchUpSummary() {
    _pendingCatchUpSummary = null;
  }

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  SavingsStats? _stats;
  SavingsStats get stats => _stats!;

  List<SavingsDay> get days => _repository.days;
  List<SavingsWithdrawal> get withdrawals => _repository.withdrawals;
  ChallengeConfig get config => _repository.config;

  DateTime get todayDate => _nowProvider() ?? DateTime.now();
  SavingsDay get todayDay => _repository.getDayForDate(todayDate);

  /// Only today is editable; both past and upcoming days are locked.
  bool isDayLocked(SavingsDay day) => !day.isToday(todayDate);

  Future<void> initialize() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _repository.load(referenceDate: todayDate);
      _remindersEnabled = await _repository.loadRemindersEnabled();
      await _reminderScheduler.init();
      final catchUp = await _repository.runCatchUp(today: todayDate);
      if (catchUp.hadMissedDays) {
        _pendingCatchUpSummary = catchUp;
      }
      _recompute();
      await _syncReminders();
    } catch (e) {
      _error = 'Failed to load savings data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _syncReminders() async {
    final coveredDates = {
      for (final r in _repository.records) r.normalizedDate,
    };
    await _reminderScheduler.syncHourlyReminders(
      days: days,
      todayDay: todayDay,
      coveredDates: coveredDates,
      enabled: _remindersEnabled,
      nowOverride: todayDate,
    );
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    _remindersEnabled = enabled;
    await _repository.saveRemindersEnabled(enabled);
    await _syncReminders();
    notifyListeners();
  }

  void _recompute() {
    _stats = _repository.computeStats(referenceDate: todayDate);
  }

  /// Plans allocation options for depositing [amount] today without saving yet.
  DepositPlan planTodayDeposit(double amount) {
    final amountPaise = (amount * 100).round();
    return _repository.planDeposit(date: todayDate, amountPaise: amountPaise);
  }

  /// Confirms and saves an exact tile allocation.
  Future<bool> confirmExactDeposit(
    ExactAllocation allocation, {
    String note = '',
  }) async {
    await _repository.applyExactDeposit(
      allocation: allocation,
      depositDate: todayDate,
      note: note,
    );
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Confirms and saves a 2-part split allocation (today + tomorrow / next 2 dates).
  Future<bool> confirmSplitDeposit(
    SplitAllocation allocation, {
    String note = '',
  }) async {
    await _repository.applySplitDeposit(
      allocation: allocation,
      depositDate: todayDate,
      note: note,
    );
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Confirms and saves an additional allocation (largest unused tile <= A + extra).
  Future<bool> confirmAdditionalDeposit(
    AdditionalAllocation allocation, {
    String note = '',
  }) async {
    await _repository.applyAdditionalDeposit(
      allocation: allocation,
      depositDate: todayDate,
      note: note,
    );
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Confirms adding the full amount to extra savings without marking a tile.
  Future<bool> confirmExtraOnlyDeposit(
    int amountPaise, {
    String note = '',
  }) async {
    if (amountPaise <= 0) return false;
    await _repository.applyExtraOnlyDeposit(
      amountPaise: amountPaise,
      depositDate: todayDate,
      note: note,
    );
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Logs today's savings from the interactive panel.
  /// Returns true only if the deposit succeeded.
  Future<bool> logTodaySavings(
    double amount, {
    String? note,
    bool accumulate = false,
  }) async {
    final targetDay = todayDay;
    final ok = await _repository.logSavings(
      dayNumber: targetDay.dayNumber,
      amount: amount,
      note: note,
      accumulate: accumulate,
      referenceDate: todayDate,
    );
    if (!ok) return false;
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Marks today's suggested target as saved in one tap.
  /// Returns true only if the deposit succeeded.
  Future<bool> completeTodayTarget() async {
    final targetDay = todayDay;
    final ok = await _repository.logSavings(
      dayNumber: targetDay.dayNumber,
      amount: targetDay.targetAmount,
      accumulate: false,
      referenceDate: todayDate,
    );
    if (!ok) return false;
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Toggles any editable day (today or future) between saved and unsaved.
  Future<void> toggleDay(int dayNumber) async {
    final changed = await _repository.toggleDay(
      dayNumber,
      referenceDate: todayDate,
    );
    if (!changed) return;
    _recompute();
    await _syncReminders();
    notifyListeners();
  }

  /// Updates any editable day's saved amount, saved status, and note.
  Future<void> updateDay(
    int dayNumber, {
    double? savedAmount,
    bool? isSaved,
    String? note,
  }) async {
    final changed = await _repository.updateDay(
      dayNumber,
      savedAmount: savedAmount,
      isSaved: isSaved,
      note: note,
      referenceDate: todayDate,
    );
    if (!changed) return;
    _recompute();
    await _syncReminders();
    notifyListeners();
  }

  /// Switches the active plan (updating Dashboard, Grid, and Tracker).
  Future<void> selectPlan(String planId) async {
    final ok = await _repository.selectPlan(planId);
    if (!ok) return;
    final catchUp = await _repository.runCatchUp(today: todayDate);
    if (catchUp.hadMissedDays) {
      _pendingCatchUpSummary = catchUp;
    }
    _recompute();
    await _syncReminders();
    notifyListeners();
  }

  /// Renames an existing plan without losing any logs.
  Future<bool> renamePlan(String planId, String newName) async {
    final ok = await _repository.renamePlan(planId, newName);
    if (!ok) return false;
    notifyListeners();
    return true;
  }

  /// Deletes a plan (prevented if it is the only plan left).
  Future<bool> deletePlan(String planId) async {
    final ok = await _repository.deletePlan(planId);
    if (!ok) return false;
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Adds a custom or classic [SavingsPlan] and selects it, preserving existing plans.
  Future<void> applyCustomPlan(SavingsPlan newPlan) async {
    await _repository.applyPlan(newPlan, referenceDate: todayDate);
    _recompute();
    await _syncReminders();
    notifyListeners();
  }

  /// Applies a new challenge configuration from the Calculator tab and re-syncs reminders.
  Future<void> applyChallengeConfig(
    ChallengeConfig newConfig, {
    bool resetProgress = true,
  }) async {
    await _repository.applyConfig(
      newConfig,
      resetProgress: resetProgress,
      referenceDate: todayDate,
    );
    _recompute();
    await _syncReminders();
    notifyListeners();
  }

  /// Runs missed-day catch-up (called on app resume) and re-syncs reminders.
  Future<CatchUpResult> runCatchUp() async {
    final result = await _repository.runCatchUp(today: todayDate);
    if (result.hadMissedDays) {
      _pendingCatchUpSummary = result;
      _recompute();
      await _syncReminders();
      notifyListeners();
    }
    return result;
  }

  /// Pays back owed records (oldest first) while balance is negative.
  Future<bool> payBackOwed(double amount, {String note = 'Owed payback'}) async {
    final amountPaise = (amount * 100).round();
    final ok = await _repository.payBackOwed(
      amountPaise: amountPaise,
      today: todayDate,
      note: note,
    );
    if (!ok) return false;
    _recompute();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  /// Withdraws [amount] from savings with a [reason] and [category].
  Future<bool> withdrawFromSavings({
    required double amount,
    required String reason,
    String category = 'Other',
  }) async {
    final ok = await _repository.withdrawFromSavings(
      amount: amount,
      reason: reason,
      category: category,
      date: todayDate,
    );
    if (!ok) return false;
    _recompute();
    notifyListeners();
    return true;
  }

  /// Resets all 365 days back to ₹0 saved.
  Future<void> resetAll() async {
    await _repository.resetAll();
    _recompute();
    await _syncReminders();
    notifyListeners();
  }
}
