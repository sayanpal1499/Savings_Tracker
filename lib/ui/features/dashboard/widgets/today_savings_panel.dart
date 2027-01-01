import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/savings_day.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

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
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCompleteTarget() async {
    setState(() => _isSubmitting = true);
    await widget.onCompleteTarget();
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Day ${widget.todayDay.dayNumber} target (${AppFormatters.currency(widget.todayDay.targetAmount)}) logged!',
        ),
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.todayDay;
    final alreadySavedToday = day.isSaved;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.mintSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.savings_rounded,
                    color: AppColors.forestDark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'How much did you save today?',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Day ${day.dayNumber} • ${AppFormatters.date(day.date)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.slateText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: alreadySavedToday
                        ? AppColors.emerald
                        : AppColors.mintSurface,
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
                          ? Colors.white
                          : AppColors.forestDark,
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
              decoration: InputDecoration(
                hintText: 'Enter amount saved today (e.g. 100)',
                prefixText: '₹ ',
                prefixStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.darkText,
                ),
                suffixIcon: IconButton(
                  tooltip: 'Add a note',
                  icon: Icon(
                    _showNoteField
                        ? Icons.note_alt
                        : Icons.note_add_outlined,
                    color: AppColors.emerald,
                  ),
                  onPressed: () =>
                      setState(() => _showNoteField = !_showNoteField),
                ),
              ),
            ),
            if (_showNoteField) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  hintText: 'Optional note (e.g., Skipped takeout)',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amt in _quickAmounts)
                  ActionChip(
                    label: Text('+₹$amt'),
                    backgroundColor: AppColors.offWhite,
                    side: const BorderSide(color: AppColors.cardBorder),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.forestDark,
                    ),
                    onPressed: () => _addQuickAmount(amt),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (!alreadySavedToday) ...[
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('complete_today_target_btn'),
                      onPressed: _isSubmitting ? null : _handleCompleteTarget,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.emerald,
                        side: const BorderSide(color: AppColors.emerald),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
      ),
    );
  }
}
