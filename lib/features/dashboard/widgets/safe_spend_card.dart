import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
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
    final palette = switch (snapshot.status) {
      SafeSpendStatus.aman => const _CardPalette(
          bgTop: Color(0xFF0A2423),
          bgMid: Color(0xFF0E2F2E),
          bgBottom: Color(0xFF0F172A),
          accent: Color(0xFF2DD4BF),
          accentLight: Color(0xFF99F6E4),
        ),
      SafeSpendStatus.waspada => const _CardPalette(
          bgTop: Color(0xFF241B0E),
          bgMid: Color(0xFF2B2012),
          bgBottom: Color(0xFF141722),
          accent: Color(0xFFFBBF24),
          accentLight: Color(0xFFFDE68A),
        ),
      SafeSpendStatus.melebihi => const _CardPalette(
          bgTop: Color(0xFF2A1218),
          bgMid: Color(0xFF2E151C),
          bgBottom: Color(0xFF141622),
          accent: Color(0xFFFB7185),
          accentLight: Color(0xFFFECDD3),
        ),
    };

    final progress = snapshot.todayUsageRatio.clamp(0.0, 1.0);
    final percentUsed = (snapshot.todayUsageRatio * 100).round().clamp(0, 999);
    final formattedHero =
        CurrencyFormatter.formatRupiah(snapshot.safeToSpendToday);
    final isNegative = formattedHero.startsWith('-Rp');
    final prefix = isNegative ? '-Rp' : 'Rp';
    final numericPart = formattedHero.substring(prefix.length);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A161A).withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [palette.bgTop, palette.bgMid, palette.bgBottom],
              stops: const [0.0, 0.48, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Stack(
            children: [
              // Subtle ambient status glow (top-right)
              Positioned(
                top: -54,
                right: -42,
                child: IgnorePointer(
                  child: Container(
                    width: 185,
                    height: 185,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          palette.accent.withValues(alpha: 0.22),
                          palette.accent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Soft secondary sheen (bottom-left)
              Positioned(
                bottom: -70,
                left: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          palette.accentLight.withValues(alpha: 0.09),
                          palette.accentLight.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row: status dot pill + subtle label | Atur Budget
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color:
                                        palette.accent.withValues(alpha: 0.32),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: palette.accent,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: palette.accent
                                                .withValues(alpha: 0.7),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      snapshot.status.label,
                                      style: TextStyle(
                                        color: palette.accentLight,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Aman Jajan Hari Ini',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.68),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: InkWell(
                            onTap: onEditBudget,
                            borderRadius: BorderRadius.circular(13),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 13.5,
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Atur Budget',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.92),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Hero Rupiah display with refined typography
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: prefix,
                              style: TextStyle(
                                color: isNegative
                                    ? palette.accent
                                    : Colors.white.withValues(alpha: 0.56),
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                            TextSpan(
                              text: numericPart,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.0,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Usage info + percentage
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12,
                              ),
                              children: [
                                const TextSpan(text: 'Terpakai '),
                                TextSpan(
                                  text: CurrencyFormatter.formatRupiah(
                                    snapshot.spentToday,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      ' / ${CurrencyFormatter.formatRupiah(snapshot.dailyAllowance)}',
                                  style: const TextStyle(
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$percentUsed%',
                          style: TextStyle(
                            color: palette.accentLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    // Sleek gradient progress bar
                    Container(
                      height: 6,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress > 0 ? progress.clamp(0.03, 1.0) : 0,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [palette.accent, palette.accentLight],
                              ),
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.accent.withValues(alpha: 0.45),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Frosted metrics dock
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MiniMetric(
                              label: 'Sisa Bulan',
                              value: CurrencyFormatter.formatCompact(
                                snapshot.remainingMonth,
                              ),
                            ),
                          ),
                          _MetricDivider(),
                          Expanded(
                            child: _MiniMetric(
                              label: 'Tagihan Tetap',
                              value: CurrencyFormatter.formatCompact(
                                settings.fixedBills,
                              ),
                              alignCenter: true,
                            ),
                          ),
                          _MetricDivider(),
                          Expanded(
                            child: _MiniMetric(
                              label: 'Sisa Hari',
                              value: '${snapshot.daysRemainingInMonth} hari',
                              alignEnd: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardPalette {
  const _CardPalette({
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.accent,
    required this.accentLight,
  });

  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color accent;
  final Color accentLight;
}

class _MetricDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    this.alignCenter = false,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignCenter;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final alignment = alignEnd
        ? CrossAxisAlignment.end
        : (alignCenter ? CrossAxisAlignment.center : CrossAxisAlignment.start);
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.54),
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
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
  const _EvaluationBanner({
    required this.evaluation,
    required this.onApply,
  });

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
                  value: CurrencyFormatter.formatCompact(evaluation.totalIncome),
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
          if (evaluation.hasAnyData) ...[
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
          decoration: const InputDecoration(
            prefixText: 'Rp ',
            hintText: '0',
          ),
        ),
      ],
    );
  }
}
