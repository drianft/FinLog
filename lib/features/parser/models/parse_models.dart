import 'package:finlog/core/models/transaction_model.dart';

enum ParseIntent {
  addTransactions('add_transactions'),
  queryFinance('query_finance'),
  editTransactions('edit_transactions'),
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

enum EditActionType {
  update('update', 'Ubah'),
  delete('delete', 'Hapus');

  const EditActionType(this.value, this.label);

  final String value;
  final String label;

  static EditActionType fromValue(String? value) {
    return EditActionType.values.firstWhere(
      (a) => a.value == value,
      orElse: () => EditActionType.update,
    );
  }
}

class EditCommand {
  const EditCommand({
    this.action = EditActionType.update,
    this.filterWalletName,
    this.filterCategoryName,
    this.filterType,
    this.filterKeyword,
    this.filterTimeframe,
    this.filterMonth,
    this.filterYear,
    this.onlyLatest = false,
    this.newWalletName,
    this.newDestinationWalletName,
    this.newCategoryName,
    this.newType,
    this.newAmount,
    this.newNote,
    this.summary,
    required this.rawInstruction,
  });

  final EditActionType action;
  final String? filterWalletName;
  final String? filterCategoryName;
  final TransactionType? filterType;
  final String? filterKeyword;
  final QueryTimeframe? filterTimeframe;
  final int? filterMonth;
  final int? filterYear;
  final bool onlyLatest;

  final String? newWalletName;
  final String? newDestinationWalletName;
  final String? newCategoryName;
  final TransactionType? newType;
  final int? newAmount;
  final String? newNote;

  final String? summary;
  final String rawInstruction;

  bool get hasMutation =>
      action == EditActionType.delete ||
      newWalletName != null ||
      newDestinationWalletName != null ||
      newCategoryName != null ||
      newType != null ||
      (newAmount != null && newAmount! > 0) ||
      (newNote != null && newNote!.trim().isNotEmpty);

  bool get hasFilter =>
      filterWalletName != null ||
      filterCategoryName != null ||
      filterType != null ||
      (filterKeyword != null && filterKeyword!.trim().isNotEmpty) ||
      filterTimeframe != null ||
      filterMonth != null ||
      onlyLatest;

  EditCommand copyWith({
    EditActionType? action,
    String? filterWalletName,
    bool clearFilterWalletName = false,
    String? filterCategoryName,
    bool clearFilterCategoryName = false,
    TransactionType? filterType,
    bool clearFilterType = false,
    String? filterKeyword,
    bool clearFilterKeyword = false,
    QueryTimeframe? filterTimeframe,
    bool clearFilterTimeframe = false,
    int? filterMonth,
    bool clearFilterMonth = false,
    int? filterYear,
    bool clearFilterYear = false,
    bool? onlyLatest,
    String? newWalletName,
    bool clearNewWalletName = false,
    String? newDestinationWalletName,
    bool clearNewDestinationWalletName = false,
    String? newCategoryName,
    bool clearNewCategoryName = false,
    TransactionType? newType,
    bool clearNewType = false,
    int? newAmount,
    bool clearNewAmount = false,
    String? newNote,
    bool clearNewNote = false,
    String? summary,
    bool clearSummary = false,
    String? rawInstruction,
  }) {
    return EditCommand(
      action: action ?? this.action,
      filterWalletName: clearFilterWalletName
          ? null
          : (filterWalletName ?? this.filterWalletName),
      filterCategoryName: clearFilterCategoryName
          ? null
          : (filterCategoryName ?? this.filterCategoryName),
      filterType: clearFilterType ? null : (filterType ?? this.filterType),
      filterKeyword:
          clearFilterKeyword ? null : (filterKeyword ?? this.filterKeyword),
      filterTimeframe: clearFilterTimeframe
          ? null
          : (filterTimeframe ?? this.filterTimeframe),
      filterMonth: clearFilterMonth ? null : (filterMonth ?? this.filterMonth),
      filterYear: clearFilterYear ? null : (filterYear ?? this.filterYear),
      onlyLatest: onlyLatest ?? this.onlyLatest,
      newWalletName:
          clearNewWalletName ? null : (newWalletName ?? this.newWalletName),
      newDestinationWalletName: clearNewDestinationWalletName
          ? null
          : (newDestinationWalletName ?? this.newDestinationWalletName),
      newCategoryName: clearNewCategoryName
          ? null
          : (newCategoryName ?? this.newCategoryName),
      newType: clearNewType ? null : (newType ?? this.newType),
      newAmount: clearNewAmount ? null : (newAmount ?? this.newAmount),
      newNote: clearNewNote ? null : (newNote ?? this.newNote),
      summary: clearSummary ? null : (summary ?? this.summary),
      rawInstruction: rawInstruction ?? this.rawInstruction,
    );
  }

