import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/widgets/rupiah_text.dart';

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
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total saldo dompet',
                    style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
                  ),
                  RupiahText(totalBalance, size: 22),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (scale > 1.2 || MediaQuery.sizeOf(context).width < 360)
              IconButton(
                tooltip: 'Tambah dompet',
                onPressed: onAddWallet,
                icon: const Icon(Icons.add_rounded),
              )
            else
              TextButton.icon(
                onPressed: onAddWallet,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final wallet in wallets)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _walletCard(wallet, scale),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _walletCard(Wallet wallet, double scale) {
    final selected = selectedWalletId != null && selectedWalletId == wallet.id;
    final accent = Color(wallet.colorHex);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xFFE2F5F0) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppTheme.primarySeed : const Color(0xFFDCE4E6),
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelectWallet(wallet.id);
          },
          onLongPress: () => onEditWallet(wallet),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: 160 * scale.clamp(1, 1.5)),
            child: Padding(
              padding: const EdgeInsets.only(left: 14, bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : AppIcons.fromName(wallet.iconName),
                        size: 20,
                        color: selected ? AppTheme.primarySeed : accent,
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(
                          wallet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit ${wallet.name}',
                        onPressed: () => onEditWallet(wallet),
                        icon: const Icon(Icons.more_vert_rounded, size: 19),
                      ),
                    ],
                  ),
                  Text(
                    wallet.type.label,
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: RupiahText(
                      wallet.balance,
                      size: 17,
                      color: wallet.balance < 0
                          ? AppTheme.expenseRed
                          : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WalletFormResult {
  const WalletFormResult({this.wallet, this.deleteRequested = false});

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
                      Navigator.of(context)
                          .pop(const WalletFormResult(deleteRequested: true));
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
                  final balance =
                      int.tryParse(
                        _balanceController.text.replaceAll(
                          RegExp(r'[^0-9-]'),
                          '',
                        ),
                      ) ??
                      0;
                  final wallet =
                      (widget.existing ??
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
