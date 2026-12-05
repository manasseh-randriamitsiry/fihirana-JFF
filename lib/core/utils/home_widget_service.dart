import 'dart:async';
import 'dart:io';

import 'package:fihirana/app/theme/color_controller.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/audio/data/services/audio_service.dart';
import 'package:fihirana/features/audio/presentation/pages/audio_player_screen.dart';
import 'package:fihirana/features/daily_verse/domain/entities/daily_verse.dart';
import 'package:fihirana/features/hymn/data/services/hymn_service.dart';
import 'package:fihirana/features/hymn/domain/entities/hymn.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Brightness, ThemeMode;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Feeds the Android home screen widgets.
///
/// The widgets are native views drawn by the launcher, so nothing here renders
/// anything: it hands the latest verse or playback snapshot to
/// `WidgetData.kt`, which the widget providers read back on every redraw.
/// Every call is best effort - a launcher that refuses an update must never
/// interrupt a verse or playback.
class HomeWidgetService {
  HomeWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.manasseh.fihirana_jff/widgets');

  /// Only Android has these widgets wired up; iOS needs a WidgetKit extension
  /// target, which is added in Xcode rather than from Dart.
  static bool get _isSupported => !kIsWeb && Platform.isAndroid;

  static String? _lastNowPlaying;
  static String? _lastDesign;

  /// Starts listening for widget taps. Called once during bootstrap, before
  /// the first frame, so a tap that launched the app is not lost.
  static void init() {
    if (!_isSupported) return;
    _log('init: listening for widget taps');
    _channel.setMethodCallHandler((call) async {
      _log('channel call ${call.method}');
      if (call.method == 'openPlayer') unawaited(_openPlayer());
      return null;
    });
    unawaited(_consumePendingPlayerTap());
  }

  static void _log(String message) {
    if (kDebugMode) print('HomeWidgetService: $message');
  }

  /// A tap that started the app arrives before the channel exists, so Android
  /// keeps it until the app asks for it.
  static Future<void> _consumePendingPlayerTap() async {
    try {
      final pending = await _channel.invokeMethod<bool>('consumeOpenPlayer');
      _log('consumeOpenPlayer -> $pending');
      if (pending == true) await _openPlayer();
    } catch (error) {
      _log('could not read the pending widget tap: $error');
    }
  }

  /// The now playing widget opens the player itself, not the home screen.
  ///
  /// A tap can start a fresh process, where nothing has been restored into
  /// [AudioService] yet, so the hymn the widget was showing is recovered from
  /// the id published with the last snapshot. The push waits for the app's
  /// navigator, otherwise the player would be replaced by the home route.
  static Future<void> _openPlayer() async {
    final playing = AudioService.instance.currentHymn;
    _log('openPlayer: current=${playing?.id}');
    final hymn = playing ?? await _lastPlayingHymn();
    if (hymn == null) {
      _log('openPlayer: no hymn to show, leaving the app where it is');
      return;
    }
    await _waitForNavigator();
    final context = Get.context;
    _log('openPlayer: hymn=${hymn.id} route=${Get.currentRoute} '
        'context=${context != null}');
    if (context == null || !context.mounted) return;
    AudioPlayerNavigator.navigateToEnhancedPlayer(
      context,
      hymn: hymn,
      playlist: null,
      initialIndex: null,
    );
    _log('openPlayer: player pushed');
  }

  static const String _lastPlayingHymnKey = 'widget_now_playing_hymn_id';

