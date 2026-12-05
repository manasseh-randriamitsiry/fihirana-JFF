import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:fihirana/features/hymn/domain/entities/hymn.dart';
import 'package:fihirana/features/audio/data/services/audio_service.dart';
import 'package:fihirana/features/audio/presentation/widgets/audio_cue.dart';
import 'package:fihirana/l10n/app_localizations.dart';
import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'player_top_bar.dart';
import 'album_art_card.dart';
import 'song_info_section.dart';
import 'progress_slider.dart';
import 'player_controls.dart';
import 'playlist_bottom_sheet.dart';

class ModernAudioPlayerWidget extends StatefulWidget {
  final Hymn hymn;
  final List<Hymn>? playlist;
  final Function(Hymn)? onHymnChange;
  final bool autoPlayNext;
  final Function(bool)? onAutoPlayNextChange;
  final VoidCallback? onClose;
  final Function(Hymn)? onDownload;
  final bool Function(Hymn)? isDownloaded;
  final double? Function(Hymn)? getDownloadProgress;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  const ModernAudioPlayerWidget({
    super.key,
    required this.hymn,
    this.playlist,
    this.onHymnChange,
    this.autoPlayNext = false,
    this.onAutoPlayNextChange,
    this.onClose,
    this.onDownload,
    this.isDownloaded,
    this.getDownloadProgress,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  @override
  State<ModernAudioPlayerWidget> createState() =>
      _ModernAudioPlayerWidgetState();
}

class _ModernAudioPlayerWidgetState extends State<ModernAudioPlayerWidget> {
  final AudioService _audioService = AudioService.instance;

  bool _isPlaying = false;
  bool _isLoading = false;
  Duration? _duration;
  Duration? _position;
  bool _isDraggingSlider = false;
  double _dragValue = 0.0;
  Hymn? _currentDisplayedHymn;

  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _playlistChangeSubscription;
  StreamSubscription? _currentHymnSubscription;

  @override
  void initState() {
    super.initState();
    // This player is the window onto what the audio holds; the screen's hymn is
    // only the starting point while nothing is loaded. A recording stays with
    // the recording windows, as everywhere else in this widget.
    final loaded = _audioService.currentHymn;
    _currentDisplayedHymn =
        loaded != null && !loaded.id.startsWith('recording_')
            ? loaded
            : widget.hymn;
    _initializePlayer();
  }

  @override
  void didUpdateWidget(ModernAudioPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // No need to manage playlist index locally anymore
  }

  void _initializePlayer() {
    _updateCurrentState();

    // Listen to current hymn changes (only for regular hymns, not recordings)
    _currentHymnSubscription =
        _audioService.currentPlayingHymnIdRx.listen((hymnId) {
      if (!mounted) return;

      final newCurrentHymn = _audioService.currentHymn;
      // Only update if this is a regular hymn (not a recording) and different from current
      if (newCurrentHymn != null &&
          !newCurrentHymn.id.startsWith('recording_') &&
          newCurrentHymn.id != _currentDisplayedHymn?.id) {
        setState(() {
          _currentDisplayedHymn = newCurrentHymn;
        });
        // Notify parent of change
        widget.onHymnChange?.call(newCurrentHymn);
      }
    });

    _playerStateSubscription = _audioService.playerStateStream.listen((state) {
      if (!mounted) return;

      // Only respond to state changes for regular hymns, not recordings
      final currentHymn = _audioService.currentHymn;
      if (currentHymn != null &&
          !currentHymn.id.startsWith('recording_') &&
          currentHymn.id == _currentDisplayedHymn?.id) {
        final wasPlaying = _isPlaying;
        final isLoading = state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering;

        if (wasPlaying != state.playing || _isLoading != isLoading) {
          setState(() {
            _isPlaying = state.playing;
            _isLoading = isLoading;
          });
        }

        if (state.processingState == ProcessingState.idle &&
            !currentHymn.id.startsWith('recording_') &&
            currentHymn.id == _currentDisplayedHymn?.id) {
          setState(() {
            _isLoading = false;
            _isPlaying = false;
          });
        }
      }
    });

    _positionSubscription = _audioService.positionStream.listen((position) {
      if (!mounted || _isDraggingSlider) return;
      final currentHymn = _audioService.currentHymn;
      if (currentHymn != null && !currentHymn.id.startsWith('recording_')) {
        if (_position != position) {
          setState(() {
            _position = position;
          });
        }
      }
    });

    _durationSubscription = _audioService.durationStream.listen((duration) {
      if (!mounted) return;
      final currentHymn = _audioService.currentHymn;
      if (currentHymn != null && !currentHymn.id.startsWith('recording_')) {
        if (_duration != duration) {
          setState(() {
            _duration = duration;
          });
        }
      }
    });

    _playlistChangeSubscription =
        _audioService.playlistChangeNotifier.listen((_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  void _updateCurrentState() {
    if (!mounted) return;
    final currentHymn = _audioService.currentHymn;
    // Only update state for regular hymns, not recordings
    if (currentHymn != null &&
        !currentHymn.id.startsWith('recording_') &&
        currentHymn.id == _currentDisplayedHymn?.id) {
      setState(() {
        _isPlaying = _audioService.isPlaying;
        _isLoading = false;
        _duration = _audioService.player.duration;
        _position = _audioService.player.position;
      });
    }
  }

  Future<void> _playNext() async {
    // Use AudioService's playlist management instead of local
    try {
      await _audioService.playNext();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorPlayingNextHymn(e.toString()))),
        );
      }
    }
  }

  Future<void> _playPrevious() async {
    // Use AudioService's playlist management instead of local
    try {
      await _audioService.playPrevious();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorPlayingPreviousHymn(e.toString()))),
        );
      }
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      final currentHymn = _audioService.currentHymn;
      // Only handle play/pause for regular hymns, not recordings
      if (currentHymn != null &&
          !currentHymn.id.startsWith('recording_') &&
          currentHymn.id == _currentDisplayedHymn?.id) {
        if (_isPlaying) {
          await _audioService.pause();
        } else {
          await _audioService.resume();
        }
      } else {
        final hymn = _currentDisplayedHymn ?? widget.hymn;
        if (_audioService.currentPlayingHymnId.isNotEmpty &&
            _audioService.currentPlayingHymnId != hymn.id) {
          // Another hymn is loaded, so this tap has two possible meanings.
          await playOrCueHymn(context, hymn);
        } else {
          setState(() {
            _isLoading = true;
          });
          await _audioService.playHymn(hymn);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = false;
        });
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorPlayingAudio(e.toString()))),
        );
      }
    }
  }

  Future<void> _seekTo(double value) async {
    if (_duration != null) {
      final position =
          Duration(milliseconds: (value * _duration!.inMilliseconds).round());
      await _audioService.seekTo(position);
    }
    setState(() {
      _isDraggingSlider = false;
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playlistChangeSubscription?.cancel();
    _currentHymnSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);

    return ColoredBox(
      color: s.paper,
      child: SafeArea(
        child: Column(
          children: [
            PlayerTopBar(onClose: widget.onClose),

            const SizedBox(height: AppScale.space16),

            // The plate takes whatever the controls leave, so a short screen
            // shrinks the number instead of overflowing the page.
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppScale.gutter),
                child: HymnPlate(
                  hymnNumber: _currentDisplayedHymn?.hymnNumber ??
                      widget.hymn.hymnNumber,
                ),
              ),
            ),

            const SizedBox(height: AppScale.space40),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppScale.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SongInfoSection(
                    title: _currentDisplayedHymn?.title ?? widget.hymn.title,
                    hymnNumber: _currentDisplayedHymn?.hymnNumber ??
                        widget.hymn.hymnNumber,
                    isFavorite: widget.isFavorite,
                    onToggleFavorite: widget.onToggleFavorite,
                  ),
                  const SizedBox(height: AppScale.space24),
                  ProgressSlider(
                    duration: _duration,
                    position: _position,
                    isDragging: _isDraggingSlider,
                    dragValue: _dragValue,
                    onChanged: (value) {
                      setState(() {
                        _isDraggingSlider = true;
                        _dragValue = value;
                      });
                    },
                    onChangeEnd: _seekTo,
                  ),
                  const SizedBox(height: AppScale.space16),
                  PlayerControls(
                    isPlaying: _isPlaying,
                    isLoading: _isLoading,
                    autoPlayNext: widget.autoPlayNext,
                    onAutoPlayNextChange: widget.onAutoPlayNextChange,
                    onPlayPrevious: _playPrevious,
                    onTogglePlayPause: _togglePlayPause,
                    onPlayNext: _playNext,
                    onShowPlaylist: () => _showPlaylist(context),
                  ),
                  const SizedBox(height: AppScale.space24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlaylist(BuildContext context) {
    showAppSheet(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: appSheetAnimationStyle,
      builder: (context) {
        return PlaylistBottomSheet(
          playlist: widget.playlist,
          currentHymn: _currentDisplayedHymn,
          onHymnChange: widget.onHymnChange,
          onDownload: widget.onDownload,
          isDownloaded: widget.isDownloaded,
          getDownloadProgress: widget.getDownloadProgress,
        );
      },
    );
  }
}
