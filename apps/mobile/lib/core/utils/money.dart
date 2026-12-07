import 'package:intl/intl.dart';

/// Money is stored as integer paise everywhere (see apps/api/src/lib/money.ts).
/// Format for display with Indian digit grouping.
class Money {
  Money._();

  static final _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// 117000 → "₹1,170.00". Negative values keep the sign: -5000 → "-₹50.00".
  static String fromPaise(int paise) {
    final rupees = paise / 100.0;
    final text = _inr.format(rupees.abs());
    return paise < 0 ? '-$text' : text;
  }

  /// Compact, no decimals when whole: 117000 → "₹1,170".
  static String compact(int paise) {
    final rupees = paise / 100.0;
    final fmt = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: rupees == rupees.roundToDouble() ? 0 : 2,
    );
    final text = fmt.format(rupees.abs());
    return paise < 0 ? '-$text' : text;
  }

  /// Rupees (double) → paise (int), for building recharge requests.
  static int rupeesToPaise(num rupees) => (rupees * 100).round();
}
