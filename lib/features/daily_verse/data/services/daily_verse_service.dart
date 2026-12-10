import 'dart:async';
import 'dart:math';
import 'package:fihirana/core/utils/home_widget_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fihirana/features/daily_verse/domain/entities/daily_verse.dart';
import 'package:fihirana/features/bible/data/services/bible_service.dart';
import 'package:fihirana/core/constants/inspiring_verses.dart';
import 'package:fihirana/core/utils/bible_book_order.dart';
import 'package:fihirana/shared/widgets/common/daily_verse_notification.dart';
import 'package:fihirana/features/daily_verse/domain/repositories/i_daily_verse_service.dart';

class DailyVerseService implements IDailyVerseService {
  static final DailyVerseService _instance = DailyVerseService._internal();
  factory DailyVerseService() => _instance;
  DailyVerseService._internal();

  final BibleService _bibleService = BibleService();
  static const String _lastVerseKey = 'last_daily_verse';
  static const String _lastVerseDateKey = 'last_daily_verse_date';

  /// The next notification time as minutes since midnight, or unset when the
  /// user never scheduled one. Needed to tell "disabled" apart from the
  /// settings default of enabled=true.
  static const String _scheduledAtKey = 'daily_verse_scheduled_minutes';

  /// The switch DailyVerseRepositoryImpl persists. Mirrored here so the lock
  /// screen verse follows the same setting as the daily notification.
  static const String _enabledKey = 'daily_verse_enabled';

  /// Get the verse of the day
  ///
  /// The home screen widget shows this same verse, so every resolution feeds
  /// it here instead of from whichever screen happens to ask first.
  @override
  Future<DailyVerse> getVerseOfTheDay() async {
    final verse = await _resolveVerseOfTheDay();
    unawaited(HomeWidgetService.updateDailyVerse(verse));
    unawaited(_showOnLockScreen(verse));
    return verse;
  }

