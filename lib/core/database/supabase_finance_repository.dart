import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:finlog/core/constants/seed_data.dart';
import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';

class SupabaseFinanceRepository implements FinanceRepository {
  SupabaseFinanceRepository(this._client);

  final SupabaseClient _client;
  String? _seededUserId;
  Future<void>? _seedFuture;

  String get _userId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw StateError('Pengguna belum login ke Supabase.');
    }
    return uid;
  }

  Future<void> _ensureSeeded() {
    final uid = _userId;
    if (_seededUserId == uid && _seedFuture != null) {
      return _seedFuture!;
    }
    _seededUserId = uid;
    _seedFuture = _seedForUser(uid).catchError((Object err) {
      // Allow retry if initial seed fails (e.g. offline/transient error)
      _seededUserId = null;
      _seedFuture = null;
      throw err;
    });
    return _seedFuture!;
  }

  Future<void> _seedForUser(String uid) async {
    final existingWallets = await _client
        .from('wallets')
        .select('id')
        .eq('user_id', uid)
        .limit(1);

    final now = DateTime.now().toUtc();
    if ((existingWallets as List).isEmpty) {
      final walletRows = SeedData.initialWallets(now)
          .map(
            (w) => {
              'user_id': uid,
              'name': w.name,
              'type': w.type.value,
              'balance': w.balance,
              'icon_name': w.iconName,
              'color_hex': w.colorHex,
              'is_default': w.isDefault,
              'created_at': w.createdAt.toUtc().toIso8601String(),
            },
          )
          .toList();
      await _client
          .from('wallets')
          .upsert(walletRows, onConflict: 'user_id,name', ignoreDuplicates: true);
    }

    final existingCats = await _client
        .from('categories')
        .select('id')
        .eq('user_id', uid)
        .limit(1);
    if ((existingCats as List).isEmpty) {
      final catRows = SeedData.initialCategories
          .map(
            (c) => {
              'user_id': uid,
              'name': c.name,
              'type': c.type.value,
              'icon_name': c.iconName,
              'color_hex': c.colorHex,
              'is_system': c.isSystem,
            },
          )
          .toList();
      await _client.from('categories').upsert(
            catRows,
            onConflict: 'user_id,name,type',
            ignoreDuplicates: true,
          );
    }

    final existingBudget = await _client
        .from('budget_settings')
        .select('user_id')
        .eq('user_id', uid)
        .maybeSingle();
    if (existingBudget == null) {
      final initial = SeedData.initialBudgetSettings(now);
      await _client.from('budget_settings').upsert(
        {
          'user_id': uid,
          'monthly_budget': initial.monthlyBudget,
          'fixed_bills': initial.fixedBills,
          'savings_target': initial.savingsTarget,
          'reset_day': initial.resetDay,
          'updated_at': initial.updatedAt.toUtc().toIso8601String(),
        },
        onConflict: 'user_id',
        ignoreDuplicates: true,
      );
    }
  }

  @override
  Future<void> close() async {
    // Managed globally by Supabase.instance
  }

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------

  @override
  Future<List<Wallet>> getWallets() async {
    await _ensureSeeded();
    final rows = await _client
        .from('wallets')
        .select()
        .eq('user_id', _userId)
        .order('is_default', ascending: false)
        .order('id', ascending: true);
    return (rows as List)
        .cast<Map<String, Object?>>()
        .map(Wallet.fromMap)
        .toList();
  }

  @override
  Future<Wallet> insertWallet(Wallet wallet) async {
    await _ensureSeeded();
    final row = await _client
        .from('wallets')
        .insert({
          'user_id': _userId,
          'name': wallet.name,
          'type': wallet.type.value,
          'balance': wallet.balance,
          'icon_name': wallet.iconName,
          'color_hex': wallet.colorHex,
          'is_default': wallet.isDefault,
          'created_at': wallet.createdAt.toUtc().toIso8601String(),
        })
        .select()
        .single();
    return Wallet.fromMap(row);
  }

  @override
  Future<void> updateWallet(Wallet wallet) async {
    if (wallet.id == null) return;
    await _client
        .from('wallets')
        .update({
          'name': wallet.name,
          'type': wallet.type.value,
          'balance': wallet.balance,
          'icon_name': wallet.iconName,
          'color_hex': wallet.colorHex,
          'is_default': wallet.isDefault,
        })
        .eq('id', wallet.id!)
        .eq('user_id', _userId);
  }

  @override
  Future<void> deleteWallet(int walletId) async {
    await _client
        .from('wallets')
        .delete()
        .eq('id', walletId)
        .eq('user_id', _userId);
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  @override
  Future<List<Category>> getCategories({CategoryType? type}) async {
    await _ensureSeeded();
    var query = _client.from('categories').select().eq('user_id', _userId);
    if (type != null) {
      query = query.eq('type', type.value);
    }
    final rows = await query.order('id', ascending: true);
    return (rows as List)
        .cast<Map<String, Object?>>()
        .map(Category.fromMap)
        .toList();
  }

  @override
  Future<Category> insertCategory(Category category) async {
    await _ensureSeeded();
    final row = await _client
        .from('categories')
        .insert({
          'user_id': _userId,
          'name': category.name,
          'type': category.type.value,
          'icon_name': category.iconName,
          'color_hex': category.colorHex,
          'is_system': category.isSystem,
        })
        .select()
        .single();
    return Category.fromMap(row);
  }

  // ---------------------------------------------------------------------------
  // Transactions (wallet balance updated atomically via PostgreSQL trigger)
  // ---------------------------------------------------------------------------

  Map<String, Object?> _txInsertMap(TransactionModel tx, String uid) => {
        'user_id': uid,
        'type': tx.type.value,
        'amount': tx.amount,
        'category_id': tx.categoryId,
        'wallet_id': tx.walletId,
        'destination_wallet_id': tx.destinationWalletId,
        'merchant': tx.merchant,
        'note': tx.note,
        'transaction_date': tx.transactionDate.toUtc().toIso8601String(),
        'created_at': tx.createdAt.toUtc().toIso8601String(),
        'raw_input': tx.rawInput,
      };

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
    await _ensureSeeded();
    var query = _client.from('transactions').select().eq('user_id', _userId);

    if (startDate != null) {
      query = query.gte('transaction_date', startDate.toUtc().toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('transaction_date', endDate.toUtc().toIso8601String());
    }
    if (walletId != null) {
      query = query.or('wallet_id.eq.$walletId,destination_wallet_id.eq.$walletId');
    }
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }
    if (type != null) {
      query = query.eq('type', type.value);
    }

    final ordered = query
        .order('transaction_date', ascending: false)
        .order('id', ascending: false);

    final rows = limit != null ? await ordered.limit(limit) : await ordered;
    var items = (rows as List)
        .cast<Map<String, Object?>>()
        .map(TransactionModel.fromMap)
        .toList();

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      items = items
          .where(
            (tx) =>
                tx.note.toLowerCase().contains(q) ||
                (tx.merchant?.toLowerCase().contains(q) ?? false) ||
                (tx.rawInput?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    return items;
  }

  @override
  Future<TransactionModel> insertTransaction(TransactionModel tx) async {
    await _ensureSeeded();
    final row = await _client
        .from('transactions')
        .insert(_txInsertMap(tx, _userId))
        .select()
        .single();
    return TransactionModel.fromMap(row);
  }

  @override
  Future<List<TransactionModel>> insertTransactions(
    List<TransactionModel> items,
  ) async {
    if (items.isEmpty) return const [];
    await _ensureSeeded();
    final uid = _userId;
    final rows = await _client
        .from('transactions')
        .insert(items.map((tx) => _txInsertMap(tx, uid)).toList())
        .select();
    return (rows as List)
        .cast<Map<String, Object?>>()
        .map(TransactionModel.fromMap)
        .toList();
  }

  @override
  Future<void> updateTransaction(TransactionModel updated) async {
    if (updated.id == null) return;
    await _client
        .from('transactions')
        .update({
          'type': updated.type.value,
          'amount': updated.amount,
          'category_id': updated.categoryId,
          'wallet_id': updated.walletId,
          'destination_wallet_id': updated.destinationWalletId,
          'merchant': updated.merchant,
          'note': updated.note,
          'transaction_date': updated.transactionDate.toUtc().toIso8601String(),
          'raw_input': updated.rawInput,
        })
        .eq('id', updated.id!)
        .eq('user_id', _userId);
  }

  @override
  Future<void> updateTransactions(List<TransactionModel> items) async {
    final validItems = items.where((t) => t.id != null).toList();
    if (validItems.isEmpty) return;
    final uid = _userId;
    try {
      final rows = validItems
          .map(
            (tx) => {
              'id': tx.id,
              ..._txInsertMap(tx, uid),
            },
          )
          .toList();
      await _client.from('transactions').upsert(rows);
    } catch (_) {
      for (final tx in validItems) {
        await updateTransaction(tx);
      }
    }
  }

  @override
  Future<TransactionModel?> deleteTransaction(int id) async {
    final rows = await _client
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId)
        .select();
    final list = (rows as List).cast<Map<String, Object?>>();
    if (list.isEmpty) return null;
    return TransactionModel.fromMap(list.first);
  }

  @override
  Future<void> deleteTransactions(List<int> ids) async {
    if (ids.isEmpty) return;
    await _client
        .from('transactions')
        .delete()
        .inFilter('id', ids)
        .eq('user_id', _userId);
  }

  @override
  Future<void> clearAllTransactions({bool resetWalletBalances = false}) async {
    await _ensureSeeded();
    final uid = _userId;
    await _client.from('transactions').delete().eq('user_id', uid);
    if (resetWalletBalances) {
      await _client.from('wallets').update({'balance': 0}).eq('user_id', uid);
    }
  }

  @override
  Future<void> resetAllData() async {
    final uid = _userId;
    await _client.from('transactions').delete().eq('user_id', uid);
    await _client.from('merchant_rules').delete().eq('user_id', uid);
    await _client.from('wallets').delete().eq('user_id', uid);
    await _client.from('categories').delete().eq('user_id', uid);
    await _client.from('budget_settings').delete().eq('user_id', uid);
    _seededUserId = null;
    _seedFuture = null;
    await _ensureSeeded();
  }

  // ---------------------------------------------------------------------------
  // Merchant Rules (Auto-learn)
  // ---------------------------------------------------------------------------

  @override
  Future<List<MerchantRule>> getMerchantRules() async {
    await _ensureSeeded();
    final rows = await _client
        .from('merchant_rules')
        .select()
        .eq('user_id', _userId)
        .order('usage_count', ascending: false)
        .order('updated_at', ascending: false);
    return (rows as List)
        .cast<Map<String, Object?>>()
        .map(MerchantRule.fromMap)
        .toList();
  }

  @override
  Future<void> upsertMerchantRule({
    required String pattern,
    required int categoryId,
    int? walletId,
  }) async {
    final normalized = pattern.trim().toLowerCase();
    if (normalized.isEmpty) return;
    await _ensureSeeded();
    final uid = _userId;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final existing = await _client
        .from('merchant_rules')
        .select()
        .eq('user_id', uid)
        .eq('pattern', normalized)
        .maybeSingle();

    if (existing == null) {
      await _client.from('merchant_rules').insert({
        'user_id': uid,
        'pattern': normalized,
        'category_id': categoryId,
        'wallet_id': walletId,
        'usage_count': 1,
        'updated_at': nowIso,
      });
    } else {
      final currentCount = (existing['usage_count'] as num?)?.toInt() ?? 1;
      await _client
          .from('merchant_rules')
          .update({
            'category_id': categoryId,
            'wallet_id': walletId ?? existing['wallet_id'],
            'usage_count': currentCount + 1,
            'updated_at': nowIso,
          })
          .eq('user_id', uid)
          .eq('pattern', normalized);
    }
  }

  @override
  Future<void> deleteMerchantRule(int id) async {
    await _client
        .from('merchant_rules')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }

  // ---------------------------------------------------------------------------
  // Budget Settings
  // ---------------------------------------------------------------------------

  @override
  Future<BudgetSettings> getBudgetSettings() async {
    await _ensureSeeded();
    final row = await _client
        .from('budget_settings')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();

    if (row == null) {
      final fallback = SeedData.initialBudgetSettings(DateTime.now());
      await saveBudgetSettings(fallback);
      return fallback;
    }
    return BudgetSettings.fromMap(row);
  }

  @override
  Future<void> saveBudgetSettings(BudgetSettings settings) async {
    final uid = _userId;
    await _client.from('budget_settings').upsert(
      {
        'user_id': uid,
        'monthly_budget': settings.monthlyBudget,
        'fixed_bills': settings.fixedBills,
        'savings_target': settings.savingsTarget,
        'reset_day': settings.resetDay,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'user_id',
    );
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
    await _ensureSeeded();
    var query = _client
        .from('transactions')
        .select('amount')
        .eq('user_id', _userId)
        .eq('type', type.value);

    if (startDate != null) {
      query = query.gte('transaction_date', startDate.toUtc().toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('transaction_date', endDate.toUtc().toIso8601String());
    }
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }
    if (walletId != null) {
      query = query.eq('wallet_id', walletId);
    }

    final rows = await query;
    var total = 0;
    for (final row in (rows as List).cast<Map<String, Object?>>()) {
      total += (row['amount'] as num?)?.toInt() ?? 0;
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
    await _ensureSeeded();
    var query = _client
        .from('transactions')
        .select('id')
        .eq('user_id', _userId)
        .eq('type', type.value);

    if (startDate != null) {
      query = query.gte('transaction_date', startDate.toUtc().toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('transaction_date', endDate.toUtc().toIso8601String());
    }
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }

    final rows = await query;
    return (rows as List).length;
  }

  @override
  Future<List<CategoryBreakdown>> getExpenseBreakdown({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _ensureSeeded();
    final results = await Future.wait<dynamic>([
      getCategories(type: CategoryType.expense),
      _client
          .from('transactions')
          .select('category_id, amount')
          .eq('user_id', _userId)
          .eq('type', TransactionType.expense.value)
          .gte('transaction_date', startDate.toUtc().toIso8601String())
          .lte('transaction_date', endDate.toUtc().toIso8601String()),
    ]);

    final categories = results[0] as List<Category>;
    final txRows = (results[1] as List).cast<Map<String, Object?>>();

    final catById = {
      for (final c in categories)
        if (c.id != null) c.id!: c,
    };

    final totals = <int, int>{};
    final counts = <int, int>{};
    for (final row in txRows) {
      final catId = (row['category_id'] as num?)?.toInt();
      if (catId == null || !catById.containsKey(catId)) continue;
      totals[catId] = (totals[catId] ?? 0) + ((row['amount'] as num?)?.toInt() ?? 0);
      counts[catId] = (counts[catId] ?? 0) + 1;
    }

    final breakdown = totals.entries
        .map(
          (entry) => CategoryBreakdown(
            category: catById[entry.key]!,
            totalAmount: entry.value,
            transactionCount: counts[entry.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return breakdown;
  }
}
