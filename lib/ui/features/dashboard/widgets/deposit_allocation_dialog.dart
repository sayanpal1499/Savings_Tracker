import 'package:flutter/material.dart';

import '../../../../domain/services/savings_allocator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

enum DepositChoice { exact, split, additional, extraOnly, cancel }

/// Shows a preview of what will be marked and asks the user to confirm
/// (or pick Split / Additional / Extra-only when no exact unused tile matches).
Future<DepositChoice?> showDepositAllocationDialog({
  required BuildContext context,
  required DepositPlan plan,
}) {
  final p = context.palette;
  final amountText = AppFormatters.currency(plan.amountPaise / 100.0);

  return showDialog<DepositChoice>(
    context: context,
    builder: (ctx) {
      // Case 1: Exact unused tile match
      if (plan.isExactMatch) {
        final exact = plan.exactOption!;
        return AlertDialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: p.border),
          ),
          title: Text(
            plan.isAddMore
                ? 'Confirm Additional Savings'
                : 'Confirm Today\'s Savings',
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mark tile ${AppFormatters.currency(exact.tile.valueRupees)} for ${AppFormatters.date(exact.date)}.',
                style: TextStyle(color: p.textPrimary, fontSize: 14),
              ),
              if (plan.isAddMore) ...[
                const SizedBox(height: 8),
                Text(
                  'Today is already covered, so this will mark the next uncovered date (or you can add it all to extra savings).',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              key: const Key('deposit_cancel_btn'),
              onPressed: () => Navigator.of(ctx).pop(DepositChoice.cancel),
              child: const Text('Cancel'),
            ),
            if (plan.isAddMore)
              OutlinedButton(
                key: const Key('deposit_extra_only_btn'),
                onPressed: () => Navigator.of(ctx).pop(DepositChoice.extraOnly),
                child: const Text('Add All to Extra'),
              ),
            ElevatedButton(
              key: const Key('deposit_confirm_exact_btn'),
              onPressed: () => Navigator.of(ctx).pop(DepositChoice.exact),
              child: const Text('Confirm'),
            ),
          ],
        );
      }

      // Case 2 & 3: No exact unused tile match (Split / Additional / Extra-only)
      final headline = plan.valueAlreadyUsed
          ? 'You have already saved $amountText'
          : '$amountText is not on your chart';

      final split = plan.splitOption;
      final additional = plan.additionalOption;
      final noTileFits = split == null && additional == null;

      return AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          headline,
          style: TextStyle(
            color: p.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (noTileFits)
                Text(
                  'No unused tile is ≤ $amountText. Add all $amountText to additional savings? Today stays uncovered.',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                )
              else ...[
                Text(
                  'Choose how to allocate $amountText:',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                // Split option
                _OptionCard(
                  key: const Key('deposit_split_option'),
                  title: 'Split (goal stays the same)',
                  subtitle: split != null
                      ? 'Mark ${AppFormatters.currency(split.firstTile.valueRupees)} for ${AppFormatters.date(split.firstDate)} and ${AppFormatters.currency(split.secondTile.valueRupees)} for ${AppFormatters.date(split.secondDate)}.'
                      : 'Unavailable — no unused pair sums to $amountText, or next day is already covered / outside plan.',
                  icon: Icons.call_split_rounded,
                  enabled: split != null,
                  onTap: split != null
                      ? () => Navigator.of(ctx).pop(DepositChoice.split)
                      : null,
                ),
                const SizedBox(height: 10),
                // Additional option
                _OptionCard(
                  key: const Key('deposit_additional_option'),
                  title: additional != null
                      ? 'Additional (goal +${AppFormatters.currency(additional.extraPaise / 100.0)})'
                      : 'Additional',
                  subtitle: additional != null
                      ? 'Mark ${AppFormatters.currency(additional.tile.valueRupees)} for ${AppFormatters.date(additional.date)} and add ${AppFormatters.currency(additional.extraPaise / 100.0)} to extra.'
                      : 'Unavailable — no unused tile is ≤ $amountText.',
                  icon: Icons.add_chart_rounded,
                  enabled: additional != null,
                  onTap: additional != null
                      ? () => Navigator.of(ctx).pop(DepositChoice.additional)
                      : null,
                ),
                if (plan.isAddMore) ...[
                  const SizedBox(height: 10),
                  _OptionCard(
                    key: const Key('deposit_extra_only_btn'),
                    title: 'Add All to Extra',
                    subtitle:
                        'Add all $amountText to additional savings without marking a future day.',
                    icon: Icons.savings_outlined,
                    enabled: true,
                    onTap: () => Navigator.of(ctx).pop(DepositChoice.extraOnly),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('deposit_cancel_btn'),
            onPressed: () => Navigator.of(ctx).pop(DepositChoice.cancel),
            child: const Text('Cancel'),
          ),
          if (noTileFits)
            ElevatedButton(
              key: const Key('deposit_extra_only_btn'),
              onPressed: () => Navigator.of(ctx).pop(DepositChoice.extraOnly),
              child: const Text('Add to Extra'),
            ),
        ],
      );
    },
  );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled ? onTap : null,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: enabled ? p.accent.withValues(alpha: 0.6) : p.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: enabled ? p.accentBright : p.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
