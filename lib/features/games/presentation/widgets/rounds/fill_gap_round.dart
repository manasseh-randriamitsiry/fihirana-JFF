import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: one word of the verse is hidden, and four choices are offered.
/// A hard level asks for three choices instead.
class FillGapRound extends StatefulWidget {
  const FillGapRound({
    super.key,
    required this.verse,
    required this.pool,
    this.choices = 4,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  final GameVerse verse;

  /// Other verses of the level, used for the wrong choices.
  final List<GameVerse> pool;

  /// How many choices the user sees, the answer included.
  final int choices;

  /// Removes one wrong choice.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<FillGapRound> createState() => _FillGapRoundState();
}

class _FillGapRoundState extends State<FillGapRound> {
  final Random _random = Random();
  late final int _hidden;
  late final List<String> _options;
  bool _correct = false;
  bool _wrong = false;
  final Set<String> _tried = <String>{};
  final Set<String> _hinted = <String>{};

  @override
  void initState() {
    super.initState();
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    final List<int> candidates = <int>[
      for (int i = 0; i < widget.verse.words.length; i++)
        if (_letterCount(widget.verse.words[i]) >= 3) i,
    ];
    _hidden = candidates.isEmpty
        ? 0
        : candidates[_random.nextInt(candidates.length)];
    _options = _buildOptions(widget.verse.words[_hidden]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  /// A hint helps only while a wrong choice is still open.
  bool _canHint() {
    if (_correct) return false;
    for (final String option in _options) {
      if (option != _answer &&
          !_tried.contains(option) &&
          !_hinted.contains(option)) {
        return true;
      }
    }
    return false;
  }

  /// Remove one wrong choice. Returns false when nothing changed.
  bool _applyHint() {
    if (!_canHint()) return false;
    for (final String option in _options) {
      if (option != _answer &&
          !_tried.contains(option) &&
          !_hinted.contains(option)) {
        setState(() => _hinted.add(option));
        return true;
      }
    }
    return false;
  }

  int _letterCount(String word) =>
      word.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '').length;

  List<String> _buildOptions(String answer) {
    final Set<String> words = <String>{
      for (final GameVerse verse in widget.pool)
        for (final String word in verse.words)
          if (word != answer) word,
    };
    final List<String> pool = words.toList()..shuffle(_random);
    final int wrong = widget.choices - 1 < 1 ? 1 : widget.choices - 1;
    return <String>[answer, ...pool.take(wrong)]..shuffle(_random);
  }

  String get _answer => widget.verse.words[_hidden];

  String get _displayText {
    if (_correct) return widget.verse.text;
    final List<String> words = List<String>.of(widget.verse.words);
    words[_hidden] = '_____';
    return words.join(' ');
  }

  void _choose(String option) {
    if (_correct) return;
    if (option == _answer) {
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
          'Lis le verset, puis choisis le mot qui manque.',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space16),
        GameVerseCard(reference: widget.verse.reference, text: _displayText),
        const SizedBox(height: AppScale.space24),
        Text(
          'Choisis le mot',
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
                correct: _correct && option == _answer,
                onTap: () => _choose(option),
              ),
          ],
        ),
        if (_correct) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          const GameFeedbackBanner(
            correct: true,
            message: 'Bravo, c’est le bon mot.',
          ),
        ] else if (_wrong) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          const GameFeedbackBanner(
            correct: false,
            message: 'Ce n’est pas le bon mot. Réessaie.',
          ),
        ],
      ],
    );
  }
}
