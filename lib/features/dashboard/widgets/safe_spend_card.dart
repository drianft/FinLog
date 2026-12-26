import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/core/widgets/rupiah_text.dart';
import 'package:finlog/core/utils/safe_spend_calculator.dart';

class SafeSpendCard extends StatelessWidget {
  const SafeSpendCard({
    super.key,
    required this.snapshot,
    required this.settings,
    required this.onEditBudget,
  });

  final SafeSpendSnapshot snapshot;
  final BudgetSettings settings;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final accent = switch (snapshot.status) {
      SafeSpendStatus.aman => AppTheme.mint,
      SafeSpendStatus.waspada => const Color(0xFFFFD479),
      SafeSpendStatus.melebihi => const Color(0xFFFFBFC1),
    };
    final hasLimit = snapshot.dailyAllowance > 0;
    final usage = snapshot.todayUsageRatio;
    return Material(
      color: AppTheme.evergreen,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: Color(0xFFD9EFE8),
            fontSize: 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Sisa anggaran hari ini')),
                  IconButton(
                    tooltip: 'Atur anggaran bulanan',
                    onPressed: onEditBudget,
                    color: Colors.white,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              RupiahText(
                snapshot.safeToSpendToday,
                size: 38,
                color: snapshot.safeToSpendToday < 0 ? accent : Colors.white,
              ),
              const SizedBox(height: 14),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Text(
                    snapshot.status.label,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (hasLimit) Text('${(usage * 100).round()}% terpakai'),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: usage.clamp(0.0, 1.0),
                semanticsLabel: 'Pemakaian anggaran harian',
                color: accent,
                backgroundColor: const Color(0xFF386C65),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 12),
              _BudgetLine('Terpakai hari ini', snapshot.spentToday),
              _BudgetLine('Batas harian', snapshot.dailyAllowance),
              const Divider(height: 22, color: Color(0xFF48776F)),
              _BudgetLine(
                'Sisa bulan ini (${snapshot.daysRemainingInMonth} hari)',
                snapshot.remainingMonth,
              ),
              _BudgetLine('Tagihan tetap', settings.fixedBills),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetLine extends StatelessWidget {
  const _BudgetLine(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: 12,
        children: [
          Text(label),
          RupiahText(amount, size: 14, color: Colors.white),
        ],
      ),
    );
  }
}

Future<BudgetSettings?> showBudgetSettingsSheet(
  BuildContext context, {
  required BudgetSettings initial,
  BudgetEvaluation? evaluation,
  bool prefillRecommendation = false,
}) {
  return showModalBottomSheet<BudgetSettings>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _BudgetSettingsSheet(
      initial: initial,
      evaluation: evaluation,
      prefillRecommendation: prefillRecommendation,
    ),
  );
}

class _BudgetSettingsSheet extends StatefulWidget {
  const _BudgetSettingsSheet({
    required this.initial,
    this.evaluation,
    this.prefillRecommendation = false,
  });

  final BudgetSettings initial;
  final BudgetEvaluation? evaluation;
  final bool prefillRecommendation;

  @override
  State<_BudgetSettingsSheet> createState() => _BudgetSettingsSheetState();
}

class _BudgetSettingsSheetState extends State<_BudgetSettingsSheet> {
  late final TextEditingController _monthlyController;
  late final TextEditingController _fixedBillsController;
  late final TextEditingController _savingsController;

  @override
  void initState() {
    super.initState();
    final rec = widget.prefillRecommendation
        ? widget.evaluation?.recommendation
        : null;
    _monthlyController = TextEditingController(
      text: (rec?.monthlyBudget ?? widget.initial.monthlyBudget).toString(),
    );
    _fixedBillsController = TextEditingController(
      text: (rec?.fixedBills ?? widget.initial.fixedBills).toString(),
    );
    _savingsController = TextEditingController(
      text: (rec?.savingsTarget ?? widget.initial.savingsTarget).toString(),
    );
  }

