import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/wallet.dart';

class SeedData {
  const SeedData._();

  static List<Wallet> initialWallets(DateTime now) => [
        Wallet(
          name: 'Cash',
          type: WalletType.cash,
          balance: 0,
          iconName: 'payments',
          colorHex: 0xFF0F766E,
          isDefault: true,
          createdAt: now,
        ),
        Wallet(
          name: 'BCA',
          type: WalletType.bank,
          balance: 0,
          iconName: 'account_balance',
          colorHex: 0xFF1D4ED8,
          isDefault: false,
          createdAt: now,
        ),
        Wallet(
          name: 'GoPay',
          type: WalletType.ewallet,
          balance: 0,
          iconName: 'account_balance_wallet',
          colorHex: 0xFF0284C7,
          isDefault: false,
          createdAt: now,
        ),
      ];

  static const List<Category> initialCategories = [
    // Pengeluaran
    Category(
      name: 'Makan & Minum',
      type: CategoryType.expense,
      iconName: 'restaurant',
      colorHex: 0xFFEA580C,
    ),
    Category(
      name: 'Jajan',
      type: CategoryType.expense,
      iconName: 'local_cafe',
      colorHex: 0xFFD97706,
    ),
    Category(
      name: 'Transportasi',
      type: CategoryType.expense,
      iconName: 'directions_car',
      colorHex: 0xFF2563EB,
    ),
    Category(
      name: 'Belanja',
      type: CategoryType.expense,
      iconName: 'shopping_bag',
      colorHex: 0xFF9333EA,
    ),
    Category(
      name: 'Tagihan',
      type: CategoryType.expense,
      iconName: 'receipt_long',
      colorHex: 0xFFDC2626,
    ),
    Category(
      name: 'Keluarga',
      type: CategoryType.expense,
      iconName: 'family_restroom',
      colorHex: 0xFFDB2777,
    ),
    Category(
      name: 'Lainnya',
      type: CategoryType.expense,
      iconName: 'more_horiz',
      colorHex: 0xFF64748B,
    ),
    // Pemasukan
    Category(
      name: 'Gaji',
      type: CategoryType.income,
      iconName: 'work',
      colorHex: 0xFF059669,
    ),
    Category(
      name: 'Bonus',
      type: CategoryType.income,
      iconName: 'card_giftcard',
      colorHex: 0xFF0D9488,
    ),
    Category(
      name: 'Lainnya',
      type: CategoryType.income,
      iconName: 'add_circle',
      colorHex: 0xFF475569,
    ),
  ];

  static BudgetSettings initialBudgetSettings(DateTime now) => BudgetSettings(
        id: 1,
        monthlyBudget: 3000000,
        fixedBills: 500000,
        savingsTarget: 0,
        resetDay: 1,
        updatedAt: now,
      );
}
