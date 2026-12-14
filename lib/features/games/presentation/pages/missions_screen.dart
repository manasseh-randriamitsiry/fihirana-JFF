import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/missions.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// The weekly missions, the lasting achievements and the play data.
class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GamesController controller = Get.find<GamesController>();
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPageScaffold(
      title: 'Missions',
      body: Obx(() {
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppScale.gutter, AppScale.space16,
              AppScale.gutter, AppScale.space24),
          children: <Widget>[
            Text(
              'Les missions recommencent chaque lundi. Les succès restent pour toujours. Chaque récompense se prend une seule fois.',
              style: type.bodyMedium?.copyWith(color: s.muted),
            ),
            const SizedBox(height: AppScale.space24),
            Text('Cette semaine', style: type.titleSmall),
            const SizedBox(height: AppScale.space12),
            for (final WeeklyMission mission in kWeeklyMissions) ...<Widget>[
              _GoalCard(
                icon: Icons.flag_rounded,
                title: mission.title,
                progress: controller.weeklyProgress(mission.kind),
                goal: mission.goal,
                reward: mission.reward,
                claimed: controller.missionClaimed(mission.id),
                onClaim: () => controller.claimWeeklyMission(mission),
              ),
              const SizedBox(height: AppScale.buttonGap),
            ],
            const SizedBox(height: AppScale.space12),
            Text('Succès', style: type.titleSmall),
            const SizedBox(height: AppScale.space12),
            for (final Achievement achievement in kAchievements) ...<Widget>[
              _GoalCard(
                icon: Icons.military_tech_rounded,
                title: achievement.title,
                subtitle: achievement.description,
                progress: controller.achievementProgress(achievement.kind),
                goal: achievement.goal,
                reward: achievement.reward,
                claimed: controller.achievementClaimed(achievement.id),
                onClaim: () => controller.claimAchievement(achievement),
              ),
              const SizedBox(height: AppScale.buttonGap),
            ],
            const SizedBox(height: AppScale.space12),
            Text('Tes statistiques', style: type.titleSmall),
            const SizedBox(height: AppScale.space12),
            Container(
              padding: const EdgeInsets.all(AppScale.space16),
              decoration: BoxDecoration(
                color: s.paper2,
                borderRadius: BorderRadius.circular(AppScale.radiusRow),
                border: Border.all(color: s.rule, width: AppScale.ruleHair),
              ),
              child: Column(
                children: <Widget>[
                  _StatRow(label: 'Manches jouées', value: controller.roundsPlayed),
                  _StatRow(label: 'Niveaux terminés', value: controller.lessonsDone),
                  _StatRow(label: 'Niveaux parfaits', value: controller.perfectLessons),
                  _StatRow(label: 'Niveaux défi gagnés', value: controller.bossWins),
                  _StatRow(label: 'Indices achetés', value: controller.hintsUsed),
                  _StatRow(label: 'Erreurs', value: controller.misses),
                  _StatRow(label: 'Versets appris', value: controller.learnedCount),
                ],
              ),
            ),
            const SizedBox(height: AppScale.space24),
            Text('Niveaux à revoir', style: type.titleSmall),
            const SizedBox(height: AppScale.space8),
            Text(
              controller.hardLevels.isEmpty
                  ? 'Aucun niveau trop dur pour le moment. Le jeu surveille les erreurs de chaque niveau.'
                  : 'Ces niveaux ont plus de 30 % d’erreurs. Le jeu réduit déjà leurs choix pour t’aider.',
              style: type.bodySmall?.copyWith(color: s.muted),
            ),
            const SizedBox(height: AppScale.space12),
            for (final int level in controller.hardLevels.take(4)) ...<Widget>[
              _HardLevelRow(
                level: level,
                rate: controller.missRateForLevel(level),
                rounds: controller.roundsForLevel(level),
              ),
              const SizedBox(height: AppScale.buttonGap),
            ],
          ],
        );
      }),
    );
  }
}

/// One level where the user often misses, with the number of tries.
class _HardLevelRow extends StatelessWidget {
  const _HardLevelRow({
    required this.level,
    required this.rate,
    required this.rounds,
  });

  final int level;
  final double rate;
  final int rounds;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppScale.space16),
      decoration: BoxDecoration(
        color: s.paper2,
        borderRadius: BorderRadius.circular(AppScale.radiusRow),
        border: Border.all(color: s.rule, width: AppScale.ruleHair),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.trending_up_rounded,
              size: AppScale.iconMd, color: s.accent),
          const SizedBox(width: AppScale.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Niveau $level', style: type.titleSmall),
                Text(
                  '$rounds manche${rounds > 1 ? 's' : ''} jouée${rounds > 1 ? 's' : ''}',
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ),
          ),
          Text(
            '${(rate * 100).round()} % d’erreurs',
            style: type.labelMedium?.copyWith(color: s.muted),
          ),
        ],
      ),
    );
  }
}

/// One mission or success: its bar, its reward and its button.
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.progress,
    required this.goal,
    required this.reward,
    required this.claimed,
    required this.onClaim,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final int progress;
  final int goal;
  final int reward;
  final bool claimed;
  final Future<bool> Function() onClaim;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final double value =
        goal <= 0 ? 1 : (progress / goal).clamp(0.0, 1.0).toDouble();
    final bool done = progress >= goal;
    return Container(
      padding: const EdgeInsets.all(AppScale.space16),
      decoration: BoxDecoration(
        color: s.paper2,
        borderRadius: BorderRadius.circular(AppScale.radiusRow),
        border: Border.all(color: s.rule, width: AppScale.ruleHair),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: AppScale.iconMd, color: s.accent),
              const SizedBox(width: AppScale.space8),
              Expanded(
                child: Text(
                  title,
                  style: type.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '$progress / $goal',
                style: type.labelMedium?.copyWith(color: s.muted),
              ),
            ],
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: AppScale.space4),
            Text(
              subtitle!,
              style: type.bodySmall?.copyWith(color: s.muted),
            ),
          ],
          const SizedBox(height: AppScale.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppScale.radiusPill),
            child: LinearProgressIndicator(
              value: value,
              minHeight: AppScale.space4 + AppScale.space2,
              backgroundColor: s.rule,
              valueColor: AlwaysStoppedAnimation<Color>(s.accent),
            ),
          ),
          const SizedBox(height: AppScale.space12),
          Row(
            children: <Widget>[
              Icon(Icons.light_mode_rounded,
                  size: AppScale.iconSm, color: s.accent),
              const SizedBox(width: AppScale.space4),
              Text('+${lightLabel(reward)}', style: type.labelMedium),
              const Spacer(),
              if (claimed)
                Text(
                  'Reçu',
                  style: type.labelMedium?.copyWith(color: s.muted),
                )
              else if (done)
                AppButton(
                  label: 'Récupérer',
                  size: AppButtonSize.small,
                  onPressed: () {
                    onClaim();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppScale.space4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: type.bodyMedium?.copyWith(color: s.muted),
            ),
          ),
          Text('$value', style: type.labelLarge),
        ],
      ),
    );
  }
}
