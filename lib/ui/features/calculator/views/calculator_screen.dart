import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/challenge_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../savings/view_models/savings_view_model.dart';

/// Interactive Savings Calculator & 365-Day Challenge Plan Customizer.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Goal-to-Daily Calculator state
  final _goalController = TextEditingController(text: '100000');
  double _months = 12;

  // Challenge Customizer state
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
    await widget.viewModel.applyChallengeConfig(_previewConfig);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Updated 365-day savings challenge plan!'),
        backgroundColor: AppColors.emerald,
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
        // 1. Goal-to-Daily Savings Calculator
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.calculate_rounded,
                      color: AppColors.emerald,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Goal Savings Calculator',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Calculate how much to save daily, weekly, or monthly to hit a custom target.',
                  style: TextStyle(fontSize: 12, color: AppColors.slateText),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _goalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                    const Text(
                      'Timeframe',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkText,
                      ),
                    ),
                    Text(
                      '${_months.toInt()} months (~$totalDays days)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.emerald,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _months,
                  min: 1,
                  max: 36,
                  divisions: 35,
                  activeColor: AppColors.emerald,
                  onChanged: (v) => setState(() => _months = v),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.mintSurface.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      _CalcResultTile(
                        label: 'DAILY',
                        value: AppFormatters.currency(dailyNeeded),
                      ),
                      _CalcResultTile(
                        label: 'WEEKLY',
                        value: AppFormatters.currency(weeklyNeeded),
                      ),
                      _CalcResultTile(
                        label: 'MONTHLY',
                        value: AppFormatters.currency(monthlyNeeded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. 365-Day Challenge Customizer
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      color: AppColors.emerald,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '365-Day Challenge Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkText,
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
                          activeColor: AppColors.emerald,
                          title: Text(
                            type.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            type.description,
                            style: const TextStyle(fontSize: 12),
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
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Daily Fixed Amount (₹)',
                      prefixText: '₹ ',
                    ),
                  )
                else ...[
                  const Text(
                    'Challenge Multiplier',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkText,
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
                        selectedColor: AppColors.mintSurface,
                        onSelected: (_) => setState(() => _multiplier = m),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Challenge Start Date',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(AppFormatters.date(_startDate)),
                  trailing: OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Change'),
                  ),
                ),
                const Divider(height: 20, color: AppColors.cardBorder),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Projected 365-Day Goal',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.slateText,
                      ),
                    ),
                    Text(
                      AppFormatters.currency(previewTotal),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forestDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Average ${AppFormatters.currency(previewAvg)} / day',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.slateText,
                  ),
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
  const _CalcResultTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.emerald,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.forestDark,
            ),
          ),
        ],
      ),
    );
  }
}
