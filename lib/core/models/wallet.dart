enum WalletType {
  cash('cash', 'Tunai'),
  bank('bank', 'Bank'),
  ewallet('ewallet', 'E-Wallet');

  const WalletType(this.value, this.label);

  final String value;
  final String label;

  static WalletType fromValue(String value) {
    return WalletType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => WalletType.cash,
    );
  }
}

class Wallet {
  const Wallet({
    this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.iconName,
    required this.colorHex,
    this.isDefault = false,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final WalletType type;
  final int balance;
  final String iconName;
  final int colorHex;
  final bool isDefault;
  final DateTime createdAt;

  Wallet copyWith({
    int? id,
    String? name,
    WalletType? type,
    int? balance,
    String? iconName,
    int? colorHex,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.value,
      'balance': balance,
      'icon_name': iconName,
      'color_hex': colorHex,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Wallet.fromMap(Map<String, Object?> map) {
    final rawDefault = map['is_default'];
    final isDefault = rawDefault is bool
        ? rawDefault
        : ((rawDefault as num?)?.toInt() ?? 0) == 1;
    return Wallet(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      type: WalletType.fromValue(map['type'] as String? ?? 'cash'),
      balance: (map['balance'] as num?)?.toInt() ?? 0,
      iconName: map['icon_name'] as String? ?? 'wallet',
      colorHex: (map['color_hex'] as num?)?.toInt() ?? 0xFF0F766E,
      isDefault: isDefault,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}
