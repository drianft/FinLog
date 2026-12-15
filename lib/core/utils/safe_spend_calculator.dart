import 'package:finlog/core/models/budget_settings.dart';

enum SafeSpendStatus {
  aman('Aman'),
  waspada('Waspada'),
  melebihi('Melebihi Batas');

  const SafeSpendStatus(this.label);

  final String label;
}

class SafeSpendSnapshot {
  const SafeSpendSnapshot({
    required this.spendableMonthlyPool,
    required this.spentThisMonth,
    required this.spentToday,
    required this.remainingMonth,
    required this.daysRemainingInMonth,
    required this.dailyAllowance,
    required this.safeToSpendToday,
    required this.status,
  });

  final int spendableMonthlyPool;
  final int spentThisMonth;
  final int spentToday;
  final int remainingMonth;
  final int daysRemainingInMonth;
  final int dailyAllowance;
  final int safeToSpendToday;
  final SafeSpendStatus status;

  /// Progress of today's spending relative to [dailyAllowance] (0.0 to 1.0+).
  double get todayUsageRatio {
    if (dailyAllowance <= 0) return spentToday > 0 ? 1.0 : 0.0;
    return spentToday / dailyAllowance;
  }

  /// Evaluates if purchasing [amount] today is safe within today's and monthly budget.
  AffordabilityAssessment assessPurchase(int amount, {int? totalWalletBalance}) {
    if (amount <= 0) {
      return const AffordabilityAssessment(
        isSafeToday: true,
        isSafeMonthly: true,
        hasEnoughBalance: true,
        remainingAfterToday: 0,
        remainingAfterMonth: 0,
      );
    }

    final remainingAfterToday = safeToSpendToday - amount;
    final remainingAfterMonth = remainingMonth - amount;
    final hasEnoughBalance =
        totalWalletBalance == null || totalWalletBalance >= amount;

    return AffordabilityAssessment(
      isSafeToday: remainingAfterToday >= 0,
      isSafeMonthly: remainingAfterMonth >= 0,
      hasEnoughBalance: hasEnoughBalance,
      remainingAfterToday: remainingAfterToday,
      remainingAfterMonth: remainingAfterMonth,
    );
  }
}

class AffordabilityAssessment {
  const AffordabilityAssessment({
    required this.isSafeToday,
    required this.isSafeMonthly,
    required this.hasEnoughBalance,
    required this.remainingAfterToday,
    required this.remainingAfterMonth,
  });

  final bool isSafeToday;
  final bool isSafeMonthly;
  final bool hasEnoughBalance;
  final int remainingAfterToday;
  final int remainingAfterMonth;
}

class SafeSpendCalculator {
  const SafeSpendCalculator._();

  /// Calculates "Aman Jajan Hari Ini" based on monthly budget settings,
  /// total monthly spending, and today's spending.
  ///
  /// When [fixedBillsSpentThisMonth] / [fixedBillsSpentToday] are supplied,
  /// spending on fixed-bill categories up to [BudgetSettings.fixedBills] is
  /// treated as already reserved (preventing double-counting against the
  /// spendable monthly pool). Any overspend beyond [BudgetSettings.fixedBills]
  /// still reduces the spendable pool.
  static SafeSpendSnapshot calculate({
    required BudgetSettings settings,
    required int spentThisMonth,
    required int spentToday,
    int fixedBillsSpentThisMonth = 0,
    int fixedBillsSpentToday = 0,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final daysInMonth = DateTime(current.year, current.month + 1, 0).day;
    final daysRemaining = (daysInMonth - current.day + 1).clamp(1, daysInMonth);

    final pool = settings.spendableMonthlyPool;

    // Avoid double-counting fixed bills already deducted from spendableMonthlyPool
    final clampedFixedMonth = fixedBillsSpentThisMonth.clamp(0, spentThisMonth);
    final clampedFixedToday =
        fixedBillsSpentToday.clamp(0, clampedFixedMonth).clamp(0, spentToday);
    final fixedBeforeToday =
        (clampedFixedMonth - clampedFixedToday).clamp(0, clampedFixedMonth);

    final coveredFixedMonth = clampedFixedMonth.clamp(0, settings.fixedBills);
    final remainingFixedAllowanceToday =
        (settings.fixedBills - fixedBeforeToday).clamp(0, settings.fixedBills);
    final coveredFixedToday =
        clampedFixedToday.clamp(0, remainingFixedAllowanceToday);

    final effectiveSpentMonth =
        (spentThisMonth - coveredFixedMonth).clamp(0, spentThisMonth);
    final effectiveSpentToday =
        (spentToday - coveredFixedToday).clamp(0, spentToday);

    final spentBeforeToday =
        (effectiveSpentMonth - effectiveSpentToday).clamp(0, effectiveSpentMonth);
    final remainingAtStartOfToday = pool - spentBeforeToday;
    final dailyAllowance = remainingAtStartOfToday <= 0
        ? 0
        : (remainingAtStartOfToday / daysRemaining).floor();

    final safeToday = dailyAllowance - effectiveSpentToday;
    final remainingMonth = pool - effectiveSpentMonth;

    final SafeSpendStatus status;
    if (safeToday < 0 || remainingMonth < 0) {
      status = SafeSpendStatus.melebihi;
    } else if (dailyAllowance > 0 &&
        safeToday <= (dailyAllowance * 0.25).round()) {
      status = SafeSpendStatus.waspada;
    } else {
      status = SafeSpendStatus.aman;
    }

    return SafeSpendSnapshot(
      spendableMonthlyPool: pool,
      spentThisMonth: effectiveSpentMonth,
      spentToday: effectiveSpentToday,
      remainingMonth: remainingMonth,
      daysRemainingInMonth: daysRemaining,
      dailyAllowance: dailyAllowance,
      safeToSpendToday: safeToday,
      status: status,
    );
  }
}
