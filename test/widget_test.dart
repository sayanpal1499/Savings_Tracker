import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savings_tracker/data/repositories/savings_repository.dart';
import 'package:savings_tracker/data/services/local_storage_service.dart';
import 'package:savings_tracker/data/services/notification_service.dart';
import 'package:savings_tracker/domain/models/challenge_config.dart';
import 'package:savings_tracker/domain/models/savings_day.dart';
import 'package:savings_tracker/domain/models/savings_withdrawal.dart';
import 'package:savings_tracker/main.dart';
import 'package:savings_tracker/ui/features/savings/view_models/savings_view_model.dart';

class _InMemoryStorage implements SavingsStorage {
  List<SavingsDay>? _days;
  ChallengeConfig? _config;
  List<SavingsWithdrawal> _withdrawals = [];
  bool _remindersEnabled = true;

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
    expect(find.text('How much did you save today?'), findsOneWidget);
    expect(find.byKey(const Key('hero_total_saved')), findsOneWidget);
    expect(find.text('₹0'), findsOneWidget);
    expect(find.text('0 / 365'), findsOneWidget);

    // Log ₹150 today via the interactive panel
    await tester.enterText(find.byKey(const Key('today_amount_field')), '150');
    final logBtn = find.byKey(const Key('log_today_savings_btn'));
    await tester.ensureVisible(logBtn);
    await tester.pumpAndSettle();
    await tester.tap(logBtn);
    await tester.pumpAndSettle();

    expect(find.text('Saved ₹150'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('₹150'), findsOneWidget);
    expect(find.text('1 / 365'), findsOneWidget);

    // Navigate across all bottom tabs
    await tester.tap(find.text('1-365 Grid'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 365 days crossed off'), findsOneWidget);

    await tester.tap(find.text('Tracker'));
    await tester.pumpAndSettle();
    expect(find.text('Day 1'), findsOneWidget);

    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();
    expect(find.text('Goal Savings Calculator'), findsOneWidget);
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

    // Tap today's tile in 1-365 Grid
    await tester.tap(find.text('1-365 Grid'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('D1'));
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

  test('Logging a future target amount today dynamically swaps targets', () async {
    final repo = SavingsRepository(storage: _InMemoryStorage());
    await repo.load();

    final today = DateTime(2027, 1, 1); // Day 1 (target ₹1)
    expect(repo.days[0].targetAmount, 1);
    expect(repo.days[364].targetAmount, 365);

    // User saves ₹365 on Day 1
    await repo.logSavings(dayNumber: 1, amount: 365, referenceDate: today);

    expect(repo.days[0].isSaved, isTrue);
    expect(repo.days[0].savedAmount, 365);
    expect(repo.days[0].targetAmount, 365);
    // Day 365 now holds Day 1's old ₹1 target
    expect(repo.days[364].isSaved, isFalse);
    expect(repo.days[364].targetAmount, 1);

    // Total 365-day goal stays exactly ₹66,795
    final stats = repo.computeStats(referenceDate: today);
    expect(stats.totalGoal, 66795);
    expect(stats.totalSaved, 365);
  });

  test('Existing saved day with mismatched target reconciles on load', () async {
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
    await repo.load();

    // D1 target becomes 365, D365 target becomes 1
    expect(repo.days[0].targetAmount, 365);
    expect(repo.days[0].savedAmount, 365);
    expect(repo.days[364].targetAmount, 1);
    expect(repo.days[364].isSaved, isFalse);
  });
}
