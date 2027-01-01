import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
import '../../savings/view_models/savings_view_model.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/savings_heatmap_card.dart';
import '../widgets/today_savings_panel.dart';

/// Main overview screen featuring total savings, Today's interactive panel,
/// the daily track heatmap, and monthly breakdown.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.onNavigateToGrid,
  });

  final SavingsViewModel viewModel;
  final VoidCallback onNavigateToGrid;

  @override
  Widget build(BuildContext context) {
    final stats = viewModel.stats;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _HeroSummaryCard(
          totalSaved: stats.totalSaved,
          totalGoal: stats.totalGoal,
          remaining: stats.remaining,
          daysCompleted: stats.daysCompleted,
          totalDays: stats.totalDays,
          progressRate: stats.progressRate,
          currentStreak: stats.currentStreak,
        ),
        const SizedBox(height: 16),
        TodaySavingsPanel(
          todayDay: viewModel.todayDay,
          onLogSavings: viewModel.logTodaySavings,
          onCompleteTarget: viewModel.completeTodayTarget,
        ),
        const SizedBox(height: 16),
        SavingsHeatmapCard(
          days: viewModel.days,
          onViewAllTap: onNavigateToGrid,
          onTapDay: (day) {
            showDayDetailSheet(
              context: context,
              day: day,
              onSave:
                  ({
                    required savedAmount,
                    required isSaved,
                    required note,
                  }) async {
                    await viewModel.updateDay(
                      day.dayNumber,
                      savedAmount: savedAmount,
                      isSaved: isSaved,
                      note: note,
                    );
                  },
            );
          },
        ),
        const SizedBox(height: 16),
        MonthlyBreakdownCard(summaries: stats.monthlySummaries),
      ],
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.totalSaved,
    required this.totalGoal,
    required this.remaining,
    required this.daysCompleted,
    required this.totalDays,
    required this.progressRate,
    required this.currentStreak,
  });

  final double totalSaved;
  final double totalGoal;
  final double remaining;
  final int daysCompleted;
  final int totalDays;
  final double progressRate;
  final int currentStreak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.forestDark, AppColors.emerald],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'TOTAL SAVINGS',
                style: TextStyle(
                  color: AppColors.mintSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 14,
                      color: AppColors.amberAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$currentStreak day streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.currency(totalSaved),
            key: const Key('hero_total_saved'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'of ${AppFormatters.currency(totalGoal)} goal • ${AppFormatters.percent(progressRate)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressRate,
              minHeight: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation(AppColors.mintSoft),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatPill(
                label: 'REMAINING',
                value: AppFormatters.currency(remaining),
              ),
              const SizedBox(width: 12),
              _StatPill(
                label: 'DAYS DONE',
                value: '$daysCompleted / $totalDays',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.mintSurface,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
