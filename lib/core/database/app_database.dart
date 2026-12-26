import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:finlog/core/constants/seed_data.dart';
import 'package:finlog/core/database/database_initializer.dart';
import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/merchant_rule.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';

export 'package:finlog/core/database/finance_repository.dart'
    show CategoryBreakdown;

class AppDatabase implements FinanceRepository {
  AppDatabase({
    this.databaseFactoryOverride,
    this.customPath,
  });

  static const String _dbName = 'finlog_catatkilat.db';
  static const int _dbVersion = 1;

  final DatabaseFactory? databaseFactoryOverride;
  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (databaseFactoryOverride == null) {
      initializeLocalDatabaseFactory();
    }
    final factory = databaseFactoryOverride ?? databaseFactory;
    final path = customPath ?? p.join(await factory.getDatabasesPath(), _dbName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        icon_name TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        is_system INTEGER NOT NULL DEFAULT 1,
        UNIQUE(name, type)
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        category_id INTEGER,
        wallet_id INTEGER NOT NULL,
        destination_wallet_id INTEGER,
        merchant TEXT,
        note TEXT NOT NULL DEFAULT '',
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        raw_input TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT,
        FOREIGN KEY (destination_wallet_id) REFERENCES wallets(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE merchant_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pattern TEXT NOT NULL UNIQUE,
        category_id INTEGER NOT NULL,
        wallet_id INTEGER,
        usage_count INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        monthly_budget INTEGER NOT NULL DEFAULT 0,
        fixed_bills INTEGER NOT NULL DEFAULT 0,
        savings_target INTEGER NOT NULL DEFAULT 0,
        reset_day INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(transaction_date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_wallet ON transactions(wallet_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions(category_id)',
    );

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(DatabaseExecutor db) async {
    final now = DateTime.now();
    final batch = db.batch();

    for (final wallet in SeedData.initialWallets(now)) {
      batch.insert('wallets', wallet.toMap());
    }
    for (final category in SeedData.initialCategories) {
      batch.insert('categories', category.toMap());
    }
    batch.insert('budget_settings', SeedData.initialBudgetSettings(now).toMap());

    await batch.commit(noResult: true);
  }

  @override
  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------

  @override
  Future<List<Wallet>> getWallets() async {
    final db = await database;
    final rows = await db.query(
      'wallets',
      orderBy: 'is_default DESC, id ASC',
    );
    return rows.map(Wallet.fromMap).toList();
  }

  @override
  Future<Wallet> insertWallet(Wallet wallet) async {
    final db = await database;
    final id = await db.insert('wallets', wallet.toMap());
    return wallet.copyWith(id: id);
  }

  @override
  Future<void> updateWallet(Wallet wallet) async {
    final db = await database;
    await db.update(
      'wallets',
      wallet.toMap(),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  @override
  Future<void> deleteWallet(int walletId) async {
    final db = await database;
    await db.delete(
      'wallets',
      where: 'id = ?',
      whereArgs: [walletId],
    );
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  @override
  Future<List<Category>> getCategories({CategoryType? type}) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type.value] : null,
      orderBy: 'id ASC',
    );
    return rows.map(Category.fromMap).toList();
  }

  @override
  Future<Category> insertCategory(Category category) async {
    final db = await database;
    final id = await db.insert('categories', category.toMap());
    return category.copyWith(id: id);
  }

  // ---------------------------------------------------------------------------
  // Transactions (atomic wallet balance updates)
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
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (startDate != null) {
      whereClauses.add('transaction_date >= ?');
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('transaction_date <= ?');
      whereArgs.add(endDate.toIso8601String());
    }
    if (walletId != null) {
      whereClauses.add('(wallet_id = ? OR destination_wallet_id = ?)');
      whereArgs.addAll([walletId, walletId]);
    }
    if (categoryId != null) {
      whereClauses.add('category_id = ?');
      whereArgs.add(categoryId);
    }
    if (type != null) {
      whereClauses.add('type = ?');
      whereArgs.add(type.value);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final like = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(note) LIKE ? OR LOWER(COALESCE(merchant, "")) LIKE ? OR LOWER(COALESCE(raw_input, "")) LIKE ?)',
      );
      whereArgs.addAll([like, like, like]);
    }

    final rows = await db.query(
      'transactions',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'transaction_date DESC, id DESC',
      limit: limit,
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Inserts a transaction and atomically updates affected wallet balance(s).
  @override
  Future<TransactionModel> insertTransaction(TransactionModel tx) async {
    final db = await database;
    return db.transaction((txn) async {
      final id = await txn.insert('transactions', tx.toMap());
      await _applyBalanceDelta(txn, tx, reverse: false);
      return tx.copyWith(id: id);
    });
  }

  /// Inserts multiple transactions in one atomic SQLite transaction.
  @override
  Future<List<TransactionModel>> insertTransactions(
    List<TransactionModel> items,
  ) async {
    final db = await database;
    return db.transaction((txn) async {
      final inserted = <TransactionModel>[];
      for (final tx in items) {
        final id = await txn.insert('transactions', tx.toMap());
        await _applyBalanceDelta(txn, tx, reverse: false);
        inserted.add(tx.copyWith(id: id));
      }
      return inserted;
    });
  }

  /// Updates an existing transaction and reconciles old vs new wallet balance deltas.
  @override
  Future<void> updateTransaction(TransactionModel updated) async {
    final db = await database;
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [updated.id],
        limit: 1,
      );
      if (existingRows.isEmpty) return;

      final existing = TransactionModel.fromMap(existingRows.first);
      await _applyBalanceDelta(txn, existing, reverse: true);
      await txn.update(
        'transactions',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      await _applyBalanceDelta(txn, updated, reverse: false);
    });
  }

