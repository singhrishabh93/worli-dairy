import 'package:dio/dio.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/endpoints/endpoints.dart';
import 'wallet_models.dart';

class WalletRepository {
  WalletRepository(this._dio);
  final Dio _dio;

  Future<WalletSummary> getSummary() async {
    try {
      final res = await _dio.get(Endpoints.wallet);
      return WalletSummary.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<List<WalletTxn>> getTransactions({int limit = 50}) async {
    try {
      final res = await _dio.get(Endpoints.walletTransactions,
          queryParameters: {'limit': limit});
      return (res.data['transactions'] as List)
          .map((e) => WalletTxn.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw Failure.from(e);
    }
  }

  /// Server creates the Razorpay order (amount in paise) + a pending Payment.
  Future<RechargeOrder> createOrder(int amountPaise, {String? offerCode}) async {
    try {
      final res = await _dio.post(Endpoints.rechargeOrder, data: {
        'amountPaise': amountPaise,
        if (offerCode != null && offerCode.isNotEmpty) 'offerCode': offerCode,
      });
      return RechargeOrder.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Failure.from(e);
    }
  }

  /// Server verifies the Checkout signature, then credits once (idempotent).
  Future<void> verify({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    try {
      await _dio.post(Endpoints.rechargeVerify, data: {
        'razorpayOrderId': orderId,
        'razorpayPaymentId': paymentId,
        'razorpaySignature': signature,
      });
    } catch (e) {
      throw Failure.from(e);
    }
  }
}
