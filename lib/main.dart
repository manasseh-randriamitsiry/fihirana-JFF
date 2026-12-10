import 'package:fihirana/core/error/error_handler.dart';
import 'package:fihirana/core/utils/push_notification_service.dart';
import 'package:fihirana/features/intro/presentation/pages/app_bootstrap.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Registered before the app starts so a push that launches the process from
  // a closed state always finds a handler.
  FirebaseMessaging.onBackgroundMessage(handlePushInBackground);
  ErrorHandler.installWidgetErrorBoundary();
  runApp(const AppBootstrap());
}
