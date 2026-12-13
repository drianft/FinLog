enum CategoryType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan');

  const CategoryType(this.value, this.label);

  final String value;
  final String label;

  static CategoryType fromValue(String value) {
    return CategoryType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => CategoryType.expense,
    );
  }
}

class Category {
  const Category({
    this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    this.isSystem = true,
  });

  final int? id;
  final String name;
  final CategoryType type;
  final String iconName;
  final int colorHex;
  final bool isSystem;

  Category copyWith({
    int? id,
    String? name,
    CategoryType? type,
    String? iconName,
    int? colorHex,
    bool? isSystem,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      isSystem: isSystem ?? this.isSystem,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.value,
      'icon_name': iconName,
      'color_hex': colorHex,
      'is_system': isSystem ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, Object?> map) {
    final rawSystem = map['is_system'];
    final isSystem = rawSystem is bool
        ? rawSystem
        : ((rawSystem as num?)?.toInt() ?? 1) == 1;
    return Category(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      type: CategoryType.fromValue(map['type'] as String? ?? 'expense'),
      iconName: map['icon_name'] as String? ?? 'category',
      colorHex: (map['color_hex'] as num?)?.toInt() ?? 0xFF64748B,
      isSystem: isSystem,
    );
  }
}
