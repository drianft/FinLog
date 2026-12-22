import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/utils/currency_formatter.dart';

enum BudgetHealthStatus {
  belumCukupData('Belum Cukup Data'),
  sehat('Sehat'),
  cukup('Cukup Baik'),
  perluEvaluasi('Perlu Evaluasi');

  const BudgetHealthStatus(this.label);

  final String label;
}

class BudgetRecommendation {
  const BudgetRecommendation({
    required this.monthlyBudget,
    required this.fixedBills,
    required this.savingsTarget,
    required this.spendablePool,
    required this.estimatedDailyAllowance,
    required this.rationale,
  });

  final int monthlyBudget;
  final int fixedBills;
  final int savingsTarget;
  final int spendablePool;
  final int estimatedDailyAllowance;
  final String rationale;
}

class BudgetEvaluation {
  const BudgetEvaluation({
    required this.periodMonth,
    required this.periodLabel,
    required this.totalIncome,
    required this.totalExpense,
    required this.essentialExpense,
    required this.nonEssentialExpense,
    required this.foodAndDrinkExpense,
    required this.essentialBreakdown,
    required this.nonEssentialBreakdown,
    required this.healthStatus,
    required this.insights,
    required this.recommendation,
  });

  final DateTime periodMonth;
  final String periodLabel;
  final int totalIncome;
  final int totalExpense;
  final int essentialExpense;
  final int nonEssentialExpense;
  final int foodAndDrinkExpense;
  final List<CategoryBreakdown> essentialBreakdown;
  final List<CategoryBreakdown> nonEssentialBreakdown;
  final BudgetHealthStatus healthStatus;
  final List<String> insights;
  final BudgetRecommendation recommendation;

  int get netCashflow => totalIncome - totalExpense;

  bool get hasIncomeData => totalIncome > 0;
  bool get hasExpenseData => totalExpense > 0;
  bool get hasAnyData => hasIncomeData || hasExpenseData;

  /// Ratio of essential expenses against income (or total expense if no income).
  double get essentialRatio {
    final base = totalIncome > 0 ? totalIncome : totalExpense;
    if (base <= 0) return 0;
    return essentialExpense / base;
  }

  /// Ratio of non-essential expenses against income (or total expense if no income).
  double get nonEssentialRatio {
    final base = totalIncome > 0 ? totalIncome : totalExpense;
    if (base <= 0) return 0;
    return nonEssentialExpense / base;
  }

  /// Ratio of net savings against income (0 when income == 0 or negative).
  double get savingsRatio {
    if (totalIncome <= 0 || netCashflow <= 0) return 0;
    return netCashflow / totalIncome;
  }
}

class BudgetEvaluator {
  const BudgetEvaluator._();

  static const Set<String> _essentialNames = {
    'makan & minum',
    'tagihan',
    'transportasi',
    'keluarga',
    'kesehatan',
    'pendidikan',
  };

  static const Set<String> _fixedObligationNames = {
    'tagihan',
    'keluarga',
  };

  static bool isEssentialCategory(String categoryName) {
    final lower = categoryName.trim().toLowerCase();
    if (_essentialNames.contains(lower)) return true;
    return lower.contains('makan') ||
        lower.contains('tagihan') ||
        lower.contains('transport') ||
        lower.contains('keluarga') ||
        lower.contains('kesehatan') ||
        lower.contains('pendidikan');
  }

  static bool isFixedObligationCategory(String categoryName) {
    final lower = categoryName.trim().toLowerCase();
    return _fixedObligationNames.contains(lower) ||
        lower.contains('tagihan') ||
        lower.contains('keluarga') ||
        lower.contains('internet') ||
        lower.contains('utang') ||
        lower.contains('cicilan');
  }

  static bool _isFixedObligation(String categoryName) =>
      isFixedObligationCategory(categoryName);

  static bool _isFoodAndDrink(String categoryName) {
    final lower = categoryName.trim().toLowerCase();
    return lower == 'makan & minum' || lower.contains('makan');
  }

