import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// A verse on its printed sheet: the French reference in a pill, then the
/// Malagasy words, with a quiet book mark in the corner.
class GameVerseCard extends StatelessWidget {
  const GameVerseCard({
    super.key,
    required this.reference,
    required this.text,
    this.caption,
  });

  final String reference;
  final String text;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppGroupedSurface(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppScale.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppScale.space12,
                      vertical: AppScale.space4,
                    ),
                    decoration: BoxDecoration(
                      color: s.accentSoft,
                      borderRadius: BorderRadius.circular(AppScale.radiusPill),
                    ),
                    child: Text(
                      reference,
                      style: type.labelMedium
                          ?.copyWith(color: s.accent, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.menu_book_rounded,
                      size: AppScale.iconMd, color: s.muted),
                ],
              ),
              const SizedBox(height: AppScale.space12),
              Text(
                text,
                style: type.bodyLarge?.copyWith(height: 1.6),
              ),
              if (caption != null) ...[
                const SizedBox(height: AppScale.space8),
                Text(
                  caption!,
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A word or a letter the finger picks. It gathers under the finger like every
/// other control in the app, and it shows its state: free, picked, matched.
class GameChip extends StatelessWidget {
  const GameChip({
    super.key,
    required this.label,
    this.onTap,
    this.selected = false,
    this.correct = false,
    this.dimmed = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool correct;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final BorderRadius corner = BorderRadius.circular(AppScale.radiusControl);
    final Color fill = correct
        ? s.accentSoft
        : (selected ? s.accent : s.paper2);
    final Color ink = correct
        ? s.accent
        : (selected ? s.onAccent : s.ink);
    return Opacity(
      opacity: dimmed ? 0.35 : 1,
      child: AppPressable(
        onPressed: onTap,
        backgroundColor: fill,
        borderRadius: corner,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppScale.hitTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppScale.space12,
            vertical: AppScale.space8,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: corner,
            border: Border.all(
              color: selected || correct ? Colors.transparent : s.rule,
              width: AppScale.ruleHair,
            ),
          ),
          child: Text(
            label,
            style: type.bodyMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A square tile for one letter: the cells of an answer line up in one row.
class GameSquareChip extends StatelessWidget {
  const GameSquareChip({
    super.key,
    required this.label,
    this.onTap,
    this.dimmed = false,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool dimmed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final BorderRadius corner = BorderRadius.circular(AppScale.radiusControl);
    return Opacity(
      opacity: dimmed ? 0.35 : 1,
      child: AppPressable(
        onPressed: onTap,
        backgroundColor: highlighted ? s.accentSoft : s.paper2,
        borderRadius: corner,
        child: Container(
          width: AppScale.hitTarget,
          height: AppScale.hitTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: corner,
            border: Border.all(
              color: highlighted ? s.accent : s.rule,
              width: highlighted ? AppScale.ruleBar : AppScale.ruleHair,
            ),
          ),
          child: Text(
            label,
            style: type.titleMedium?.copyWith(
              color: highlighted ? s.accent : s.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// An empty square that waits for a letter or a word to be dropped on it.
class GameEmptySlot extends StatelessWidget {
  const GameEmptySlot({
    super.key,
    this.active = false,
    this.width = AppScale.hitTarget,
  });

  final bool active;
  final double width;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    return AnimatedContainer(
      duration: AppScale.durMicro,
      curve: AppScale.easeOut,
      width: width,
      height: AppScale.hitTarget,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? s.accentSoft : s.paper2,
        borderRadius: BorderRadius.circular(AppScale.radiusControl),
        border: Border.all(
          color: active ? s.accent : s.rule,
          width: active ? AppScale.ruleBar : AppScale.ruleHair,
        ),
      ),
      child: active
          ? Icon(Icons.add_rounded, size: AppScale.iconSm, color: s.accent)
          : null,
    );
  }
}

/// What the game says after a check. It rises into place, so the answer reads
/// as a reply and not as a jump.
class GameFeedbackBanner extends StatelessWidget {
  const GameFeedbackBanner({
    super.key,
    required this.correct,
    required this.message,
    this.detail,
  });

  final bool correct;
  final String message;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextTheme type = Theme.of(context).textTheme;
    final Color fill = correct ? s.accentSoft : scheme.errorContainer;
    final Color ink = correct ? s.accent : scheme.onErrorContainer;
    return _Rise(
      child: Container(
        padding: const EdgeInsets.all(AppScale.space16),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppScale.radiusSurface),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              correct ? Icons.check_circle_rounded : Icons.info_rounded,
              size: AppScale.iconLg,
              color: ink,
            ),
            const SizedBox(width: AppScale.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: type.titleSmall?.copyWith(color: ink),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: AppScale.space4),
                    Text(
                      detail!,
                      style:
                          type.bodyMedium?.copyWith(color: ink, height: 1.45),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The banner and the result panel both arrive the same way.
class _Rise extends StatelessWidget {
  const _Rise({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppScale.durShort,
      curve: AppScale.easeOut,
      builder: (BuildContext context, double value, Widget? content) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, AppScale.space8 * (1 - value)),
            child: content,
          ),
        );
      },
      child: child,
    );
  }
}
