import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import 'package:fihirana/features/audio/data/services/audio_service.dart';
import 'package:fihirana/features/radio/data/services/radio_browser_service.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// The radio section's state: the stations the directory offers, and the one
/// stream the app is tuned to.
class RadioController extends GetxController {
  RadioController({RadioBrowserService? service})
      : _service = service ?? RadioBrowserService();

  final RadioBrowserService _service;

  /// Radio and hymns never share the speaker, so the radio owns its own player
  /// rather than the hymn player's queue.
  final AudioPlayer _player = AudioPlayer();

  final RxList<RadioStation> stations = <RadioStation>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final Rxn<RadioStation> currentStation = Rxn<RadioStation>();
  final RxBool isPlaying = false.obs;
  final RxBool isBuffering = false.obs;

  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void onInit() {
    super.onInit();
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      isPlaying.value =
          state.playing && state.processingState != ProcessingState.completed;
      isBuffering.value =
          state.processingState == ProcessingState.loading ||
              state.processingState == ProcessingState.buffering;
    });
    unawaited(loadStations());
  }

  Future<void> loadStations({bool refresh = false}) async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final loaded = await _service.fetchGospelStations();
      stations.assignAll(loaded);
    } catch (error) {
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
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
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('RadioController: could not play ${station.name}: $error');
      }
      await _player.stop();
      currentStation.value = null;
      isPlaying.value = false;
      return false;
    }
  }

  Future<void> stop() async {
    await _player.stop();
    currentStation.value = null;
    isPlaying.value = false;
  }

  @override
  void onClose() {
    final subscription = _playerStateSubscription;
    if (subscription != null) unawaited(subscription.cancel());
    unawaited(_player.dispose());
    super.onClose();
  }
}
