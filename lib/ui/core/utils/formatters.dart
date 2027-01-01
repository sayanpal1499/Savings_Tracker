import 'package:intl/intl.dart';

/// Shared Indian Rupee & date formatters matching the tracker spreadsheet.
class AppFormatters {
  static final NumberFormat _inrWhole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final DateFormat _shortDate = DateFormat('dd-MMM-yyyy');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');

  static String currency(double amount) {
    if (amount == amount.roundToDouble()) {
      return _inrWhole.format(amount);
    }
    return _inrDecimal.format(amount);
  }

  static String date(DateTime date) => _shortDate.format(date);

  static String monthYear(DateTime date) => _monthYear.format(date);

  static String percent(double ratio) =>
      '${(ratio * 100).toStringAsFixed(1)}%';
}
