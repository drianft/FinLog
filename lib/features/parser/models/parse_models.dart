import 'package:finlog/core/models/transaction_model.dart';

enum ParseIntent {
  addTransactions('add_transactions'),
  queryFinance('query_finance'),
  unknown('unknown');

  const ParseIntent(this.value);

  final String value;

  static ParseIntent fromValue(String? value) {
    return ParseIntent.values.firstWhere(
      (i) => i.value == value,
      orElse: () => ParseIntent.unknown,
    );
  }
}

enum ParseSource {
  ai('AI'),
  localRegex('Offline');

  const ParseSource(this.label);

  final String label;
}

class ParsedTransaction {
  const ParsedTransaction({
    required this.type,
    required this.amount,
    this.categoryName,
    required this.walletName,
    this.destinationWalletName,
    this.merchant,
    required this.note,
    required this.date,
    this.confidence = 0.85,
    this.isInternalTransfer = false,
    this.originalCategoryName,
  });

  final TransactionType type;
  final int amount;
  final String? categoryName;
  final String walletName;
  final String? destinationWalletName;
  final String? merchant;
  final String note;
  final DateTime date;
  final double confidence;
  final bool isInternalTransfer;

  /// Tracks the initially parsed category so the app can detect manual
  /// corrections and auto-learn into `merchant_rules`.
  final String? originalCategoryName;

  ParsedTransaction copyWith({
    TransactionType? type,
    int? amount,
    String? categoryName,
    bool clearCategoryName = false,
    String? walletName,
    String? destinationWalletName,
    bool clearDestinationWalletName = false,
    String? merchant,
    bool clearMerchant = false,
    String? note,
    DateTime? date,
    double? confidence,
    bool? isInternalTransfer,
    String? originalCategoryName,
  }) {
    return ParsedTransaction(
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryName:
          clearCategoryName ? null : (categoryName ?? this.categoryName),
      walletName: walletName ?? this.walletName,
      destinationWalletName: clearDestinationWalletName
          ? null
          : (destinationWalletName ?? this.destinationWalletName),
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      note: note ?? this.note,
      date: date ?? this.date,
      confidence: confidence ?? this.confidence,
      isInternalTransfer: isInternalTransfer ?? this.isInternalTransfer,
      originalCategoryName: originalCategoryName ?? this.originalCategoryName,
    );
  }

  factory ParsedTransaction.fromJson(
    Map<String, dynamic> json, {
    required DateTime fallbackDate,
    String defaultWalletName = 'Cash',
  }) {
    final type = TransactionType.fromValue(json['type'] as String? ?? 'expense');
    final categoryName = json['category'] as String?;
    final parsedDate = DateTime.tryParse(json['date'] as String? ?? '');
    return ParsedTransaction(
      type: type,
      amount: (json['amount'] as num?)?.round() ?? 0,
      categoryName: categoryName,
      walletName: (json['wallet'] as String?)?.trim().isNotEmpty == true
          ? (json['wallet'] as String).trim()
          : defaultWalletName,
      destinationWalletName: (json['destinationWallet'] as String?)?.trim(),
      merchant: (json['merchant'] as String?)?.trim(),
      note: (json['note'] as String?)?.trim() ?? '',
      date: parsedDate ?? fallbackDate,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
      isInternalTransfer:
          (json['isInternalTransfer'] as bool?) ?? (type == TransactionType.transfer),
      originalCategoryName: categoryName,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.value,
        'amount': amount,
        'category': categoryName,
        'wallet': walletName,
        'destinationWallet': destinationWalletName,
        'merchant': merchant,
        'note': note,
        'date': date.toIso8601String(),
        'confidence': confidence,
        'isInternalTransfer': isInternalTransfer,
      };
}

enum FinanceQueryType {
  categorySpend('category_spend'),
  totalSpend('total_spend'),
  totalIncome('total_income'),
  walletBalance('wallet_balance'),
  affordabilityCheck('affordability_check'),
  topCategories('top_categories'),
  safeSpendToday('safe_spend_today'),
  budgetEvaluation('budget_evaluation');

  const FinanceQueryType(this.value);

  final String value;

  static FinanceQueryType fromValue(String? value) {
    return FinanceQueryType.values.firstWhere(
      (q) => q.value == value,
      orElse: () => FinanceQueryType.totalSpend,
    );
  }
}

enum QueryTimeframe {
  today('today', 'hari ini'),
  yesterday('yesterday', 'kemarin'),
  thisWeek('this_week', 'minggu ini'),
  thisMonth('this_month', 'bulan ini'),
  lastMonth('last_month', 'bulan lalu'),
  allTime('all_time', 'semua waktu');

  const QueryTimeframe(this.value, this.label);

  final String value;
  final String label;

  static QueryTimeframe fromValue(String? value) {
    return QueryTimeframe.values.firstWhere(
      (t) => t.value == value,
      orElse: () => QueryTimeframe.thisMonth,
    );
  }
}

class FinanceQuery {
  const FinanceQuery({
    required this.queryType,
    this.categoryName,
    this.walletName,
    this.amountToCheck,
    this.itemName,
    this.timeframe = QueryTimeframe.thisMonth,
    required this.rawQuestion,
  });

  final FinanceQueryType queryType;
  final String? categoryName;
  final String? walletName;
  final int? amountToCheck;
  final String? itemName;
  final QueryTimeframe timeframe;
  final String rawQuestion;

  factory FinanceQuery.fromJson(
    Map<String, dynamic> json, {
    required String rawQuestion,
  }) {
    return FinanceQuery(
      queryType: FinanceQueryType.fromValue(json['queryType'] as String?),
      categoryName: json['category'] as String?,
      walletName: json['wallet'] as String?,
      amountToCheck: (json['amountToCheck'] as num?)?.round(),
      itemName: json['itemName'] as String?,
      timeframe: QueryTimeframe.fromValue(json['timeframe'] as String?),
      rawQuestion: rawQuestion,
    );
  }
}

class ParseResult {
  const ParseResult({
    required this.intent,
    this.transactions = const [],
    this.query,
    required this.source,
    required this.rawInput,
    this.warningMessage,
  });

  final ParseIntent intent;
  final List<ParsedTransaction> transactions;
  final FinanceQuery? query;
  final ParseSource source;
  final String rawInput;
  final String? warningMessage;

  bool get hasTransactions =>
      intent == ParseIntent.addTransactions && transactions.isNotEmpty;

  bool get isQuery => intent == ParseIntent.queryFinance && query != null;

  factory ParseResult.fromJson(
    Map<String, dynamic> json, {
    required String rawInput,
    required DateTime fallbackDate,
    String defaultWalletName = 'Cash',
    ParseSource source = ParseSource.ai,
  }) {
    final intent = ParseIntent.fromValue(json['intent'] as String?);
    final rawTxs = json['transactions'];
    final transactions = <ParsedTransaction>[];

    if (rawTxs is List) {
      for (final item in rawTxs) {
        if (item is Map<String, dynamic>) {
          final parsed = ParsedTransaction.fromJson(
            item,
            fallbackDate: fallbackDate,
            defaultWalletName: defaultWalletName,
          );
          if (parsed.amount > 0) {
            transactions.add(parsed);
          }
        }
      }
    }

    FinanceQuery? query;
    if (json['query'] is Map<String, dynamic>) {
      query = FinanceQuery.fromJson(
        json['query'] as Map<String, dynamic>,
        rawQuestion: rawInput,
      );
    }

    return ParseResult(
      intent: intent,
      transactions: transactions,
      query: query,
      source: source,
      rawInput: rawInput,
      warningMessage: json['warning'] as String?,
    );
  }
}
