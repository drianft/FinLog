import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

class TransactionConfirmCard extends StatelessWidget {
  const TransactionConfirmCard({
    super.key,
    required this.drafts,
    required this.source,
    required this.wallets,
    required this.categories,
    required this.onUpdateDraft,
    required this.onRemoveDraft,
    required this.onCancel,
    required this.onConfirmSave,
  });

  final List<ParsedTransaction> drafts;
  final ParseSource source;
  final List<Wallet> wallets;
  final List<Category> categories;
  final void Function(int index, ParsedTransaction updated) onUpdateDraft;
  final ValueChanged<int> onRemoveDraft;
  final VoidCallback onCancel;
  final VoidCallback onConfirmSave;

  @override
  Widget build(BuildContext context) {
    final totalAmount = drafts.fold<int>(0, (sum, d) => sum + d.amount);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primarySeed.withValues(alpha: 0.35),
          width: 1.4,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  size: 18,
                  color: AppTheme.primarySeed,
                ),
                const SizedBox(width: 6),
                Text(
                  drafts.length == 1
                      ? 'Konfirmasi 1-Tap'
                      : 'Konfirmasi ${drafts.length} Transaksi',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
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
                const Spacer(),
                IconButton(
                  tooltip: 'Batal',
                  visualDensity: VisualDensity.compact,
                  onPressed: onCancel,
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              itemCount: drafts.length,
              separatorBuilder: (_, _) => Divider(
                height: 16,
                color: Colors.grey.shade200,
              ),
              itemBuilder: (context, index) {
                final draft = drafts[index];
                return _DraftItemChips(
                  draft: draft,
                  canRemove: drafts.length > 1,
                  wallets: wallets,
                  categories: categories,
                  onChanged: (updated) => onUpdateDraft(index, updated),
                  onRemove: () => onRemoveDraft(index),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ketuk chip untuk ubah cepat',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatRupiah(totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: onConfirmSave,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    drafts.length == 1
                        ? 'Simpan'
                        : 'Simpan (${drafts.length})',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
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
}

class _DraftItemChips extends StatelessWidget {
  const _DraftItemChips({
    required this.draft,
    required this.canRemove,
    required this.wallets,
    required this.categories,
    required this.onChanged,
    required this.onRemove,
  });

  final ParsedTransaction draft;
  final bool canRemove;
  final List<Wallet> wallets;
  final List<Category> categories;
  final ValueChanged<ParsedTransaction> onChanged;
  final VoidCallback onRemove;

  Color _typeColor(TransactionType type) {
    return switch (type) {
      TransactionType.expense => AppTheme.expenseRed,
      TransactionType.income => AppTheme.incomeGreen,
      TransactionType.transfer => AppTheme.transferBlue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final typeColor = _typeColor(draft.type);
    final isTransfer = draft.type == TransactionType.transfer;
    final learnedCandidate = draft.merchant != null &&
        draft.originalCategoryName != null &&
        draft.categoryName != null &&
        draft.originalCategoryName!.toLowerCase() !=
            draft.categoryName!.toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _editNote(context),
                child: Text(
                  draft.note.isNotEmpty ? draft.note : 'Tanpa catatan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
            if (canRemove)
              InkWell(
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _InteractiveChip(
              icon: switch (draft.type) {
                TransactionType.expense => Icons.arrow_upward_rounded,
                TransactionType.income => Icons.arrow_downward_rounded,
                TransactionType.transfer => Icons.swap_horiz_rounded,
              },
              label: draft.type.label,
              accent: typeColor,
              onTap: () => _pickType(context),
            ),
            _InteractiveChip(
              icon: Icons.payments_outlined,
              label: CurrencyFormatter.formatRupiah(draft.amount),
              accent: Colors.black87,
              isBold: true,
              onTap: () => _editAmount(context),
            ),
            if (!isTransfer)
              _InteractiveChip(
                icon: Icons.label_outline_rounded,
                label: draft.categoryName ?? 'Lainnya',
                accent: AppTheme.primarySeed,
                onTap: () => _pickCategory(context),
              ),
            _InteractiveChip(
              icon: Icons.account_balance_wallet_outlined,
              label: isTransfer ? 'Dari ${draft.walletName}' : draft.walletName,
              accent: const Color(0xFF1D4ED8),
              onTap: () => _pickWallet(context, isDestination: false),
            ),
            if (isTransfer)
              _InteractiveChip(
                icon: Icons.arrow_forward_rounded,
                label: 'Ke ${draft.destinationWalletName ?? "Pilih"}',
                accent: const Color(0xFF0284C7),
                onTap: () => _pickWallet(context, isDestination: true),
              ),
            _InteractiveChip(
              icon: Icons.calendar_today_rounded,
              label: CurrencyFormatter.formatDateLabel(draft.date),
              accent: Colors.grey.shade700,
              onTap: () => _pickDate(context),
            ),
          ],
        ),
        if (learnedCandidate) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 13,
                color: AppTheme.primarySeed,
              ),
              const SizedBox(width: 4),
              Text(
                'Akan diingat otomatis: "${draft.merchant}" → ${draft.categoryName}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.primarySeed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _pickType(BuildContext context) async {
    final chosen = await showModalBottomSheet<TransactionType>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Tipe Transaksi',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ...TransactionType.values.map((t) {
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    switch (t) {
                      TransactionType.expense => Icons.arrow_upward_rounded,
                      TransactionType.income => Icons.arrow_downward_rounded,
                      TransactionType.transfer => Icons.swap_horiz_rounded,
                    },
                    color: _typeColor(t),
                  ),
                  title: Text(t.label),
                  trailing:
                      draft.type == t ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.of(context).pop(t),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (chosen == null || chosen == draft.type) return;
    HapticFeedback.selectionClick();

    if (chosen == TransactionType.transfer) {
      final otherWallet = wallets
          .where((w) => w.name.toLowerCase() != draft.walletName.toLowerCase())
          .firstOrNull;
      onChanged(
        draft.copyWith(
          type: chosen,
          clearCategoryName: true,
          destinationWalletName: otherWallet?.name ?? draft.walletName,
          isInternalTransfer: true,
        ),
      );
    } else {
      final catType = chosen == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;
      final defaultCat = categories
          .where((c) => c.type == catType)
          .firstOrNull
          ?.name;
      onChanged(
        draft.copyWith(
          type: chosen,
          categoryName: defaultCat ?? 'Lainnya',
          clearDestinationWalletName: true,
          isInternalTransfer: false,
        ),
      );
    }
  }

  Future<void> _editAmount(BuildContext context) async {
    final controller = TextEditingController(text: draft.amount.toString());
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ubah Nominal',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(prefixText: 'Rp '),
              onSubmitted: (val) {
                final parsed = int.tryParse(val);
                if (parsed != null && parsed > 0) {
                  Navigator.of(context).pop(parsed);
                }
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final parsed = int.tryParse(controller.text);
                  if (parsed != null && parsed > 0) {
                    Navigator.of(context).pop(parsed);
                  }
                },
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null && result > 0) {
      onChanged(draft.copyWith(amount: result));
    }
  }

  Future<void> _editNote(BuildContext context) async {
    final controller = TextEditingController(text: draft.note);
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ubah Catatan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Catatan transaksi'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(controller.text.trim()),
                child: const Text('Simpan Catatan'),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty) {
      onChanged(draft.copyWith(note: result));
    }
  }

  Future<void> _pickCategory(BuildContext context) async {
    final targetType = draft.type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final scoped = categories.where((c) => c.type == targetType).toList();

    final chosen = await showModalBottomSheet<Category>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Kategori',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: scoped.map((cat) {
                  final selected =
                      cat.name.toLowerCase() == draft.categoryName?.toLowerCase();
                  final color = Color(cat.colorHex);
                  return ChoiceChip(
                    avatar: Icon(
                      AppIcons.fromName(cat.iconName),
                      size: 16,
                      color: selected ? Colors.white : color,
                    ),
                    label: Text(cat.name),
                    selected: selected,
                    selectedColor: color,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => Navigator.of(context).pop(cat),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen != null) {
      HapticFeedback.selectionClick();
      onChanged(draft.copyWith(categoryName: chosen.name));
    }
  }

  Future<void> _pickWallet(
    BuildContext context, {
    required bool isDestination,
  }) async {
    final currentName =
        isDestination ? draft.destinationWalletName : draft.walletName;
    final chosen = await showModalBottomSheet<Wallet>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isDestination ? 'Pilih Dompet Tujuan' : 'Pilih Dompet Sumber',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...wallets.map((w) {
                final selected =
                    w.name.toLowerCase() == currentName?.toLowerCase();
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: Color(w.colorHex).withValues(alpha: 0.14),
                    child: Icon(
                      AppIcons.fromName(w.iconName),
                      size: 18,
                      color: Color(w.colorHex),
                    ),
                  ),
                  title: Text(w.name),
                  subtitle: Text(CurrencyFormatter.formatRupiah(w.balance)),
                  trailing: selected ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.of(context).pop(w),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (chosen == null) return;
    HapticFeedback.selectionClick();
    if (isDestination) {
      onChanged(draft.copyWith(destinationWalletName: chosen.name));
    } else {
      onChanged(draft.copyWith(walletName: chosen.name));
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final chosen = await showModalBottomSheet<DateTime>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Tanggal',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.today_rounded),
                title: const Text('Hari ini'),
                onTap: () => Navigator.of(context).pop(now),
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: const Text('Kemarin'),
                onTap: () => Navigator.of(context)
                    .pop(now.subtract(const Duration(days: 1))),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_month_rounded),
                title: const Text('Pilih dari Kalender...'),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: draft.date,
                    firstDate: DateTime(2020),
                    lastDate: now.add(const Duration(days: 30)),
                  );
                  if (context.mounted) {
                    Navigator.of(context).pop(picked);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) {
      onChanged(draft.copyWith(date: chosen));
    }
  }
}

class _InteractiveChip extends StatelessWidget {
  const _InteractiveChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.isBold = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                color: accent,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: accent.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}
