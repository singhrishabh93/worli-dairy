import 'package:hive_flutter/hive_flutter.dart';

/// A rider action captured locally. It carries its own [clientActionId] and
/// [actionAt] timestamp so the server can apply it idempotently and judge it
/// against the 07:00 IST lockout by the moment it actually happened — even if
/// it only syncs hours later.
class QueuedAction {
  QueuedAction({
    required this.type, // 'deliver' | 'not_delivered'
    required this.deliveryId,
    required this.clientActionId,
    required this.actionAt,
    this.reason,
  });

  final String type;
  final String deliveryId;
  final String clientActionId;
  final String actionAt;
  final String? reason;

  Map<String, dynamic> toSyncJson() => {
        'type': type,
        'deliveryId': deliveryId,
        'clientActionId': clientActionId,
        'actionAt': actionAt,
        if (reason != null) 'reason': reason,
      };

  Map<String, dynamic> toStore() => toSyncJson();

  factory QueuedAction.fromStore(Map map) => QueuedAction(
        type: map['type'] as String,
        deliveryId: map['deliveryId'] as String,
        clientActionId: map['clientActionId'] as String,
        actionAt: map['actionAt'] as String,
        reason: map['reason'] as String?,
      );
}

/// Durable FIFO queue of unsynced rider actions, keyed by clientActionId so an
/// action is stored once no matter how many times sync is retried.
class OfflineQueue {
  OfflineQueue(this._box);
  final Box _box;

  static const boxName = 'rider_offline_queue';

  static Future<OfflineQueue> open() async {
    final box = await Hive.openBox(boxName);
    return OfflineQueue(box);
  }

  List<QueuedAction> all() => _box.values
      .map((e) => QueuedAction.fromStore(Map<String, dynamic>.from(e as Map)))
      .toList();

  int get length => _box.length;

  /// Add (or replace) by clientActionId.
  Future<void> add(QueuedAction action) =>
      _box.put(action.clientActionId, action.toStore());

  Future<void> remove(String clientActionId) => _box.delete(clientActionId);

  Future<void> removeMany(Iterable<String> ids) async {
    await _box.deleteAll(ids);
  }

  Future<void> clear() => _box.clear();

  /// The clientActionIds currently queued for a given stop (0 or 1 in practice).
  bool hasForDelivery(String deliveryId) =>
      all().any((a) => a.deliveryId == deliveryId);
}
