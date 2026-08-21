import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/session_store.dart';
import '../config/environment.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient._() {
    Environment.validate();
    _dio = Dio(BaseOptions(
      baseUrl: Environment.restBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
    _refreshDio = Dio(BaseOptions(
      baseUrl: Environment.restBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {'Content-Type': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: _authorize,
      onError: _handleError,
    ));
  }

  static final ApiClient instance = ApiClient._();

  late final Dio _dio;
  late final Dio _refreshDio;
  final SessionStore _sessionStore = SessionStore.instance;
  Completer<String?>? _refreshCompleter;

  FutureOr<void> Function()? onSessionExpired;
  FutureOr<void> Function(String token)? onTokenRefreshed;

  Future<void> _authorize(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['public'] != true) {
      final token = await _sessionStore.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _handleError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final apiError = ApiException.fromDio(error);
    final canRefresh = error.response?.statusCode == 401 &&
        apiError.code == 'TOKEN_EXPIRED' &&
        request.extra['retried'] != true &&
        request.extra['public'] != true;

    if (canRefresh) {
      final token = await _refreshAccessToken();
      if (token != null) {
        request.extra['retried'] = true;
        request.headers['Authorization'] = 'Bearer $token';
        try {
          handler.resolve(await _dio.fetch(request));
          return;
        } on DioException catch (retryError) {
          handler.reject(retryError);
          return;
        }
      }
    }
    handler.reject(error);
  }

  Future<String?> _refreshAccessToken() async {
    final active = _refreshCompleter;
    if (active != null) return active.future;

    final completer = Completer<String?>();
    _refreshCompleter = completer;
    try {
      final refreshToken = await _sessionStore.refreshToken;
      if (refreshToken == null || refreshToken.isEmpty) {
        await _expireSession();
        completer.complete(null);
        return completer.future;
      }
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final body = response.data ?? const <String, dynamic>{};
      final data = body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : body;
      final accessToken = data['accessToken']?.toString() ?? '';
      if (accessToken.isEmpty)
        throw const ApiException(message: 'Session invalide.');
      final newRefresh = data['refreshToken']?.toString();
      await _sessionStore.updateTokens(
        accessToken: accessToken,
        refreshToken: newRefresh,
      );
      await onTokenRefreshed?.call(accessToken);
      completer.complete(accessToken);
    } catch (_) {
      await _expireSession();
      completer.complete(null);
    } finally {
      _refreshCompleter = null;
    }
    return completer.future;
  }

  Future<void> _expireSession() async {
    await _sessionStore.clear();
    await onSessionExpired?.call();
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool public = false,
  }) =>
      _request('GET', path, query: query, public: public);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    bool public = false,
    String? idempotencyKey,
  }) =>
      _request(
        'POST',
        path,
        data: data,
        public: public,
        idempotencyKey: idempotencyKey,
      );

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? data,
  }) =>
      _request('DELETE', path, data: data);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? data,
    bool public = false,
    String? idempotencyKey,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        queryParameters: query,
        data: data,
        options: Options(
          method: method,
          headers: idempotencyKey == null
              ? null
              : {'Idempotency-Key': idempotencyKey},
          extra: {'public': public},
        ),
      );
      final body = response.data;
      if (body is Map<String, dynamic>) return body;
      if (body is Map) return Map<String, dynamic>.from(body);
      throw const ApiException(
        message: 'Réponse serveur invalide.',
        code: 'INVALID_RESPONSE',
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
