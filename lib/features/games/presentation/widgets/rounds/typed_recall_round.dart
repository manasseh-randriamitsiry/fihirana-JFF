import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/domain/verse_answer.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: only the reference is given, and the user writes the verse.
/// Accents, capitals and punctuation do not count as mistakes.
class TypedRecallRound extends StatefulWidget {
  const TypedRecallRound({
    super.key,
    required this.verse,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  final GameVerse verse;

  /// Reveals the next word of the verse.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<TypedRecallRound> createState() => _TypedRecallRoundState();
}

class _TypedRecallRoundState extends State<TypedRecallRound> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  int _revealed = 0;
  bool _correct = false;
  bool _wrong = false;

  @override
  void initState() {
    super.initState();
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _canHint() =>
      !_correct &&
      _revealed < widget.verse.words.length &&
      !verseMatches(_input.text, widget.verse.text);

  /// Reveal the verse word by word from the start. Returns false when the
  /// whole verse is already written in.
  bool _applyHint() {
    if (!_canHint()) return false;
    _revealed++;
    final String shown =
        widget.verse.words.take(_revealed).join(' ');
    setState(() {
      _input.text = '$shown ';
      _wrong = false;
    });
    _input.selection =
        TextSelection.collapsed(offset: _input.text.length);
    return true;
  }

  void _check() {
    if (_correct) return;
    if (_input.text.trim().isEmpty) return;
    final bool solved = verseMatches(_input.text, widget.verse.text);
    if (solved) {
      widget.onSolved();
      setState(() => _correct = true);
    } else {
      widget.onMiss();
      setState(() => _wrong = true);
    }
    widget.hint.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Écris le verset de mémoire. Les accents et la ponctuation ne comptent pas.',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space16),
        GameVerseCard(
          reference: widget.verse.reference,
          text: _correct ? widget.verse.text : 'À toi de retrouver les mots.',
        ),
        const SizedBox(height: AppScale.space16),
        TextField(
          controller: _input,
          focusNode: _focus,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _check(),
          onChanged: (_) {
            setState(() => _wrong = false);
            widget.hint.refresh();
          },
          style: type.bodyLarge?.copyWith(height: 1.5),
          decoration: InputDecoration(
            hintText: 'Écris le verset ici…',
            hintStyle: type.bodyMedium?.copyWith(color: s.muted),
            filled: true,
            fillColor: s.paper2,
            contentPadding: const EdgeInsets.all(AppScale.space12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppScale.radiusSurface),
              borderSide: BorderSide(
                color: _wrong ? s.accent : s.rule,
                width: AppScale.ruleHair,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppScale.radiusSurface),
              borderSide: BorderSide(
                color: _wrong ? s.accent : s.rule,
                width: AppScale.ruleHair,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppScale.radiusSurface),
              borderSide: BorderSide(
                color: s.focus,
                width: AppScale.ruleBar,
              ),
            ),
          ),
        ),
        if (_correct) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          const GameFeedbackBanner(
            correct: true,
            message: 'Bravo, tu as écrit le verset.',
          ),
        ] else if (_wrong) ...<Widget>[
          const SizedBox(height: AppScale.space16),
          GameFeedbackBanner(
            correct: false,
            message: 'Pas encore. Voici le verset complet.',
            detail: widget.verse.text,
          ),
        ],
        if (!_correct) ...<Widget>[
          const SizedBox(height: AppScale.space24),
          AppButton(
            label: 'Vérifier',
            expanded: true,
            onPressed: _input.text.trim().isEmpty ? null : _check,
          ),
          const SizedBox(height: AppScale.buttonGap),
          AppButton(
            label: 'Effacer',
            tone: AppButtonTone.outlined,
            expanded: true,
            onPressed: () {
              setState(() {
                _input.clear();
                _wrong = false;
              });
              widget.hint.refresh();
            },
          ),
        ],
      ],
    );
  }
}
