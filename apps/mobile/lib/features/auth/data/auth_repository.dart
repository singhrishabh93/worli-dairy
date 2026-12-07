import '../../../core/error/failure.dart';
import '../../../core/models/auth_user.dart';
import 'auth_remote_datasource.dart';

class OtpRequestResult {
  OtpRequestResult({required this.sent, this.devOtp});
  final bool sent;
  final String? devOtp;
}

class VerifyResult {
  VerifyResult({required this.token, required this.user});
  final String token;
  final AuthUser user;
}

class AuthRepository {
  AuthRepository(this._ds);
  final AuthRemoteDatasource _ds;

  Future<OtpRequestResult> requestOtp(String phone) async {
    try {
      final data = await _ds.requestOtp(phone);
      return OtpRequestResult(
        sent: data['sent'] == true,
        devOtp: data['devOtp'] as String?,
      );
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<VerifyResult> verifyOtp({
    required String phone,
    required String otp,
    String? name,
  }) async {
    try {
      final data = await _ds.verifyOtp(phone: phone, otp: otp, name: name);
      final user =
          AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
      return VerifyResult(token: data['token'] as String, user: user);
    } catch (e) {
      throw Failure.from(e);
    }
  }
}
