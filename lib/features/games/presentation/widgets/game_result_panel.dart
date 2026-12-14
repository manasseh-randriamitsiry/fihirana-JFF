import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/game_run.dart';

/// The end of a level: the stars won, the score, the coins, and one short word
/// about it. Three stars throw a little confetti.
class GameResultPanel extends StatelessWidget {
  const GameResultPanel({
    super.key,
    required this.score,
    required this.maxScore,
    this.coinsEarned = 0,
  });

  final int score;
  final int maxScore;
  final int coinsEarned;

  int get _stars => starsForScore(score, maxScore);

  String get _message {
    switch (_stars) {
      case 3:
        return 'Parfait ! Tu connais ce verset.';
      case 2:
        return 'Très bien ! Encore un petit effort.';
      case 1:
        return 'Bien joué. Rejoue pour gagner les trois étoiles.';
      default:
        return 'Continue, tu vas y arriver.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppScale.space24),
      decoration: BoxDecoration(
        color: s.sheet,
        borderRadius: BorderRadius.circular(AppScale.radiusSurface),
        border: Border.all(color: s.rule, width: AppScale.ruleHair),
      ),
      child: Column(
        children: <Widget>[
          if (_stars == 3) ...<Widget>[
            const SizedBox(
              height: AppScale.space64,
              child: _Confetti(),
            ),
            const SizedBox(height: AppScale.space4),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (int i = 0; i < 3; i++)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppScale.space4),
                  child: Icon(
                    i < _stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: AppScale.iconLg * 1.5,
                    color: i < _stars ? s.accent : s.rule,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppScale.space12),
          Semantics(
            liveRegion: true,
            child: Text(
              'Niveau terminé !',
              style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppScale.space4),
          Text(
            '$score points sur $maxScore',
            style: type.bodyMedium?.copyWith(color: s.muted),
            textAlign: TextAlign.center,
          ),
          if (coinsEarned > 0) ...<Widget>[
            const SizedBox(height: AppScale.space8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.light_mode_rounded,
                    size: AppScale.iconMd, color: s.accent),
                const SizedBox(width: AppScale.space4),
                Text(
                  '+${lightLabel(coinsEarned)}',
                  style: type.titleSmall
                      ?.copyWith(color: s.accent, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppScale.space8),
          Text(
            _message,
            style: type.bodySmall?.copyWith(color: s.muted, height: 1.45),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// A short burst of paper that falls once over the three stars.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return CustomPaint(
          painter: _ConfettiPainter(
            progress: _controller.value,
            colors: <Color>[
              scheme.primary,
              scheme.secondary,
              scheme.tertiary,
              scheme.error,
            ],
          ),
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  static const int _count = 26;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Paint paint = Paint();
    for (int i = 0; i < _count; i++) {
      final double seedX = ((i * 37) % 100) / 100;
      final double delay = (i % 7) / 12;
      final double local = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final double x = seedX * size.width + sin(local * pi * 3 + i) * 4;
      final double y = local * size.height;
      final double angle = local * pi * (i.isEven ? 3 : -2);
      paint.color = colors[i % colors.length].withValues(
        alpha: (1 - local) * 0.9,
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: AppScale.space8 / 2,
          height: AppScale.space8,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress || old.colors != colors;
}
