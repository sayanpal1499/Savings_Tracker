import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/savings_day.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Bottom sheet allowing the user to inspect or edit any single day's savings.
Future<void> showDayDetailSheet({
  required BuildContext context,
  required SavingsDay day,
  required Future<void> Function({
    required double savedAmount,
    required bool isSaved,
    required String note,
  })
  onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _DayDetailSheetBody(day: day, onSave: onSave),
  );
}

class _DayDetailSheetBody extends StatefulWidget {
  const _DayDetailSheetBody({required this.day, required this.onSave});

  final SavingsDay day;
  final Future<void> Function({
    required double savedAmount,
    required bool isSaved,
    required String note,
  })
  onSave;

  @override
  State<_DayDetailSheetBody> createState() => _DayDetailSheetBodyState();
}

class _DayDetailSheetBodyState extends State<_DayDetailSheetBody> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late bool _isSaved;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.day.isSaved;
    final initialAmount = widget.day.isSaved
        ? widget.day.savedAmount
        : widget.day.targetAmount;
    _amountController = TextEditingController(
      text: initialAmount == initialAmount.roundToDouble()
          ? initialAmount.toInt().toString()
          : initialAmount.toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: widget.day.note);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => _submitting = true);
    final parsed = double.tryParse(_amountController.text.trim()) ?? 0;
    await widget.onSave(
      savedAmount: _isSaved ? parsed : 0,
      isSaved: _isSaved && parsed > 0,
      note: _noteController.text.trim(),
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.mintSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Day ${widget.day.dayNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forestDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppFormatters.date(widget.day.date),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkText,
                ),
              ),
              const Spacer(),
              Text(
                'Target: ${AppFormatters.currency(widget.day.targetAmount)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Marked as Saved',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _isSaved
                  ? 'Counts toward your total savings & streak'
                  : 'Not yet completed',
            ),
            activeTrackColor: AppColors.emerald,
            value: _isSaved,
            onChanged: (val) => setState(() => _isSaved = val),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amountController,
            enabled: _isSaved,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Amount Saved (₹)',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g., Skipped coffee, bonus, pocket change...',
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _submitting ? null : _handleSave,
            child: Text(_submitting ? 'Saving...' : 'Save Changes'),
          ),
        ],
      ),
    );
  }
}
