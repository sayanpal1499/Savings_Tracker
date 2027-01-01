import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

/// Interactive modal window to withdraw/use money from accumulated savings,
/// showing the reason, category, and live impact on goal & progress.
Future<void> showWithdrawalSheet({
  required BuildContext context,
  required double availableBalance,
  required double totalGoal,
  required int totalDays,
  required Future<bool> Function({
    required double amount,
    required String reason,
    required String category,
  })
  onConfirm,
}) {
  final p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _WithdrawalSheetBody(
      availableBalance: availableBalance,
      totalGoal: totalGoal,
      totalDays: totalDays,
      onConfirm: onConfirm,
    ),
  );
}

class _WithdrawalSheetBody extends StatefulWidget {
  const _WithdrawalSheetBody({
    required this.availableBalance,
    required this.totalGoal,
    required this.totalDays,
    required this.onConfirm,
  });

  final double availableBalance;
  final double totalGoal;
  final int totalDays;
  final Future<bool> Function({
    required double amount,
    required String reason,
    required String category,
  })
  onConfirm;

  @override
  State<_WithdrawalSheetBody> createState() => _WithdrawalSheetBodyState();
}

class _WithdrawalSheetBodyState extends State<_WithdrawalSheetBody> {
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();
  String _selectedCategory = 'Emergency';
  bool _submitting = false;
  String? _errorText;

  static const _categories = [
    'Emergency',
    'Medical',
    'Bills',
    'Shopping',
    'Travel',
    'Other',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  double get _enteredAmount =>
      double.tryParse(_amountController.text.trim()) ?? 0.0;

  void _setFraction(double fraction) {
    final val = (widget.availableBalance * fraction).floorToDouble();
    _amountController.text = val > 0 ? val.toInt().toString() : '';
    setState(() => _errorText = null);
  }

  Future<void> _submit() async {
    final amount = _enteredAmount;
    final reason = _reasonController.text.trim();

    if (amount <= 0) {
      setState(() => _errorText = 'Enter an amount greater than ₹0.');
      return;
    }
    if (amount > widget.availableBalance) {
      setState(
        () => _errorText =
            'Cannot exceed available balance (${AppFormatters.currency(widget.availableBalance)}).',
      );
      return;
    }
    if (reason.isEmpty) {
      setState(() => _errorText = 'Please enter a reason for this withdrawal.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final ok = await widget.onConfirm(
      amount: amount,
      reason: reason,
      category: _selectedCategory,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Withdrew ${AppFormatters.currency(amount)} ($_selectedCategory).',
          ),
          backgroundColor: Colors.amber.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _submitting = false;
        _errorText = 'Withdrawal failed. Check amount and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final amount = _enteredAmount.clamp(0.0, widget.availableBalance);
    final newBalance = (widget.availableBalance - amount).clamp(
      0.0,
      double.infinity,
    );
    final currentProgress = widget.totalGoal > 0
        ? (widget.availableBalance / widget.totalGoal).clamp(0.0, 1.0)
        : 0.0;
    final newProgress = widget.totalGoal > 0
        ? (newBalance / widget.totalGoal).clamp(0.0, 1.0)
        : 0.0;
    final progressDrop = (currentProgress - newProgress) * 100;
    final currentRemaining = (widget.totalGoal - widget.availableBalance).clamp(
      0.0,
      double.infinity,
    );
    final newRemaining = (widget.totalGoal - newBalance).clamp(
      0.0,
      double.infinity,
    );
    final avgPerDay = widget.totalGoal > 0 && widget.totalDays > 0
        ? widget.totalGoal / widget.totalDays
        : 100.0;
    final equivalentDays = (amount / avgPerDay).ceil();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Color(0xFFF59E0B),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Withdraw from Savings',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Available: ${AppFormatters.currency(widget.availableBalance)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.accentBright,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('withdraw_amount_field'),
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            onChanged: (_) => setState(() => _errorText = null),
            decoration: const InputDecoration(
              labelText: 'Amount to Take (₹)',
              prefixText: '₹ ',
            ),
          ),
          if (widget.availableBalance > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                BouncyTapScale(
                  onTap: () => _setFraction(0.25),
                  child: Chip(
                    label: const Text('25%'),
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
                BouncyTapScale(
                  onTap: () => _setFraction(0.5),
                  child: Chip(
                    label: const Text('50%'),
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
                BouncyTapScale(
                  onTap: () => _setFraction(1.0),
                  child: Chip(
                    label: const Text('All'),
                    backgroundColor: p.surfaceElevated,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Category',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _categories.map((cat) {
              final selected = cat == _selectedCategory;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                selectedColor: p.accentSoft,
                backgroundColor: p.surfaceElevated,
                side: BorderSide(color: selected ? p.accent : p.border),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? p.accentBright : p.textSecondary,
                ),
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('withdraw_reason_field'),
            controller: _reasonController,
            maxLines: 2,
            style: TextStyle(color: p.textPrimary),
            onChanged: (_) => setState(() => _errorText = null),
            decoration: const InputDecoration(
              labelText: 'Reason for Withdrawal',
              hintText: 'e.g., Medical bill, urgent travel, family expense...',
            ),
          ),
          const SizedBox(height: 14),

          // Live Impact Preview
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: amount > 0
                    ? Colors.amber.withValues(alpha: 0.5)
                    : p.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      size: 16,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'IMPACT PREVIEW',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ImpactRow(
                  label: 'Available Balance',
                  value:
                      '${AppFormatters.currency(widget.availableBalance)} → ${AppFormatters.currency(newBalance)}',
                ),
                const SizedBox(height: 6),
                _ImpactRow(
                  label: 'Goal Progress',
                  value:
                      '${AppFormatters.percent(currentProgress)} → ${AppFormatters.percent(newProgress)} (-${progressDrop.toStringAsFixed(1)}%)',
                ),
                const SizedBox(height: 6),
                _ImpactRow(
                  label: 'Remaining to Goal',
                  value:
                      '${AppFormatters.currency(currentRemaining)} → ${AppFormatters.currency(newRemaining)}',
                ),
                if (amount > 0) ...[
                  const SizedBox(height: 6),
                  _ImpactRow(
                    label: 'Challenge Equivalent',
                    value: '~$equivalentDays day(s) of average savings',
                  ),
                ],
              ],
            ),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            key: const Key('confirm_withdraw_btn'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
            ),
            onPressed: _submitting || widget.availableBalance <= 0
                ? null
                : _submit,
            child: Text(
              _submitting ? 'Processing...' : 'Confirm Withdrawal',
            ),
          ),
        ],
      ),
    );
  }
}

class _ImpactRow extends StatelessWidget {
  const _ImpactRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: p.textSecondary)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
