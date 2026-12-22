import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';

import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/utils/currency_formatter.dart';

enum ImportCategoryMode {
  preserveExcel('Pertahankan kategori asli Excel'),
  mapToFinLogDefaults('Gabung ke kategori bawaan FinLog');

  const ImportCategoryMode(this.label);

  final String label;
}

class ImportedTransactionRow {
  const ImportedTransactionRow({
    required this.date,
    required this.type,
    required this.amount,
    required this.name,
    this.rawCategory,
    this.extraNote,
    this.walletName,
    this.destinationWalletName,
    required this.sourceSheet,
  });

  final DateTime date;
  final TransactionType type;
  final int amount;
  final String name;
  final String? rawCategory;
  final String? extraNote;
  final String? walletName;
  final String? destinationWalletName;
  final String sourceSheet;

  bool get isTransfer => type == TransactionType.transfer;

  String get combinedNote {
    final cleanName = name.trim();
    final cleanExtra = extraNote?.trim() ?? '';
    final isTransferArrowNote = type == TransactionType.transfer &&
        (cleanExtra.contains('→') || cleanExtra.contains('->'));
    final hasExtra = cleanExtra.isNotEmpty &&
        cleanExtra != '-' &&
        !isTransferArrowNote &&
        cleanExtra.toLowerCase() != cleanName.toLowerCase();
    if (cleanName.isNotEmpty && hasExtra) {
      return '$cleanName — $cleanExtra';
    }
    if (cleanName.isNotEmpty) return cleanName;
    if (hasExtra) return cleanExtra;
    return switch (type) {
      TransactionType.income => 'Pemasukan',
      TransactionType.expense => 'Pengeluaran',
      TransactionType.transfer => 'Transfer antar-dompet',
    };
  }
}

class ExcelImportPreview {
  const ExcelImportPreview({
    required this.fileName,
    required this.rows,
    required this.sheetNames,
    required this.skippedRows,
    this.warnings = const [],
  });

  final String fileName;
  final List<ImportedTransactionRow> rows;
  final List<String> sheetNames;
  final int skippedRows;
  final List<String> warnings;

  bool get isEmpty => rows.isEmpty;

  int get totalIncome => rows
      .where((r) => r.type == TransactionType.income)
      .fold(0, (sum, r) => sum + r.amount);

  int get totalExpense => rows
      .where((r) => r.type == TransactionType.expense)
      .fold(0, (sum, r) => sum + r.amount);

  int get totalTransfer => rows
      .where((r) => r.type == TransactionType.transfer)
      .fold(0, (sum, r) => sum + r.amount);

  int get netAmount => totalIncome - totalExpense;

  int get incomeCount =>
      rows.where((r) => r.type == TransactionType.income).length;

  int get expenseCount =>
      rows.where((r) => r.type == TransactionType.expense).length;

  int get transferCount =>
      rows.where((r) => r.type == TransactionType.transfer).length;

  Set<String> get uniqueRawCategories => rows
      .where((r) => !r.isTransfer)
      .map((r) => r.rawCategory?.trim())
      .whereType<String>()
      .where((c) => c.isNotEmpty && c != '-')
      .toSet();
}

class _ColumnMap {
  const _ColumnMap({
    required this.dateCol,
    required this.nameCol,
    required this.categoryCol,
    required this.noteCol,
    required this.incomeCol,
    required this.expenseCol,
    required this.transferCol,
    required this.walletCol,
    required this.destinationWalletCol,
  });

  final int dateCol;
  final int nameCol;
  final int categoryCol;
  final int noteCol;
  final int incomeCol;
  final int expenseCol;
  final int transferCol;
  final int walletCol;
  final int destinationWalletCol;
}

class ExcelFinanceService {
  const ExcelFinanceService();

