import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import 'package:fihirana/features/audio/data/services/audio_service.dart';
import 'package:fihirana/features/radio/data/services/hai_radio.dart';
import 'package:fihirana/features/radio/data/services/madagascar_radiobox_stations.dart';
import 'package:fihirana/features/radio/data/services/radio_browser_service.dart';
import 'package:fihirana/features/radio/data/services/radio_media_bridge.dart';
import 'package:fihirana/features/radio/data/services/radio_station_store.dart';
import 'package:fihirana/features/radio/data/services/radio_stream_probe.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// The radio section's state: the two listings the directory offers, the ones
/// the user saved, the name being searched, and the stream the app is tuned to.
///
/// Every station is tried before it is offered: the directory's health check
/// only says a server answered, not that it sends audio this phone can play.
class RadioController extends GetxController implements RadioPlayback {
  RadioController({
    RadioBrowserService? service,
    RadioStreamProbe? probe,
    RadioStationStore? store,
  })  : _service = service ?? RadioBrowserService(),
        _probe = probe ?? RadioStreamProbe(),
        _store = store ?? RadioStationStore();

  final RadioBrowserService _service;
  final RadioStreamProbe _probe;
  final RadioStationStore _store;

  /// Radio and hymns never share the speaker, so the radio owns its own player
  /// rather than the hymn player's queue. The media session is what keeps it
  /// playing once the screen goes off.
  final AudioPlayer _player = AudioPlayer();

  /// How many streams are tried at once: enough to finish a listing quickly,
  /// few enough that a phone on mobile data is not opening all of them.
  static const int _probeConcurrency = 6;

  /// The gospel broadcasters and the general Malagasy ones.
  final RxList<RadioStation> gospelStations = <RadioStation>[].obs;
  final RxList<RadioStation> mixedStations = <RadioStation>[].obs;

  /// The section being looked at.
  final Rx<RadioStationKind> kind = RadioStationKind.gospel.obs;

  final RxList<RadioStation> favorites = <RadioStation>[].obs;
  final RxString query = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool isVerifying = false.obs;
  final RxString errorMessage = ''.obs;

  /// True when the last listing failed and the phone had no connection, so the
  /// page can say why instead of showing a raw failure.
  final RxBool isOffline = false.obs;

  /// Set when a stream dies after it was tuned in; the screen shows it once.
  final RxString playbackError = ''.obs;

  /// True when the stream that died was a pinned station: the screen then
  /// says the station is not broadcasting, not that it could not play.
  final RxBool playbackErrorPinned = false.obs;

  final Rxn<RadioStation> currentStation = Rxn<RadioStation>();
  final RxBool isPlaying = false.obs;
  final RxBool isBuffering = false.obs;

  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<PlaybackEvent>? _playbackEventSubscription;
  Worker? _hymnWorker;

