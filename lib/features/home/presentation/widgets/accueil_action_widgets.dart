import 'package:flutter/material.dart';
import 'package:fihirana/shared/widgets/common/localization_extension.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';

class UpdateButtonWidget extends StatelessWidget {
  final bool isDownloading;
  final bool updateAvailable;
  final VoidCallback? onPressed;

  const UpdateButtonWidget({
    super.key,
    required this.isDownloading,
    required this.updateAvailable,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!updateAvailable) {
      return const SizedBox.shrink();
    }

    return AppIconButton(
      key: const ValueKey('update_button'),
      icon: Icons.system_update,
      isLoading: isDownloading,
      onPressed: onPressed,
      tooltip: context.translate((l) => l.updateAvailable),
    );
  }
}

class NowPlayingButtonWidget extends StatelessWidget {
  final String currentHymnId;
  final bool isPlaying;
  final VoidCallback onPressed;

  const NowPlayingButtonWidget({
    super.key,
    required this.currentHymnId,
    required this.isPlaying,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (currentHymnId.isEmpty) {
      return AppIconButton(
        key: const ValueKey('play_first_button'),
        icon: Icons.play_circle_outline,
        onPressed: onPressed,
        tooltip: context.translate((l) => l.playFirstHymn),
      );
    }

    return AppIconButton(
      key: const ValueKey('now_playing_button'),
      icon: isPlaying ? Icons.play_circle_filled : Icons.play_circle_outline,
      onPressed: onPressed,
      tooltip: context.translate((l) => l.nowPlaying),
    );
  }
}
