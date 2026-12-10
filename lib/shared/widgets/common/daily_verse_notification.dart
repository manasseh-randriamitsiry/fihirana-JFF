import 'package:flutter/foundation.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:fihirana/shared/widgets/common/notification_styles.dart';

class DailyVerseNotificationBuilder {
  static const int notificationId = 100;

  /// The verse pinned on the lock screen. A separate id from the scheduled
  /// reminder so the two never replace each other.
  static const int lockScreenNotificationId = 102;

  static const String lockScreenChannelKey = 'daily_verse_lock_channel';

  static Future<void> scheduleDailyVerse({
    required String reference,
    required String text,
    required String book,
    required int chapter,
    required int verse,
    required int hour,
    required int minute,
  }) async {
    final content = NotificationLayouts.createBigTextNotification(
      id: notificationId,
      channelKey: 'daily_verse_channel',
      title: '📖 $reference',
      body: text,
      category: NotificationCategory.Reminder,
      additionalPayload: {
        'book': book,
        'chapter': chapter.toString(),
        'verse': verse.toString(),
        'type': 'daily_verse',
      },
    );

    try {
      await AwesomeNotifications().createNotification(
        content: content,
        schedule: dailySchedule(hour, minute),
      );
    } catch (error) {
      // Android 12+ refuses exact alarms until the user grants them, and the
      // plugin then throws instead of scheduling. A verse that may be a few
      // minutes late is better than a verse that never arrives.
      if (kDebugMode) {
        print('Daily verse: exact alarm refused ($error), retrying unpinned');
      }
      await AwesomeNotifications().createNotification(
        content: content,
        schedule: dailySchedule(hour, minute, precise: false),
      );
    }
  }

  /// The daily verse alarm, deliberately repeating instead of one-shot.
  ///
  /// A repeating schedule is the one that survives a week without a launch: a
  /// one-shot would have to be re-created by the app itself, so the verse would
  /// simply stop arriving. The plugin's own documentation warns that repeating
  /// schedules can still be delayed by the system's battery savers, which is
  /// what the exact-alarm and Doze checks in [NotificationReliability] exist
  /// to surface to the user.
  @visibleForTesting
  static NotificationCalendar dailySchedule(int hour, int minute,
      {bool precise = true}) {
    return NotificationCalendar(
      hour: hour,
      minute: minute,
      second: 0,
      repeats: true,
      allowWhileIdle: true,
      preciseAlarm: precise,
    );
  }

  static Future<void> cancelDailyVerseNotifications() async {
    await AwesomeNotifications().cancel(notificationId);
  }

  /// Keeps today's verse on the lock screen.
  ///
  /// Ongoing and undismissable so it is still readable after the phone has
  /// been locked for hours; the daily verse switch cancels it, and the silent
  /// channel means it never makes a sound or wakes the screen. Android shows
  /// a public notification in full on the lock screen, which is why this one
  /// does not use the private default.
  static Future<void> showOnLockScreen({
    required String reference,
    required String text,
    required String book,
    required int chapter,
    required int verse,
  }) async {
    final content = NotificationLayouts.createBigTextNotification(
      id: lockScreenNotificationId,
      channelKey: lockScreenChannelKey,
      title: '📖 $reference',
      body: text,
      summary: 'Andininy ho an\'ny andro',
      category: NotificationCategory.Reminder,
      locked: true,
      autoDismissible: false,
      additionalPayload: {
        'book': book,
        'chapter': chapter.toString(),
        'verse': verse.toString(),
        'type': 'daily_verse',
      },
    );

    await AwesomeNotifications().createNotification(content: content);
  }

  static Future<void> cancelLockScreenVerse() async {
    await AwesomeNotifications().cancel(lockScreenNotificationId);
  }

  static Future<void> sendTestNotification({
    required String reference,
    required String text,
    required String book,
    required int chapter,
    required int verse,
  }) async {
    final content = NotificationLayouts.createBigTextNotification(
      id: 101, // Different ID for test
      channelKey: 'daily_verse_channel',
      title: '📖 $reference',
      body: text,
      additionalPayload: {
        'book': book,
        'chapter': chapter.toString(),
        'verse': verse.toString(),
        'type': 'daily_verse',
      },
    );

    await AwesomeNotifications().createNotification(content: content);
  }

  static Future<void> cancelTestNotification() async {
    await AwesomeNotifications().cancel(101);
  }
}
