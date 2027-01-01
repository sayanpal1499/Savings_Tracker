import 'package:flutter/material.dart';

import '../../../../domain/models/savings_withdrawal.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

/// Displays recent withdrawals from savings with their reason, category, and total impact.
class WithdrawalsHistoryCard extends StatelessWidget {
  const WithdrawalsHistoryCard({
    super.key,
    required this.withdrawals,
    required this.totalWithdrawn,
    required this.onWithdrawTap,
  });

  final List<SavingsWithdrawal> withdrawals;
  final double totalWithdrawn;
  final VoidCallback onWithdrawTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                size: 20,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Withdrawals & Impact',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onWithdrawTap,
                icon: const Icon(Icons.remove_circle_outline, size: 16),
                label: const Text('Withdraw'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFF59E0B),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            withdrawals.isEmpty
                ? 'No withdrawals recorded yet — 100% of your savings remain intact.'
                : 'Total withdrawn: ${AppFormatters.currency(totalWithdrawn)} across ${withdrawals.length} record(s)',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          if (withdrawals.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: p.border),
            const SizedBox(height: 10),
            for (final w in withdrawals.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        w.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.reason,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            AppFormatters.date(w.date),
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '-${AppFormatters.currency(w.amount)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
