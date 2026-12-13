import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';

class TransactionHistorySection extends StatefulWidget {
  const TransactionHistorySection({
    super.key,
    required this.finance,
    required this.transactions,
    required this.filter,
    required this.onSearchChanged,
    required this.onSelectDatePreset,
    required this.onSelectSpecificDate,
    required this.onToggleCategory,
    required this.onToggleType,
    required this.onClearFilters,
    required this.onDeleteTransaction,
  });

  final FinanceState finance;
  final List<TransactionModel> transactions;
  final TransactionFilter filter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<HistoryDatePreset> onSelectDatePreset;
  final ValueChanged<DateTime> onSelectSpecificDate;
  final ValueChanged<int?> onToggleCategory;
  final ValueChanged<TransactionType?> onToggleType;
  final VoidCallback onClearFilters;
  final ValueChanged<TransactionModel> onDeleteTransaction;

  @override
  State<TransactionHistorySection> createState() =>
      _TransactionHistorySectionState();
}

class _TransactionHistorySectionState extends State<TransactionHistorySection> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = widget.filter.selectedDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 3, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih tanggal riwayat',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      widget.onSelectSpecificDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategories = widget.finance.categories
        .where((c) => c.type == CategoryType.expense)
        .toList();

    final grouped = _groupByDay(widget.transactions);
    final quickPresets = const [
      HistoryDatePreset.all,
      HistoryDatePreset.today,
      HistoryDatePreset.yesterday,
      HistoryDatePreset.last7Days,
      HistoryDatePreset.thisMonth,
    ];
    final isSpecificDate =
        widget.filter.datePreset == HistoryDatePreset.specificDate &&
            widget.filter.selectedDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Riwayat Transaksi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 6),
            Text(
              '(${widget.transactions.length})',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (widget.filter.hasActiveFilters)
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  widget.onClearFilters();
                },
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Reset Filter'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _searchController,
          onChanged: widget.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Cari catatan, merchant, atau kategori...',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      widget.onSearchChanged('');
                    },
                  )
                : null,
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ...quickPresets.map((preset) {
                final selected = widget.filter.datePreset == preset;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      preset.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppTheme.primarySeed.withValues(alpha: 0.16),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      widget.onSelectDatePreset(preset);
                    },
                  ),
                );
              }),
              ActionChip(
                avatar: Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: isSpecificDate
                      ? AppTheme.primarySeed
                      : Colors.grey.shade700,
                ),
                label: Text(
                  isSpecificDate
                      ? CurrencyFormatter.formatShortDate(
                          widget.filter.selectedDate!,
                        )
                      : 'Pilih Tanggal',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        isSpecificDate ? FontWeight.w700 : FontWeight.w500,
                    color: isSpecificDate ? AppTheme.primarySeed : null,
                  ),
                ),
                backgroundColor: isSpecificDate
                    ? AppTheme.primarySeed.withValues(alpha: 0.14)
                    : null,
                side: isSpecificDate
                    ? BorderSide(
                        color: AppTheme.primarySeed.withValues(alpha: 0.45),
                      )
                    : null,
                visualDensity: VisualDensity.compact,
                onPressed: _pickDate,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ...TransactionType.values.map((t) {
                final selected = widget.filter.type == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(t.label, style: const TextStyle(fontSize: 12)),
                    selected: selected,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => widget.onToggleType(t),
                  ),
                );
              }),
              ...expenseCategories.map((cat) {
                final selected = widget.filter.categoryId == cat.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(cat.name, style: const TextStyle(fontSize: 12)),
                    selected: selected,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => widget.onToggleCategory(cat.id),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (grouped.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 42,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 10),
                Text(
                  widget.filter.hasActiveFilters
                      ? 'Tidak ada transaksi yang cocok dengan filter.'
                      : 'Belum ada transaksi tercatat',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.filter.hasActiveFilters
                      ? 'Coba ubah tanggal, kata kunci, atau reset filter.'
                      : 'Cukup ketik di kolom chat di bawah, misalnya:\n"Jajan 15 ribu indomaret"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          )
        else
          ...grouped.entries.map((entry) {
            final day = entry.key;
            final items = entry.value;
            final dailyNet = items.fold<int>(0, (sum, tx) {
              return switch (tx.type) {
                TransactionType.expense => sum - tx.amount,
                TransactionType.income => sum + tx.amount,
                TransactionType.transfer => sum,
              };
            });

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Row(
                      children: [
                        Text(
                          CurrencyFormatter.formatDateLabel(day),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          CurrencyFormatter.formatRupiah(
                            dailyNet,
                            showPlusSign: true,
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: dailyNet < 0
                                ? AppTheme.expenseRed
                                : dailyNet > 0
                                    ? AppTheme.incomeGreen
                                    : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 62,
                        color: Colors.grey.shade100,
                      ),
                      itemBuilder: (context, idx) {
                        final tx = items[idx];
                        return TransactionTile(
                          tx: tx,
                          finance: widget.finance,
                          onTap: () => showTransactionDetailSheet(
                            context,
                            tx: tx,
                            finance: widget.finance,
                            onDelete: () => widget.onDeleteTransaction(tx),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Map<DateTime, List<TransactionModel>> _groupByDay(
    List<TransactionModel> list,
  ) {
    final map = <DateTime, List<TransactionModel>>{};
    for (final tx in list) {
      final key = DateTime(
        tx.transactionDate.year,
        tx.transactionDate.month,
        tx.transactionDate.day,
      );
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }
}

void showTransactionDetailSheet(
  BuildContext context, {
  required TransactionModel tx,
  required FinanceState finance,
  required VoidCallback onDelete,
}) {
  final cat = finance.categoryById(tx.categoryId);
  final wallet = finance.walletById(tx.walletId);
  final destWallet = finance.walletById(tx.destinationWalletId);

  showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx.note.isNotEmpty ? tx.note : tx.type.label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  CurrencyFormatter.formatRupiah(
                    tx.type == TransactionType.expense ? -tx.amount : tx.amount,
                    showPlusSign: tx.type == TransactionType.income,
                  ),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: switch (tx.type) {
                      TransactionType.expense => AppTheme.expenseRed,
                      TransactionType.income => AppTheme.incomeGreen,
                      TransactionType.transfer => AppTheme.transferBlue,
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _DetailRow('Tipe', tx.type.label),
            if (cat != null) _DetailRow('Kategori', cat.name),
            _DetailRow(
              'Dompet',
              tx.type == TransactionType.transfer && destWallet != null
                  ? '${wallet?.name ?? "-"} → ${destWallet.name}'
                  : (wallet?.name ?? '-'),
            ),
            if (tx.merchant != null && tx.merchant!.isNotEmpty)
              _DetailRow('Merchant', tx.merchant!),
            _DetailRow(
              'Tanggal',
              CurrencyFormatter.formatDateLabel(tx.transactionDate),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).pop();
                  onDelete();
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.expenseRed,
                ),
                label: const Text(
                  'Hapus Transaksi',
                  style: TextStyle(color: AppTheme.expenseRed),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.expenseRed),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    required this.finance,
    required this.onTap,
  });

  final TransactionModel tx;
  final FinanceState finance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = finance.categoryById(tx.categoryId);
    final wallet = finance.walletById(tx.walletId);
    final destWallet = finance.walletById(tx.destinationWalletId);

    final isTransfer = tx.type == TransactionType.transfer;
    final accentColor = isTransfer
        ? AppTheme.transferBlue
        : Color(category?.colorHex ?? 0xFF64748B);
    final iconData = isTransfer
        ? Icons.swap_horiz_rounded
        : AppIcons.fromName(category?.iconName ?? 'more_horiz');

    final subtitle = isTransfer
        ? '${wallet?.name ?? "Dompet"} → ${destWallet?.name ?? "Tujuan"}'
        : '${category?.name ?? tx.type.label} • ${wallet?.name ?? "Dompet"}';

    final amountText = switch (tx.type) {
      TransactionType.expense => CurrencyFormatter.formatRupiah(-tx.amount),
      TransactionType.income =>
        CurrencyFormatter.formatRupiah(tx.amount, showPlusSign: true),
      TransactionType.transfer => CurrencyFormatter.formatRupiah(tx.amount),
    };

    final amountColor = switch (tx.type) {
      TransactionType.expense => AppTheme.expenseRed,
      TransactionType.income => AppTheme.incomeGreen,
      TransactionType.transfer => AppTheme.transferBlue,
    };

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: accentColor.withValues(alpha: 0.13),
        child: Icon(iconData, size: 19, color: accentColor),
      ),
      title: Text(
        tx.note.isNotEmpty ? tx.note : (category?.name ?? tx.type.label),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      trailing: Text(
        amountText,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 14,
          color: amountColor,
        ),
      ),
    );
  }
}
