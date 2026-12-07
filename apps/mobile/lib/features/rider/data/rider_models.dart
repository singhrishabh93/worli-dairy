/// One stop on the rider's route (GET /rider/route).
class RouteStop {
  const RouteStop({
    required this.deliveryId,
    required this.sequence,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.addressLine,
    required this.items,
    this.area,
    this.notDeliveredReason,
    this.deliveryInstruction,
    this.deliveryNote,
    this.pendingSync = false,
  });

  final String deliveryId;
  final int sequence;
  final String status; // PENDING | DELIVERED | NOT_DELIVERED
  final String customerName;
  final String phone;
  final String addressLine;
  final List<RouteItem> items;
  final String? area;
  final String? notDeliveredReason;
  final String? deliveryInstruction;
  final String? deliveryNote;

  /// True when there is a queued-but-not-yet-synced action for this stop.
  final bool pendingSync;

  bool get isPending => status == 'PENDING';
  bool get isDelivered => status == 'DELIVERED';
  bool get isNotDelivered => status == 'NOT_DELIVERED';

  RouteStop copyWith({String? status, String? notDeliveredReason, bool? pendingSync}) =>
      RouteStop(
        deliveryId: deliveryId,
        sequence: sequence,
        status: status ?? this.status,
        customerName: customerName,
        phone: phone,
        addressLine: addressLine,
        items: items,
        area: area,
        notDeliveredReason: notDeliveredReason ?? this.notDeliveredReason,
        deliveryInstruction: deliveryInstruction,
        deliveryNote: deliveryNote,
        pendingSync: pendingSync ?? this.pendingSync,
      );

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final c = Map<String, dynamic>.from(json['customer'] as Map? ?? {});
    return RouteStop(
      deliveryId: json['deliveryId'] as String,
      sequence: (json['sequence'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'PENDING',
      notDeliveredReason: json['notDeliveredReason'] as String?,
      customerName: c['name'] as String? ?? 'Customer',
      phone: c['phone'] as String? ?? '',
      addressLine: c['addressLine'] as String? ?? '',
      area: c['area'] as String?,
      deliveryInstruction: c['deliveryInstruction'] as String?,
      deliveryNote: c['deliveryNote'] as String?,
      items: ((json['items'] as List?) ?? [])
          .map((e) => RouteItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class RouteItem {
  const RouteItem({
    required this.product,
    required this.unitLabel,
    required this.quantity,
    required this.isAddon,
  });

  final String product;
  final String unitLabel;
  final int quantity;
  final bool isAddon;

  factory RouteItem.fromJson(Map<String, dynamic> json) => RouteItem(
        product: json['product'] as String? ?? '',
        unitLabel: json['unitLabel'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        isAddon: json['isAddon'] as bool? ?? false,
      );
}

/// Hub load summary (GET /rider/load-summary).
class LoadItem {
  const LoadItem({required this.product, required this.unitLabel, required this.units});
  final String product;
  final String unitLabel;
  final int units;

  factory LoadItem.fromJson(Map<String, dynamic> json) => LoadItem(
        product: json['product'] as String? ?? '',
        unitLabel: json['unitLabel'] as String? ?? '',
        units: (json['units'] as num?)?.toInt() ?? 0,
      );
}

/// The reasons the rider can choose for a non-delivery (server enum, minus the
/// system-only MISSED_WINDOW).
enum NotDeliveredReason { customerUnavailable, gateLocked, addressNotFound }

extension NotDeliveredReasonX on NotDeliveredReason {
  String get wire => switch (this) {
        NotDeliveredReason.customerUnavailable => 'CUSTOMER_UNAVAILABLE',
        NotDeliveredReason.gateLocked => 'GATE_LOCKED',
        NotDeliveredReason.addressNotFound => 'ADDRESS_NOT_FOUND',
      };

  String get label => switch (this) {
        NotDeliveredReason.customerUnavailable => 'Customer unavailable',
        NotDeliveredReason.gateLocked => 'Gate locked',
        NotDeliveredReason.addressNotFound => 'Address not found',
      };
}
