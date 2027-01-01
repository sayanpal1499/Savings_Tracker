import 'package:flutter/material.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

/// GitHub-style 53-week × 7-day contribution heatmap for the 365-day challenge.
class SavingsHeatmapCard extends StatelessWidget {
  const SavingsHeatmapCard({
    super.key,
    required this.days,
    required this.onTapDay,
    this.onViewAllTap,
  });

  final List<SavingsDay> days;
  final void Function(SavingsDay day) onTapDay;
  final VoidCallback? onViewAllTap;

  Color _colorForDay(SavingsDay day) {
    if (!day.isSaved || day.savedAmount <= 0) {
      return AppColors.heatEmptyLight;
    }
    final ratio = day.targetAmount > 0
        ? day.savedAmount / day.targetAmount
        : 1.0;
    if (day.savedAmount >= 250 || ratio >= 1.5) return AppColors.heatLevel4;
    if (day.savedAmount >= 120 || ratio >= 1.0) return AppColors.heatLevel3;
    if (day.savedAmount >= 40 || ratio >= 0.5) return AppColors.heatLevel2;
    return AppColors.heatLevel1;
  }

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    // Pad leading days so the first day aligns with its weekday (Mon=0 .. Sun=6).
    final firstWeekdayOffset = days.first.date.weekday - 1;
    final totalSlots = firstWeekdayOffset + days.length;
    final weekCount = (totalSlots / 7).ceil();

    const cellSize = 13.0;
    const cellGap = 3.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.grid_on_rounded,
                  size: 20,
                  color: AppColors.emerald,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Daily Track Heatmap',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                ),
                if (onViewAllTap != null)
                  TextButton(
                    onPressed: onViewAllTap,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('1-365 Grid →'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Tap any square to inspect or log that day\'s savings',
              style: TextStyle(fontSize: 12, color: AppColors.slateText),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Weekday labels
                Column(
                  children: const [
                    SizedBox(height: 18), // aligns under month row
                    _WeekdayLabel('M'),
                    _WeekdayLabel(''),
                    _WeekdayLabel('W'),
                    _WeekdayLabel(''),
                    _WeekdayLabel('F'),
                    _WeekdayLabel(''),
                    _WeekdayLabel('S'),
                  ],
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Month labels row
                        Row(
                          children: List.generate(weekCount, (weekIdx) {
                            final firstDaySlot = weekIdx * 7;
                            final dayIdx = firstDaySlot - firstWeekdayOffset;
                            String label = '';
                            if (dayIdx >= 0 && dayIdx < days.length) {
                              final d = days[dayIdx].date;
                              if (d.day <= 7) {
                                label = _shortMonth(d.month);
                              }
                            }
                            return SizedBox(
                              width: cellSize + cellGap,
                              height: 18,
                              child: Text(
                                label,
                                overflow: TextOverflow.visible,
                                softWrap: false,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.slateText,
                                ),
                              ),
                            );
                          }),
                        ),
                        // 7 rows × weekCount columns
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: List.generate(weekCount, (weekIdx) {
                            return Padding(
                              padding: const EdgeInsets.only(right: cellGap),
                              child: Column(
                                children: List.generate(7, (rowIdx) {
                                  final slot = weekIdx * 7 + rowIdx;
                                  final dayIdx = slot - firstWeekdayOffset;
                                  if (dayIdx < 0 || dayIdx >= days.length) {
                                    return const SizedBox(
                                      width: cellSize,
                                      height: cellSize + cellGap,
                                    );
                                  }
                                  final day = days[dayIdx];
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: cellGap,
                                    ),
                                    child: Tooltip(
                                      message:
                                          'Day ${day.dayNumber} (${AppFormatters.date(day.date)}): '
                                          '${day.isSaved ? AppFormatters.currency(day.savedAmount) : 'Not saved'}',
                                      child: GestureDetector(
                                        onTap: () => onTapDay(day),
                                        child: Container(
                                          width: cellSize,
                                          height: cellSize,
                                          decoration: BoxDecoration(
                                            color: _colorForDay(day),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                Text(
                  'Less',
                  style: TextStyle(fontSize: 11, color: AppColors.slateText),
                ),
                SizedBox(width: 6),
                _LegendBox(AppColors.heatEmptyLight),
                _LegendBox(AppColors.heatLevel1),
                _LegendBox(AppColors.heatLevel2),
                _LegendBox(AppColors.heatLevel3),
                _LegendBox(AppColors.heatLevel4),
                SizedBox(width: 4),
                Text(
                  'More',
                  style: TextStyle(fontSize: 11, color: AppColors.slateText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _shortMonth(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return names[month - 1];
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.slateText,
          ),
        ),
      ),
    );
  }
}

class _LegendBox extends StatelessWidget {
  const _LegendBox(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 11,
      margin: const EdgeInsets.only(right: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2.5),
      ),
    );
  }
}
