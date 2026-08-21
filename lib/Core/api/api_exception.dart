import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;
  final Map<String, dynamic>? details;

  const ApiException({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
    this.details,
  });

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final body = response?.data;
    final apiError = body is Map ? body['error'] : null;
    final errorMap =
        apiError is Map ? Map<String, dynamic>.from(apiError) : null;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message: 'Le serveur met trop de temps à répondre. Réessayez.',
        code: 'TIMEOUT',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const ApiException(
        message: 'Connexion internet indisponible.',
        code: 'NETWORK_UNAVAILABLE',
      );
    }

    return ApiException(
      message: errorMap?['message']?.toString() ??
          (body is Map ? body['message']?.toString() : null) ??
          'Une erreur temporaire est survenue. Réessayez.',
      code: errorMap?['code']?.toString() ?? 'HTTP_ERROR',
      statusCode: response?.statusCode,
      details: errorMap,
    );
  }

  @override
  String toString() => message;
}
