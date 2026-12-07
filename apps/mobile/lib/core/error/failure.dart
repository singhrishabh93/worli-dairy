import 'package:dio/dio.dart';

/// A normalized, user-presentable error. The API returns errors as
/// `{ error: "CODE", message: "..." }` (see apps/api/src/lib/errors.ts), so we
/// surface `message` when present and keep `code` for programmatic checks.
class Failure implements Exception {
  Failure(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;

  /// Build a Failure from any thrown error (Dio or otherwise).
  factory Failure.from(Object error) {
    if (error is Failure) return error;

    if (error is DioException) {
      // Offline / timeout / connection errors.
      switch (error.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return Failure(
            'No connection. Check your internet and try again.',
            code: 'OFFLINE',
          );
        default:
          break;
      }

      final data = error.response?.data;
      if (data is Map) {
        final message = (data['message'] ?? data['error'])?.toString();
        final code = data['error']?.toString();
        if (message != null && message.isNotEmpty) {
          return Failure(
            message,
            code: code,
            statusCode: error.response?.statusCode,
          );
        }
      }
      return Failure(
        'Something went wrong (${error.response?.statusCode ?? 'network'}).',
        statusCode: error.response?.statusCode,
      );
    }

    return Failure(error.toString());
  }

  bool get isOffline => code == 'OFFLINE';
  bool get isUnauthorized => statusCode == 401;
}