  static String? _cleanStr(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static TransactionType? _parseNullableType(dynamic value) {
    final s = _cleanStr(value)?.toLowerCase();
    if (s == null) return null;
    for (final t in TransactionType.values) {
      if (t.value == s) return t;
    }
    return null;
  }

  static QueryTimeframe? _parseNullableTimeframe(dynamic value) {
    final s = _cleanStr(value)?.toLowerCase();
    if (s == null || s == 'all_time') return null;
    for (final tf in QueryTimeframe.values) {
      if (tf.value == s) return tf;
    }
    return null;
  }

  factory EditCommand.fromJson(
    Map<String, dynamic> json, {
    required String rawInstruction,
  }) {
    final rawMonth = (json['filterMonth'] as num?)?.round();
    final rawYear = (json['filterYear'] as num?)?.round();
    final rawAmount = (json['newAmount'] as num?)?.round();

    return EditCommand(
      action: EditActionType.fromValue(_cleanStr(json['action'])),
      filterWalletName: _cleanStr(json['filterWallet']),
      filterCategoryName: _cleanStr(json['filterCategory']),
      filterType: _parseNullableType(json['filterType']),
      filterKeyword: _cleanStr(json['filterKeyword']),
      filterTimeframe: _parseNullableTimeframe(json['filterTimeframe']),
      filterMonth:
          rawMonth != null && rawMonth >= 1 && rawMonth <= 12 ? rawMonth : null,
      filterYear: rawYear != null && rawYear >= 2000 && rawYear <= 2100
          ? rawYear
          : null,
      onlyLatest: json['onlyLatest'] == true,
      newWalletName: _cleanStr(json['newWallet']),
      newDestinationWalletName: _cleanStr(json['newDestinationWallet']),
      newCategoryName: _cleanStr(json['newCategory']),
      newType: _parseNullableType(json['newType']),
      newAmount: rawAmount != null && rawAmount > 0 ? rawAmount : null,
      newNote: _cleanStr(json['newNote']),
      summary: _cleanStr(json['summary']),
      rawInstruction: rawInstruction,
    );
  }
}

class ParseResult {
  const ParseResult({
    required this.intent,
    this.transactions = const [],
    this.query,
    this.editCommand,
    required this.source,
    required this.rawInput,
    this.warningMessage,
  });

  final ParseIntent intent;
  final List<ParsedTransaction> transactions;
  final FinanceQuery? query;
  final EditCommand? editCommand;
  final ParseSource source;
  final String rawInput;
  final String? warningMessage;

  bool get hasTransactions =>
      intent == ParseIntent.addTransactions && transactions.isNotEmpty;

  bool get isQuery => intent == ParseIntent.queryFinance && query != null;

  bool get isEdit =>
      intent == ParseIntent.editTransactions &&
      editCommand != null &&
      editCommand!.hasMutation;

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

    EditCommand? editCommand;
    if (json['editCommand'] is Map<String, dynamic>) {
      editCommand = EditCommand.fromJson(
        json['editCommand'] as Map<String, dynamic>,
        rawInstruction: rawInput,
      );
    }

    return ParseResult(
      intent: intent,
      transactions: transactions,
      query: query,
      editCommand: editCommand,
      source: source,
      rawInput: rawInput,
      warningMessage: json['warning'] as String?,
    );
  }
}
