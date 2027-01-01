import 'package:flutter/material.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
import '../../savings/view_models/savings_view_model.dart';

enum _TrackerStatusFilter { all, saved, pending }

/// Sequential Day 1 to Day 365 checklist mirroring the 'Daily Tracker' sheet.
class DailyTrackerScreen extends StatefulWidget {
  const DailyTrackerScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<DailyTrackerScreen> createState() => _DailyTrackerScreenState();
}

class _DailyTrackerScreenState extends State<DailyTrackerScreen> {
  int? _selectedMonth; // null = All months
  _TrackerStatusFilter _statusFilter = _TrackerStatusFilter.all;

  List<SavingsDay> _filtered(List<SavingsDay> days) {
    return days.where((d) {
      if (_selectedMonth != null && d.date.month != _selectedMonth) {
        return false;
      }
      switch (_statusFilter) {
        case _TrackerStatusFilter.all:
          return true;
        case _TrackerStatusFilter.saved:
          return d.isSaved;
        case _TrackerStatusFilter.pending:
          return !d.isSaved;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final days = _filtered(widget.viewModel.days);
    final cumulativeByDay = widget.viewModel.stats.cumulativeByDay;
    final todayNumber = widget.viewModel.todayDay.dayNumber;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _selectedMonth,
                  decoration: const InputDecoration(
                    labelText: 'Month',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All Months')),
                    DropdownMenuItem(value: 1, child: Text('January')),
                    DropdownMenuItem(value: 2, child: Text('February')),
                    DropdownMenuItem(value: 3, child: Text('March')),
                    DropdownMenuItem(value: 4, child: Text('April')),
                    DropdownMenuItem(value: 5, child: Text('May')),
                    DropdownMenuItem(value: 6, child: Text('June')),
                    DropdownMenuItem(value: 7, child: Text('July')),
                    DropdownMenuItem(value: 8, child: Text('August')),
                    DropdownMenuItem(value: 9, child: Text('September')),
                    DropdownMenuItem(value: 10, child: Text('October')),
                    DropdownMenuItem(value: 11, child: Text('November')),
                    DropdownMenuItem(value: 12, child: Text('December')),
                  ],
                  onChanged: (val) => setState(() => _selectedMonth = val),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<_TrackerStatusFilter>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: _TrackerStatusFilter.all,
                      child: Text('All'),
                    ),
                    DropdownMenuItem(
                      value: _TrackerStatusFilter.saved,
                      child: Text('Saved'),
                    ),
                    DropdownMenuItem(
                      value: _TrackerStatusFilter.pending,
                      child: Text('Pending'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _statusFilter = val);
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
        Expanded(
          child: days.isEmpty
              ? const Center(
                  child: Text(
                    'No days match your current filter.',
                    style: TextStyle(color: AppColors.slateText),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final day = days[index];
                    final cumulative = cumulativeByDay[day.dayNumber] ?? 0;
                    final isToday = day.dayNumber == todayNumber;

                    return Material(
                      color: day.isSaved
                          ? AppColors.mintSurface.withValues(alpha: 0.45)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isToday
                                  ? AppColors.emerald
                                  : (day.isSaved
                                        ? AppColors.mint
                                        : AppColors.cardBorder),
                              width: isToday ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: day.isSaved,
                                activeColor: AppColors.emerald,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                onChanged: (_) =>
                                    widget.viewModel.toggleDay(day.dayNumber),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Day ${day.dayNumber}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: AppColors.darkText,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          AppFormatters.date(day.date),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.slateText,
                                          ),
                                        ),
                                        if (isToday) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.emerald,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'TODAY',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      day.note.isNotEmpty
                                          ? day.note
                                          : 'Target: ${AppFormatters.currency(day.targetAmount)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slateText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    day.isSaved
                                        ? AppFormatters.currency(
                                            day.savedAmount,
                                          )
                                        : AppFormatters.currency(
                                            day.targetAmount,
                                          ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: day.isSaved
                                          ? AppColors.forestDark
                                          : AppColors.slateText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Total: ${AppFormatters.currency(cumulative)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.slateText,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
