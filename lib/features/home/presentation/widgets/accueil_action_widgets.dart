import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fihirana/app/theme/color_controller.dart';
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
    final colorController = Get.find<ColorController>();
    final iconColor = colorController.iconColor.value;

    if (!updateAvailable) {
      return const SizedBox.shrink();
    }

    return AppIconButton(
      key: const ValueKey('update_button'),
      icon: Icons.system_update,
      isLoading: isDownloading,
      foregroundColor: iconColor,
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
    final colorController = Get.find<ColorController>();
    final iconColor = colorController.iconColor.value;

    if (currentHymnId.isEmpty) {
      return IconButton(
        key: const ValueKey('play_first_button'),
        icon: Icon(Icons.play_circle_outline, color: iconColor),
        onPressed: () {
          HapticFeedback.lightImpact();
          onPressed();
        },
        tooltip: context.translate((l) => l.playFirstHymn),
      );
    }

    return AppIconButton(
      key: const ValueKey('now_playing_button'),
      icon: isPlaying ? Icons.play_circle_filled : Icons.play_circle_outline,
      foregroundColor: iconColor,
      onPressed: onPressed,
      tooltip: context.translate((l) => l.nowPlaying),
    );
  }
}
