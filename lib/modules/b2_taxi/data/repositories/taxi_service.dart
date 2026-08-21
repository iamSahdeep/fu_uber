// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/data/repositories/taxi_service.dart
//
// Couche réseau SaamayaOcity — HTTP REST + WebSocket temps réel
// Serveur LIVE : https://saamayaocity.com/api/v1
// WebSocket    : wss://saamayaocity.com/ws/taxi?token=<JWT>
//
// FLUX TAXI (conforme à la doc live) :
//  Chauffeur → POST /taxi/online-toggle(true) → WS LOCATION_UPDATE
//  Passager  → WS REQUEST_RIDE → PROPOSING_RIDE | NO_DRIVERS_AVAILABLE
//  Chauffeur → WS NEW_RIDE_REQUEST → DRIVER_RESPONSE(accepted)
//  Passager  → WS RIDE_MATCHED → DRIVER_LOCATION (continu)
//  Chauffeur → WS START_RIDE → COMPLETE_RIDE
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';

import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/auth/session_store.dart';
import '../../../../core/realtime/taxi_socket.dart';
import '../models/ride_model.dart';
import '../models/estimation_model.dart';
import '../../../f1_auth/data/models/user_profile_model.dart';
import 'package:go_router/go_router.dart';
import '../../../../main.dart';

/// Exception réseau avec message serveur, code d'erreur et métadonnées.
/// Conforme à l'enveloppe : { "error": { "code": "...", "message": "...", "meta": {...} } }
class TaxiApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;        // ex: ACCOUNT_LOCKED, PHONE_EXISTS, FORBIDDEN
  final String? lockUntil;   // présent pour code == ACCOUNT_LOCKED
  final int? retryAfterSeconds; // présent pour 429 FORBIDDEN

  const TaxiApiException(
    this.message, [
    this.statusCode,
    this.code,
    this.lockUntil,
    this.retryAfterSeconds,
  ]);

  factory TaxiApiException.fromApiException(ApiException e) {
    final details = e.details;
    return TaxiApiException(
      e.message,
      e.statusCode,
      e.code,
      details?['lockUntil']?.toString() ?? details?['meta']?['lockUntil']?.toString(),
      int.tryParse(details?['retryAfter']?.toString() ??
          details?['meta']?['retryAfter']?.toString() ?? ''),
    );
  }

  @override
  String toString() => 'TaxiApiException($statusCode/$code): $message';
}

