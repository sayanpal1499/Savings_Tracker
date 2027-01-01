import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../../domain/services/savings_allocator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';
import 'deposit_allocation_dialog.dart';

/// Interactive panel asking "How much have you saved today?" with preview + confirmation.
class TodaySavingsPanel extends StatefulWidget {
  const TodaySavingsPanel({
    super.key,
    required this.todayDay,
    required this.onPlanDeposit,
    required this.onConfirmExact,
    required this.onConfirmSplit,
    required this.onConfirmAdditional,
    required this.onConfirmExtraOnly,
  });

  final SavingsDay todayDay;
  final DepositPlan Function(double amount) onPlanDeposit;
  final Future<bool> Function(ExactAllocation allocation, {String note})
  onConfirmExact;
  final Future<bool> Function(SplitAllocation allocation, {String note})
  onConfirmSplit;
  final Future<bool> Function(AdditionalAllocation allocation, {String note})
  onConfirmAdditional;
  final Future<bool> Function(int amountPaise, {String note})
  onConfirmExtraOnly;

  @override
  State<TodaySavingsPanel> createState() => _TodaySavingsPanelState();
}

class _TodaySavingsPanelState extends State<TodaySavingsPanel> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _showNoteField = false;
  bool _isSubmitting = false;

  static const _quickAmounts = [50, 100, 200, 500];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _addQuickAmount(int delta) {
    final current = double.tryParse(_amountController.text.trim()) ?? 0;
    final next = current + delta;
    _amountController.text = next == next.roundToDouble()
        ? next.toInt().toString()
        : next.toStringAsFixed(2);
  }

  Future<void> _startDepositFlow(double amount, {bool clearInputs = true}) async {
    final p = context.palette;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an amount greater than ₹0 to log.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final plan = widget.onPlanDeposit(amount);
    if (!plan.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            plan.errorReason ?? 'Could not log savings for today.',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final choice = await showDepositAllocationDialog(
      context: context,
      plan: plan,
    );
    if (!mounted || choice == null || choice == DepositChoice.cancel) return;

    setState(() => _isSubmitting = true);
    final note = _noteController.text.trim();
    var ok = false;
    var message = '';

    switch (choice) {
      case DepositChoice.exact:
        if (plan.exactOption != null) {
          ok = await widget.onConfirmExact(plan.exactOption!, note: note);
          message =
              'Saved ${AppFormatters.currency(plan.exactOption!.tile.valueRupees)} for ${AppFormatters.date(plan.exactOption!.date)}!';
        }
      case DepositChoice.split:
        if (plan.splitOption != null) {
          final s = plan.splitOption!;
          ok = await widget.onConfirmSplit(s, note: note);
          message =
              'Split saved: ${AppFormatters.currency(s.firstTile.valueRupees)} + ${AppFormatters.currency(s.secondTile.valueRupees)}!';
        }
      case DepositChoice.additional:
        if (plan.additionalOption != null) {
          final a = plan.additionalOption!;
          ok = await widget.onConfirmAdditional(a, note: note);
          message =
              'Marked ${AppFormatters.currency(a.tile.valueRupees)} + ${AppFormatters.currency(a.extraPaise / 100.0)} extra!';
        }
      case DepositChoice.extraOnly:
        ok = await widget.onConfirmExtraOnly(plan.amountPaise, note: note);
        message =
            'Added ${AppFormatters.currency(plan.amountPaise / 100.0)} to extra savings!';
      case DepositChoice.cancel:
        break;
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      if (ok && clearInputs) {
        _amountController.clear();
        _noteController.clear();
        _showNoteField = false;
      }
    });

    if (ok && message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: p.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _submitCustomAmount() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    await _startDepositFlow(amount, clearInputs: true);
  }

  Future<void> _handleCompleteTarget() async {
    await _startDepositFlow(widget.todayDay.targetAmount, clearInputs: false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final day = widget.todayDay;
    final alreadySavedToday = day.isSaved;

    return GlassCard(
      glow: !alreadySavedToday,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.savings_rounded,
                  color: p.accentBright,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How much did you save today?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Day ${day.dayNumber} • ${AppFormatters.date(day.date)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: alreadySavedToday ? p.accent : p.accentSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  alreadySavedToday
                      ? 'Saved ${AppFormatters.currency(day.savedAmount)}'
                      : 'Goal: ${AppFormatters.currency(day.targetAmount)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: alreadySavedToday
                        ? (p.isDark ? const Color(0xFF041411) : Colors.white)
                        : p.accentBright,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('today_amount_field'),
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: TextStyle(
              color: p.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'Enter amount saved today (e.g. 100)',
              prefixText: '₹ ',
              prefixStyle: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: p.accentBright,
              ),
              suffixIcon: IconButton(
                tooltip: 'Add a note',
                icon: Icon(
                  _showNoteField ? Icons.note_alt : Icons.note_add_outlined,
                  color: p.accentBright,
                ),
                onPressed: () =>
                    setState(() => _showNoteField = !_showNoteField),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: _showNoteField
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextField(
                      controller: _noteController,
                      style: TextStyle(color: p.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Optional note (e.g., Skipped takeout)',
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amt in _quickAmounts)
                BouncyTapScale(
                  onTap: () => _addQuickAmount(amt),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      '+₹$amt',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: p.accentBright,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (!alreadySavedToday) ...[
                Expanded(
                  child: OutlinedButton(
                    key: const Key('complete_today_target_btn'),
                    onPressed: _isSubmitting ? null : _handleCompleteTarget,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.accentBright,
                      side: BorderSide(color: p.accent),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Save ${AppFormatters.currency(day.targetAmount)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton(
                  key: const Key('log_today_savings_btn'),
                  onPressed: _isSubmitting ? null : _submitCustomAmount,
                  child: Text(
                    alreadySavedToday ? 'Add More Today' : 'Log Savings',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
