import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/challenge_config.dart';
import '../../domain/models/savings_day.dart';
import '../../domain/models/savings_withdrawal.dart';

/// Persistence contract for storing and loading savings tracker state.
abstract class SavingsStorage {
  Future<List<SavingsDay>?> loadDays();
  Future<void> saveDays(List<SavingsDay> days);
  Future<ChallengeConfig?> loadConfig();
  Future<void> saveConfig(ChallengeConfig config);
  Future<List<SavingsWithdrawal>> loadWithdrawals();
  Future<void> saveWithdrawals(List<SavingsWithdrawal> withdrawals);
  Future<bool> loadRemindersEnabled();
  Future<void> saveRemindersEnabled(bool enabled);
}

/// [SavingsStorage] backed by `SharedPreferences`.
class LocalStorageService implements SavingsStorage {
  static const _daysKey = 'savings_tracker_days_v1';
  static const _configKey = 'savings_tracker_config_v1';
  static const _withdrawalsKey = 'savings_tracker_withdrawals_v1';
  static const _remindersEnabledKey = 'savings_tracker_reminders_enabled_v1';

  @override
  Future<List<SavingsDay>?> loadDays() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_daysKey);
    if (raw == null || raw.isEmpty) return null;

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => SavingsDay.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveDays(List<SavingsDay> days) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(days.map((d) => d.toJson()).toList());
    await prefs.setString(_daysKey, encoded);
  }

  @override
  Future<ChallengeConfig?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) return null;

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return ChallengeConfig.fromJson(decoded);
  }

  @override
  Future<void> saveConfig(ChallengeConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(config.toJson()));
  }

  @override
  Future<List<SavingsWithdrawal>> loadWithdrawals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_withdrawalsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => SavingsWithdrawal.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveWithdrawals(List<SavingsWithdrawal> withdrawals) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(withdrawals.map((w) => w.toJson()).toList());
    await prefs.setString(_withdrawalsKey, encoded);
  }

  @override
  Future<bool> loadRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_remindersEnabledKey) ?? true;
  }

  @override
  Future<void> saveRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_remindersEnabledKey, enabled);
  }
}
