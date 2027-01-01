import 'package:flutter/material.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
import '../../../core/widgets/motion_primitives.dart';
import '../../savings/view_models/savings_view_model.dart';

enum _GridFilter { all, saved, remaining }

/// Compact 1–365 bingo-style board matching the Excel '1-365 Grid' sheet.
class GridScreen extends StatefulWidget {
  const GridScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<GridScreen> createState() => _GridScreenState();
}

class _GridScreenState extends State<GridScreen> {
  _GridFilter _filter = _GridFilter.all;

  List<SavingsDay> _filteredDays(List<SavingsDay> days) {
    switch (_filter) {
      case _GridFilter.all:
        return days;
      case _GridFilter.saved:
        return days.where((d) => d.isSaved).toList();
      case _GridFilter.remaining:
        return days.where((d) => !d.isSaved).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final stats = widget.viewModel.stats;
    final filtered = _filteredDays(widget.viewModel.days);
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 600 ? 10 : 5;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          color: p.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${stats.daysCompleted} / ${stats.totalDays} days crossed off',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    AppFormatters.currency(stats.totalSaved),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: p.accentBright,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Tap a tile to toggle saved • Long-press to edit amount or note',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _FilterChipButton(
                    label: 'All (${widget.viewModel.days.length})',
                    selected: _filter == _GridFilter.all,
                    onTap: () => setState(() => _filter = _GridFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'Saved (${stats.daysCompleted})',
                    selected: _filter == _GridFilter.saved,
                    onTap: () => setState(() => _filter = _GridFilter.saved),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label:
                        'Left (${stats.totalDays - stats.daysCompleted})',
                    selected: _filter == _GridFilter.remaining,
                    onTap: () =>
                        setState(() => _filter = _GridFilter.remaining),
                  ),
                ],
              ),
            ],
          ),
        ),
        Divider(height: 1, color: p.border),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No tiles match this filter yet.',
                    style: TextStyle(color: p.textSecondary),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(14),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final day = filtered[index];
                    final locked = widget.viewModel.isDayLocked(day);
                    return _GridTile(
                      day: day,
                      locked: locked,
                      onTap: () {
                        if (locked) {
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
                        } else {
                          widget.viewModel.toggleDay(day.dayNumber);
                        }
                      },
                      onLongPress: () {
                        showDayDetailSheet(
                          context: context,
                          day: day,
                          isReadOnly: locked,
                          onSave:
                              ({
                                required savedAmount,
                                required isSaved,
                                required note,
                              }) async {
                                await widget.viewModel.updateDay(
                                  day.dayNumber,
                                  savedAmount: savedAmount,
                                  isSaved: isSaved,
                                  note: note,
                                );
                              },
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: p.accentSoft,
      backgroundColor: p.surfaceElevated,
      side: BorderSide(color: selected ? p.accent : p.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? p.accentBright : p.textSecondary,
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.day,
    required this.locked,
    required this.onTap,
    required this.onLongPress,
  });

  final SavingsDay day;
  final bool locked;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isSaved = day.isSaved;
    final displayAmount = isSaved ? day.savedAmount : day.targetAmount;

    return BouncyTapScale(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSaved ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSaved ? p.accentBright : p.border,
          ),
          boxShadow: isSaved
              ? [
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppFormatters.currency(displayAmount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSaved
                    ? (p.isDark ? const Color(0xFF041411) : Colors.white)
                    : p.textPrimary,
              ),
            ),
            const SizedBox(height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (locked) ...[
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 9,
                    color: isSaved
                        ? (p.isDark
                              ? const Color(0xFF041411).withValues(alpha: 0.75)
                              : Colors.white.withValues(alpha: 0.85))
                        : p.textSecondary,
                  ),
                  const SizedBox(width: 2),
                ],
                Text(
                  'D${day.dayNumber}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isSaved
                        ? (p.isDark
                              ? const Color(0xFF041411).withValues(alpha: 0.75)
                              : Colors.white.withValues(alpha: 0.85))
                        : p.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
