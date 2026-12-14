import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: one word of the verse is cut into letters. The user drags each
/// letter into its square case, or touches it to fill the next case.
class LetterScrambleRound extends StatefulWidget {
  const LetterScrambleRound({
    super.key,
    required this.verse,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  final GameVerse verse;

  /// Places the next letter of the word.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<LetterScrambleRound> createState() => _LetterScrambleRoundState();
}

class _LetterScrambleRoundState extends State<LetterScrambleRound> {
  static final RegExp _playable = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ]{4,14}$');

  final Random _random = Random();
  late final int _wordIndex;
  late final List<_Letter> _letters;
  late List<_Letter?> _slots;
  bool? _correct;

  @override
  void initState() {
    super.initState();
    int index = 0;
    final List<int> candidates = <int>[
      for (int i = 0; i < widget.verse.words.length; i++)
        if (_playable.hasMatch(widget.verse.words[i])) i,
    ];
    if (candidates.isNotEmpty) {
      index = candidates[_random.nextInt(candidates.length)];
    } else {
      for (int i = 0; i < widget.verse.words.length; i++) {
        if (widget.verse.words[i].length > widget.verse.words[index].length) {
          index = i;
        }
      }
    }
    _wordIndex = index;
    _letters = _shuffledLetters(widget.verse.words[index]);
    _slots = List<_Letter?>.filled(_targetWord.length, null);
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  String get _targetWord => widget.verse.words[_wordIndex];

  bool get _solved => _correct == true;

  bool _used(_Letter letter) => _slots.contains(letter);

  int get _filled => _slots.where((_Letter? letter) => letter != null).length;

  String get _answer => _slots
      .map((_Letter? letter) => letter?.text ?? '')
      .join();

  String get _displayText {
    final List<String> words = List<String>.of(widget.verse.words);
    words[_wordIndex] = _solved ? _targetWord : '_____';
    return words.join(' ');
  }

  /// A hint helps only while the word is not rebuilt and the next case can
  /// still take its letter.
  bool _canHint() {
    if (_solved) return false;
    final int empty = _slots.indexOf(null);
    if (empty < 0) return false;
    return _letters.any(
      (_Letter letter) => letter.position == empty && !_used(letter),
    );
  }

  /// Fill the next case with the right letter. Returns false when nothing
  /// changed.
  bool _applyHint() {
    if (!_canHint()) return false;
    final int empty = _slots.indexOf(null);
    final _Letter letter = _letters.firstWhere(
      (_Letter letter) => letter.position == empty && !_used(letter),
    );
    setState(() {
      _slots[empty] = letter;
      _correct = null;
    });
    return true;
  }

  List<_Letter> _shuffledLetters(String word) {
    final List<_Letter> letters = <_Letter>[
      for (int i = 0; i < word.length; i++) _Letter(i, word[i]),
    ];
    final List<_Letter> shuffled = List<_Letter>.of(letters)..shuffle(_random);
    for (var guard = 0; guard < 20 && _sameAsTarget(shuffled); guard++) {
      shuffled.shuffle(_random);
    }
    return shuffled;
  }

  bool _sameAsTarget(List<_Letter> letters) {
    for (int i = 0; i < letters.length; i++) {
      if (letters[i].position != i) return false;
    }
    return true;
  }

  /// Put a letter into one case.
  void _place(_Letter letter, int index) {
    if (_solved) return;
    if (index < 0 || index >= _slots.length) return;
    if (_slots[index] != null || _used(letter)) return;
    setState(() {
      _slots[index] = letter;
      _correct = null;
    });
    widget.hint.refresh();
  }

  /// Touching a letter fills the next free case.
  void _take(_Letter letter) {
    if (_solved || _used(letter)) return;
    final int empty = _slots.indexOf(null);
    if (empty < 0) return;
    _place(letter, empty);
  }

  void _removeAt(int index) {
    if (_solved) return;
    if (index < 0 || index >= _slots.length) return;
    if (_slots[index] == null) return;
    setState(() {
      _slots[index] = null;
      _correct = null;
    });
    widget.hint.refresh();
  }

  void _clear() {
    if (_solved) return;
    setState(() {
      _slots = List<_Letter?>.filled(_targetWord.length, null);
      _correct = null;
    });
    widget.hint.refresh();
  }

  void _check() {
    if (_filled != _targetWord.length) return;
    final bool solved = _answer == _targetWord;
    if (solved) {
      widget.onSolved();
    } else {
      widget.onMiss();
    }
    setState(() => _correct = solved);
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
          'Glisse les lettres dans les cases pour refaire le mot. Tu peux aussi les toucher dans l’ordre.',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space16),
        GameVerseCard(reference: widget.verse.reference, text: _displayText),
        const SizedBox(height: AppScale.space24),
        Text(
          'Ta réponse',
          style: type.labelLarge
              ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppScale.space8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppScale.space12),
          decoration: BoxDecoration(
            color: s.paper2,
            borderRadius: BorderRadius.circular(AppScale.radiusSurface),
            border: Border.all(color: s.rule, width: AppScale.ruleHair),
          ),
          child: Wrap(
            spacing: AppScale.space8,
            runSpacing: AppScale.space8,
            alignment: WrapAlignment.center,
            children: <Widget>[
              for (int i = 0; i < _slots.length; i++)
                DragTarget<_Letter>(
                  onWillAcceptWithDetails:
                      (DragTargetDetails<_Letter> details) =>
                          !_solved &&
                          _slots[i] == null &&
                          !_used(details.data),
                  onAcceptWithDetails:
                      (DragTargetDetails<_Letter> details) =>
                          _place(details.data, i),
                  builder: (
                    BuildContext context,
                    List<_Letter?> candidate,
                    List<dynamic> rejected,
                  ) {
                    final _Letter? letter = _slots[i];
                    if (letter != null) {
                      return GameSquareChip(
                        label: letter.text,
                        onTap: () => _removeAt(i),
                      );
                    }
                    return GameEmptySlot(active: candidate.isNotEmpty);
                  },
                ),
            ],
          ),
        ),
        if (_correct != null) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          GameFeedbackBanner(
            correct: _solved,
            message: _solved
                ? 'Bravo, le mot est reconstitué.'
                : 'Pas encore. Le mot a ${_targetWord.length} lettres.',
          ),
        ],
        if (!_solved) ...<Widget>[
          const SizedBox(height: AppScale.space24),
          Text(
            'Lettres · glisse ou touche',
            style: type.labelLarge
                ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppScale.space8),
          Wrap(
            spacing: AppScale.space8,
            runSpacing: AppScale.space8,
            children: <Widget>[
              for (final _Letter letter in _letters)
                if (!_used(letter))
                  Draggable<_Letter>(
                    data: letter,
                    feedback: Material(
                      color: Colors.transparent,
                      child: GameSquareChip(
                        label: letter.text,
                        highlighted: true,
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.3,
                      child: GameSquareChip(label: letter.text),
                    ),
                    child: GameSquareChip(
                      label: letter.text,
                      onTap: () => _take(letter),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: 'Vérifier',
            expanded: true,
            onPressed: _filled == _targetWord.length ? _check : null,
          ),
          const SizedBox(height: AppScale.buttonGap),
          AppButton(
            label: 'Effacer',
            tone: AppButtonTone.outlined,
            expanded: true,
            onPressed: _filled == 0 ? null : _clear,
          ),
        ],
      ],
    );
  }
}

class _Letter {
  const _Letter(this.position, this.text);

  final int position;
  final String text;
}
