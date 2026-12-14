import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: a verse is shown without its reference, and the user finds the
/// reference among four choices. A hard level asks for three instead.
class FindReferenceRound extends StatefulWidget {
  const FindReferenceRound({
    super.key,
    required this.verse,
    required this.pool,
    this.choices = 4,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  final GameVerse verse;

  /// Other verses of the level, used for the wrong references.
  final List<GameVerse> pool;

  /// How many choices the user sees, the answer included.
  final int choices;

  /// Removes one wrong reference.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<FindReferenceRound> createState() => _FindReferenceRoundState();
}

class _FindReferenceRoundState extends State<FindReferenceRound> {
  final Random _random = Random();
  late final List<String> _options;
  bool _correct = false;
  bool _wrong = false;
  final Set<String> _tried = <String>{};
  final Set<String> _hinted = <String>{};

  @override
  void initState() {
    super.initState();
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    final List<String> others = widget.pool
        .map((GameVerse verse) => verse.reference)
        .where((String reference) => reference != widget.verse.reference)
        .toSet()
        .toList()
      ..shuffle(_random);
    final int wrong = widget.choices - 1 < 1 ? 1 : widget.choices - 1;
    _options = <String>[widget.verse.reference, ...others.take(wrong)]
      ..shuffle(_random);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  /// A hint helps only while a wrong reference is still open.
  bool _canHint() {
    if (_correct) return false;
    for (final String option in _options) {
      if (option != widget.verse.reference &&
          !_tried.contains(option) &&
          !_hinted.contains(option)) {
        return true;
      }
    }
    return false;
  }

  /// Remove one wrong reference. Returns false when nothing changed.
  bool _applyHint() {
    if (!_canHint()) return false;
    for (final String option in _options) {
      if (option != widget.verse.reference &&
          !_tried.contains(option) &&
          !_hinted.contains(option)) {
        setState(() => _hinted.add(option));
        return true;
      }
    }
    return false;
  }

  void _choose(String option) {
    if (_correct) return;
    if (option == widget.verse.reference) {
      widget.onSolved();
      setState(() => _correct = true);
    } else {
      widget.onMiss();
      setState(() {
        _tried.add(option);
        _wrong = true;
      });
    }
    widget.hint.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Une phrase du verset est donnée. Dans quel verset se trouve-t-elle ?',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space16),
        GameVerseCard(reference: 'Phrase mystère', text: widget.verse.text),
        const SizedBox(height: AppScale.space24),
        Text(
          'Choisis le verset',
          style: type.labelLarge
              ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppScale.space8),
        Wrap(
          spacing: AppScale.space8,
          runSpacing: AppScale.space8,
          children: <Widget>[
            for (final String option in _options)
              GameChip(
                label: option,
                dimmed: _tried.contains(option) || _hinted.contains(option),
                correct: _correct && option == widget.verse.reference,
                onTap: () => _choose(option),
              ),
          ],
        ),
        if (_correct) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          GameFeedbackBanner(
            correct: true,
            message: 'Oui, cette phrase est ${widget.verse.reference}.',
          ),
        ] else if (_wrong) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          const GameFeedbackBanner(
            correct: false,
            message: 'Ce n’est pas ce verset. Réessaie.',
          ),
        ],
      ],
    );
  }
}
