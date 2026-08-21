// ════════════════════════════════════════════════════════════════════
// lib/shared/notifications/notification_service.dart
//
// Service de Notifications Push Firebase Cloud Messaging (FCM)
// Configure les permissions, écouteurs de messages foreground/background
// et expose les streams de notification vers l'interface de l'application.
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

/// Handler de messages reçu en tâche de fond (Background/Terminated)
/// Doit être une fonction globale de premier niveau.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Optionnel : Si vous devez utiliser des plugins, initialisez Firebase ici
  // await Firebase.initializeApp();
  if (kDebugMode) {
    print("Background message received: ${message.messageId}");
    print("Payload: ${message.data}");
  }
}

class NotificationService {
  // ── Singleton ─────────────────────────────────────────────────
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Contrôleurs de flux pour diffuser les événements dans l'app
  final StreamController<String> _notificationStreamController =
      StreamController<String>.broadcast();
  final StreamController<RemoteMessage> _fcmMessageStreamController =
      StreamController<RemoteMessage>.broadcast();
  
  Stream<String> get notificationStream => _notificationStreamController.stream;
  Stream<RemoteMessage> get fcmMessageStream => _fcmMessageStreamController.stream;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  bool _isInitialized = false;

  /// Initialise l'intégration Firebase Core & Firebase Messaging
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // 1. Initialiser Firebase
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Demander les permissions système de notification (Android 13+ & iOS)
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (kDebugMode) {
        print('User FCM permission status: ${settings.authorizationStatus}');
      }

      // 3. Obtenir le Token FCM unique de l'appareil
      _fcmToken = await messaging.getToken();
      if (kDebugMode) {
        print("FCM Registration Token: $_fcmToken");
      }

      // 4. Écouter le renouvellement du Token
      messaging.onTokenRefresh.listen((token) {
        _fcmToken = token;
        _syncTokenWithBackend(token);
      });

      if (_fcmToken != null) {
        _syncTokenWithBackend(_fcmToken!);
      }

      // 5. Enregistrer le Background Handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // 6. Écouter les messages reçus en avant-plan (Foreground)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _fcmMessageStreamController.add(message);
        final notification = message.notification;
        final data = message.data;

        final title = notification?.title ?? data['title'] ?? 'Notification Ocity';
        final body = notification?.body ?? data['body'] ?? '';

        handleIncomingNotification(title, body);
      });

      // 7. Écouter les clics sur les notifications (quand l'app est en arrière-plan)
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _fcmMessageStreamController.add(message);
        final notification = message.notification;
        final data = message.data;

        final title = notification?.title ?? data['title'] ?? 'Notification Ouverte';
        final body = notification?.body ?? data['body'] ?? '';

        handleIncomingNotification("Opened: $title", body);
      });

      // 8. Vérifier si l'application a été lancée depuis un clic sur notification
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _fcmMessageStreamController.add(initialMessage);
        final notification = initialMessage.notification;
        final data = initialMessage.data;

        final title = notification?.title ?? data['title'] ?? 'Launch Notification';
        final body = notification?.body ?? data['body'] ?? '';

        handleIncomingNotification("Launch: $title", body);
      }

      _isInitialized = true;
    } catch (e) {
      if (kDebugMode) {
        print("Échec initialisation Firebase/FCM : $e");
      }
    }
  }

  /// Diffuse le message de notification dans le flux de l'application
  void handleIncomingNotification(String title, String message) {
    _notificationStreamController.add("$title: $message");
  }

  /// Synchronise le token de l'appareil avec le backend
  void _syncTokenWithBackend(String token) {
    // Si l'utilisateur est authentifié, on pourrait appeler l'API de synchronisation de token.
    if (kDebugMode) {
      print("Synchronisation du Token FCM avec le serveur : $token");
    }
  }

  /// Ferme les streams lors de la destruction
  void dispose() {
    _notificationStreamController.close();
    _fcmMessageStreamController.close();
  }
}