  /// Updates multiple transactions and reconciles wallet balances atomically.
  @override
  Future<void> updateTransactions(List<TransactionModel> items) async {
    if (items.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final updated in items) {
        if (updated.id == null) continue;
        final existingRows = await txn.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [updated.id],
          limit: 1,
        );
        if (existingRows.isEmpty) continue;

        final existing = TransactionModel.fromMap(existingRows.first);
        await _applyBalanceDelta(txn, existing, reverse: true);
        await txn.update(
          'transactions',
          updated.toMap(),
          where: 'id = ?',
          whereArgs: [updated.id],
        );
        await _applyBalanceDelta(txn, updated, reverse: false);
      }
    });
  }

  /// Deletes a transaction by [id] and atomically reverts its balance effect.
  @override
  Future<TransactionModel?> deleteTransaction(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return null;

      final existing = TransactionModel.fromMap(rows.first);
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
      await _applyBalanceDelta(txn, existing, reverse: true);
      return existing;
    });
  }

  /// Deletes multiple transactions (used by Undo snackbar) atomically.
  @override
  Future<void> deleteTransactions(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final id in ids) {
        final rows = await txn.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final existing = TransactionModel.fromMap(rows.first);
        await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
        await _applyBalanceDelta(txn, existing, reverse: true);
      }
    });
  }

  /// Deletes all transactions and either reverts wallet balances to pre-transaction
  /// values or resets every wallet balance to 0.
  @override
  Future<void> clearAllTransactions({bool resetWalletBalances = false}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (resetWalletBalances) {
        await txn.delete('transactions');
        await txn.rawUpdate('UPDATE wallets SET balance = 0');
      } else {
        final rows = await txn.query('transactions');
        await txn.delete('transactions');
        for (final row in rows) {
          await _applyBalanceDelta(
            txn,
            TransactionModel.fromMap(row),
            reverse: true,
          );
        }
      }
    });
  }

  /// Clears all user data in FK-safe order and re-seeds initial defaults.
  @override
  Future<void> resetAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('merchant_rules');
      await txn.delete('wallets');
      await txn.delete('categories');
      await txn.delete('budget_settings');
      await _seedInitialData(txn);
    });
  }

  Future<void> _applyBalanceDelta(
    Transaction txn,
    TransactionModel tx, {
    required bool reverse,
  }) async {
    final multiplier = reverse ? -1 : 1;
    switch (tx.type) {
      case TransactionType.expense:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance + ? WHERE id = ?',
          [-tx.amount * multiplier, tx.walletId],
        );
      case TransactionType.income:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance + ? WHERE id = ?',
          [tx.amount * multiplier, tx.walletId],
        );
      case TransactionType.transfer:
        await txn.rawUpdate(
          'UPDATE wallets SET balance = balance + ? WHERE id = ?',
          [-tx.amount * multiplier, tx.walletId],
        );
        if (tx.destinationWalletId != null) {
          await txn.rawUpdate(
            'UPDATE wallets SET balance = balance + ? WHERE id = ?',
            [tx.amount * multiplier, tx.destinationWalletId],
          );
        }
    }
  }

  // ---------------------------------------------------------------------------
  // Merchant Rules (Auto-learn)
  // ---------------------------------------------------------------------------

  @override
  Future<List<MerchantRule>> getMerchantRules() async {
    final db = await database;
    final rows = await db.query(
      'merchant_rules',
      orderBy: 'usage_count DESC, updated_at DESC',
    );
    return rows.map(MerchantRule.fromMap).toList();
  }

  @override
  Future<void> upsertMerchantRule({
    required String pattern,
    required int categoryId,
    int? walletId,
  }) async {
    final normalized = pattern.trim().toLowerCase();
    if (normalized.isEmpty) return;

    final db = await database;
    final existing = await db.query(
      'merchant_rules',
      where: 'pattern = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    final nowIso = DateTime.now().toIso8601String();

    if (existing.isEmpty) {
      await db.insert('merchant_rules', {
        'pattern': normalized,
        'category_id': categoryId,
        'wallet_id': walletId,
        'usage_count': 1,
        'updated_at': nowIso,
      });
    } else {
      final currentCount = (existing.first['usage_count'] as num?)?.toInt() ?? 1;
      await db.update(
        'merchant_rules',
        {
          'category_id': categoryId,
          'wallet_id': walletId ?? existing.first['wallet_id'],
          'usage_count': currentCount + 1,
          'updated_at': nowIso,
        },
        where: 'pattern = ?',
        whereArgs: [normalized],
      );
    }
  }

  @override
  Future<void> deleteMerchantRule(int id) async {
    final db = await database;
    await db.delete('merchant_rules', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Budget Settings
  // ---------------------------------------------------------------------------

  @override
  Future<BudgetSettings> getBudgetSettings() async {
    final db = await database;
    final rows = await db.query('budget_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      final fallback = SeedData.initialBudgetSettings(DateTime.now());
      await db.insert('budget_settings', fallback.toMap());
      return fallback;
    }
    return BudgetSettings.fromMap(rows.first);
  }

  @override
  Future<void> saveBudgetSettings(BudgetSettings settings) async {
    final db = await database;
    await db.insert(
      'budget_settings',
      settings.copyWith(id: 1, updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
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
    final db = await database;
    final clauses = <String>['type = ?'];
    final args = <Object?>[type.value];

    if (startDate != null) {
      clauses.add('transaction_date >= ?');
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      clauses.add('transaction_date <= ?');
      args.add(endDate.toIso8601String());
    }
    if (categoryId != null) {
      clauses.add('category_id = ?');
      args.add(categoryId);
    }
    if (walletId != null) {
      clauses.add('wallet_id = ?');
      args.add(walletId);
    }

    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE ${clauses.join(' AND ')}',
      args,
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> countTransactions({
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
  }) async {
    final db = await database;
    final clauses = <String>['type = ?'];
    final args = <Object?>[type.value];

    if (startDate != null) {
      clauses.add('transaction_date >= ?');
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      clauses.add('transaction_date <= ?');
      args.add(endDate.toIso8601String());
    }
    if (categoryId != null) {
      clauses.add('category_id = ?');
      args.add(categoryId);
    }

    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM transactions WHERE ${clauses.join(' AND ')}',
      args,
    );
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<CategoryBreakdown>> getExpenseBreakdown({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT
        c.id,
        c.name,
        c.type,
        c.icon_name,
        c.color_hex,
        c.is_system,
        COALESCE(SUM(t.amount), 0) AS total_amount,
        COUNT(t.id) AS tx_count
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE t.type = 'expense'
        AND t.transaction_date >= ?
        AND t.transaction_date <= ?
      GROUP BY c.id
      ORDER BY total_amount DESC
      ''',
      [startDate.toIso8601String(), endDate.toIso8601String()],
    );

    return rows
        .map(
          (row) => CategoryBreakdown(
            category: Category.fromMap(row),
            totalAmount: (row['total_amount'] as num?)?.toInt() ?? 0,
            transactionCount: (row['tx_count'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
  }
}
