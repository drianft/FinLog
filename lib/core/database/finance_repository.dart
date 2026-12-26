import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.totalAmount,
    required this.transactionCount,
  });

  final Category category;
  final int totalAmount;
  final int transactionCount;
}

abstract class FinanceRepository {
  Future<void> close();

  // Wallets
  Future<List<Wallet>> getWallets();
  Future<Wallet> insertWallet(Wallet wallet);
  Future<void> updateWallet(Wallet wallet);
  Future<void> deleteWallet(int walletId);

  // Categories
  Future<List<Category>> getCategories({CategoryType? type});
  Future<Category> insertCategory(Category category);

  // Transactions
  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? walletId,
    int? categoryId,
    TransactionType? type,
    String? searchQuery,
    int? limit,
  });
  Future<TransactionModel> insertTransaction(TransactionModel tx);
  Future<List<TransactionModel>> insertTransactions(
    List<TransactionModel> items,
  );
  Future<void> updateTransaction(TransactionModel updated);
  Future<void> updateTransactions(List<TransactionModel> items);
  Future<TransactionModel?> deleteTransaction(int id);
  Future<void> deleteTransactions(List<int> ids);
  Future<void> clearAllTransactions({bool resetWalletBalances = false});
  Future<void> resetAllData();

  // Merchant Rules
  Future<List<MerchantRule>> getMerchantRules();
  Future<void> upsertMerchantRule({
    required String pattern,
    required int categoryId,
    int? walletId,
  });
  Future<void> deleteMerchantRule(int id);

  // Budget Settings
  Future<BudgetSettings> getBudgetSettings();
  Future<void> saveBudgetSettings(BudgetSettings settings);

  // Analytics & Q&A Aggregations
  Future<int> sumTransactions({
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
    int? walletId,
  });
  Future<int> countTransactions({
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
  });
  Future<List<CategoryBreakdown>> getExpenseBreakdown({
    required DateTime startDate,
    required DateTime endDate,
  });
}
