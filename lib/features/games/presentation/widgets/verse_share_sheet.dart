import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';

/// Show a verse as a small card. The user copies it and sends it where they
/// want; no account and no network are needed.
Future<void> showVerseShareSheet(BuildContext context, GameVerse verse) {
  return showAppSheet<void>(
    context: context,
    builder: (BuildContext context) => _VerseShareSheet(verse: verse),
  );
}

class _VerseShareSheet extends StatelessWidget {
  const _VerseShareSheet({required this.verse});

  final GameVerse verse;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: '${verse.text}\n${verse.reference}'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verset copié.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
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
          Text(
            'Partager le verset',
            style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppScale.space16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppScale.space24),
            decoration: BoxDecoration(
              color: s.paper2,
              borderRadius: BorderRadius.circular(AppScale.radiusSurface),
              border: Border.all(color: s.rule, width: AppScale.ruleHair),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  verse.text,
                  style: type.titleMedium?.copyWith(height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppScale.space12),
                Text(
                  verse.reference,
                  style: type.titleSmall
                      ?.copyWith(color: s.accent, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppScale.space4),
                Text(
                  'Fihirana JFF · Baiboly 1865',
                  style: type.bodySmall?.copyWith(color: s.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: 'Copier le verset',
            icon: Icons.copy_rounded,
            expanded: true,
            onPressed: () => _copy(context),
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
