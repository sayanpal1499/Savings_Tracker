import 'package:flutter/material.dart';

import '../../../../domain/models/day_record.dart';
import '../../../../domain/models/savings_tile.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';
import '../../savings/view_models/savings_view_model.dart';

enum _GridFilter { all, paid, owed, unused }

/// Displays one tile per amount (N tiles) showing paid, owed, and unused states.
class GridScreen extends StatefulWidget {
  const GridScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<GridScreen> createState() => _GridScreenState();
}

class _GridScreenState extends State<GridScreen> {
  _GridFilter _filter = _GridFilter.all;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final vm = widget.viewModel;
    final tiles = vm.tiles;
    final stats = vm.stats;

    final recordByTile = <String, DayRecord>{
      for (final r in vm.records) r.tileId: r,
    };

    var paidCount = 0;
    var owedCount = 0;
    for (final t in tiles) {
      final r = recordByTile[t.id];
      if (r == null) continue;
      if (r.status == DayRecordStatus.paid) {
        paidCount++;
      } else {
        owedCount++;
      }
    }
    final unusedCount = tiles.length - paidCount - owedCount;

    final filtered = tiles.where((t) {
      final r = recordByTile[t.id];
      switch (_filter) {
        case _GridFilter.all:
          return true;
        case _GridFilter.paid:
          return r != null && r.status == DayRecordStatus.paid;
        case _GridFilter.owed:
          return r != null && r.status == DayRecordStatus.owed;
        case _GridFilter.unused:
          return r == null;
      }
    }).toList();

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
                      '$paidCount / ${tiles.length} tiles paid',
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
                '${vm.plan.name} • View-only chart (tap any tile for details)',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipButton(
                      label: 'All (${tiles.length})',
                      selected: _filter == _GridFilter.all,
                      onTap: () => setState(() => _filter = _GridFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Paid ($paidCount)',
                      selected: _filter == _GridFilter.paid,
                      onTap: () => setState(() => _filter = _GridFilter.paid),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Owed ($owedCount)',
                      selected: _filter == _GridFilter.owed,
                      onTap: () => setState(() => _filter = _GridFilter.owed),
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Unused ($unusedCount)',
                      selected: _filter == _GridFilter.unused,
                      onTap: () => setState(() => _filter = _GridFilter.unused),
                    ),
                  ],
                ),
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
                    final tile = filtered[index];
                    final record = recordByTile[tile.id];
                    final tileNumber = tiles.indexOf(tile) + 1;

                    return _ChartTile(
                      tile: tile,
                      tileNumber: tileNumber,
                      record: record,
                      onTap: () => _showTileDetailDialog(
                        context,
                        tile: tile,
                        tileNumber: tileNumber,
                        record: record,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showTileDetailDialog(
    BuildContext context, {
    required SavingsTile tile,
    required int tileNumber,
    required DayRecord? record,
  }) {
    final p = context.palette;
    final String statusLabel;
    if (record == null) {
      statusLabel = 'Unused';
    } else if (record.status == DayRecordStatus.paid) {
      statusLabel = 'Paid (${record.source.name})';
    } else {
      statusLabel =
          'Owed ${AppFormatters.currency(record.owedPaise / 100.0)} (${record.source.name})';
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          'Tile #$tileNumber — ${AppFormatters.currency(tile.valueRupees)}',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status: $statusLabel',
              style: TextStyle(
                color: record?.status == DayRecordStatus.owed
                    ? Colors.redAccent
                    : p.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (record != null) ...[
              const SizedBox(height: 6),
              Text(
                'Assigned Date: ${AppFormatters.date(record.date)}',
                style: TextStyle(color: p.textSecondary, fontSize: 13),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'View-only record — log today\'s savings from the Dashboard.',
              style: TextStyle(color: p.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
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

class _ChartTile extends StatelessWidget {
  const _ChartTile({
    required this.tile,
    required this.tileNumber,
    required this.record,
    required this.onTap,
  });

  final SavingsTile tile;
  final int tileNumber;
  final DayRecord? record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isPaid = record != null && record!.status == DayRecordStatus.paid;
    final isOwed = record != null && record!.status == DayRecordStatus.owed;

    final Color bgColor;
    final Color borderColor;
    final Color amountColor;
    final Color subColor;

    if (isPaid) {
      bgColor = p.accent;
      borderColor = p.accentBright;
      amountColor = p.isDark ? const Color(0xFF041411) : Colors.white;
      subColor = p.isDark
          ? const Color(0xFF041411).withValues(alpha: 0.75)
          : Colors.white.withValues(alpha: 0.85);
    } else if (isOwed) {
      bgColor = Colors.redAccent.withValues(alpha: p.isDark ? 0.22 : 0.12);
      borderColor = Colors.redAccent;
      amountColor = Colors.redAccent;
      subColor = Colors.redAccent;
    } else {
      bgColor = p.surface;
      borderColor = p.border;
      amountColor = p.textPrimary;
      subColor = p.textSecondary;
    }

    return BouncyTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
          boxShadow: isPaid
              ? [
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.25),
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
              AppFormatters.currency(tile.valueRupees),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              isOwed ? 'OWED' : (isPaid ? 'PAID' : '#$tileNumber'),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: subColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
