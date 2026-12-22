import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finlog/core/constants/seed_data.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/features/parser/ai_parser_service.dart';
import 'package:finlog/features/parser/local_regex_parser.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

void main() {
  final refDate = DateTime(2026, 12, 13, 14, 30);
  late List<Wallet> wallets;
  late List<Category> categories;
  const parser = LocalRegexParser();

  setUp(() {
    final baseWallets = SeedData.initialWallets(refDate);
    wallets = [
      for (var i = 0; i < baseWallets.length; i++)
        baseWallets[i].copyWith(id: i + 1),
    ];
    categories = [
      for (var i = 0; i < SeedData.initialCategories.length; i++)
        SeedData.initialCategories[i].copyWith(id: i + 1),
    ];
  });

  group('LocalRegexParser - Transactions', () {
    test('1. parses "Jajan 15 ribu indomaret"', () {
      final result = parser.parse(
        rawInput: 'Jajan 15 ribu indomaret',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.addTransactions);
      expect(result.transactions.length, 1);
      final tx = result.transactions.first;
      expect(tx.type, TransactionType.expense);
      expect(tx.amount, 15000);
      expect(tx.categoryName, 'Jajan');
      expect(tx.walletName, 'Cash');
      expect(tx.merchant, 'indomaret');
    });

    test('2. parses typo "Trasnfer ayah 1 juta" as outgoing expense to Keluarga', () {
      final result = parser.parse(
        rawInput: 'Trasnfer ayah 1 juta',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.addTransactions);
      final tx = result.transactions.first;
      expect(tx.type, TransactionType.expense);
      expect(tx.isInternalTransfer, isFalse);
      expect(tx.amount, 1000000);
      expect(tx.categoryName, 'Keluarga');
    });

    test('3. parses shorthand "25k" with explicit wallet E-Wallet', () {
      final result = parser.parse(
        rawInput: 'Ngopi starbucks 25k pakai ewallet',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.amount, 25000);
      expect(tx.categoryName, 'Jajan');
      expect(tx.walletName, 'E-Wallet');
      expect(tx.merchant, 'starbucks');
    });

    test('4. parses decimal million "1,5jt" with Bank wallet', () {
      final result = parser.parse(
        rawInput: 'Beli sepatu 1,5jt pakai bank',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.amount, 1500000);
      expect(tx.categoryName, 'Belanja');
      expect(tx.walletName, 'Bank');
    });

    test('5. parses multi-transactions separated by "sama"', () {
      final result = parser.parse(
        rawInput: 'Makan siang 35rb sama parkir 5k',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 35000);
      expect(result.transactions[0].categoryName, 'Makan & Minum');
      expect(result.transactions[1].amount, 5000);
      expect(result.transactions[1].categoryName, 'Transportasi');
    });

    test('6. parses multi-transactions separated by comma without breaking 1,5jt', () {
      final result = parser.parse(
        rawInput: 'Bayar kos 1,5jt via bank, bensin pertamina 30rb',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.transactions.length, 2);
      expect(result.transactions[0].amount, 1500000);
      expect(result.transactions[0].categoryName, 'Tagihan');
      expect(result.transactions[0].walletName, 'Bank');
      expect(result.transactions[1].amount, 30000);
      expect(result.transactions[1].categoryName, 'Transportasi');
      expect(result.transactions[1].merchant, 'pertamina');
    });

    test('7. detects internal transfer "Topup ewallet 200rb dari bank"', () {
      final result = parser.parse(
        rawInput: 'Topup ewallet 200rb dari bank',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.type, TransactionType.transfer);
      expect(tx.isInternalTransfer, isTrue);
      expect(tx.amount, 200000);
      expect(tx.walletName, 'Bank');
      expect(tx.destinationWalletName, 'E-Wallet');
    });

    test('8. detects internal transfer "Tarik tunai bank 500rb" (Bank -> Cash)', () {
      final result = parser.parse(
        rawInput: 'Tarik tunai bank 500rb',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.type, TransactionType.transfer);
      expect(tx.amount, 500000);
      expect(tx.walletName, 'Bank');
      expect(tx.destinationWalletName, 'Cash');
    });

    test('9. detects income "Gajian 7,5jt masuk bank"', () {
      final result = parser.parse(
        rawInput: 'Gajian 7,5jt masuk bank',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.type, TransactionType.income);
      expect(tx.amount, 7500000);
      expect(tx.categoryName, 'Gaji');
      expect(tx.walletName, 'Bank');
    });

    test('10. detects bonus income "Dapet bonus 500k"', () {
      final result = parser.parse(
        rawInput: 'Dapet bonus 500k',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.type, TransactionType.income);
      expect(tx.amount, 500000);
      expect(tx.categoryName, 'Bonus');
    });

    test('11. parses relative date "Kemarin makan bakso 22rb"', () {
      final result = parser.parse(
        rawInput: 'Kemarin makan bakso 22rb',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.amount, 22000);
      expect(tx.date.day, refDate.subtract(const Duration(days: 1)).day);
    });

    test('12. parses compound nominal "1jt 250rb" and Rp dot-formatted "Rp45.000"', () {
      final r1 = parser.parse(
        rawInput: 'Bayar listrik 1jt 250rb',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );
      expect(r1.transactions.first.amount, 1250000);
      expect(r1.transactions.first.categoryName, 'Tagihan');

      final r2 = parser.parse(
        rawInput: 'Makan warteg Rp45.000',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );
      expect(r2.transactions.first.amount, 45000);
      expect(r2.transactions.first.merchant, 'warteg');
    });

    test('13. prioritizes auto-learned merchant_rules over defaults', () {
      final belanjaCat = categories.firstWhere(
        (c) => c.name == 'Belanja' && c.type == CategoryType.expense,
      );
      final ewallet = wallets.firstWhere((w) => w.name == 'E-Wallet');

      final result = parser.parse(
        rawInput: 'Indomaret 42rb',
        wallets: wallets,
        categories: categories,
        merchantRules: [
          MerchantRule(
            id: 1,
            pattern: 'indomaret',
            categoryId: belanjaCat.id!,
            walletId: ewallet.id,
            usageCount: 3,
            updatedAt: refDate,
          ),
        ],
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.categoryName, 'Belanja');
      expect(tx.walletName, 'E-Wallet');
    });

    test('13b. still supports custom renamed wallets like BCA and GoPay', () {
      final customWallets = [
        wallets[0],
        wallets[1].copyWith(name: 'BCA'),
        wallets[2].copyWith(name: 'GoPay'),
      ];
      final result = parser.parse(
        rawInput: 'Topup gopay 200rb dari bca',
        wallets: customWallets,
        categories: categories,
        referenceDate: refDate,
      );

      final tx = result.transactions.first;
      expect(tx.type, TransactionType.transfer);
      expect(tx.walletName, 'BCA');
      expect(tx.destinationWalletName, 'GoPay');
    });

    test('14. returns unknown with helpful warning when no amount present', () {
      final result = parser.parse(
        rawInput: 'Halo catatkilat',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.unknown);
      expect(result.transactions, isEmpty);
      expect(result.warningMessage, isNotNull);
    });
  });

  group('LocalRegexParser - Finance Q&A', () {
    test('15. detects category spend query "bulan ini habis berapa buat jajan?"', () {
      final result = parser.parse(
        rawInput: 'bulan ini habis berapa buat jajan?',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.queryFinance);
      expect(result.query?.queryType, FinanceQueryType.categorySpend);
      expect(result.query?.categoryName, 'Jajan');
      expect(result.query?.timeframe, QueryTimeframe.thisMonth);
    });

    test('16. detects affordability query "aman gak beli sepatu 300rb?"', () {
      final result = parser.parse(
        rawInput: 'aman gak beli sepatu 300rb?',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.queryFinance);
      expect(result.query?.queryType, FinanceQueryType.affordabilityCheck);
      expect(result.query?.amountToCheck, 300000);
      expect(result.query?.itemName?.toLowerCase(), contains('sepatu'));
    });

    test('17. detects wallet balance query "saldo ewallet berapa?"', () {
      final result = parser.parse(
        rawInput: 'saldo ewallet berapa?',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );

      expect(result.intent, ParseIntent.queryFinance);
      expect(result.query?.queryType, FinanceQueryType.walletBalance);
      expect(result.query?.walletName, 'E-Wallet');
    });
  });

  group('AiParserService fallback behavior', () {
    test('18. falls back to LocalRegexParser when API_BASE_URL is empty or fails', () async {
      final offlineService = AiParserService(apiBaseUrl: '');
      final r1 = await offlineService.parse(
        rawInput: 'Jajan 15 ribu indomaret',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );
      expect(r1.source, ParseSource.localRegex);
      expect(r1.transactions.first.amount, 15000);

      // Simulate failing remote endpoint via Dio interceptor
      final failingDio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                ),
              );
            },
          ),
        );

      final failingService = AiParserService(
        dio: failingDio,
        apiBaseUrl: 'https://example.supabase.co',
      );
      final r2 = await failingService.parse(
        rawInput: 'Trasnfer ayah 1 juta',
        wallets: wallets,
        categories: categories,
        referenceDate: refDate,
      );
      expect(r2.source, ParseSource.localRegex);
      expect(r2.transactions.first.amount, 1000000);
      expect(r2.transactions.first.categoryName, 'Keluarga');
    });
  });
}
