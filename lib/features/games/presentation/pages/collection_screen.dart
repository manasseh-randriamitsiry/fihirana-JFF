import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/features/games/presentation/widgets/verse_share_sheet.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// Every verse the user has learned, with how well it is known.
class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GamesController controller = Get.find<GamesController>();
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPageScaffold(
      title: 'Collection',
      body: Obx(() {
        controller.learnedCount;
        final List<GameVerse> verses = controller.learnedVerses;
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppScale.gutter, AppScale.space16,
              AppScale.gutter, AppScale.space24),
          children: <Widget>[
            Text(
              verses.isEmpty
                  ? 'Ta collection est vide. Termine un niveau pour ranger ses versets ici.'
                  : verses.length == 1
                      ? '1 verset appris. Les points montrent la mémoire : plus il y en a, plus le verset revient tard.'
                      : '${verses.length} versets appris. Les points montrent la mémoire : plus il y en a, plus le verset revient tard.',
              style: type.bodyMedium?.copyWith(color: s.muted),
            ),
            const SizedBox(height: AppScale.space24),
            for (final GameVerse verse in verses) ...<Widget>[
              _VerseRow(
                verse: verse,
                box: controller.memoryFor(verse.reference)?.box ?? 0,
              ),
              const SizedBox(height: AppScale.buttonGap),
            ],
            if (verses.isEmpty) ...<Widget>[
              Icon(Icons.collections_bookmark_rounded,
                  size: AppScale.space40, color: s.rule),
            ],
          ],
        );
      }),
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({required this.verse, required this.box});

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
              Semantics(
                label: 'Mémoire : ${box + 1} sur 6',
                excludeSemantics: true,
                child: Row(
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
              ),
              IconButton(
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: 'Partager le verset',
                onPressed: () => showVerseShareSheet(context, verse),
              ),
            ],
          ),
          const SizedBox(height: AppScale.space4),
          Text(
            verse.text,
            style: type.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
