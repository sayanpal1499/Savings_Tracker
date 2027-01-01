import 'package:flutter/material.dart';

import '../../../../domain/models/savings_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_primitives.dart';

/// Top-of-Dashboard selector listing all savings plans with round radio buttons,
/// plus Edit (rename) and Delete actions for each plan.
class PlanSelectorCard extends StatelessWidget {
  const PlanSelectorCard({
    super.key,
    required this.plans,
    required this.activePlanId,
    required this.onSelectPlan,
    required this.onRenamePlan,
    required this.onDeletePlan,
    required this.onAddPlanTap,
  });

  final List<SavingsState> plans;
  final String activePlanId;
  final ValueChanged<String> onSelectPlan;
  final Future<bool> Function(String planId, String newName) onRenamePlan;
  final Future<bool> Function(String planId) onDeletePlan;
  final VoidCallback onAddPlanTap;

  Future<void> _showRenameDialog(
    BuildContext context,
    SavingsState planState,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenamePlanDialog(initialName: planState.plan.name),
    );

    if (result != null && result.isNotEmpty) {
      await onRenamePlan(planState.plan.id, result);
    }
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    SavingsState planState,
  ) async {
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          'Delete "${planState.plan.name}"?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This will permanently delete this plan and its saved logs. Your other plans will not be affected.',
          style: TextStyle(color: p.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const Key('confirm_delete_plan_btn'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await onDeletePlan(planState.plan.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final canDelete = plans.length > 1;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.folder_special_rounded,
                size: 20,
                color: p.accentBright,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Savings Plans (${plans.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('add_new_plan_shortcut_btn'),
                onPressed: onAddPlanTap,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New Plan'),
                style: TextButton.styleFrom(
                  foregroundColor: p.accentBright,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RadioGroup<String>(
            groupValue: activePlanId,
            onChanged: (val) {
              if (val != null) onSelectPlan(val);
            },
            child: Column(
              children: [
                for (final planState in plans)
                  _PlanRow(
                    planState: planState,
                    isSelected: planState.plan.id == activePlanId,
                    canDelete: canDelete,
                    onSelect: () => onSelectPlan(planState.plan.id),
                    onEdit: () => _showRenameDialog(context, planState),
                    onDelete: () => _showDeleteDialog(context, planState),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.planState,
    required this.isSelected,
    required this.canDelete,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final SavingsState planState;
  final bool isSelected;
  final bool canDelete;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final saved = planState.totalSavedPaise / 100.0;
    final goal = planState.totalGoalPaise / 100.0;
    final pct = goal > 0 ? (saved / goal).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isSelected
            ? p.accentSoft.withValues(alpha: p.isDark ? 0.65 : 0.75)
            : p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('plan_row_${planState.plan.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onSelect,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.fromLTRB(4, 6, 6, 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? p.accentBright : p.border,
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Radio<String>(
                  key: Key('plan_radio_${planState.plan.id}'),
                  value: planState.plan.id,
                  activeColor: p.accentBright,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        planState.plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AppFormatters.currency(saved)} / ${AppFormatters.currency(goal)} • ${AppFormatters.percent(pct)} • ${planState.plan.totalDays}d',
                        style: TextStyle(
                          fontSize: 11,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('edit_plan_${planState.plan.id}'),
                  tooltip: 'Rename plan',
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: p.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                ),
                IconButton(
                  key: Key('delete_plan_${planState.plan.id}'),
                  tooltip: canDelete
                      ? 'Delete plan'
                      : 'Keep at least one plan',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: canDelete
                        ? Colors.redAccent
                        : p.textSecondary.withValues(alpha: 0.35),
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: canDelete ? onDelete : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RenamePlanDialog extends StatefulWidget {
  const _RenamePlanDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenamePlanDialog> createState() => _RenamePlanDialogState();
}

class _RenamePlanDialogState extends State<_RenamePlanDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.border),
      ),
      title: Text(
        'Edit Plan Name',
        style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
      ),
      content: TextField(
        key: const Key('rename_plan_field'),
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: p.textPrimary),
        decoration: const InputDecoration(labelText: 'Plan Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('confirm_rename_plan_btn'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
