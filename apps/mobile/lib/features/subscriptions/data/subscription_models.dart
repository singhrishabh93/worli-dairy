import '../../catalogue/data/product.dart';

/// Matches the Prisma Subscription (+ included product) returned by
/// /subscriptions.
class Subscription {
  const Subscription({
    required this.id,
    required this.quantity,
    required this.frequency,
    required this.weekdays,
    required this.startDate,
    required this.status,
    required this.product,
  });

  final String id;
  final int quantity;
  final String frequency; // DAILY | ALTERNATE_DAYS | WEEKLY
  final List<int> weekdays; // 0=Sun..6=Sat (WEEKLY only)
  final String startDate;
  final String status; // ACTIVE | PAUSED | CANCELLED
  final Product product;

  bool get isActive => status == 'ACTIVE';
  bool get isPaused => status == 'PAUSED';

  String get frequencyLabel {
    switch (frequency) {
      case 'DAILY':
        return 'Every day';
      case 'ALTERNATE_DAYS':
        return 'Alternate days';
      case 'WEEKLY':
        return 'Weekly';
      default:
        return frequency;
    }
  }

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
        id: json['id'] as String,
        quantity: (json['quantity'] as num).toInt(),
        frequency: json['frequency'] as String? ?? 'DAILY',
        weekdays: ((json['weekdays'] as List?) ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
        startDate: json['startDate'] as String? ?? '',
        status: json['status'] as String? ?? 'ACTIVE',
        product:
            Product.fromJson(Map<String, dynamic>.from(json['product'] as Map)),
      );
}

/// Explains when a change takes effect (8 PM IST cutoff rule).
class ChangeEffect {
  const ChangeEffect({
    required this.effectiveFrom,
    required this.afterCutoff,
    required this.message,
  });

  final String effectiveFrom;
  final bool afterCutoff;
  final String message;

  factory ChangeEffect.fromJson(Map<String, dynamic> json) => ChangeEffect(
        effectiveFrom: json['effectiveFrom'] as String? ?? '',
        afterCutoff: json['afterCutoff'] as bool? ?? false,
        message: json['message'] as String? ?? '',
      );
}

/// One calendar day's status for the consumer calendar.
class CalendarDay {
  const CalendarDay({required this.date, required this.status});
  final String date;
  final String status; // delivered | not_delivered | scheduled | skipped | none

  factory CalendarDay.fromJson(Map<String, dynamic> json) => CalendarDay(
        date: json['date'] as String,
        status: json['status'] as String? ?? 'none',
      );
}
