import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/daily_challenge.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/data/lesson_rounds.dart';
import 'package:fihirana/features/games/domain/boss_level.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/saved_run.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/features/games/presentation/pages/collection_screen.dart';
import 'package:fihirana/features/games/presentation/pages/lesson_screen.dart';
import 'package:fihirana/features/games/presentation/pages/missions_screen.dart';
import 'package:fihirana/features/games/presentation/pages/review_screen.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// One path of levels, from the shortest verses to the longest. Every level
/// mixes the games, so the user does not pick a game. The labels are French by
/// request; only the verses are Malagasy.
class GamesHomeScreen extends StatefulWidget {
  const GamesHomeScreen({super.key});

  @override
  State<GamesHomeScreen> createState() => _GamesHomeScreenState();
}

class _GamesHomeScreenState extends State<GamesHomeScreen> {
  @override
  void initState() {
    super.initState();
    // The games section owns the saved progress of the path.
    if (!Get.isRegistered<GamesController>()) {
      Get.put<GamesController>(GamesController(), permanent: true);
    }
    Get.find<GamesController>().refreshDue();
  }

  /// Open a screen, then refresh the review badge: a lesson changes the boxes.
  Future<void> _open(Widget page) async {
    await Get.to<void>(() => page);
    if (!mounted) return;
    Get.find<GamesController>().refreshDue();
  }

