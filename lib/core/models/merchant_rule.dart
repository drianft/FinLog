class MerchantRule {
  const MerchantRule({
    this.id,
    required this.pattern,
    required this.categoryId,
    this.walletId,
    this.usageCount = 1,
    required this.updatedAt,
  });

  final int? id;
  final String pattern;
  final int categoryId;
  final int? walletId;
  final int usageCount;
  final DateTime updatedAt;

  MerchantRule copyWith({
    int? id,
    String? pattern,
    int? categoryId,
    int? walletId,
    int? usageCount,
    DateTime? updatedAt,
  }) {
    return MerchantRule(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      usageCount: usageCount ?? this.usageCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'pattern': pattern.trim().toLowerCase(),
      'category_id': categoryId,
      'wallet_id': walletId,
      'usage_count': usageCount,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MerchantRule.fromMap(Map<String, Object?> map) {
    return MerchantRule(
      id: (map['id'] as num?)?.toInt(),
      pattern: map['pattern'] as String? ?? '',
      categoryId: (map['category_id'] as num?)?.toInt() ?? 1,
      walletId: (map['wallet_id'] as num?)?.toInt(),
      usageCount: (map['usage_count'] as num?)?.toInt() ?? 1,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}
