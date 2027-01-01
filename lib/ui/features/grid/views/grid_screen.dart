import 'package:flutter/material.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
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
    final stats = widget.viewModel.stats;
    final filtered = _filteredDays(widget.viewModel.days);
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 600 ? 10 : 5;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${stats.daysCompleted} / ${stats.totalDays} days crossed off',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkText,
                      ),
                    ),
                  ),
                  Text(
                    AppFormatters.currency(stats.totalSaved),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap a tile to toggle saved • Long-press to edit amount or note',
                style: TextStyle(fontSize: 12, color: AppColors.slateText),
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
        const Divider(height: 1, color: AppColors.cardBorder),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'No tiles match this filter yet.',
                    style: TextStyle(color: AppColors.slateText),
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
                    return _GridTile(
                      day: day,
                      onTap: () => widget.viewModel.toggleDay(day.dayNumber),
                      onLongPress: () {
                        showDayDetailSheet(
                          context: context,
                          day: day,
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
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.mintSurface,
      backgroundColor: AppColors.offWhite,
      side: BorderSide(
        color: selected ? AppColors.emerald : AppColors.cardBorder,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.forestDark : AppColors.slateText,
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.day,
    required this.onTap,
    required this.onLongPress,
  });

  final SavingsDay day;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final isSaved = day.isSaved;
    final displayAmount = isSaved ? day.savedAmount : day.targetAmount;

    return Material(
      color: isSaved ? AppColors.emerald : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSaved ? AppColors.forestDark : AppColors.cardBorder,
            ),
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
                  color: isSaved ? Colors.white : AppColors.darkText,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'D${day.dayNumber}',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: isSaved
                      ? AppColors.mintSurface
                      : AppColors.slateText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