  @override
  Widget build(BuildContext context) {
    final GamesController controller = Get.find<GamesController>();
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPageScaffold(
      title: 'Parcours biblique',
      body: Obx(() {
        final int unlocked = controller.unlockedLevel;
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppScale.gutter, AppScale.space16,
              AppScale.gutter, AppScale.space24),
          children: <Widget>[
            Text(
              'Un seul parcours. Chaque niveau mélange les jeux : ordre des mots, mot manquant, quel verset, lettres mélangées et paires. Gagne des lumières et dépense-les pour des indices.',
              style: type.bodyMedium?.copyWith(color: s.muted),
            ),
            const SizedBox(height: AppScale.space16),
            AppGroupedSurface(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(AppScale.space16),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: AppScale.tile,
                            height: AppScale.tile,
                            decoration: BoxDecoration(
                              color: s.accentSoft,
                              borderRadius: BorderRadius.circular(
                                  AppScale.radiusControl),
                            ),
                            child: Icon(Icons.route_rounded,
                                color: s.accent, size: AppScale.iconLg),
                          ),
                          const SizedBox(width: AppScale.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Niveau $unlocked sur $kGameLevels',
                                  style: type.titleSmall,
                                ),
                                const SizedBox(height: AppScale.space2),
                                Text(
                                  '${controller.totalStars} étoiles sur ${kGameLevels * 3}',
                                  style: type.bodySmall
                                      ?.copyWith(color: s.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppScale.space8),
                          AppIconButton(
                            icon: Icons.redeem_rounded,
                            tooltip: 'Cadeau du jour',
                            filled: controller.giftAvailable,
                            onPressed: controller.giftAvailable
                                ? () => _openGift(context, controller)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppScale.space12),
                      Row(
                        children: <Widget>[
                          _StatPill(
                            icon: Icons.light_mode_rounded,
                            label: lightLabel(controller.coins),
                          ),
                          const SizedBox(width: AppScale.space8),
                          _StatPill(
                            icon: Icons.local_fire_department_rounded,
                            label: '${controller.dayStreak} j',
                          ),
                          const Spacer(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppScale.space12),
            _DailyGoalCard(controller: controller),
            if (controller.ghostScore > 0) ...<Widget>[
              const SizedBox(height: AppScale.space12),
              _GhostCard(
                score: controller.ghostScore,
                weekBest: controller.weekBestScore,
              ),
            ],
            const SizedBox(height: AppScale.space24),
            _PathLink(
              icon: Icons.today_rounded,
              title: 'Défi du jour',
              subtitle: controller.challengeDone
                  ? '${dailyChallengeVerse().reference} · déjà fait'
                  : '${dailyChallengeVerse().reference} · +${lightLabel(kDailyChallengeCoins)}',
              enabled: true,
              onTap: () => _open(LessonScreen(
                level: unlocked,
                rounds: buildChallengeLesson(dailyChallengeVerse()),
                challenge: true,
              )),
            ),
            const SizedBox(height: AppScale.buttonGap),
            _PathLink(
              icon: Icons.refresh_rounded,
              title: 'Révision',
              subtitle: controller.dueCount == 0
                  ? 'Aucun verset à revoir'
                  : '${controller.dueCount} verset${controller.dueCount > 1 ? 's' : ''} à revoir',
              enabled: controller.dueCount > 0,
              onTap: () => _open(const ReviewScreen()),
            ),
            const SizedBox(height: AppScale.buttonGap),
            _PathLink(
              icon: Icons.collections_bookmark_rounded,
              title: 'Collection',
              subtitle: controller.learnedCount == 0
                  ? 'Aucun verset appris'
                  : '${controller.learnedCount} verset${controller.learnedCount > 1 ? 's' : ''} appris',
              enabled: controller.learnedCount > 0,
              onTap: () => _open(const CollectionScreen()),
            ),
            const SizedBox(height: AppScale.buttonGap),
            _PathLink(
              icon: Icons.emoji_events_rounded,
              title: 'Missions',
              subtitle: controller.claimableCount == 0
                  ? 'Objectifs de la semaine et succès'
                  : '${controller.claimableCount} récompense${controller.claimableCount > 1 ? 's' : ''} à récupérer',
              enabled: true,
              onTap: () => _open(const MissionsScreen()),
            ),
            const SizedBox(height: AppScale.buttonGap),
            _PathLink(
              icon: Icons.ac_unit_rounded,
              title: 'Protéger ma série',
              subtitle: controller.freezes >= kMaxStreakFreezes
                  ? '${controller.freezes} gel${controller.freezes > 1 ? 's' : ''} · maximum atteint'
                  : '${controller.freezes} gel${controller.freezes > 1 ? 's' : ''} · ${lightLabel(kStreakFreezeCost)}',
              enabled: true,
              onTap: () => _openFreeze(context, controller),
            ),
            if (controller.savedRun != null) ...<Widget>[
              const SizedBox(height: AppScale.buttonGap),
              _ResumeLink(
                run: controller.savedRun!,
                onTap: () => _open(
                  LessonScreen(level: controller.savedRun!.level),
                ),
              ),
            ],
            const SizedBox(height: AppScale.space24),
            _Path(
              unlocked: unlocked,
              starsFor: controller.starsFor,
              onOpen: (int level) => _open(LessonScreen(level: level)),
            ),
            const SizedBox(height: AppScale.space24),
          ],
        );
      }),
    );
  }

  void _openGift(BuildContext context, GamesController controller) {
    showAppSheet<void>(
      context: context,
      builder: (BuildContext context) => _GiftSheet(controller: controller),
    );
  }

  void _openFreeze(BuildContext context, GamesController controller) {
    showAppSheet<void>(
      context: context,
      builder: (BuildContext context) => _FreezeSheet(controller: controller),
    );
  }
}

/// The daily goal: a few rounds, a small reward.
class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.controller});

  final GamesController controller;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final int done = controller.todayRounds.clamp(0, kDailyGoalRounds);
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
              Icon(Icons.flag_rounded, size: AppScale.iconMd, color: s.accent),
              const SizedBox(width: AppScale.space8),
              Expanded(
                child: Text('Objectif du jour', style: type.titleSmall),
              ),
              Text('$done / $kDailyGoalRounds',
                  style: type.labelMedium?.copyWith(color: s.muted)),
            ],
          ),
          const SizedBox(height: AppScale.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppScale.radiusPill),
            child: LinearProgressIndicator(
              value: done / kDailyGoalRounds,
              minHeight: AppScale.space4 + AppScale.space2,
              backgroundColor: s.rule,
              valueColor: AlwaysStoppedAnimation<Color>(s.accent),
            ),
          ),
          const SizedBox(height: AppScale.space8),
          Text(
            controller.dailyGoalDone
                ? '+${lightLabel(kDailyGoalCoins)} reçues aujourd’hui. Reviens demain.'
                : 'Termine $kDailyGoalRounds manches pour ${lightLabel(kDailyGoalCoins)}.',
            style: type.bodySmall?.copyWith(color: s.muted),
          ),
        ],
      ),
    );
  }
}

/// The ghost: your best level score of last week, to beat this week.
class _GhostCard extends StatelessWidget {
  const _GhostCard({required this.score, required this.weekBest});