  static BudgetEvaluation evaluate({
    required DateTime periodMonth,
    required int totalIncome,
    required int totalExpense,
    required List<CategoryBreakdown> breakdown,
    required BudgetSettings currentSettings,
    String? periodLabelOverride,
  }) {
    final periodLabel =
        periodLabelOverride ?? CurrencyFormatter.formatMonthYear(periodMonth);

    final essentialBreakdown = <CategoryBreakdown>[];
    final nonEssentialBreakdown = <CategoryBreakdown>[];

    int essentialExpense = 0;
    int nonEssentialExpense = 0;
    int foodAndDrinkExpense = 0;
    int fixedObligationExpense = 0;

    for (final item in breakdown) {
      if (isEssentialCategory(item.category.name)) {
        essentialBreakdown.add(item);
        essentialExpense += item.totalAmount;
        if (_isFoodAndDrink(item.category.name)) {
          foodAndDrinkExpense += item.totalAmount;
        }
        if (_isFixedObligation(item.category.name)) {
          fixedObligationExpense += item.totalAmount;
        }
      } else {
        nonEssentialBreakdown.add(item);
        nonEssentialExpense += item.totalAmount;
      }
    }

    // Status kesehatan keuangan
    final BudgetHealthStatus status;
    if (totalIncome == 0 && totalExpense == 0) {
      status = BudgetHealthStatus.belumCukupData;
    } else if (totalIncome > 0) {
      final expenseRatio = totalExpense / totalIncome;
      final wantsRatio = nonEssentialExpense / totalIncome;
      if (expenseRatio > 0.95 || totalExpense > totalIncome) {
        status = BudgetHealthStatus.perluEvaluasi;
      } else if (expenseRatio <= 0.80 && wantsRatio <= 0.30) {
        status = BudgetHealthStatus.sehat;
      } else {
        status = BudgetHealthStatus.cukup;
      }
    } else {
      // Hanya ada pengeluaran (pemasukan belum dicatat)
      final wantsShare =
          totalExpense > 0 ? nonEssentialExpense / totalExpense : 0.0;
      if (totalExpense > currentSettings.spendableMonthlyPool &&
          currentSettings.spendableMonthlyPool > 0) {
        status = BudgetHealthStatus.perluEvaluasi;
      } else if (wantsShare > 0.45) {
        status = BudgetHealthStatus.cukup;
      } else {
        status = BudgetHealthStatus.sehat;
      }
    }

    // Poin evaluasi konkret dalam Bahasa Indonesia
    final insights = _buildInsights(
      periodLabel: periodLabel,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      essentialExpense: essentialExpense,
      nonEssentialExpense: nonEssentialExpense,
      foodAndDrinkExpense: foodAndDrinkExpense,
      essentialBreakdown: essentialBreakdown,
      nonEssentialBreakdown: nonEssentialBreakdown,
    );

    // Rekomendasi angka budget realistis berdasarkan pemasukan & kebutuhan penting
    final recommendation = _buildRecommendation(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      essentialExpense: essentialExpense,
      fixedObligationExpense: fixedObligationExpense,
      foodAndDrinkExpense: foodAndDrinkExpense,
      currentSettings: currentSettings,
    );

    return BudgetEvaluation(
      periodMonth: periodMonth,
      periodLabel: periodLabel,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      essentialExpense: essentialExpense,
      nonEssentialExpense: nonEssentialExpense,
      foodAndDrinkExpense: foodAndDrinkExpense,
      essentialBreakdown: essentialBreakdown,
      nonEssentialBreakdown: nonEssentialBreakdown,
      healthStatus: status,
      insights: insights,
      recommendation: recommendation,
    );
  }

