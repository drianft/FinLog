import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/core/widgets/rupiah_text.dart';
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
    this.onEditTransaction,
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
  final ValueChanged<TransactionModel>? onEditTransaction;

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
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              'Riwayat transaksi (${widget.transactions.length})',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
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
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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
                    fontWeight: isSpecificDate
                        ? FontWeight.w700
                        : FontWeight.w500,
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
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      overflowAlignment: OverflowBarAlignment.end,
                      spacing: 8,
                      children: [
                        Text(
                          CurrencyFormatter.formatDateLabel(day),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        RupiahText(
                          dailyNet,
                          showPlusSign: true,
                          size: 14,
                          color: dailyNet < 0
                              ? AppTheme.expenseRed
                              : dailyNet > 0
                              ? AppTheme.incomeGreen
                              : Colors.black87,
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
                            onEdit: widget.onEditTransaction,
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
  ValueChanged<TransactionModel>? onEdit,
}) {
  final cat = finance.categoryById(tx.categoryId);
  final wallet = finance.walletById(tx.walletId);
  final destWallet = finance.walletById(tx.destinationWalletId);

  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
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
            Row(
              children: [
                if (onEdit != null) ...[
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: () async {
                        HapticFeedback.selectionClick();
                        Navigator.of(sheetContext).pop();
                        if (!context.mounted) return;
                        final updated = await showEditTransactionSheet(
                          context,
                          tx: tx,
                          finance: finance,
                        );
                        if (updated != null) {
                          onEdit(updated);
                        }
                      },
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Edit Transaksi'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      Navigator.of(sheetContext).pop();
                      onDelete();
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.expenseRed,
                      size: 18,
                    ),
                    label: Text(
                      onEdit != null ? 'Hapus' : 'Hapus Transaksi',
                      style: const TextStyle(color: AppTheme.expenseRed),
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
          ],
        ),
      ),
    ),
  );
}

Future<TransactionModel?> showEditTransactionSheet(
  BuildContext context, {
  required TransactionModel tx,
  required FinanceState finance,
}) {
  return showModalBottomSheet<TransactionModel>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _EditTransactionSheet(tx: tx, finance: finance),
  );
}

class _EditTransactionSheet extends StatefulWidget {
  const _EditTransactionSheet({required this.tx, required this.finance});

  final TransactionModel tx;
  final FinanceState finance;

