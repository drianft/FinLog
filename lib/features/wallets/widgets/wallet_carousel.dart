import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';

class WalletCarousel extends StatelessWidget {
  const WalletCarousel({
    super.key,
    required this.wallets,
    required this.totalBalance,
    required this.selectedWalletId,
    required this.onSelectWallet,
    required this.onAddWallet,
    required this.onEditWallet,
  });

  final List<Wallet> wallets;
  final int totalBalance;
  final int? selectedWalletId;
  final ValueChanged<int?> onSelectWallet;
  final VoidCallback onAddWallet;
  final ValueChanged<Wallet> onEditWallet;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Dompet Saya',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            Text(
              '• Total ${CurrencyFormatter.formatRupiah(totalBalance)}',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: onAddWallet,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 102,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: wallets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final wallet = wallets[index];
              final isSelected = selectedWalletId == wallet.id;
              final accent = Color(wallet.colorHex);

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelectWallet(wallet.id);
                },
                onLongPress: () => onEditWallet(wallet),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 152,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accent.withValues(alpha: 0.1)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected ? accent : Colors.grey.shade200,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              AppIcons.fromName(wallet.iconName),
                              size: 16,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              wallet.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => onEditWallet(wallet),
                            borderRadius: BorderRadius.circular(8),
                            child: Icon(
                              Icons.more_vert_rounded,
                              size: 16,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wallet.type.label,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.formatRupiah(wallet.balance),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: wallet.balance < 0
                                  ? AppTheme.expenseRed
                                  : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class WalletFormResult {
  const WalletFormResult({
    this.wallet,
    this.deleteRequested = false,
  });

  final Wallet? wallet;
  final bool deleteRequested;
}

Future<WalletFormResult?> showWalletFormSheet(
  BuildContext context, {
  Wallet? existing,
}) {
  return showModalBottomSheet<WalletFormResult>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _WalletFormSheet(existing: existing),
  );
}

class _WalletFormSheet extends StatefulWidget {
  const _WalletFormSheet({this.existing});

  final Wallet? existing;

  @override
  State<_WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends State<_WalletFormSheet> {
  static const List<int> _palette = [
    0xFF0F766E,
    0xFF1D4ED8,
    0xFF0284C7,
    0xFF7C3AED,
    0xFFEA580C,
    0xFFDB2777,
    0xFF059669,
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late WalletType _type;
  late int _colorHex;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _balanceController = TextEditingController(
      text: (widget.existing?.balance ?? 0).toString(),
    );
    _type = widget.existing?.type ?? WalletType.ewallet;
    _colorHex = widget.existing?.colorHex ?? _palette.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  String _iconForType(WalletType type) {
    return switch (type) {
      WalletType.cash => 'payments',
      WalletType.bank => 'account_balance',
      WalletType.ewallet => 'account_balance_wallet',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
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
            Row(
              children: [
                Text(
                  isEdit ? 'Edit Dompet' : 'Tambah Dompet Baru',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (isEdit && !widget.existing!.isDefault)
                  IconButton(
                    tooltip: 'Hapus Dompet',
                    onPressed: () {
                      Navigator.of(context).pop(
                        const WalletFormResult(deleteRequested: true),
                      );
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.expenseRed,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Nama Dompet',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Mis. Mandiri, OVO, DANA, Jago',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tipe Dompet',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: WalletType.values.map((t) {
                return ChoiceChip(
                  label: Text(t.label),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Saldo Saat Ini',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(prefixText: 'Rp '),
            ),
            const SizedBox(height: 14),
            const Text(
              'Warna Kartu',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _palette.map((hex) {
                final selected = hex == _colorHex;
                return GestureDetector(
                  onTap: () => setState(() => _colorHex = hex),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Color(hex),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: Colors.black87, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final name = _nameController.text.trim();
                  if (name.isEmpty) return;
                  final balance = int.tryParse(
                        _balanceController.text.replaceAll(RegExp(r'[^0-9-]'), ''),
                      ) ??
                      0;
                  final wallet = (widget.existing ??
                          Wallet(
                            name: name,
                            type: _type,
                            balance: balance,
                            iconName: _iconForType(_type),
                            colorHex: _colorHex,
                            createdAt: DateTime.now(),
                          ))
                      .copyWith(
                    name: name,
                    type: _type,
                    balance: balance,
                    iconName: _iconForType(_type),
                    colorHex: _colorHex,
                  );
                  Navigator.of(context).pop(WalletFormResult(wallet: wallet));
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah Dompet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
