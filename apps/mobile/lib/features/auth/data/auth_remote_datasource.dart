import 'package:dio/dio.dart';

import '../../../core/network/endpoints/endpoints.dart';

/// Raw calls to /auth. Mirrors apps/api auth.routes.ts.
class AuthRemoteDatasource {
  AuthRemoteDatasource(this._dio);
  final Dio _dio;

  /// → { sent, phone, devOtp? }  (devOtp only in non-prod, shown as a hint).
  Future<Map<String, dynamic>> requestOtp(String phone) async {
    final res = await _dio.post(Endpoints.requestOtp, data: {'phone': phone});
    return Map<String, dynamic>.from(res.data as Map);
  }

  /// → { token, user }
  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otp,
    String? name,
  }) async {
    final res = await _dio.post(Endpoints.verifyOtp, data: {
      'phone': phone,
      'otp': otp,
      if (name != null && name.isNotEmpty) 'name': name,
    });
    return Map<String, dynamic>.from(res.data as Map);
  }
}
