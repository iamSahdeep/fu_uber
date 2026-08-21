import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;

  const StoredSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
  });

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'userId': userId,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'role': role,
      };

  factory StoredSession.fromJson(Map<String, dynamic> json) => StoredSession(
        accessToken: json['accessToken']?.toString() ?? '',
        refreshToken: json['refreshToken']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        firstName: json['firstName']?.toString() ?? '',
        lastName: json['lastName']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        role: json['role']?.toString() ?? 'PASSENGER',
      );
}

class SessionStore extends ChangeNotifier {
  SessionStore._();
  static final SessionStore instance = SessionStore._();

  static const _sessionKey = 'saamaya_session';
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> save(StoredSession session) async {
    await _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));
    notifyListeners();
  }

  Future<StoredSession?> read() async {
    String? raw;
    try {
      raw = await _storage.read(key: _sessionKey);
    } catch (_) {
      return null;
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      return StoredSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      try {
        await clear();
      } catch (_) {}
      return null;
    }
  }

  Future<String?> get accessToken async => (await read())?.accessToken;
  Future<String?> get refreshToken async => (await read())?.refreshToken;

  Future<void> updateTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    final current = await read();
    if (current == null) return;
    await save(StoredSession(
      accessToken: accessToken,
      refreshToken: refreshToken ?? current.refreshToken,
      userId: current.userId,
      firstName: current.firstName,
      lastName: current.lastName,
      phone: current.phone,
      role: current.role,
    ));
  }

  Future<void> clear() async {
    await _storage.delete(key: _sessionKey);
    notifyListeners();
  }
}
