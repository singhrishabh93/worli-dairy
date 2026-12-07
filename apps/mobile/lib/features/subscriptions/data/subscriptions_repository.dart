import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/endpoints/endpoints.dart';
import 'subscription_models.dart';

class CreateResult {
  CreateResult({required this.subscription, required this.effect});
  final Subscription subscription;
  final ChangeEffect effect;
}

class SubscriptionsRepository {
  SubscriptionsRepository(this._dio);
  final Dio _dio;

  Future<List<Subscription>> list() async {
    try {
      final res = await _dio.get(Endpoints.subscriptions);
      return (res.data['subscriptions'] as List)
          .map((e) => Subscription.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<CreateResult> create({
    required String productId,
    required int quantity,
    required String frequency,
    List<int>? weekdays,
    String? startDate,
  }) async {
    try {
      final res = await _dio.post(Endpoints.subscriptions, data: {
        'productId': productId,
        'quantity': quantity,
        'frequency': frequency,
        if (weekdays != null) 'weekdays': weekdays,
        if (startDate != null) 'startDate': startDate,
      });
      return _createResult(res.data);
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<CreateResult> changeQuantity(String id, int quantity) async {
    try {
      final res =
          await _dio.patch(Endpoints.subscription(id), data: {'quantity': quantity});
      return _createResult(res.data);
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<CreateResult> setStatus(String id, String status) async {
    try {
      final res =
          await _dio.patch(Endpoints.subscription(id), data: {'status': status});
      return _createResult(res.data);
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<void> skip(String id, String date) async {
    try {
      await _dio.post(Endpoints.skip(id), data: {'date': date});
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<void> unskip(String id, String date) async {
    try {
      await _dio.post(Endpoints.unskip(id), data: {'date': date});
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<void> addVacation(String fromDate, String toDate) async {
    try {
      await _dio.post(Endpoints.vacations,
          data: {'fromDate': fromDate, 'toDate': toDate});
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<List<CalendarDay>> calendar(String from, String to) async {
    try {
      final res = await _dio.get(Endpoints.calendar,
          queryParameters: {'from': from, 'to': to});
      return (res.data['days'] as List)
          .map((e) => CalendarDay.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  CreateResult _createResult(dynamic data) {
    final map = Map<String, dynamic>.from(data as Map);
    return CreateResult(
      subscription:
          Subscription.fromJson(Map<String, dynamic>.from(map['subscription'] as Map)),
      effect: ChangeEffect.fromJson(Map<String, dynamic>.from(map['effect'] as Map)),
    );
  }
}
