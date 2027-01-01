import 'savings_withdrawal.dart';

/// Aggregated savings metrics for a single calendar month.
class MonthlySummary {
  const MonthlySummary({
    required this.year,
    required this.month,
    required this.monthName,
    required this.targetAmount,
    required this.savedAmount,
    required this.daysCompleted,
    required this.totalDays,
  });

  final int year;
  final int month;
  final String monthName;
  final double targetAmount;
  final double savedAmount;
  final int daysCompleted;
  final int totalDays;

  double get remainingAmount =>
      (targetAmount - savedAmount).clamp(0, double.infinity);

  double get completionRate =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
}

/// Overall dashboard statistics for the 365-day savings tracker.
class SavingsStats {
  const SavingsStats({
    required this.totalGoal,
    required this.totalSaved,
    required this.grossSaved,
    required this.totalWithdrawn,
    required this.daysCompleted,
    required this.totalDays,
    required this.currentStreak,
    required this.longestStreak,
    required this.monthlySummaries,
    required this.cumulativeByDay,
    required this.withdrawals,
  });

  final double totalGoal;
  final double totalSaved;
  final double grossSaved;
  final double totalWithdrawn;
  final int daysCompleted;
  final int totalDays;
  final int currentStreak;
  final int longestStreak;
  final List<MonthlySummary> monthlySummaries;
  final Map<int, double> cumulativeByDay;
  final List<SavingsWithdrawal> withdrawals;

  double get remaining => (totalGoal - totalSaved).clamp(0, double.infinity);

  double get progressRate =>
      totalGoal > 0 ? (totalSaved / totalGoal).clamp(0.0, 1.0) : 0.0;
}