  static List<String> _buildInsights({
    required String periodLabel,
    required int totalIncome,
    required int totalExpense,
    required int essentialExpense,
    required int nonEssentialExpense,
    required int foodAndDrinkExpense,
    required List<CategoryBreakdown> essentialBreakdown,
    required List<CategoryBreakdown> nonEssentialBreakdown,
  }) {
    if (totalIncome == 0 && totalExpense == 0) {
      return [
        'Belum ada transaksi pada $periodLabel. Catat pemasukan (mis. "Gajian 5jt masuk bank") dan pengeluaran harianmu agar FinLog bisa mengevaluasi kebutuhan pentingmu.',
      ];
    }

    final insights = <String>[];

    // 1. Evaluasi pemasukan vs pengeluaran
    if (totalIncome > 0) {
      final spentPct = ((totalExpense / totalIncome) * 100).round();
      final net = totalIncome - totalExpense;
      if (net >= 0) {
        insights.add(
          'Pemasukan $periodLabel ${CurrencyFormatter.formatRupiah(totalIncome)}, terpakai $spentPct% (${CurrencyFormatter.formatRupiah(totalExpense)}), sisa ${CurrencyFormatter.formatRupiah(net)}.',
        );
      } else {
        insights.add(
          'Pengeluaran (${CurrencyFormatter.formatRupiah(totalExpense)}) melebihi pemasukan (${CurrencyFormatter.formatRupiah(totalIncome)}) sebesar ${CurrencyFormatter.formatRupiah(net.abs())}.',
        );
      }
    } else {
      insights.add(
        'Pemasukan $periodLabel belum tercatat. Catat gaji/pemasukan agar batas budget otomatis menyesuaikan penghasilanmu.',
      );
    }

    // 2. Sorotan pengeluaran penting (khususnya Makan & Minum)
    if (essentialExpense > 0) {
      final base = totalIncome > 0 ? totalIncome : totalExpense;
      final essentialPct = ((essentialExpense / base) * 100).round();
      final topEssentials = essentialBreakdown
          .take(3)
          .map(
            (b) =>
                '${b.category.name} (${CurrencyFormatter.formatCompact(b.totalAmount)})',
          )
          .join(', ');

      if (foodAndDrinkExpense > 0) {
        final foodPct = ((foodAndDrinkExpense / base) * 100).round();
        insights.add(
          'Pengeluaran penting total ${CurrencyFormatter.formatRupiah(essentialExpense)} ($essentialPct%), dengan Makan & Minum sebesar ${CurrencyFormatter.formatRupiah(foodAndDrinkExpense)} ($foodPct%). Rincian: $topEssentials.',
        );
      } else {
        insights.add(
          'Pengeluaran penting total ${CurrencyFormatter.formatRupiah(essentialExpense)} ($essentialPct%): $topEssentials.',
        );
      }
    } else if (totalExpense > 0) {
      insights.add(
        'Belum ada transaksi kategori penting (seperti Makan & Minum atau Tagihan) pada $periodLabel.',
      );
    }

    // 3. Evaluasi pengeluaran gaya hidup / keinginan
    if (nonEssentialExpense > 0) {
      final base = totalIncome > 0 ? totalIncome : totalExpense;
      final wantsPct = ((nonEssentialExpense / base) * 100).round();
      final topWant = nonEssentialBreakdown.first;
      if (totalIncome > 0 && wantsPct > 30) {
        insights.add(
          'Pengeluaran non-penting cukup tinggi ($wantsPct% dari pemasukan), paling besar di ${topWant.category.name} (${CurrencyFormatter.formatRupiah(topWant.totalAmount)}). Coba tekan ke bawah 30%.',
        );
      } else if (foodAndDrinkExpense > 0 &&
          nonEssentialExpense > foodAndDrinkExpense) {
        insights.add(
          'Pengeluaran ${topWant.category.name}/gaya hidup (${CurrencyFormatter.formatRupiah(nonEssentialExpense)}) lebih besar dari Makan & Minum (${CurrencyFormatter.formatRupiah(foodAndDrinkExpense)}).',
        );
      } else {
        insights.add(
          'Pengeluaran gaya hidup (${CurrencyFormatter.formatRupiah(nonEssentialExpense)}, $wantsPct%) masih terkendali.',
        );
      }
    }

    return insights;
  }

