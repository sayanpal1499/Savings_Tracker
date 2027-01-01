import 'package:flutter/material.dart';

import '../../../../domain/models/savings_summary.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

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
    final summaries = widget.summaries;
    if (summaries.isEmpty) return const SizedBox.shrink();

    final maxTarget = summaries
        .map((m) => m.targetAmount)
        .reduce((a, b) => a > b ? a : b);
    final visibleRows = _showAllMonths ? summaries : summaries.take(4).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.bar_chart_rounded,
                  size: 20,
                  color: AppColors.emerald,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Monthly Breakdown',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      setState(() => _showAllMonths = !_showAllMonths),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(_showAllMonths ? 'Show Less' : 'All 12 Months'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Mini bar chart comparing Target vs. Saved across all months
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
                                Container(
                                  width: 12,
                                  height: targetHeight.clamp(4.0, 78.0),
                                  decoration: BoxDecoration(
                                    color: AppColors.mintSurface,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                Container(
                                  width: 12,
                                  height: savedHeight,
                                  decoration: BoxDecoration(
                                    color: AppColors.emerald,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            m.monthName.substring(0, 1),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.slateText,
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
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 10),
            for (final m in visibleRows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 86,
                      child: Text(
                        m.monthName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.darkText,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: m.completionRate,
                          minHeight: 7,
                          backgroundColor: AppColors.mintSurface,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.emerald,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${AppFormatters.currency(m.savedAmount)} / ${AppFormatters.currency(m.targetAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slateText,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