  /// The hymn the now playing widget belongs to, as of the last snapshot.
  static Future<Hymn?> _lastPlayingHymn() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_lastPlayingHymnKey) ?? '';
    _log('lastPlayingHymn: stored id="$id"');
    if (id.isEmpty) return null;
    try {
      final hymn = await HymnService().getHymnById(id);
      _log('lastPlayingHymn: resolved ${hymn?.hymnNumber}');
      return hymn;
    } catch (error) {
      _log('could not restore the widget hymn: $error');
      return null;
    }
  }

  /// The player is pushed once the app is past its splash/boot route; before
  /// that the route would be thrown away with the boot screen.
  static Future<void> _waitForNavigator() async {
    for (var attempt = 0; attempt < 60; attempt++) {
      final route = Get.currentRoute;
      if (Get.context != null && route.isNotEmpty && route != '/splash') {
        _log('waitForNavigator: ready after ${attempt * 500}ms on $route');
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    _log('waitForNavigator: gave up, route=${Get.currentRoute}');
  }

  /// Asks the launcher to place the daily verse widget. Shown by Android as a
  /// confirmation dialog, which is the system's way of asking the user.
  static Future<void> requestPinDailyVerseWidget() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<bool>('requestPinDailyVerseWidget');
    } catch (error) {
      if (kDebugMode) {
        print('HomeWidgetService: could not request the verse widget: $error');
      }
    }
  }

  /// Publishes the verse of the day, replacing what the widget shows.
  static Future<void> updateDailyVerse(DailyVerse verse) async {
    if (!_isSupported) return;
    await _syncDesignTokens();
    try {
      await _channel.invokeMethod<void>('updateDailyVerse', {
        'text': verse.text,
        'reference': verse.reference,
        'date': verse.date.toIso8601String().substring(0, 10),
      });
    } catch (error) {
      if (kDebugMode) {
        print('HomeWidgetService: could not update the verse widget: $error');
      }
    }
  }

  /// Sends the app's colour roles to the widgets.
  ///
  /// The launcher draws a widget in its own process, so it cannot read the
  /// Flutter theme: the palette the user picked in Settings has to travel. The
  /// snapshot is compared first, because the player notifies far more often
  /// than the theme changes.
  static Future<void> _syncDesignTokens() async {
    if (!_isRegisteredColorController) return;
    final controller = Get.find<ColorController>();
    final isDark = controller.themeMode == ThemeMode.dark ||
        (controller.themeMode == ThemeMode.system &&
            PlatformDispatcher.instance.platformBrightness == Brightness.dark);
    final scheme =
        (isDark ? controller.getDarkTheme() : controller.getLightTheme())
            .colorScheme;
    final surfaces = AppSurfaces.from(scheme);
    final tokens = <String, int>{
      'paper': surfaces.paper.toARGB32(),
      'ink': surfaces.ink.toARGB32(),
      'ink2': surfaces.ink2.toARGB32(),
      'muted': surfaces.muted.toARGB32(),
      'rule': surfaces.rule.toARGB32(),
      'accent': surfaces.accent.toARGB32(),
      'onAccent': surfaces.onAccent.toARGB32(),
      'accentSoft': surfaces.accentSoft.toARGB32(),
    };

    final signature = tokens.values.join(',');
    if (signature == _lastDesign) return;
    _lastDesign = signature;

    try {
      await _channel.invokeMethod<void>('updateDesign', tokens);
    } catch (error) {
      if (kDebugMode) {
        print('HomeWidgetService: could not update the widget palette: $error');
      }
    }
  }

  static bool get _isRegisteredColorController =>
      Get.isRegistered<ColorController>();

  /// Publishes the current hymn and transport state.
  ///
  /// The player notifies on every state change, so identical snapshots are
  /// dropped instead of redrawing the widget for nothing.
  static Future<void> syncNowPlaying(AudioService audio) async {
    if (!_isSupported) return;
    await _syncDesignTokens();
    final hymn = audio.currentHymn;
    final isActive = hymn != null && audio.currentPlayingHymnId.isNotEmpty;
    // The widget shows the hymn's number on its own line - "4", not "Hymn 4" -
    // with the hymn's name underneath.
    final number = hymn?.hymnNumber.trim() ?? '';
    final isNumberedHymn = isActive && number.isNotEmpty;
    final snapshot = <String, Object>{
      'title': isActive
          ? (isNumberedHymn ? number : audio.currentDisplayTitle)
          : '',
      'subtitle': isActive
          ? (isNumberedHymn ? audio.currentDisplayTitle : audio.currentDisplaySubtitle)
          : '',
      'isPlaying': isActive && audio.isPlaying,
      'canPrevious': isActive && audio.canGoPrevious,
      'canNext': isActive && audio.canGoNext,
    };

    final signature = snapshot.values.join('|');
    if (signature == _lastNowPlaying) return;
    _lastNowPlaying = signature;

    // Kept on disk so a tap that starts a cold app can still open the player
    // on the hymn the widget was showing.
    final prefs = await SharedPreferences.getInstance();
    if (isActive && hymn.id.isNotEmpty) {
      await prefs.setString(_lastPlayingHymnKey, hymn.id);
    }

    try {
      await _channel.invokeMethod<void>('updateNowPlaying', snapshot);
    } catch (error) {
      if (kDebugMode) {
        print(
            'HomeWidgetService: could not update the now playing widget: $error');
      }
    }
  }
}
