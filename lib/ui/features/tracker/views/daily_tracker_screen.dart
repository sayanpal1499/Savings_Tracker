import 'package:flutter/material.dart';

import '../../../../domain/models/day_record.dart';
import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/day_detail_sheet.dart';
import '../../savings/view_models/savings_view_model.dart';

enum _TrackerStatusFilter { all, paid, owed, covered, pending }

/// One row per calendar date in the active plan, showing its tile,
/// source (manual, split, auto), and status (Paid, Owed, Covered, Pending).
class DailyTrackerScreen extends StatefulWidget {
  const DailyTrackerScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<DailyTrackerScreen> createState() => _DailyTrackerScreenState();
}

class _DailyTrackerScreenState extends State<DailyTrackerScreen> {
  int? _selectedMonth;
  _TrackerStatusFilter _statusFilter = _TrackerStatusFilter.all;

  bool _isFutureSplitCovered(SavingsDay day, DayRecord? record, DateTime today) {
    return record != null &&
        record.source == DayRecordSource.split &&
        day.isFutureDay(today);
  }

  List<SavingsDay> _filtered(List<SavingsDay> days, DateTime today) {
    return days.where((d) {
      if (_selectedMonth != null && d.date.month != _selectedMonth) {
        return false;
      }
      final record = widget.viewModel.recordForDate(d.date);
      final isFutureCovered = _isFutureSplitCovered(d, record, today);
      switch (_statusFilter) {
        case _TrackerStatusFilter.all:
          return true;
        case _TrackerStatusFilter.paid:
          return record != null &&
              record.status == DayRecordStatus.paid &&
              !isFutureCovered;
        case _TrackerStatusFilter.owed:
          return record != null && record.status == DayRecordStatus.owed;
        case _TrackerStatusFilter.covered:
          return isFutureCovered;
        case _TrackerStatusFilter.pending:
          return record == null;
      }
    }).toList();
  }

  String _sourceLabel(DayRecordSource source) => switch (source) {
    DayRecordSource.manual => 'Manual',
    DayRecordSource.split => 'Split',
    DayRecordSource.auto => 'Auto',
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final vm = widget.viewModel;
    final today = vm.todayDate;
    final days = _filtered(vm.days, today);
    final cumulativeByDay = vm.stats.cumulativeByDay;
    final todayNumber = vm.todayDay.dayNumber;
    final tileValues = vm.tileValuesById;

    return Column(
      children: [
        Container(
          color: p.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _selectedMonth,
                  dropdownColor: p.surface,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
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
                  dropdownColor: p.surface,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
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
                      value: _TrackerStatusFilter.paid,
                      child: Text('Paid'),
                    ),
                    DropdownMenuItem(
                      value: _TrackerStatusFilter.owed,
                      child: Text('Owed'),
                    ),
                    DropdownMenuItem(
                      value: _TrackerStatusFilter.covered,
                      child: Text('Covered'),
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
        Divider(height: 1, color: p.border),
        Expanded(
          child: days.isEmpty
              ? Center(
                  child: Text(
                    'No days match your current filter.',
                    style: TextStyle(color: p.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final day = days[index];
                    final record = vm.recordForDate(day.date);
                    final cumulative = cumulativeByDay[day.dayNumber] ?? 0;
                    final isToday = day.dayNumber == todayNumber &&
                        day.isToday(today);
                    final locked = vm.isDayLocked(day);

                    final isOwed =
                        record != null && record.status == DayRecordStatus.owed;
                    final isFutureCovered = _isFutureSplitCovered(
                      day,
                      record,
                      today,
                    );
                    final isPaid =
                        record != null && record.status == DayRecordStatus.paid;

                    final tileAmount = record != null
                        ? (tileValues[record.tileId] ?? 0) / 100.0
                        : day.targetAmount;

                    final Color rowColor;
                    final Color borderColor;
                    if (isOwed) {
                      rowColor = Colors.redAccent.withValues(
                        alpha: p.isDark ? 0.14 : 0.08,
                      );
                      borderColor = Colors.redAccent;
                    } else if (isPaid) {
                      rowColor = p.accentSoft.withValues(
                        alpha: p.isDark ? 0.65 : 0.55,
                      );
                      borderColor = isToday ? p.accentBright : p.accent;
                    } else {
                      rowColor = p.surface;
                      borderColor = isToday ? p.accentBright : p.border;
                    }

                    return Material(
                      color: rowColor,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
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
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: borderColor,
                              width: isToday ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Icon(
                                  isOwed
                                      ? Icons.warning_amber_rounded
                                      : (isFutureCovered
                                            ? Icons.verified_outlined
                                            : (isPaid
                                                  ? Icons.check_circle_rounded
                                                  : (locked
                                                        ? Icons
                                                              .lock_outline_rounded
                                                        : Icons
                                                              .radio_button_unchecked_rounded))),
                                  size: 22,
                                  color: isOwed
                                      ? Colors.redAccent
                                      : (isPaid
                                            ? p.accentBright
                                            : (isToday
                                                  ? p.accent
                                                  : p.textSecondary)),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          'Day ${day.dayNumber}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          AppFormatters.date(day.date),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                        if (isToday)
                                          _Badge(
                                            label: 'TODAY',
                                            bg: p.accent,
                                            fg: p.isDark
                                                ? const Color(0xFF041411)
                                                : Colors.white,
                                          ),
                                        if (isFutureCovered)
                                          _Badge(
                                            label: 'Covered',
                                            bg: p.accentSoft,
                                            fg: p.accentBright,
                                          )
                                        else if (isOwed)
                                          _Badge(
                                            label:
                                                'Owed ${AppFormatters.currency(record.owedPaise / 100.0)}',
                                            bg: Colors.redAccent.withValues(
                                              alpha: 0.2,
                                            ),
                                            fg: Colors.redAccent,
                                          ),
                                        if (record != null)
                                          _Badge(
                                            label: _sourceLabel(record.source),
                                            bg: p.surfaceElevated,
                                            fg: p.textSecondary,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      day.note.isNotEmpty
                                          ? day.note
                                          : (record != null
                                                ? 'Tile: ${AppFormatters.currency(tileAmount)}'
                                                : 'Unassigned'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    record != null
                                        ? AppFormatters.currency(tileAmount)
                                        : '—',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: isOwed
                                          ? Colors.redAccent
                                          : (isPaid
                                                ? p.accentBright
                                                : p.textSecondary),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Total: ${AppFormatters.currency(cumulative)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: p.textSecondary,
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
