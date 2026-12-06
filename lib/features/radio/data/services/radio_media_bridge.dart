import 'dart:async';

import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// What the shared media session needs from the radio: the station the phone is
/// tuned to, and the three controls a live stream has.
abstract class RadioPlayback {
  RadioStation? get radioStation;
  bool get radioIsPlaying;
  bool get radioIsBuffering;

  Future<void> playFromSession();
  Future<void> pauseFromSession();
  Future<void> stopFromSession();
}

/// Connects the radio to the one media session Android owns.
///
/// The app already publishes hymn playback to that session; the radio needs the
/// same session to keep playing with the screen off and to show its station in
/// the notification. Whoever is playing announces itself here, and the handler
/// publishes that source.
class RadioMediaBridge {
  RadioMediaBridge._();

  static final StreamController<RadioPlayback?> _changes =
      StreamController<RadioPlayback?>.broadcast();

  /// Fires when the tuned station or its playing state changes.
  static Stream<RadioPlayback?> get changes => _changes.stream;

  static RadioPlayback? _active;

  static RadioPlayback? get active => _active;

  static void attach(RadioPlayback playback) {
    _active = playback;
    _changes.add(playback);
  }

  static void detach(RadioPlayback playback) {
    if (!identical(_active, playback)) return;
    _active = null;
    _changes.add(null);
  }

  /// Re-publishes the radio after a state change, so the notification follows.
  static void notify() {
    _changes.add(_active);
  }
}
