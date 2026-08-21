import 'package:flutter/material.dart';
import 'app.dart';
import 'shared/notifications/notification_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser les notifications push Firebase Cloud Messaging (FCM)
  await NotificationService().initialize();

  runApp(const SaamayaApp());
}
