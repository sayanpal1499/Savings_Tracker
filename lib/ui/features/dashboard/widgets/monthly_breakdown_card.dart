import 'package:flutter/material.dart';

import '../../../../domain/models/savings_summary.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

/// Monthly Target vs. Saved chart & breakdown table mirroring the Excel Dashboard.
class MonthlyBreakdownCard extends StatefulWidget {
  const MonthlyBreakdownCard({super.key, required this.summaries});

  final List<MonthlySummary> summaries;

  @override
  State<MonthlyBreakdownCard> createState() => _MonthlyBreakdownCardState();
}

class _MonthlyBreakdownCardState extends State<MonthlyBreakdownCard> {
  bool _showAllMonths = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final summaries = widget.summaries;
    if (summaries.isEmpty) return const SizedBox.shrink();

    final maxTarget = summaries
        .map((m) => m.targetAmount)
        .reduce((a, b) => a > b ? a : b);
    final visibleRows = _showAllMonths ? summaries : summaries.take(4).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bar_chart_rounded,
                size: 20,
                color: p.accentBright,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Monthly Breakdown',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _showAllMonths = !_showAllMonths),
                style: TextButton.styleFrom(
                  foregroundColor: p.accentBright,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(_showAllMonths ? 'Show Less' : 'All 12 Months'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: summaries.map((m) {
                final targetHeight = maxTarget > 0
                    ? (m.targetAmount / maxTarget) * 78
                    : 0.0;
                final savedHeight = maxTarget > 0
                    ? ((m.savedAmount / maxTarget) * 78).clamp(0.0, 78.0)
                    : 0.0;
                return Expanded(
                  child: Tooltip(
                    message:
                        '${m.monthName}: ${AppFormatters.currency(m.savedAmount)} / ${AppFormatters.currency(m.targetAmount)}',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 80,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 450),
                                curve: Curves.easeOutCubic,
                                width: 12,
                                height: targetHeight.clamp(4.0, 78.0),
                                decoration: BoxDecoration(
                                  color: p.accentSoft,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeOutCubic,
                                width: 12,
                                height: savedHeight,
                                decoration: BoxDecoration(
                                  color: p.accentBright,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          m.monthName.substring(0, 1),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: p.border),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: Column(
              children: [
                for (final m in visibleRows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 86,
                          child: Text(
                            m.monthName,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: m.completionRate,
                              minHeight: 7,
                              backgroundColor: p.accentSoft,
                              valueColor: AlwaysStoppedAnimation(p.accentBright),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${AppFormatters.currency(m.savedAmount)} / ${AppFormatters.currency(m.targetAmount)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
