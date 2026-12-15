import 'package:finlog/core/database/finance_repository.dart';
import 'package:finlog/core/models/category.dart';
import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/utils/budget_evaluator.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/core/utils/safe_spend_calculator.dart';
import 'package:finlog/features/parser/models/parse_models.dart';

class QaAnswer {
  const QaAnswer({
    required this.question,
    required this.headline,
    required this.body,
    required this.highlightValue,
    required this.isPositive,
    required this.timestamp,
  });

  final String question;
  final String headline;
  final String body;
  final String highlightValue;
  final bool isPositive;
  final DateTime timestamp;
}

class FinanceQaService {
  const FinanceQaService(this._db);

  final FinanceRepository _db;

  Future<QaAnswer> answer(FinanceQuery query, {DateTime? now}) async {
    final current = now ?? DateTime.now();

    switch (query.queryType) {
      case FinanceQueryType.categorySpend:
        return _answerCategorySpend(query, current);
      case FinanceQueryType.totalSpend:
        return _answerTotalSpend(query, current);
      case FinanceQueryType.totalIncome:
        return _answerTotalIncome(query, current);
      case FinanceQueryType.walletBalance:
        return _answerWalletBalance(query, current);
      case FinanceQueryType.affordabilityCheck:
        return _answerAffordability(query, current);
      case FinanceQueryType.topCategories:
        return _answerTopCategories(query, current);
      case FinanceQueryType.safeSpendToday:
        return _answerSafeSpendToday(query, current);
      case FinanceQueryType.budgetEvaluation:
        return _answerBudgetEvaluation(query, current);
    }
  }