  /// Bumped whenever the listings are replaced, so tests from an older listing
  /// stop reporting into the new one.
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    RadioMediaBridge.attach(this);
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      isPlaying.value =
          state.playing && state.processingState != ProcessingState.completed;
      isBuffering.value = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      RadioMediaBridge.notify();
    });
    _playbackEventSubscription = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        unawaited(_handleStreamFailure(error));
      },
    );
    // A hymn takes the speaker back: the radio steps aside rather than play
    // under it.
    _hymnWorker = ever<String>(
      AudioService.instance.currentPlayingHymnIdRx,
      (String hymnId) {
        if (hymnId.isNotEmpty && currentStation.value != null) {
          unawaited(stop());
        }
      },
    );
    unawaited(_start());
  }

  Future<void> _start() async {
    await _restoreFavorites();
    await loadStations();
  }

  Future<void> _restoreFavorites() async {
    try {
      final List<RadioStation> saved = await _store.loadFavorites();
      if (saved.isNotEmpty) favorites.assignAll(saved);
    } catch (error) {
      if (kDebugMode) debugPrint('RadioController: favorites not read: $error');
    }
  }

  /// The list of the section being looked at.
  RxList<RadioStation> get stations =>
      kind.value == RadioStationKind.gospel ? gospelStations : mixedStations;

  /// The stations the page shows: the name filter, favorites first, then the
  /// most listened.
  List<RadioStation> get visibleStations {
    final String text = query.value.trim().toLowerCase();
    final List<RadioStation> matching = stations
        .where((RadioStation station) =>
            text.isEmpty || station.name.toLowerCase().contains(text))
        .toList();
    matching.sort((RadioStation a, RadioStation b) {
      final bool aFavorite = isFavorite(a);
      final bool bFavorite = isFavorite(b);
      if (aFavorite != bFavorite) return aFavorite ? -1 : 1;
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.clickCount.compareTo(a.clickCount);
    });
    return matching;
  }

  bool isFavorite(RadioStation station) =>
      favorites.any((RadioStation saved) => saved.id == station.id);

  void setQuery(String value) => query.value = value;

  void setKind(RadioStationKind value) => kind.value = value;

  Future<void> toggleFavorite(RadioStation station) async {
    if (isFavorite(station)) {
      favorites.removeWhere((RadioStation saved) => saved.id == station.id);
    } else {
      // Newest first, so the station the user just saved leads its group.
      favorites.insert(0, station);
    }
    await _store.saveFavorites(favorites);
  }

  Future<void> loadStations({bool refresh = false}) async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = '';
    final int generation = ++_generation;

    final List<List<RadioStation>?> loaded = await Future.wait(
      <Future<List<RadioStation>?>>[
        _loadList(_service.fetchGospelStations, RadioStationKind.gospel),
        _loadList(_service.fetchMixedStations, RadioStationKind.mixed),
      ],
    );

    if (generation != _generation) return;
    final List<RadioStation>? gospel = loaded[0];
    final List<RadioStation>? mixedLoaded = loaded[1];
    // Hai Radio is carried by the app, not the directory: it joins the
    // mixed listing even when the directory itself did not answer. The
    // Online Radio Box stations the directory lacks join it the same way,
    // de-duplicated by stream address so a station never shows twice.
    final List<RadioStation> mixed = MadagascarRadioboxStations.mergeInto(
      HaiRadio.mergeInto(mixedLoaded ?? const <RadioStation>[]),
    );
    if (gospel != null) gospelStations.assignAll(gospel);
    mixedStations.assignAll(mixed);
    isOffline.value = gospel == null && mixedLoaded == null
        ? !(await _hasConnection())
        : false;
    isLoading.value = false;

    if (gospel != null || mixedLoaded != null || mixed.isNotEmpty) {
      unawaited(_verifyStreams(generation));
    }
  }

  /// One listing, with the favorites of that section kept in even when the
  /// directory stops returning them, and the stations known to be broken left
  /// out. Returns null when the directory did not answer.
  Future<List<RadioStation>?> _loadList(
    Future<List<RadioStation>> Function() fetch,
    RadioStationKind kind,
  ) async {
    try {
      final List<RadioStation> loaded = (await fetch())
          .map((RadioStation station) => station.withKind(kind))
          .toList();
      final Map<String, RadioStation> byId = <String, RadioStation>{
        for (final RadioStation station in loaded) station.id: station,
      };
      for (final RadioStation favorite in favorites) {
        if (favorite.kind != kind) continue;
        byId.putIfAbsent(favorite.id, () => favorite);
      }

      final List<RadioStation> offered = <RadioStation>[];
      for (final RadioStation station in byId.values) {
        if (station.isPinned) {
          offered.add(station);
          continue;
        }
        if (await _store.isKnownBroken(station)) continue;
        offered.add(station);
      }
      return offered;
    } catch (error) {
      errorMessage.value = error.toString();
      return null;
    }
  }

  /// Checks the connection now, so a failed tune-in can say whether the phone
  /// simply has no internet.
  Future<bool> refreshOfflineState() async {
    isOffline.value = !(await _hasConnection());
    return isOffline.value;
  }

  /// Radio is streamed, so a phone with no connection has nothing to show.
  Future<bool> _hasConnection() async {
    try {
      final List<InternetAddress> addresses = await InternetAddress.lookup(
        'radio-browser.info',
      ).timeout(const Duration(seconds: 5));
      return addresses.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Tries every station of both sections whose stream has not been proven
  /// recently, in parallel, and takes out the ones that do not play.
  Future<void> _verifyStreams(int generation) async {
    final List<RadioStation> pending = <RadioStation>[];
    for (final RxList<RadioStation> list in <RxList<RadioStation>>[
      gospelStations,
      mixedStations,
    ]) {
      for (final RadioStation station in list) {
        if (station.isPinned) continue;
        if (!await _store.isKnownPlayable(station)) pending.add(station);
      }
    }
    if (generation != _generation) return;
    if (pending.isEmpty) return;
    isVerifying.value = true;

    final Queue<RadioStation> queue = Queue<RadioStation>()..addAll(pending);

    Future<void> worker() async {
      while (queue.isNotEmpty && generation == _generation) {
        final RadioStation station = queue.removeFirst();
        final bool playable = await _probe.isPlayable(station.streamUrl);
        if (generation != _generation) return;
        if (playable) {
          await _store.markPlayable(station);
          continue;
        }
        await _dropStation(station);
      }
    }

    try {
      await Future.wait(
        List<Future<void>>.generate(_probeConcurrency, (_) => worker()),
      );
    } finally {
      if (generation == _generation) isVerifying.value = false;
    }
  }

  /// Tunes in to [station], or pauses/resumes it when it is already the one
  /// playing. Returns false when the stream could not be opened.
  Future<bool> toggle(RadioStation station) async {
    if (currentStation.value?.id == station.id) {
      if (_player.playing) {
        await _player.pause();
      } else {
        // A pause on a live stream resumes at the live edge, so no seek.
        await _player.play();
      }
      RadioMediaBridge.notify();
      return true;
    }
    return play(station);
  }

  Future<bool> play(RadioStation station) async {
    errorMessage.value = '';
    try {
      // The hymn player holds the same speaker; stop it before tuning in.
      await AudioService.instance.stop();
      await _player.stop();
      await _player
          .setUrl(station.streamUrl)
          .timeout(const Duration(seconds: 25));
      currentStation.value = station;
      // [play] completes only when playback stops, so it is not awaited.
      unawaited(_player.play());
      unawaited(_service.countClick(station.id));
      unawaited(_store.markPlayable(station));
      RadioMediaBridge.notify();
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('RadioController: could not play ${station.name}: $error');
      }
      await _player.stop();
      currentStation.value = null;
      isPlaying.value = false;
      RadioMediaBridge.notify();
      // The directory still lists it, but it does not play here: take it out
      // and remember not to offer it again.
      await _dropStation(station);
      return false;
    }
  }

  Future<void> stop() async {
    await _player.stop();
    currentStation.value = null;
    isPlaying.value = false;
    RadioMediaBridge.notify();
  }

  void _removeStation(RadioStation station) {
    gospelStations.removeWhere((RadioStation other) => other.id == station.id);
    mixedStations.removeWhere((RadioStation other) => other.id == station.id);
  }

  /// A pinned station that cannot be played stays in its listing: it is
  /// the station's broadcast that stopped, not the listing that was wrong.
  /// Every other station is taken out and remembered as unavailable.
  Future<void> _dropStation(RadioStation station) async {
    if (station.isPinned) return;
    _removeStation(station);
    await _store.markUnavailable(station);
  }

  /// Returns false only if the station was dropped as unplayable, so the
  /// caller can tell the user. A pinned station keeps its row.
  Future<bool> _registerPlaybackFailure(RadioStation station) async {
    if (station.isPinned) {
      await _store.markUnavailable(station);
      return false;
    }
    await _dropStation(station);
    return true;
  }

  Future<void> _handleStreamFailure(Object error) async {
    final RadioStation? station = currentStation.value;
    if (station == null) return;
    if (kDebugMode) {
      debugPrint('RadioController: ${station.name} stopped: $error');
    }
    await _player.stop();
    currentStation.value = null;
    isPlaying.value = false;
    playbackError.value = error.toString();
    playbackErrorPinned.value = station.isPinned;
    RadioMediaBridge.notify();
    await _registerPlaybackFailure(station);
  }

  @override
  RadioStation? get radioStation => currentStation.value;

  @override
  bool get radioIsPlaying => isPlaying.value;

  @override
  bool get radioIsBuffering => isBuffering.value;

  @override
  Future<void> playFromSession() async {
    if (currentStation.value == null) return;
    await _player.play();
    RadioMediaBridge.notify();
  }

  @override
  Future<void> pauseFromSession() async {
    await _player.pause();
    RadioMediaBridge.notify();
  }

  @override
  Future<void> stopFromSession() => stop();

  @override
  void onClose() {
    RadioMediaBridge.detach(this);
    _hymnWorker?.dispose();
    _generation++;
    final StreamSubscription<PlayerState>? states = _playerStateSubscription;
    if (states != null) unawaited(states.cancel());
    final StreamSubscription<PlaybackEvent>? events =
        _playbackEventSubscription;
    if (events != null) unawaited(events.cancel());
    unawaited(_player.dispose());
    super.onClose();
  }
}
