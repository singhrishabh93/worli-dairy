import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/endpoints/endpoints.dart';
import 'offer_models.dart';

class OffersRepository {
  OffersRepository(this._dio);
  final Dio _dio;

  Future<List<ConsumerOffer>> getOffers() async {
    try {
      final res = await _dio.get(Endpoints.offers);
      return (res.data['offers'] as List)
          .map((e) => ConsumerOffer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<StreakSummary> getStreak() async {
    try {
      final res = await _dio.get(Endpoints.streak);
      return StreakSummary.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Failure.from(e);
    }
  }

  /// Claim the signup trial (first N days of milk at a flat price).
  Future<String> claimTrial({String? offerId}) async {
    try {
      final res = await _dio.post(Endpoints.claimTrial,
          data: {if (offerId != null) 'offerId': offerId});
      final map = Map<String, dynamic>.from(res.data as Map);
      return map['title'] as String? ?? 'Trial activated';
    } catch (e) {
      throw Failure.from(e);
    }
  }
}
