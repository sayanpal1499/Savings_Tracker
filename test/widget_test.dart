import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savings_tracker/data/repositories/savings_repository.dart';
import 'package:savings_tracker/data/services/local_storage_service.dart';
import 'package:savings_tracker/data/services/notification_service.dart';
import 'package:savings_tracker/domain/models/challenge_config.dart';
import 'package:savings_tracker/domain/models/multi_plan_store.dart';
import 'package:savings_tracker/domain/models/savings_day.dart';
import 'package:savings_tracker/domain/models/savings_plan.dart';
import 'package:savings_tracker/domain/models/savings_state.dart';
import 'package:savings_tracker/domain/models/savings_withdrawal.dart';
import 'package:savings_tracker/main.dart';
import 'package:savings_tracker/ui/features/savings/view_models/savings_view_model.dart';

class _InMemoryStorage implements SavingsStorage {
  MultiPlanStore? _multiV3;
  SavingsState? _stateV2;
  List<SavingsDay>? _days;
  ChallengeConfig? _config;
  List<SavingsWithdrawal> _withdrawals = [];
  bool _remindersEnabled = true;

  @override
  Future<MultiPlanStore?> loadMultiPlanStore() async => _multiV3;

  @override
  Future<void> saveMultiPlanStore(MultiPlanStore store) async {
    _multiV3 = store;
  }

  @override
  Future<SavingsState?> loadStateV2() async => _stateV2;

  @override
  Future<void> saveStateV2(SavingsState state) async {
    _stateV2 = state;
  }

  @override
  Future<ChallengeConfig?> loadConfig() async => _config;

  @override
  Future<List<SavingsDay>?> loadDays() async => _days;

  @override
  Future<void> saveConfig(ChallengeConfig config) async {
    _config = config;
  }

  @override
  Future<void> saveDays(List<SavingsDay> days) async {
    _days = List.of(days);
  }

  @override
  Future<List<SavingsWithdrawal>> loadWithdrawals() async =>
      List.of(_withdrawals);

  @override
  Future<void> saveWithdrawals(List<SavingsWithdrawal> withdrawals) async {
    _withdrawals = List.of(withdrawals);
  }

  @override
  Future<bool> loadRemindersEnabled() async => _remindersEnabled;

  @override
  Future<void> saveRemindersEnabled(bool enabled) async {
    _remindersEnabled = enabled;
  }
}

class _FakeReminderScheduler implements SavingsReminderScheduler {
  bool? lastTodaySaved;
  bool lastEnabled = true;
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
    lastTodaySaved = todayDay.isSaved;
    lastEnabled = enabled;
  }
}

