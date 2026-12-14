import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';

/// Where the user is in the level, plus the purse and the hearts.
///
/// The first row is the level, the three round dots and the points. The second
/// row is what a game needs at hand: hearts, the perfect-round streak, the
/// coins and the hint button.
class GameRunHeader extends StatelessWidget {
  const GameRunHeader({
    super.key,
    required this.level,
    this.label,
    required this.completed,
    required this.rounds,
    required this.score,
    required this.hearts,
    required this.streak,
    required this.coins,
    required this.canUseHint,
    required this.onHint,
  });

  final int level;

  /// Replaces “Niveau N” for a review.
  final String? label;

  /// The rounds already won.
  final int completed;
  final int rounds;
  final int score;

  final int hearts;
  final int streak;
  final int coins;
  final bool canUseHint;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            _Pill(
              fill: s.paper3,
              child: Text(
                label ?? 'Niveau $level',
                style: type.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppScale.space12),
            Expanded(
              child: Semantics(
                label: 'Manche ${completed + 1} sur $rounds',
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < rounds; i++)
                      AnimatedContainer(
                        duration: AppScale.durShort,
                        curve: AppScale.easeOut,
                        width: AppScale.space16,
                        height: AppScale.space4 + AppScale.space2,
                        margin: const EdgeInsets.only(right: AppScale.space4),
                        decoration: BoxDecoration(
                          color: i < completed ? s.accent : s.rule,
                          borderRadius:
                              BorderRadius.circular(AppScale.radiusPill),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _Pill(
              fill: s.accentSoft,
              child: Text(
                '$score pts',
                style: type.labelMedium
                    ?.copyWith(color: s.accent, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppScale.space12),
        Row(
          children: <Widget>[
            Semantics(
              label: '$hearts cœurs sur $kHeartsPerLevel',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < kHeartsPerLevel; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: AppScale.space2),
                      child: Icon(
                        i < hearts
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: AppScale.iconMd,
                        color: i < hearts ? s.accent : s.rule,
                      ),
                    ),
                ],
              ),
            ),
            if (streak > 1) ...<Widget>[
              const SizedBox(width: AppScale.space8),
              _Pill(
                fill: s.paper3,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.local_fire_department_rounded,
                        size: AppScale.iconSm, color: s.accent),
                    const SizedBox(width: AppScale.space2),
                    Text('x$streak', style: type.labelMedium),
                  ],
                ),
              ),
            ],
            const Spacer(),
            Semantics(
              label: lightLabel(coins),
              excludeSemantics: true,
              child: _Pill(
                fill: s.paper3,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.light_mode_rounded,
                        size: AppScale.iconSm, color: s.accent),
                    const SizedBox(width: AppScale.space4),
                    Text('$coins', style: type.labelMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppScale.space8),
            AppButton(
              label: 'Indice · $kHintCost',
              size: AppButtonSize.small,
              tone: AppButtonTone.tinted,
              icon: Icons.lightbulb_rounded,
              onPressed: canUseHint ? onHint : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.fill, required this.child});

  final Color fill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppScale.space12,
        vertical: AppScale.space4,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppScale.radiusPill),
      ),
      child: child,
    );
  }
}

/// The coins a solved round pays, rising and fading away once.
class GameCoinBurst extends StatelessWidget {
  const GameCoinBurst({super.key, required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: AppScale.easeOut,
      builder: (BuildContext context, double value, Widget? child) {
        return Opacity(
          opacity: 1 - math.pow(value, 3).toDouble(),
          child: Transform.translate(
            offset: Offset(0, -AppScale.space24 * value),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.light_mode_rounded,
                    size: AppScale.iconMd, color: s.accent),
                const SizedBox(width: AppScale.space4),
                Text(
                  '+${lightLabel(amount)}',
                  style: type.labelLarge?.copyWith(
                    color: s.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
