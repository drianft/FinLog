import 'package:intl/intl.dart';

class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _idrNumber = NumberFormat('#,##0', 'id_ID');

  /// Formats integer Rupiah value to e.g. `Rp15.000` or `-Rp15.000`.
  static String formatRupiah(int amount, {bool showPlusSign = false}) {
    final isNegative = amount < 0;
    final formatted = _idrNumber.format(amount.abs());
    if (isNegative) {
      return '-Rp$formatted';
    }
    if (showPlusSign && amount > 0) {
      return '+Rp$formatted';
    }
    return 'Rp$formatted';
  }

  /// Formats compact Rupiah for cards/charts, e.g. `Rp1,5 jt`, `Rp250 rb`.
  static String formatCompact(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000000) {
      final val = (abs / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp${_trimTrailingZero(val)} M';
    }
    if (abs >= 1000000) {
      final val = (abs / 1000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${sign}Rp${_trimTrailingZero(val)} jt';
    }
    if (abs >= 1000) {
      final val = (abs / 1000).toStringAsFixed(abs % 1000 == 0 ? 0 : 1).replaceAll('.', ',');
      return '${sign}Rp${_trimTrailingZero(val)} rb';
    }
    return '${sign}Rp$abs';
  }

  static String _trimTrailingZero(String value) {
    return value.endsWith(',0') ? value.substring(0, value.length - 2) : value;
  }

  static const List<String> _monthShortId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthFullId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _weekdayFullId = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// Ultra-compact label for tight spaces like calendar day cells, e.g. `15rb`, `1,5jt`.
  static String formatCompactNoSymbol(int amount) {
    final abs = amount.abs();
    if (abs >= 1000000000) {
      final val = (abs / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${_trimTrailingZero(val)}M';
    }
    if (abs >= 1000000) {
      final val = (abs / 1000000).toStringAsFixed(1).replaceAll('.', ',');
      return '${_trimTrailingZero(val)}jt';
    }
    if (abs >= 1000) {
      final val = (abs / 1000)
          .toStringAsFixed(abs >= 10000 || abs % 1000 == 0 ? 0 : 1)
          .replaceAll('.', ',');
      return '${_trimTrailingZero(val)}rb';
    }
    return '$abs';
  }

  /// Formats a date relative to [referenceDate] (e.g., `Hari ini`, `Kemarin`, `13 Des 2026`).
  static String formatDateLabel(DateTime date, {DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    if (diff == -1) return 'Besok';
    return '${date.day} ${_monthShortId[date.month - 1]} ${date.year}';
  }

  static String formatFullDateWithWeekday(DateTime date) {
    final weekday = _weekdayFullId[date.weekday - 1];
    final month = _monthFullId[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  static String formatShortDate(DateTime date) {
    return '${date.day} ${_monthShortId[date.month - 1]}';
  }

  static String formatMonthYear(DateTime date) {
    return '${_monthFullId[date.month - 1]} ${date.year}';
  }
}