void main() {
  test('365-day default 2027 challenge matches Excel totals', () async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load();

    final stats = repo.computeStats(referenceDate: DateTime(2027, 1, 1));
    expect(stats.totalDays, 365);
    expect(stats.totalGoal, 66795);
    expect(stats.totalSaved, 0);
    expect(stats.monthlySummaries.length, 12);
    expect(stats.monthlySummaries.first.targetAmount, 496); // January
    expect(stats.monthlySummaries[1].targetAmount, 1274); // February
    expect(stats.monthlySummaries.last.targetAmount, 10850); // December
  });

  testWidgets('Interactive Today panel logs savings and updates total', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 1),
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Initial state on Dashboard
    expect(find.byKey(const Key('hero_total_saved')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('hero_total_saved')),
        matching: find.text('₹0'),
      ),
      findsOneWidget,
    );
    expect(find.text('0 / 365'), findsOneWidget);

    // Scroll down to Today's Savings Panel
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('How much did you save today?'), findsOneWidget);

    // Log ₹150 today via the interactive panel (opens preview confirmation dialog)
    await tester.enterText(find.byKey(const Key('today_amount_field')), '150');
    final logBtn = find.byKey(const Key('log_today_savings_btn'));
    await tester.ensureVisible(logBtn);
    await tester.pumpAndSettle();
    await tester.tap(logBtn);
    await tester.pumpAndSettle();

    expect(find.text('Confirm Today\'s Savings'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deposit_confirm_exact_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Saved ₹150'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('₹150'), findsOneWidget);
    expect(find.text('1 / 365'), findsOneWidget);

    // Navigate across all bottom tabs
    await tester.tap(find.text('Grid'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 365 tiles paid'), findsOneWidget);

    await tester.tap(find.text('Tracker'));
    await tester.pumpAndSettle();
    expect(find.text('Day 1'), findsOneWidget);

    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();
    expect(find.text('Create Custom Savings Plan'), findsOneWidget);
  });

  test('Past and upcoming days are locked; only today is editable', () async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load();

    // Suppose today is Jan 5, 2027 (Day 5)
    final today = DateTime(2027, 1, 5);

    // Past days (Days 1..4) cannot be toggled, logged, or updated
    expect(await repo.toggleDay(1, referenceDate: today), isFalse);
    expect(
      await repo.logSavings(dayNumber: 2, amount: 50, referenceDate: today),
      isFalse,
    );
    expect(
      await repo.updateDay(3, savedAmount: 100, isSaved: true, referenceDate: today),
      isFalse,
    );
    expect(repo.days[0].isSaved, isFalse);
    expect(repo.days[1].isSaved, isFalse);
    expect(repo.days[2].isSaved, isFalse);

    // Upcoming days (Day 6+) are also locked
    expect(await repo.toggleDay(6, referenceDate: today), isFalse);
    expect(
      await repo.logSavings(dayNumber: 10, amount: 50, referenceDate: today),
      isFalse,
    );
    expect(repo.days[5].isSaved, isFalse);
    expect(repo.days[9].isSaved, isFalse);

    // Only Today (Day 5) is editable
    expect(await repo.toggleDay(5, referenceDate: today), isTrue);
    expect(repo.days[4].isSaved, isTrue);
  });

  testWidgets('Tapping a past or upcoming day in Tracker opens locked sheet', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 3), // Day 3 is today
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tracker'));
    await tester.pumpAndSettle();

    // Tap Day 1 (past day)
    await tester.tap(find.text('Day 1'));
    await tester.pumpAndSettle();

    expect(
      find.text('View-only record — log today\'s savings from the Dashboard.'),
      findsOneWidget,
    );
    expect(find.text('Close'), findsOneWidget);
    expect(find.text('Save Changes'), findsNothing);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tap Day 4 (upcoming day)
    await tester.tap(find.text('Day 4'));
    await tester.pumpAndSettle();

    expect(
      find.text('View-only record — log today\'s savings from the Dashboard.'),
      findsOneWidget,
    );
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('Tapping today in Grid or Tracker does not reset saved amount', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 1),
    );
    await vm.initialize();
    await vm.logTodaySavings(150);

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Tap tile #1 in Grid
    await tester.tap(find.text('Grid'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1'));
    await tester.pumpAndSettle();

    expect(
      find.text('View-only record — log today\'s savings from the Dashboard.'),
      findsOneWidget,
    );
    expect(vm.todayDay.isSaved, isTrue);
    expect(vm.todayDay.savedAmount, 150);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tap today's row in Daily Tracker
    await tester.tap(find.text('Tracker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day 1'));
    await tester.pumpAndSettle();

    expect(
      find.text('View-only record — log today\'s savings from the Dashboard.'),
      findsOneWidget,
    );
    expect(vm.todayDay.isSaved, isTrue);
    expect(vm.todayDay.savedAmount, 150);
  });

  test('Withdrawing from savings updates net balance and records reason', () async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load();

    final today = DateTime(2027, 1, 1);
    await repo.logSavings(dayNumber: 1, amount: 500, referenceDate: today);

    // Cannot withdraw more than available
    expect(
      await repo.withdrawFromSavings(
        amount: 600,
        reason: 'Too much',
        date: today,
      ),
      isFalse,
    );

    // Valid withdrawal
    expect(
      await repo.withdrawFromSavings(
        amount: 200,
        reason: 'Medical emergency',
        category: 'Medical',
        date: today,
      ),
      isTrue,
    );

    final stats = repo.computeStats(referenceDate: today);
    expect(stats.grossSaved, 500);
    expect(stats.totalWithdrawn, 200);
    expect(stats.totalSaved, 300);
    expect(stats.withdrawals.length, 1);
    expect(stats.withdrawals.first.reason, 'Medical emergency');
    expect(stats.withdrawals.first.category, 'Medical');
  });

  testWidgets('Withdrawal window shows live impact and updates net savings', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 1),
    );
    await vm.initialize();
    await vm.logTodaySavings(500);

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Open Withdrawal window from Hero card
    await tester.tap(find.byKey(const Key('hero_withdraw_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Withdraw from Savings'), findsOneWidget);
    expect(find.text('IMPACT PREVIEW'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('withdraw_amount_field')), '200');
    await tester.enterText(
      find.byKey(const Key('withdraw_reason_field')),
      'Pharmacy bill',
    );
    await tester.pumpAndSettle();

    expect(find.text('₹500 → ₹300'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('confirm_withdraw_btn')));
    await tester.tap(find.byKey(const Key('confirm_withdraw_btn')));
    await tester.pumpAndSettle();

    expect(vm.stats.totalSaved, 300);
    expect(vm.stats.totalWithdrawn, 200);
  });

  testWidgets('Hourly reminders pause for today once savings are logged', (
    WidgetTester tester,
  ) async {
    final scheduler = _FakeReminderScheduler();
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: scheduler,
      nowProvider: () => DateTime(2027, 1, 1, 10, 0),
    );
    await vm.initialize();

    expect(vm.isTodayReminderPaused, isFalse);
    expect(scheduler.lastTodaySaved, isFalse);

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Open reminders sheet before logging
    await tester.tap(find.byKey(const Key('reminders_bell_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Active — you\'ll be reminded every hour until you log today\'s savings.',
      ),
      findsOneWidget,
    );
    Navigator.of(tester.element(find.text('Hourly Savings Reminders'))).pop();
    await tester.pumpAndSettle();

    // Log today's savings -> reminders pause for today
    await vm.completeTodayTarget();
    await tester.pumpAndSettle();

    expect(vm.isTodayReminderPaused, isTrue);
    expect(scheduler.lastTodaySaved, isTrue);

    await tester.tap(find.byKey(const Key('reminders_bell_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Paused for today — you\'ve already logged today\'s savings! Reminders resume tomorrow.',
      ),
      findsOneWidget,
    );
  });

  test('Logging ₹365 on Day 1 marks tile 365 without duplicating it', () async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load(referenceDate: DateTime(2027, 1, 1));

    final today = DateTime(2027, 1, 1);
    await repo.logSavings(dayNumber: 1, amount: 365, referenceDate: today);

    expect(repo.state.records.length, 1);
    expect(repo.state.records.first.tileId, 'tile_365');
    expect(repo.state.unusedTiles.any((t) => t.id == 'tile_365'), isFalse);
    expect(repo.state.unusedTiles.any((t) => t.id == 'tile_1'), isTrue);

    final stats = repo.computeStats(referenceDate: today);
    expect(stats.totalGoal, 66795);
    expect(stats.totalSaved, 365);
  });

  test('Existing v1 saved data migrates cleanly to v2 preserving backup', () async {
    final storage = _InMemoryStorage();
    final initialDays = List<SavingsDay>.generate(365, (i) {
      final dayNum = i + 1;
      return SavingsDay(
        dayNumber: dayNum,
        date: DateTime(2027, 1, 1).add(Duration(days: i)),
        targetAmount: dayNum.toDouble(),
        savedAmount: dayNum == 1 ? 365 : 0,
        isSaved: dayNum == 1,
      );
    });
    await storage.saveDays(initialDays);

    final repo = SavingsRepository(storage: storage);
    await repo.load(referenceDate: DateTime(2027, 1, 5));

    // Migrated: D1 marked tile_365, tile_1 still unused, lastProcessedDate = upgradeDate
    expect(repo.state.records.length, 1);
    expect(repo.state.records.first.tileId, 'tile_365');
    expect(repo.state.unusedTiles.any((t) => t.id == 'tile_1'), isTrue);
    expect(repo.state.lastProcessedDate, DateTime(2027, 1, 5));
    // Old v1 backup still intact
    expect(await storage.loadDays(), isNotNull);
  });

  testWidgets('Duplicate amount opens Split / Additional dialog and saves on confirm', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load(referenceDate: DateTime(2027, 1, 1));
    // Mark ₹365 used on Day 1
    await repo.logSavings(
      dayNumber: 1,
      amount: 365,
      referenceDate: DateTime(2027, 1, 1),
    );

    // Now it's Day 2
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 2),
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('today_amount_field')), '365');
    final logBtn = find.byKey(const Key('log_today_savings_btn'));
    await tester.ensureVisible(logBtn);
    await tester.pumpAndSettle();
    await tester.tap(logBtn);
    await tester.pumpAndSettle();

    // Dialog shows duplicate message + Split and Additional options
    expect(find.text('You have already saved ₹365'), findsOneWidget);
    expect(find.byKey(const Key('deposit_split_option')), findsOneWidget);
    expect(find.byKey(const Key('deposit_additional_option')), findsOneWidget);

    // Cancel saves nothing
    await tester.tap(find.byKey(const Key('deposit_cancel_btn')));
    await tester.pumpAndSettle();
    expect(repo.state.records.length, 1);

    // Re-open and choose Split (182 today, 183 tomorrow, goal stays 66,795)
    await tester.tap(logBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deposit_split_option')));
    await tester.pumpAndSettle();

    expect(repo.state.records.length, 3);
    expect(repo.state.totalGoalPaise, 6679500);
    expect(repo.state.totalSavedPaise, 73000);
  });

  testWidgets('Missed days catch-up shows summary dialog and Pay Back restores balance', (
    WidgetTester tester,
  ) async {
    final storage = _InMemoryStorage();
    // Initialize on Day 1 (Jan 1) so lastProcessedDate = Jan 1
    final initialRepo = SavingsRepository(storage: storage);
    await initialRepo.load(referenceDate: DateTime(2027, 1, 1));

    // Re-open on Day 3 (Jan 3): Jan 1 (₹1) and Jan 2 (₹2) were missed -> ₹3 owed
    final repo = SavingsRepository(storage: storage);
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 3),
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Catch-up summary dialog appears automatically
    expect(find.text('Missed Days Covered'), findsOneWidget);
    await tester.tap(find.byKey(const Key('catch_up_ok_btn')));
    await tester.pumpAndSettle();

    // Negative balance (-₹3) and Pay Back button visible
    expect(vm.balancePaise, -300);
    expect(find.byKey(const Key('hero_pay_back_btn')), findsOneWidget);

    // Pay back ₹3 -> clears both owed records oldest-first
    await tester.tap(find.byKey(const Key('hero_pay_back_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_pay_back_btn')));
    await tester.pumpAndSettle();

    expect(vm.balancePaise, 0);
    expect(vm.totalOwedPaise, 0);
    expect(find.byKey(const Key('hero_pay_back_btn')), findsNothing);
  });

  test('Owed days break streak while paid auto days keep it', () async {
    final storage = _InMemoryStorage();
    final repo = SavingsRepository(storage: storage);
    await repo.load(referenceDate: DateTime(2027, 1, 1));

    // Save ₹1 on Day 1, plus ₹10 extra
    await repo.logSavings(dayNumber: 1, amount: 1, referenceDate: DateTime(2027, 1, 1));
    await repo.applyExtraOnlyDeposit(amountPaise: 1000, depositDate: DateTime(2027, 1, 1));

    // Miss Day 2 (covered from extra -> paid auto -> keeps streak = 2!)
    await repo.runCatchUp(today: DateTime(2027, 1, 3));
    expect(repo.computeStats(referenceDate: DateTime(2027, 1, 3)).currentStreak, 2);

    // Miss Day 3 with 0 extra left -> owed -> breaks streak = 0!
    await repo.runCatchUp(today: DateTime(2027, 1, 4));
    expect(repo.computeStats(referenceDate: DateTime(2027, 1, 4)).currentStreak, 0);
  });

  testWidgets('Custom plan builder asks confirmation and replaces active plan cleanly', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 1),
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('custom_plan_name_field')),
      'Laptop Fund',
    );
    await tester.enterText(
      find.byKey(const Key('custom_plan_goal_field')),
      '10000',
    );
    await tester.pumpAndSettle();

    final applyBtn = find.byKey(const Key('apply_custom_plan_btn'));
    await tester.ensureVisible(applyBtn);
    await tester.pumpAndSettle();
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();

    // Confirmation dialog appears before creating new plan
    expect(find.text('Add New Savings Plan?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_switch_plan_btn')));
    await tester.pumpAndSettle();

    expect(vm.plan.name, 'Laptop Fund');
    expect(vm.plan.goalPaise, 1000000);
    expect(vm.tiles.length, vm.plan.totalDays);
    expect(vm.tiles.length, isNot(365));
    expect(vm.allPlans.length, 2); // Previous plan preserved!
  });

  testWidgets('Future split day shows Covered badge in Tracker', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load(referenceDate: DateTime(2027, 1, 1));
    await repo.logSavings(
      dayNumber: 1,
      amount: 365,
      referenceDate: DateTime(2027, 1, 1),
    );
    final splitPlan = repo.planDeposit(
      date: DateTime(2027, 1, 2),
      amountPaise: 36500,
    );
    await repo.applySplitDeposit(
      allocation: splitPlan.splitOption!,
      depositDate: DateTime(2027, 1, 2),
    );

    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 2), // Day 3 is a future split day!
    );
    await vm.initialize();

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tracker'));
    await tester.pumpAndSettle();

    expect(find.text('Covered'), findsOneWidget);
    expect(find.text('Split'), findsNWidgets(2));
  });

  testWidgets('Multi-plan selector switches plans without losing logs and supports rename/delete', (
    WidgetTester tester,
  ) async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    final vm = SavingsViewModel(
      repository: repo,
      reminderScheduler: _FakeReminderScheduler(),
      nowProvider: () => DateTime(2027, 1, 1),
    );
    await vm.initialize();

    final firstPlanId = vm.activePlanId;
    await vm.logTodaySavings(100);
    expect(vm.stats.totalSaved, 100);

    // Add a second plan (365 to 1 Descending)
    await vm.applyCustomPlan(
      SavingsPlan(
        id: 'second_plan',
        name: '365 to 1 Challenge',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
        goalPaise: 6679500,
        style: PlanStyle.descending,
      ),
    );
    expect(vm.allPlans.length, 2);
    expect(vm.stats.totalSaved, 0);

    await tester.pumpWidget(SavingsTrackerApp(viewModel: vm));
    await tester.pumpAndSettle();

    expect(find.text('Savings Plans (2)'), findsOneWidget);

    // Switch back to Plan 1 via radio button -> Plan 1's ₹100 log is intact!
    await tester.tap(find.byKey(Key('plan_radio_$firstPlanId')));
    await tester.pumpAndSettle();
    expect(vm.activePlanId, firstPlanId);
    expect(vm.stats.totalSaved, 100);

    // Rename Plan 2
    await tester.tap(find.byKey(const Key('edit_plan_second_plan')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('rename_plan_field')),
      'Emergency Fund',
    );
    await tester.tap(find.byKey(const Key('confirm_rename_plan_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Emergency Fund'), findsOneWidget);

    // Delete Plan 2
    await tester.tap(find.byKey(const Key('delete_plan_second_plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_plan_btn')));
    await tester.pumpAndSettle();

    expect(vm.allPlans.length, 1);
    expect(vm.activePlanId, firstPlanId);
    expect(vm.stats.totalSaved, 100);
  });
}