  /// Pins today's verse on the lock screen as a silent, ongoing notification.
  /// Unset means enabled, matching the settings default; a failure here must
  /// never cost the reader the verse itself.
  Future<void> _showOnLockScreen(DailyVerse verse) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_enabledKey) == false) return;
      await DailyVerseNotificationBuilder.showOnLockScreen(
        reference: verse.reference,
        text: verse.text,
        book: verse.book,
        chapter: verse.chapter,
        verse: verse.verse,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Daily verse: could not show the lock screen verse: $e');
      }
    }
  }

  Future<DailyVerse> _resolveVerseOfTheDay() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now();
    // Zero-padded, because DateTime.parse below reads this same string back and
    // rejects the unpadded form a day like 2026-11-03 produces.
    final todayString = today.toIso8601String().substring(0, 10);

    // Check if we already have a verse for today
    final lastVerseDate = prefs.getString(_lastVerseDateKey);
    if (lastVerseDate == todayString) {
      // Try to get cached verse data
      final book = prefs.getString('${_lastVerseKey}_book');
      final chapter = prefs.getInt('${_lastVerseKey}_chapter');
      final verse = prefs.getInt('${_lastVerseKey}_verse');
      final text = prefs.getString('${_lastVerseKey}_text');
      final reference = prefs.getString('${_lastVerseKey}_reference');

      if (book != null &&
          chapter != null &&
          verse != null &&
          text != null &&
          reference != null) {
        return DailyVerse(
          book: book,
          chapter: chapter,
          verse: verse,
          text: text,
          reference: reference,
          date: DateTime.parse(todayString),
        );
      }
    }

    // Generate new verse for today
    final newVerse = await _generateRandomVerse();

    // Save it with individual keys
    await prefs.setString(_lastVerseDateKey, todayString);
    await prefs.setString('${_lastVerseKey}_book', newVerse.book);
    await prefs.setInt('${_lastVerseKey}_chapter', newVerse.chapter);
    await prefs.setInt('${_lastVerseKey}_verse', newVerse.verse);
    await prefs.setString('${_lastVerseKey}_text', newVerse.text);
    await prefs.setString('${_lastVerseKey}_reference', newVerse.reference);

    return newVerse;
  }

  /// Generate a random verse from the curated list of inspiring verses
  Future<DailyVerse> _generateRandomVerse() async {
    await _bibleService.initialize((message) {
      if (kDebugMode) {
        print('Bible service: $message');
      }
    });

    // Try to get a verse from the curated list
    try {
      final random = Random();
      // Try up to 10 times to find a valid verse from the list
      for (int i = 0; i < 10; i++) {
        final verseData =
            InspiringVerses.list[random.nextInt(InspiringVerses.list.length)];
        final englishBook = verseData['book'] as String;
        final chapterNum = verseData['chapter'] as int;
        final verseNum = verseData['verse'] as int;

        // Translate book name to Malagasy (or whatever BibleService uses)
        final bookName = BibleBookOrder.getDisplayName(englishBook);

        final book = _bibleService.getBook(bookName);
        if (book == null) {
          if (kDebugMode) {
            print('Book not found: $bookName (English: $englishBook)');
          }
          continue;
        }

        final chapter = book.getChapter(chapterNum);
        if (chapter == null) {
          if (kDebugMode) print('Chapter not found: $chapterNum in $bookName');
          continue;
        }

        final verseText = chapter.verses[verseNum];
        if (verseText == null || verseText.isEmpty) {
          if (kDebugMode) {
            print('Verse not found: $verseNum in $bookName $chapterNum');
          }
          continue;
        }

        return DailyVerse(
          book: bookName,
          chapter: chapterNum,
          verse: verseNum,
          text: verseText,
          reference: '$bookName $chapterNum:$verseNum',
          date: DateTime.now(),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error getting inspiring verse: $e');
      }
    }

    // Fallback: Generate completely random verse if curated list fails
    if (kDebugMode) {
      print('Falling back to random verse generation');
    }

    // Get all books with actual content
    final books = _bibleService.getBooksWithActualContent();
    if (books.isEmpty) {
      throw Exception('No Bible books available');
    }

    // Select random book
    final random = Random();
    final randomBook = books[random.nextInt(books.length)];

    // Get chapters for the book
    final chapters = _bibleService.getChaptersForBook(randomBook);
    if (chapters.isEmpty) {
      throw Exception('No chapters found for book: $randomBook');
    }

    // Select random chapter
    final randomChapter = chapters[random.nextInt(chapters.length)];

    // Get the book and chapter
    final book = _bibleService.getBook(randomBook);
    if (book == null) {
      throw Exception('Book not found: $randomBook');
    }

    final chapter = book.getChapter(randomChapter);
    if (chapter == null) {
      throw Exception('Chapter not found: $randomChapter in $randomBook');
    }

    // Get verses
    final verses = chapter.verses;
    if (verses.isEmpty) {
      throw Exception('No verses found in $randomBook $randomChapter');
    }

    // Select random verse
    final verseNumbers = verses.keys.toList();
    final randomVerseNumber = verseNumbers[random.nextInt(verseNumbers.length)];
    final verseText = verses[randomVerseNumber] ?? '';

    return DailyVerse(
      book: randomBook,
      chapter: randomChapter,
      verse: randomVerseNumber,
      text: verseText,
      reference: '$randomBook $randomChapter:$randomVerseNumber',
      date: DateTime.now(),
    );
  }

  /// Schedule daily notification at specified time
  @override
  Future<void> scheduleDailyNotification(int hour, int minute) async {
    // Resolve the verse before the alarm is touched. This throws when the
    // corpus is not ready yet, and a failed re-arm must not leave the user with
    // no scheduled verse at all.
    final verse = await getVerseOfTheDay();

    // Only the reminder is replaced. Cancelling everything here also deleted
    // the stored time, so a failed re-arm left the feature silently off for
    // good, and the lock screen verse disappeared until the next launch.
    await DailyVerseNotificationBuilder.cancelDailyVerseNotifications();

    // Create notification
    await DailyVerseNotificationBuilder.scheduleDailyVerse(
      reference: verse.reference,
      text: verse.text,
      book: verse.book,
      chapter: verse.chapter,
      verse: verse.verse,
      hour: hour,
      minute: minute,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_scheduledAtKey, hour * 60 + minute);

    if (kDebugMode) {
      print('Daily verse notification scheduled for $hour:$minute');
    }
  }

  /// Re-arm the stored schedule with today's verse.
  ///
  /// A scheduled notification keeps the body it was created with, so without
  /// this the "daily" verse repeats whatever was current when the settings
  /// screen was last opened. Launches that never scheduled anything are
  /// ignored so the feature is not enabled by itself.
  @override
  Future<void> rearmScheduledNotification() async {
    final prefs = await SharedPreferences.getInstance();
    final minutesSinceMidnight = prefs.getInt(_scheduledAtKey);
    if (minutesSinceMidnight == null) return;

    await scheduleDailyNotification(
        minutesSinceMidnight ~/ 60, minutesSinceMidnight % 60);
  }

  /// Cancel all daily verse notifications
  @override
  Future<void> cancelDailyNotifications() async {
    await DailyVerseNotificationBuilder.cancelDailyVerseNotifications();
    await DailyVerseNotificationBuilder.cancelLockScreenVerse();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_scheduledAtKey);
    if (kDebugMode) {
      print('Daily verse notifications cancelled');
    }
  }

  /// Send test notification immediately
  @override
  Future<void> sendTestNotification() async {
    final verse = await getVerseOfTheDay();

    await DailyVerseNotificationBuilder.sendTestNotification(
      reference: verse.reference,
      text: verse.text,
      book: verse.book,
      chapter: verse.chapter,
      verse: verse.verse,
    );
  }
}
