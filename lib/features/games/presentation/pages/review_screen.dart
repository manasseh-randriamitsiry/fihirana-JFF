import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/data/lesson_rounds.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/features/games/presentation/pages/lesson_screen.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// The verses that are due. A short mixed lesson brings them back, and each
/// one moves to a later box when it is done.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final GamesController _controller;
  late final List<GameVerse> _verses;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<GamesController>();
    _verses = _controller.dueReviewVerses(limit: 5);
  }

  Future<void> _start() async {
    await Get.to<void>(
      () => LessonScreen(
        level: _controller.unlockedLevel,
        rounds: buildReviewLesson(_verses, Random()),
        review: true,
      ),
    );
    if (!mounted) return;
    _controller.refreshDue();
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPageScaffold(
      title: 'Révision',
      body: _verses.isEmpty
          ? ListView(
              padding: const EdgeInsets.fromLTRB(AppScale.gutter,
                  AppScale.space24, AppScale.gutter, AppScale.space24),
              children: <Widget>[
                Icon(Icons.task_alt_rounded,
                    size: AppScale.space40, color: s.accent),
                const SizedBox(height: AppScale.space12),
                Text(
                  'Rien à réviser pour le moment.',
                  style: type.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppScale.space4),
                Text(
                  'Les versets appris reviennent ici au bon moment, pas tous le même jour.',
                  style: type.bodyMedium?.copyWith(color: s.muted),
                ),
                const SizedBox(height: AppScale.space24),
                AppButton(
                  label: 'Retour au parcours',
                  tone: AppButtonTone.outlined,
                  expanded: true,
                  onPressed: () => Get.back<void>(),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppScale.gutter,
                  AppScale.space16, AppScale.gutter, AppScale.space24),
              children: <Widget>[
                Text(
                  '${_verses.length} verset${_verses.length > 1 ? 's' : ''} à revoir. Une bonne réponse fait avancer chaque verset dans ta mémoire.',
                  style: type.bodyMedium?.copyWith(color: s.muted),
                ),
                const SizedBox(height: AppScale.space24),
                for (final GameVerse verse in _verses) ...<Widget>[
                  _ReviewRow(verse: verse, box: _controller.memoryFor(verse.reference)?.box ?? 0),
                  const SizedBox(height: AppScale.buttonGap),
                ],
                const SizedBox(height: AppScale.space12),
                AppButton(
                  label: 'Commencer la révision',
                  icon: Icons.refresh_rounded,
                  expanded: true,
                  onPressed: _start,
                ),
                const SizedBox(height: AppScale.buttonGap),
                AppButton(
                  label: 'Plus tard',
                  tone: AppButtonTone.outlined,
                  expanded: true,
                  onPressed: () => Get.back<void>(),
                ),
              ],
            ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.verse, required this.box});

  final GameVerse verse;
  final int box;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  verse.reference,
                  style: type.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Row(
                children: <Widget>[
                  for (int i = 0; i < 6; i++)
                    Container(
                      width: AppScale.space4,
                      height: AppScale.space4,
                      margin:
                          const EdgeInsets.only(left: AppScale.space2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= box ? s.accent : s.rule,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppScale.space4),
          Text(
            verse.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: type.bodySmall?.copyWith(color: s.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
