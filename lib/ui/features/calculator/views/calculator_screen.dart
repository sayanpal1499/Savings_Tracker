import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/challenge_config.dart';
import '../../../../domain/models/savings_plan.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';
import '../../savings/view_models/savings_view_model.dart';

/// Interactive Savings Calculator, Custom Plan Builder, & Classic 365 Presets.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // 1. Goal-to-Daily Calculator state
  final _goalController = TextEditingController(text: '100000');
  double _months = 12;

  // 2. Custom Plan Builder state
  final _customNameController = TextEditingController(text: 'My Custom Goal');
  final _customGoalController = TextEditingController(text: '10000');
  DateTime _customStartDate = DateTime(2027, 1, 1);
  double _customMonths = 10;
  PlanStyle _customStyle = PlanStyle.equal;

  // 3. Classic 365 Presets state
  late ChallengeType _selectedType;
  late double _multiplier;
  late final TextEditingController _fixedAmountController;
  late DateTime _classicStartDate;

  @override
  void initState() {
    super.initState();
    final cfg = widget.viewModel.config;
    _selectedType = cfg.type;
    _multiplier = cfg.multiplier;
    _fixedAmountController = TextEditingController(
      text: cfg.fixedDailyAmount.toInt().toString(),
    );
    _classicStartDate = cfg.startDate;
    _customStartDate = widget.viewModel.todayDate;
  }

  @override
  void dispose() {
    _goalController.dispose();
    _customNameController.dispose();
    _customGoalController.dispose();
    _fixedAmountController.dispose();
    super.dispose();
  }

  DateTime _addMonths(DateTime start, int months) {
    final endExclusive = DateTime(start.year, start.month + months, start.day);
    return endExclusive.subtract(const Duration(days: 1));
  }

  SavingsPlan _buildCustomPlanPreview() {
    final start = DateTime(
      _customStartDate.year,
      _customStartDate.month,
      _customStartDate.day,
    );
    final end = _addMonths(start, _customMonths.toInt());
    final goalRupees = int.tryParse(_customGoalController.text.trim()) ?? 0;
    final name = _customNameController.text.trim();
    return SavingsPlan(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name.isEmpty ? 'Custom Savings Plan' : name,
      startDate: start,
      endDate: end,
      goalPaise: goalRupees * 100,
      style: _customStyle,
    );
  }

  ChallengeConfig get _classicPreviewConfig {
    final fixed = double.tryParse(_fixedAmountController.text.trim()) ?? 100;
    return ChallengeConfig(
      type: _selectedType,
      multiplier: _multiplier,
      fixedDailyAmount: fixed > 0 ? fixed : 100,
      startDate: _classicStartDate,
    );
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => onPicked(picked));
    }
  }

  Future<bool> _confirmSwitchPlan(String planTitle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Switch Savings Plan?'),
        content: Text(
          'Switching to "$planTitle" will start a fresh plan and clear current records. Old records will not be copied.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const Key('confirm_switch_plan_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Switch Plan'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _applyCustomPlan() async {
    final p = context.palette;
    final preview = _buildCustomPlanPreview();
    final n = preview.totalDays;
    final goalRupees = preview.goalPaise ~/ 100;
    if (goalRupees < n) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Goal must be at least ₹$n (₹1 per day for $n days).'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!await _confirmSwitchPlan(preview.name)) return;
    await widget.viewModel.applyCustomPlan(preview);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Activated "${preview.name}" ($n days)!'),
        backgroundColor: p.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _applyClassicPlan() async {
    final p = context.palette;
    if (!await _confirmSwitchPlan('Classic 365-Day Challenge')) return;
    await widget.viewModel.applyChallengeConfig(_classicPreviewConfig);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Updated classic 365-day savings challenge plan!'),
        backgroundColor: p.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmReset() async {
    final totalDays = widget.viewModel.plan.totalDays;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Progress?'),
        content: Text(
          'This will clear all $totalDays days and reset your total savings to ₹0.',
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

    // Goal-to-Daily Calculator math
    final targetGoal = double.tryParse(_goalController.text.trim()) ?? 0;
    final calcDays = (_months * 30.4375).round().clamp(1, 3650);
    final dailyNeeded = targetGoal > 0 ? targetGoal / calcDays : 0.0;
    final weeklyNeeded = dailyNeeded * 7;
    final monthlyNeeded = _months > 0 ? targetGoal / _months : 0.0;

    // Custom Plan preview math
    final customPlan = _buildCustomPlanPreview();
    final customDays = customPlan.totalDays;
    final customGoalRupees = customPlan.goalPaise ~/ 100;
    final customValid = customGoalRupees >= customDays;
    var customMin = 0.0;
    var customMax = 0.0;
    if (customValid) {
      final tiles = widget.viewModel.allocator.generateTilesForPlan(customPlan);
      customMin = tiles
          .map((t) => t.valueRupees)
          .reduce((a, b) => a < b ? a : b);
      customMax = tiles
          .map((t) => t.valueRupees)
          .reduce((a, b) => a > b ? a : b);
    }

    // Classic 365 preview math
    final classicPreview = _classicPreviewConfig;
    final classicTotal = classicPreview.totalGoal;
    final classicAvg = classicTotal / 365;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // 1. Custom Savings Plan Builder
        StaggeredEntrance(
          index: 0,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: p.accentBright,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Create Custom Savings Plan',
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
                  'Build a plan for any goal, duration, and daily style (Equal, Rising, or Falling).',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('custom_plan_name_field'),
                  controller: _customNameController,
                  style: TextStyle(color: p.textPrimary),
                  decoration: const InputDecoration(labelText: 'Plan Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('custom_plan_goal_field'),
                  controller: _customGoalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(color: p.textPrimary),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Total Goal (₹)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Duration',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      '${_customMonths.toInt()} months ($customDays days)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.accentBright,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _customMonths,
                  min: 1,
                  max: 36,
                  divisions: 35,
                  activeColor: p.accentBright,
                  onChanged: (v) => setState(() => _customMonths = v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Start Date',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${AppFormatters.date(customPlan.startDate)} → ${AppFormatters.date(customPlan.endDate)}',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  trailing: OutlinedButton.icon(
                    onPressed: () => _pickDate(
                      initial: _customStartDate,
                      onPicked: (d) => _customStartDate = d,
                    ),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Change'),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Daily Style',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    PlanStyle.equal,
                    PlanStyle.rising,
                    PlanStyle.falling,
                  ].map((style) {
                    final selected = _customStyle == style;
                    return ChoiceChip(
                      key: Key('custom_style_${style.name}'),
                      label: Text(style.label),
                      selected: selected,
                      selectedColor: p.accentSoft,
                      labelStyle: TextStyle(
                        color: selected ? p.accentBright : p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _customStyle = style),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (!customValid)
                  Text(
                    'Goal must be at least ₹$customDays (₹1 per day for $customDays days).',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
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
                          label: 'TOTAL',
                          amount: customGoalRupees.toDouble(),
                        ),
                        _CalcResultTile(label: 'MIN/DAY', amount: customMin),
                        _CalcResultTile(label: 'MAX/DAY', amount: customMax),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                ElevatedButton(
                  key: const Key('apply_custom_plan_btn'),
                  onPressed: customValid ? _applyCustomPlan : null,
                  child: const Text('Apply Custom Plan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 2. Goal-to-Daily Savings Calculator (existing)
        StaggeredEntrance(
          index: 1,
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
                      '${_months.toInt()} months (~$calcDays days)',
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
                      _CalcResultTile(label: 'DAILY', amount: dailyNeeded),
                      _CalcResultTile(label: 'WEEKLY', amount: weeklyNeeded),
                      _CalcResultTile(label: 'MONTHLY', amount: monthlyNeeded),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Classic 365 Presets
        StaggeredEntrance(
          index: 2,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.tune_rounded, color: p.accentBright, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Classic 365-Day Presets',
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
                    AppFormatters.date(_classicStartDate),
                    style: TextStyle(color: p.textSecondary),
                  ),
                  trailing: OutlinedButton.icon(
                    onPressed: () => _pickDate(
                      initial: _classicStartDate,
                      onPicked: (d) => _classicStartDate = d,
                    ),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Change'),
                  ),
                ),
                Divider(height: 20, color: p.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Projected Goal',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    AnimatedCurrencyText(
                      amount: classicTotal,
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
                  'Average ${AppFormatters.currency(classicAvg)} / day',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _applyClassicPlan,
                  child: const Text('Apply Classic Plan'),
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
