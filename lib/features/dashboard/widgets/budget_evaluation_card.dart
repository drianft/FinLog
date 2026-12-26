import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/core/widgets/rupiah_text.dart';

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

    final rec = evaluation.recommendation;
    final allocations = [
      (
        label: 'Kebutuhan',
        color: AppTheme.evergreen,
        amount: evaluation.essentialExpense,
        ratio: evaluation.essentialRatio,
      ),
      (
        label: 'Gaya hidup',
        color: const Color(0xFFCA842D),
        amount: evaluation.nonEssentialExpense,
        ratio: evaluation.nonEssentialRatio,
      ),
      if (evaluation.hasIncomeData)
        (
          label: 'Sisa dana',
          color: const Color(0xFF56B9A0),
          amount: evaluation.netCashflow > 0 ? evaluation.netCashflow : 0,
          ratio: evaluation.savingsRatio,
        ),
    ];
    final details = [
      for (final item in evaluation.essentialBreakdown)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(item.category.name),
              RupiahText(item.totalAmount, size: 14),
            ],
          ),
        ),
      for (final line in evaluation.insights)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(line, style: const TextStyle(fontSize: 14, height: 1.45)),
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                const Text(
                  'Evaluasi Keuangan',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 17, color: badgeColor),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        evaluation.healthStatus.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (evaluation.hasAnyData) ...[
              if (evaluation.netCashflow >= 0 || !evaluation.hasIncomeData)
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    height: 9,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final part in allocations)
                          if (part.amount > 0)
                            Expanded(
                              flex: part.amount,
                              child: ColoredBox(color: part.color),
                            ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              for (final part in allocations)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 9, color: part.color),
                          const SizedBox(width: 8),
                          Flexible(child: Text(part.label)),
                          const SizedBox(width: 6),
                          Text(
                            part.ratio > 0 && part.ratio < 0.01
                                ? '<1%'
                                : '${(part.ratio * 100).round()}%',
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      RupiahText(part.amount, size: 15),
                    ],
                  ),
                ),
              if (details.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: const Text(
                    'Rincian evaluasi',
                    style: TextStyle(
                      color: AppTheme.primarySeed,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: details,
                ),
            ] else
              ...details,
            if (evaluation.hasAnyData && rec.monthlyBudget > 0) ...[
              const Divider(height: 20),
              const Text(
                'Saran anggaran bulan depan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              RupiahText(
                rec.monthlyBudget,
                size: 22,
                color: AppTheme.evergreen,
              ),
              const SizedBox(height: 4),
              Text(
                'Tagihan ${CurrencyFormatter.formatCompact(rec.fixedBills)} · Tabungan ${CurrencyFormatter.formatCompact(rec.savingsTarget)}\nSekitar ${CurrencyFormatter.formatRupiah(rec.estimatedDailyAllowance)} per hari',
                style: const TextStyle(color: AppTheme.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onApplyRecommendation();
                },
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Sesuaikan anggaran'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
