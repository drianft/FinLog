import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finlog/core/database/app_database.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/main.dart';

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID');
  });

  testWidgets('Chat input -> 1-Tap confirmation -> Save -> Undo -> Q&A flow',
      (WidgetTester tester) async {
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(() async {
      await tester.runAsync(db.close);
    });

    await tester.runAsync(() => db.database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const FinLogApp(showSplash: false),
      ),
    );
    await _pumpUntil(tester, () => find.text('Cash').evaluate().isNotEmpty);

    // Dashboard & seeded wallets visible
    expect(find.text('FinLog'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Bank'), findsWidgets);
    expect(find.text('E-Wallet'), findsWidgets);

    // 1. Type casual transaction into sticky chat bar
    await tester.enterText(
      find.byKey(const Key('chat_input_field')),
      'Jajan 15 ribu indomaret',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat_send_button')));
    await _pumpUntil(
      tester,
      () => find.text('Konfirmasi 1-Tap').evaluate().isNotEmpty,
    );

    // Confirmation card appears with parsed inline chips
    expect(find.text('Konfirmasi 1-Tap'), findsOneWidget);
    expect(find.text('Rp15.000'), findsWidgets);
    expect(find.text('Jajan'), findsWidgets);

    // 2. Tap Simpan
    await tester.tap(find.text('Simpan'));
    await _pumpUntil(
      tester,
      () => find.text('Konfirmasi 1-Tap').evaluate().isEmpty,
    );

    // Transaction persisted & Undo snackbar displayed
    expect(find.text('Konfirmasi 1-Tap'), findsNothing);
    expect(find.text('Urungkan'), findsOneWidget);
    expect(find.text('Jajan 15 ribu indomaret'), findsWidgets);

    // 3. Ask a finance Q&A question in the same chat bar
    await tester.enterText(
      find.byKey(const Key('chat_input_field')),
      'bulan ini habis berapa buat jajan?',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat_send_button')));
    await _pumpUntil(
      tester,
      () => find.text('Pengeluaran Jajan (bulan ini)').evaluate().isNotEmpty,
    );

    expect(find.text('Pengeluaran Jajan (bulan ini)'), findsOneWidget);
    expect(find.text('Rp15.000'), findsWidgets);

    // 4. Switch to Ringkasan Bulanan tab
    await tester.tap(find.text('Ringkasan'));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Bulanan'), findsOneWidget);
    expect(find.text('Evaluasi Keuangan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pengeluaran per Kategori'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Pengeluaran per Kategori'), findsOneWidget);
  });

  testWidgets('SplashScreen displays FinLog branding and transitions to Home',
      (WidgetTester tester) async {
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(() async {
      await tester.runAsync(db.close);
    });

    await tester.runAsync(() => db.database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const FinLogApp(
          showSplash: true,
          splashMinDuration: Duration(milliseconds: 250),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('finlog_splash_screen')), findsOneWidget);
    expect(find.text('Menyiapkan dompetmu...'), findsOneWidget);

    await _pumpUntil(
      tester,
      () => find.byKey(const Key('finlog_splash_screen')).evaluate().isEmpty,
    );

    expect(find.byKey(const Key('finlog_splash_screen')), findsNothing);
    expect(find.text('Cash'), findsOneWidget);
  });

  testWidgets('Kalender tab & Kemarin filter display yesterday transactions',
      (WidgetTester tester) async {
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(() async {
      await tester.runAsync(db.close);
    });

    await tester.runAsync(() => db.database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const FinLogApp(showSplash: false),
      ),
    );
    await _pumpUntil(tester, () => find.text('Cash').evaluate().isNotEmpty);

    // Record a transaction dated yesterday via chat
    await tester.enterText(
      find.byKey(const Key('chat_input_field')),
      'Kemarin makan bakso 25rb',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat_send_button')));
    await _pumpUntil(
      tester,
      () => find.text('Konfirmasi 1-Tap').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('Simpan'));
    await _pumpUntil(
      tester,
      () => find.text('Konfirmasi 1-Tap').evaluate().isEmpty,
    );

    // Let the 2-second save SnackBar auto-dismiss so it never obscures taps
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Filter Home history by "Kemarin" chip
    final yesterdayChip = find.widgetWithText(ChoiceChip, 'Kemarin');
    await tester.scrollUntilVisible(
      yesterdayChip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(yesterdayChip), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(yesterdayChip);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(yesterdayChip).selected, isTrue);
    expect(find.text('Kemarin makan bakso 25rb'), findsWidgets);

    // Switch to Kalender tab
    await tester.tap(find.text('Kalender'));
    await tester.pumpAndSettle();
    expect(find.text('Kalender Keuangan'), findsOneWidget);

    // Tap yesterday's day cell if in the same month, otherwise navigate prev month
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final today = DateTime.now();
    if (yesterday.month != today.month) {
      await tester.tap(find.byTooltip('Bulan sebelumnya'));
      await tester.pumpAndSettle();
    }

    final dayKey = Key(
      'cal_day_${yesterday.year}_${yesterday.month}_${yesterday.day}',
    );
    await tester.ensureVisible(find.byKey(dayKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(dayKey));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Kemarin makan bakso 25rb'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Kemarin makan bakso 25rb'), findsWidgets);
    expect(find.text('Rp25.000'), findsWidgets);
  });
}
