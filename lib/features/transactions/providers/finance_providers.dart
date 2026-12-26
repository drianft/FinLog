import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/database/supabase_finance_repository.dart';
import 'package:finlog/core/database/web_local_finance_repository.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/safe_spend_calculator.dart';
import 'package:finlog/features/auth/providers/auth_providers.dart';
import 'package:finlog/features/insights/finance_qa_service.dart';
import 'package:finlog/features/parser/ai_parser_service.dart';
import 'package:finlog/features/parser/models/parse_models.dart';
import 'package:finlog/features/transactions/utils/edit_command_matcher.dart';
import 'package:finlog/features/transfer_data/excel_finance_service.dart';

final localDatabaseProvider = Provider<FinanceRepository>((ref) {
  final FinanceRepository repo =
      kIsWeb ? WebLocalFinanceRepository() : AppDatabase();
  ref.onDispose(repo.close);
  return repo;
});

final appDatabaseProvider = Provider<FinanceRepository>((ref) {
  final isCloud = ref.watch(supabaseInitializedProvider);
  final user = ref.watch(currentUserProvider);
  if (isCloud && user != null) {
    return SupabaseFinanceRepository(Supabase.instance.client);
  }
  return ref.watch(localDatabaseProvider);
});

final aiParserServiceProvider = Provider<AiParserService>((ref) {
  return AiParserService();
});

final financeQaServiceProvider = Provider<FinanceQaService>((ref) {
  return FinanceQaService(ref.watch(appDatabaseProvider));
});

enum HistoryDatePreset {
  all('Semua'),
  today('Hari ini'),
  yesterday('Kemarin'),
  last7Days('7 Hari'),
  thisMonth('Bulan ini'),
  specificDate('Pilih Tanggal');

  const HistoryDatePreset(this.label);

  final String label;
}

class TransactionFilter {
  const TransactionFilter({
    this.searchQuery = '',
    this.walletId,
    this.categoryId,
    this.type,
    this.datePreset = HistoryDatePreset.all,
    this.selectedDate,
  });

  final String searchQuery;
  final int? walletId;
  final int? categoryId;
  final TransactionType? type;
  final HistoryDatePreset datePreset;
  final DateTime? selectedDate;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      walletId != null ||
      categoryId != null ||
      type != null ||
      datePreset != HistoryDatePreset.all;

  TransactionFilter copyWith({
    String? searchQuery,
    int? walletId,
    bool clearWalletId = false,
    int? categoryId,
    bool clearCategoryId = false,
    TransactionType? type,
    bool clearType = false,
    HistoryDatePreset? datePreset,
    DateTime? selectedDate,
    bool clearSelectedDate = false,
  }) {
    return TransactionFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      type: clearType ? null : (type ?? this.type),
      datePreset: datePreset ?? this.datePreset,
      selectedDate:
          clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
    );
  }
}

class FilterController extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleWallet(int? walletId) {
    if (walletId == null || state.walletId == walletId) {
      state = state.copyWith(clearWalletId: true);
    } else {
      state = state.copyWith(walletId: walletId);
    }
  }

  void toggleCategory(int? categoryId) {
    if (categoryId == null || state.categoryId == categoryId) {
      state = state.copyWith(clearCategoryId: true);
    } else {
      state = state.copyWith(categoryId: categoryId);
    }
  }

  void toggleType(TransactionType? type) {
    if (type == null || state.type == type) {
      state = state.copyWith(clearType: true);
    } else {
      state = state.copyWith(type: type);
    }
  }

  void setDatePreset(HistoryDatePreset preset) {
    if (preset == HistoryDatePreset.all || state.datePreset == preset) {
      state = state.copyWith(
        datePreset: HistoryDatePreset.all,
        clearSelectedDate: true,
      );
    } else {
      state = state.copyWith(
        datePreset: preset,
        clearSelectedDate: preset != HistoryDatePreset.specificDate,
      );
    }
  }

  void setSpecificDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    state = state.copyWith(
      datePreset: HistoryDatePreset.specificDate,
      selectedDate: normalized,
    );
  }

  void clearAll() {
    state = const TransactionFilter();
  }
}

final transactionFilterProvider =
    NotifierProvider<FilterController, TransactionFilter>(FilterController.new);

class FinanceState {
  const FinanceState({
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.merchantRules,
    required this.budgetSettings,
    required this.safeSpend,
    required this.spentThisMonth,
    required this.incomeThisMonth,
    required this.spentToday,
    required this.summaryMonth,
    required this.summaryMonthExpense,
    required this.summaryMonthIncome,
    required this.monthlyBreakdown,
    required this.budgetEvaluation,
    required this.summaryEvaluation,
  });

