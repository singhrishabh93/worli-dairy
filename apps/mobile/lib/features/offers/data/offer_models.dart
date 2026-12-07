/// Consumer-facing offer (GET /offers → listActiveOffersForCustomer).
class ConsumerOffer {
  const ConsumerOffer({
    required this.id,
    required this.title,
    required this.type,
    required this.valuePaise,
    required this.thresholdPaise,
    required this.trialDays,
    required this.eligible,
    required this.usedCount,
    required this.usageLimitPerCustomer,
    this.code,
  });

  final String id;
  final String title;
  final String type; // SIGNUP_TRIAL | RECHARGE_BONUS | PREPAID_FREE_DAYS
  final int valuePaise;
  final int thresholdPaise;
  final int trialDays;
  final bool eligible;
  final int usedCount;
  final int usageLimitPerCustomer;
  final String? code;

  bool get isTrial => type == 'SIGNUP_TRIAL';

  factory ConsumerOffer.fromJson(Map<String, dynamic> json) => ConsumerOffer(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        type: json['type'] as String? ?? 'RECHARGE_BONUS',
        valuePaise: (json['valuePaise'] as num?)?.toInt() ?? 0,
        thresholdPaise: (json['thresholdPaise'] as num?)?.toInt() ?? 0,
        trialDays: (json['trialDays'] as num?)?.toInt() ?? 0,
        eligible: json['eligible'] as bool? ?? false,
        usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
        usageLimitPerCustomer:
            (json['usageLimitPerCustomer'] as num?)?.toInt() ?? 1,
        code: json['code'] as String?,
      );
}

/// GET /offers/streak.
class StreakSummary {
  const StreakSummary({
    required this.streak,
    this.nextMilestone,
    this.daysToNext,
  });

  final int streak;
  final int? nextMilestone;
  final int? daysToNext;

  factory StreakSummary.fromJson(Map<String, dynamic> json) => StreakSummary(
        streak: (json['streak'] as num?)?.toInt() ?? 0,
        nextMilestone: (json['nextMilestone'] as num?)?.toInt(),
        daysToNext: (json['daysToNext'] as num?)?.toInt(),
      );
}
