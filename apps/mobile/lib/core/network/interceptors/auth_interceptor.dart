import 'package:dio/dio.dart';

import '../../services/session_manager.dart';

/// Attaches the Bearer token to every request. On a 401 it clears the session
/// so the app falls back to the login screen (handled by the router guard).
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._session);

  final SessionManager _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _session.token;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      await _session.clear();
    }
    handler.next(err);
  }
}
