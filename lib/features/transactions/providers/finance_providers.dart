import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/database/supabase_finance_repository.dart';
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

final localDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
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

class TransactionFilter {
  const TransactionFilter({
    this.searchQuery = '',
    this.walletId,
    this.categoryId,
    this.type,
  });

  final String searchQuery;
  final int? walletId;
  final int? categoryId;
  final TransactionType? type;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      walletId != null ||
      categoryId != null ||
      type != null;

  TransactionFilter copyWith({
    String? searchQuery,
    int? walletId,
    bool clearWalletId = false,
    int? categoryId,
    bool clearCategoryId = false,
    TransactionType? type,
    bool clearType = false,
  }) {
    return TransactionFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      type: clearType ? null : (type ?? this.type),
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

    final safeSpend = SafeSpendCalculator.calculate(
      settings: budgetSettings,
      spentThisMonth: spentThisMonth,
      spentToday: spentToday,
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

  return finance.transactions.where((tx) {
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
    this.pendingDrafts = const [],
    this.pendingRawInput,
    this.pendingSource,
    this.warningMessage,
    this.qaMessages = const [],
  });

  final bool isParsing;
  final List<ParsedTransaction> pendingDrafts;
  final String? pendingRawInput;
  final ParseSource? pendingSource;
  final String? warningMessage;
  final List<QaAnswer> qaMessages;

  bool get hasPendingDrafts => pendingDrafts.isNotEmpty;

  ChatState copyWith({
    bool? isParsing,
    List<ParsedTransaction>? pendingDrafts,
    String? pendingRawInput,
    bool clearPendingRawInput = false,
    ParseSource? pendingSource,
    bool clearPendingSource = false,
    String? warningMessage,
    bool clearWarningMessage = false,
    List<QaAnswer>? qaMessages,
  }) {
    return ChatState(
      isParsing: isParsing ?? this.isParsing,
      pendingDrafts: pendingDrafts ?? this.pendingDrafts,
      pendingRawInput:
          clearPendingRawInput ? null : (pendingRawInput ?? this.pendingRawInput),
      pendingSource:
          clearPendingSource ? null : (pendingSource ?? this.pendingSource),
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
          clearWarningMessage: true,
        );
        return;
      }

      state = state.copyWith(
        isParsing: false,
        warningMessage: result.warningMessage ??
            'Belum bisa memahami pesan ini. Coba: "Jajan 15 ribu indomaret".',
      );
    } catch (_) {
      state = state.copyWith(
        isParsing: false,
        warningMessage: 'Terjadi kendala saat memproses input. Coba lagi.',
      );
    }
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
