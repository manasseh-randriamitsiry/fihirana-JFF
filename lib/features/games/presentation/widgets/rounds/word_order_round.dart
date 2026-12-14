import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: the user drags the words of the verse into the square cases, in
/// order. Touching a word still works, for a thumb or a screen reader.
class WordOrderRound extends StatefulWidget {
  const WordOrderRound({
    super.key,
    required this.verse,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  final GameVerse verse;

  /// Places the next word of the verse.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<WordOrderRound> createState() => _WordOrderRoundState();
}

class _WordOrderRoundState extends State<WordOrderRound> {
  final Random _random = Random();
  late List<_WordToken> _pool;
  final List<_WordToken> _answer = <_WordToken>[];
  bool? _correct;

  @override
  void initState() {
    super.initState();
    _pool = _shuffle();
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  /// A hint helps only while a word of the verse is still missing.
  bool _canHint() =>
      _correct != true && _answer.length < widget.verse.words.length;

  /// Place the next word of the verse. Returns false when nothing changed.
  bool _applyHint() {
    if (!_canHint()) return false;
    _WordToken? next;
    for (final _WordToken token in _pool) {
      if (token.position == _answer.length) {
        next = token;
        break;
      }
    }
    final _WordToken? token = next;
    if (token == null) return false;
    setState(() {
      _pool.remove(token);
      _answer.add(token);
      _correct = null;
    });
    return true;
  }

  List<_WordToken> _shuffle() {
    final List<String> words = widget.verse.words;
    final List<_WordToken> tokens = <_WordToken>[
      for (int i = 0; i < words.length; i++) _WordToken(i, words[i]),
    ];
    final List<_WordToken> shuffled = List<_WordToken>.of(tokens)
      ..shuffle(_random);
    for (var guard = 0; guard < 20 && _inOrder(shuffled); guard++) {
      shuffled.shuffle(_random);
    }
    return shuffled;
  }

  bool _inOrder(List<_WordToken> tokens) {
    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i].position != i) return false;
    }
    return true;
  }

  /// Put a word from the bank into the next free case.
  void _take(_WordToken token) {
    if (_correct == true || _answer.contains(token)) return;
    setState(() {
      _pool.remove(token);
      _answer.add(token);
      _correct = null;
    });
    widget.hint.refresh();
  }

  /// Send a placed word back to the bank.
  void _putBack(_WordToken token) {
    if (_correct == true || !_answer.contains(token)) return;
    setState(() {
      _answer.remove(token);
      _pool
        ..add(token)
        ..sort((_WordToken a, _WordToken b) => a.position - b.position);
      _correct = null;
    });
    widget.hint.refresh();
  }

  void _reset() {
    setState(() {
      _pool = _shuffle();
      _answer.clear();
      _correct = null;
    });
    widget.hint.refresh();
  }

  void _check() {
    final bool solved = _answer.length == widget.verse.words.length &&
        _answer.asMap().entries.every(
              (MapEntry<int, _WordToken> entry) =>
                  entry.value.position == entry.key,
            );
    if (!solved) {
      widget.onMiss();
    } else {
      widget.onSolved();
    }
    setState(() => _correct = solved);
    widget.hint.refresh();
  }

  /// One word that can be dragged. Tapping it does the same, so the finger
  /// never has to drag.
  Widget _word(_WordToken token, {required bool placed}) {
    final Widget chip = GameChip(
      label: token.text,
      onTap: placed ? () => _putBack(token) : () => _take(token),
    );
    return Draggable<_WordToken>(
      data: token,
      feedback: Material(
        color: Colors.transparent,
        child: GameChip(label: token.text, selected: true),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: chip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final bool solved = _correct == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Glisse les mots dans les cases pour refaire le verset. Tu peux aussi toucher les mots dans l’ordre.',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space16),
        GameVerseCard(
          reference: widget.verse.reference,
          text: solved
              ? widget.verse.text
              : 'Remets les ${widget.verse.words.length} mots de ce verset dans le bon ordre.',
        ),
        const SizedBox(height: AppScale.space24),
        const _Label(text: 'Ta réponse'),
        const SizedBox(height: AppScale.space8),
        DragTarget<_WordToken>(
          onWillAcceptWithDetails: (DragTargetDetails<_WordToken> details) =>
              _correct != true && !_answer.contains(details.data),
          onAcceptWithDetails: (DragTargetDetails<_WordToken> details) =>
              _take(details.data),
          builder: (
            BuildContext context,
            List<_WordToken?> candidate,
            List<dynamic> rejected,
          ) {
            final bool active = candidate.isNotEmpty;
            return AnimatedContainer(
              duration: AppScale.durMicro,
              curve: AppScale.easeOut,
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: AppScale.space96),
              padding: const EdgeInsets.all(AppScale.space12),
              decoration: BoxDecoration(
                color: active ? s.accentSoft : s.paper2,
                borderRadius: BorderRadius.circular(AppScale.radiusSurface),
                border: Border.all(
                  color: active ? s.accent : s.rule,
                  width: active ? AppScale.ruleBar : AppScale.ruleHair,
                ),
              ),
              child: _answer.isEmpty
                  ? Wrap(
                      spacing: AppScale.space8,
                      runSpacing: AppScale.space8,
                      children: <Widget>[
                        for (int i = 0;
                            i < widget.verse.words.length;
                            i++)
                          const GameEmptySlot(width: AppScale.space64),
                      ],
                    )
                  : Wrap(
                      spacing: AppScale.space8,
                      runSpacing: AppScale.space8,
                      children: <Widget>[
                        for (final _WordToken token in _answer)
                          _word(token, placed: true),
                      ],
                    ),
            );
          },
        ),
        if (_correct != null) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          GameFeedbackBanner(
            correct: solved,
            message: solved
                ? 'Bravo, le verset est dans le bon ordre.'
                : 'Pas encore. Voici le verset complet.',
            detail: solved ? null : widget.verse.text,
          ),
        ],
        if (!solved) ...<Widget>[
          const SizedBox(height: AppScale.space24),
          const _Label(text: 'Mots · glisse ou touche'),
          const SizedBox(height: AppScale.space8),
          DragTarget<_WordToken>(
            onWillAcceptWithDetails: (DragTargetDetails<_WordToken> details) =>
                _answer.contains(details.data),
            onAcceptWithDetails: (DragTargetDetails<_WordToken> details) =>
                _putBack(details.data),
            builder: (
              BuildContext context,
              List<_WordToken?> candidate,
              List<dynamic> rejected,
            ) {
              final bool active = candidate.isNotEmpty;
              return AnimatedContainer(
                duration: AppScale.durMicro,
                curve: AppScale.easeOut,
                width: double.infinity,
                padding: const EdgeInsets.all(AppScale.space8),
                decoration: BoxDecoration(
                  color: active ? s.accentSoft : Colors.transparent,
                  borderRadius:
                      BorderRadius.circular(AppScale.radiusSurface),
                ),
                child: Wrap(
                  spacing: AppScale.space8,
                  runSpacing: AppScale.space8,
                  children: <Widget>[
                    for (final _WordToken token in _pool)
                      _word(token, placed: false),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: 'Vérifier',
            expanded: true,
            onPressed: _answer.isEmpty ? null : _check,
          ),
          const SizedBox(height: AppScale.buttonGap),
          AppButton(
            label: 'Recommencer',
            tone: AppButtonTone.outlined,
            expanded: true,
            onPressed: _reset,
          ),
        ],
      ],
    );
  }
}

class _WordToken {
  const _WordToken(this.position, this.text);

  final int position;
  final String text;
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
    );
  }
}
