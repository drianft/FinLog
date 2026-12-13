import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/features/transfer_data/excel_finance_service.dart';

const String _xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

class ExcelTransferCard extends ConsumerWidget {
  const ExcelTransferCard({super.key, required this.finance});

  final FinanceState finance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primarySeed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.table_view_rounded,
                  size: 18,
                  color: AppTheme.primarySeed,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Expor & Impor Excel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Mendukung .xlsx multi-sheet (Dashboard + per bulan) & .csv',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => handleExcelImport(context, ref, finance),
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Impor'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                      color: AppTheme.primarySeed.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => handleExcelExport(context, finance),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Expor .xlsx'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> handleExcelExport(
  BuildContext context,
  FinanceState finance,
) async {
  try {
    const service = ExcelFinanceService();
    final now = DateTime.now();
    final bytes = service.exportToXlsx(
      transactions: finance.transactions,
      wallets: finance.wallets,
      categories: finance.categories,
      generatedAt: now,
    );
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final fileName = 'FinLog_Catatan_Keuangan_$stamp.xlsx';

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => _ExportActionSheet(
        fileName: fileName,
        bytes: bytes,
        transactionCount: finance.transactions.length,
      ),
    );
  } catch (err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal mengekspor Excel: $err')),
    );
  }
}

Future<void> handleExcelImport(
  BuildContext context,
  WidgetRef ref,
  FinanceState finance,
) async {
  if (finance.wallets.isEmpty) return;

  try {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pilih File Excel (.xlsx) atau CSV',
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    const service = ExcelFinanceService();
    final preview = service.parseImportBytes(
      bytes: bytes,
      fileName: picked.name,
    );

    if (!context.mounted) return;
    if (preview.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            preview.warnings.isNotEmpty
                ? preview.warnings.first
                : 'Tidak ada transaksi yang bisa diimpor dari file tersebut.',
          ),
        ),
      );
      return;
    }

    final result = await showModalBottomSheet<ImportExecutionResult>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => _ImportPreviewSheet(
        preview: preview,
        finance: finance,
      ),
    );

    if (result == null || !context.mounted) return;
    HapticFeedback.mediumImpact();

    final catNote = result.createdCategoriesCount > 0
        ? ' • ${result.createdCategoriesCount} kategori baru dibuat'
        : '';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Text(
            'Berhasil mengimpor ${result.importedCount} transaksi$catNote',
          ),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              ref
                  .read(financeControllerProvider.notifier)
                  .undoTransactions(result.importedIds);
            },
          ),
        ),
      );
  } catch (err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal membaca file Excel/CSV: $err')),
    );
  }
}

class _ExportActionSheet extends StatefulWidget {
  const _ExportActionSheet({
    required this.fileName,
    required this.bytes,
    required this.transactionCount,
  });

  final String fileName;
  final Uint8List bytes;
  final int transactionCount;

  @override
  State<_ExportActionSheet> createState() => _ExportActionSheetState();
}

class _ExportActionSheetState extends State<_ExportActionSheet> {
  bool _busy = false;

  Future<void> _saveToDevice() async {
    setState(() => _busy = true);
    try {
      final uri = await FilePicker.saveFile(
        fileName: widget.fileName,
        bytes: widget.bytes,
        mimeType: _xlsxMimeType,
        dialogTitle: 'Simpan Laporan Excel FinLog',
        darwinOptions: const DarwinOptions(saveExtensions: ['xlsx']),
        windowsOptions: const WindowsOptions(saveExtensions: ['xlsx']),
        linuxOptions: const LinuxOptions(saveExtensions: ['xlsx']),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (uri != null) {
        HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Berhasil menyimpan ${widget.fileName}')),
        );
      }
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan file: $err')),
      );
    }
  }

  Future<void> _shareFile() async {
    setState(() => _busy = true);
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 100, 100);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              widget.bytes,
              mimeType: _xlsxMimeType,
              name: widget.fileName,
            ),
          ],
          fileNameOverrides: [widget.fileName],
          subject: 'Catatan Keuangan FinLog',
          text:
              'Laporan Excel FinLog (${widget.transactionCount} transaksi • Dashboard + Sheet per Bulan).',
          sharePositionOrigin: origin,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan file: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizeKb = (widget.bytes.length / 1024).toStringAsFixed(1);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'File Excel Siap!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.fileName} • $sizeKb KB (${widget.transactionCount} transaksi)',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Text(
              'Berisi sheet Dashboard (KPI, perbandingan bulan, breakdown kategori) dan sheet terpisah tiap bulan.',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _shareFile,
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('Bagikan / Simpan ke Files (iOS & Android)'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _saveToDevice,
                icon: const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text('Unduh / Simpan Langsung (.xlsx)'),
                style: OutlinedButton.styleFrom(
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
    );
  }
}

