import 'package:intl/intl.dart';

/// IST helpers. The backend owns all business time (cutoff 20:00, lockout 07:00)
/// and returns/accepts IST date strings "YYYY-MM-DD". The app only *displays*
/// IST and stamps offline actions with an absolute instant (UTC ISO), which the
/// server re-interprets in IST — so changing the phone clock changes nothing.
class Ist {
  Ist._();

  /// Asia/Kolkata is a fixed +05:30 offset (no DST), so we can derive the IST
  /// "today" from the device's UTC clock without a tz database.
  static const _offset = Duration(hours: 5, minutes: 30);

  static DateTime nowIst() => DateTime.now().toUtc().add(_offset);

  /// IST calendar date string for `now`, e.g. "2026-12-07".
  static String todayString() => dateString(nowIst());

  /// Tomorrow in IST (the usual earliest editable delivery date pre-cutoff).
  static String tomorrowString() =>
      dateString(nowIst().add(const Duration(days: 1)));

  static String dateString(DateTime istWallClock) =>
      DateFormat('yyyy-MM-dd').format(istWallClock);

  /// Parse an IST "YYYY-MM-DD" into a local DateTime for calendar math/display.
  static DateTime parse(String yyyyMmDd) => DateTime.parse(yyyyMmDd);

  /// "2026-12-07" → "Mon, 7 Dec".
  static String pretty(String yyyyMmDd) {
    try {
      return DateFormat('EEE, d MMM').format(DateTime.parse(yyyyMmDd));
    } catch (_) {
      return yyyyMmDd;
    }
  }

  /// "2026-12-07" → "7 December 2026".
  static String longDate(String yyyyMmDd) {
    try {
      return DateFormat('d MMMM yyyy').format(DateTime.parse(yyyyMmDd));
    } catch (_) {
      return yyyyMmDd;
    }
  }

  /// Absolute instant for an offline action: server re-reads it in IST.
  static String nowActionStamp() => DateTime.now().toUtc().toIso8601String();
}
