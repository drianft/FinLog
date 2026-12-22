import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/features/parser/models/parse_models.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';

class EditPreviewItem {
  const EditPreviewItem({
    required this.before,
    required this.after,
  });

  final TransactionModel before;
  final TransactionModel after;
}

class EditCommandMatcher {
  const EditCommandMatcher._();

  static Wallet? resolveWallet(String? name, List<Wallet> wallets) {
    final cleaned = name?.trim().toLowerCase();
    if (cleaned == null || cleaned.isEmpty) return null;

    for (final w in wallets) {
      if (w.name.toLowerCase() == cleaned) return w;
    }
    if (cleaned == 'go pay') {
      for (final w in wallets) {
        if (w.name.toLowerCase() == 'gopay') return w;
      }
    }
    if (cleaned == 'cash' || cleaned == 'tunai' || cleaned == 'uang tunai') {
      return wallets.where((w) => w.type == WalletType.cash).firstOrNull;
    }
    if (cleaned == 'bank' || cleaned == 'rekening' || cleaned == 'rek') {
      return wallets.where((w) => w.type == WalletType.bank).firstOrNull;
    }
    if (cleaned == 'ewallet' ||
        cleaned == 'e-wallet' ||
        cleaned == 'e wallet' ||
        cleaned == 'dompet digital') {
      return wallets.where((w) => w.type == WalletType.ewallet).firstOrNull;
    }
    return null;
  }

  static Category? resolveCategory(
    String? name,
    List<Category> categories, {
    TransactionType? forType,
  }) {
    final cleaned = name?.trim().toLowerCase();
    if (cleaned == null || cleaned.isEmpty) return null;

    if (forType != null && forType != TransactionType.transfer) {
      final targetCatType = forType == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;
      final scopedExact = categories
          .where(
            (c) =>
                c.type == targetCatType && c.name.toLowerCase() == cleaned,
          )
          .firstOrNull;
      if (scopedExact != null) return scopedExact;
    }

    return categories
        .where((c) => c.name.toLowerCase() == cleaned)
        .firstOrNull;
  }

  static List<EditPreviewItem> preview(
    EditCommand command,
    FinanceState finance, {
    DateTime? now,
  }) {
    if (!command.hasMutation) return const [];

    final referenceNow = now ?? DateTime.now();

    Wallet? filterWallet;
    if (command.filterWalletName != null) {
      filterWallet = resolveWallet(command.filterWalletName, finance.wallets);
      if (filterWallet == null) return const [];
    }

    Category? filterCategory;
    if (command.filterCategoryName != null) {
      filterCategory = resolveCategory(
        command.filterCategoryName,
        finance.categories,
        forType: command.filterType,
      );
    }

    final keywordLower = command.filterKeyword?.trim().toLowerCase();

    final matched = <TransactionModel>[];
    for (final tx in finance.transactions) {
      if (filterWallet != null && tx.walletId != filterWallet.id) {
        continue;
      }

      if (command.filterCategoryName != null) {
        if (filterCategory != null) {
          if (tx.categoryId != filterCategory.id) continue;
        } else {
          final txCatName =
              finance.categoryById(tx.categoryId)?.name.toLowerCase() ?? '';
          if (txCatName != command.filterCategoryName!.trim().toLowerCase()) {
            continue;
          }
        }
      }

      if (command.filterType != null && tx.type != command.filterType) {
        continue;
      }

      if (keywordLower != null && keywordLower.isNotEmpty) {
        final catName =
            finance.categoryById(tx.categoryId)?.name.toLowerCase() ?? '';
        final hit = tx.note.toLowerCase().contains(keywordLower) ||
            (tx.merchant?.toLowerCase().contains(keywordLower) ?? false) ||
            (tx.rawInput?.toLowerCase().contains(keywordLower) ?? false) ||
            catName.contains(keywordLower);
        if (!hit) continue;
      }

      if (command.filterMonth != null) {
        if (tx.transactionDate.month != command.filterMonth) continue;
        if (command.filterYear != null &&
            tx.transactionDate.year != command.filterYear) {
          continue;
        }
      } else if (command.filterTimeframe != null) {
        if (!_matchesTimeframe(
          tx.transactionDate,
          command.filterTimeframe!,
          referenceNow,
        )) {
          continue;
        }
      }

      matched.add(tx);
      if (command.onlyLatest) break;
    }

    if (command.action == EditActionType.delete) {
      return matched
          .map((tx) => EditPreviewItem(before: tx, after: tx))
          .toList();
    }

    final previews = <EditPreviewItem>[];
    for (final tx in matched) {
      final updated = applyToTransaction(tx, command, finance);
      if (_hasMeaningfulChange(tx, updated)) {
        previews.add(EditPreviewItem(before: tx, after: updated));
      }
    }
    return previews;
  }