  final List<Wallet> wallets;
  final List<Category> categories;
  final List<TransactionModel> transactions;
  final List<MerchantRule> merchantRules;
  final BudgetSettings budgetSettings;
  final SafeSpendSnapshot safeSpend;
  final int spentThisMonth;
  final int incomeThisMonth;
  final int spentToday;
  final DateTime summaryMonth;
  final int summaryMonthExpense;
  final int summaryMonthIncome;
  final List<CategoryBreakdown> monthlyBreakdown;
  final BudgetEvaluation budgetEvaluation;
  final BudgetEvaluation summaryEvaluation;

  int get totalBalance => wallets.fold(0, (sum, w) => sum + w.balance);

  Wallet? walletById(int? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  Category? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Category> categoriesFor(TransactionType type) {
    final target = type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    return categories.where((c) => c.type == target).toList();
  }
}

class SaveDraftsResult {
  const SaveDraftsResult({
    required this.savedIds,
    required this.learnedRules,
  });

  final List<int> savedIds;
  final List<String> learnedRules;
}

class BulkEditResult {
  const BulkEditResult({
    required this.previousSnapshots,
    required this.affectedCount,
    required this.action,
    this.learnedRule,
  });

  final List<TransactionModel> previousSnapshots;
  final int affectedCount;
  final EditActionType action;
  final String? learnedRule;
}

class ImportExecutionResult {
  const ImportExecutionResult({
    required this.importedIds,
    required this.createdCategoriesCount,
    this.createdWalletsCount = 0,
    this.transferCount = 0,
  });

  final List<int> importedIds;
  final int createdCategoriesCount;
  final int createdWalletsCount;
  final int transferCount;

  int get importedCount => importedIds.length;
}

class FinanceController extends AsyncNotifier<FinanceState> {
  DateTime _summaryMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Future<FinanceState> build() async {
    ref.watch(appDatabaseProvider);
    return _loadState();
  }

  Future<FinanceState> _loadState() async {
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final startOfPrevMonth = DateTime(now.year, now.month - 1, 1);
    final endOfPrevMonth = DateTime(now.year, now.month, 0, 23, 59, 59, 999);

    final summaryStart = DateTime(_summaryMonth.year, _summaryMonth.month, 1);
    final summaryEnd = DateTime(
      _summaryMonth.year,
      _summaryMonth.month + 1,
      0,
      23,
      59,
      59,
      999,
    );

    final results = await Future.wait<dynamic>([
      db.getWallets(),
      db.getCategories(),
      db.getTransactions(),
      db.getMerchantRules(),
      db.getBudgetSettings(),
      db.sumTransactions(
        type: TransactionType.expense,
        startDate: startOfMonth,
        endDate: endOfToday,
      ),
      db.sumTransactions(
        type: TransactionType.income,
        startDate: startOfMonth,
        endDate: endOfToday,
      ),
      db.sumTransactions(
        type: TransactionType.expense,
        startDate: startOfToday,
        endDate: endOfToday,
      ),
      db.sumTransactions(
        type: TransactionType.expense,
        startDate: summaryStart,
        endDate: summaryEnd,
      ),
      db.sumTransactions(
        type: TransactionType.income,
        startDate: summaryStart,
        endDate: summaryEnd,
      ),
      db.getExpenseBreakdown(startDate: summaryStart, endDate: summaryEnd),
      db.getExpenseBreakdown(startDate: startOfMonth, endDate: endOfToday),
      db.sumTransactions(
        type: TransactionType.income,
        startDate: startOfPrevMonth,
        endDate: endOfPrevMonth,
      ),
      db.sumTransactions(
        type: TransactionType.expense,
        startDate: startOfPrevMonth,
        endDate: endOfPrevMonth,
      ),
      db.getExpenseBreakdown(
        startDate: startOfPrevMonth,
        endDate: endOfPrevMonth,
      ),
    ]);

    final wallets = results[0] as List<Wallet>;
    final categories = results[1] as List<Category>;
    final transactions = results[2] as List<TransactionModel>;
    final merchantRules = results[3] as List<MerchantRule>;
    final budgetSettings = results[4] as BudgetSettings;
    final spentThisMonth = results[5] as int;
    final incomeThisMonth = results[6] as int;
    final spentToday = results[7] as int;
    final summaryMonthExpense = results[8] as int;
    final summaryMonthIncome = results[9] as int;
    final monthlyBreakdown = results[10] as List<CategoryBreakdown>;
    final thisMonthBreakdown = results[11] as List<CategoryBreakdown>;
    final prevMonthIncome = results[12] as int;
    final prevMonthExpense = results[13] as int;
    final prevMonthBreakdown = results[14] as List<CategoryBreakdown>;

    final catNameById = {
      for (final c in categories)
        if (c.id != null) c.id!: c.name,
    };
    final fixedBillsSpentThisMonth = thisMonthBreakdown
        .where((b) => BudgetEvaluator.isFixedObligationCategory(b.category.name))
        .fold<int>(0, (sum, b) => sum + b.totalAmount);
    final fixedBillsSpentToday = transactions
        .where(
          (tx) =>
              tx.type == TransactionType.expense &&
              !tx.transactionDate.isBefore(startOfToday) &&
              !tx.transactionDate.isAfter(endOfToday) &&
              BudgetEvaluator.isFixedObligationCategory(
                catNameById[tx.categoryId] ?? '',
              ),
        )
        .fold<int>(0, (sum, tx) => sum + tx.amount);

    final safeSpend = SafeSpendCalculator.calculate(
      settings: budgetSettings,
      spentThisMonth: spentThisMonth,
      spentToday: spentToday,
      fixedBillsSpentThisMonth: fixedBillsSpentThisMonth,
      fixedBillsSpentToday: fixedBillsSpentToday,
      now: now,
    );

    final usePrevMonthBaseline = incomeThisMonth == 0 &&
        spentThisMonth == 0 &&
        (prevMonthIncome > 0 || prevMonthExpense > 0);

    final budgetEvaluation = BudgetEvaluator.evaluate(
      periodMonth: usePrevMonthBaseline ? startOfPrevMonth : startOfMonth,
      totalIncome: usePrevMonthBaseline ? prevMonthIncome : incomeThisMonth,
      totalExpense: usePrevMonthBaseline ? prevMonthExpense : spentThisMonth,
      breakdown: usePrevMonthBaseline ? prevMonthBreakdown : thisMonthBreakdown,
      currentSettings: budgetSettings,
    );

    final summaryEvaluation = BudgetEvaluator.evaluate(
      periodMonth: _summaryMonth,
      totalIncome: summaryMonthIncome,
      totalExpense: summaryMonthExpense,
      breakdown: monthlyBreakdown,
      currentSettings: budgetSettings,
    );

    return FinanceState(
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      merchantRules: merchantRules,
      budgetSettings: budgetSettings,
      safeSpend: safeSpend,
      spentThisMonth: spentThisMonth,
      incomeThisMonth: incomeThisMonth,
      spentToday: spentToday,
      summaryMonth: _summaryMonth,
      summaryMonthExpense: summaryMonthExpense,
      summaryMonthIncome: summaryMonthIncome,
      monthlyBreakdown: monthlyBreakdown,
      budgetEvaluation: budgetEvaluation,
      summaryEvaluation: summaryEvaluation,
    );
  }

