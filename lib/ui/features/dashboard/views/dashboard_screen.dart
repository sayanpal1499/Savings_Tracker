import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
import '../../../core/widgets/motion_primitives.dart';
import '../../savings/view_models/savings_view_model.dart';
import '../widgets/monthly_breakdown_card.dart';
import '../widgets/pay_back_sheet.dart';
import '../widgets/plan_selector_card.dart';
import '../widgets/savings_heatmap_card.dart';
import '../widgets/today_savings_panel.dart';
import '../widgets/withdrawal_sheet.dart';
import '../widgets/withdrawals_history_card.dart';

/// Main overview screen featuring total savings, Today's interactive panel,
/// the daily track heatmap, and monthly breakdown.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.onNavigateToGrid,
    required this.onNavigateToCalculator,
  });

  final SavingsViewModel viewModel;
  final VoidCallback onNavigateToGrid;
  final VoidCallback onNavigateToCalculator;

  void _openWithdrawalSheet(BuildContext context) {
    final stats = viewModel.stats;
    showWithdrawalSheet(
      context: context,
      availableBalance: stats.totalSaved,
      totalGoal: stats.totalGoal,
      totalDays: stats.totalDays,
      onConfirm: viewModel.withdrawFromSavings,
    );
  }

  void _openPayBackSheet(BuildContext context) {
    showPayBackSheet(
      context: context,
      totalOwedPaise: viewModel.totalOwedPaise,
      onConfirm: viewModel.payBackOwed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = viewModel.stats;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        StaggeredEntrance(
          index: 0,
          child: PlanSelectorCard(
            plans: viewModel.allPlans,
            activePlanId: viewModel.activePlanId,
            onSelectPlan: viewModel.selectPlan,
            onRenamePlan: viewModel.renamePlan,
            onDeletePlan: viewModel.deletePlan,
            onAddPlanTap: onNavigateToCalculator,
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 1,
          child: _HeroSummaryCard(
            totalSaved: stats.totalSaved,
            baseGoalPaise: viewModel.baseGoalPaise,
            extraPaise: viewModel.extraPaise,
            balancePaise: viewModel.balancePaise,
            totalGoal: stats.totalGoal,
            remaining: stats.remaining,
            daysCompleted: stats.daysCompleted,
            totalDays: stats.totalDays,
            progressRate: stats.progressRate,
            currentStreak: stats.currentStreak,
            totalWithdrawn: stats.totalWithdrawn,
            onWithdrawTap: () => _openWithdrawalSheet(context),
            onPayBackTap: () => _openPayBackSheet(context),
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 1,
          child: TodaySavingsPanel(
            todayDay: viewModel.todayDay,
            onPlanDeposit: viewModel.planTodayDeposit,
            onConfirmExact: viewModel.confirmExactDeposit,
            onConfirmSplit: viewModel.confirmSplitDeposit,
            onConfirmAdditional: viewModel.confirmAdditionalDeposit,
            onConfirmExtraOnly: viewModel.confirmExtraOnlyDeposit,
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 2,
          child: SavingsHeatmapCard(
            days: viewModel.days,
            onViewAllTap: onNavigateToGrid,
            onTapDay: (day) {
              showDayDetailSheet(
                context: context,
                day: day,
                isReadOnly: true,
                onSave:
                    ({
                      required savedAmount,
                      required isSaved,
                      required note,
                    }) async {},
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 3,
          child: WithdrawalsHistoryCard(
            withdrawals: stats.withdrawals,
            totalWithdrawn: stats.totalWithdrawn,
            onWithdrawTap: () => _openWithdrawalSheet(context),
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 4,
          child: MonthlyBreakdownCard(summaries: stats.monthlySummaries),
        ),
      ],
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.totalSaved,
    required this.baseGoalPaise,
    required this.extraPaise,
    required this.balancePaise,
    required this.totalGoal,
    required this.remaining,
    required this.daysCompleted,
    required this.totalDays,
    required this.progressRate,
    required this.currentStreak,
    required this.totalWithdrawn,
    required this.onWithdrawTap,
    required this.onPayBackTap,
  });

  final double totalSaved;
  final int baseGoalPaise;
  final int extraPaise;
  final int balancePaise;
  final double totalGoal;
  final double remaining;
  final int daysCompleted;
  final int totalDays;
  final double progressRate;
  final int currentStreak;
  final double totalWithdrawn;
  final VoidCallback onWithdrawTap;
  final VoidCallback onPayBackTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [p.heroStart, p.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: p.accentBright.withValues(alpha: p.isDark ? 0.35 : 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.18),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TOTAL SAVINGS',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 14,
                      color: Color(0xFFFBBF24),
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
          const SizedBox(height: 10),
          AnimatedCurrencyText(
            key: const Key('hero_total_saved'),
            amount: totalSaved,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            extraPaise > 0
                ? 'of ${AppFormatters.currency(baseGoalPaise / 100.0)} + ${AppFormatters.currency(extraPaise / 100.0)} goal • ${AppFormatters.percent(progressRate)}'
                : 'of ${AppFormatters.currency(totalGoal)} goal • ${AppFormatters.percent(progressRate)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progressRate),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation(p.accentBright),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatPill(
                label: 'REMAINING',
                value: AppFormatters.currency(remaining),
              ),
              const SizedBox(width: 10),
              _StatPill(
                label: 'DAYS DONE',
                value: '$daysCompleted / $totalDays',
              ),
              const SizedBox(width: 10),
              _StatPill(
                label: 'BALANCE',
                value:
                    '${balancePaise < 0 ? '-' : ''}${AppFormatters.currency(balancePaise.abs() / 100.0)}',
                valueColor: balancePaise < 0 ? const Color(0xFFF87171) : null,
              ),
            ],
          ),
          if (balancePaise < 0) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('hero_pay_back_btn'),
                onPressed: onPayBackTap,
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: Text(
                  'Pay Back (${AppFormatters.currency(balancePaise.abs() / 100.0)} owed)',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('hero_withdraw_btn'),
              onPressed: onWithdrawTap,
              icon: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: Colors.white,
              ),
              label: Text(
                totalWithdrawn > 0
                    ? 'Withdraw from Savings (${AppFormatters.currency(totalWithdrawn)} used)'
                    : 'Withdraw / Use Savings',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