// ─────────────────────────────────────────────────────────────────
//  Modèle session utilisateur
// ─────────────────────────────────────────────────────────────────
class AuthSession {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String firstName;
  final String lastName;
  final String phone;
  final String role; // PASSENGER | DRIVER

  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
  });

  factory AuthSession.fromJson(Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>? ?? {};
    return AuthSession(
      accessToken: data['accessToken'] ?? '',
      refreshToken: data['refreshToken'] ?? '',
      userId: user['id'] ?? '',
      firstName: user['firstName'] ?? '',
      lastName: user['lastName'] ?? '',
      phone: user['phone'] ?? '',
      role: user['role'] ?? 'PASSENGER',
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}

// ═════════════════════════════════════════════════════════════════
class TaxiService {
  // ── Singleton ─────────────────────────────────────────────────
  TaxiService._();
  static final TaxiService instance = TaxiService._();

  // ── Session ───────────────────────────────────────────────────
  AuthSession? _session;
  AuthSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isDriver => _session?.role == 'DRIVER';
  bool get isPassenger => _session?.role == 'PASSENGER';

  // ── WebSocket ─────────────────────────────────────────────────
  StreamSubscription? _gpsSubscription;

  Stream<Map<String, dynamic>> get wsStream => TaxiSocket.instance.events;
  bool get isWsConnected => TaxiSocket.instance.isConnected;

  void _configureInfrastructure() {
    ApiClient.instance.onTokenRefreshed =
        (_) => TaxiSocket.instance.reconnectWithFreshToken();
    ApiClient.instance.onSessionExpired = () async {
      _session = null;
      await TaxiSocket.instance.close();
      final context = navigatorKey.currentState?.overlay?.context;
      if (context != null) GoRouter.of(context).go('/login');
    };
    TaxiSocket.instance.onSessionReplaced = _handleSessionReplaced;
  }

  // ─────────────────────────────────────────────────────────────
  //  HELPERS PRIVÉS
  // ─────────────────────────────────────────────────────────────

  Never _throwApi(ApiException error) {
    throw TaxiApiException.fromApiException(error);
  }

  Map<String, dynamic> _unwrap(Map<String, dynamic> body) {
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : body;
  }

  // ─────────────────────────────────────────────────────────────
  //  PERSISTANCE CHIFFRÉE DE LA SESSION
  // ─────────────────────────────────────────────────────────────

  Future<void> persistSession() async {
    final s = _session;
    if (s == null) return;
    await SessionStore.instance.save(StoredSession(
      accessToken: s.accessToken,
      refreshToken: s.refreshToken,
      userId: s.userId,
      firstName: s.firstName,
      lastName: s.lastName,
      phone: s.phone,
      role: s.role,
    ));
  }

  Future<bool> restoreSession() async {
    _configureInfrastructure();
    final stored = await SessionStore.instance.read();
    if (stored == null || stored.accessToken.isEmpty) return false;
    _session = AuthSession(
      accessToken: stored.accessToken,
      refreshToken: stored.refreshToken,
      userId: stored.userId,
      firstName: stored.firstName,
      lastName: stored.lastName,
      phone: stored.phone,
      role: stored.role,
    );
    try {
      await fetchCompleteProfile();
      return true;
    } catch (_) {
      try {
        await ApiClient.instance.get('/account/me');
        return true;
      } catch (_) {
        await clearSession();
        return false;
      }
    }
  }

  Future<void> clearSession() async {
    _session = null;
    await TaxiSocket.instance.close();
    await SessionStore.instance.clear();
  }

  Future<void> logout() async {
    final refreshToken = _session?.refreshToken;
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await ApiClient.instance.post(
          '/auth/logout',
          data: {'refreshToken': refreshToken},
        );
      }
    } finally {
      await clearSession();
    }
  }

  // ─────────────────────────────────────────────────────────────
  //  AUTH
  // ─────────────────────────────────────────────────────────────

  /// POST /auth/register
  Future<Map<String, dynamic>> register({
    required String phone,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role, // 'PASSENGER' | 'DRIVER'
    String language = 'fr',
  }) async {
    try {
      return await ApiClient.instance.post(
        '/auth/register',
        public: true,
        data: {
          'tenantId': AppConstants.defaultTenantId,
          'phone': phone,
          'email': email,
          'password': password,
          'firstName': firstName,
          'lastName': lastName,
          'role': role,
          'language': language,
        },
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /auth/verify-otp
  Future<void> verifyOtp({
    required String phone,
    required String code,
    String purpose = 'register',
  }) async {
    try {
      await ApiClient.instance.post(
        '/auth/verify-otp',
        public: true,
        data: {
          'phone': phone,
          'code': code,
          'purpose': purpose,
        },
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  Future<void> resendOtp({
    required String phone,
    required String purpose,
  }) async {
    try {
      await ApiClient.instance.post(
        '/auth/resend-otp',
        public: true,
        data: {'phone': phone, 'purpose': purpose},
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /auth/login  (passager ET chauffeur — même endpoint)
  Future<AuthSession> login({
    required String phone,
    required String password,
  }) async {
    Map<String, dynamic> body;
    try {
      body = await ApiClient.instance.post(
        '/auth/login',
        public: true,
        data: {'phone': phone, 'password': password},
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
    _session = AuthSession.fromJson(_unwrap(body));
    await persistSession();
    _configureInfrastructure();
    return _session!;
  }

  /// GET /account/me  — récupérer le profil complet de l'utilisateur (wallet, driver)
  Future<UserProfile> fetchCompleteProfile() async {
    try {
      return UserProfile.fromJson(
        _unwrap(await ApiClient.instance.get('/account/me')),
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// GET /auth/profile  — conforme au contrat v1 §Session
  /// Retourne profil + wallet + driverProfile (si DRIVER).
  /// Appelé au démarrage (splash) et après chaque login réussi.
  Future<UserProfile> fetchProfile() async {
    try {
      return UserProfile.fromJson(
        _unwrap(await ApiClient.instance.get('/auth/profile')),
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /account/device-token  — enregistrer le token FCM de l'appareil
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    try {
      await ApiClient.instance.post('/account/device-token', data: {
        'token': token,
        'platform': platform,
      });
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// DELETE /account/device-token  — supprimer le token FCM lors du logout
  Future<void> unregisterDeviceToken({
    required String token,
  }) async {
    try {
      await ApiClient.instance.delete(
        '/account/device-token',
        data: {'token': token},
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /auth/forgot-password
  Future<void> forgotPassword(String phone) async {
    try {
      await ApiClient.instance.post(
        '/auth/forgot-password',
        public: true,
        data: {'phone': phone},
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /auth/reset-password
  Future<void> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) async {
    try {
      await ApiClient.instance.post(
        '/auth/reset-password',
        public: true,
        data: {
          'phone': phone,
          'code': code,
          'newPassword': newPassword,
        },
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// POST /auth/refresh  — obtenir un nouveau accessToken
  Future<void> refreshToken() async {
    final rt = _session?.refreshToken;
    if (rt == null || rt.isEmpty)
      throw const TaxiApiException('No refresh token');
    final data = _unwrap(await ApiClient.instance.post(
      '/auth/refresh',
      public: true,
      data: {'refreshToken': rt},
    ));
    final newAt = data['accessToken']?.toString() ?? '';
    if (newAt.isNotEmpty && _session != null) {
      _session = AuthSession(
        accessToken: newAt,
        refreshToken:
            data['refreshToken']?.toString() ?? _session!.refreshToken,
        userId: _session!.userId,
        firstName: _session!.firstName,
        lastName: _session!.lastName,
        phone: _session!.phone,
        role: _session!.role,
      );
      await persistSession();
    }
  }

  // ─────────────────────────────────────────────────────────────
  //  TAXI REST
  // ─────────────────────────────────────────────────────────────

  /// POST /taxi/online-toggle  — chauffeur en ligne / hors ligne
  Future<void> setOnlineStatus(bool isOnline) async {
    try {
      await ApiClient.instance.post(
        '/taxi/driver/toggle-online',
        data: {'isOnline': isOnline},
      );
    } on ApiException catch (error) {
      _throwApi(error);
    }
    if (isOnline) {
      connectWebSocket();
      startSendingLocation();
    } else {
      stopSendingLocation();
    }
  }

  /// POST /taxi/rate  — passager note la course
  Future<void> rateRide({
    required String rideId,
    required int score,
    String? comment,
  }) async {
    try {
      await ApiClient.instance.post('/taxi/rate', data: {
        'rideId': rideId,
        'score': score,
        if (comment != null) 'comment': comment,
      });
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// GET /taxi/history  — historique des courses
  Future<List<RideHistory>> getRideHistory() async {
    final body = await ApiClient.instance.get('/taxi/history');
    final data = body['data'];
    final rides = (data is List
        ? data
        : data is Map
            ? (data['rides'] as List? ?? [])
            : <dynamic>[]);
    return rides
        .cast<Map<String, dynamic>>()
        .map(RideHistory.fromJson)
        .toList();
  }

  /// POST /taxi/estimate  — estimation tarifaire
  Future<RideEstimation> estimateFare({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    final data = _unwrap(await ApiClient.instance.post(
      '/taxi/estimate',
      data: {
        'originLat': originLat,
        'originLng': originLng,
        'destLat': destLat,
        'destLng': destLng,
      },
    ));
    return RideEstimation.fromJson(data);
  }

  /// POST /taxi/cancel  — annulation de course via REST (passager)
  Future<Map<String, dynamic>> cancelRideRest({
    required String rideId,
    required String reason,
  }) async {
    try {
      return await ApiClient.instance.post('/taxi/cancel', data: {
        'rideId': rideId,
        'reason': reason,
      });
    } on ApiException catch (error) {
      _throwApi(error);
    }
  }

  /// GET /taxi/chat/:rideId  — historique des messages de chat
  Future<List<ChatMessage>> fetchChatHistory(String rideId) async {
    final body = await ApiClient.instance.get('/taxi/chat/$rideId');
    final List list = body['data'] as List? ?? [];
    return list.cast<Map<String, dynamic>>().map(ChatMessage.fromJson).toList();
  }

  /// POST /taxi/chat/:rideId/read  — marquer les messages comme lus (nouveau C2)
  Future<int> markChatAsRead(String rideId) async {
    final body = await ApiClient.instance.post('/taxi/chat/$rideId/read');
    final data = _unwrap(body);
    return (data['markedRead'] as num? ?? 0).toInt();
  }

  /// POST /taxi/ride/:id/share-link  — générer un lien de suivi public
  Future<Map<String, dynamic>> createShareLink(String rideId) async {
    final body = await ApiClient.instance.post('/taxi/ride/$rideId/share-link');
    return _unwrap(body);
  }

  /// GET /taxi/share/:token  — consulter le suivi d'une course publique (sans auth)
  Future<Map<String, dynamic>> getPublicShareInfo(String token) async {
    final body = await ApiClient.instance.get('/taxi/share/$token', public: true);
    return _unwrap(body);
  }

  // ─────────────────────────────────────────────────────────────
  //  NOUVELLES ROUTES B2-TAXI v2
  // ─────────────────────────────────────────────────────────────

  // ignore: unused_import
  // (models are in estimation_model.dart — imported below)

  /// GET /taxi/nearby-drivers
  Future<NearbyDriversResponse> getNearbyDrivers({
    required double lat,
    required double lng,
    double radiusKm = 3,
  }) async {
    return NearbyDriversResponse.fromJson(await ApiClient.instance.get(
      '/taxi/nearby-drivers',
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm},
    ));
  }

  /// GET /taxi/autocomplete
  Future<List<AutocompleteResult>> autocomplete({
    required String q,
    required double lat,
    required double lng,
    int limit = 7,
  }) async {
    final body = await ApiClient.instance.get('/taxi/autocomplete', query: {
      'q': q,
      'lat': lat,
      'lng': lng,
      'limit': limit,
    });
    final data = body['data'];
    final List raw = data is List
        ? data
        : (data is Map ? (data['results'] as List? ?? []) : []);
    return raw
        .cast<Map<String, dynamic>>()
        .map(AutocompleteResult.fromJson)
        .toList();
  }

  /// GET /taxi/recent-destinations
  Future<List<AutocompleteResult>> getRecentDestinations({
    required double lat,
    required double lng,
  }) async {
    final body = await ApiClient.instance.get(
      '/taxi/recent-destinations',
      query: {'lat': lat, 'lng': lng},
    );
    final data = body['data'];
    final List raw = data is List
        ? data
        : (data is Map ? (data['destinations'] as List? ?? []) : []);
    return raw
        .cast<Map<String, dynamic>>()
        .map(AutocompleteResult.fromJson)
        .toList();
  }

  /// GET /taxi/saved-addresses
  Future<List<SavedAddress>> getSavedAddresses() async {
    final body = await ApiClient.instance.get('/taxi/saved-addresses');
    final data = body['data'];
    final List raw = data is List
        ? data
        : (data is Map ? (data['addresses'] as List? ?? []) : []);
    return raw.cast<Map<String, dynamic>>().map(SavedAddress.fromJson).toList();
  }

  /// POST /taxi/saved-addresses
  Future<SavedAddress> saveAddress({
    required String label,
    required String name,
    required double lat,
    required double lng,
    String type = 'other',
  }) async {
    final body = await ApiClient.instance.post('/taxi/saved-addresses', data: {
      'label': label,
      'name': name,
      'lat': lat,
      'lng': lng,
      'type': type,
    });
    final data = body['data'];
    final addr =
        data is Map ? (data['address'] as Map<String, dynamic>? ?? data) : body;
    return SavedAddress.fromJson(addr as Map<String, dynamic>);
  }

  /// DELETE /taxi/saved-addresses/:id
  Future<void> deleteSavedAddress(String id) async {
    await ApiClient.instance.delete('/taxi/saved-addresses/$id');
  }

  /// GET /taxi/estimate-classes
  Future<EstimateClassesResponse> estimateClasses({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    return EstimateClassesResponse.fromJson(await ApiClient.instance.get(
      '/taxi/estimate-classes',
      query: {
        'origin_lat': originLat,
        'origin_lng': originLng,
        'dest_lat': destLat,
        'dest_lng': destLng,
      },
    ));
  }

  /// GET /taxi/ride/:id/route
  Future<RideRouteResponse> getRideRoute(String rideId) async {
    return RideRouteResponse.fromJson(
      await ApiClient.instance.get('/taxi/ride/$rideId/route'),
    );
  }

  /// POST /taxi/ride/:id/add-stop  (Idempotency-Key requis)
  Future<Map<String, dynamic>> addStop({
    required String rideId,
    required double stopLat,
    required double stopLng,
    required String stopAddress,
    required String idempotencyKey,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/add-stop',
      idempotencyKey: idempotencyKey,
      data: {
        'stop_lat': stopLat,
        'stop_lng': stopLng,
        'stop_address': stopAddress,
      },
    ));
  }

  /// GET /taxi/ride/:id/driver-location  (fallback HTTP du WS)
  Future<Map<String, dynamic>> getDriverLocation(String rideId) async {
    return _unwrap(
      await ApiClient.instance.get('/taxi/ride/$rideId/driver-location'),
    );
  }

  /// GET /taxi/driver/stats-today
  Future<DriverStatsToday> getDriverStatsToday() async {
    return DriverStatsToday.fromJson(
      await ApiClient.instance.get('/taxi/driver/stats-today'),
    );
  }

  /// GET /taxi/driver/earnings-history  period ∈ 'week' | 'month'
  Future<Map<String, dynamic>> getDriverEarningsHistory({
    String period = 'week',
  }) async {
    return _unwrap(await ApiClient.instance.get(
      '/taxi/driver/earnings-history',
      query: {'period': period},
    ));
  }

  /// GET /taxi/driver/heatmap
  Future<List<HeatmapHexagon>> getDriverHeatmap({
    required double lat,
    required double lng,
    double radiusKm = 5,
  }) async {
    final body = await ApiClient.instance.get(
      '/taxi/driver/heatmap',
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm},
    );
    final data = body['data'];
    final List raw = data is List
        ? data
        : (data is Map ? (data['hexagons'] as List? ?? []) : []);
    return raw
        .cast<Map<String, dynamic>>()
        .map(HeatmapHexagon.fromJson)
        .toList();
  }

  /// POST /taxi/ride/:id/start  (Idempotency-Key requis)
  Future<Map<String, dynamic>> startRide({
    required String rideId,
    required String idempotencyKey,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/start',
      data: const {},
      idempotencyKey: idempotencyKey,
    ));
  }

  /// POST /taxi/ride/:id/complete  (Idempotency-Key requis)
  Future<Map<String, dynamic>> completeRide({
    required String rideId,
    required String idempotencyKey,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/complete',
      data: const {},
      idempotencyKey: idempotencyKey,
    ));
  }

  /// POST /taxi/ride/:id/sos
  Future<Map<String, dynamic>> sendSos({
    required String rideId,
    required double lat,
    required double lng,
    required String message,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/sos',
      data: {
        'lat': lat,
        'lng': lng,
        'message': message,
      },
    ));
  }

  /// POST /taxi/ride/:id/report
  /// reason ∈ 'wrong_route' | 'attitude' | 'vehicle' | 'other'
  Future<Map<String, dynamic>> reportRide({
    required String rideId,
    required String reason,
    String? details,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/report',
      data: {
        'reason': reason,
        if (details != null) 'details': details,
      },
    ));
  }

  /// POST /taxi/ride/:id/rate-passenger  (chauffeur → passager)
  Future<Map<String, dynamic>> ratePassenger({
    required String rideId,
    required int score,
    List<String>? tags,
    String? comment,
  }) async {
    return _unwrap(await ApiClient.instance.post(
      '/taxi/ride/$rideId/rate-passenger',
      data: {
        'score': score,
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        if (comment != null) 'comment': comment,
      },
    ));
  }

  /// GET /taxi/stats  (statistiques profil passager)
  Future<Map<String, dynamic>> getUserTaxiStats() async {
    return _unwrap(await ApiClient.instance.get('/taxi/stats'));
  }

  /// GET /geo/reverse
  Future<ReverseGeocodeResult> reverseGeocode({
    required double lat,
    required double lng,
  }) async {
    return ReverseGeocodeResult.fromJson(await ApiClient.instance.get(
      '/geo/reverse',
      public: true,
      query: {'lat': lat, 'lng': lng},
    ));
  }

  // ─────────────────────────────────────────────────────────────
  //  MTN MOMO WALLET
  // ─────────────────────────────────────────────────────────────

  /// GET /wallet/balance  — récupérer le solde réel du portefeuille
  Future<Map<String, dynamic>> getWalletBalance() async {
    return ApiClient.instance.get('/wallet/balance');
  }

  /// POST /wallet/mtn/topup  — initier une recharge MoMo (push MTN)
  Future<Map<String, dynamic>> initiateMtnTopup({
    required int amount,
    required String phone,
  }) async {
    return ApiClient.instance.post('/wallet/mtn/topup', data: {
      'amount': amount,
      'phone': phone,
    });
  }

  /// GET /wallet/mtn/status/{referenceId}  — vérifier le statut de la recharge
  Future<Map<String, dynamic>> checkMtnTopupStatus(String referenceId) async {
    return ApiClient.instance.get('/wallet/mtn/status/$referenceId');
  }

  // ─────────────────────────────────────────────────────────────
  //  WEBSOCKET
  // ─────────────────────────────────────────────────────────────

  /// Connecte le WebSocket.
  /// [role] : 'PASSENGER' | 'DRIVER'
  Future<void> connectWebSocket() async {
    await TaxiSocket.instance.connect();
  }

  void _wsSend(Map<String, dynamic> payload) =>
      TaxiSocket.instance.send(payload);

  // ── Messages passager ─────────────────────────────────────────

  /// Demander une course via WebSocket (REQUEST_RIDE)
  void wsRequestRide({
    required double originLat,
    required double originLng,
    required String originAddress,
    required double destLat,
    required double destLng,
    required String destAddress,
  }) {
    _wsSend({
      'type': 'REQUEST_RIDE',
      'originLat': originLat,
      'originLng': originLng,
      'originAddress': originAddress,
      'destLat': destLat,
      'destLng': destLng,
      'destAddress': destAddress,
    });
  }

  /// Annuler une course (passager)
  void wsCancelRide(String rideId, {String reason = "Je n'ai plus besoin"}) =>
      _wsSend({
        'type': 'CANCEL_RIDE',
        'rideId': rideId,
        'reason': reason,
      });

  /// Envoyer un message de chat temps réel (passager ou chauffeur)
  void wsSendMessage({required String rideId, required String content}) =>
      _wsSend({
        'type': 'SEND_MESSAGE',
        'rideId': rideId,
        'content': content,
      });

  // ── Messages chauffeur ────────────────────────────────────────

  /// Accepter ou refuser une course proposée
  void wsDriverResponse({required String rideId, required bool accepted}) =>
      _wsSend(
          {'type': 'DRIVER_RESPONSE', 'rideId': rideId, 'accepted': accepted});

  /// Confirmer le démarrage de la course
  void wsStartRide(String rideId) =>
      _wsSend({'type': 'START_RIDE', 'rideId': rideId});

  /// Terminer une course
  void wsCompleteRide(String rideId, {int? finalFare}) => _wsSend({
        'type': 'COMPLETE_RIDE',
        'rideId': rideId,
        if (finalFare != null) 'finalFare': finalFare,
      });

  /// Mettre à jour la position GPS (chauffeur — toutes les 2 s)
  void wsUpdateLocation({
    required double lat,
    required double lng,
    double accuracy = 5,
    double speed = 0,
    double bearing = 0,
    String? rideId,
  }) {
    _wsSend({
      'type': 'LOCATION_UPDATE',
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
      'speed': speed,
      'bearing': bearing,
      if (rideId != null) 'rideId': rideId,
    });
  }

  // ─────────────────────────────────────────────────────────────
  //  PARSE TYPE WS
  // ─────────────────────────────────────────────────────────────

  static WsMessageType parseWsType(String? type) {
    switch (type) {
      case 'CONN_OK':
        return WsMessageType.conn_ok;
      case 'LOCATION_CONFIRMED':
        return WsMessageType.location_confirmed;
      case 'NEW_RIDE_REQUEST':
        return WsMessageType.new_ride_request;
      case 'RESPONSE_OK':
        return WsMessageType.response_ok;
      case 'RIDE_STARTED_OK':
        return WsMessageType.ride_started_ok;
      case 'RIDE_COMPLETED_OK':
        return WsMessageType.ride_completed_ok;
      case 'ACCOUNT_SUSPENDED':
        return WsMessageType.account_suspended;
      case 'PROPOSING_RIDE':
        return WsMessageType.proposing_ride;
      case 'NO_DRIVERS_AVAILABLE':
        return WsMessageType.no_drivers_available;
      case 'RIDE_MATCHED':
        return WsMessageType.ride_matched;
      case 'DRIVER_LOCATION':
        return WsMessageType.driver_location;
      case 'RIDE_STARTED':
        return WsMessageType.ride_started;
      case 'RIDE_COMPLETED':
        return WsMessageType.ride_completed;
      case 'RIDE_CANCELLED':
        return WsMessageType.ride_cancelled;
      case 'RIDE_CANCELLED_BY_PASSENGER':
        return WsMessageType.ride_cancelled_by_passenger;
      case 'MESSAGE_SENT':
        return WsMessageType.message_sent;
      case 'NEW_MESSAGE':
        return WsMessageType.new_message;
      case 'SESSION_REPLACED':
        return WsMessageType.session_replaced;
      case 'ACTIVE_RIDE_STATE':
        return WsMessageType.active_ride_state;
      case 'RIDE_AUTO_ASSIGNED':
        return WsMessageType.ride_auto_assigned;
      case 'RIDE_ALREADY_TAKEN':
        return WsMessageType.ride_already_taken;
      case 'RIDE_TAKEN':
        return WsMessageType.ride_taken;
      case 'ERROR':
        return WsMessageType.error;
      default:
        return WsMessageType.unknown;
    }
  }

  // ─────────────────────────────────────────────────────────────
  //  DISPOSE
  // ─────────────────────────────────────────────────────────────

  // ── Envoi de position GPS en continu (chauffeur) ────────────────
  void startSendingLocation() async {
    _gpsSubscription?.cancel();

    // Vérifier les permissions avant de s'abonner pour éviter tout crash
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    _gpsSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5, // Envoyer si déplacé de 5m minimum
      ),
    ).listen((Position pos) {
      wsUpdateLocation(
        lat: pos.latitude,
        lng: pos.longitude,
        accuracy: pos.accuracy,
        speed: pos.speed * 3.6, // m/s → km/h
        bearing: pos.heading,
      );
    });
  }

  void stopSendingLocation() {
    _gpsSubscription?.cancel();
    _gpsSubscription = null;
  }

  void _disconnectWs() {
    stopSendingLocation();
    TaxiSocket.instance.close();
  }

  void _handleSessionReplaced() {
    clearSession();

    final context = navigatorKey.currentState?.overlay?.context;
    if (context != null) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Session Remplacée'),
          content: const Text(
            'Votre compte a été connecté sur un autre appareil. '
            'Vous avez été déconnecté.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                GoRouter.of(context).go('/login');
              },
              child: const Text('D\'accord'),
            ),
          ],
        ),
      );
    }
  }

  void dispose() => _disconnectWs();
}

// ════════════════════════════════════════════════════════════════════
//  Modèle Message de Chat Temps Réel
// ════════════════════════════════════════════════════════════════════
class ChatMessage {
  final String id;
  final String content;
  final String? readAt;
  final String createdAt;
  final String senderId;
  final String senderFirstName;
  final String senderRole; // 'PASSENGER' | 'DRIVER'

  const ChatMessage({
    required this.id,
    required this.content,
    this.readAt,
    required this.createdAt,
    required this.senderId,
    required this.senderFirstName,
    required this.senderRole,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'] as Map<String, dynamic>? ?? {};
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      readAt: json['readAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
      senderId: sender['id']?.toString() ?? '',
      senderFirstName: sender['firstName']?.toString() ?? '',
      senderRole: sender['role']?.toString() ?? 'PASSENGER',
    );
  }

  bool get isMe => senderId == TaxiService.instance.session?.userId;
}