  Future<void> refresh() async {
    state = AsyncData(await _loadState());
  }

  Future<void> changeSummaryMonth(int deltaMonths) async {
    _summaryMonth = DateTime(_summaryMonth.year, _summaryMonth.month + deltaMonths);
    await refresh();
  }

  Future<SaveDraftsResult> saveParsedTransactions(
    List<ParsedTransaction> drafts, {
    String? rawInput,
  }) async {
    final current = state.value ?? await _loadState();
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now();

    final toInsert = <TransactionModel>[];
    final learnedRules = <String>[];

    for (final draft in drafts) {
      if (draft.amount <= 0) continue;

      final sourceWallet = _resolveWallet(draft.walletName, current.wallets);
      Wallet? destWallet;
      if (draft.type == TransactionType.transfer) {
        destWallet = draft.destinationWalletName != null
            ? _resolveWallet(draft.destinationWalletName!, current.wallets)
            : current.wallets
                .where((w) => w.id != sourceWallet.id)
                .firstOrNull;
      }

      int? categoryId;
      Category? resolvedCategory;
      if (draft.type != TransactionType.transfer) {
        resolvedCategory =
            _resolveCategory(draft.categoryName, draft.type, current.categories);
        categoryId = resolvedCategory?.id;
      }

      toInsert.add(
        TransactionModel(
          type: draft.type,
          amount: draft.amount,
          categoryId: categoryId,
          walletId: sourceWallet.id!,
          destinationWalletId: destWallet?.id,
          merchant: draft.merchant,
          note: draft.note.isNotEmpty
              ? draft.note
              : (resolvedCategory?.name ?? draft.type.label),
          transactionDate: draft.date,
          createdAt: now,
          rawInput: rawInput,
        ),
      );

      // Auto-learn merchant rule if user corrected category on a merchant
      final pattern = _deriveLearnPattern(draft);
      if (draft.type != TransactionType.transfer &&
          pattern != null &&
          resolvedCategory != null &&
          draft.originalCategoryName != null &&
          draft.categoryName != null &&
          draft.originalCategoryName!.toLowerCase() !=
              draft.categoryName!.toLowerCase()) {
        await db.upsertMerchantRule(
          pattern: pattern,
          categoryId: resolvedCategory.id!,
          walletId: sourceWallet.id,
        );
        learnedRules.add('$pattern → ${resolvedCategory.name}');
      }
    }

    final saved = await db.insertTransactions(toInsert);
    await refresh();

    return SaveDraftsResult(
      savedIds: saved.map((e) => e.id!).toList(),
      learnedRules: learnedRules,
    );
  }

