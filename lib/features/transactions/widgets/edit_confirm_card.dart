import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/parser/models/parse_models.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/features/transactions/utils/edit_command_matcher.dart';

class EditConfirmCard extends StatelessWidget {
  const EditConfirmCard({
    super.key,
    required this.command,
    required this.source,
    required this.finance,
    required this.isApplying,
    required this.onUpdateCommand,
    required this.onCancel,
    required this.onConfirmApply,
  });

  final EditCommand command;
  final ParseSource source;
  final FinanceState finance;
  final bool isApplying;
  final ValueChanged<EditCommand> onUpdateCommand;
  final VoidCallback onCancel;
  final VoidCallback onConfirmApply;

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final previews = EditCommandMatcher.preview(command, finance);
    final isDelete = command.action == EditActionType.delete;
    final accentColor = isDelete ? AppTheme.expenseRed : AppTheme.primarySeed;
    final totalAmount =
        previews.fold<int>(0, (sum, item) => sum + item.before.amount);

    return Container(
      key: const Key('ai_edit_confirm_card'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
            child: Row(
              children: [
                Icon(
                  isDelete
                      ? Icons.delete_sweep_rounded
                      : Icons.auto_fix_high_rounded,
                  size: 18,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isDelete
                        ? 'AI Agent • Hapus Massal'
                        : 'AI Agent • Edit Massal',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    source == ParseSource.ai ? 'AI' : 'Offline',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Batal',
                  visualDensity: VisualDensity.compact,
                  onPressed: isApplying ? null : onCancel,
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
              ],
            ),
          ),

          // Scrollable body
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Match summary banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: previews.isEmpty
                          ? AppTheme.warningAmber.withValues(alpha: 0.12)
                          : accentColor.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          previews.isEmpty
                              ? Icons.info_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 16,
                          color: previews.isEmpty
                              ? AppTheme.warningAmber
                              : accentColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            previews.isEmpty
                                ? 'Tidak ada transaksi yang cocok. Ketuk chip untuk ubah filter/target.'
                                : isDelete
                                    ? '${previews.length} transaksi akan dihapus (${CurrencyFormatter.formatRupiah(totalAmount)})'
                                    : '${previews.length} transaksi akan diubah (${CurrencyFormatter.formatRupiah(totalAmount)})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: previews.isEmpty
                                  ? const Color(0xFF92400E)
                                  : accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Interactive filter & target chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (command.filterWalletName != null)
                        _EditChip(
                          icon: Icons.filter_alt_outlined,
                          label: 'Dari: ${command.filterWalletName}',
                          accent: const Color(0xFF475569),
                          onTap: () => _pickWallet(
                            context,
                            title: 'Pilih Dompet Sumber (Filter)',
                            currentName: command.filterWalletName,
                            allowClear: true,
                            onSelected: (name) => onUpdateCommand(
                              name == null
                                  ? command.copyWith(
                                      clearFilterWalletName: true,
                                    )
                                  : command.copyWith(filterWalletName: name),
                            ),
                          ),
                        ),
                      if (command.filterCategoryName != null)
                        _EditChip(
                          icon: Icons.label_outline_rounded,
                          label: 'Filter: ${command.filterCategoryName}',
                          accent: const Color(0xFF475569),
                          onTap: () => _pickCategory(
                            context,
                            title: 'Pilih Kategori (Filter)',
                            currentName: command.filterCategoryName,
                            allowClear: true,
                            onSelected: (name) => onUpdateCommand(
                              name == null
                                  ? command.copyWith(
                                      clearFilterCategoryName: true,
                                    )
                                  : command.copyWith(filterCategoryName: name),
                            ),
                          ),
                        ),
                      if (command.filterType != null)
                        _EditChip(
                          icon: Icons.swap_vert_rounded,
                          label: 'Filter: ${command.filterType!.label}',
                          accent: const Color(0xFF475569),
                          onTap: () => onUpdateCommand(
                            command.copyWith(clearFilterType: true),
                          ),
                        ),
                      if (command.filterKeyword != null)
                        _EditChip(
                          icon: Icons.search_rounded,
                          label: '"${command.filterKeyword}"',
                          accent: const Color(0xFF475569),
                          onTap: () => _editKeyword(context),
                        ),
                      if (command.filterMonth != null)
                        _EditChip(
                          icon: Icons.calendar_month_rounded,
                          label: _monthNames[command.filterMonth! - 1],
                          accent: const Color(0xFF475569),
                          onTap: () => onUpdateCommand(
                            command.copyWith(
                              clearFilterMonth: true,
                              clearFilterYear: true,
                            ),
                          ),
                        ),
                      if (command.filterTimeframe != null)
                        _EditChip(
                          icon: Icons.schedule_rounded,
                          label: command.filterTimeframe!.label,
                          accent: const Color(0xFF475569),
                          onTap: () => onUpdateCommand(
                            command.copyWith(clearFilterTimeframe: true),
                          ),
                        ),
                      if (command.onlyLatest)
                        _EditChip(
                          icon: Icons.history_rounded,
                          label: 'Transaksi terakhir',
                          accent: const Color(0xFF475569),
                          onTap: () => onUpdateCommand(
                            command.copyWith(onlyLatest: false),
                          ),
                        ),

                      // Target mutation chips (highlighted)
                      if (!isDelete && command.newWalletName != null)
                        _EditChip(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Ke Dompet: ${command.newWalletName}',
                          accent: const Color(0xFF1D4ED8),
                          isTarget: true,
                          onTap: () => _pickWallet(
                            context,
                            title: 'Pilih Dompet Tujuan Baru',
                            currentName: command.newWalletName,
                            allowClear: false,
                            onSelected: (name) {
                              if (name != null) {
                                onUpdateCommand(
                                  command.copyWith(newWalletName: name),
                                );
                              }
                            },
                          ),
                        ),
                      if (!isDelete && command.newType != null)
                        _EditChip(
                          icon: Icons.sync_alt_rounded,
                          label: 'Tipe: ${command.newType!.label}',
                          accent: AppTheme.primarySeed,
                          isTarget: true,
                          onTap: () => _pickType(context),
                        ),
                      if (!isDelete &&
                          (command.newType == TransactionType.transfer ||
                              command.newDestinationWalletName != null))
                        _EditChip(
                          icon: Icons.arrow_forward_rounded,
                          label:
                              'Tujuan: ${command.newDestinationWalletName ?? "Pilih"}',
                          accent: const Color(0xFF0284C7),
                          isTarget: true,
                          onTap: () => _pickWallet(
                            context,
                            title: 'Pilih Dompet Tujuan Transfer',
                            currentName: command.newDestinationWalletName,
                            allowClear: false,
                            onSelected: (name) {
                              if (name != null) {
                                onUpdateCommand(
                                  command.copyWith(
                                    newDestinationWalletName: name,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      if (!isDelete && command.newCategoryName != null)
                        _EditChip(
                          icon: Icons.sell_outlined,
                          label: 'Kategori: ${command.newCategoryName}',
                          accent: AppTheme.primarySeed,
                          isTarget: true,
                          onTap: () => _pickCategory(
                            context,
                            title: 'Pilih Kategori Baru',
                            currentName: command.newCategoryName,
                            allowClear: false,
                            onSelected: (name) {
                              if (name != null) {
                                onUpdateCommand(
                                  command.copyWith(newCategoryName: name),
                                );
                              }
                            },
                          ),
                        ),
                      if (!isDelete && command.newAmount != null)
                        _EditChip(
                          icon: Icons.payments_outlined,
                          label:
                              'Nominal: ${CurrencyFormatter.formatRupiah(command.newAmount!)}',
                          accent: Colors.black87,
                          isTarget: true,
                          onTap: () => _editAmount(context),
                        ),
                    ],
                  ),

                  // Preview sample list
                  if (previews.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Divider(height: 1, color: Colors.grey.shade200),
                    const SizedBox(height: 8),
                    ...previews.take(4).map((item) => _PreviewRow(
                          item: item,
                          isDelete: isDelete,
                          finance: finance,
                        )),
                    if (previews.length > 4)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '+ ${previews.length - 4} transaksi lainnya',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),

          // Action bar
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Saldo dompet otomatis disesuaikan & bisa Urungkan',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('ai_edit_confirm_button'),
                  onPressed:
                      (previews.isEmpty || isApplying) ? null : onConfirmApply,
                  icon: isApplying
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isDelete
                              ? Icons.delete_outline_rounded
                              : Icons.check_rounded,
                          size: 18,
                        ),
                  label: Text(
                    isDelete
                        ? 'Hapus (${previews.length})'
                        : 'Terapkan (${previews.length})',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickWallet(
    BuildContext context, {
    required String title,
    required String? currentName,
    required bool allowClear,
    required ValueChanged<String?> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (allowClear)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: const Icon(Icons.all_inclusive_rounded),
                  title: const Text('Semua dompet (hapus filter)'),
                  onTap: () => Navigator.of(ctx).pop('__CLEAR__'),
                ),
              ...finance.wallets.map((w) {
                final selected = currentName != null &&
                    w.name.toLowerCase() == currentName.toLowerCase();
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor:
                        Color(w.colorHex).withValues(alpha: 0.14),
                    child: Icon(
                      switch (w.type) {
                        WalletType.cash => Icons.payments_outlined,
                        WalletType.bank => Icons.account_balance_outlined,
                        WalletType.ewallet => Icons.smartphone_rounded,
                      },
                      size: 17,
                      color: Color(w.colorHex),
                    ),
                  ),
                  title: Text(w.name),
                  subtitle: Text(CurrencyFormatter.formatRupiah(w.balance)),
                  trailing: selected ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.of(ctx).pop(w.name),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (chosen == null) return;
    HapticFeedback.selectionClick();
    onSelected(chosen == '__CLEAR__' ? null : chosen);
  }

  Future<void> _pickCategory(
    BuildContext context, {
    required String title,
    required String? currentName,
    required bool allowClear,
    required ValueChanged<String?> onSelected,
  }) async {
    final scoped = command.newType == TransactionType.income
        ? finance.categories.where((c) => c.type == CategoryType.income).toList()
        : command.newType == TransactionType.expense
            ? finance.categories
                .where((c) => c.type == CategoryType.expense)
                .toList()
            : finance.categories;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.85,
          minChildSize: 0.35,
          builder: (_, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      if (allowClear)
                        ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: const Icon(Icons.clear_all_rounded),
                          title: const Text('Semua kategori (hapus filter)'),
                          onTap: () => Navigator.of(ctx).pop('__CLEAR__'),
                        ),
                      ...scoped.map((c) {
                        final selected = currentName != null &&
                            c.name.toLowerCase() == currentName.toLowerCase();
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: CircleAvatar(
                            radius: 15,
                            backgroundColor:
                                Color(c.colorHex).withValues(alpha: 0.14),
                            child: Icon(
                              Icons.label_rounded,
                              size: 16,
                              color: Color(c.colorHex),
                            ),
                          ),
                          title: Text(c.name),
                          subtitle: Text(
                            c.type == CategoryType.income
                                ? 'Pemasukan'
                                : 'Pengeluaran',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing:
                              selected ? const Icon(Icons.check_rounded) : null,
                          onTap: () => Navigator.of(ctx).pop(c.name),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (chosen == null) return;
    HapticFeedback.selectionClick();
    onSelected(chosen == '__CLEAR__' ? null : chosen);
  }

  Future<void> _pickType(BuildContext context) async {
    final chosen = await showModalBottomSheet<TransactionType>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Tipe Baru',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ...TransactionType.values.map(
                (t) => ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text(t.label),
                  trailing:
                      command.newType == t ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.of(ctx).pop(t),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null) return;
    HapticFeedback.selectionClick();
    onUpdateCommand(
      chosen == TransactionType.transfer
          ? command.copyWith(newType: chosen, clearNewCategoryName: true)
          : command.copyWith(
              newType: chosen,
              clearNewDestinationWalletName: true,
            ),
    );
  }

  Future<void> _editKeyword(BuildContext context) async {
    final controller = TextEditingController(text: command.filterKeyword ?? '');
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter Kata Kunci',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Kosongkan untuk menghapus filter kata kunci',
              ),
              onSubmitted: (v) => Navigator.of(ctx).pop(v),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(''),
                  child: const Text('Hapus Filter'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(controller.text),
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    final trimmed = result.trim();
    onUpdateCommand(
      trimmed.isEmpty
          ? command.copyWith(clearFilterKeyword: true)
          : command.copyWith(filterKeyword: trimmed),
    );
  }

  Future<void> _editAmount(BuildContext context) async {
    final controller =
        TextEditingController(text: (command.newAmount ?? 0).toString());
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ubah Nominal Baru',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(prefixText: 'Rp '),
              onSubmitted: (_) {
                final val = int.tryParse(
                  controller.text.replaceAll(RegExp(r'[^0-9]'), ''),
                );
                if (val != null && val > 0) Navigator.of(ctx).pop(val);
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final val = int.tryParse(
                    controller.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  );
                  if (val != null && val > 0) Navigator.of(ctx).pop(val);
                },
                child: const Text('Simpan Nominal'),
              ),
            ),
          ],
        ),
      ),
    );
    if (result != null && result > 0) {
      onUpdateCommand(command.copyWith(newAmount: result));
    }
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.item,
    required this.isDelete,
    required this.finance,
  });

  final EditPreviewItem item;
  final bool isDelete;
  final FinanceState finance;

  @override
  Widget build(BuildContext context) {
    final before = item.before;
    final after = item.after;
    final diffLabels = <String>[];

    if (isDelete) {
      diffLabels.add('Akan dihapus');
    } else {
      if (before.type != after.type) {
        if (after.type == TransactionType.transfer) {
          final dest =
              finance.walletById(after.destinationWalletId)?.name ?? '?';
          diffLabels.add('${before.type.label} → Transfer ($dest)');
        } else {
          diffLabels.add('${before.type.label} → ${after.type.label}');
        }
      }
      if (before.walletId != after.walletId) {
        final fromName = finance.walletById(before.walletId)?.name ?? '?';
        final toName = finance.walletById(after.walletId)?.name ?? '?';
        diffLabels.add('$fromName → $toName');
      } else if (before.destinationWalletId != after.destinationWalletId &&
          before.type == after.type &&
          after.type == TransactionType.transfer) {
        final toDest =
            finance.walletById(after.destinationWalletId)?.name ?? '?';
        diffLabels.add('Tujuan → $toDest');
      }
      if (before.categoryId != after.categoryId &&
          after.type != TransactionType.transfer) {
        final fromCat = finance.categoryById(before.categoryId)?.name ?? '-';
        final toCat = finance.categoryById(after.categoryId)?.name ?? '-';
        diffLabels.add('$fromCat → $toCat');
      }
      if (before.amount != after.amount) {
        diffLabels.add(
          '${CurrencyFormatter.formatCompact(before.amount)} → ${CurrencyFormatter.formatCompact(after.amount)}',
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  before.note.isNotEmpty ? before.note : before.type.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration:
                        isDelete ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${CurrencyFormatter.formatDateLabel(before.transactionDate)} • ${diffLabels.join(" • ")}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDelete
                        ? AppTheme.expenseRed
                        : AppTheme.primarySeed,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            CurrencyFormatter.formatRupiah(before.amount),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditChip extends StatelessWidget {
  const _EditChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.isTarget = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool isTarget;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent.withValues(alpha: isTarget ? 0.13 : 0.08),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isTarget ? FontWeight.w800 : FontWeight.w600,
                  color: accent,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: accent.withValues(alpha: 0.75),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
