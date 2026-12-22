import 'package:finlog/core/models/budget_settings.dart';
import 'package:finlog/core/models/wallet.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/safe_spend_calculator.dart';
import 'package:finlog/features/dashboard/widgets/safe_spend_card.dart';
import 'package:finlog/features/wallets/widgets/wallet_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Nominal panjang dan kontrol dompet pada layar sempit', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime(2026, 1, 31);
    final settings = BudgetSettings(
      monthlyBudget: 100000,
      fixedBills: 0,
      updatedAt: now,
    );
    final wallet = Wallet(
      id: 7,
      name: 'Tabungan',
      type: WalletType.bank,
      balance: 12345678901,
      iconName: 'savings',
      colorHex: 0xFF0F766E,
      createdAt: now,
    );
    int? selected;
    Wallet? edited;
    var budgetOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 900),
            textScaler: TextScaler.linear(1.5),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SafeSpendCard(
                    snapshot: SafeSpendCalculator.calculate(
                      settings: settings,
                      spentThisMonth: 150000,
                      spentToday: 150000,
                      now: now,
                    ),
                    settings: settings,
                    onEditBudget: () => budgetOpened = true,
                  ),
                  WalletCarousel(
                    wallets: [wallet],
                    totalBalance: wallet.balance,
                    selectedWalletId: null,
                    onAddWallet: () {},
                    onEditWallet: (w) => edited = w,
                    onSelectWallet: (id) => selected = id,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('-Rp50.000'), findsNWidgets(2));
    expect(find.text('150% terpakai'), findsOneWidget);
    expect(find.text('Rp12.345.678.901'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Atur anggaran bulanan'));
    expect(budgetOpened, isTrue);
    await tester.ensureVisible(find.text('Tabungan'));
    await tester.tap(find.text('Tabungan'));
    expect(selected, 7);
    await tester.tap(find.byTooltip('Edit Tabungan'));
    expect(edited, wallet);
  });
}
