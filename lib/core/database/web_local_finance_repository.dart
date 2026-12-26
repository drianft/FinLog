import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:finlog/core/constants/seed_data.dart';
import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';

/// Offline-first local repository for Flutter Web (where native SQLite / FFI is
/// unavailable), persisted to browser storage via `SharedPreferences`.
class WebLocalFinanceRepository implements FinanceRepository {
  static const String _storageKey = 'finlog_web_local_db_v1';

  bool _loaded = false;
  int _nextWalletId = 1;
  int _nextCategoryId = 1;
  int _nextTransactionId = 1;
  int _nextRuleId = 1;

  final List<Wallet> _wallets = [];
  final List<Category> _categories = [];
  final List<TransactionModel> _transactions = [];
  final List<MerchantRule> _merchantRules = [];
  BudgetSettings? _budgetSettings;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _nextWalletId = (data['next_wallet_id'] as num?)?.toInt() ?? 1;
        _nextCategoryId = (data['next_category_id'] as num?)?.toInt() ?? 1;
        _nextTransactionId =
            (data['next_transaction_id'] as num?)?.toInt() ?? 1;
        _nextRuleId = (data['next_rule_id'] as num?)?.toInt() ?? 1;

        _wallets
          ..clear()
          ..addAll(
            ((data['wallets'] as List?) ?? const [])
                .map((e) => Wallet.fromMap(Map<String, dynamic>.from(e as Map))),
          );
        _categories
          ..clear()
          ..addAll(
            ((data['categories'] as List?) ?? const []).map(
              (e) => Category.fromMap(Map<String, dynamic>.from(e as Map)),
            ),
          );
        _transactions
          ..clear()
          ..addAll(
            ((data['transactions'] as List?) ?? const []).map(
              (e) =>
                  TransactionModel.fromMap(Map<String, dynamic>.from(e as Map)),
            ),
          );
        _merchantRules
          ..clear()
          ..addAll(
            ((data['merchant_rules'] as List?) ?? const []).map(
              (e) => MerchantRule.fromMap(Map<String, dynamic>.from(e as Map)),
            ),
          );
        if (data['budget_settings'] is Map) {
          _budgetSettings = BudgetSettings.fromMap(
            Map<String, dynamic>.from(data['budget_settings'] as Map),
          );
        }