  @override
  void dispose() {
    _monthlyController.dispose();
    _fixedBillsController.dispose();
    _savingsController.dispose();
    super.dispose();
  }

  int _parseInt(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(cleaned) ?? 0;
  }

  void _applyRecommendation(BudgetRecommendation rec) {
    HapticFeedback.selectionClick();
    setState(() {
      _monthlyController.text = rec.monthlyBudget.toString();
      _fixedBillsController.text = rec.fixedBills.toString();
      _savingsController.text = rec.savingsTarget.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthly = _parseInt(_monthlyController.text);
    final bills = _parseInt(_fixedBillsController.text);
    final savings = _parseInt(_savingsController.text);
    final spendable = (monthly - bills - savings).clamp(0, monthly);
    final eval = widget.evaluation;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Atur Budget Bulanan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Dipakai untuk menghitung indikator "Aman Jajan Hari Ini".',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            if (eval != null) ...[
              const SizedBox(height: 14),
              _EvaluationBanner(
                evaluation: eval,
                onApply: () => _applyRecommendation(eval.recommendation),
              ),
            ],
            const SizedBox(height: 14),
            _AmountField(
              label: 'Total Budget / Pemasukan Bulanan',
              controller: _monthlyController,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _AmountField(
              label: 'Tagihan Tetap (Kos, Listrik, Cicilan)',
              controller: _fixedBillsController,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _AmountField(
              label: 'Target Tabungan Bulanan (Opsional)',
              controller: _savingsController,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primarySeed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Dana Bebas Bulanan',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    CurrencyFormatter.formatRupiah(spendable),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primarySeed,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.of(context).pop(
                    widget.initial.copyWith(
                      monthlyBudget: monthly,
                      fixedBills: bills,
                      savingsTarget: savings,
                      updatedAt: DateTime.now(),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Simpan Budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvaluationBanner extends StatelessWidget {
  const _EvaluationBanner({required this.evaluation, required this.onApply});

  final BudgetEvaluation evaluation;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final rec = evaluation.recommendation;
    final statusColor = switch (evaluation.healthStatus) {
      BudgetHealthStatus.sehat => AppTheme.incomeGreen,
      BudgetHealthStatus.cukup => AppTheme.warningAmber,
      BudgetHealthStatus.perluEvaluasi => AppTheme.expenseRed,
      BudgetHealthStatus.belumCukupData => Colors.grey.shade600,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 16,
                color: AppTheme.primarySeed,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Evaluasi ${evaluation.periodLabel}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  evaluation.healthStatus.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _EvalStat(
                  label: 'Pemasukan',
                  value: CurrencyFormatter.formatCompact(
                    evaluation.totalIncome,
                  ),
                  color: AppTheme.incomeGreen,
                ),
              ),
              Expanded(
                child: _EvalStat(
                  label: 'Penting',
                  value: CurrencyFormatter.formatCompact(
                    evaluation.essentialExpense,
                  ),
                  color: AppTheme.primarySeed,
                ),
              ),
              Expanded(
                child: _EvalStat(
                  label: 'Makan & Minum',
                  value: CurrencyFormatter.formatCompact(
                    evaluation.foodAndDrinkExpense,
                  ),
                  color: const Color(0xFFEA580C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rec.rationale,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.grey.shade700,
              height: 1.35,
            ),
          ),
          if (evaluation.hasAnyData && rec.monthlyBudget > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                label: Text(
                  'Pakai Saran (${CurrencyFormatter.formatCompact(rec.monthlyBudget)} • ≈${CurrencyFormatter.formatCompact(rec.estimatedDailyAllowance)}/hari)',
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(
                    color: AppTheme.primarySeed.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EvalStat extends StatelessWidget {
  const _EvalStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onChanged,
          decoration: const InputDecoration(prefixText: 'Rp ', hintText: '0'),
        ),
      ],
    );
  }
}
