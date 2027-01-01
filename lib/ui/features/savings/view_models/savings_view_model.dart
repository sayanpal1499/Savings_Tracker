import 'package:flutter/material.dart';

import '../../../../data/repositories/savings_repository.dart';
import '../../../../domain/models/challenge_config.dart';
import '../../../../domain/models/savings_day.dart';
import '../../../../domain/models/savings_summary.dart';
import '../../../../domain/models/savings_withdrawal.dart';

/// ViewModel managing the 365-day savings challenge state across all tabs.
class SavingsViewModel extends ChangeNotifier {
  SavingsViewModel({
    required SavingsRepository repository,
    DateTime? Function()? nowProvider,
  }) : _repository = repository,
       _nowProvider = nowProvider ?? DateTime.now;

  final SavingsRepository _repository;
  final DateTime? Function() _nowProvider;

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
      await _repository.load();
      _recompute();
    } catch (e) {
      _error = 'Failed to load savings data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _recompute() {
    _stats = _repository.computeStats(referenceDate: todayDate);
  }

  /// Logs today's savings from the interactive panel.
  Future<void> logTodaySavings(
    double amount, {
    String? note,
    bool accumulate = false,
  }) async {
    final targetDay = todayDay;
    await _repository.logSavings(
      dayNumber: targetDay.dayNumber,
      amount: amount,
      note: note,
      accumulate: accumulate,
      referenceDate: todayDate,
    );
    _recompute();
    notifyListeners();
  }

  /// Marks today's suggested target as saved in one tap.
  Future<void> completeTodayTarget() async {
    final targetDay = todayDay;
    await _repository.logSavings(
      dayNumber: targetDay.dayNumber,
      amount: targetDay.targetAmount,
      accumulate: false,
      referenceDate: todayDate,
    );
    _recompute();
    notifyListeners();
  }

  /// Toggles any editable day (today or future) between saved and unsaved.
  Future<void> toggleDay(int dayNumber) async {
    final changed = await _repository.toggleDay(
      dayNumber,
      referenceDate: todayDate,
    );
    if (!changed) return;
    _recompute();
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
    notifyListeners();
  }

  /// Applies a new challenge configuration from the Calculator tab.
  Future<void> applyChallengeConfig(
    ChallengeConfig newConfig, {
    bool resetProgress = false,
  }) async {
    await _repository.applyConfig(newConfig, resetProgress: resetProgress);
    _recompute();
    notifyListeners();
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
    notifyListeners();
  }
}