class _ImportPreviewSheet extends ConsumerStatefulWidget {
  const _ImportPreviewSheet({
    required this.preview,
    required this.finance,
  });

  final ExcelImportPreview preview;
  final FinanceState finance;

  @override
  ConsumerState<_ImportPreviewSheet> createState() =>
      _ImportPreviewSheetState();
}

class _ImportPreviewSheetState extends ConsumerState<_ImportPreviewSheet> {
  late int _selectedWalletId;
  ImportCategoryMode _categoryMode = ImportCategoryMode.preserveExcel;
  bool _isImporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final defaultWallet = widget.finance.wallets
            .where((w) => w.isDefault)
            .firstOrNull ??
        widget.finance.wallets.first;
    _selectedWalletId = defaultWallet.id!;
  }

  Future<void> _confirmImport() async {
    setState(() {
      _isImporting = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(financeControllerProvider.notifier)
          .importExcelRows(
            rows: widget.preview.rows,
            defaultWalletId: _selectedWalletId,
            categoryMode: _categoryMode,
          );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _isImporting = false;
        _error = 'Gagal menyimpan data impor: $err';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.preview;
    final sampleRows = p.rows.take(5).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Preview Impor Excel',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${p.fileName} • ${p.sheetNames.length} sheet (${p.sheetNames.join(', ')})',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 14),
              // Summary KPIs matching Excel Dashboard
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _PreviewMetric(
                            label: 'Pemasukan (${p.incomeCount})',
                            value: CurrencyFormatter.formatRupiah(
                              p.totalIncome,
                              showPlusSign: true,
                            ),
                            color: AppTheme.incomeGreen,
                          ),
                        ),
                        Expanded(
                          child: _PreviewMetric(
                            label: 'Pengeluaran (${p.expenseCount})',
                            value: CurrencyFormatter.formatRupiah(
                              -p.totalExpense,
                            ),
                            color: AppTheme.expenseRed,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total ${p.rows.length} transaksi siap impor',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Net ${CurrencyFormatter.formatRupiah(p.netAmount, showPlusSign: true)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: p.netAmount >= 0
                                ? AppTheme.incomeGreen
                                : AppTheme.expenseRed,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Dompet Tujuan Default',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: widget.finance.wallets.map((w) {
                  return ChoiceChip(
                    label: Text(w.name),
                    selected: w.id == _selectedWalletId,
                    onSelected: _isImporting
                        ? null
                        : (_) => setState(() => _selectedWalletId = w.id!),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'Mode Kategori',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ImportCategoryMode.values.map((m) {
                  return ChoiceChip(
                    label: Text(m.label, style: const TextStyle(fontSize: 12)),
                    selected: _categoryMode == m,
                    onSelected: _isImporting
                        ? null
                        : (_) => setState(() => _categoryMode = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Contoh ${sampleRows.length} baris pertama:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: sampleRows.map((row) {
                    final catLabel = ExcelFinanceService.resolveCategoryName(
                      rawCategory: row.rawCategory,
                      type: row.type,
                      mode: _categoryMode,
                    );
                    final isInc = row.type == TransactionType.income;
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      title: Text(
                        row.combinedNote,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${CurrencyFormatter.formatDateLabel(row.date)} • $catLabel',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: Text(
                        CurrencyFormatter.formatRupiah(
                          isInc ? row.amount : -row.amount,
                          showPlusSign: isInc,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isInc
                              ? AppTheme.incomeGreen
                              : AppTheme.expenseRed,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppTheme.expenseRed,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isImporting ? null : _confirmImport,
                  icon: _isImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    _isImporting
                        ? 'Mengimpor ${p.rows.length} transaksi...'
                        : 'Impor ${p.rows.length} Transaksi',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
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

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({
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
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
