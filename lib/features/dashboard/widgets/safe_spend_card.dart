import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/theme/app_theme.dart';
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
    final gradientColors = switch (snapshot.status) {
      SafeSpendStatus.aman => const [Color(0xFF0F766E), Color(0xFF0D9488)],
      SafeSpendStatus.waspada => const [Color(0xFFB45309), Color(0xFFD97706)],
      SafeSpendStatus.melebihi => const [Color(0xFFB91C1C), Color(0xFFDC2626)],
    };

    final badgeColor = Colors.white.withValues(alpha: 0.2);
    final progress = snapshot.todayUsageRatio.clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      snapshot.status == SafeSpendStatus.aman
                          ? Icons.verified_rounded
                          : Icons.warning_amber_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Aman Jajan Hari Ini • ${snapshot.status.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: onEditBudget,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune_rounded, size: 15, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Atur Budget',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            CurrencyFormatter.formatRupiah(snapshot.safeToSpendToday),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Terpakai hari ini ${CurrencyFormatter.formatRupiah(snapshot.spentToday)} dari jatah ${CurrencyFormatter.formatRupiah(snapshot.dailyAllowance)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniMetric(
                label: 'Sisa Bulan Ini',
                value: CurrencyFormatter.formatCompact(snapshot.remainingMonth),
              ),
              _MiniMetric(
                label: 'Tagihan Tetap',
                value: CurrencyFormatter.formatCompact(settings.fixedBills),
              ),
              _MiniMetric(
                label: 'Sisa Hari',
                value: '${snapshot.daysRemainingInMonth} hari',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

Future<BudgetSettings?> showBudgetSettingsSheet(
  BuildContext context, {
  required BudgetSettings initial,
}) {
  return showModalBottomSheet<BudgetSettings>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _BudgetSettingsSheet(initial: initial),
  );
}

class _BudgetSettingsSheet extends StatefulWidget {
  const _BudgetSettingsSheet({required this.initial});

  final BudgetSettings initial;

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
    _monthlyController =
        TextEditingController(text: widget.initial.monthlyBudget.toString());
    _fixedBillsController =
        TextEditingController(text: widget.initial.fixedBills.toString());
    _savingsController =
        TextEditingController(text: widget.initial.savingsTarget.toString());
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

  @override
  Widget build(BuildContext context) {
    final monthly = _parseInt(_monthlyController.text);
    final bills = _parseInt(_fixedBillsController.text);
    final savings = _parseInt(_savingsController.text);
    final spendable = (monthly - bills - savings).clamp(0, monthly);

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
            const SizedBox(height: 16),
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