  static const List<String> _monthFullId = [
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

  // ---------------------------------------------------------------------------
  // EXPORT (.xlsx) — Sesuai Template Catatan Keuangan Pribadi (Multi-Sheet)
  // ---------------------------------------------------------------------------

  Uint8List exportToXlsx({
    required List<TransactionModel> transactions,
    required List<Wallet> wallets,
    required List<Category> categories,
    DateTime? generatedAt,
  }) {
    final now = generatedAt ?? DateTime.now();
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    if (defaultSheet != 'Dashboard') {
      excel.rename(defaultSheet, 'Dashboard');
    }

    final walletById = {
      for (final w in wallets)
        if (w.id != null) w.id!: w.name,
    };
    final catById = {
      for (final c in categories)
        if (c.id != null) c.id!: c.name,
    };

    // Sort chronologically ascending for running balance
    final sorted = [...transactions]..sort((a, b) {
        final cmp = a.transactionDate.compareTo(b.transactionDate);
        if (cmp != 0) return cmp;
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });

    // Group by Year-Month
    final byMonth = <DateTime, List<TransactionModel>>{};
    for (final tx in sorted) {
      final key = DateTime(tx.transactionDate.year, tx.transactionDate.month);
      byMonth.putIfAbsent(key, () => []).add(tx);
    }
    if (byMonth.isEmpty) {
      byMonth[DateTime(now.year, now.month)] = [];
    }

    final monthKeys = byMonth.keys.toList()..sort();

    // Shared styles (FinLog Obsidian-Teal executive palette)
    final titleStyle = CellStyle(
      bold: true,
      fontSize: 13,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#0A2423'),
    );
    final subtitleStyle = CellStyle(
      italic: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#CBD5E1'),
      backgroundColorHex: ExcelColor.fromHexString('#0F2F2E'),
    );
    final sectionStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontColorHex: ExcelColor.fromHexString('#0F766E'),
      backgroundColorHex: ExcelColor.fromHexString('#F0FDFA'),
    );
    final headerStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#0F4441'),
    );
    final labelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#334155'),
      backgroundColorHex: ExcelColor.fromHexString('#F8FAFC'),
    );
    final totalStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#0F172A'),
      backgroundColorHex: ExcelColor.fromHexString('#E2E8F0'),
    );

    // 1. Build monthly sheets and collect period & per-wallet stats
    final periodStats = <_PeriodSummary>[];
    final globalCatSpend = <String, int>{};
    final globalCatCount = <String, int>{};
    final activeDays = <String>{};
    final walletStats = <String, _WalletFlowSummary>{};

    _WalletFlowSummary walletFlow(String name) =>
        walletStats.putIfAbsent(name, () => _WalletFlowSummary(name));

    var runningOpeningBalance = 0;
    for (final monthKey in monthKeys) {
      final monthTxs = byMonth[monthKey]!;
      final sheetName = _sheetNameForMonth(monthKey);
      final sheet = excel[sheetName];

      var monthIncome = 0;
      var monthExpense = 0;
      var monthTransfer = 0;
      var monthTransferCount = 0;
      var runningBalance = runningOpeningBalance;
      final monthCatSpend = <String, int>{};
      final monthCatCount = <String, int>{};

      for (final tx in monthTxs) {
        activeDays.add(_formatIsoDate(tx.transactionDate));
        final srcName = walletById[tx.walletId] ?? 'Bank';
        final dstName = walletById[tx.destinationWalletId];
        if (tx.type == TransactionType.income) {
          monthIncome += tx.amount;
          walletFlow(srcName).income += tx.amount;
        } else if (tx.type == TransactionType.expense) {
          monthExpense += tx.amount;
          walletFlow(srcName).expense += tx.amount;
          final catName = catById[tx.categoryId] ?? 'Lainnya';
          monthCatSpend[catName] = (monthCatSpend[catName] ?? 0) + tx.amount;
          monthCatCount[catName] = (monthCatCount[catName] ?? 0) + 1;
          globalCatSpend[catName] = (globalCatSpend[catName] ?? 0) + tx.amount;
          globalCatCount[catName] = (globalCatCount[catName] ?? 0) + 1;
        } else {
          monthTransfer += tx.amount;
          monthTransferCount++;
          walletFlow(srcName).transferOut += tx.amount;
          if (dstName != null && dstName.isNotEmpty) {
            walletFlow(dstName).transferIn += tx.amount;
          }
        }
      }
      final monthClosing = runningOpeningBalance + monthIncome - monthExpense;

      // Top title row
      _setCell(sheet, 0, 0, TextCellValue('Catatan Keuangan Pribadi'), style: titleStyle);
      for (var c = 1; c <= 9; c++) {
        _setCell(sheet, c, 0, TextCellValue(''), style: titleStyle);
      }
      _setCell(
        sheet,
        11,
        0,
        TextCellValue(
          '${sheetName.toUpperCase()} • ${monthTxs.length} BARIS • FINLOG',
        ),
        style: titleStyle,
      );
      for (var c = 12; c <= 14; c++) {
        _setCell(sheet, c, 0, TextCellValue(''), style: titleStyle);
      }

      // Summary KPIs (Row 3 & 4)
      _setCell(sheet, 0, 2, TextCellValue('Saldo Awal'), style: labelStyle);
      _setCell(sheet, 1, 2, IntCellValue(runningOpeningBalance));
      _setCell(sheet, 3, 2, TextCellValue('Total Pemasukan'), style: labelStyle);
      _setCell(sheet, 4, 2, IntCellValue(monthIncome));
      _setCell(sheet, 5, 2, TextCellValue('Total Pengeluaran'), style: labelStyle);
      _setCell(sheet, 6, 2, IntCellValue(monthExpense));
      _setCell(sheet, 8, 2, TextCellValue('Total Transfer'), style: labelStyle);
      _setCell(sheet, 9, 2, IntCellValue(monthTransfer));

      _setCell(sheet, 0, 3, TextCellValue('Saldo Akhir'), style: labelStyle);
      _setCell(sheet, 1, 3, IntCellValue(monthClosing));
      _setCell(sheet, 3, 3, TextCellValue('Net Arus Kas'), style: labelStyle);
      _setCell(sheet, 4, 3, IntCellValue(monthIncome - monthExpense));
      _setCell(sheet, 5, 3, TextCellValue('Transaksi Aktif'), style: labelStyle);
      _setCell(sheet, 6, 3, IntCellValue(monthTxs.length));
      _setCell(sheet, 8, 3, TextCellValue('Jml Transfer'), style: labelStyle);
      _setCell(sheet, 9, 3, IntCellValue(monthTransferCount));

      // Main Table Header (Row 6 -> index 5)
      const mainHeaders = [
        'Tanggal',
        'Nama Transaksi',
        'Kategori',
        'Catatan',
        'Pemasukan',
        'Pengeluaran',
        'Transfer',
        'Saldo',
        'Dompet',
        'Dompet Tujuan',
      ];
      for (var c = 0; c < mainHeaders.length; c++) {
        _setCell(sheet, c, 5, TextCellValue(mainHeaders[c]), style: headerStyle);
      }

      // Side-table Breakdown Header (Columns L..O -> indices 11..14)
      const sideHeaders = [
        'Kategori Pengeluaran',
        'Trx',
        'Total Spend',
        '% Porsi',
      ];
      for (var i = 0; i < sideHeaders.length; i++) {
        _setCell(
          sheet,
          11 + i,
          5,
          TextCellValue(sideHeaders[i]),
          style: headerStyle,
        );
      }

      // Populate Transaction Rows
      for (var i = 0; i < monthTxs.length; i++) {
        final tx = monthTxs[i];
        final r = 6 + i;
        final walletName = walletById[tx.walletId] ?? 'Bank';
        final destWalletName = walletById[tx.destinationWalletId];
        final catName = tx.type == TransactionType.transfer
            ? 'Transfer antar dompet'
            : (catById[tx.categoryId] ?? 'Lainnya');

        String extraNote = '-';
        if (tx.type == TransactionType.transfer && destWalletName != null) {
          extraNote = '$walletName → $destWalletName';
        } else if (tx.merchant != null && tx.merchant!.trim().isNotEmpty) {
          extraNote = tx.merchant!.trim();
        }

        if (tx.type == TransactionType.income) {
          runningBalance += tx.amount;
        } else if (tx.type == TransactionType.expense) {
          runningBalance -= tx.amount;
        }

        _setCell(sheet, 0, r, TextCellValue(_formatIsoDate(tx.transactionDate)));
        _setCell(sheet, 1, r, TextCellValue(tx.note));
        _setCell(sheet, 2, r, TextCellValue(catName));
        _setCell(sheet, 3, r, TextCellValue(extraNote));
        if (tx.type == TransactionType.income) {
          _setCell(sheet, 4, r, IntCellValue(tx.amount));
        } else if (tx.type == TransactionType.expense) {
          _setCell(sheet, 5, r, IntCellValue(tx.amount));
        } else {
          // Dedicated Transfer column keeps Pengeluaran & Saldo clean
          _setCell(sheet, 6, r, IntCellValue(tx.amount));
        }
        _setCell(sheet, 7, r, IntCellValue(runningBalance));
        _setCell(sheet, 8, r, TextCellValue(walletName));
        _setCell(
          sheet,
          9,
          r,
          TextCellValue(
            tx.type == TransactionType.transfer
                ? (destWalletName ?? '-')
                : '-',
          ),
        );
      }

      // Populate Side-table Breakdown (real expenses only — transfers excluded)
      final sortedMonthCats = monthCatSpend.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (var i = 0; i < sortedMonthCats.length; i++) {
        final entry = sortedMonthCats[i];
        final r = 6 + i;
        final count = monthCatCount[entry.key] ?? 0;
        final pct = monthExpense > 0 ? entry.value / monthExpense : 0.0;
        _setCell(sheet, 11, r, TextCellValue(entry.key));
        _setCell(sheet, 12, r, IntCellValue(count));
        _setCell(sheet, 13, r, IntCellValue(entry.value));
        _setCell(sheet, 14, r, DoubleCellValue(pct));
      }
      final totalSideRow = 6 + sortedMonthCats.length;
      final totalMonthExpCount =
          monthCatCount.values.fold<int>(0, (s, v) => s + v);
      _setCell(
        sheet,
        11,
        totalSideRow,
        TextCellValue('Total Pengeluaran'),
        style: totalStyle,
      );
      _setCell(
        sheet,
        12,
        totalSideRow,
        IntCellValue(totalMonthExpCount),
        style: totalStyle,
      );
      _setCell(
        sheet,
        13,
        totalSideRow,
        IntCellValue(monthExpense),
        style: totalStyle,
      );
      _setCell(
        sheet,
        14,
        totalSideRow,
        DoubleCellValue(monthExpense > 0 ? 1.0 : 0.0),
        style: totalStyle,
      );

      // Column widths
      sheet.setColumnWidth(0, 13);
      sheet.setColumnWidth(1, 28);
      sheet.setColumnWidth(2, 24);
      sheet.setColumnWidth(3, 24);
      sheet.setColumnWidth(4, 14);
      sheet.setColumnWidth(5, 14);
      sheet.setColumnWidth(6, 14);
      sheet.setColumnWidth(7, 15);
      sheet.setColumnWidth(8, 13);
      sheet.setColumnWidth(9, 15);
      sheet.setColumnWidth(10, 3);
      sheet.setColumnWidth(11, 24);
      sheet.setColumnWidth(12, 8);
      sheet.setColumnWidth(13, 15);
      sheet.setColumnWidth(14, 11);

      periodStats.add(
        _PeriodSummary(
          label: sheetName,
          openingBalance: runningOpeningBalance,
          totalIncome: monthIncome,
          totalExpense: monthExpense,
          totalTransfer: monthTransfer,
          closingBalance: monthClosing,
          txCount: monthTxs.length,
        ),
      );
      runningOpeningBalance = monthClosing;
    }

    // 2. Build Dashboard Sheet (matching user's Dashboard template)
    final dash = excel['Dashboard'];
    final totalIncome =
        periodStats.fold<int>(0, (s, p) => s + p.totalIncome);
    final totalExpense =
        periodStats.fold<int>(0, (s, p) => s + p.totalExpense);
    final totalTransfer =
        periodStats.fold<int>(0, (s, p) => s + p.totalTransfer);
    final totalNet = totalIncome - totalExpense;
    final totalTx = sorted.length;
    final totalExpCount = globalCatCount.values.fold<int>(0, (s, v) => s + v);
    final totalIncCount =
        sorted.where((t) => t.type == TransactionType.income).length;
    final totalTrfCount =
        sorted.where((t) => t.type == TransactionType.transfer).length;

    final sortedGlobalCats = globalCatSpend.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCat =
        sortedGlobalCats.isNotEmpty ? sortedGlobalCats.first.key : '-';
    final topCatSpend =
        sortedGlobalCats.isNotEmpty ? sortedGlobalCats.first.value : 0;
    final avgPerDay =
        activeDays.isNotEmpty ? totalExpense / activeDays.length : 0.0;
    final avgPerTx =
        totalExpCount > 0 ? totalExpense / totalExpCount : 0.0;

    // Dashboard Banner
    _setCell(
      dash,
      1,
      0,
      TextCellValue('DASHBOARD CATATAN KEUANGAN PRIBADI'),
      style: titleStyle,
    );
    for (var c = 2; c <= 6; c++) {
      _setCell(dash, c, 0, TextCellValue(''), style: titleStyle);
    }
    _setCell(
      dash,
      7,
      0,
      TextCellValue('${periodStats.length} PERIODE • $totalTx BARIS DATA'),
      style: titleStyle,
    );

    final periodRangeLabel = periodStats.length == 1
        ? periodStats.first.label
        : '${periodStats.first.label} – ${periodStats.last.label}';
    _setCell(
      dash,
      1,
      1,
      TextCellValue(
        'Ringkasan Interaktif FinLog • $periodRangeLabel • Diekspor ${CurrencyFormatter.formatDateLabel(now, referenceDate: now)}',
      ),
      style: subtitleStyle,
    );
    for (var c = 2; c <= 7; c++) {
      _setCell(dash, c, 1, TextCellValue(''), style: subtitleStyle);
    }

    // KPI Row (Rows 4-6 -> indices 3-5)
    _setCell(dash, 1, 3, TextCellValue('TOTAL PEMASUKAN'), style: headerStyle);
    _setCell(dash, 2, 3, TextCellValue('TOTAL PENGELUARAN'), style: headerStyle);
    _setCell(dash, 3, 3, TextCellValue('TOTAL TRANSFER'), style: headerStyle);
    _setCell(dash, 4, 3, TextCellValue('SALDO AKHIR / NET'), style: headerStyle);
    _setCell(dash, 5, 3, TextCellValue('KATEGORI TERBESAR'), style: headerStyle);
    _setCell(dash, 6, 3, TextCellValue('RATA-RATA / HARI'), style: headerStyle);
    _setCell(dash, 7, 3, TextCellValue('RATA-RATA / TRX'), style: headerStyle);

    _setCell(dash, 1, 4, IntCellValue(totalIncome), style: totalStyle);
    _setCell(dash, 2, 4, IntCellValue(totalExpense), style: totalStyle);
    _setCell(dash, 3, 4, IntCellValue(totalTransfer), style: totalStyle);
    _setCell(dash, 4, 4, IntCellValue(totalNet), style: totalStyle);
    _setCell(dash, 5, 4, TextCellValue(topCat), style: totalStyle);
    _setCell(dash, 6, 4, DoubleCellValue(avgPerDay), style: totalStyle);
    _setCell(dash, 7, 4, DoubleCellValue(avgPerTx), style: totalStyle);

    _setCell(dash, 1, 5, TextCellValue('$totalIncCount transaksi'));
    _setCell(dash, 2, 5, TextCellValue('$totalExpCount transaksi'));
    _setCell(dash, 3, 5, TextCellValue('$totalTrfCount pindah dompet'));
    _setCell(
      dash,
      4,
      5,
      DoubleCellValue(totalIncome > 0 ? totalNet / totalIncome : 0.0),
    );
    _setCell(dash, 5, 5, IntCellValue(topCatSpend));
    _setCell(dash, 6, 5, TextCellValue('${activeDays.length} hari aktif'));
    _setCell(dash, 7, 5, TextCellValue('$totalTx total baris'));

    // Period Comparison Table
    var row = 8;
    _setCell(
      dash,
      1,
      row,
      TextCellValue('PERBANDINGAN ANTAR PERIODE'),
      style: sectionStyle,
    );
    row++;

    _setCell(dash, 1, row, TextCellValue('Metrik Keuangan'), style: headerStyle);
    for (var i = 0; i < periodStats.length; i++) {
      _setCell(
        dash,
        2 + i,
        row,
        TextCellValue(periodStats[i].label),
        style: headerStyle,
      );
    }
    final hasDiff = periodStats.length >= 2;
    if (hasDiff) {
      _setCell(
        dash,
        2 + periodStats.length,
        row,
        TextCellValue('Selisih (Akhir vs Awal)'),
        style: headerStyle,
      );
    }
    row++;

    void writeMetricRow(
      String title,
      CellValue Function(_PeriodSummary p) valueFn,
      CellValue? diffValue,
    ) {
      _setCell(dash, 1, row, TextCellValue(title), style: labelStyle);
      for (var i = 0; i < periodStats.length; i++) {
        _setCell(dash, 2 + i, row, valueFn(periodStats[i]));
      }
      if (hasDiff && diffValue != null) {
        _setCell(dash, 2 + periodStats.length, row, diffValue);
      }
      row++;
    }

    final firstP = periodStats.first;
    final lastP = periodStats.last;
    writeMetricRow(
      'Saldo Awal',
      (p) => IntCellValue(p.openingBalance),
      IntCellValue(lastP.openingBalance - firstP.openingBalance),
    );
    writeMetricRow(
      'Total Pemasukan',
      (p) => IntCellValue(p.totalIncome),
      IntCellValue(lastP.totalIncome - firstP.totalIncome),
    );
    writeMetricRow(
      'Total Pengeluaran',
      (p) => IntCellValue(p.totalExpense),
      IntCellValue(lastP.totalExpense - firstP.totalExpense),
    );
    writeMetricRow(
      'Total Transfer (Pindah Dompet)',
      (p) => IntCellValue(p.totalTransfer),
      IntCellValue(lastP.totalTransfer - firstP.totalTransfer),
    );
    writeMetricRow(
      'Saldo Akhir',
      (p) => IntCellValue(p.closingBalance),
      IntCellValue(lastP.closingBalance - firstP.closingBalance),
    );
    writeMetricRow(
      'Rasio Sisa (%)',
      (p) => DoubleCellValue(
        p.totalIncome > 0
            ? (p.totalIncome - p.totalExpense) / p.totalIncome
            : 0.0,
      ),
      TextCellValue('-'),
    );
    writeMetricRow(
      'Transaksi Aktif',
      (p) => IntCellValue(p.txCount),
      IntCellValue(lastP.txCount - firstP.txCount),
    );

    // Wallet Balance Breakdown Table (shows funds moved from bank -> cash/ewallet/other banks)
    if (walletStats.isNotEmpty) {
      row += 2;
      _setCell(
        dash,
        1,
        row,
        TextCellValue('RINGKASAN SALDO PER DOMPET'),
        style: sectionStyle,
      );
      row++;

      const walletHeaders = [
        'Dompet',
        'Pemasukan',
        'Pengeluaran',
        'Transfer Masuk',
        'Transfer Keluar',
        'Saldo Akhir',
      ];
      for (var i = 0; i < walletHeaders.length; i++) {
        _setCell(dash, 1 + i, row, TextCellValue(walletHeaders[i]), style: headerStyle);
      }
      row++;

      final sortedWallets = walletStats.values.toList()
        ..sort((a, b) => b.endingBalance.compareTo(a.endingBalance));
      var sumWIncome = 0;
      var sumWExpense = 0;
      var sumWTrfIn = 0;
      var sumWTrfOut = 0;
      var sumWBalance = 0;
      for (final wf in sortedWallets) {
        sumWIncome += wf.income;
        sumWExpense += wf.expense;
        sumWTrfIn += wf.transferIn;
        sumWTrfOut += wf.transferOut;
        sumWBalance += wf.endingBalance;
        _setCell(dash, 1, row, TextCellValue(wf.name), style: labelStyle);
        _setCell(dash, 2, row, IntCellValue(wf.income));
        _setCell(dash, 3, row, IntCellValue(wf.expense));
        _setCell(dash, 4, row, IntCellValue(wf.transferIn));
        _setCell(dash, 5, row, IntCellValue(wf.transferOut));
        _setCell(dash, 6, row, IntCellValue(wf.endingBalance));
        row++;
      }
      _setCell(dash, 1, row, TextCellValue('TOTAL SEMUA DOMPET'), style: totalStyle);
      _setCell(dash, 2, row, IntCellValue(sumWIncome), style: totalStyle);
      _setCell(dash, 3, row, IntCellValue(sumWExpense), style: totalStyle);
      _setCell(dash, 4, row, IntCellValue(sumWTrfIn), style: totalStyle);
      _setCell(dash, 5, row, IntCellValue(sumWTrfOut), style: totalStyle);
      _setCell(dash, 6, row, IntCellValue(sumWBalance), style: totalStyle);
      row++;
    }

    // Global Expense Breakdown Table
    row += 2;
    _setCell(
      dash,
      1,
      row,
      TextCellValue('BREAKDOWN PENGELUARAN PER KATEGORI'),
      style: sectionStyle,
    );
    row++;

    const dashHeaders = [
      'No',
      'Kategori',
      'Jml Trx',
      'Total Spend',
      '% Porsi',
      'Avg / Trx',
    ];
    for (var i = 0; i < dashHeaders.length; i++) {
      _setCell(dash, 1 + i, row, TextCellValue(dashHeaders[i]), style: headerStyle);
    }
    row++;

    for (var i = 0; i < sortedGlobalCats.length; i++) {
      final entry = sortedGlobalCats[i];
      final count = globalCatCount[entry.key] ?? 0;
      final pct = totalExpense > 0 ? entry.value / totalExpense : 0.0;
      final avg = count > 0 ? entry.value / count : 0.0;
      _setCell(dash, 1, row, IntCellValue(i + 1));
      _setCell(dash, 2, row, TextCellValue(entry.key));
      _setCell(dash, 3, row, IntCellValue(count));
      _setCell(dash, 4, row, IntCellValue(entry.value));
      _setCell(dash, 5, row, DoubleCellValue(pct));
      _setCell(dash, 6, row, DoubleCellValue(avg));
      row++;
    }

    _setCell(dash, 1, row, TextCellValue('TOTAL PENGELUARAN'), style: totalStyle);
    _setCell(dash, 2, row, TextCellValue(''), style: totalStyle);
    _setCell(dash, 3, row, IntCellValue(totalExpCount), style: totalStyle);
    _setCell(dash, 4, row, IntCellValue(totalExpense), style: totalStyle);
    _setCell(
      dash,
      5,
      row,
      DoubleCellValue(totalExpense > 0 ? 1.0 : 0.0),
      style: totalStyle,
    );
    _setCell(dash, 6, row, DoubleCellValue(avgPerTx), style: totalStyle);

    dash.setColumnWidth(0, 3);
    dash.setColumnWidth(1, 28);
    dash.setColumnWidth(2, 24);
    dash.setColumnWidth(3, 18);
    dash.setColumnWidth(4, 20);
    dash.setColumnWidth(5, 22);
    dash.setColumnWidth(6, 18);
    dash.setColumnWidth(7, 24);

    final encoded = excel.encode();
    if (encoded == null) {
      throw StateError('Gagal membuat file Excel (.xlsx).');
    }
    return Uint8List.fromList(encoded);
  }

  void _setCell(
    Sheet sheet,
    int col,
    int row,
    CellValue value, {
    CellStyle? style,
  }) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
    );
    cell.value = value;
    if (style != null) {
      cell.cellStyle = style;
    }
  }

  String _sheetNameForMonth(DateTime month) {
    return '${_monthFullId[month.month - 1]} ${month.year}';
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ---------------------------------------------------------------------------
  // IMPORT (.xlsx & .csv) — Mendukung Multi-Sheet & Template User
  // ---------------------------------------------------------------------------

  ExcelImportPreview parseImportBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lowerName = fileName.toLowerCase();
    final isZipSignature =
        bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B;

    if (lowerName.endsWith('.xlsx') || isZipSignature) {
      return _parseXlsx(bytes, fileName);
    }
    return _parseCsv(bytes, fileName);
  }

  ExcelImportPreview _parseXlsx(Uint8List bytes, String fileName) {
    final excel = Excel.decodeBytes(bytes);
    final rows = <ImportedTransactionRow>[];
    final usedSheets = <String>[];
    final warnings = <String>[];
    var skipped = 0;

    for (final entry in excel.tables.entries) {
      final sheetName = entry.key;
      final sheet = entry.value;
      final matrix = sheet.rows
          .map((r) => r.map((cell) => cell?.value).toList())
          .toList();

      final parsed = _extractTransactionsFromMatrix(
        matrix,
        defaultSheetName: sheetName,
      );
      if (parsed.rows.isNotEmpty) {
        usedSheets.add(sheetName);
        rows.addAll(parsed.rows);
      }
      skipped += parsed.skipped;
    }

    if (rows.isEmpty) {
      warnings.add(
        'Tidak ditemukan tabel transaksi dengan kolom Tanggal + Pemasukan/Pengeluaran.',
      );
    }

    return ExcelImportPreview(
      fileName: fileName,
      rows: rows,
      sheetNames: usedSheets,
      skippedRows: skipped,
      warnings: warnings,
    );
  }

  ExcelImportPreview _parseCsv(Uint8List bytes, String fileName) {
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }

    final csvRows = _decodeCsvRows(content);
    final matrix = csvRows
        .map(
          (row) => row
              .map<CellValue?>((text) => text.isEmpty ? null : TextCellValue(text))
              .toList(),
        )
        .toList();

    final parsed = _extractTransactionsFromMatrix(
      matrix,
      defaultSheetName: fileName,
    );

    final warnings = <String>[];
    if (parsed.rows.isEmpty) {
      warnings.add(
        'Tidak ditemukan kolom Tanggal + Pemasukan/Pengeluaran di file CSV.',
      );
    }

    return ExcelImportPreview(
      fileName: fileName,
      rows: parsed.rows,
      sheetNames: parsed.sectionNames.isNotEmpty
          ? parsed.sectionNames
          : (parsed.rows.isNotEmpty ? [fileName] : const []),
      skippedRows: parsed.skipped,
      warnings: warnings,
    );
  }

  ({
    List<ImportedTransactionRow> rows,
    List<String> sectionNames,
    int skipped,
  }) _extractTransactionsFromMatrix(
    List<List<CellValue?>> matrix, {
    required String defaultSheetName,
  }) {
    final rows = <ImportedTransactionRow>[];
    final sectionNames = <String>[];
    var skipped = 0;

    _ColumnMap? activeCols;
    DateTime? lastDate;
    var currentSection = defaultSheetName;

    for (var r = 0; r < matrix.length; r++) {
      final line = matrix[r];
      if (line.isEmpty) continue;

      final firstText = _cellAsString(line.first).toLowerCase();

      // Detect section banner lines in combined CSVs (e.g. "NOVEMBER 2026 • 83 BARIS")
      if (firstText.contains('catatan keuangan pribadi')) {
        activeCols = null;
        lastDate = null;
        final bannerName = _extractBannerSectionName(line);
        if (bannerName != null) {
          currentSection = bannerName;
        }
        continue;
      }

      // Detect non-ledger helper tables (e.g. "All_Kat,All_Trx,...")
      if (firstText == 'all_kat' ||
          firstText == 'dashboard catatan keuangan pribadi' ||
          (line.length > 1 &&
              _cellAsString(line[1]).toLowerCase() ==
                  'dashboard catatan keuangan pribadi')) {
        activeCols = null;
        lastDate = null;
        continue;
      }

      // Detect ledger header row
      final detectedHeader = _detectHeaderRow(line);
      if (detectedHeader != null) {
        activeCols = detectedHeader;
        lastDate = null;
        continue;
      }

      if (activeCols == null) continue;

      // Stop if this row looks like a total footer row in the primary column
      if (firstText.startsWith('total ') ||
          firstText == 'saldo akhir' ||
          firstText == 'saldo awal') {
        activeCols = null;
        continue;
      }

      final dateCell = _cellAt(line, activeCols.dateCol);
      final nameText = _cellAsString(_cellAt(line, activeCols.nameCol));
      final catText = _cellAsString(_cellAt(line, activeCols.categoryCol));
      final noteText = _cellAsString(_cellAt(line, activeCols.noteCol));
      final walletText = _cellAsString(_cellAt(line, activeCols.walletCol));
      final destWalletText =
          _cellAsString(_cellAt(line, activeCols.destinationWalletCol));
      final incomeAmt = _parseAmount(_cellAt(line, activeCols.incomeCol));
      final expenseAmt = _parseAmount(_cellAt(line, activeCols.expenseCol));
      final transferAmt = _parseAmount(_cellAt(line, activeCols.transferCol));

      final parsedDate = _parseDate(dateCell);
      if (parsedDate != null) {
        lastDate = parsedDate;
      }

      // Skip blank/placeholder rows with no income, expense, or transfer
      if (incomeAmt <= 0 && expenseAmt <= 0 && transferAmt <= 0) {
        if (parsedDate != null || nameText.isNotEmpty) {
          skipped++;
        }
        continue;
      }

      final effectiveDate = parsedDate ?? lastDate;
      if (effectiveDate == null) {
        skipped++;
        continue;
      }

      final cleanCat =
          (catText.isEmpty || catText == '-') ? null : catText;
      final cleanWallet =
          (walletText.isEmpty || walletText == '-') ? null : walletText;
      final cleanDestWallet =
          (destWalletText.isEmpty || destWalletText == '-')
              ? null
              : destWalletText;
      final cleanExtra =
          (noteText.isEmpty || noteText == '-') ? null : noteText;

      if (!sectionNames.contains(currentSection)) {
        sectionNames.add(currentSection);
      }

      if (incomeAmt > 0) {
        rows.add(
          ImportedTransactionRow(
            date: effectiveDate,
            type: TransactionType.income,
            amount: incomeAmt,
            name: nameText.isNotEmpty ? nameText : 'Pemasukan',
            rawCategory: cleanCat,
            extraNote: cleanExtra,
            walletName: cleanWallet,
            sourceSheet: currentSection,
          ),
        );
      }

      if (transferAmt > 0) {
        final destWallet = cleanDestWallet ??
            inferDestinationWallet(
              rawCategory: cleanCat,
              name: nameText,
              extraNote: cleanExtra,
            );
        rows.add(
          ImportedTransactionRow(
            date: effectiveDate,
            type: TransactionType.transfer,
            amount: transferAmt,
            name: nameText.isNotEmpty ? nameText : 'Transfer antar-dompet',
            rawCategory: cleanCat,
            extraNote: cleanExtra,
            walletName: cleanWallet,
            destinationWalletName: destWallet,
            sourceSheet: currentSection,
          ),
        );
      }

      if (expenseAmt > 0) {
        final isTransfer = cleanDestWallet != null ||
            isInternalTransferRow(
              rawCategory: cleanCat,
              name: nameText,
              extraNote: cleanExtra,
            );
        final destWallet = isTransfer
            ? (cleanDestWallet ??
                inferDestinationWallet(
                  rawCategory: cleanCat,
                  name: nameText,
                  extraNote: cleanExtra,
                ))
            : null;
        rows.add(
          ImportedTransactionRow(
            date: effectiveDate,
            type: isTransfer
                ? TransactionType.transfer
                : TransactionType.expense,
            amount: expenseAmt,
            name: nameText.isNotEmpty
                ? nameText
                : (isTransfer ? 'Transfer antar-dompet' : 'Pengeluaran'),
            rawCategory: cleanCat,
            extraNote: cleanExtra,
            walletName: cleanWallet,
            destinationWalletName: destWallet,
            sourceSheet: currentSection,
          ),
        );
      }
    }

    return (rows: rows, sectionNames: sectionNames, skipped: skipped);
  }

  /// Detects rows that represent moving money between the user's own wallets
  /// (e.g. "Transfer antar rekening", "Transfer antar dompet", "Top-up e-wallet",
  /// "Tarik tunai") rather than real spending.
  static bool isInternalTransferRow({
    required String? rawCategory,
    required String name,
    String? extraNote,
  }) {
    final cat = (rawCategory ?? '').trim().toLowerCase();
    final lowerName = name.trim().toLowerCase();
    final note = (extraNote ?? '').trim().toLowerCase();

    if (cat.contains('transfer antar rekening') ||
        cat.contains('transfer antar dompet') ||
        cat.contains('transfer antar-dompet') ||
        cat.contains('transfer internal') ||
        cat.contains('top-up e-wallet') ||
        cat.contains('topup e-wallet') ||
        cat.contains('top up e-wallet') ||
        cat.contains('tarik tunai') ||
        cat.contains('setor tunai') ||
        cat.contains('pindah saldo') ||
        cat.contains('pindah dompet')) {
      return true;
    }

    if ((note.contains('→') || note.contains('->')) &&
        cat.contains('transfer')) {
      return true;
    }

    // Fallback for uncategorized ('-' or 'lain lain') wallet movement entries
    final isGenericCat =
        cat.isEmpty || cat == '-' || cat == 'lain lain' || cat == 'lainnya';
    if (isGenericCat) {
      if (RegExp(r'\b(tarik\s*tunai|ambil\s*tunai|setor\s*tunai)\b')
          .hasMatch(lowerName)) {
        return true;
      }
      if (RegExp(
        r'^(?:top\s*up|topup|isi|transfer\s*ke|pindah\s*ke)\s+(?:cash|tunai|dana|gopay|go\s*pay|ovo|shopeepay|linkaja|seabank|bca|mandiri|bri|bni|bsi|jago|blu)\b',
      ).hasMatch(lowerName)) {
        return true;
      }
      if (const {
        'dana',
        'gopay',
        'go pay',
        'ovo',
        'shopeepay',
        'linkaja',
        'seabank',
        'cash',
      }.contains(lowerName)) {
        return true;
      }
    }

    return false;
  }

  static String? inferDestinationWallet({
    required String? rawCategory,
    required String name,
    String? extraNote,
  }) {
    // Check FinLog export format "Source → Destination" or "Source -> Destination"
    final extra = (extraNote ?? '').trim();
    if (extra.contains('→')) {
      final parts = extra.split('→');
      if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
        return parts[1].trim();
      }
    } else if (extra.contains('->')) {
      final parts = extra.split('->');
      if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
        return parts[1].trim();
      }
    }

    final combined = '${rawCategory ?? ''} $name $extra'.toLowerCase();
    if (combined.contains('tarik tunai') ||
        combined.contains('ambil tunai') ||
        RegExp(r'\bcash\b').hasMatch(combined)) {
      return 'Cash';
    }
    if (combined.contains('seabank')) return 'SeaBank';
    if (combined.contains('gopay') || combined.contains('go pay')) {
      return 'GoPay';
    }
    if (RegExp(r'\bdana\b').hasMatch(combined)) return 'DANA';
    if (RegExp(r'\bovo\b').hasMatch(combined)) return 'OVO';
    if (combined.contains('shopeepay')) return 'ShopeePay';
    if (combined.contains('linkaja')) return 'LinkAja';
    if (combined.contains('jago')) return 'Jago';
    if (RegExp(r'\bblu\b').hasMatch(combined)) return 'blu';
    if (combined.contains('mandiri')) return 'Mandiri';
    if (RegExp(r'\bbri\b').hasMatch(combined)) return 'BRI';
    if (RegExp(r'\bbni\b').hasMatch(combined)) return 'BNI';
    if (RegExp(r'\bbsi\b').hasMatch(combined)) return 'BSI';
    if (RegExp(r'\bbca\b').hasMatch(combined)) return 'BCA';
    return null;
  }

  String? _extractBannerSectionName(List<CellValue?> line) {
    for (final cell in line) {
      final text = _cellAsString(cell);
      if (text.contains('•') && !text.toLowerCase().contains('ringkasan')) {
        final firstPart = text.split('•').first.trim();
        if (firstPart.isNotEmpty) return firstPart;
      }
    }
    return null;
  }

  _ColumnMap? _detectHeaderRow(List<CellValue?> row) {
    var dateCol = -1;
    var nameCol = -1;
    var categoryCol = -1;
    var noteCol = -1;
    var incomeCol = -1;
    var expenseCol = -1;
    var transferCol = -1;
    var walletCol = -1;
    var destinationWalletCol = -1;

    // Scan main ledger columns and stop before side-tables ("Kategori Pengeluaran")
    final limit = row.length < 12 ? row.length : 12;
    for (var c = 0; c < limit; c++) {
      final h = _cellAsString(row[c]).toLowerCase();
      if (h.isEmpty) continue;
      if (h == 'kategori pengeluaran' ||
          h == 'total spend' ||
          h == '% porsi') {
        break;
      }

      if (dateCol == -1 && (h == 'tanggal' || h == 'date' || h == 'tgl')) {
        dateCol = c;
      } else if (nameCol == -1 &&
          (h == 'nama transaksi' ||
              h == 'transaksi' ||
              h == 'nama' ||
              h == 'deskripsi' ||
              h == 'keterangan' ||
              h == 'description')) {
        nameCol = c;
      } else if (categoryCol == -1 && (h == 'kategori' || h == 'category')) {
        categoryCol = c;
      } else if (noteCol == -1 &&
          (h == 'catatan' || h == 'note' || h == 'notes')) {
        noteCol = c;
      } else if (incomeCol == -1 &&
          (h == 'pemasukan' ||
              h == 'income' ||
              h == 'masuk' ||
              h == 'kredit' ||
              h == 'credit')) {
        incomeCol = c;
      } else if (expenseCol == -1 &&
          (h == 'pengeluaran' ||
              h == 'expense' ||
              h == 'keluar' ||
              h == 'debit' ||
              h == 'spend')) {
        expenseCol = c;
      } else if (transferCol == -1 &&
          (h == 'transfer' ||
              h == 'mutasi' ||
              h == 'pindah saldo' ||
              h == 'pindah dompet')) {
        transferCol = c;
      } else if (destinationWalletCol == -1 &&
          (h == 'dompet tujuan' ||
              h == 'tujuan' ||
              h == 'ke dompet' ||
              h == 'rekening tujuan' ||
              h == 'destination' ||
              h == 'destination wallet' ||
              h == 'to wallet')) {
        destinationWalletCol = c;
      } else if (walletCol == -1 &&
          (h == 'dompet' ||
              h == 'dompet asal' ||
              h == 'wallet' ||
              h == 'source wallet' ||
              h == 'rekening' ||
              h == 'rekening asal' ||
              h == 'akun')) {
        walletCol = c;
      }
    }

    if (dateCol != -1 &&
        (incomeCol != -1 || expenseCol != -1 || transferCol != -1)) {
      return _ColumnMap(
        dateCol: dateCol,
        nameCol: nameCol,
        categoryCol: categoryCol,
        noteCol: noteCol,
        incomeCol: incomeCol,
        expenseCol: expenseCol,
        transferCol: transferCol,
        walletCol: walletCol,
        destinationWalletCol: destinationWalletCol,
      );
    }
    return null;
  }

  CellValue? _cellAt(List<CellValue?> row, int col) {
    if (col < 0 || col >= row.length) return null;
    return row[col];
  }

  String _cellAsString(CellValue? value) {
    if (value == null) return '';
    return switch (value) {
      TextCellValue(:final value) => value.toString().trim(),
      IntCellValue(:final value) => value.toString(),
      DoubleCellValue(:final value) => value.toString(),
      BoolCellValue(:final value) => value.toString(),
      DateCellValue(:final year, :final month, :final day) =>
        _formatIsoDate(DateTime(year, month, day)),
      DateTimeCellValue(:final year, :final month, :final day) =>
        _formatIsoDate(DateTime(year, month, day)),
      _ => value.toString().trim(),
    };
  }

  int _parseAmount(CellValue? value) {
    if (value == null) return 0;
    if (value is IntCellValue) return value.value.abs();
    if (value is DoubleCellValue) return value.value.round().abs();

    final raw = _cellAsString(value);
    if (raw.isEmpty || raw == '-') return 0;

    // Strip Rp, spaces
    final cleaned = raw.replaceAll(RegExp(r'rp\.?|\s', caseSensitive: false), '');
    if (cleaned.isEmpty) return 0;

    // Pure integer or plain float (e.g. "40000", "40000.0")
    final directNum = double.tryParse(cleaned);
    if (directNum != null) return directNum.round().abs();

    // Indonesian thousand dots (e.g. "1.500.000" or "40.000")
    if (RegExp(r'^-?\d{1,3}(?:\.\d{3})+$').hasMatch(cleaned)) {
      return (int.tryParse(cleaned.replaceAll('.', '')) ?? 0).abs();
    }
    // US thousand commas (e.g. "1,500,000")
    if (RegExp(r'^-?\d{1,3}(?:,\d{3})+(?:\.\d+)?$').hasMatch(cleaned)) {
      return (double.tryParse(cleaned.replaceAll(',', ''))?.round() ?? 0).abs();
    }

    final digitsOnly = cleaned.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digitsOnly) ?? 0;
  }

  DateTime? _parseDate(CellValue? value) {
    if (value == null) return null;
    if (value is DateCellValue) {
      return DateTime(value.year, value.month, value.day, 12);
    }
    if (value is DateTimeCellValue) {
      return DateTime(value.year, value.month, value.day, value.hour, value.minute);
    }
    if (value is IntCellValue && value.value >= 30000 && value.value <= 70000) {
      return DateTime(1899, 12, 30).add(Duration(days: value.value));
    }
    if (value is DoubleCellValue &&
        value.value >= 30000 &&
        value.value <= 70000) {
      return DateTime(1899, 12, 30).add(Duration(days: value.value.floor()));
    }

    final raw = _cellAsString(value);
    if (raw.isEmpty || raw == '-') return null;

    // ISO: YYYY-MM-DD or full ISO timestamp
    final iso = DateTime.tryParse(raw);
    if (iso != null) {
      return DateTime(iso.year, iso.month, iso.day, 12);
    }

    // DD/MM/YYYY or DD-MM-YYYY
    final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})$').firstMatch(raw);
    if (dmy != null) {
      final d = int.tryParse(dmy.group(1)!);
      final m = int.tryParse(dmy.group(2)!);
      var y = int.tryParse(dmy.group(3)!);
      if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        if (y < 100) y += 2000;
        return DateTime(y, m, d, 12);
      }
    }

    // Excel serial date as numeric string
    final serial = int.tryParse(raw);
    if (serial != null && serial >= 30000 && serial <= 70000) {
      return DateTime(1899, 12, 30).add(Duration(days: serial));
    }

    return null;
  }

  List<List<String>> _decodeCsvRows(String input) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(field.toString().trim());
          field.clear();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          currentRow.add(field.toString().trim());
          field.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          field.write(ch);
        }
      }
    }

    if (field.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(field.toString().trim());
      rows.add(currentRow);
    }

    return rows;
  }

  // ---------------------------------------------------------------------------
  // Category Mapping Helper
  // ---------------------------------------------------------------------------

  static String resolveCategoryName({
    required String? rawCategory,
    required TransactionType type,
    required ImportCategoryMode mode,
  }) {
    final clean = rawCategory?.trim() ?? '';
    if (clean.isEmpty || clean == '-') {
      return 'Lainnya';
    }
    if (mode == ImportCategoryMode.preserveExcel) {
      return clean;
    }

    final lower = clean.toLowerCase();
    if (type == TransactionType.income) {
      if (lower.contains('gaji') ||
          lower.contains('bulanan') ||
          lower.contains('rutin')) {
        return 'Gaji';
      }
      if (lower.contains('bonus') || lower.contains('thr')) {
        return 'Bonus';
      }
      return 'Lainnya';
    }

    // Expense mapping to FinLog defaults
    if (lower.contains('jajan')) return 'Jajan';
    if (lower.contains('makan') || lower.contains('minum')) {
      return 'Makan & Minum';
    }
    if (lower.contains('transport') || lower.contains('bensin')) {
      return 'Transportasi';
    }
    if (lower.contains('keluarga')) return 'Keluarga';
    if (lower.contains('tagihan') ||
        lower.contains('utilitas') ||
        lower.contains('internet') ||
        lower.contains('komunikasi') ||
        lower.contains('utang') ||
        lower.contains('listrik')) {
      return 'Tagihan';
    }
    if (lower.contains('belanja') ||
        lower.contains('kebutuhan rumah') ||
        lower.contains('hiburan') ||
        lower.contains('game') ||
        lower.contains('kesehatan') ||
        lower.contains('olahraga') ||
        lower.contains('perawatan')) {
      return 'Belanja';
    }
    return 'Lainnya';
  }
}

class _PeriodSummary {
  const _PeriodSummary({
    required this.label,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.totalTransfer,
    required this.closingBalance,
    required this.txCount,
  });

  final String label;
  final int openingBalance;
  final int totalIncome;
  final int totalExpense;
  final int totalTransfer;
  final int closingBalance;
  final int txCount;
}

class _WalletFlowSummary {
  _WalletFlowSummary(this.name);

  final String name;
  int income = 0;
  int expense = 0;
  int transferIn = 0;
  int transferOut = 0;

  int get endingBalance => income - expense + transferIn - transferOut;
}
