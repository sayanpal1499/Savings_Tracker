import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

/// Modal sheet to pay back negative balance (oldest owed records first).
Future<void> showPayBackSheet({
  required BuildContext context,
  required int totalOwedPaise,
  required Future<bool> Function(double amount, {String note}) onConfirm,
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
    builder: (ctx) => _PayBackSheetBody(
      totalOwedPaise: totalOwedPaise,
      onConfirm: onConfirm,
    ),
  );
}

class _PayBackSheetBody extends StatefulWidget {
  const _PayBackSheetBody({
    required this.totalOwedPaise,
    required this.onConfirm,
  });

  final int totalOwedPaise;
  final Future<bool> Function(double amount, {String note}) onConfirm;

  @override
  State<_PayBackSheetBody> createState() => _PayBackSheetBodyState();
}

class _PayBackSheetBodyState extends State<_PayBackSheetBody> {
  late final TextEditingController _amountController;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final rupees = widget.totalOwedPaise / 100.0;
    _amountController = TextEditingController(
      text: rupees == rupees.roundToDouble()
          ? rupees.toInt().toString()
          : rupees.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p = context.palette;
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      setState(() => _errorText = 'Enter an amount greater than ₹0.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final ok = await widget.onConfirm(amount);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Paid back ${AppFormatters.currency(amount)}!'),
          backgroundColor: p.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _submitting = false;
        _errorText = 'Could not process pay back.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                  color: Colors.redAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restore_rounded,
                  color: Colors.redAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pay Back Owed Savings',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Total owed: ${AppFormatters.currency(widget.totalOwedPaise / 100.0)} (oldest paid first)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('pay_back_amount_field'),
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
            decoration: const InputDecoration(
              labelText: 'Amount to Pay Back (₹)',
              prefixText: '₹ ',
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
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
            key: const Key('confirm_pay_back_btn'),
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Paying Back...' : 'Confirm Pay Back'),
          ),
        ],
      ),
    );
  }
}
