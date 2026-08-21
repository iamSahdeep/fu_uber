// ════════════════════════════════════════════════════════════════════
// lib/services/fcm_service.dart
//
// Service FCM applicatif — permission, token registration, foreground
// et background message listeners.
// ════════════════════════════════════════════════════════════════════

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../modules/b2_taxi/data/repositories/taxi_service.dart';

class FcmService {
  static final _messaging = FirebaseMessaging.instance;

  /// Appeler après login — enregistre le token FCM sur le serveur
  static Future<void> registerToken(String accessToken) async {
    try {
      // 1. Demander la permission (iOS obligatoire, Android 13+)
      final settings = await _messaging.requestPermission(
        alert:       true,
        badge:       true,
        sound:       true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      // 2. Obtenir le token FCM de l'appareil
      final token = await _messaging.getToken();
      if (token == null) return;

      // 3. Envoyer au serveur SaamayaOcity via TaxiService
      final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await TaxiService.instance.registerDeviceToken(
        token:    token,
        platform: platform,
      );

      // 4. Écouter les refreshs de token
      _messaging.onTokenRefresh.listen((newToken) async {
        try {
          await TaxiService.instance.registerDeviceToken(
            token:    newToken,
            platform: platform,
          );
        } catch (_) {}
      });
    } catch (_) {}
  }

  /// Appeler au logout — supprimer le token FCM
  static Future<void> unregisterToken(String accessToken) async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await TaxiService.instance.unregisterDeviceToken(token: token);
      }
      await _messaging.deleteToken();
    } catch (_) {}
  }

  /// Gérer les messages reçus en foreground
  static void listenForeground(Function(RemoteMessage) onMessage) {
    FirebaseMessaging.onMessage.listen(onMessage);
  }

  /// Gérer le tap sur une notification (app en background)
  static void listenOnTap(Function(RemoteMessage) onTap) {
    FirebaseMessaging.onMessageOpenedApp.listen(onTap);
  }
}