        if (_wallets.isNotEmpty && _categories.isNotEmpty) {
          _budgetSettings ??= SeedData.initialBudgetSettings(DateTime.now());
          _loaded = true;
          return;
        }
      } catch (_) {
        // Corrupted local snapshot — re-seed cleanly below.
      }
    }

    final now = DateTime.now();
    _wallets
      ..clear()
      ..addAll(
        SeedData.initialWallets(now).map((w) => w.copyWith(id: _nextWalletId++)),
      );
    _categories
      ..clear()
      ..addAll(
        SeedData.initialCategories
            .map((c) => c.copyWith(id: _nextCategoryId++)),
      );
    _transactions.clear();
    _merchantRules.clear();
    _budgetSettings = SeedData.initialBudgetSettings(now);
    _loaded = true;
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      'next_wallet_id': _nextWalletId,
      'next_category_id': _nextCategoryId,
      'next_transaction_id': _nextTransactionId,
      'next_rule_id': _nextRuleId,
      'wallets': _wallets.map((w) => w.toMap()).toList(),
      'categories': _categories.map((c) => c.toMap()).toList(),
      'transactions': _transactions.map((t) => t.toMap()).toList(),
      'merchant_rules': _merchantRules.map((r) => r.toMap()).toList(),
      'budget_settings':
          (_budgetSettings ?? SeedData.initialBudgetSettings(DateTime.now()))
              .toMap(),
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  @override
  Future<void> close() async {}

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------

  @override
  Future<List<Wallet>> getWallets() async {
    await _ensureLoaded();
    final list = List<Wallet>.from(_wallets)
      ..sort((a, b) {
        if (a.isDefault != b.isDefault) {
          return a.isDefault ? -1 : 1;
        }
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });
    return list;
  }

  @override
  Future<Wallet> insertWallet(Wallet wallet) async {
    await _ensureLoaded();
    final inserted = wallet.copyWith(id: _nextWalletId++);
    _wallets.add(inserted);
    await _persist();
    return inserted;
  }

  @override
  Future<void> updateWallet(Wallet wallet) async {
    await _ensureLoaded();
    final idx = _wallets.indexWhere((w) => w.id == wallet.id);
    if (idx >= 0) {
      _wallets[idx] = wallet;
      await _persist();
    }
  }

  @override
  Future<void> deleteWallet(int walletId) async {
    await _ensureLoaded();
    _wallets.removeWhere((w) => w.id == walletId);
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  @override
  Future<List<Category>> getCategories({CategoryType? type}) async {
    await _ensureLoaded();
    final filtered = type == null
        ? List<Category>.from(_categories)
        : _categories.where((c) => c.type == type).toList();
    filtered.sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return filtered;
  }

  @override
  Future<Category> insertCategory(Category category) async {
    await _ensureLoaded();
    final inserted = category.copyWith(id: _nextCategoryId++);
    _categories.add(inserted);
    await _persist();
    return inserted;
  }

  // ---------------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------------

  @override
  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? walletId,
    int? categoryId,
    TransactionType? type,
    String? searchQuery,
    int? limit,
  }) async {
    await _ensureLoaded();
    final query = searchQuery?.trim().toLowerCase();
    final startIso = startDate?.toIso8601String();
    final endIso = endDate?.toIso8601String();

    final matches = _transactions.where((tx) {
      final txIso = tx.transactionDate.toIso8601String();
      if (startIso != null && txIso.compareTo(startIso) < 0) return false;
      if (endIso != null && txIso.compareTo(endIso) > 0) return false;
      if (walletId != null &&
          tx.walletId != walletId &&
          tx.destinationWalletId != walletId) {
        return false;
      }
      if (categoryId != null && tx.categoryId != categoryId) return false;
      if (type != null && tx.type != type) return false;
      if (query != null && query.isNotEmpty) {
        final noteMatch = tx.note.toLowerCase().contains(query);
        final merchantMatch =
            (tx.merchant ?? '').toLowerCase().contains(query);
        final rawMatch = (tx.rawInput ?? '').toLowerCase().contains(query);
        if (!noteMatch && !merchantMatch && !rawMatch) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final dateCmp = b.transactionDate
            .toIso8601String()
            .compareTo(a.transactionDate.toIso8601String());
        if (dateCmp != 0) return dateCmp;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });

    if (limit != null && matches.length > limit) {
      return matches.sublist(0, limit);
    }
    return matches;
  }

  @override
  Future<TransactionModel> insertTransaction(TransactionModel tx) async {
    await _ensureLoaded();
    final inserted = tx.copyWith(id: _nextTransactionId++);
    _transactions.add(inserted);
    _applyBalanceDelta(inserted, reverse: false);
    await _persist();
    return inserted;
  }

  @override
  Future<List<TransactionModel>> insertTransactions(
    List<TransactionModel> items,
  ) async {
    await _ensureLoaded();
    final inserted = <TransactionModel>[];
    for (final tx in items) {
      final saved = tx.copyWith(id: _nextTransactionId++);
      _transactions.add(saved);
      _applyBalanceDelta(saved, reverse: false);
      inserted.add(saved);
    }
    await _persist();
    return inserted;
  }

  @override
  Future<void> updateTransaction(TransactionModel updated) async {
    await _ensureLoaded();
    final idx = _transactions.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return;
    final existing = _transactions[idx];
    _applyBalanceDelta(existing, reverse: true);
    _transactions[idx] = updated;
    _applyBalanceDelta(updated, reverse: false);
    await _persist();
  }

  @override
  Future<void> updateTransactions(List<TransactionModel> items) async {
    if (items.isEmpty) return;
    await _ensureLoaded();
    for (final updated in items) {
      final idx = _transactions.indexWhere((t) => t.id == updated.id);
      if (idx < 0) continue;
      final existing = _transactions[idx];
      _applyBalanceDelta(existing, reverse: true);
      _transactions[idx] = updated;
      _applyBalanceDelta(updated, reverse: false);
    }
    await _persist();
  }

  @override
  Future<TransactionModel?> deleteTransaction(int id) async {
    await _ensureLoaded();
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx < 0) return null;
    final removed = _transactions.removeAt(idx);
    _applyBalanceDelta(removed, reverse: true);
    await _persist();
    return removed;
  }

  @override
  Future<void> deleteTransactions(List<int> ids) async {
    if (ids.isEmpty) return;
    await _ensureLoaded();
    for (final id in ids) {
      final idx = _transactions.indexWhere((t) => t.id == id);
      if (idx < 0) continue;
      final removed = _transactions.removeAt(idx);
      _applyBalanceDelta(removed, reverse: true);
    }
    await _persist();
  }

  @override
  Future<void> clearAllTransactions({bool resetWalletBalances = false}) async {
    await _ensureLoaded();
    if (resetWalletBalances) {
      _transactions.clear();
      for (var i = 0; i < _wallets.length; i++) {
        _wallets[i] = _wallets[i].copyWith(balance: 0);
      }
    } else {
      for (final tx in List<TransactionModel>.from(_transactions)) {
        _applyBalanceDelta(tx, reverse: true);
      }
      _transactions.clear();
    }
    await _persist();
  }

  @override
  Future<void> resetAllData() async {
    await _ensureLoaded();
    final now = DateTime.now();
    _nextWalletId = 1;
    _nextCategoryId = 1;
    _nextTransactionId = 1;
    _nextRuleId = 1;
    _wallets
      ..clear()
      ..addAll(
        SeedData.initialWallets(now).map((w) => w.copyWith(id: _nextWalletId++)),
      );
    _categories
      ..clear()
      ..addAll(
        SeedData.initialCategories
            .map((c) => c.copyWith(id: _nextCategoryId++)),
      );
    _transactions.clear();
    _merchantRules.clear();
    _budgetSettings = SeedData.initialBudgetSettings(now);
    await _persist();
  }

  void _applyBalanceDelta(TransactionModel tx, {required bool reverse}) {
    final multiplier = reverse ? -1 : 1;
    switch (tx.type) {
      case TransactionType.expense:
        _adjustWallet(tx.walletId, -tx.amount * multiplier);
      case TransactionType.income:
        _adjustWallet(tx.walletId, tx.amount * multiplier);
      case TransactionType.transfer:
        _adjustWallet(tx.walletId, -tx.amount * multiplier);
        if (tx.destinationWalletId != null) {
          _adjustWallet(tx.destinationWalletId!, tx.amount * multiplier);
        }
    }
  }

  void _adjustWallet(int walletId, int delta) {
    final idx = _wallets.indexWhere((w) => w.id == walletId);
    if (idx < 0) return;
    final wallet = _wallets[idx];
    _wallets[idx] = wallet.copyWith(balance: wallet.balance + delta);
  }

  // ---------------------------------------------------------------------------
  // Merchant Rules
  // ---------------------------------------------------------------------------

  @override
  Future<List<MerchantRule>> getMerchantRules() async {
    await _ensureLoaded();
    final list = List<MerchantRule>.from(_merchantRules)
      ..sort((a, b) {
        final countCmp = b.usageCount.compareTo(a.usageCount);
        if (countCmp != 0) return countCmp;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  @override
  Future<void> upsertMerchantRule({
    required String pattern,
    required int categoryId,
    int? walletId,
  }) async {
    final normalized = pattern.trim().toLowerCase();
    if (normalized.isEmpty) return;

    await _ensureLoaded();
    final now = DateTime.now();
    final idx = _merchantRules.indexWhere((r) => r.pattern == normalized);
    if (idx < 0) {
      _merchantRules.add(
        MerchantRule(
          id: _nextRuleId++,
          pattern: normalized,
          categoryId: categoryId,
          walletId: walletId,
          usageCount: 1,
          updatedAt: now,
        ),
      );
    } else {
      final existing = _merchantRules[idx];
      _merchantRules[idx] = existing.copyWith(
        categoryId: categoryId,
        walletId: walletId ?? existing.walletId,
        usageCount: existing.usageCount + 1,
        updatedAt: now,
      );
    }
    await _persist();
  }

  @override
  Future<void> deleteMerchantRule(int id) async {
    await _ensureLoaded();
    _merchantRules.removeWhere((r) => r.id == id);
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Budget Settings
  // ---------------------------------------------------------------------------

  @override
  Future<BudgetSettings> getBudgetSettings() async {
    await _ensureLoaded();
    _budgetSettings ??= SeedData.initialBudgetSettings(DateTime.now());
    return _budgetSettings!;
  }

  @override
  Future<void> saveBudgetSettings(BudgetSettings settings) async {
    await _ensureLoaded();
    _budgetSettings = settings.copyWith(id: 1, updatedAt: DateTime.now());
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Analytics & Q&A Aggregations
  // ---------------------------------------------------------------------------

  @override
  Future<int> sumTransactions({
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
    int? walletId,
  }) async {
    await _ensureLoaded();
    final startIso = startDate?.toIso8601String();
    final endIso = endDate?.toIso8601String();
    var total = 0;
    for (final tx in _transactions) {
      if (tx.type != type) continue;
      final txIso = tx.transactionDate.toIso8601String();
      if (startIso != null && txIso.compareTo(startIso) < 0) continue;
      if (endIso != null && txIso.compareTo(endIso) > 0) continue;
      if (categoryId != null && tx.categoryId != categoryId) continue;
      if (walletId != null && tx.walletId != walletId) continue;
      total += tx.amount;
    }
    return total;
  }

  @override
  Future<int> countTransactions({
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
  }) async {
    await _ensureLoaded();
    final startIso = startDate?.toIso8601String();
    final endIso = endDate?.toIso8601String();
    var count = 0;
    for (final tx in _transactions) {
      if (tx.type != type) continue;
      final txIso = tx.transactionDate.toIso8601String();
      if (startIso != null && txIso.compareTo(startIso) < 0) continue;
      if (endIso != null && txIso.compareTo(endIso) > 0) continue;
      if (categoryId != null && tx.categoryId != categoryId) continue;
      count++;
    }
    return count;
  }

  @override
  Future<List<CategoryBreakdown>> getExpenseBreakdown({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _ensureLoaded();
    final startIso = startDate.toIso8601String();
    final endIso = endDate.toIso8601String();
    final catMap = {
      for (final c in _categories)
        if (c.id != null) c.id!: c,
    };

    final sums = <int, int>{};
    final counts = <int, int>{};
    for (final tx in _transactions) {
      if (tx.type != TransactionType.expense || tx.categoryId == null) continue;
      if (!catMap.containsKey(tx.categoryId)) continue;
      final txIso = tx.transactionDate.toIso8601String();
      if (txIso.compareTo(startIso) < 0 || txIso.compareTo(endIso) > 0) {
        continue;
      }
      sums[tx.categoryId!] = (sums[tx.categoryId!] ?? 0) + tx.amount;
      counts[tx.categoryId!] = (counts[tx.categoryId!] ?? 0) + 1;
    }

    final result = sums.entries
        .map(
          (e) => CategoryBreakdown(
            category: catMap[e.key]!,
            totalAmount: e.value,
            transactionCount: counts[e.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }
}
