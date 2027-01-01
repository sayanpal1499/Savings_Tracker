import 'package:flutter_test/flutter_test.dart';
import 'package:savings_tracker/data/repositories/savings_repository.dart';
import 'package:savings_tracker/data/services/local_storage_service.dart';
import 'package:savings_tracker/data/services/notification_service.dart';
import 'package:savings_tracker/domain/models/challenge_config.dart';
import 'package:savings_tracker/domain/models/day_record.dart';
import 'package:savings_tracker/domain/models/multi_plan_store.dart';
import 'package:savings_tracker/domain/models/savings_day.dart';
import 'package:savings_tracker/domain/models/savings_plan.dart';
import 'package:savings_tracker/domain/models/savings_state.dart';
import 'package:savings_tracker/domain/models/savings_withdrawal.dart';
import 'package:savings_tracker/domain/services/savings_allocator.dart';
import 'package:savings_tracker/ui/features/savings/view_models/savings_view_model.dart';

class _TestStorage implements SavingsStorage {
  MultiPlanStore? _multiV3;
  SavingsState? _stateV2;
  List<SavingsDay>? _days;
  ChallengeConfig? _config;
  List<SavingsWithdrawal> _withdrawals = [];
  bool _remindersEnabled = true;

  @override
  Future<MultiPlanStore?> loadMultiPlanStore() async => _multiV3;

  @override
  Future<void> saveMultiPlanStore(MultiPlanStore store) async =>
      _multiV3 = store;

  @override
  Future<SavingsState?> loadStateV2() async => _stateV2;

  @override
  Future<void> saveStateV2(SavingsState state) async => _stateV2 = state;

  @override
  Future<List<SavingsDay>?> loadDays() async => _days;

  @override
  Future<void> saveDays(List<SavingsDay> days) async => _days = List.of(days);

  @override
  Future<ChallengeConfig?> loadConfig() async => _config;

  @override
  Future<void> saveConfig(ChallengeConfig config) async => _config = config;

  @override
  Future<List<SavingsWithdrawal>> loadWithdrawals() async =>
      List.of(_withdrawals);

  @override
  Future<void> saveWithdrawals(List<SavingsWithdrawal> withdrawals) async =>
      _withdrawals = List.of(withdrawals);

  @override
  Future<bool> loadRemindersEnabled() async => _remindersEnabled;

  @override
  Future<void> saveRemindersEnabled(bool enabled) async =>
      _remindersEnabled = enabled;
}

class _CountingReminderScheduler implements SavingsReminderScheduler {
  int syncCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<void> syncHourlyReminders({
    required List<SavingsDay> days,
    required SavingsDay todayDay,
    required Set<DateTime> coveredDates,
    required bool enabled,
    DateTime? nowOverride,
  }) async {
    syncCount++;
  }
}

SavingsState _freshClassicState(SavingsAllocator allocator) {
  final plan = SavingsPlan.classic2027();
  return SavingsState(
    plan: plan,
    tiles: allocator.generateTilesForPlan(plan),
    records: const [],
    deposits: const [],
    withdrawals: const [],
    lastProcessedDate: DateTime(2027, 1, 1),
  );
}

