import 'savings_state.dart';

/// Persists multiple independent savings plans and tracks which one is active.
class MultiPlanStore {
  const MultiPlanStore({
    required this.activePlanId,
    required this.plans,
  });

  final String activePlanId;
  final List<SavingsState> plans;

  SavingsState get activeState {
    for (final p in plans) {
      if (p.plan.id == activePlanId) return p;
    }
    return plans.first;
  }

  MultiPlanStore copyWith({
    String? activePlanId,
    List<SavingsState>? plans,
  }) {
    return MultiPlanStore(
      activePlanId: activePlanId ?? this.activePlanId,
      plans: plans ?? this.plans,
    );
  }

  Map<String, dynamic> toJson() => {
    'activePlanId': activePlanId,
    'plans': plans.map((p) => p.toJson()).toList(),
  };

  factory MultiPlanStore.fromJson(Map<String, dynamic> json) {
    final plansList = (json['plans'] as List<dynamic>)
        .map((e) => SavingsState.fromJson(e as Map<String, dynamic>))
        .toList();
    final activeId = json['activePlanId'] as String? ??
        (plansList.isNotEmpty ? plansList.first.plan.id : '');
    return MultiPlanStore(activePlanId: activeId, plans: plansList);
  }
}
