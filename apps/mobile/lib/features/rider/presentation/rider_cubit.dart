import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/connectivity_service.dart';
import '../../../core/utils/ist_date.dart';
import '../data/offline_queue.dart';
import '../data/rider_models.dart';
import '../data/rider_repository.dart';

enum RiderStatus { loading, ready, error }

class RiderState extends Equatable {
  const RiderState({
    this.status = RiderStatus.loading,
    this.stops = const [],
    this.load = const [],
    this.pendingCount = 0,
    this.online = true,
    this.syncing = false,
    this.error,
    this.flash,
  });

  final RiderStatus status;
  final List<RouteStop> stops;
  final List<LoadItem> load;
  final int pendingCount;
  final bool online;
  final bool syncing;
  final String? error;

  /// One-shot message for the UI to toast (e.g. "2 actions synced").
  final String? flash;

  int get delivered => stops.where((s) => s.isDelivered).length;
  int get pending => stops.where((s) => s.isPending).length;
  int get notDelivered => stops.where((s) => s.isNotDelivered).length;

  RiderState copyWith({
    RiderStatus? status,
    List<RouteStop>? stops,
    List<LoadItem>? load,
    int? pendingCount,
    bool? online,
    bool? syncing,
    String? error,
    String? flash,
    bool clearFlash = false,
  }) =>
      RiderState(
        status: status ?? this.status,
        stops: stops ?? this.stops,
        load: load ?? this.load,
        pendingCount: pendingCount ?? this.pendingCount,
        online: online ?? this.online,
        syncing: syncing ?? this.syncing,
        error: error,
        flash: clearFlash ? null : (flash ?? this.flash),
      );

  @override
  List<Object?> get props =>
      [status, stops, load, pendingCount, online, syncing, error, flash];
}

/// Offline-first rider controller.
///
/// Every deliver / not-delivered is captured to a durable local queue with its
/// own clientActionId + actionAt first, then flushed to /rider/sync. The server
/// applies the batch idempotently, so a replay never double-charges, and judges
/// each action against the 07:00 lockout by *when it happened*. When the device
/// reconnects, the queue flushes automatically.
class RiderCubit extends Cubit<RiderState> {
  RiderCubit(this._repo, this._queue, this._connectivity)
      : super(const RiderState()) {
    _connSub = _connectivity.onlineChanges.listen((online) {
      if (online && _queue.length > 0) flush();
      emit(state.copyWith(online: online));
    });
  }

  final RiderRepository _repo;
  final OfflineQueue _queue;
  final ConnectivityService _connectivity;
  final _uuid = const Uuid();
  StreamSubscription<bool>? _connSub;

  @override
  Future<void> close() {
    _connSub?.cancel();
    return super.close();
  }

  /// Overlay any still-queued (unsynced) actions on top of the server's stops,
  /// so the UI shows the rider's offline progress immediately.
  List<RouteStop> _overlay(List<RouteStop> serverStops) {
    final queued = {for (final a in _queue.all()) a.deliveryId: a};
    if (queued.isEmpty) return serverStops;
    return serverStops.map((s) {
      final a = queued[s.deliveryId];
      if (a == null) return s;
      return s.copyWith(
        status: a.type == 'deliver' ? 'DELIVERED' : 'NOT_DELIVERED',
        notDeliveredReason: a.reason,
        pendingSync: true,
      );
    }).toList();
  }

  Future<void> load({String? date}) async {
    emit(state.copyWith(status: RiderStatus.loading, error: null));
    try {
      final results = await Future.wait([
        _repo.getRoute(date: date),
        _repo.getLoadSummary(date: date),
      ]);
      final stops = _overlay(results[0] as List<RouteStop>);
      emit(state.copyWith(
        status: RiderStatus.ready,
        stops: stops,
        load: results[1] as List<LoadItem>,
        pendingCount: _queue.length,
        online: true,
      ));
      if (_queue.length > 0) unawaited(flush());
    } catch (e) {
      emit(state.copyWith(
        status: RiderStatus.error,
        error: e.toString(),
        pendingCount: _queue.length,
        online: await _connectivity.isOnline(),
      ));
    }
  }

  /// Capture an action. Works fully offline: it's queued + reflected locally,
  /// then a flush is attempted.
  Future<void> mark(
    RouteStop stop, {
    required bool delivered,
    NotDeliveredReason? reason,
  }) async {
    final action = QueuedAction(
      type: delivered ? 'deliver' : 'not_delivered',
      deliveryId: stop.deliveryId,
      clientActionId: _uuid.v4(),
      actionAt: Ist.nowActionStamp(),
      reason: reason?.wire,
    );
    await _queue.add(action);

    final stops = state.stops
        .map((s) => s.deliveryId == stop.deliveryId
            ? s.copyWith(
                status: delivered ? 'DELIVERED' : 'NOT_DELIVERED',
                notDeliveredReason: reason?.wire,
                pendingSync: true,
              )
            : s)
        .toList();
    emit(state.copyWith(stops: stops, pendingCount: _queue.length));

    unawaited(flush());
  }

  /// Push the queue to the server. Safe to call anytime; a no-op when empty.
  Future<void> flush() async {
    if (_queue.length == 0 || state.syncing) return;
    if (!await _connectivity.isOnline()) {
      emit(state.copyWith(online: false));
      return;
    }
    emit(state.copyWith(syncing: true, online: true, clearFlash: true));
    try {
      final actions = _queue.all();
      final outcomes = await _repo.sync(actions);

      final finalIds =
          outcomes.where((o) => o.isFinal).map((o) => o.clientActionId).toList();
      await _queue.removeMany(finalIds);

      final rejected = outcomes.where((o) => !o.ok && o.isFinal).toList();
      final syncedOk = outcomes.where((o) => o.ok).length;

      // Re-read authoritative state (status + any charge applied).
      final stops = _overlay(await _repo.getRoute());

      String? flash;
      if (rejected.isNotEmpty) {
        flash = rejected.first.message ??
            'Some stops were rejected (past the 07:00 lockout).';
      } else if (syncedOk > 0) {
        flash = '$syncedOk ${syncedOk == 1 ? 'action' : 'actions'} synced';
      }

      emit(state.copyWith(
        status: RiderStatus.ready,
        stops: stops,
        pendingCount: _queue.length,
        syncing: false,
        online: true,
        flash: flash,
      ));
    } catch (e) {
      // Stay queued; try again on next reconnect / manual sync.
      emit(state.copyWith(syncing: false, online: false));
    }
  }

  void clearFlash() => emit(state.copyWith(clearFlash: true));
}
