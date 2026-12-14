import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';

/// The round: the user joins the start of each verse with its end.
class PairsRound extends StatefulWidget {
  const PairsRound({
    super.key,
    required this.verses,
    required this.hint,
    required this.onSolved,
    required this.onMiss,
  });

  /// The three verses of this round.
  final List<GameVerse> verses;

  /// Selects a start and dims the ends that do not fit.
  final RoundHint hint;
  final VoidCallback onSolved;
  final VoidCallback onMiss;

  @override
  State<PairsRound> createState() => _PairsRoundState();
}

class _PairsRoundState extends State<PairsRound> {
  final Random _random = Random();
  late final List<_RoundPair> _pairs;
  late final List<_RoundPair> _ends;
  _RoundPair? _selected;
  final Set<String> _matched = <String>{};
  bool _wrongPair = false;
  bool _hinted = false;

  @override
  void initState() {
    super.initState();
    _pairs = <_RoundPair>[
      for (final GameVerse verse in widget.verses)
        _RoundPair(
          id: verse.reference,
          start: verse.words
              .sublist(0, (verse.words.length / 2).ceil())
              .join(' '),
          end: verse.words
              .sublist((verse.words.length / 2).ceil())
              .join(' '),
        ),
    ];
    _ends = List<_RoundPair>.of(_pairs)..shuffle(_random);
    widget.hint.bind(canApply: _canHint, apply: _applyHint);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.hint.refresh();
    });
  }

  /// A hint helps while a start is not yet shown with its possible ends.
  bool _canHint() =>
      !_solved && _matched.length < _pairs.length && !(_hinted && _selected != null);

  /// Select a start and dim the ends that do not fit. Returns false when the
  /// screen already shows the hint for this selection.
  bool _applyHint() {
    if (!_canHint()) return false;
    _RoundPair? first;
    for (final _RoundPair pair in _pairs) {
      if (!_matched.contains(pair.id)) {
        first = pair;
        break;
      }
    }
    final _RoundPair? target = _selected ?? first;
    if (target == null) return false;
    setState(() {
      _selected = target;
      _hinted = true;
      _wrongPair = false;
    });
    return true;
  }

  bool get _solved => _pairs.isNotEmpty && _matched.length == _pairs.length;

  void _tapStart(_RoundPair pair) {
    if (_matched.contains(pair.id)) return;
    setState(() {
      _selected = pair;
      _wrongPair = false;
      _hinted = false;
    });
    widget.hint.refresh();
  }

  void _tapEnd(_RoundPair pair) {
    if (_matched.contains(pair.id)) return;
    final _RoundPair? selected = _selected;
    if (selected == null) {
      setState(() => _wrongPair = true);
      return;
    }
    if (selected.id != pair.id) {
      widget.onMiss();
      setState(() {
        _selected = null;
        _wrongPair = true;
        _hinted = false;
      });
      widget.hint.refresh();
      return;
    }
    final bool allMatched = _matched.length + 1 == _pairs.length;
    if (allMatched) widget.onSolved();
    setState(() {
      _matched.add(pair.id);
      _selected = null;
      _wrongPair = false;
      _hinted = false;
    });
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
          'Touche le début d’un verset, puis sa fin. Chaque bonne paire reste ouverte.',
          style: type.bodyMedium?.copyWith(color: s.muted),
        ),
        const SizedBox(height: AppScale.space24),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Début',
                style: type.labelLarge
                    ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppScale.buttonGap),
            Expanded(
              child: Text(
                'Fin',
                style: type.labelLarge
                    ?.copyWith(color: s.muted, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppScale.space12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                children: <Widget>[
                  for (final _RoundPair pair in _pairs)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: AppScale.space12),
                      child: _PairCell(
                        text: pair.start,
                        selected: _selected?.id == pair.id,
                        matched: _matched.contains(pair.id),
                        onTap: () => _tapStart(pair),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppScale.buttonGap),
            Expanded(
              child: Column(
                children: <Widget>[
                  for (final _RoundPair pair in _ends)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: AppScale.space12),
                      child: _PairCell(
                        text: pair.end,
                        matched: _matched.contains(pair.id),
                        dimmed: _hinted &&
                            _selected != null &&
                            _selected!.id != pair.id,
                        onTap: () => _tapEnd(pair),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (_solved) ...<Widget>[
          const SizedBox(height: AppScale.space4),
          const GameFeedbackBanner(
            correct: true,
            message: 'Bravo, toutes les paires sont trouvées.',
          ),
        ] else if (_wrongPair) ...<Widget>[
          const SizedBox(height: AppScale.space4),
          const GameFeedbackBanner(
            correct: false,
            message: 'Ce n’est pas la bonne paire. Réessaie.',
          ),
        ],
      ],
    );
  }
}

class _RoundPair {
  const _RoundPair({required this.id, required this.start, required this.end});

  final String id;
  final String start;
  final String end;
}

class _PairCell extends StatelessWidget {
  const _PairCell({
    required this.text,
    required this.matched,
    required this.onTap,
    this.selected = false,
    this.dimmed = false,
  });

  final String text;
  final bool matched;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final BorderRadius corner = BorderRadius.circular(AppScale.radiusRow);
    final Color fill =
        matched ? s.accentSoft : (selected ? s.accent : s.paper2);
    final Color ink = matched ? s.accent : (selected ? s.onAccent : s.ink2);
    return Opacity(
      opacity: dimmed ? 0.35 : 1,
      child: Material(
        color: fill,
        borderRadius: corner,
        child: InkWell(
          onTap: matched ? null : onTap,
          borderRadius: corner,
          child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppScale.space12),
          decoration: BoxDecoration(
            borderRadius: corner,
            border: Border.all(
              color: matched || selected ? Colors.transparent : s.rule,
              width: AppScale.ruleHair,
            ),
          ),
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: ink, height: 1.4),
          ),
          ),
        ),
      ),
    );
  }
}