  static BudgetRecommendation _buildRecommendation({
    required int totalIncome,
    required int totalExpense,
    required int essentialExpense,
    required int fixedObligationExpense,
    required int foodAndDrinkExpense,
    required BudgetSettings currentSettings,
  }) {
    if (totalIncome == 0 && totalExpense == 0) {
      return const BudgetRecommendation(
        monthlyBudget: 0,
        fixedBills: 0,
        savingsTarget: 0,
        spendablePool: 0,
        estimatedDailyAllowance: 0,
        rationale:
            'Belum ada data transaksi; angka rekomendasi masih Rp0. Catat pemasukan serta pengeluaran agar FinLog bisa menghitung saran otomatis.',
      );
    }

    if (totalIncome == 0 && currentSettings.monthlyBudget <= 0) {
      return const BudgetRecommendation(
        monthlyBudget: 0,
        fixedBills: 0,
        savingsTarget: 0,
        spendablePool: 0,
        estimatedDailyAllowance: 0,
        rationale:
            'Pemasukan dan budget bulanan masih Rp0. Catat pemasukan atau atur budget manual agar rekomendasi bisa dihitung.',
      );
    }

    final baseBudget = totalIncome > 0
        ? totalIncome
        : currentSettings.monthlyBudget;

    final suggestedFixedBills = fixedObligationExpense > 0
        ? fixedObligationExpense.clamp(0, baseBudget)
        : currentSettings.fixedBills.clamp(0, baseBudget);

    // Kebutuhan pokok fleksibel (Makan & Minum, Transportasi, dll.)
    final flexibleEssentials =
        (essentialExpense - fixedObligationExpense).clamp(0, baseBudget);
    final availableAfterEssentials =
        (baseBudget - suggestedFixedBills - flexibleEssentials)
            .clamp(0, baseBudget);

    final idealSavings = _roundToTenThousand((baseBudget * 0.20).round());
    final maxRealisticSavings =
        _roundToTenThousand((availableAfterEssentials * 0.60).round());

    final suggestedSavings = totalIncome > 0
        ? (idealSavings <= maxRealisticSavings
            ? idealSavings
            : maxRealisticSavings)
        : currentSettings.savingsTarget.clamp(0, baseBudget - suggestedFixedBills);

    final spendablePool =
        (baseBudget - suggestedFixedBills - suggestedSavings).clamp(0, baseBudget);
    final estimatedDaily = (spendablePool / 30).floor();

    final String rationale;
    if (totalIncome > 0) {
      final foodPart = foodAndDrinkExpense > 0
          ? ' dan mengamankan kebutuhan Makan & Minum (${CurrencyFormatter.formatCompact(foodAndDrinkExpense)})'
          : '';
      rationale =
          'Disusun dari pemasukan aktual ${CurrencyFormatter.formatRupiah(totalIncome)}$foodPart dengan target tabungan ${CurrencyFormatter.formatCompact(suggestedSavings)}.';
    } else if (essentialExpense > 0) {
      rationale =
          'Menggunakan budget saat ini sambil mempertimbangkan pengeluaran penting tercatat (${CurrencyFormatter.formatCompact(essentialExpense)}). Catat pemasukan agar rekomendasi otomatis ikut pemasukanmu.';
    } else {
      rationale =
          'Menggunakan budget saat ini. Catat pemasukan agar rekomendasi otomatis menyesuaikan penghasilanmu.';
    }

    return BudgetRecommendation(
      monthlyBudget: baseBudget,
      fixedBills: suggestedFixedBills,
      savingsTarget: suggestedSavings,
      spendablePool: spendablePool,
      estimatedDailyAllowance: estimatedDaily,
      rationale: rationale,
    );
  }

  static int _roundToTenThousand(int value) {
    if (value <= 0) return 0;
    return ((value + 5000) ~/ 10000) * 10000;
  }
}
