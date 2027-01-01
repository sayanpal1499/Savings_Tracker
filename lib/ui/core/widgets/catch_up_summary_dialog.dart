import 'package:flutter/material.dart';

import '../../../domain/models/day_record.dart';
import '../../../domain/services/savings_allocator.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Displays a summary of missed days automatically covered during catch-up.
Future<void> showCatchUpSummaryDialog({
  required BuildContext context,
  required CatchUpResult result,
  required Map<String, int> tileValuesById,
}) {
  final p = context.palette;
  final balancePaise = result.state.balancePaise;
  final isNegative = balancePaise < 0;

  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Row(
          children: [
            Icon(
              Icons.history_rounded,
              color: isNegative ? Colors.redAccent : p.accentBright,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Missed Days Covered',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${result.coveredRecords.length} missed day(s) were processed automatically:',
                style: TextStyle(color: p.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              for (final r in result.coveredRecords)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: r.status == DayRecordStatus.owed
                            ? Colors.redAccent.withValues(alpha: 0.5)
                            : p.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppFormatters.date(r.date),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                r.status == DayRecordStatus.paid
                                    ? 'Paid from extra'
                                    : 'Owed ${AppFormatters.currency(r.owedPaise / 100.0)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: r.status == DayRecordStatus.paid
                                      ? p.accentBright
                                      : Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.currency(
                            (tileValuesById[r.tileId] ?? 0) / 100.0,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Divider(color: p.border),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'New Balance',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  Text(
                    '${balancePaise < 0 ? '-' : ''}${AppFormatters.currency(balancePaise.abs() / 100.0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isNegative ? Colors.redAccent : p.accentBright,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            key: const Key('catch_up_ok_btn'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got It'),
          ),
        ],
      );
    },
  );
}
