/// Wallet transaction line (Prisma WalletTransaction). Amount is signed paise:
/// credit > 0, debit < 0.
class WalletTxn {
  const WalletTxn({
    required this.id,
    required this.amountPaise,
    required this.type,
    required this.balanceAfterPaise,
    required this.createdAt,
    this.note,
  });

  final String id;
  final int amountPaise;
  final String type; // RECHARGE | DELIVERY_CHARGE | OFFER_CREDIT | ADJUSTMENT
  final int balanceAfterPaise;
  final DateTime createdAt;
  final String? note;

  bool get isCredit => amountPaise >= 0;

  String get typeLabel {
    switch (type) {
      case 'RECHARGE':
        return 'Wallet recharge';
      case 'DELIVERY_CHARGE':
        return 'Delivery';
      case 'OFFER_CREDIT':
        return 'Offer credit';
      case 'ADJUSTMENT':
        return 'Adjustment';
      default:
        return type;
    }
  }

  factory WalletTxn.fromJson(Map<String, dynamic> json) => WalletTxn(
        id: json['id'] as String,
        amountPaise: (json['amountPaise'] as num).toInt(),
        type: json['type'] as String? ?? 'ADJUSTMENT',
        balanceAfterPaise: (json['balanceAfterPaise'] as num?)?.toInt() ?? 0,
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
        note: json['note'] as String?,
      );
}

/// Response of GET /wallet.
class WalletSummary {
  const WalletSummary({
    required this.balancePaise,
    required this.dailyCostPaise,
    required this.lowBalance,
    required this.transactions,
    this.daysCovered,
  });

  final int balancePaise;
  final int dailyCostPaise;
  final bool lowBalance;
  final int? daysCovered;
  final List<WalletTxn> transactions;

  factory WalletSummary.fromJson(Map<String, dynamic> json) => WalletSummary(
        balancePaise: (json['balancePaise'] as num?)?.toInt() ?? 0,
        dailyCostPaise: (json['dailyCostPaise'] as num?)?.toInt() ?? 0,
        lowBalance: json['lowBalance'] as bool? ?? false,
        daysCovered: (json['daysCovered'] as num?)?.toInt(),
        transactions: ((json['transactions'] as List?) ?? [])
            .map((e) => WalletTxn.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// Response of POST /payments/recharge/order.
class RechargeOrder {
  const RechargeOrder({
    required this.orderId,
    required this.amountPaise,
    required this.bonusPaise,
    required this.keyId,
    required this.currency,
    this.offerTitle,
  });

  final String orderId;
  final int amountPaise;
  final int bonusPaise;
  final String keyId;
  final String currency;
  final String? offerTitle;

  factory RechargeOrder.fromJson(Map<String, dynamic> json) => RechargeOrder(
        orderId: json['orderId'] as String,
        amountPaise: (json['amountPaise'] as num).toInt(),
        bonusPaise: (json['bonusPaise'] as num?)?.toInt() ?? 0,
        keyId: json['keyId'] as String,
        currency: json['currency'] as String? ?? 'INR',
        offerTitle: json['offerTitle'] as String?,
      );
}
