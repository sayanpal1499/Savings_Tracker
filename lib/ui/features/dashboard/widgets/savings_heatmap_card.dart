import 'package:flutter/material.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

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

  Color _colorForDay(SavingsDay day, AppPalette p) {
    if (!day.isSaved || day.savedAmount <= 0) {
      return p.heatEmpty;
    }
    final ratio = day.targetAmount > 0
        ? day.savedAmount / day.targetAmount
        : 1.0;
    if (day.savedAmount >= 250 || ratio >= 1.5) return p.heat4;
    if (day.savedAmount >= 120 || ratio >= 1.0) return p.heat3;
    if (day.savedAmount >= 40 || ratio >= 0.5) return p.heat2;
    return p.heat1;
  }

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    final p = context.palette;
    final firstWeekdayOffset = days.first.date.weekday - 1;
    final totalSlots = firstWeekdayOffset + days.length;
    final weekCount = (totalSlots / 7).ceil();

    const cellSize = 13.0;
    const cellGap = 3.0;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.grid_on_rounded,
                size: 20,
                color: p.accentBright,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daily Track Heatmap',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (onViewAllTap != null)
                TextButton(
                  onPressed: onViewAllTap,
                  style: TextButton.styleFrom(
                    foregroundColor: p.accentBright,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('1-365 Grid →'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any square to inspect or log that day\'s savings',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const SizedBox(height: 18),
                  _WeekdayLabel('M', color: p.textSecondary),
                  _WeekdayLabel('', color: p.textSecondary),
                  _WeekdayLabel('W', color: p.textSecondary),
                  _WeekdayLabel('', color: p.textSecondary),
                  _WeekdayLabel('F', color: p.textSecondary),
                  _WeekdayLabel('', color: p.textSecondary),
                  _WeekdayLabel('S', color: p.textSecondary),
                ],
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(weekCount, (weekIdx) {
                          final firstDaySlot = weekIdx * 7;
                          final dayIdx = firstDaySlot - firstWeekdayOffset;
                          var label = '';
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
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          );
                        }),
                      ),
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
                                    child: BouncyTapScale(
                                      onTap: () => onTapDay(day),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 240,
                                        ),
                                        width: cellSize,
                                        height: cellSize,
                                        decoration: BoxDecoration(
                                          color: _colorForDay(day, p),
                                          borderRadius: BorderRadius.circular(
                                            3.5,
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
            children: [
              Text(
                'Less',
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
              const SizedBox(width: 6),
              _LegendBox(p.heatEmpty),
              _LegendBox(p.heat1),
              _LegendBox(p.heat2),
              _LegendBox(p.heat3),
              _LegendBox(p.heat4),
              const SizedBox(width: 4),
              Text(
                'More',
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
            ],
          ),
        ],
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
  const _WeekdayLabel(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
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
