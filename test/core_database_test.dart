import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/database/web_local_finance_repository.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/core/utils/safe_spend_calculator.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('CurrencyFormatter', () {
    test('formats Rupiah with dot separators', () {
      expect(CurrencyFormatter.formatRupiah(15000), 'Rp15.000');
      expect(CurrencyFormatter.formatRupiah(1500000), 'Rp1.500.000');
      expect(CurrencyFormatter.formatRupiah(-25000), '-Rp25.000');
      expect(
        CurrencyFormatter.formatRupiah(50000, showPlusSign: true),
        '+Rp50.000',
      );
    });

    test('formats compact Rupiah and Indonesian relative dates', () {
      expect(CurrencyFormatter.formatCompact(1500000), 'Rp1,5 jt');
      expect(CurrencyFormatter.formatCompact(250000), 'Rp250 rb');

      final ref = DateTime(2026, 12, 13, 10, 0);
      expect(
        CurrencyFormatter.formatDateLabel(DateTime(2026, 12, 13), referenceDate: ref),
        'Hari ini',
      );
      expect(
        CurrencyFormatter.formatDateLabel(DateTime(2026, 12, 12), referenceDate: ref),
        'Kemarin',
      );
      expect(
        CurrencyFormatter.formatDateLabel(DateTime(2026, 12, 5), referenceDate: ref),
        '5 Des 2026',
      );
    });
  });

  group('SafeSpendCalculator', () {
    test('calculates daily allowance and safe remaining today', () {
      final settings = BudgetSettings(
        monthlyBudget: 3500000,
        fixedBills: 500000,
        savingsTarget: 0,
        updatedAt: DateTime(2026, 12, 1),
      );
      // December has 31 days; on Dec 22 there are 10 days remaining (22..31).
      final snapshot = SafeSpendCalculator.calculate(
        settings: settings,
        spentThisMonth: 1050000, // 1.000.000 before today + 50.000 today
        spentToday: 50000,
        now: DateTime(2026, 12, 22),
      );

      // Pool = 3.000.000; remaining before today = 2.000.000; / 10 days = 200.000/day
      expect(snapshot.dailyAllowance, 200000);
      expect(snapshot.safeToSpendToday, 150000);
      expect(snapshot.status, SafeSpendStatus.aman);

      final check = snapshot.assessPurchase(300000, totalWalletBalance: 1000000);
      expect(check.isSafeToday, isFalse);
      expect(check.isSafeMonthly, isTrue);
      expect(check.hasEnoughBalance, isTrue);
    });

    test('does not double-count fixedBills already paid in monthly expenses', () {
      final settings = BudgetSettings(
        monthlyBudget: 4850000,
        fixedBills: 1000000,
        savingsTarget: 970000,
        updatedAt: DateTime(2026, 12, 1),
      );
      // Pool = 4.850.000 - 1.000.000 - 970.000 = 2.880.000
      // Total expense = 2.800.000, of which 1.000.000 is fixedBills (Tagihan/Keluarga)
      // Effective discretionary spent = 1.800.000 -> remainingMonth = 1.080.000
      // On Dec 14 -> 18 days remaining -> 1.080.000 / 18 = 60.000/day
      final snapshot = SafeSpendCalculator.calculate(
        settings: settings,
        spentThisMonth: 2800000,
        spentToday: 0,
        fixedBillsSpentThisMonth: 1000000,
        fixedBillsSpentToday: 0,
        now: DateTime(2026, 12, 14),
      );

      expect(snapshot.remainingMonth, 1080000);
      expect(snapshot.dailyAllowance, 60000);
      expect(snapshot.safeToSpendToday, 60000);
      expect(snapshot.status, SafeSpendStatus.aman);
    });
  });

  group('AppDatabase seeding & atomic balances', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds Indonesian wallets, categories, and zero initial budget settings', () async {
      final wallets = await db.getWallets();
      expect(wallets.map((w) => w.name).toList(), ['Cash', 'Bank', 'E-Wallet']);

      final expenseCats = await db.getCategories(type: CategoryType.expense);
      expect(
        expenseCats.map((c) => c.name).toList(),
        [
          'Makan & Minum',
          'Jajan',
          'Transportasi',
          'Belanja',
          'Tagihan',
          'Keluarga',
          'Lainnya',
        ],
      );

      final incomeCats = await db.getCategories(type: CategoryType.income);
      expect(incomeCats.map((c) => c.name).toList(), ['Gaji', 'Bonus', 'Lainnya']);

      final budget = await db.getBudgetSettings();
      expect(budget.monthlyBudget, 0);
      expect(budget.fixedBills, 0);
      expect(budget.savingsTarget, 0);
    });

    test('updates balances atomically for income, expense, transfer, and undo', () async {
      final wallets = await db.getWallets();
      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      final ewallet = wallets.firstWhere((w) => w.name == 'E-Wallet');
      final categories = await db.getCategories();
      final gaji = categories.firstWhere((c) => c.name == 'Gaji');
      final jajan = categories.firstWhere((c) => c.name == 'Jajan');
      final now = DateTime(2026, 12, 13, 9, 0);

      // Income 5.000.000 into Bank
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.income,
          amount: 5000000,
          categoryId: gaji.id,
          walletId: bank.id!,
          note: 'Gajian',
          transactionDate: now,
          createdAt: now,
        ),
      );

      // Transfer 500.000 from Bank to E-Wallet
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.transfer,
          amount: 500000,
          walletId: bank.id!,
          destinationWalletId: ewallet.id!,
          note: 'Topup E-Wallet',
          transactionDate: now,
          createdAt: now,
        ),
      );

      // Expense 15.000 from Cash
      final snackTx = await db.insertTransaction(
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
      );

      var updated = await db.getWallets();
      expect(updated.firstWhere((w) => w.name == 'Bank').balance, 4500000);
      expect(updated.firstWhere((w) => w.name == 'E-Wallet').balance, 500000);
      expect(updated.firstWhere((w) => w.name == 'Cash').balance, -15000);

      // Undo snack expense
      await db.deleteTransaction(snackTx.id!);
      updated = await db.getWallets();
      expect(updated.firstWhere((w) => w.name == 'Cash').balance, 0);
    });

    test('upserts merchant rules and increments usage count', () async {
      final jajan = (await db.getCategories(type: CategoryType.expense))
          .firstWhere((c) => c.name == 'Jajan');
      final belanja = (await db.getCategories(type: CategoryType.expense))
          .firstWhere((c) => c.name == 'Belanja');

      await db.upsertMerchantRule(pattern: 'Indomaret', categoryId: jajan.id!);
      await db.upsertMerchantRule(pattern: 'indomaret', categoryId: belanja.id!);

      final rules = await db.getMerchantRules();
      expect(rules.length, 1);
      expect(rules.first.pattern, 'indomaret');
      expect(rules.first.categoryId, belanja.id);
      expect(rules.first.usageCount, 2);
    });

    test('clearAllTransactions reverts balances or zeros them while preserving metadata', () async {
      final wallets = await db.getWallets();
      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      final now = DateTime(2026, 12, 13, 10, 0);

      // Set non-zero starting balance on Bank
      await db.updateWallet(bank.copyWith(balance: 200000));
      final customWallet = await db.insertWallet(
        Wallet(
          name: 'SeaBank',
          type: WalletType.ewallet,
          balance: 50000,
          iconName: 'account_balance_wallet',
          colorHex: 0xFFEA580C,
          createdAt: now,
        ),
      );
      final customCat = await db.insertCategory(
        const Category(
          name: 'Kopi',
          type: CategoryType.expense,
          iconName: 'local_cafe',
          colorHex: 0xFFD97706,
          isSystem: false,
        ),
      );
      await db.upsertMerchantRule(pattern: 'kopken', categoryId: customCat.id!);
      await db.saveBudgetSettings(
        BudgetSettings(
          monthlyBudget: 3000000,
          fixedBills: 500000,
          savingsTarget: 200000,
          updatedAt: now,
        ),
      );

      await db.insertTransactions([
        TransactionModel(
          type: TransactionType.income,
          amount: 100000,
          walletId: bank.id!,
          note: 'Bonus',
          transactionDate: now,
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 25000,
          categoryId: customCat.id,
          walletId: cash.id!,
          note: 'Kopi',
          transactionDate: now,
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.transfer,
          amount: 50000,
          walletId: bank.id!,
          destinationWalletId: customWallet.id,
          note: 'Topup SeaBank',
          transactionDate: now,
          createdAt: now,
        ),
      ]);

      // Revert balances without zeroing
      await db.clearAllTransactions(resetWalletBalances: false);
      expect(await db.getTransactions(), isEmpty);
      var afterRevert = await db.getWallets();
      expect(afterRevert.firstWhere((w) => w.name == 'Bank').balance, 200000);
      expect(afterRevert.firstWhere((w) => w.name == 'Cash').balance, 0);
      expect(afterRevert.firstWhere((w) => w.name == 'SeaBank').balance, 50000);
      expect((await db.getCategories()).any((c) => c.name == 'Kopi'), isTrue);
      expect((await db.getMerchantRules()).length, 1);
      expect((await db.getBudgetSettings()).monthlyBudget, 3000000);

      // Re-add a transaction and clear with zeroing balances
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 10000,
          categoryId: customCat.id,
          walletId: cash.id!,
          note: 'Parkir',
          transactionDate: now,
          createdAt: now,
        ),
      );
      await db.clearAllTransactions(resetWalletBalances: true);
      expect(await db.getTransactions(), isEmpty);
      final afterZero = await db.getWallets();
      expect(afterZero.every((w) => w.balance == 0), isTrue);
      expect((await db.getWallets()).length, 4);
      expect((await db.getMerchantRules()).length, 1);
      expect((await db.getBudgetSettings()).monthlyBudget, 3000000);
    });

    test('resetAllData restores initial default wallets, categories, and budget', () async {
      final now = DateTime(2026, 12, 13, 10, 0);
      final wallets = await db.getWallets();
      await db.updateWallet(wallets.first.copyWith(balance: 750000));
      await db.insertWallet(
        Wallet(
          name: 'DANA',
          type: WalletType.ewallet,
          balance: 100000,
          iconName: 'account_balance_wallet',
          colorHex: 0xFF0284C7,
          createdAt: now,
        ),
      );
      final customCat = await db.insertCategory(
        const Category(
          name: 'Hobi',
          type: CategoryType.expense,
          iconName: 'category',
          colorHex: 0xFF4F46E5,
          isSystem: false,
        ),
      );
      await db.upsertMerchantRule(pattern: 'steam', categoryId: customCat.id!);
      await db.saveBudgetSettings(
        BudgetSettings(
          monthlyBudget: 4000000,
          fixedBills: 1000000,
          savingsTarget: 500000,
          updatedAt: now,
        ),
      );
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 50000,
          categoryId: customCat.id,
          walletId: wallets.first.id!,
          note: 'Game',
          transactionDate: now,
          createdAt: now,
        ),
      );

      await db.resetAllData();

      final resetWallets = await db.getWallets();
      expect(resetWallets.length, 3);
      expect(resetWallets.map((w) => w.name).toList(), ['Cash', 'Bank', 'E-Wallet']);
      expect(resetWallets.every((w) => w.balance == 0), isTrue);
      expect((await db.getCategories()).length, 10);
      expect(await db.getTransactions(), isEmpty);
      expect(await db.getMerchantRules(), isEmpty);
      final resetBudget = await db.getBudgetSettings();
      expect(resetBudget.monthlyBudget, 0);
      expect(resetBudget.fixedBills, 0);
      expect(resetBudget.savingsTarget, 0);
    });
  });

  group('WebLocalFinanceRepository', () {
    test('seeds default data, updates balances, and persists across reloads',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = WebLocalFinanceRepository();

      final wallets = await repo.getWallets();
      expect(wallets.map((w) => w.name), containsAll(['Cash', 'Bank', 'E-Wallet']));
      final budget = await repo.getBudgetSettings();
      expect(budget.monthlyBudget, 0);
      expect(budget.fixedBills, 0);
      expect(budget.savingsTarget, 0);

      final cash = wallets.firstWhere((w) => w.name == 'Cash');
      final jajan = (await repo.getCategories(type: CategoryType.expense))
          .firstWhere((c) => c.name == 'Jajan');

      final saved = await repo.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 15000,
          categoryId: jajan.id,
          walletId: cash.id!,
          merchant: 'Indomaret',
          note: 'Jajan 15 ribu',
          transactionDate: DateTime(2026, 5, 10),
          createdAt: DateTime(2026, 5, 10),
        ),
      );
      expect(saved.id, isNotNull);

      // Re-instantiate to verify persistence in SharedPreferences
      final reloaded = WebLocalFinanceRepository();
      final reloadedWallets = await reloaded.getWallets();
      expect(
        reloadedWallets.firstWhere((w) => w.name == 'Cash').balance,
        -15000,
      );
      final txs = await reloaded.getTransactions();
      expect(txs.length, 1);
      expect(txs.first.merchant, 'Indomaret');

      await reloaded.deleteTransaction(saved.id!);
      final afterDelete = await reloaded.getWallets();
      expect(afterDelete.firstWhere((w) => w.name == 'Cash').balance, 0);
    });

    test('supports clearAllTransactions and resetAllData with persistence',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = WebLocalFinanceRepository();
      final now = DateTime(2026, 5, 10);

      final wallets = await repo.getWallets();
      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      await repo.updateWallet(bank.copyWith(balance: 300000));
      final customCat = await repo.insertCategory(
        const Category(
          name: 'Kopi',
          type: CategoryType.expense,
          iconName: 'local_cafe',
          colorHex: 0xFFD97706,
          isSystem: false,
        ),
      );
      await repo.upsertMerchantRule(pattern: 'janji', categoryId: customCat.id!);
      await repo.saveBudgetSettings(
        BudgetSettings(
          monthlyBudget: 2500000,
          fixedBills: 400000,
          savingsTarget: 300000,
          updatedAt: now,
        ),
      );
      await repo.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 25000,
          categoryId: customCat.id,
          walletId: bank.id!,
          note: 'Kopi',
          transactionDate: now,
          createdAt: now,
        ),
      );

      // Clear transactions and revert balance
      await repo.clearAllTransactions(resetWalletBalances: false);
      var reloaded = WebLocalFinanceRepository();
      expect(await reloaded.getTransactions(), isEmpty);
      expect(
        (await reloaded.getWallets()).firstWhere((w) => w.name == 'Bank').balance,
        300000,
      );
      expect((await reloaded.getMerchantRules()).length, 1);

      // Clear transactions and zero balance
      await reloaded.insertTransaction(
        TransactionModel(
          type: TransactionType.income,
          amount: 100000,
          walletId: bank.id!,
          note: 'Tambahan',
          transactionDate: now,
          createdAt: now,
        ),
      );
      await reloaded.clearAllTransactions(resetWalletBalances: true);
      reloaded = WebLocalFinanceRepository();
      expect(await reloaded.getTransactions(), isEmpty);
      expect((await reloaded.getWallets()).every((w) => w.balance == 0), isTrue);

      // Full reset
      await reloaded.resetAllData();
      reloaded = WebLocalFinanceRepository();
      final resetWallets = await reloaded.getWallets();
      expect(resetWallets.length, 3);
      expect(resetWallets.every((w) => w.balance == 0), isTrue);
      expect((await reloaded.getCategories()).length, 10);
      expect(await reloaded.getMerchantRules(), isEmpty);
      expect((await reloaded.getBudgetSettings()).monthlyBudget, 0);
    });
  });
}