  final int score;
  final int weekBest;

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
          Icon(Icons.sports_esports_rounded,
              size: AppScale.iconMd, color: s.accent),
          const SizedBox(width: AppScale.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Fantôme de la semaine', style: type.titleSmall),
                const SizedBox(height: AppScale.space2),
                Text(
                  weekBest > score
                      ? 'Tu as déjà battu ton fantôme : $weekBest points.'
                      : 'Bats ton record de la semaine dernière : $score points.',
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The freeze pouch: one gel keeps the streak through a missed day.
class _FreezeSheet extends StatefulWidget {
  const _FreezeSheet({required this.controller});

  final GamesController controller;

  @override
  State<_FreezeSheet> createState() => _FreezeSheetState();
}

class _FreezeSheetState extends State<_FreezeSheet> {
  bool _bought = false;

  Future<void> _buy() async {
    final bool paid = await widget.controller.buyStreakFreeze();
    if (!mounted) return;
    setState(() => _bought = paid);
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final bool full =
        widget.controller.freezes >= kMaxStreakFreezes;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppScale.gutter,
        AppScale.space24,
        AppScale.gutter,
        AppScale.space24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: AppScale.space64,
            height: AppScale.space64,
            decoration: BoxDecoration(
              color: s.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.ac_unit_rounded,
                size: AppScale.iconLg * 1.5, color: s.accent),
          ),
          const SizedBox(height: AppScale.space16),
          Text(
            'Protéger ma série',
            style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppScale.space8),
          Text(
            _bought
                ? 'Gel acheté. Il gardera ta série si tu manques un jour.'
                : 'Un gel garde ta série quand tu manques un jour. Tu en as ${widget.controller.freezes} sur $kMaxStreakFreezes.',
            style: type.bodyMedium?.copyWith(color: s.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: full
                ? 'Poche pleine'
                : 'Acheter un gel · ${lightLabel(kStreakFreezeCost)}',
            icon: full ? null : Icons.ac_unit_rounded,
            expanded: true,
            onPressed: full || _bought ? null : _buy,
          ),
          const SizedBox(height: AppScale.buttonGap),
          AppButton(
            label: 'Fermer',
            tone: AppButtonTone.outlined,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: AppScale.space8),
        ],
      ),
    );
  }
}

/// A card that opens a screen next to the path.
class _PathLink extends StatelessWidget {
  const _PathLink({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppTapCard(
      onTap: enabled ? onTap : null,
      child: Row(
        children: <Widget>[
          Container(
            width: AppScale.tile,
            height: AppScale.tile,
            decoration: BoxDecoration(
              color: enabled ? s.accentSoft : s.paper3,
              borderRadius: BorderRadius.circular(AppScale.radiusControl),
            ),
            child: Icon(
              icon,
              color: enabled ? s.accent : s.muted,
              size: AppScale.iconLg,
            ),
          ),
          const SizedBox(width: AppScale.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: type.titleSmall),
                const SizedBox(height: AppScale.space2),
                Text(
                  subtitle,
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppScale.space8),
          Icon(
            enabled ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
            color: s.muted,
          ),
        ],
      ),
    );
  }
}

/// A level left in the middle, one tap away from where it stopped.
class _ResumeLink extends StatelessWidget {
  const _ResumeLink({required this.run, required this.onTap});

  final SavedRun run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppTapCard(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: AppScale.tile,
            height: AppScale.tile,
            decoration: BoxDecoration(
              color: s.accentSoft,
              borderRadius: BorderRadius.circular(AppScale.radiusControl),
            ),
            child: Icon(Icons.play_arrow_rounded,
                color: s.accent, size: AppScale.iconLg),
          ),
          const SizedBox(width: AppScale.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Reprendre le niveau ${run.level}',
                  style: type.titleSmall,
                ),
                const SizedBox(height: AppScale.space2),
                Text(
                  'Manche ${run.index + 1} sur ${run.rounds.length} · ${run.hearts} cœur${run.hearts > 1 ? 's' : ''}',
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppScale.space8),
          Icon(Icons.chevron_right_rounded, color: s.muted),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppScale.space8,
        vertical: AppScale.space4,
      ),
      decoration: BoxDecoration(
        color: s.paper2,
        borderRadius: BorderRadius.circular(AppScale.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: AppScale.iconSm, color: s.accent),
          const SizedBox(width: AppScale.space4),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// The gift of the day: one claim, then it closes.
class _GiftSheet extends StatefulWidget {
  const _GiftSheet({required this.controller});

  final GamesController controller;

  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  int? _won;

  Future<void> _claim() async {
    final int won = await widget.controller.claimDailyGift();
    if (!mounted) return;
    setState(() => _won = won);
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final bool claimed = _won != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppScale.gutter,
        AppScale.space24,
        AppScale.gutter,
        AppScale.space24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: AppScale.space64,
            height: AppScale.space64,
            decoration: BoxDecoration(
              color: s.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.redeem_rounded,
                size: AppScale.iconLg * 1.5, color: s.accent),
          ),
          const SizedBox(height: AppScale.space16),
          Text(
            claimed ? 'Cadeau reçu !' : 'Cadeau du jour',
            style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppScale.space8),
          Text(
            claimed
                ? '+${lightLabel(_won!)} pour ton parcours.'
                : 'Reviens chaque jour pour ${lightLabel(kDailyGiftCoins)} gratuites.',
            style: type.bodyMedium?.copyWith(color: s.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: claimed ? 'Fermer' : 'Récupérer ${lightLabel(kDailyGiftCoins)}',
            icon: claimed ? null : Icons.redeem_rounded,
            expanded: true,
            onPressed:
                claimed ? () => Navigator.of(context).pop() : _claim,
          ),
          const SizedBox(height: AppScale.space8),
        ],
      ),
    );
  }
}

