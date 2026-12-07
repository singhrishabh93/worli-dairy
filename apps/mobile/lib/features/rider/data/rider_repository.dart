import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/endpoints/endpoints.dart';
import 'offline_queue.dart';
import 'rider_models.dart';

/// Result of one action inside a /rider/sync batch.
class SyncOutcome {
  SyncOutcome({
    required this.clientActionId,
    required this.ok,
    this.status,
    this.code,
    this.message,
  });

  final String clientActionId;
  final bool ok;
  final String? status;
  final String? code;
  final String? message;

  /// Permanently resolved (don't retry): succeeded, or rejected by a final rule
  /// like the 07:00 lockout / stale action.
  bool get isFinal =>
      ok ||
      const {'AFTER_LOCKOUT', 'STALE_ACTION', 'WRONG_DAY', 'FUTURE_CLOCK', 'NOT_FOUND'}
          .contains(code);

  factory SyncOutcome.fromJson(Map<String, dynamic> json) => SyncOutcome(
        clientActionId: json['clientActionId'] as String,
        ok: json['ok'] as bool? ?? false,
        status: json['status'] as String?,
        code: json['code'] as String?,
        message: json['message'] as String?,
      );
}

class RiderRepository {
  RiderRepository(this._dio);
  final Dio _dio;

  Future<List<RouteStop>> getRoute({String? date}) async {
    try {
      final res = await _dio.get(Endpoints.route,
          queryParameters: date != null ? {'date': date} : null);
      return (res.data['stops'] as List)
          .map((e) => RouteStop.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<List<LoadItem>> getLoadSummary({String? date}) async {
    try {
      final res = await _dio.get(Endpoints.loadSummary,
          queryParameters: date != null ? {'date': date} : null);
      return (res.data['items'] as List)
          .map((e) => LoadItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  /// Flush a batch of offline actions. Idempotent on the server.
  Future<List<SyncOutcome>> sync(List<QueuedAction> actions) async {
    try {
      final res = await _dio.post(Endpoints.sync, data: {
        'actions': actions.map((a) => a.toSyncJson()).toList(),
      });
      return (res.data['results'] as List)
          .map((e) => SyncOutcome.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }
}
