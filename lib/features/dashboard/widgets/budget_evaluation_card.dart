import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/currency_formatter.dart';

class BudgetEvaluationCard extends StatelessWidget {
  const BudgetEvaluationCard({
    super.key,
    required this.evaluation,
    required this.onApplyRecommendation,
  });

  final BudgetEvaluation evaluation;
  final VoidCallback onApplyRecommendation;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeIcon) = switch (evaluation.healthStatus) {
      BudgetHealthStatus.sehat => (
          AppTheme.incomeGreen,
          Icons.verified_rounded,
        ),
      BudgetHealthStatus.cukup => (
          AppTheme.warningAmber,
          Icons.insights_rounded,
        ),
      BudgetHealthStatus.perluEvaluasi => (
          AppTheme.expenseRed,
          Icons.warning_amber_rounded,
        ),
      BudgetHealthStatus.belumCukupData => (
          Colors.grey.shade600,
          Icons.auto_graph_rounded,
        ),
    };

    final totalBarBase = evaluation.totalIncome > 0
        ? evaluation.totalIncome
        : (evaluation.totalExpense > 0 ? evaluation.totalExpense : 1);

    final essentialFlex =
        ((evaluation.essentialExpense / totalBarBase) * 100).round().clamp(0, 100);
    final nonEssentialFlex =
        ((evaluation.nonEssentialExpense / totalBarBase) * 100)
            .round()
            .clamp(0, 100 - essentialFlex);
    final savingsFlex = (100 - essentialFlex - nonEssentialFlex).clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Evaluasi Keuangan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 14, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      evaluation.healthStatus.label,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Proporsi Penting vs Gaya Hidup vs Sisa
          if (evaluation.hasAnyData) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    if (essentialFlex > 0)
                      Expanded(
                        flex: essentialFlex,
                        child: Container(color: AppTheme.primarySeed),
                      ),
                    if (nonEssentialFlex > 0)
                      Expanded(
                        flex: nonEssentialFlex,
                        child: Container(color: AppTheme.warningAmber),
                      ),
                    if (savingsFlex > 0)
                      Expanded(
                        flex: savingsFlex,
                        child: Container(color: Colors.grey.shade200),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _RatioLegend(
                    color: AppTheme.primarySeed,
                    label: 'Penting',
                    amount: evaluation.essentialExpense,
                    percent: (evaluation.essentialRatio * 100).round(),
                  ),
                ),
                Expanded(
                  child: _RatioLegend(
                    color: AppTheme.warningAmber,
                    label: 'Gaya Hidup',
                    amount: evaluation.nonEssentialExpense,
                    percent: (evaluation.nonEssentialRatio * 100).round(),
                  ),
                ),
                if (evaluation.hasIncomeData)
                  Expanded(
                    child: _RatioLegend(
                      color: AppTheme.incomeGreen,
                      label: 'Sisa/Tabung',
                      amount: evaluation.netCashflow > 0
                          ? evaluation.netCashflow
                          : 0,
                      percent: (evaluation.savingsRatio * 100).round(),
                    ),
                  ),
              ],
            ),
            if (evaluation.essentialBreakdown.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Rincian Pengeluaran Penting',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: evaluation.essentialBreakdown.map((item) {
                  final color = Color(item.category.colorHex);
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withValues(alpha: 0.22)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.fromName(item.category.iconName),
                          size: 13,
                          color: color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${item.category.name}: ${CurrencyFormatter.formatCompact(item.totalAmount)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
          ],
          // Poin evaluasi
          ...evaluation.insights.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: AppTheme.primarySeed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (evaluation.hasAnyData &&
              evaluation.recommendation.monthlyBudget > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primarySeed.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: AppTheme.primarySeed,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Rekomendasi Budget Berikutnya',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primarySeed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Budget ${CurrencyFormatter.formatCompact(evaluation.recommendation.monthlyBudget)} • Tagihan ${CurrencyFormatter.formatCompact(evaluation.recommendation.fixedBills)} • Tabungan ${CurrencyFormatter.formatCompact(evaluation.recommendation.savingsTarget)} (≈ ${CurrencyFormatter.formatCompact(evaluation.recommendation.estimatedDailyAllowance)}/hari)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        onApplyRecommendation();
                      },
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const Text('Sesuaikan & Terapkan ke Budget'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatioLegend extends StatelessWidget {
  const _RatioLegend({
    required this.color,
    required this.label,
    required this.amount,
    required this.percent,
  });

  final Color color;
  final String label;
  final int amount;
  final int percent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '$label ($percent%)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyFormatter.formatCompact(amount),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