/// The winding path of levels. A passed level is pale, the current one is
/// filled, and the rest wait behind a lock.
class _Path extends StatelessWidget {
  const _Path({
    required this.unlocked,
    required this.starsFor,
    required this.onOpen,
  });

  final int unlocked;
  final int Function(int level) starsFor;
  final ValueChanged<int> onOpen;

  /// How far a node sits from the middle line: the path sways left and right.
  static const List<double> _sway = <double>[0, 0.6, 0, -0.6];

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        const double row = AppScale.space96;
        const double node = AppScale.space64;
        final double spread = (width - node) / 2 - AppScale.gutter;
        double centerX(int index) =>
            width / 2 + _sway[index % _sway.length] * spread;
        final List<Offset> centers = <Offset>[
          for (int i = 0; i < kGameLevels; i++)
            Offset(centerX(i), i * row + node / 2),
        ];
        return SizedBox(
          height: kGameLevels * row,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter(
                    centers: centers,
                    reached: unlocked,
                    rule: s.rule,
                    accent: s.accent,
                  ),
                ),
              ),
              for (int level = 1; level <= kGameLevels; level++)
                Positioned(
                  left: centerX(level - 1) - node / 2,
                  top: (level - 1) * row,
                  width: node,
                  child: _LevelNode(
                    level: level,
                    locked: level > unlocked,
                    current: level == unlocked,
                    stars: starsFor(level),
                    onTap:
                        level > unlocked ? null : () => onOpen(level),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.centers,
    required this.reached,
    required this.rule,
    required this.accent,
  });

  final List<Offset> centers;

  /// Levels before this one are passed, so their part of the path is lit.
  final int reached;
  final Color rule;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < centers.length - 1; i++) {
      final Paint paint = Paint()
        ..color = i < reached - 1 ? accent : rule
        ..strokeWidth = AppScale.ruleBar
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(centers[i], centers[i + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) =>
      old.centers != centers || old.reached != reached || old.rule != rule;
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.level,
    required this.locked,
    required this.current,
    required this.stars,
    required this.onTap,
  });

  final int level;
  final bool locked;
  final bool current;
  final int stars;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final Color fill = locked
        ? s.paper3
        : (current ? s.accent : s.accentSoft);
    final Color ink = locked
        ? s.muted
        : (current ? s.onAccent : s.accent);
    return Column(
      children: <Widget>[
        Semantics(
          button: true,
          enabled: !locked,
          label: locked
              ? '${isBossLevel(level) ? 'Niveau défi' : 'Niveau'} $level verrouillé'
              : '${isBossLevel(level) ? 'Niveau défi' : 'Niveau'} $level',
          child: AppPressable(
            onPressed: onTap,
            borderRadius: BorderRadius.circular(AppScale.radiusPill),
            child: AnimatedContainer(
              duration: AppScale.durShort,
              curve: AppScale.easeOut,
              width: AppScale.space64,
              height: AppScale.space64,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(
                  color: current ? s.accentSoft : s.rule,
                  width: current ? AppScale.space4 : AppScale.ruleHair,
                ),
              ),
              child: Center(
                child: locked
                    ? Icon(Icons.lock_outline_rounded,
                        color: s.muted, size: AppScale.iconLg)
                    : isBossLevel(level)
                        ? Icon(Icons.workspace_premium_rounded,
                            color: ink, size: AppScale.iconLg)
                        : Text(
                            '$level',
                            style: type.titleMedium?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppScale.space4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < 3; i++)
              Icon(
                i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                size: AppScale.space12,
                color: i < stars ? s.accent : s.rule,
              ),
          ],
        ),
      ],
    );
  }
}
