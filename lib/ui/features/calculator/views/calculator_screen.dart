import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/challenge_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';
import '../../savings/view_models/savings_view_model.dart';

/// Interactive Savings Calculator & 365-Day Challenge Plan Customizer.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _goalController = TextEditingController(text: '100000');
  double _months = 12;

  late ChallengeType _selectedType;
  late double _multiplier;
  late final TextEditingController _fixedAmountController;
  late DateTime _startDate;

  @override
  void initState() {
    super.initState();
    final cfg = widget.viewModel.config;
    _selectedType = cfg.type;
    _multiplier = cfg.multiplier;
    _fixedAmountController = TextEditingController(
      text: cfg.fixedDailyAmount.toInt().toString(),
    );
    _startDate = cfg.startDate;
  }

  @override
  void dispose() {
    _goalController.dispose();
    _fixedAmountController.dispose();
    super.dispose();
  }

  ChallengeConfig get _previewConfig {
    final fixed = double.tryParse(_fixedAmountController.text.trim()) ?? 100;
    return ChallengeConfig(
      type: _selectedType,
      multiplier: _multiplier,
      fixedDailyAmount: fixed > 0 ? fixed : 100,
      startDate: _startDate,
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _applyPlan() async {
    final p = context.palette;
    await widget.viewModel.applyChallengeConfig(_previewConfig);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Updated 365-day savings challenge plan!'),
        backgroundColor: p.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Progress?'),
        content: const Text(
          'This will clear all 365 saved days and reset your total savings to ₹0.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.viewModel.resetAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All progress reset to ₹0.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final targetGoal = double.tryParse(_goalController.text.trim()) ?? 0;
    final totalDays = (_months * 30.4375).round().clamp(1, 3650);
    final dailyNeeded = targetGoal > 0 ? targetGoal / totalDays : 0.0;
    final weeklyNeeded = dailyNeeded * 7;
    final monthlyNeeded = _months > 0 ? targetGoal / _months : 0.0;

    final preview = _previewConfig;
    final previewTotal = preview.totalGoal;
    final previewAvg = previewTotal / 365;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        StaggeredEntrance(
          index: 0,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calculate_rounded,
                      color: p.accentBright,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Goal Savings Calculator',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Calculate how much to save daily, weekly, or monthly to hit a custom target.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _goalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(color: p.textPrimary),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Target Savings Goal (₹)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Timeframe',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      '${_months.toInt()} months (~$totalDays days)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.accentBright,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _months,
                  min: 1,
                  max: 36,
                  divisions: 35,
                  activeColor: p.accentBright,
                  onChanged: (v) => setState(() => _months = v),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      _CalcResultTile(
                        label: 'DAILY',
                        amount: dailyNeeded,
                      ),
                      _CalcResultTile(
                        label: 'WEEKLY',
                        amount: weeklyNeeded,
                      ),
                      _CalcResultTile(
                        label: 'MONTHLY',
                        amount: monthlyNeeded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 1,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      color: p.accentBright,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '365-Day Challenge Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                RadioGroup<ChallengeType>(
                  groupValue: _selectedType,
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedType = val);
                  },
                  child: Column(
                    children: [
                      for (final type in ChallengeType.values)
                        RadioListTile<ChallengeType>(
                          contentPadding: EdgeInsets.zero,
                          activeColor: p.accentBright,
                          title: Text(
                            type.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: p.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            type.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                          value: type,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_selectedType == ChallengeType.fixed)
                  TextField(
                    controller: _fixedAmountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(color: p.textPrimary),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Daily Fixed Amount (₹)',
                      prefixText: '₹ ',
                    ),
                  )
                else ...[
                  Text(
                    'Challenge Multiplier',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [0.5, 1.0, 2.0, 5.0].map((m) {
                      final label = m == m.roundToDouble()
                          ? '${m.toInt()}x'
                          : '${m}x';
                      return ChoiceChip(
                        label: Text(label),
                        selected: _multiplier == m,
                        selectedColor: p.accentSoft,
                        labelStyle: TextStyle(
                          color: _multiplier == m
                              ? p.accentBright
                              : p.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _multiplier = m),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Challenge Start Date',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    AppFormatters.date(_startDate),
                    style: TextStyle(color: p.textSecondary),
                  ),
                  trailing: OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Change'),
                  ),
                ),
                Divider(height: 20, color: p.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Projected 365-Day Goal',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    AnimatedCurrencyText(
                      amount: previewTotal,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.accentBright,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Average ${AppFormatters.currency(previewAvg)} / day',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _applyPlan,
                  child: const Text('Apply Challenge Plan'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _confirmReset,
                  style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                  child: const Text('Reset All Progress'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CalcResultTile extends StatelessWidget {
  const _CalcResultTile({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: p.accentBright,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedCurrencyText(
            amount: amount,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
