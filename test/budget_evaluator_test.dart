import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/features/insights/finance_qa_service.dart';
import 'package:finlog/features/parser/local_regex_parser.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('BudgetEvaluator', () {
    final settings = BudgetSettings(
      monthlyBudget: 0,
      fixedBills: 0,
      savingsTarget: 0,
      updatedAt: DateTime(2026, 12, 1),
    );

    const makanCat = Category(
      id: 1,
      name: 'Makan & Minum',
      type: CategoryType.expense,
      iconName: 'restaurant',
      colorHex: 0xFFEA580C,
    );
    const jajanCat = Category(
      id: 2,
      name: 'Jajan',
      type: CategoryType.expense,
      iconName: 'local_cafe',
      colorHex: 0xFFD97706,
    );
    const tagihanCat = Category(
      id: 5,
      name: 'Tagihan',
      type: CategoryType.expense,
      iconName: 'receipt_long',
      colorHex: 0xFFDC2626,
    );
    const transportCat = Category(
      id: 3,
      name: 'Transportasi',
      type: CategoryType.expense,
      iconName: 'directions_car',
      colorHex: 0xFF2563EB,
    );

    test('evaluates healthy month based on income and essential categories', () {
      final eval = BudgetEvaluator.evaluate(
        periodMonth: DateTime(2026, 12, 1),
        totalIncome: 5000000,
        totalExpense: 2800000,
        breakdown: const [
          CategoryBreakdown(
            category: makanCat,
            totalAmount: 1200000,
            transactionCount: 25,
          ),
          CategoryBreakdown(
            category: tagihanCat,
            totalAmount: 800000,
            transactionCount: 2,
          ),
          CategoryBreakdown(
            category: transportCat,
            totalAmount: 300000,
            transactionCount: 10,
          ),
          CategoryBreakdown(
            category: jajanCat,
            totalAmount: 500000,
            transactionCount: 12,
          ),
        ],
        currentSettings: settings,
      );

      expect(eval.healthStatus, BudgetHealthStatus.sehat);
      expect(eval.essentialExpense, 2300000);
      expect(eval.nonEssentialExpense, 500000);
      expect(eval.foodAndDrinkExpense, 1200000);
      expect(eval.recommendation.monthlyBudget, 5000000);
      expect(eval.recommendation.fixedBills, 800000);
      expect(eval.recommendation.savingsTarget, 1000000);
      expect(eval.insights.join(' '), contains('Makan & Minum'));
    });

    test('flags perluEvaluasi when spending exceeds income', () {
      final eval = BudgetEvaluator.evaluate(
        periodMonth: DateTime(2026, 12, 1),
        totalIncome: 4000000,
        totalExpense: 4500000,
        breakdown: const [
          CategoryBreakdown(
            category: jajanCat,
            totalAmount: 2500000,
            transactionCount: 30,
          ),
          CategoryBreakdown(
            category: makanCat,
            totalAmount: 1200000,
            transactionCount: 20,
          ),
          CategoryBreakdown(
            category: tagihanCat,
            totalAmount: 800000,
            transactionCount: 2,
          ),
        ],
        currentSettings: settings,
      );

      expect(eval.healthStatus, BudgetHealthStatus.perluEvaluasi);
      expect(eval.netCashflow, -500000);
      expect(eval.insights.join(' '), contains('melebihi pemasukan'));
    });

    test('handles empty first month gracefully with all-zero recommendation', () {
      final eval = BudgetEvaluator.evaluate(
        periodMonth: DateTime(2026, 12, 1),
        totalIncome: 0,
        totalExpense: 0,
        breakdown: const [],
        currentSettings: settings,
      );

      expect(eval.healthStatus, BudgetHealthStatus.belumCukupData);
      expect(eval.hasAnyData, isFalse);
      expect(eval.recommendation.monthlyBudget, 0);
      expect(eval.recommendation.fixedBills, 0);
      expect(eval.recommendation.savingsTarget, 0);
      expect(eval.recommendation.spendablePool, 0);
      expect(eval.recommendation.estimatedDailyAllowance, 0);
    });

    test('keeps recommendation at 0 when no income and budget is 0', () {
      final eval = BudgetEvaluator.evaluate(
        periodMonth: DateTime(2026, 12, 1),
        totalIncome: 0,
        totalExpense: 50000,
        breakdown: const [
          CategoryBreakdown(
            category: makanCat,
            totalAmount: 50000,
            transactionCount: 2,
          ),
        ],
        currentSettings: settings,
      );

      expect(eval.recommendation.monthlyBudget, 0);
      expect(eval.recommendation.fixedBills, 0);
      expect(eval.recommendation.savingsTarget, 0);
      expect(eval.recommendation.spendablePool, 0);
      expect(eval.recommendation.estimatedDailyAllowance, 0);
    });
  });

  group('Budget Evaluation Chat Q&A', () {
    late AppDatabase db;
    late FinanceQaService qa;
    const parser = LocalRegexParser();
    final now = DateTime(2026, 12, 13, 12, 0);

    setUp(() async {
      db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      qa = FinanceQaService(db);

      final wallets = await db.getWallets();
      final bank = wallets.firstWhere((w) => w.name == 'Bank');
      final cats = await db.getCategories();
      final gaji = cats.firstWhere((c) => c.name == 'Gaji');
      final makan = cats.firstWhere((c) => c.name == 'Makan & Minum');
      final tagihan = cats.firstWhere((c) => c.name == 'Tagihan');

      await db.insertTransactions([
        TransactionModel(
          type: TransactionType.income,
          amount: 5000000,
          categoryId: gaji.id,
          walletId: bank.id!,
          note: 'Gajian bulan 1',
          transactionDate: DateTime(2026, 12, 1),
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 950000,
          categoryId: makan.id,
          walletId: bank.id!,
          note: 'Makan harian',
          transactionDate: DateTime(2026, 12, 5),
          createdAt: now,
        ),
        TransactionModel(
          type: TransactionType.expense,
          amount: 600000,
          categoryId: tagihan.id,
          walletId: bank.id!,
          note: 'Bayar listrik & wifi',
          transactionDate: DateTime(2026, 12, 6),
          createdAt: now,
        ),
      ]);
    });

    tearDown(() async {
      await db.close();
    });

    test('answers "evaluasi keuanganku bulan ini" with income and essential food spend',
        () async {
      final wallets = await db.getWallets();
      final cats = await db.getCategories();

      final parsed = parser.parse(
        rawInput: 'evaluasi keuanganku bulan ini',
        wallets: wallets,
        categories: cats,
        referenceDate: now,
      );

      expect(parsed.intent, ParseIntent.queryFinance);
      expect(parsed.query?.queryType, FinanceQueryType.budgetEvaluation);

      final answer = await qa.answer(parsed.query!, now: now);
      expect(answer.highlightValue, 'Sehat');
      expect(answer.body, contains('Rp5.000.000'));
      expect(answer.body, contains('Makan & Minum'));
    });
  });
}
