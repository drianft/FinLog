import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/dashboard/widgets/budget_evaluation_card.dart';
import 'package:finlog/features/dashboard/widgets/safe_spend_card.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/features/transfer_data/widgets/excel_transfer_sheet.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financeAsync = ref.watch(financeControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan Bulanan'),
        actions: [
          if (financeAsync.value != null) ...[
            IconButton(
              tooltip: 'Impor Excel / CSV',
              icon: const Icon(Icons.upload_file_rounded),
              onPressed: () =>
                  handleExcelImport(context, ref, financeAsync.value!),
            ),
            IconButton(
              tooltip: 'Expor Excel (.xlsx)',
              icon: const Icon(Icons.download_rounded),
              onPressed: () =>
                  handleExcelExport(context, financeAsync.value!),
            ),
          ],
        ],
      ),
      body: financeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat ringkasan: $err')),
        data: (finance) {
          final net = finance.summaryMonthIncome - finance.summaryMonthExpense;
          final totalExpense = finance.summaryMonthExpense;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Month selector
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Bulan sebelumnya',
                      onPressed: () => ref
                          .read(financeControllerProvider.notifier)
                          .changeSummaryMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      CurrencyFormatter.formatMonthYear(finance.summaryMonth),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Bulan berikutnya',
                      onPressed: () => ref
                          .read(financeControllerProvider.notifier)
                          .changeSummaryMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _CashflowCard(
                      label: 'Pemasukan',
                      amount: finance.summaryMonthIncome,
                      color: AppTheme.incomeGreen,
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CashflowCard(
                      label: 'Pengeluaran',
                      amount: finance.summaryMonthExpense,
                      color: AppTheme.expenseRed,
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Selisih Arus Kas',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      CurrencyFormatter.formatRupiah(net, showPlusSign: true),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: net >= 0
                            ? AppTheme.incomeGreen
                            : AppTheme.expenseRed,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              BudgetEvaluationCard(
                evaluation: finance.summaryEvaluation,
                onApplyRecommendation: () async {
                  final updated = await showBudgetSettingsSheet(
                    context,
                    initial: finance.budgetSettings,
                    evaluation: finance.summaryEvaluation,
                    prefillRecommendation: true,
                  );
                  if (updated != null) {
                    await ref
                        .read(financeControllerProvider.notifier)
                        .saveBudgetSettings(updated);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            behavior: SnackBarBehavior.floating,
                            duration: Duration(seconds: 2),
                            persist: false,
                            dismissDirection: DismissDirection.horizontal,
                            content: Text('Rekomendasi budget diterapkan'),
                          ),
                        );
                    }
                  }
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Pengeluaran per Kategori',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (finance.monthlyBreakdown.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.pie_chart_outline_rounded,
                        size: 38,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Belum ada pengeluaran pada bulan ini.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: finance.monthlyBreakdown.map((item) {
                      final ratio = totalExpense > 0
                          ? item.totalAmount / totalExpense
                          : 0.0;
                      final percent = (ratio * 100).round();
                      final color = Color(item.category.colorHex);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor:
                                      color.withValues(alpha: 0.14),
                                  child: Icon(
                                    AppIcons.fromName(item.category.iconName),
                                    size: 16,
                                    color: color,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.category.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        '${item.transactionCount} transaksi • $percent%',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.formatRupiah(
                                    item.totalAmount,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: Colors.grey.shade100,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Text(
                    'Aturan Merchant Otomatis',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppTheme.primarySeed,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'FinLog otomatis mengingat koreksi kategori merchant saat kamu mengetuk chip konfirmasi.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 10),
              if (finance.merchantRules.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    'Belum ada aturan tersimpan. Ubah kategori pada kartu konfirmasi (misalnya ubah "indomaret" ke Belanja) untuk melatih FinLog.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                )
              else
                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: finance.merchantRules.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: Colors.grey.shade100),
                    itemBuilder: (context, index) {
                      final rule = finance.merchantRules[index];
                      final cat = finance.categoryById(rule.categoryId);
                      final wallet = finance.walletById(rule.walletId);
                      return ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.storefront_rounded,
                          color: AppTheme.primarySeed,
                        ),
                        title: Text(
                          rule.pattern,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '→ ${cat?.name ?? "Kategori"}${wallet != null ? " (${wallet.name})" : ""} • ${rule.usageCount}x',
                        ),
                        trailing: IconButton(
                          tooltip: 'Hapus aturan',
                          icon: const Icon(Icons.delete_outline_rounded, size: 19),
                          onPressed: () {
                            if (rule.id != null) {
                              ref
                                  .read(financeControllerProvider.notifier)
                                  .deleteMerchantRule(rule.id!);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 22),
              ExcelTransferCard(finance: finance),
            ],
          );
        },
      ),
    );
  }
}

class _CashflowCard extends StatelessWidget {
  const _CashflowCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: color.withValues(alpha: 0.13),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            CurrencyFormatter.formatRupiah(amount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