  String? _deriveLearnPattern(ParsedTransaction draft) {
    if (draft.merchant != null && draft.merchant!.trim().length >= 2) {
      return draft.merchant!.trim().toLowerCase();
    }
    // Extract a clean word from note if merchant wasn't explicitly detected
    final cleaned = draft.note
        .toLowerCase()
        .replaceAll(RegExp(r'\b\d+(?:[.,]\d+)?\s*(?:rb|ribu|k|jt|juta)?\b'), '')
        .replaceAll(RegExp(r'[^a-z\s]'), ' ')
        .trim();
    final stopWords = {
      'beli',
      'bayar',
      'jajan',
      'makan',
      'minum',
      'pakai',
      'pake',
      'via',
      'dari',
      'ke',
      'di',
      'cash',
      'bank',
      'ewallet',
      'bca',
      'gopay',
      'kemarin',
      'hari',
      'ini',
      'sama',
      'buat',
      'untuk',
    };
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3 && !stopWords.contains(w))
        .toList();
    return tokens.isNotEmpty ? tokens.first : null;
  }

  Wallet _resolveWallet(String name, List<Wallet> wallets) {
    final exact = wallets
        .where((w) => w.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    return exact ?? wallets.first;
  }

  Category? _resolveCategory(
    String? name,
    TransactionType txType,
    List<Category> categories,
  ) {
    final catType = txType == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final scoped = categories.where((c) => c.type == catType).toList();
    if (name != null) {
      final exact = scoped
          .where((c) => c.name.toLowerCase() == name.toLowerCase())
          .firstOrNull;
      if (exact != null) return exact;
    }
    return scoped.lastOrNull;
  }

  Future<void> undoTransactions(List<int> ids) async {
    final db = ref.read(appDatabaseProvider);
    await db.deleteTransactions(ids);
    await refresh();
  }

  Future<TransactionModel?> deleteTransaction(int id) async {
    final db = ref.read(appDatabaseProvider);
    final deleted = await db.deleteTransaction(id);
    await refresh();
    return deleted;
  }

  Future<void> restoreTransaction(TransactionModel tx) async {
    final db = ref.read(appDatabaseProvider);
    await db.insertTransaction(
      TransactionModel(
        type: tx.type,
        amount: tx.amount,
        categoryId: tx.categoryId,
        walletId: tx.walletId,
        destinationWalletId: tx.destinationWalletId,
        merchant: tx.merchant,
        note: tx.note,
        transactionDate: tx.transactionDate,
        createdAt: tx.createdAt,
        rawInput: tx.rawInput,
      ),
    );
    await refresh();
  }

  Future<void> updateTransaction(TransactionModel tx) async {
    final db = ref.read(appDatabaseProvider);
    await db.updateTransaction(tx);
    await refresh();
  }

  Future<BulkEditResult> executeBulkEdit(
    EditCommand command, {
    DateTime? now,
  }) async {
    final current = state.value ?? await future;
    final previews = EditCommandMatcher.preview(command, current, now: now);
    if (previews.isEmpty) {
      return BulkEditResult(
        previousSnapshots: const [],
        affectedCount: 0,
        action: command.action,
      );
    }

    final db = ref.read(appDatabaseProvider);
    final previousSnapshots = previews.map((p) => p.before).toList();
    String? learnedRule;

    if (command.action == EditActionType.delete) {
      final ids = previousSnapshots
          .map((t) => t.id)
          .whereType<int>()
          .toList();
      await db.deleteTransactions(ids);
    } else {
      final updatedList = previews.map((p) => p.after).toList();
      await db.updateTransactions(updatedList);

      // Auto-learn merchant rule if user corrected category by keyword
      final kw = command.filterKeyword?.trim().toLowerCase();
      if (kw != null &&
          kw.length >= 2 &&
          command.newCategoryName != null &&
          command.newType != TransactionType.transfer) {
        final cat = EditCommandMatcher.resolveCategory(
          command.newCategoryName,
          current.categories,
          forType: command.newType,
        );
        final wallet = command.newWalletName != null
            ? EditCommandMatcher.resolveWallet(
                command.newWalletName,
                current.wallets,
              )
            : null;
        if (cat?.id != null) {
          await db.upsertMerchantRule(
            pattern: kw,
            categoryId: cat!.id!,
            walletId: wallet?.id,
          );
          learnedRule = '$kw → ${cat.name}';
        }
      }
    }

    await refresh();
    return BulkEditResult(
      previousSnapshots: previousSnapshots,
      affectedCount: previousSnapshots.length,
      action: command.action,
      learnedRule: learnedRule,
    );
  }

  Future<void> undoBulkEdit(BulkEditResult result) async {
    if (result.previousSnapshots.isEmpty) return;
    final db = ref.read(appDatabaseProvider);

    if (result.action == EditActionType.update) {
      await db.updateTransactions(result.previousSnapshots);
    } else {
      final toRestore = result.previousSnapshots
          .map(
            (tx) => TransactionModel(
              type: tx.type,
              amount: tx.amount,
              categoryId: tx.categoryId,
              walletId: tx.walletId,
              destinationWalletId: tx.destinationWalletId,
              merchant: tx.merchant,
              note: tx.note,
              transactionDate: tx.transactionDate,
              createdAt: tx.createdAt,
              rawInput: tx.rawInput,
            ),
          )
          .toList();
      await db.insertTransactions(toRestore);
    }

    await refresh();
  }

  Future<void> saveBudgetSettings(BudgetSettings settings) async {
    final db = ref.read(appDatabaseProvider);
    await db.saveBudgetSettings(settings);
    await refresh();
  }

  Future<void> addWallet({
    required String name,
    required WalletType type,
    required int balance,
    required String iconName,
    required int colorHex,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await db.insertWallet(
      Wallet(
        name: name.trim(),
        type: type,
        balance: balance,
        iconName: iconName,
        colorHex: colorHex,
        createdAt: DateTime.now(),
      ),
    );
    await refresh();
  }

  Future<void> updateWallet(Wallet wallet) async {
    final db = ref.read(appDatabaseProvider);
    await db.updateWallet(wallet);
    await refresh();
  }

  Future<bool> deleteWallet(int walletId) async {
    final db = ref.read(appDatabaseProvider);
    try {
      await db.deleteWallet(walletId);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> deleteMerchantRule(int ruleId) async {
    final db = ref.read(appDatabaseProvider);
    await db.deleteMerchantRule(ruleId);
    await refresh();
  }

  Future<void> clearAllTransactions({bool resetWalletBalances = false}) async {
    final db = ref.read(appDatabaseProvider);
    await db.clearAllTransactions(resetWalletBalances: resetWalletBalances);
    ref.read(transactionFilterProvider.notifier).clearAll();
    ref.read(chatControllerProvider.notifier).clearDrafts();
    ref.read(chatControllerProvider.notifier).clearPendingEdit();
    await refresh();
  }

  Future<void> resetAllData() async {
    final db = ref.read(appDatabaseProvider);
    await db.resetAllData();
    ref.read(transactionFilterProvider.notifier).clearAll();
    ref.read(chatControllerProvider.notifier).clearDrafts();
    ref.read(chatControllerProvider.notifier).clearPendingEdit();
    await refresh();
  }

  /// Bulk-imports parsed Excel/CSV rows into the active repository (Supabase Cloud
  /// or local DB), optionally auto-creating missing Excel categories and
  /// converting detected wallet movements into internal `transfer` entries.
  Future<ImportExecutionResult> importExcelRows({
    required List<ImportedTransactionRow> rows,
    required int defaultWalletId,
    required ImportCategoryMode categoryMode,
    bool treatDetectedTransfersAsTransfer = true,
  }) async {
    if (rows.isEmpty) {
      return const ImportExecutionResult(
        importedIds: [],
        createdCategoriesCount: 0,
      );
    }

    final current = state.value ?? await _loadState();
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now();

    final wallets = [...current.wallets];
    final categories = [...current.categories];
    var createdCategoriesCount = 0;
    var createdWalletsCount = 0;
    var transferCount = 0;

    final toInsert = <TransactionModel>[];

    Future<Wallet> ensureWalletByName(String name) async {
      final clean = name.trim();
      final existing = wallets
          .where((w) => w.name.toLowerCase() == clean.toLowerCase())
          .firstOrNull;
      if (existing != null) return existing;

      final walletType = _inferWalletType(clean);
      final created = await db.insertWallet(
        Wallet(
          name: clean,
          type: walletType,
          balance: 0,
          iconName: switch (walletType) {
            WalletType.cash => 'payments',
            WalletType.bank => 'account_balance',
            WalletType.ewallet => 'account_balance_wallet',
          },
          colorHex: _colorForImportedWallet(clean, walletType),
          createdAt: now,
        ),
      );
      wallets.add(created);
      createdWalletsCount++;
      return created;
    }

    for (final row in rows) {
      if (row.amount <= 0) continue;

      final explicitSourceName = row.walletName?.trim();
      var wallet = (explicitSourceName != null && explicitSourceName.isNotEmpty)
          ? await ensureWalletByName(explicitSourceName)
          : wallets.firstWhere(
              (w) => w.id == defaultWalletId,
              orElse: () => wallets.first,
            );

      final isInternalTransfer =
          row.type == TransactionType.transfer && treatDetectedTransfersAsTransfer;

      if (isInternalTransfer) {
        Wallet? destWallet;
        final destName = row.destinationWalletName?.trim();
        if (destName != null && destName.isNotEmpty) {
          destWallet = await ensureWalletByName(destName);
        }
        // If no explicit source wallet was in the file and the default wallet
        // collides with the destination (e.g. default Cash on a "Tarik Tunai"),
        // fall back to a Bank wallet as source so funds move Bank -> Cash.
        if (destWallet != null && destWallet.id == wallet.id) {
          if (explicitSourceName == null || explicitSourceName.isEmpty) {
            final bankFallback = wallets
                .where(
                  (w) => w.type == WalletType.bank && w.id != destWallet!.id,
                )
                .firstOrNull;
            if (bankFallback != null) {
              wallet = bankFallback;
            } else {
              destWallet = null;
            }
          } else {
            destWallet = null;
          }
        }

        transferCount++;
        toInsert.add(
          TransactionModel(
            type: TransactionType.transfer,
            amount: row.amount,
            categoryId: null,
            walletId: wallet.id!,
            destinationWalletId: destWallet?.id,
            note: row.combinedNote,
            transactionDate: row.date,
            createdAt: now,
            rawInput: 'Import Excel (${row.sourceSheet})',
          ),
        );
        continue;
      }

      final effectiveType = row.type == TransactionType.transfer
          ? TransactionType.expense
          : row.type;

      final resolvedCatName = ExcelFinanceService.resolveCategoryName(
        rawCategory: row.rawCategory,
        type: effectiveType,
        mode: categoryMode,
      );

      final targetCatType = effectiveType == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;

      var category = categories
          .where(
            (c) =>
                c.type == targetCatType &&
                c.name.toLowerCase() == resolvedCatName.toLowerCase(),
          )
          .firstOrNull;

      if (category == null && categoryMode == ImportCategoryMode.preserveExcel) {
        category = await db.insertCategory(
          Category(
            name: resolvedCatName,
            type: targetCatType,
            iconName: _iconForImportedCategory(resolvedCatName, targetCatType),
            colorHex: _colorForImportedCategory(resolvedCatName, targetCatType),
            isSystem: false,
          ),
        );
        categories.add(category);
        createdCategoriesCount++;
      }

      category ??= _resolveCategory(resolvedCatName, effectiveType, categories);

      toInsert.add(
        TransactionModel(
          type: effectiveType,
          amount: row.amount,
          categoryId: category?.id,
          walletId: wallet.id!,
          note: row.combinedNote,
          transactionDate: row.date,
          createdAt: now,
          rawInput: 'Import Excel (${row.sourceSheet})',
        ),
      );
    }

    // Insert in chunks of 100 for reliable batching on Supabase & SQLite
    final savedIds = <int>[];
    const chunkSize = 100;
    for (var i = 0; i < toInsert.length; i += chunkSize) {
      final end =
          (i + chunkSize < toInsert.length) ? i + chunkSize : toInsert.length;
      final inserted = await db.insertTransactions(toInsert.sublist(i, end));
      for (final tx in inserted) {
        if (tx.id != null) savedIds.add(tx.id!);
      }
    }

    await refresh();
    return ImportExecutionResult(
      importedIds: savedIds,
      createdCategoriesCount: createdCategoriesCount,
      createdWalletsCount: createdWalletsCount,
      transferCount: transferCount,
    );
  }

  WalletType _inferWalletType(String name) {
    final lower = name.toLowerCase();
    if (lower == 'cash' || lower == 'tunai') return WalletType.cash;
    if (lower.contains('bank') ||
        lower == 'bca' ||
        lower == 'mandiri' ||
        lower == 'bri' ||
        lower == 'bni' ||
        lower == 'bsi' ||
        lower == 'jago' ||
        lower == 'blu' ||
        lower == 'cimb' ||
        lower == 'permata') {
      return WalletType.bank;
    }
    return WalletType.ewallet;
  }

  int _colorForImportedWallet(String name, WalletType type) {
    final lower = name.toLowerCase();
    if (lower.contains('seabank')) return 0xFFEA580C;
    if (lower == 'dana') return 0xFF0284C7;
    if (lower == 'ovo') return 0xFF7C3AED;
    if (lower == 'shopeepay') return 0xFFDC2626;
    return switch (type) {
      WalletType.cash => 0xFF0F766E,
      WalletType.bank => 0xFF1D4ED8,
      WalletType.ewallet => 0xFF0284C7,
    };
  }

  String _iconForImportedCategory(String name, CategoryType type) {
    final lower = name.toLowerCase();
    if (type == CategoryType.income) {
      if (lower.contains('gaji') || lower.contains('bulanan') || lower.contains('rutin')) {
        return 'work';
      }
      if (lower.contains('bonus') || lower.contains('thr')) {
        return 'card_giftcard';
      }
      return 'add_circle';
    }
    if (lower.contains('makan') || lower.contains('minum')) return 'restaurant';
    if (lower.contains('jajan') || lower.contains('hiburan') || lower.contains('game')) {
      return 'local_cafe';
    }
    if (lower.contains('transport') || lower.contains('bensin')) {
      return 'directions_car';
    }
    if (lower.contains('tagihan') ||
        lower.contains('utilitas') ||
        lower.contains('internet') ||
        lower.contains('utang')) {
      return 'receipt_long';
    }
    if (lower.contains('keluarga')) return 'family_restroom';
    if (lower.contains('transfer') || lower.contains('top-up') || lower.contains('tarik')) {
      return 'account_balance_wallet';
    }
    if (lower.contains('rumah') || lower.contains('belanja') || lower.contains('perawatan')) {
      return 'shopping_bag';
    }
    return 'more_horiz';
  }

  int _colorForImportedCategory(String name, CategoryType type) {
    if (type == CategoryType.income) return 0xFF059669;
    const palette = [
      0xFF0F766E,
      0xFF2563EB,
      0xFF9333EA,
      0xFFEA580C,
      0xFFD97706,
      0xFFDB2777,
      0xFF0284C7,
      0xFFDC2626,
      0xFF4F46E5,
      0xFF0D9488,
    ];
    final hash = name.toLowerCase().codeUnits.fold<int>(0, (s, c) => s + c);
    return palette[hash % palette.length];
  }
}

final financeControllerProvider =
    AsyncNotifierProvider<FinanceController, FinanceState>(
  FinanceController.new,
);

// -----------------------------------------------------------------------------
// Filtered Transactions Selector
// -----------------------------------------------------------------------------

final filteredTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final finance = ref.watch(financeControllerProvider).value;
  final filter = ref.watch(transactionFilterProvider);
  if (finance == null) return const [];

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

  bool matchesDate(DateTime dt) {
    final day = DateTime(dt.year, dt.month, dt.day);
    switch (filter.datePreset) {
      case HistoryDatePreset.all:
        return true;
      case HistoryDatePreset.today:
        return day == todayStart;
      case HistoryDatePreset.yesterday:
        return day == todayStart.subtract(const Duration(days: 1));
      case HistoryDatePreset.last7Days:
        final start = todayStart.subtract(const Duration(days: 6));
        return !day.isBefore(start) && !dt.isAfter(todayEnd);
      case HistoryDatePreset.thisMonth:
        return dt.year == now.year && dt.month == now.month;
      case HistoryDatePreset.specificDate:
        final picked = filter.selectedDate;
        if (picked == null) return true;
        return dt.year == picked.year &&
            dt.month == picked.month &&
            dt.day == picked.day;
    }
  }

  return finance.transactions.where((tx) {
    if (!matchesDate(tx.transactionDate)) {
      return false;
    }
    if (filter.walletId != null &&
        tx.walletId != filter.walletId &&
        tx.destinationWalletId != filter.walletId) {
      return false;
    }
    if (filter.categoryId != null && tx.categoryId != filter.categoryId) {
      return false;
    }
    if (filter.type != null && tx.type != filter.type) {
      return false;
    }
    if (filter.searchQuery.trim().isNotEmpty) {
      final q = filter.searchQuery.trim().toLowerCase();
      final catName = finance.categoryById(tx.categoryId)?.name.toLowerCase() ?? '';
      final walletName = finance.walletById(tx.walletId)?.name.toLowerCase() ?? '';
      final matches = tx.note.toLowerCase().contains(q) ||
          (tx.merchant?.toLowerCase().contains(q) ?? false) ||
          catName.contains(q) ||
          walletName.contains(q);
      if (!matches) return false;
    }
    return true;
  }).toList();
});

// -----------------------------------------------------------------------------
// Chat Input, Pending Confirmation Drafts & Q&A Bubbles Controller
// -----------------------------------------------------------------------------

class ChatState {
  const ChatState({
    this.isParsing = false,
    this.isApplyingEdit = false,
    this.pendingDrafts = const [],
    this.pendingRawInput,
    this.pendingSource,
    this.pendingEditCommand,
    this.pendingEditSource,
    this.warningMessage,
    this.qaMessages = const [],
  });

  final bool isParsing;
  final bool isApplyingEdit;
  final List<ParsedTransaction> pendingDrafts;
  final String? pendingRawInput;
  final ParseSource? pendingSource;
  final EditCommand? pendingEditCommand;
  final ParseSource? pendingEditSource;
  final String? warningMessage;
  final List<QaAnswer> qaMessages;

  bool get hasPendingDrafts => pendingDrafts.isNotEmpty;
  bool get hasPendingEdit => pendingEditCommand != null;

  ChatState copyWith({
    bool? isParsing,
    bool? isApplyingEdit,
    List<ParsedTransaction>? pendingDrafts,
    String? pendingRawInput,
    bool clearPendingRawInput = false,
    ParseSource? pendingSource,
    bool clearPendingSource = false,
    EditCommand? pendingEditCommand,
    bool clearPendingEditCommand = false,
    ParseSource? pendingEditSource,
    bool clearPendingEditSource = false,
    String? warningMessage,
    bool clearWarningMessage = false,
    List<QaAnswer>? qaMessages,
  }) {
    return ChatState(
      isParsing: isParsing ?? this.isParsing,
      isApplyingEdit: isApplyingEdit ?? this.isApplyingEdit,
      pendingDrafts: pendingDrafts ?? this.pendingDrafts,
      pendingRawInput:
          clearPendingRawInput ? null : (pendingRawInput ?? this.pendingRawInput),
      pendingSource:
          clearPendingSource ? null : (pendingSource ?? this.pendingSource),
      pendingEditCommand: clearPendingEditCommand
          ? null
          : (pendingEditCommand ?? this.pendingEditCommand),
      pendingEditSource: clearPendingEditSource
          ? null
          : (pendingEditSource ?? this.pendingEditSource),
      warningMessage:
          clearWarningMessage ? null : (warningMessage ?? this.warningMessage),
      qaMessages: qaMessages ?? this.qaMessages,
    );
  }
}

class ChatController extends Notifier<ChatState> {
  @override
  ChatState build() => const ChatState();

  Future<void> submitInput(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final finance = ref.read(financeControllerProvider).value;
    if (finance == null) return;

    state = state.copyWith(isParsing: true, clearWarningMessage: true);

    try {
      final parser = ref.read(aiParserServiceProvider);
      final result = await parser.parse(
        rawInput: trimmed,
        wallets: finance.wallets,
        categories: finance.categories,
        merchantRules: finance.merchantRules,
      );

      if (result.isEdit && result.editCommand != null) {
        state = state.copyWith(
          isParsing: false,
          pendingDrafts: const [],
          clearPendingRawInput: true,
          clearPendingSource: true,
          pendingEditCommand: result.editCommand,
          pendingEditSource: result.source,
          clearWarningMessage: true,
        );
        return;
      }

      if (result.isQuery && result.query != null) {
        final qaService = ref.read(financeQaServiceProvider);
        final answer = await qaService.answer(result.query!);
        state = state.copyWith(
          isParsing: false,
          qaMessages: [answer, ...state.qaMessages.take(4)],
          clearWarningMessage: true,
        );
        return;
      }

      if (result.hasTransactions) {
        state = state.copyWith(
          isParsing: false,
          pendingDrafts: result.transactions,
          pendingRawInput: trimmed,
          pendingSource: result.source,
          clearPendingEditCommand: true,
          clearPendingEditSource: true,
          clearWarningMessage: true,
        );
        return;
      }

      state = state.copyWith(
        isParsing: false,
        warningMessage: result.warningMessage ??
            'Belum bisa memahami pesan ini. Coba: "Jajan 15 ribu indomaret" atau "Ubah transaksi dari cash ke Bank".',
      );
    } catch (_) {
      state = state.copyWith(
        isParsing: false,
        warningMessage: 'Terjadi kendala saat memproses input. Coba lagi.',
      );
    }
  }

  void updatePendingEdit(EditCommand updated) {
    state = state.copyWith(pendingEditCommand: updated);
  }

  void setApplyingEdit(bool applying) {
    state = state.copyWith(isApplyingEdit: applying);
  }

  void clearPendingEdit() {
    state = state.copyWith(
      isApplyingEdit: false,
      clearPendingEditCommand: true,
      clearPendingEditSource: true,
      clearWarningMessage: true,
    );
  }

  void updateDraft(int index, ParsedTransaction updated) {
    if (index < 0 || index >= state.pendingDrafts.length) return;
    final next = [...state.pendingDrafts];
    next[index] = updated;
    state = state.copyWith(pendingDrafts: next);
  }

  void removeDraft(int index) {
    if (index < 0 || index >= state.pendingDrafts.length) return;
    final next = [...state.pendingDrafts]..removeAt(index);
    state = state.copyWith(
      pendingDrafts: next,
      clearPendingRawInput: next.isEmpty,
      clearPendingSource: next.isEmpty,
    );
  }

  void clearDrafts() {
    state = state.copyWith(
      pendingDrafts: const [],
      clearPendingRawInput: true,
      clearPendingSource: true,
      clearWarningMessage: true,
    );
  }

  void dismissWarning() {
    state = state.copyWith(clearWarningMessage: true);
  }

  void dismissQaAt(int index) {
    if (index < 0 || index >= state.qaMessages.length) return;
    final next = [...state.qaMessages]..removeAt(index);
    state = state.copyWith(qaMessages: next);
  }
}

final chatControllerProvider =
    NotifierProvider<ChatController, ChatState>(ChatController.new);
