import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

/// Interactive panel asking "How much have you saved today?" with quick-log actions.
class TodaySavingsPanel extends StatefulWidget {
  const TodaySavingsPanel({
    super.key,
    required this.todayDay,
    required this.onLogSavings,
    required this.onCompleteTarget,
  });

  final SavingsDay todayDay;
  final Future<void> Function(double amount, {String? note, bool accumulate})
  onLogSavings;
  final Future<void> Function() onCompleteTarget;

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

  Future<void> _submitCustomAmount({required bool accumulate}) async {
    final p = context.palette;
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an amount greater than ₹0 to log.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final noteText = _noteController.text.trim();
    await widget.onLogSavings(
      amount,
      note: noteText.isEmpty ? null : noteText,
      accumulate: accumulate,
    );

    if (!mounted) return;
    _amountController.clear();
    _noteController.clear();
    setState(() {
      _isSubmitting = false;
      _showNoteField = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved ${AppFormatters.currency(amount)} for Day ${widget.todayDay.dayNumber}!',
        ),
        backgroundColor: p.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCompleteTarget() async {
    final p = context.palette;
    setState(() => _isSubmitting = true);
    await widget.onCompleteTarget();
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Day ${widget.todayDay.dayNumber} target (${AppFormatters.currency(widget.todayDay.targetAmount)}) logged!',
        ),
        backgroundColor: p.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                  onPressed: _isSubmitting
                      ? null
                      : () => _submitCustomAmount(
                          accumulate: alreadySavedToday,
                        ),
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
