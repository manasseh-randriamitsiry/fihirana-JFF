import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:fihirana/features/hymn/domain/entities/hymn.dart';
import 'package:fihirana/features/audio/data/services/audio_service.dart';
import 'package:fihirana/core/constants/app_dimensions.dart';
import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/shared/widgets/common/app_card.dart';

class FavoriteHymnCard extends StatelessWidget {
  final Hymn hymn;
  final bool hasAudio;
  final bool isPlaying;
  final bool isFavorite;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onAudioPressed;
  final VoidCallback onFavoritePressed;

  const FavoriteHymnCard({
    super.key,
    required this.hymn,
    required this.hasAudio,
    required this.isPlaying,
    required this.isFavorite,
    required this.index,
    required this.onTap,
    required this.onAudioPressed,
    required this.onFavoritePressed,
  });

  @override
  Widget build(BuildContext context) {
    final audioService = AudioService.instance;
    final colors = Theme.of(context).colorScheme;
    final backgroundColor = colors.surface;
    final primaryColor = colors.primary;
    final textColor = colors.onSurface;

    // Pastel color like hymn list item
    final pastelColor = Color.alphaBlend(
      primaryColor.withValues(alpha: 0.05),
      backgroundColor,
    );

    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppScale.space8),
      child: AppCard(
        backgroundColor: pastelColor,
        borderRadius: AppDimensions.radiusXxl,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Hymn Number Badge
            Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                hymn.hymnNumber,
                style: textTheme.titleMedium?.copyWith(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(width: AppScale.space16),

            // Title and Preview
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hymn.title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppScale.space4),
                  if (hymn.verses.isNotEmpty)
                    Text(
                      hymn.verses[0],
                      style: textTheme.bodyMedium?.copyWith(
                        color: textColor.withValues(alpha: 0.7),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),

            // Actions
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Audio button
                if (hasAudio)
                  Obx(() {
                    final isCurrentlyPlaying =
                        audioService.isHymnPlaying(hymn.id);
                    return AppIconButton(
                      onPressed: onAudioPressed,
                      icon: isCurrentlyPlaying
                          ? Icons.graphic_eq
                          : Icons.music_note_outlined,
                      foregroundColor: isCurrentlyPlaying
                          ? primaryColor
                          : textColor.withValues(alpha: 0.6),
                    );
                  }),

                // Favorite button
                AppIconButton(
                  onPressed: onFavoritePressed,
                  icon: isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  foregroundColor:
                      isFavorite ? colors.error : colors.onSurfaceVariant,
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (50 * index).ms).slideY(
        begin: 0.1,
        end: 0,
        duration: 300.ms,
        delay: (50 * index).ms,
        curve: Curves.easeOut);
  }
}
