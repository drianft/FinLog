import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/features/insights/finance_qa_service.dart';
import 'package:finlog/features/parser/local_regex_parser.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('FinanceQaService local SQLite Q&A', () {
    late AppDatabase db;
    late FinanceQaService qa;
    const parser = LocalRegexParser();
    final now = DateTime(2026, 12, 13, 15, 0);

    setUp(() async {
      db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      qa = FinanceQaService(db);

      await db.saveBudgetSettings(
        BudgetSettings(
          monthlyBudget: 3500000,
          fixedBills: 500000,
          savingsTarget: 0,
          updatedAt: now,
        ),
      );

      final wallets = await db.getWallets();
      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      final ewallet = wallets.firstWhere((w) => w.name == 'E-Wallet');
      final cats = await db.getCategories();
      final jajan = cats.firstWhere((c) => c.name == 'Jajan');
      final makan = cats.firstWhere((c) => c.name == 'Makan & Minum');
      final gaji = cats.firstWhere((c) => c.name == 'Gaji');

      await db.insertTransactions([
        TransactionModel(
          type: TransactionType.income,
          amount: 5000000,
          categoryId: gaji.id,
          walletId: bank.id!,
          note: 'Gajian Desember',
          transactionDate: DateTime(2026, 12, 1),
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.transfer,
          amount: 400000,
          walletId: bank.id!,
          destinationWalletId: ewallet.id!,
          note: 'Topup E-Wallet',
          transactionDate: DateTime(2026, 12, 2),
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 15000,
          categoryId: jajan.id,
          walletId: cash.id!,
          merchant: 'indomaret',
          note: 'Jajan indomaret',
          transactionDate: now,
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 35000,
          categoryId: jajan.id,
          walletId: ewallet.id!,
          merchant: 'starbucks',
          note: 'Ngopi',
          transactionDate: DateTime(2026, 12, 10),
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 80000,
          categoryId: makan.id,
          walletId: cash.id!,
          note: 'Makan malam',
          transactionDate: DateTime(2026, 12, 11),
          createdAt: now,
        ),
      ]);
    });

    tearDown(() async {
      await db.close();
    });

    test('answers "bulan ini habis berapa buat jajan?" from SQLite', () async {
      final wallets = await db.getWallets();
      final cats = await db.getCategories();

      final parsed = parser.parse(
        rawInput: 'bulan ini habis berapa buat jajan?',
        wallets: wallets,
        categories: cats,
        referenceDate: now,
      );
      expect(parsed.intent, ParseIntent.queryFinance);

      final answer = await qa.answer(parsed.query!, now: now);
      expect(answer.highlightValue, 'Rp50.000');
      expect(answer.body, contains('2 transaksi Jajan'));
    });

    test('answers "aman gak beli sepatu 300rb?" accurately', () async {
      final wallets = await db.getWallets();
      final cats = await db.getCategories();

      final parsed = parser.parse(
        rawInput: 'aman gak beli sepatu 300rb?',
        wallets: wallets,
        categories: cats,
        referenceDate: now,
      );
      expect(parsed.query?.queryType, FinanceQueryType.affordabilityCheck);

      final answer = await qa.answer(parsed.query!, now: now);
      // Pool = 3.000.000, remaining ~2.885.000 across 19 days -> ~151k/day.
      // 300k exceeds daily allowance but fits monthly budget.
      expect(answer.headline, contains('melewati jatah harian'));
      expect(answer.highlightValue, contains('Rp300.000'));
    });

    test('answers "saldo ewallet berapa?" accurately', () async {
      final wallets = await db.getWallets();
      final cats = await db.getCategories();

      final parsed = parser.parse(
        rawInput: 'saldo ewallet berapa?',
        wallets: wallets,
        categories: cats,
        referenceDate: now,
      );
      final answer = await qa.answer(parsed.query!, now: now);
      // 400.000 topup - 35.000 starbucks = 365.000
      expect(answer.highlightValue, 'Rp365.000');
    });

    test('auto-learned merchant rule overrides future parsing', () async {
      final belanja = (await db.getCategories(type: CategoryType.expense))
          .firstWhere((c) => c.name == 'Belanja');
      await db.upsertMerchantRule(pattern: 'indomaret', categoryId: belanja.id!);

      final wallets = await db.getWallets();
      final cats = await db.getCategories();
      final rules = await db.getMerchantRules();

      final parsed = parser.parse(
        rawInput: 'Beli kebutuhan 28rb di indomaret',
        wallets: wallets,
        categories: cats,
        merchantRules: rules,
        referenceDate: now,
      );
      expect(parsed.transactions.first.categoryName, 'Belanja');
    });

    test('answers yesterday spending query accurately', () async {
      final wallets = await db.getWallets();
      final cats = await db.getCategories();
      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final makan = cats.firstWhere((c) => c.name == 'Makan & Minum');
      final yesterday = now.subtract(const Duration(days: 1));

      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 25000,
          categoryId: makan.id,
          walletId: cash.id!,
          note: 'Bakso kemarin',
          transactionDate: yesterday,
          createdAt: yesterday,
        ),
      );

      final parsed = parser.parse(
        rawInput: 'kemarin habis berapa?',
        wallets: wallets,
        categories: cats,
        referenceDate: now,
      );
      expect(parsed.isQuery, isTrue);
      expect(parsed.query!.timeframe, QueryTimeframe.yesterday);

      final answer = await qa.answer(parsed.query!, now: now);
      expect(answer.headline, 'Total pengeluaran kemarin');
      expect(answer.highlightValue, 'Rp25.000');
    });
  });
}
