import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:fihirana/features/announcement/data/services/seen_announcements.dart';
import 'package:fihirana/shared/widgets/common/announcement_notification.dart';

/// Runs in its own isolate when a push arrives while the app is closed or in
/// the background.
///
/// The server always puts a `notification` block in the message, so Android
/// and iOS show it themselves and there is nothing left to do here. It must
/// still exist: without a registered handler the plugin logs an error for every
/// background message.
@pragma('vm:entry-point')
Future<void> handlePushInBackground(RemoteMessage message) async {
  // Record the id here, because the system only draws this notification. The
  // in-app check reads the same list and stays quiet about it later.
  final id = _announcementIdOf(message);
  if (id != null) await SeenAnnouncements.markSeen(id);
}

String? _announcementIdOf(RemoteMessage message) {
  final id = message.data['announcementId'];
  if (id is String && id.isNotEmpty) return id;
  return null;
}

/// The app's only channel that works while the app is closed.
///
/// A timer or a local alarm lives inside the app process, so it stops when the
/// system kills the app. A push is delivered by the phone's own notification
/// service, which starts the app process for it. That is how the app reaches a
/// closed phone, the same way a chat app does.
class PushNotificationService {
  /// Every phone of the app subscribes to this topic, so one send reaches all.
  static const String announcementTopic = 'announcements';

  /// One document per phone, named after its token. The server reads this
  /// collection to know which tokens are still alive.
  static const String tokenCollection = 'device_tokens';

  static bool _initialized = false;
  static StreamSubscription<String>? _tokenRefresh;

  /// Registers the phone for announcements. Safe to call once per launch and
  /// safe to fail: a phone without permission still gets the in-app list.
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      final messaging = FirebaseMessaging.instance;

      // No prompt here. The welcome screen already asks for the notification
      // permission, and that same grant is what lets a push be shown.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      await messaging.subscribeToTopic(announcementTopic);
      await _saveToken(await messaging.getToken());

      _tokenRefresh?.cancel();
      _tokenRefresh = messaging.onTokenRefresh.listen(
        _saveToken,
        onError: (Object error) {
          if (kDebugMode) print('Push: token refresh failed: $error');
        },
      );

      FirebaseMessaging.onMessage.listen(_showWhileOpen);
      _initialized = true;
    } catch (e) {
      // No Firebase messaging on this build (for example a platform the
      // plugin does not support yet): the rest of the app must still start.
      _initialized = false;
      if (kDebugMode) print('Push: not initialized: $e');
    }
  }

  /// Writes or refreshes this phone's token. The server sends to the topic, so
  /// the document exists to see live installs and to remove dead tokens.
  static Future<void> _saveToken(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection(tokenCollection)
          .doc(token)
          .set({
        'token': token,
        'platform': defaultTargetPlatform.name,
        'topic': announcementTopic,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) print('Push: could not save the token: $e');
    }
  }

  /// A push that arrives while the app is open is not drawn by the system, so
  /// the app draws it through the same builder the Firestore poll uses.
  static Future<void> _showWhileOpen(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    final id = _announcementIdOf(message) ?? message.messageId ?? 'push';
    try {
      // Marked first: the poll runs every minute and must not repeat it.
      await SeenAnnouncements.markSeen(id);
      await AnnouncementNotificationBuilder.showNewAnnouncement(
        id: id,
        title: notification.title ?? 'Filazana',
        message: notification.body ?? '',
      );
    } catch (e) {
      if (kDebugMode) print('Push: could not show the message: $e');
    }
  }

  /// Stops delivery to this phone, used when the user turns announcements off.
  static Future<void> unsubscribe() async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(announcementTopic);
    } catch (e) {
      if (kDebugMode) print('Push: could not unsubscribe: $e');
    }
  }
}