void main() {
  const allocator = SavingsAllocator();

  group('Acceptance tests (classic ascending plan)', () {
    test('1. 365 used on day 1 -> Day 2: 365, split -> 182 today, 183 tomorrow, goal 66,795', () {
      var state = _freshClassicState(allocator);
      final day1 = DateTime(2027, 1, 1);
      final day2 = DateTime(2027, 1, 2);
      final day3 = DateTime(2027, 1, 3);

      final p1 = allocator.planDeposit(state: state, date: day1, amountPaise: 36500);
      expect(p1.isExactMatch, isTrue);
      state = allocator.applyExact(state: state, allocation: p1.exactOption!, depositDate: day1);

      final p2 = allocator.planDeposit(state: state, date: day2, amountPaise: 36500);
      expect(p2.isExactMatch, isFalse);
      expect(p2.valueAlreadyUsed, isTrue);
      expect(p2.splitOption, isNotNull);
      expect(p2.splitOption!.firstTile.valuePaise, 18200);
      expect(p2.splitOption!.firstDate, day2);
      expect(p2.splitOption!.secondTile.valuePaise, 18300);
      expect(p2.splitOption!.secondDate, day3);

      state = allocator.applySplit(state: state, allocation: p2.splitOption!, depositDate: day2);
      expect(state.totalGoalPaise, 6679500);
      expect(state.extraPaise, 0);
      expect(state.totalSavedPaise, 73000);
    });

    test('2. 365 used on day 1 -> Day 2: 365, additional -> Tile 364, extra 1, goal 66,796', () {
      var state = _freshClassicState(allocator);
      final day1 = DateTime(2027, 1, 1);
      final day2 = DateTime(2027, 1, 2);

      final p1 = allocator.planDeposit(state: state, date: day1, amountPaise: 36500);
      state = allocator.applyExact(state: state, allocation: p1.exactOption!, depositDate: day1);

      final p2 = allocator.planDeposit(state: state, date: day2, amountPaise: 36500);
      expect(p2.additionalOption, isNotNull);
      expect(p2.additionalOption!.tile.valuePaise, 36400);
      expect(p2.additionalOption!.extraPaise, 100);

      state = allocator.applyAdditional(
        state: state,
        allocation: p2.additionalOption!,
        depositDate: day2,
      );
      expect(state.extraPaise, 100);
      expect(state.totalGoalPaise, 6679600);
    });

    test('3. 182 and 183 used -> Split 365 -> 181 + 184', () {
      var state = _freshClassicState(allocator);
      final day1 = DateTime(2027, 1, 1);
      final day2 = DateTime(2027, 1, 2);
      final day3 = DateTime(2027, 1, 3);
      final day4 = DateTime(2027, 1, 4);

      // Use 365, 182, 183 on days 1..3
      for (final (d, amt) in [(day1, 36500), (day2, 18200), (day3, 18300)]) {
        final p = allocator.planDeposit(state: state, date: d, amountPaise: amt);
        state = allocator.applyExact(state: state, allocation: p.exactOption!, depositDate: d);
      }

      final p4 = allocator.planDeposit(state: state, date: day4, amountPaise: 36500);
      expect(p4.splitOption, isNotNull);
      expect(p4.splitOption!.firstTile.valuePaise, 18100);
      expect(p4.splitOption!.secondTile.valuePaise, 18400);
    });

    test('4. 182 unused once -> Split 364 -> 181 + 183, never 182 twice', () {
      var state = _freshClassicState(allocator);
      final day1 = DateTime(2027, 1, 1);
      final day2 = DateTime(2027, 1, 2);

      // Mark 364 used on day 1 so 364 triggers split on day 2
      final p1 = allocator.planDeposit(state: state, date: day1, amountPaise: 36400);
      state = allocator.applyExact(state: state, allocation: p1.exactOption!, depositDate: day1);

      final p2 = allocator.planDeposit(state: state, date: day2, amountPaise: 36400);
      expect(p2.splitOption, isNotNull);
      expect(p2.splitOption!.firstTile.id != p2.splitOption!.secondTile.id, isTrue);
      expect(p2.splitOption!.firstTile.valuePaise, 18100);
      expect(p2.splitOption!.secondTile.valuePaise, 18300);
    });

    test('5. Extra 100, tiles 1-50 used, 100 unused -> Missed day -> Tile 100, extra 0', () {
      var state = _freshClassicState(allocator);
      // Mark tiles 1..50 used on Jan 1..Feb 19
      for (var i = 1; i <= 50; i++) {
        final d = DateTime(2027, 1, 1).add(Duration(days: i - 1));
        final p = allocator.planDeposit(state: state, date: d, amountPaise: i * 100);
        state = allocator.applyExact(state: state, allocation: p.exactOption!, depositDate: d);
      }
      // Add ₹100 to extra
      state = allocator.applyExtraOnly(
        state: state,
        amountPaise: 10000,
        depositDate: DateTime(2027, 2, 19),
      );
      expect(state.extraPaise, 10000);

      // Day 51 (Feb 20) missed; today is Feb 21
      final res = allocator.runCatchUp(state: state, today: DateTime(2027, 2, 21));
      expect(res.coveredRecords.length, 1);
      expect(res.coveredRecords.first.tileId, 'tile_100');
      expect(res.coveredRecords.first.status, DayRecordStatus.paid);
      expect(res.coveredRecords.first.source, DayRecordSource.auto);
      expect(res.state.extraPaise, 0);
    });

    test('6. Extra 365, tile 365 used -> Missed day -> Tile 364, extra 1', () {
      var state = _freshClassicState(allocator);
      final day1 = DateTime(2027, 1, 1);
      final p1 = allocator.planDeposit(state: state, date: day1, amountPaise: 36500);
      state = allocator.applyExact(state: state, allocation: p1.exactOption!, depositDate: day1);

      state = allocator.applyExtraOnly(
        state: state,
        amountPaise: 36500,
        depositDate: day1,
      );

      // Day 2 missed; today is Day 3
      final res = allocator.runCatchUp(state: state, today: DateTime(2027, 1, 3));
      expect(res.coveredRecords.length, 1);
      expect(res.coveredRecords.first.tileId, 'tile_364');
      expect(res.coveredRecords.first.status, DayRecordStatus.paid);
      expect(res.state.extraPaise, 100);
    });

    test('7. Extra 0 -> Missed day -> Smallest unused tile owed, balance negative, totalSaved unchanged', () {
      final state = _freshClassicState(allocator);
      final beforeSaved = state.totalSavedPaise;

      // Day 1 missed; today is Day 2
      final res = allocator.runCatchUp(state: state, today: DateTime(2027, 1, 2));
      expect(res.coveredRecords.length, 1);
      expect(res.coveredRecords.first.tileId, 'tile_1');
      expect(res.coveredRecords.first.status, DayRecordStatus.owed);
      expect(res.coveredRecords.first.owedPaise, 100);
      expect(res.state.balancePaise, -100);
      expect(res.state.totalSavedPaise, beforeSaved);
    });

    test('8. Catch-up already run -> Run again -> No change', () {
      final state = _freshClassicState(allocator);
      final first = allocator.runCatchUp(state: state, today: DateTime(2027, 1, 3));
      expect(first.coveredRecords.length, 2);

      final second = allocator.runCatchUp(state: first.state, today: DateTime(2027, 1, 3));
      expect(second.coveredRecords, isEmpty);
      expect(second.state.records.length, first.state.records.length);
      expect(second.state.balancePaise, first.state.balancePaise);
    });
  });

  group('Custom plan tile generation & bug fixes', () {
    test('Equal custom plan: ₹10,000 over 304 days -> 272 tiles of ₹33 and 32 tiles of ₹32', () {
      final plan = SavingsPlan(
        id: 'custom_eq',
        name: 'Laptop Fund',
        startDate: DateTime(2027, 3, 1),
        endDate: DateTime(2027, 12, 29), // 304 days
        goalPaise: 1000000,
        style: PlanStyle.equal,
      );
      expect(plan.totalDays, 304);
      final tiles = allocator.generateTilesForPlan(plan);
      expect(tiles.length, 304);
      expect(tiles.where((t) => t.valuePaise == 3300).length, 272);
      expect(tiles.where((t) => t.valuePaise == 3200).length, 32);
      expect(tiles.fold<int>(0, (s, t) => s + t.valuePaise), 1000000);
    });

    test('Rising and Falling custom plans sum to exact goal', () {
      final risingPlan = SavingsPlan(
        id: 'custom_rise',
        name: 'Trip',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 3, 31), // 90 days
        goalPaise: 500000, // ₹5,000
        style: PlanStyle.rising,
      );
      final rising = allocator.generateTilesForPlan(risingPlan);
      expect(rising.length, 90);
      expect(rising.fold<int>(0, (s, t) => s + t.valuePaise), 500000);
      expect(rising.first.valuePaise <= rising.last.valuePaise, isTrue);

      final falling = allocator.generateTilesForPlan(
        risingPlan.copyWith(style: PlanStyle.falling),
      );
      expect(falling.first.valuePaise, rising.last.valuePaise);
      expect(falling.last.valuePaise, rising.first.valuePaise);
    });

    test('Bug fixes: before start date returns false, applyConfig starts clean & re-syncs reminders', () async {
      final scheduler = _CountingReminderScheduler();
      final repo = SavingsRepository(storage: _TestStorage());
      final vm = SavingsViewModel(
        repository: repo,
        reminderScheduler: scheduler,
        nowProvider: () => DateTime(2026, 12, 31), // Before 2027-01-01 start!
      );
      await vm.initialize();

      // Bug 2: logging before start date returns false
      expect(await vm.logTodaySavings(100), isFalse);
      expect(repo.state.deposits, isEmpty);

      // Bug 3 & 4: applying a new config does not copy old records and re-syncs reminders
      final syncBefore = scheduler.syncCount;
      await vm.applyChallengeConfig(
        ChallengeConfig(
          type: ChallengeType.fixed,
          fixedDailyAmount: 50,
          startDate: DateTime(2026, 12, 31),
        ),
      );
      expect(scheduler.syncCount, greaterThan(syncBefore));
      expect(repo.state.records, isEmpty);
      expect(repo.state.tiles.first.valuePaise, 5000);
    });
  });
}
