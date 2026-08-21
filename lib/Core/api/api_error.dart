import 'package:dio/dio.dart';

class ApiError implements Exception {
  final String message;
  final int? statusCode;

  ApiError({required this.message, this.statusCode});

  factory ApiError.fromDioException(DioException e) {
    String message = "Une erreur inconnue est survenue";
    if (e.type == DioExceptionType.connectionTimeout) {
      message = "Délai d'attente de connexion dépassé";
    } else if (e.type == DioExceptionType.receiveTimeout) {
      message = "Délai d'attente de réception dépassé";
    } else if (e.response != null) {
      final responseData = e.response?.data;
      if (responseData is Map) {
        message = responseData['message']?.toString() ?? "Erreur du serveur (${e.response?.statusCode})";
      } else {
        message = "Erreur du serveur (${e.response?.statusCode})";
      }
    }
    return ApiError(message: message, statusCode: e.response?.statusCode);
  }

  @override
  String toString() => message;
}
