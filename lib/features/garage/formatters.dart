import 'package:intl/intl.dart';

final NumberFormat _thousands = NumberFormat.decimalPattern('en_US');
final DateFormat _monthDay = DateFormat('MMM d', 'en_US');
final DateFormat _monthDayYear = DateFormat('MMM d, y', 'en_US');

/// 48250 becomes "48,250".
String formatNumber(int value) => _thousands.format(value);

/// 48250 becomes "48,250 mi".
String formatMiles(int miles) => '${formatNumber(miles)} mi';

/// "Mar 12", or "Mar 12, 2024" when [date] is not in the current year.
String formatDate(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return date.year == today.year
      ? _monthDay.format(date)
      : _monthDayYear.format(date);
}

/// 74 becomes "$74" and 74.5 becomes "$74.50".
String formatMoney(double amount) {
  final whole = amount == amount.roundToDouble();
  return '\$${whole ? _thousands.format(amount.round()) : NumberFormat('#,##0.00', 'en_US').format(amount)}';
}
