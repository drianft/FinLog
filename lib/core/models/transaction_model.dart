enum TransactionType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan'),
  transfer('transfer', 'Transfer');

  const TransactionType(this.value, this.label);

  final String value;
  final String label;

  static TransactionType fromValue(String value) {
    return TransactionType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => TransactionType.expense,
    );
  }
}

class TransactionModel {
  const TransactionModel({
    this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.walletId,
    this.destinationWalletId,
    this.merchant,
    required this.note,
    required this.transactionDate,
    required this.createdAt,
    this.rawInput,
  });

  final int? id;
  final TransactionType type;
  final int amount;
  final int? categoryId;
  final int walletId;
  final int? destinationWalletId;
  final String? merchant;
  final String note;
  final DateTime transactionDate;
  final DateTime createdAt;
  final String? rawInput;

  TransactionModel copyWith({
    int? id,
    TransactionType? type,
    int? amount,
    int? categoryId,
    bool clearCategoryId = false,
    int? walletId,
    int? destinationWalletId,
    bool clearDestinationWalletId = false,
    String? merchant,
    bool clearMerchant = false,
    String? note,
    DateTime? transactionDate,
    DateTime? createdAt,
    String? rawInput,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      walletId: walletId ?? this.walletId,
      destinationWalletId: clearDestinationWalletId
          ? null
          : (destinationWalletId ?? this.destinationWalletId),
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      rawInput: rawInput ?? this.rawInput,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.value,
      'amount': amount,
      'category_id': categoryId,
      'wallet_id': walletId,
      'destination_wallet_id': destinationWalletId,
      'merchant': merchant,
      'note': note,
      'transaction_date': transactionDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'raw_input': rawInput,
    };
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: (map['id'] as num?)?.toInt(),
      type: TransactionType.fromValue(map['type'] as String? ?? 'expense'),
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      categoryId: (map['category_id'] as num?)?.toInt(),
      walletId: (map['wallet_id'] as num?)?.toInt() ?? 1,
      destinationWalletId: (map['destination_wallet_id'] as num?)?.toInt(),
      merchant: map['merchant'] as String?,
      note: map['note'] as String? ?? '',
      transactionDate:
          DateTime.tryParse(map['transaction_date'] as String? ?? '')
                  ?.toLocal() ??
              DateTime.now(),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
      rawInput: map['raw_input'] as String?,
    );
  }
}
