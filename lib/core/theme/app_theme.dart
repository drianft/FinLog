import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  static const Color primarySeed = Color(0xFF0D766E);
  static const Color evergreen = Color(0xFF104E46);
  static const Color mint = Color(0xFF76E4C4);
  static const Color selected = Color(0xFFD5F3E9);
  static const Color canvas = Color(0xFFF5F8F7);
  static const Color ink = Color(0xFF172B28);
  static const Color muted = Color(0xFF506762);
  static const Color line = Color(0xFFD9E5E0);
  static const Color expenseRed = Color(0xFFC03942);
  static const Color incomeGreen = Color(0xFF087A55);
  static const Color transferBlue = Color(0xFF315F94);
  static const Color warningAmber = Color(0xFF92550B);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primarySeed,
      brightness: Brightness.light,
      primary: primarySeed,
      onPrimary: Colors.white,
      onSurface: ink,
      onSurfaceVariant: muted,
      surface: Colors.white,
      secondaryContainer: selected,
      onSecondaryContainer: evergreen,
      outlineVariant: line,
      error: expenseRed,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        indicatorColor: selected,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            color: active ? evergreen : muted,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: line),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFECF2F0),
        hintStyle: const TextStyle(color: muted),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primarySeed, width: 1.5),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: selected,
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}

class AppIcons {
  const AppIcons._();

  static IconData fromName(String iconName) {
    switch (iconName) {
      case 'payments':
        return Icons.payments_rounded;
      case 'account_balance':
        return Icons.account_balance_rounded;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_rounded;
      case 'credit_card':
        return Icons.credit_card_rounded;
      case 'savings':
        return Icons.savings_rounded;
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'local_cafe':
        return Icons.local_cafe_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      case 'receipt_long':
        return Icons.receipt_long_rounded;
      case 'family_restroom':
        return Icons.family_restroom_rounded;
      case 'work':
        return Icons.work_rounded;
      case 'card_giftcard':
        return Icons.card_giftcard_rounded;
      case 'add_circle':
        return Icons.add_circle_outline_rounded;
      case 'more_horiz':
      default:
        return Icons.category_rounded;
    }
  }
}
