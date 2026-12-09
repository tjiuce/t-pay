import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _wholeFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _decimalFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String format(double amount) {
    final rounded = (amount * 100).roundToDouble() / 100;
    if (rounded == rounded.truncateToDouble()) {
      return _wholeFormat.format(rounded);
    }
    return _decimalFormat.format(rounded);
  }
}
