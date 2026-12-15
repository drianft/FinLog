import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finlog/core/models/transaction_model.dart';
import 'package:finlog/core/theme/app_theme.dart';
import 'package:finlog/core/utils/currency_formatter.dart';
import 'package:finlog/features/transactions/providers/finance_providers.dart';
import 'package:finlog/features/transactions/widgets/transaction_history_section.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    final nextMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    final daysInNextMonth =
        DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    final clampedDay = _selectedDay.day.clamp(1, daysInNextMonth);
    setState(() {
      _focusedMonth = DateTime(nextMonth.year, nextMonth.month, 1);
      _selectedDay = DateTime(nextMonth.year, nextMonth.month, clampedDay);
    });
  }

  void _jumpToToday() {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
  }

  void _selectDay(DateTime day) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDay = DateTime(day.year, day.month, day.day);
      _focusedMonth = DateTime(day.year, day.month, 1);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final financeAsync = ref.watch(financeControllerProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isViewingToday = _isSameDay(_selectedDay, today) &&
        _focusedMonth.year == today.year &&
        _focusedMonth.month == today.month;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Keuangan'),
        actions: [
          if (!isViewingToday)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: _jumpToToday,
                icon: const Icon(Icons.today_rounded, size: 17),
                label: const Text('Hari ini'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primarySeed,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
        ],
      ),
      body: financeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat kalender: $err')),
        data: (finance) {
          final monthSummaries = <int, _DaySummary>{};
          var monthExpense = 0;
          var monthIncome = 0;

          final selectedDayTxs = <TransactionModel>[];

          for (final tx in finance.transactions) {
            final d = tx.transactionDate;
            if (d.year == _focusedMonth.year &&
                d.month == _focusedMonth.month) {
              final summary = monthSummaries.putIfAbsent(
                d.day,
                () => _DaySummary(),
              );
              switch (tx.type) {
                case TransactionType.expense:
                  summary.expense += tx.amount;
                  monthExpense += tx.amount;
                case TransactionType.income:
                  summary.income += tx.amount;
                  monthIncome += tx.amount;
                case TransactionType.transfer:
                  summary.hasTransfer = true;
              }
              summary.count++;
            }

            if (_isSameDay(d, _selectedDay)) {
              selectedDayTxs.add(tx);
            }
          }

          final selectedExpense = selectedDayTxs
              .where((t) => t.type == TransactionType.expense)
              .fold<int>(0, (s, t) => s + t.amount);
          final selectedIncome = selectedDayTxs
              .where((t) => t.type == TransactionType.income)
              .fold<int>(0, (s, t) => s + t.amount);
          final monthNet = monthIncome - monthExpense;

          final relativeTag = CurrencyFormatter.formatDateLabel(_selectedDay);
          final showRelativeBadge =
              relativeTag == 'Hari ini' || relativeTag == 'Kemarin' || relativeTag == 'Besok';

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(financeControllerProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                // Month Selector
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Bulan sebelumnya',
                        onPressed: () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        CurrencyFormatter.formatMonthYear(_focusedMonth),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Bulan berikutnya',
                        onPressed: () => _changeMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Monthly quick totals strip
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MiniMetric(
                          label: 'Pemasukan',
                          value: CurrencyFormatter.formatCompact(monthIncome),
                          color: AppTheme.incomeGreen,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.grey.shade200,
                      ),
                      Expanded(
                        child: _MiniMetric(
                          label: 'Pengeluaran',
                          value: CurrencyFormatter.formatCompact(monthExpense),
                          color: AppTheme.expenseRed,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.grey.shade200,
                      ),
                      Expanded(
                        child: _MiniMetric(
                          label: 'Selisih',
                          value:
                              '${monthNet > 0 ? "+" : ""}${CurrencyFormatter.formatCompact(monthNet)}',
                          color: monthNet >= 0
                              ? AppTheme.primarySeed
                              : AppTheme.expenseRed,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Interactive Calendar Grid Card
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      // Weekday headers (Sen - Min)
                      Row(
                        children: const [
                          'Sen',
                          'Sel',
                          'Rab',
                          'Kam',
                          'Jum',
                          'Sab',
                          'Min',
                        ]
                            .map(
                              (label) => Expanded(
                                child: Center(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: label == 'Min'
                                          ? AppTheme.expenseRed
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      _buildMonthGrid(
                        focusedMonth: _focusedMonth,
                        today: today,
                        selectedDay: _selectedDay,
                        summaries: monthSummaries,
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: Colors.grey.shade100),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          _LegendDot(
                            color: AppTheme.expenseRed,
                            label: 'Pengeluaran',
                          ),
                          SizedBox(width: 14),
                          _LegendDot(
                            color: AppTheme.incomeGreen,
                            label: 'Pemasukan',
                          ),
                          SizedBox(width: 14),
                          _LegendDot(
                            color: AppTheme.transferBlue,
                            label: 'Transfer',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Selected Day Header & Breakdown
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  CurrencyFormatter.formatFullDateWithWeekday(
                                    _selectedDay,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (showRelativeBadge) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primarySeed
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    relativeTag,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primarySeed,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            selectedDayTxs.isEmpty
                                ? 'Belum ada catatan transaksi'
                                : '${selectedDayTxs.length} transaksi tercatat',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Selected day expense / income pills
                if (selectedDayTxs.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _DayTotalPill(
                          label: 'Keluar',
                          amount: selectedExpense,
                          color: AppTheme.expenseRed,
                          icon: Icons.arrow_upward_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DayTotalPill(
                          label: 'Masuk',
                          amount: selectedIncome,
                          color: AppTheme.incomeGreen,
                          icon: Icons.arrow_downward_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: selectedDayTxs.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 62,
                        color: Colors.grey.shade100,
                      ),
                      itemBuilder: (context, idx) {
                        final tx = selectedDayTxs[idx];
                        return TransactionTile(
                          tx: tx,
                          finance: finance,
                          onTap: () => showTransactionDetailSheet(
                            context,
                            tx: tx,
                            finance: finance,
                            onDelete: () => _handleDelete(tx),
                            onEdit: _handleEdit,
                          ),
                        );
                      },
                    ),
                  ),
                ] else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_available_rounded,
                          size: 38,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tidak ada transaksi di tanggal ini',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ketuk tanggal lain yang bertanda titik untuk membaca pengeluaranmu, atau catat transaksi baru di Beranda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthGrid({
    required DateTime focusedMonth,
    required DateTime today,
    required DateTime selectedDay,
    required Map<int, _DaySummary> summaries,
  }) {
    final firstDayOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final leadingEmpty = firstDayOfMonth.weekday - 1; // Monday = 0
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final rowCount = totalCells ~/ 7;

    return Column(
      children: List.generate(rowCount, (row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 54));
              }

              final cellDate =
                  DateTime(focusedMonth.year, focusedMonth.month, dayNum);
              final isSelected = _isSameDay(cellDate, selectedDay);
              final isToday = _isSameDay(cellDate, today);
              final summary = summaries[dayNum];

              String? compactBadge;
              Color badgeColor = AppTheme.expenseRed;
              if (summary != null) {
                if (summary.expense > 0) {
                  compactBadge =
                      '-${CurrencyFormatter.formatCompactNoSymbol(summary.expense)}';
                  badgeColor = AppTheme.expenseRed;
                } else if (summary.income > 0) {
                  compactBadge =
                      '+${CurrencyFormatter.formatCompactNoSymbol(summary.income)}';
                  badgeColor = AppTheme.incomeGreen;
                }
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: isSelected
                        ? AppTheme.primarySeed
                        : isToday
                            ? AppTheme.primarySeed.withValues(alpha: 0.08)
                            : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isToday && !isSelected
                          ? BorderSide(
                              color: AppTheme.primarySeed.withValues(alpha: 0.55),
                              width: 1.3,
                            )
                          : BorderSide.none,
                    ),
                    child: InkWell(
                      key: Key(
                        'cal_day_${focusedMonth.year}_${focusedMonth.month}_$dayNum',
                      ),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _selectDay(cellDate),
                      child: SizedBox(
                        height: 54,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : col == 6
                                        ? AppTheme.expenseRed
                                        : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            if (compactBadge != null)
                              Text(
                                compactBadge,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.92)
                                      : badgeColor,
                                ),
                              )
                            else
                              const SizedBox(height: 11),
                            const SizedBox(height: 2),
                            if (summary != null)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (summary.expense > 0)
                                    _SmallDot(
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.expenseRed,
                                    ),
                                  if (summary.income > 0)
                                    _SmallDot(
                                      color: isSelected
                                          ? const Color(0xFF99F6E4)
                                          : AppTheme.incomeGreen,
                                    ),
                                  if (summary.hasTransfer)
                                    _SmallDot(
                                      color: isSelected
                                          ? Colors.white70
                                          : AppTheme.transferBlue,
                                    ),
                                ],
                              )
                            else
                              const SizedBox(height: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Future<void> _handleEdit(TransactionModel updated) async {
    HapticFeedback.mediumImpact();
    await ref
        .read(financeControllerProvider.notifier)
        .updateTransaction(updated);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Transaksi berhasil diperbarui'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
        persist: false,
        dismissDirection: DismissDirection.horizontal,
      ),
    );
  }

  Future<void> _handleDelete(TransactionModel tx) async {
    if (tx.id == null) return;
    final deleted = await ref
        .read(financeControllerProvider.notifier)
        .deleteTransaction(tx.id!);
    if (!mounted || deleted == null) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Transaksi dihapus'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        persist: false,
        dismissDirection: DismissDirection.horizontal,
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () {
            ref
                .read(financeControllerProvider.notifier)
                .restoreTransaction(deleted);
          },
        ),
      ),
    );
  }
}

class _DaySummary {
  int expense = 0;
  int income = 0;
  bool hasTransfer = false;
  int count = 0;
}

class _SmallDot extends StatelessWidget {
  const _SmallDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4.5,
      height: 4.5,
      margin: const EdgeInsets.symmetric(horizontal: 1.2),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DayTotalPill extends StatelessWidget {
  const _DayTotalPill({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                Text(
                  CurrencyFormatter.formatRupiah(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
