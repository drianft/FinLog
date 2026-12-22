import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finlog/core/constants/seed_data.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/features/transfer_data/excel_finance_service.dart';

void main() {
  const service = ExcelFinanceService();

  group('ExcelFinanceService - User Template Import & Export', () {
    test('parses multi-section user template CSV with forward-fill dates and skips dashboard/helper', () {
      const sampleCsv = '''
,DASHBOARD CATATAN KEUANGAN PRIBADI,,,,,,,,,,2 PERIODE • 5 BARIS DATA
,TOTAL PEMASUKAN,,TOTAL PENGELUARAN,,SALDO AKHIR / NET,,,,,,
,2507000,,368000,,2139000,,,,,,
Catatan Keuangan Pribadi,,,,,,,,NOVEMBER 2026 • 4 BARIS • DATA ASLI TERJAGA,,,,
Saldo Awal,0,,Total Pemasukan,1500000,Total Pengeluaran,328000,,,,,,
Tanggal,Nama Transaksi,Kategori,Catatan,Pemasukan,Pengeluaran,Saldo,,Kategori Pengeluaran,Trx,Total Spend,% Porsi,Spend Terbesar
2026-11-01,Tranfer,Bulanan,,1500000,,1500000,,Kebutuhan Rumah,1,288000,0.87,Kategori
2026-11-01,Ketoprak Pagi,Makan,-,,40000,1460000,,Makan,1,40000,0.12,
2026-11-03,Dipinjem adek ,-,Katanya urgent nanti dibalikin sama dia,,288000,1172000,,,,,,
2026-11-16,,,,,,1172000,,,,,,
Catatan Keuangan Pribadi,,,,,,,,,SHEET1 (DESEMBER 2026) • 3 BARIS • DATA ASLI TERJAGA,,,,
Tanggal,Nama Transaksi,Kategori,Catatan,Pemasukan,Pengeluaran,Saldo,,,Kategori Pengeluaran,Total Spend,Spend Terbesar,Trx,% Porsi
2026-12-01,Transfer dari ayah,Bulanan,,1000000,,1000000,,,Top-up e-wallet,20000,Kategori,1,0.5
,TopUp Dana,Top-up e-wallet,,,20000,980000,,,Makanan & minuman,20000,,1,0.5
,Makan ,Makanan & minuman,,,20000,960000,,,,,,,
2026-12-12,jajan ,Makanan & minuman,,,17000,943000,,,,,,,
,,,,7000,,950000,,,,,,,
All_Kat,All_Trx,All_Spend,All_Pct,,Nov_Kat,Nov_Trx,Nov_Spend,Nov_Pct
Kebutuhan Rumah,1,288000,0.5,,Kebutuhan Rumah,1,288000,0.8
''';

      final preview = service.parseImportBytes(
        bytes: Uint8List.fromList(utf8.encode(sampleCsv)),
        fileName: 'catatan_keuangan.csv',
      );

      expect(preview.rows.length, 8);
      expect(preview.incomeCount, 3);
      expect(preview.expenseCount, 4);
      expect(preview.transferCount, 1);
      expect(preview.totalIncome, 1500000 + 1000000 + 7000);
      expect(preview.totalExpense, 40000 + 288000 + 20000 + 17000);
      expect(preview.totalTransfer, 20000);
      expect(preview.sheetNames.length, 2);

      // Verify combined note when Catatan is filled
      final dipinjem = preview.rows[2];
      expect(dipinjem.rawCategory, isNull); // '-' normalized to null
      expect(
        dipinjem.combinedNote,
        'Dipinjem adek — Katanya urgent nanti dibalikin sama dia',
      );

      // Verify forward-filled dates & automatic internal transfer detection on Sheet1
      final topUpDana = preview.rows[4];
      expect(topUpDana.name, 'TopUp Dana');
      expect(topUpDana.type, TransactionType.transfer);
      expect(topUpDana.destinationWalletName, 'DANA');
      expect(topUpDana.date.year, 2026);
      expect(topUpDana.date.month, 12);
      expect(topUpDana.date.day, 1);

      // Verify empty-name income row inherits 2026-12-12
      final unnamedIncome = preview.rows.last;
      expect(unnamedIncome.type, TransactionType.income);
      expect(unnamedIncome.amount, 7000);
      expect(unnamedIncome.date.month, 12);
      expect(unnamedIncome.date.day, 12);
    });

    test('exports styled multi-sheet .xlsx (Dashboard + monthly sheets) and round-trips cleanly', () {
      final ref = DateTime(2026, 12, 14, 10, 0);
      final wallets = [
        for (var i = 0; i < SeedData.initialWallets(ref).length; i++)
          SeedData.initialWallets(ref)[i].copyWith(id: i + 1),
      ];
      final categories = [
        for (var i = 0; i < SeedData.initialCategories.length; i++)
          SeedData.initialCategories[i].copyWith(id: i + 1),
      ];

      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final gaji = categories.firstWhere((c) => c.name == 'Gaji');
      final makan = categories.firstWhere((c) => c.name == 'Makan & Minum');
      final jajan = categories.firstWhere((c) => c.name == 'Jajan');

      final txs = [
        TransactionModel(
          id: 1,
          type: TransactionType.income,
          amount: 5000000,
          categoryId: gaji.id,
          walletId: bank.id!,
          note: 'Gajian November',
          transactionDate: DateTime(2026, 11, 1, 9, 0),
          createdAt: ref,
        ),
        TransactionModel(
          id: 2,
          type: TransactionType.expense,
          amount: 45000,
          categoryId: makan.id,
          walletId: cash.id!,
          merchant: 'warteg',
          note: 'Makan siang warteg',
          transactionDate: DateTime(2026, 11, 2, 12, 0),
          createdAt: ref,
        ),
        TransactionModel(
          id: 3,
          type: TransactionType.transfer,
          amount: 200000,
          walletId: bank.id!,
          destinationWalletId: cash.id!,
          note: 'Ambil Tunai',
          transactionDate: DateTime(2026, 12, 1, 10, 0),
          createdAt: ref,
        ),
        TransactionModel(
          id: 4,
          type: TransactionType.expense,
          amount: 15000,
          categoryId: jajan.id,
          walletId: cash.id!,
          merchant: 'indomaret',
          note: 'Jajan indomaret',
          transactionDate: DateTime(2026, 12, 10, 15, 0),
          createdAt: ref,
        ),
      ];

      final xlsxBytes = service.exportToXlsx(
        transactions: txs,
        wallets: wallets,
        categories: categories,
        generatedAt: ref,
      );

      // Verify workbook structure & dedicated Transfer + Dompet Tujuan columns
      final decoded = Excel.decodeBytes(xlsxBytes);
      expect(decoded.tables.keys, contains('Dashboard'));
      expect(decoded.tables.keys, contains('November 2026'));
      expect(decoded.tables.keys, contains('Desember 2026'));

      final decSheet = decoded.tables['Desember 2026']!;
      final decHeaders =
          decSheet.rows[5].map((c) => c?.value?.toString() ?? '').toList();
      expect(decHeaders, contains('Transfer'));
      expect(decHeaders, contains('Dompet Tujuan'));
      // Row 7 (index 6) is the Ambil Tunai transfer: Pengeluaran must be empty,
      // Transfer must be 200000, Dompet=Bank, Dompet Tujuan=Cash
      expect(decSheet.rows[6][5]?.value, isNull);
      expect(decSheet.rows[6][6]?.value.toString(), '200000');
      expect(decSheet.rows[6][8]?.value.toString(), 'Bank');
      expect(decSheet.rows[6][9]?.value.toString(), 'Cash');

      // Round-trip re-import
      final reimported = service.parseImportBytes(
        bytes: xlsxBytes,
        fileName: 'FinLog_Export.xlsx',
      );
      expect(reimported.rows.length, 4);
      expect(reimported.totalIncome, 5000000);
      expect(reimported.totalExpense, 60000);
      expect(reimported.totalTransfer, 200000);
      expect(reimported.rows[0].walletName, 'Bank');
      expect(reimported.rows[1].walletName, 'Cash');
      expect(reimported.rows[2].type, TransactionType.transfer);
      expect(reimported.rows[2].walletName, 'Bank');
      expect(reimported.rows[2].destinationWalletName, 'Cash');
      expect(reimported.rows[2].combinedNote, 'Ambil Tunai');
      expect(reimported.rows[3].rawCategory, 'Jajan');
    });

    test('parses explicit Transfer and Dompet Tujuan columns cleanly from CSV', () {
      const csv = '''
Tanggal,Nama Transaksi,Kategori,Catatan,Pemasukan,Pengeluaran,Transfer,Saldo,Dompet,Dompet Tujuan
2026-12-01,Transfer dari ayah,Bulanan,-,1000000,,,1000000,BCA,-
2026-12-01,Ambil Tunai,Transfer antar dompet,BCA → Cash,,,200000,1000000,BCA,Cash
2026-12-01,Isi Seabank,Transfer antar dompet,BCA → SeaBank,,,400000,1000000,BCA,SeaBank
2026-12-01,TopUp Dana,Transfer antar dompet,BCA → DANA,,,20000,1000000,BCA,DANA
2026-12-02,Makan,Makanan & minuman,-,,11000,,989000,BCA,-
''';
      final preview = service.parseImportBytes(
        bytes: Uint8List.fromList(utf8.encode(csv)),
        fileName: 'transfer_format.csv',
      );
      expect(preview.rows.length, 5);
      expect(preview.incomeCount, 1);
      expect(preview.expenseCount, 1);
      expect(preview.transferCount, 3);
      expect(preview.totalIncome, 1000000);
      expect(preview.totalExpense, 11000);
      expect(preview.totalTransfer, 620000);

      expect(preview.rows[1].walletName, 'BCA');
      expect(preview.rows[1].destinationWalletName, 'Cash');
      expect(preview.rows[1].combinedNote, 'Ambil Tunai');
      expect(preview.rows[2].destinationWalletName, 'SeaBank');
      expect(preview.rows[3].destinationWalletName, 'DANA');
    });

    test('workspace FinLog_Siap_Impor_Nov_Des_2026 CSV and XLSX separate bank transfers cleanly', () {
      final csvFile = File('FinLog_Siap_Impor_Nov_Des_2026.csv');
      final xlsxFile = File('FinLog_Siap_Impor_Nov_Des_2026.xlsx');
      if (!csvFile.existsSync() || !xlsxFile.existsSync()) return;

      for (final file in [csvFile, xlsxFile]) {
        final preview = service.parseImportBytes(
          bytes: file.readAsBytesSync(),
          fileName: file.path,
        );
        expect(preview.rows.length, 137, reason: file.path);
        expect(preview.incomeCount, 30, reason: file.path);
        expect(preview.expenseCount, 95, reason: file.path);
        expect(preview.transferCount, 12, reason: file.path);
        expect(preview.totalIncome, 11132068, reason: file.path);
        expect(preview.totalExpense, 8719801, reason: file.path);
        expect(preview.totalTransfer, 2003000, reason: file.path);

        final transfers = preview.rows
            .where((r) => r.type == TransactionType.transfer)
            .toList();
        expect(transfers.every((t) => t.walletName == 'BCA'), isTrue);
        expect(
          transfers.map((t) => t.destinationWalletName).toSet(),
          containsAll({'Cash', 'SeaBank', 'DANA', 'GoPay'}),
        );
      }
    });

    test('maps Excel categories properly in both preserve and FinLog default modes', () {
      expect(
        ExcelFinanceService.resolveCategoryName(
          rawCategory: 'Kebutuhan Rumah',
          type: TransactionType.expense,
          mode: ImportCategoryMode.preserveExcel,
        ),
        'Kebutuhan Rumah',
      );
      expect(
        ExcelFinanceService.resolveCategoryName(
          rawCategory: 'Kebutuhan Rumah',
          type: TransactionType.expense,
          mode: ImportCategoryMode.mapToFinLogDefaults,
        ),
        'Belanja',
      );
      expect(
        ExcelFinanceService.resolveCategoryName(
          rawCategory: 'Makanan & minuman',
          type: TransactionType.expense,
          mode: ImportCategoryMode.mapToFinLogDefaults,
        ),
        'Makan & Minum',
      );
      expect(
        ExcelFinanceService.resolveCategoryName(
          rawCategory: 'Bulanan',
          type: TransactionType.income,
          mode: ImportCategoryMode.mapToFinLogDefaults,
        ),
        'Gaji',
      );
    });
  });
}
