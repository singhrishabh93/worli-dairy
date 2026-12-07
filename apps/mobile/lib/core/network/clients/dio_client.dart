import 'package:dio/dio.dart';

import '../../config/app_config.dart';
import '../../services/session_manager.dart';
import '../interceptors/auth_interceptor.dart';

class DioClient {
  static Dio create(AppConfig config, SessionManager session) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.apiBaseUrl,
        // Render free tier can cold-start (~50s) after idle — be generous.
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        headers: {'Content-Type': 'application/json'},
        // We parse error bodies ourselves (see Failure.from).
        validateStatus: (code) => code != null && code < 400,
      ),
    );

    dio.interceptors.add(AuthInterceptor(session));

    if (!config.isProduction) {
      dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }

    return dio;
  }
}
