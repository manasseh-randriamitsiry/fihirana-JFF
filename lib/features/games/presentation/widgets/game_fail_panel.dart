import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';

/// The end of a failed level: the hearts are gone.
class GameFailPanel extends StatelessWidget {
  const GameFailPanel({
    super.key,
    required this.canRefill,
    required this.onRefill,
    required this.onRetry,
    required this.onExit,
  });

  final bool canRefill;
  final VoidCallback onRefill;
  final VoidCallback onRetry;
  final VoidCallback onExit;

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
          Icon(Icons.heart_broken_rounded,
              size: AppScale.space40, color: s.muted),
          const SizedBox(height: AppScale.space12),
          Text(
            'Plus de cœurs',
            style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppScale.space4),
          Text(
            'Tu as fait $kHeartsPerLevel erreurs. Réessaie le niveau depuis le début.',
            style: type.bodySmall?.copyWith(color: s.muted, height: 1.45),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppScale.space24),
          if (canRefill) ...<Widget>[
            AppButton(
              label: 'Continuer · ${lightLabel(kRefillCost)}',
              icon: Icons.favorite_rounded,
              expanded: true,
              onPressed: onRefill,
            ),
            const SizedBox(height: AppScale.buttonGap),
          ],
          AppButton(
            label: 'Réessayer',
            tone: AppButtonTone.tinted,
            expanded: true,
            onPressed: onRetry,
          ),
          const SizedBox(height: AppScale.buttonGap),
          AppButton(
            label: 'Retour au parcours',
            tone: AppButtonTone.outlined,
            expanded: true,
            onPressed: onExit,
          ),
        ],
      ),
    );
  }
}