  @override
  State<_EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<_EditTransactionSheet> {
  late TransactionType _type;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late int _walletId;
  int? _destinationWalletId;
  int? _categoryId;
  late DateTime _date;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _type = widget.tx.type;
    _amountController = TextEditingController(
      text: widget.tx.amount.toString(),
    );
    _noteController = TextEditingController(text: widget.tx.note);
    _walletId = widget.tx.walletId;
    _destinationWalletId = widget.tx.destinationWalletId;
    _categoryId = widget.tx.categoryId;
    _date = widget.tx.transactionDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType next) {
    if (next == _type) return;
    HapticFeedback.selectionClick();
    setState(() {
      _type = next;
      if (next == TransactionType.transfer) {
        _categoryId = null;
        if (_destinationWalletId == null || _destinationWalletId == _walletId) {
          _destinationWalletId = widget.finance.wallets
              .where((w) => w.id != null && w.id != _walletId)
              .firstOrNull
              ?.id;
        }
      } else {
        _destinationWalletId = null;
        final scoped = widget.finance.categoriesFor(next);
        if (!scoped.any((c) => c.id == _categoryId)) {
          _categoryId =
              scoped
                  .where((c) => c.name.toLowerCase() == 'lainnya')
                  .firstOrNull
                  ?.id ??
              scoped.firstOrNull?.id;
        }
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih tanggal transaksi',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  void _submit() {
    final amount = int.tryParse(
      _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (amount == null || amount <= 0) {
      setState(() => _errorText = 'Nominal harus lebih dari Rp0');
      return;
    }
    if (_type == TransactionType.transfer &&
        (_destinationWalletId == null || _destinationWalletId == _walletId)) {
      setState(
        () => _errorText = 'Pilih dompet tujuan yang berbeda dari dompet asal',
      );
      return;
    }

    final updated = TransactionModel(
      id: widget.tx.id,
      type: _type,
      amount: amount,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      walletId: _walletId,
      destinationWalletId: _type == TransactionType.transfer
          ? _destinationWalletId
          : null,
      merchant: widget.tx.merchant,
      note: _noteController.text.trim(),
      transactionDate: _date,
      createdAt: widget.tx.createdAt,
      rawInput: widget.tx.rawInput,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final wallets = widget.finance.wallets;
    final categories = _type == TransactionType.transfer
        ? const <Category>[]
        : widget.finance.categoriesFor(_type);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Transaksi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),

              // Transaction type selector
              Row(
                children: TransactionType.values.map((t) {
                  final selected = _type == t;
                  final color = switch (t) {
                    TransactionType.expense => AppTheme.expenseRed,
                    TransactionType.income => AppTheme.incomeGreen,
                    TransactionType.transfer => AppTheme.transferBlue,
                  };
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: t == TransactionType.transfer ? 0 : 6,
                      ),
                      child: ChoiceChip(
                        label: Center(
                          child: Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected ? color : Colors.grey.shade700,
                            ),
                          ),
                        ),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: color.withValues(alpha: 0.14),
                        side: BorderSide(
                          color: selected ? color : Colors.grey.shade300,
                        ),
                        onSelected: (_) => _onTypeChanged(t),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Amount & Note
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Catatan',
                  hintText: 'Contoh: Jajan indomaret',
                ),
              ),
              const SizedBox(height: 12),

              // Source wallet
              Text(
                _type == TransactionType.transfer ? 'Dompet Asal' : 'Dompet',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: wallets.map((w) {
                  final selected = w.id == _walletId;
                  return ChoiceChip(
                    label: Text(w.name, style: const TextStyle(fontSize: 12.5)),
                    selected: selected,
                    onSelected: (_) {
                      if (w.id == null) return;
                      HapticFeedback.selectionClick();
                      setState(() {
                        _walletId = w.id!;
                        if (_type == TransactionType.transfer &&
                            _destinationWalletId == _walletId) {
                          _destinationWalletId = wallets
                              .where((x) => x.id != null && x.id != _walletId)
                              .firstOrNull
                              ?.id;
                        }
                      });
                    },
                  );
                }).toList(),
              ),

              // Destination wallet (for Transfer)
              if (_type == TransactionType.transfer) ...[
                const SizedBox(height: 12),
                Text(
                  'Dompet Tujuan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: wallets.where((w) => w.id != _walletId).map((w) {
                    final selected = w.id == _destinationWalletId;
                    return ChoiceChip(
                      label: Text(
                        w.name,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      selected: selected,
                      onSelected: (_) {
                        if (w.id == null) return;
                        HapticFeedback.selectionClick();
                        setState(() => _destinationWalletId = w.id);
                      },
                    );
                  }).toList(),
                ),
              ],

              // Category (for Expense / Income)
              if (_type != TransactionType.transfer) ...[
                const SizedBox(height: 12),
                Text(
                  'Kategori',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: categories.map((c) {
                    final selected = c.id == _categoryId;
                    return ChoiceChip(
                      label: Text(c.name, style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      onSelected: (_) {
                        if (c.id == null) return;
                        HapticFeedback.selectionClick();
                        setState(() => _categoryId = c.id);
                      },
                    );
                  }).toList(),
                ),
              ],

              // Date picker row
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 17),
                      const SizedBox(width: 8),
                      Text(
                        'Tanggal: ${CurrencyFormatter.formatDateLabel(_date)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Ubah',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primarySeed,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Simpan Perubahan'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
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
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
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

    final amountColor = switch (tx.type) {
      TransactionType.expense => AppTheme.expenseRed,
      TransactionType.income => AppTheme.incomeGreen,
      TransactionType.transfer => AppTheme.transferBlue,
    };

    final amount = RupiahText(
      tx.type == TransactionType.expense ? -tx.amount : tx.amount,
      showPlusSign: tx.type == TransactionType.income,
      color: amountColor,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: accentColor.withValues(alpha: 0.13),
              child: Icon(iconData, size: 19, color: accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 12,
                overflowSpacing: 6,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.note.isNotEmpty
                            ? tx.note
                            : (category?.name ?? tx.type.label),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                  amount,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