  (DateTime? start, DateTime? end) _dateRange(
    QueryTimeframe timeframe,
    DateTime now,
  ) {
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    switch (timeframe) {
      case QueryTimeframe.today:
        return (DateTime(now.year, now.month, now.day), endOfToday);
      case QueryTimeframe.yesterday:
        final yesterday =
            DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
        final endOfYesterday = DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          23,
          59,
          59,
          999,
        );
        return (yesterday, endOfYesterday);
      case QueryTimeframe.thisWeek:
        final startOfWeek =
            DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
        return (startOfWeek, endOfToday);
      case QueryTimeframe.thisMonth:
        return (DateTime(now.year, now.month, 1), endOfToday);
      case QueryTimeframe.lastMonth:
        final start = DateTime(now.year, now.month - 1, 1);
        final end = DateTime(now.year, now.month, 0, 23, 59, 59, 999);
        return (start, end);
      case QueryTimeframe.allTime:
        return (null, null);
    }
  }

  Future<QaAnswer> _answerCategorySpend(
    FinanceQuery query,
    DateTime now,
  ) async {
    final (start, end) = _dateRange(query.timeframe, now);
    final categories = await _db.getCategories(type: CategoryType.expense);
    final target = categories
        .where(
          (c) =>
              query.categoryName != null &&
              c.name.toLowerCase() == query.categoryName!.toLowerCase(),
        )
        .firstOrNull;

    if (target == null) {
      return _answerTotalSpend(query, now);
    }

    final catTotal = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
      categoryId: target.id,
    );
    final catCount = await _db.countTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
      categoryId: target.id,
    );
    final allTotal = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
    );

    final share = allTotal > 0 ? ((catTotal / allTotal) * 100).round() : 0;
    final body = catCount == 0
        ? 'Belum ada pengeluaran untuk kategori ${target.name} pada ${query.timeframe.label}.'
        : 'Tercatat $catCount transaksi ${target.name} ${query.timeframe.label} ($share% dari total pengeluaran ${CurrencyFormatter.formatRupiah(allTotal)}).';

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Pengeluaran ${target.name} (${query.timeframe.label})',
      body: body,
      highlightValue: CurrencyFormatter.formatRupiah(catTotal),
      isPositive: catTotal == 0 || share <= 30,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerTotalSpend(FinanceQuery query, DateTime now) async {
    final (start, end) = _dateRange(query.timeframe, now);
    final total = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
    );
    final count = await _db.countTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
    );

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Total pengeluaran ${query.timeframe.label}',
      body: count == 0
          ? 'Belum ada pengeluaran tercatat untuk ${query.timeframe.label}.'
          : 'Total dari $count transaksi pengeluaran pada ${query.timeframe.label}.',
      highlightValue: CurrencyFormatter.formatRupiah(total),
      isPositive: total == 0,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerTotalIncome(FinanceQuery query, DateTime now) async {
    final (start, end) = _dateRange(query.timeframe, now);
    final total = await _db.sumTransactions(
      type: TransactionType.income,
      startDate: start,
      endDate: end,
    );
    final count = await _db.countTransactions(
      type: TransactionType.income,
      startDate: start,
      endDate: end,
    );

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Total pemasukan ${query.timeframe.label}',
      body: count == 0
          ? 'Belum ada pemasukan tercatat untuk ${query.timeframe.label}.'
          : 'Berasal dari $count transaksi pemasukan pada ${query.timeframe.label}.',
      highlightValue: CurrencyFormatter.formatRupiah(total, showPlusSign: true),
      isPositive: true,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerWalletBalance(
    FinanceQuery query,
    DateTime now,
  ) async {
    final wallets = await _db.getWallets();
    if (query.walletName != null) {
      final wallet = wallets
          .where(
            (w) => w.name.toLowerCase() == query.walletName!.toLowerCase(),
          )
          .firstOrNull;
      if (wallet != null) {
        return QaAnswer(
          question: query.rawQuestion,
          headline: 'Saldo dompet ${wallet.name}',
          body: 'Tipe ${wallet.type.label}. Total saldo semua dompet saat ini ${CurrencyFormatter.formatRupiah(wallets.fold(0, (sum, w) => sum + w.balance))}.',
          highlightValue: CurrencyFormatter.formatRupiah(wallet.balance),
          isPositive: wallet.balance >= 0,
          timestamp: now,
        );
      }
    }

    final total = wallets.fold(0, (sum, w) => sum + w.balance);
    final breakdown = wallets
        .map((w) => '${w.name}: ${CurrencyFormatter.formatRupiah(w.balance)}')
        .join(' • ');

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Total saldo semua dompet',
      body: breakdown,
      highlightValue: CurrencyFormatter.formatRupiah(total),
      isPositive: total >= 0,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerAffordability(
    FinanceQuery query,
    DateTime now,
  ) async {
    final amount = query.amountToCheck ?? 0;
    final itemLabel = query.itemName != null && query.itemName!.isNotEmpty
        ? 'beli ${query.itemName}'
        : 'transaksi ini';

    final settings = await _db.getBudgetSettings();
    final wallets = await _db.getWallets();
    final totalBalance = wallets.fold(0, (sum, w) => sum + w.balance);

    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final spentMonth = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: startOfMonth,
      endDate: endOfToday,
    );
    final spentToday = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: startOfToday,
      endDate: endOfToday,
    );
    final (fixedMonth, fixedToday) = await _fixedBillsSpent(
      startOfMonth: startOfMonth,
      startOfToday: startOfToday,
      endOfToday: endOfToday,
    );

    final snapshot = SafeSpendCalculator.calculate(
      settings: settings,
      spentThisMonth: spentMonth,
      spentToday: spentToday,
      fixedBillsSpentThisMonth: fixedMonth,
      fixedBillsSpentToday: fixedToday,
      now: now,
    );
    final check = snapshot.assessPurchase(
      amount,
      totalWalletBalance: totalBalance > 0 ? totalBalance : null,
    );

    if (check.isSafeToday && check.hasEnoughBalance) {
      return QaAnswer(
        question: query.rawQuestion,
        headline: 'Aman buat $itemLabel!',
        body:
            'Masih masuk batas Aman Jajan Hari Ini (${CurrencyFormatter.formatRupiah(snapshot.safeToSpendToday)}). Setelah ini, sisa jatah hari ini ${CurrencyFormatter.formatRupiah(check.remainingAfterToday)}.',
        highlightValue: 'Aman (${CurrencyFormatter.formatRupiah(amount)})',
        isPositive: true,
        timestamp: now,
      );
    }

    if (check.isSafeMonthly && check.hasEnoughBalance) {
      final newDaily = snapshot.daysRemainingInMonth > 1
          ? ((check.remainingAfterMonth) / (snapshot.daysRemainingInMonth - 1))
              .floor()
          : check.remainingAfterMonth;
      return QaAnswer(
        question: query.rawQuestion,
        headline: 'Boleh, tapi melewati jatah harian',
        body:
            'Jatah aman hari ini tinggal ${CurrencyFormatter.formatRupiah(snapshot.safeToSpendToday)}, namun budget bulanan masih cukup (sisa ${CurrencyFormatter.formatRupiah(check.remainingAfterMonth)}). Besok jatah harian turun jadi sekitar ${CurrencyFormatter.formatRupiah(newDaily)}/hari.',
        highlightValue: 'Waspada (${CurrencyFormatter.formatRupiah(amount)})',
        isPositive: false,
        timestamp: now,
      );
    }

    if (!check.hasEnoughBalance) {
      return QaAnswer(
        question: query.rawQuestion,
        headline: 'Saldo dompet belum mencukupi',
        body:
            'Total saldo semua dompet saat ini ${CurrencyFormatter.formatRupiah(totalBalance)}, kurang ${CurrencyFormatter.formatRupiah(amount - totalBalance)} untuk $itemLabel.',
        highlightValue: 'Belum Aman',
        isPositive: false,
        timestamp: now,
      );
    }

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Kurang aman — melebihi sisa budget bulan ini',
      body:
          'Sisa budget bulan ini tinggal ${CurrencyFormatter.formatRupiah(snapshot.remainingMonth)}. Jika tetap lanjut, budget bulan ini minus ${CurrencyFormatter.formatRupiah(check.remainingAfterMonth.abs())}.',
      highlightValue: 'Over Budget',
      isPositive: false,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerTopCategories(
    FinanceQuery query,
    DateTime now,
  ) async {
    final (start, end) = _dateRange(query.timeframe, now);
    final breakdown = await _db.getExpenseBreakdown(
      startDate: start ?? DateTime(2000),
      endDate: end ?? now,
    );

    if (breakdown.isEmpty) {
      return QaAnswer(
        question: query.rawQuestion,
        headline: 'Belum ada data pengeluaran (${query.timeframe.label})',
        body: 'Mulai catat transaksimu lewat kolom chat di bawah.',
        highlightValue: 'Rp0',
        isPositive: true,
        timestamp: now,
      );
    }

    final top = breakdown.first;
    final summaryLines = breakdown
        .take(3)
        .map(
          (b) =>
              '${b.category.name}: ${CurrencyFormatter.formatRupiah(b.totalAmount)} (${b.transactionCount}x)',
        )
        .join(' • ');

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Kategori terbesar ${query.timeframe.label}: ${top.category.name}',
      body: summaryLines,
      highlightValue: CurrencyFormatter.formatRupiah(top.totalAmount),
      isPositive: false,
      timestamp: now,
    );
  }

  Future<QaAnswer> _answerSafeSpendToday(
    FinanceQuery query,
    DateTime now,
  ) async {
    final settings = await _db.getBudgetSettings();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final spentMonth = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: startOfMonth,
      endDate: endOfToday,
    );
    final spentToday = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: startOfToday,
      endDate: endOfToday,
    );
    final (fixedMonth, fixedToday) = await _fixedBillsSpent(
      startOfMonth: startOfMonth,
      startOfToday: startOfToday,
      endOfToday: endOfToday,
    );

    final snapshot = SafeSpendCalculator.calculate(
      settings: settings,
      spentThisMonth: spentMonth,
      spentToday: spentToday,
      fixedBillsSpentThisMonth: fixedMonth,
      fixedBillsSpentToday: fixedToday,
      now: now,
    );

    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Aman Jajan Hari Ini (${snapshot.status.label})',
      body:
          'Jatah harian ${CurrencyFormatter.formatRupiah(snapshot.dailyAllowance)}, terpakai hari ini ${CurrencyFormatter.formatRupiah(snapshot.spentToday)}. Sisa budget bulan ini ${CurrencyFormatter.formatRupiah(snapshot.remainingMonth)} untuk ${snapshot.daysRemainingInMonth} hari lagi.',
      highlightValue: CurrencyFormatter.formatRupiah(snapshot.safeToSpendToday),
      isPositive: snapshot.status == SafeSpendStatus.aman,
      timestamp: now,
    );
  }

  Future<(int monthFixed, int todayFixed)> _fixedBillsSpent({
    required DateTime startOfMonth,
    required DateTime startOfToday,
    required DateTime endOfToday,
  }) async {
    final monthBreakdown = await _db.getExpenseBreakdown(
      startDate: startOfMonth,
      endDate: endOfToday,
    );
    final todayBreakdown = await _db.getExpenseBreakdown(
      startDate: startOfToday,
      endDate: endOfToday,
    );
    final monthFixed = monthBreakdown
        .where((b) => BudgetEvaluator.isFixedObligationCategory(b.category.name))
        .fold<int>(0, (sum, b) => sum + b.totalAmount);
    final todayFixed = todayBreakdown
        .where((b) => BudgetEvaluator.isFixedObligationCategory(b.category.name))
        .fold<int>(0, (sum, b) => sum + b.totalAmount);
    return (monthFixed, todayFixed);
  }

  Future<QaAnswer> _answerBudgetEvaluation(
    FinanceQuery query,
    DateTime now,
  ) async {
    final timeframe = query.timeframe == QueryTimeframe.lastMonth
        ? QueryTimeframe.lastMonth
        : QueryTimeframe.thisMonth;
    final (start, end) = _dateRange(timeframe, now);
    final periodMonth = timeframe == QueryTimeframe.lastMonth
        ? DateTime(now.year, now.month - 1, 1)
        : DateTime(now.year, now.month, 1);

    final settings = await _db.getBudgetSettings();
    final totalIncome = await _db.sumTransactions(
      type: TransactionType.income,
      startDate: start,
      endDate: end,
    );
    final totalExpense = await _db.sumTransactions(
      type: TransactionType.expense,
      startDate: start,
      endDate: end,
    );
    final breakdown = await _db.getExpenseBreakdown(
      startDate: start ?? DateTime(2000),
      endDate: end ?? now,
    );

    final eval = BudgetEvaluator.evaluate(
      periodMonth: periodMonth,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      breakdown: breakdown,
      currentSettings: settings,
      periodLabelOverride: timeframe.label,
    );

    final summaryBody = eval.insights.take(2).join(' ');
    return QaAnswer(
      question: query.rawQuestion,
      headline: 'Evaluasi Keuangan (${timeframe.label})',
      body: summaryBody,
      highlightValue: eval.healthStatus.label,
      isPositive: eval.healthStatus == BudgetHealthStatus.sehat,
      timestamp: now,
    );
  }
}
