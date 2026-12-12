class BudgetSettings {
  const BudgetSettings({
    this.id = 1,
    required this.monthlyBudget,
    required this.fixedBills,
    this.savingsTarget = 0,
    this.resetDay = 1,
    required this.updatedAt,
  });

  final int id;
  final int monthlyBudget;
  final int fixedBills;
  final int savingsTarget;
  final int resetDay;
  final DateTime updatedAt;

  int get spendableMonthlyPool {
    final pool = monthlyBudget - fixedBills - savingsTarget;
    return pool > 0 ? pool : 0;
  }

  BudgetSettings copyWith({
    int? id,
    int? monthlyBudget,
    int? fixedBills,
    int? savingsTarget,
    int? resetDay,
    DateTime? updatedAt,
  }) {
    return BudgetSettings(
      id: id ?? this.id,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      fixedBills: fixedBills ?? this.fixedBills,
      savingsTarget: savingsTarget ?? this.savingsTarget,
      resetDay: resetDay ?? this.resetDay,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'monthly_budget': monthlyBudget,
      'fixed_bills': fixedBills,
      'savings_target': savingsTarget,
      'reset_day': resetDay,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory BudgetSettings.fromMap(Map<String, Object?> map) {
    return BudgetSettings(
      id: (map['id'] as num?)?.toInt() ?? 1,
      monthlyBudget: (map['monthly_budget'] as num?)?.toInt() ?? 3000000,
      fixedBills: (map['fixed_bills'] as num?)?.toInt() ?? 0,
      savingsTarget: (map['savings_target'] as num?)?.toInt() ?? 0,
      resetDay: (map['reset_day'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