  static TransactionModel applyToTransaction(
    TransactionModel tx,
    EditCommand command,
    FinanceState finance,
  ) {
    var nextType = command.newType ?? tx.type;
    var nextWalletId = tx.walletId;
    int? nextDestWalletId = tx.destinationWalletId;
    int? nextCategoryId = tx.categoryId;
    var nextAmount = command.newAmount ?? tx.amount;
    var nextNote = (command.newNote != null && command.newNote!.trim().isNotEmpty)
        ? command.newNote!.trim()
        : tx.note;

    if (command.newWalletName != null) {
      final resolved = resolveWallet(command.newWalletName, finance.wallets);
      if (resolved?.id != null) {
        nextWalletId = resolved!.id!;
      }
    }

    if (command.newDestinationWalletName != null) {
      final resolved = resolveWallet(
        command.newDestinationWalletName,
        finance.wallets,
      );
      if (resolved?.id != null) {
        nextDestWalletId = resolved!.id!;
      }
    }

    if (nextType == TransactionType.transfer) {
      nextCategoryId = null;
      if (nextDestWalletId == null || nextDestWalletId == nextWalletId) {
        final other = finance.wallets
            .where((w) => w.id != null && w.id != nextWalletId)
            .firstOrNull;
        nextDestWalletId = other?.id;
      }
    } else {
      nextDestWalletId = null;

      if (command.newCategoryName != null) {
        final resolved = resolveCategory(
          command.newCategoryName,
          finance.categories,
          forType: nextType,
        );
        if (resolved?.id != null) {
          nextCategoryId = resolved!.id!;
          // Keep type consistent if user explicitly picked an income/expense category
          if (command.newType == null) {
            nextType = resolved.type == CategoryType.income
                ? TransactionType.income
                : TransactionType.expense;
          }
        }
      } else if (command.newType != null && command.newType != tx.type) {
        // Switching type (e.g. transfer -> expense or expense -> income):
        // make sure category matches the new type.
        final targetCatType = nextType == TransactionType.income
            ? CategoryType.income
            : CategoryType.expense;
        final currentCat = finance.categoryById(nextCategoryId);
        if (currentCat == null || currentCat.type != targetCatType) {
          final fallback = finance.categories
                  .where(
                    (c) =>
                        c.type == targetCatType &&
                        c.name.toLowerCase() == 'lainnya',
                  )
                  .firstOrNull ??
              finance.categories
                  .where((c) => c.type == targetCatType)
                  .firstOrNull;
          nextCategoryId = fallback?.id;
        }
      }
    }

    return TransactionModel(
      id: tx.id,
      type: nextType,
      amount: nextAmount,
      categoryId: nextCategoryId,
      walletId: nextWalletId,
      destinationWalletId: nextDestWalletId,
      merchant: tx.merchant,
      note: nextNote,
      transactionDate: tx.transactionDate,
      createdAt: tx.createdAt,
      rawInput: tx.rawInput,
    );
  }

  static bool _hasMeaningfulChange(TransactionModel a, TransactionModel b) {
    return a.type != b.type ||
        a.amount != b.amount ||
        a.categoryId != b.categoryId ||
        a.walletId != b.walletId ||
        a.destinationWalletId != b.destinationWalletId ||
        a.note != b.note;
  }

  static bool _matchesTimeframe(
    DateTime dt,
    QueryTimeframe timeframe,
    DateTime now,
  ) {
    final day = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    return switch (timeframe) {
      QueryTimeframe.today => day == today,
      QueryTimeframe.yesterday =>
        day == today.subtract(const Duration(days: 1)),
      QueryTimeframe.thisWeek =>
        !day.isBefore(today.subtract(const Duration(days: 6))) &&
            !day.isAfter(today),
      QueryTimeframe.thisMonth =>
        dt.year == now.year && dt.month == now.month,
      QueryTimeframe.lastMonth => () {
          final prev = DateTime(now.year, now.month - 1, 1);
          return dt.year == prev.year && dt.month == prev.month;
        }(),
      QueryTimeframe.allTime => true,
    };
  }
}
