import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/data/lesson_rounds.dart';
import 'package:fihirana/features/games/domain/boss_level.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/game_run.dart';
import 'package:fihirana/features/games/domain/round_hint.dart';
import 'package:fihirana/features/games/domain/round_type.dart';
import 'package:fihirana/features/games/domain/saved_run.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/features/games/presentation/widgets/game_fail_panel.dart';
import 'package:fihirana/features/games/presentation/widgets/game_result_panel.dart';
import 'package:fihirana/features/games/presentation/widgets/game_run_header.dart';
import 'package:fihirana/features/games/presentation/widgets/verse_share_sheet.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/fill_gap_round.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/find_reference_round.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/letter_scramble_round.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/pairs_round.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/typed_recall_round.dart';
import 'package:fihirana/features/games/presentation/widgets/rounds/word_order_round.dart';
import 'package:fihirana/shared/widgets/common/app_ui.dart';

/// One level of the path: three rounds of different games, three hearts, hints
/// paid with coins, and coins for each perfect round.
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.level,
    this.rounds,
    this.review = false,
    this.challenge = false,
  });

  final int level;

  /// The rounds to run. When null, the level builds them from its band.
  final List<LessonRound>? rounds;

  /// A review of due verses: it moves the memory boxes, not the path.
  final bool review;

  /// The daily challenge: same verse for all, one bonus per day.
  final bool challenge;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final Random _random = Random();
  late final List<LessonRound> _rounds;
  late final GameRun _run;
  late final RoundHint _hint = RoundHint();
  GamesController? _games;

  int _index = 0;
  int _attempt = 0;
  int _hearts = kHeartsPerLevel;
  int _streak = 0;
  int _coinsThisLevel = 0;
  int _lastGain = 0;
  bool _solved = false;
  bool _failed = false;
  bool _golden = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<GamesController>()) {
      _games = Get.find<GamesController>();
    }
    final SavedRun? saved = _isPathLevel
        ? _games?.savedRunFor(widget.level)
        : null;
    if (saved != null) {
      _rounds = saved.rounds;
      _index = saved.index;
      _hearts = saved.hearts;
      _streak = saved.streak;
      _coinsThisLevel = saved.coins;
      _run = GameRun.resume(
        rounds: _rounds.length,
        completed: saved.completed,
        score: saved.score,
      );
    } else {
      _rounds = widget.rounds ?? buildLesson(widget.level, _random);
      _run = GameRun(rounds: _rounds.length);
    }
  }

  @override
  void dispose() {
    _hint.dispose();
    _saveProgress();
    super.dispose();
  }

  /// A path level keeps its progress, so the user can leave and come back.
  bool get _isPathLevel =>
      widget.rounds == null && !widget.review && !widget.challenge;

  bool get _isBoss => _isPathLevel && isBossLevel(widget.level);

  void _saveProgress() {
    if (!_isPathLevel) return;
    final GamesController? games = _games;
    if (games == null) return;
    if (_failed || _run.isComplete) {
      unawaited(games.clearSavedRun());
      return;
    }
    unawaited(games.saveRun(SavedRun(
      level: widget.level,
      index: _index,
      completed: _run.completedRounds,
      hearts: _hearts,
      streak: _streak,
      coins: _coinsThisLevel,
      score: _run.score,
      rounds: _rounds,
    )));
  }

  LessonRound get _round => _rounds[_index];

  /// Every verse this lesson shows, for the memory book and the wrong choices.
  List<GameVerse> get _lessonVerses => <GameVerse>[
        for (final LessonRound round in _rounds) ...round.verses,
      ];

  List<String> get _lessonReferences => <String>[
        for (final GameVerse verse in _lessonVerses) verse.reference,
      ];

  /// The choices of FillGap and FindReference come from the level band, or from
  /// the verses of the review when the lesson does not follow the path.
  List<GameVerse> get _choicePool =>
      widget.rounds == null ? versesForLevel(widget.level) : _lessonVerses;

  bool get _paying => !_solved && !_failed && !_run.isComplete;

  /// A hard level offers one wrong choice less, so it stays fair.
  int get _choices =>
      _isPathLevel && (_games?.isLevelHard(widget.level) ?? false) ? 3 : 4;

  /// A short tap on the hand and a system click: the user feels the answer.
  void _feedback({required bool correct}) {
    unawaited(correct
        ? HapticFeedback.lightImpact()
        : HapticFeedback.mediumImpact());
    unawaited(SystemSound.play(
      correct ? SystemSoundType.click : SystemSoundType.alert,
    ));
  }

  void _miss() {
    if (_failed) return;
    _run.miss();
    _feedback(correct: false);
    unawaited(_games?.recordMissTry(level: _isPathLevel ? widget.level : null));
    setState(() {
      _streak = 0;
      if (_hearts > 0) _hearts--;
      if (_hearts == 0) _failed = true;
    });
    _saveProgress();
  }

  void _solve() {
    if (_solved) return;
    _feedback(correct: true);
    final bool golden = _random.nextInt(kGoldenBonusChance) == 0;
    final int gain =
        coinsForRoundStreak(_streak + 1) * (golden ? 2 : 1);
    _streak++;
    _coinsThisLevel += gain;
    _lastGain = gain;
    unawaited(earnGameCoins(gain));
    unawaited(
      _games?.recordRoundPlayed(level: _isPathLevel ? widget.level : null),
    );
    setState(() {
      _solved = true;
      _golden = golden;
      _run.scoreRound();
    });
    if (_run.isComplete) {
      _finishLevel();
    } else {
      _saveProgress();
    }
  }

  void _finishLevel() {
    final int stars = starsForScore(_run.score, _run.maxScore);
    final int bonus = kCoinsLevelBonus +
        (stars == 3 ? kCoinsThreeStarBonus : 0) +
        (_isBoss ? kCoinsBossBonus : 0);
    _coinsThisLevel += bonus;
    unawaited(earnGameCoins(bonus));
    if (widget.challenge) {
      if (_games != null) unawaited(_games!.completeChallenge(_run.score));
    } else if (widget.review) {
      unawaited(recordReviewedVerses(_lessonReferences));
    } else {
      unawaited(recordLessonResult(widget.level, stars));
      unawaited(recordLessonVerses(_lessonReferences, stars));
      unawaited(_games?.recordLessonFinished(
        stars,
        boss: _isBoss,
        score: _run.score,
      ));
      unawaited(_games?.clearSavedRun());
    }
    if (_games != null) unawaited(_games!.recordLessonDay());
  }

  Future<void> _useHint() async {
    if (!_paying) return;
    final GamesController? games = _games;
    if (games == null || !games.canAfford(kHintCost)) return;
    // Apply first: a hint that helps nothing must cost nothing.
    if (!_hint.apply()) return;
    await games.spend(kHintCost);
    unawaited(games.recordHint());
    if (mounted) _saveProgress();
  }

  Future<void> _refill() async {
    final GamesController? games = _games;
    if (games == null || !games.canAfford(kRefillCost)) return;
    final bool paid = await games.spend(kRefillCost);
    if (!paid || !mounted) return;
    setState(() {
      _attempt++;
      _failed = false;
      _hearts = kHeartsPerLevel;
    });
    _saveProgress();
  }

  void _next() {
    if (_index + 1 >= _rounds.length) return;
    setState(() {
      _index++;
      _solved = false;
      _golden = false;
      _lastGain = 0;
    });
    _saveProgress();
  }

  /// The next level of the path, without a trip back.
  void _nextLevel() {
    final int next = widget.level + 1;
    if (next > kGameLevels) return;
    Get.off<void>(() => LessonScreen(level: next));
  }

  void _restart() {
    unawaited(_games?.clearSavedRun());
    setState(() {
      _attempt++;
      _index = 0;
      _hearts = kHeartsPerLevel;
      _streak = 0;
      _coinsThisLevel = 0;
      _lastGain = 0;
      _solved = false;
      _failed = false;
      _golden = false;
      _run.reset();
    });
  }

  Widget _buildRound() {
    final Key key = ValueKey<String>('attempt $_attempt round $_index');
    final LessonRound round = _round;
    switch (round.type) {
      case RoundType.wordOrder:
        return WordOrderRound(
          key: key,
          verse: round.verses.first,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
      case RoundType.fillGap:
        return FillGapRound(
          key: key,
          verse: round.verses.first,
          pool: _choicePool,
          choices: _choices,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
      case RoundType.findReference:
        return FindReferenceRound(
          key: key,
          verse: round.verses.first,
          pool: _choicePool,
          choices: _choices,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
      case RoundType.letterScramble:
        return LetterScrambleRound(
          key: key,
          verse: round.verses.first,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
      case RoundType.pairs:
        return PairsRound(
          key: key,
          verses: round.verses,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
      case RoundType.typedRecall:
        return TypedRecallRound(
          key: key,
          verse: round.verses.first,
          hint: _hint,
          onSolved: _solve,
          onMiss: _miss,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPageScaffold(
      title: widget.review
          ? 'Révision'
          : widget.challenge
              ? 'Défi du jour'
              : _isBoss
                  ? 'Niveau défi ${widget.level}'
                  : 'Niveau ${widget.level}',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppScale.gutter, AppScale.space16,
            AppScale.gutter, AppScale.space24),
        children: <Widget>[
          Obx(() {
            final int coins = _games?.coins ?? 0;
            return AnimatedBuilder(
              animation: _hint,
              builder: (BuildContext context, Widget? child) => GameRunHeader(
                level: widget.level,
                label: widget.review
                    ? 'Révision'
                    : widget.challenge
                        ? 'Défi du jour'
                        : (_isBoss ? 'Niveau défi' : null),
                completed: _run.completedRounds,
                rounds: _run.rounds,
                score: _run.score,
                hearts: _hearts,
                streak: _streak,
                coins: coins,
                canUseHint: _paying &&
                    (_games?.canAfford(kHintCost) ?? false) &&
                    _hint.canApply,
                onHint: _useHint,
              ),
            );
          }),
          if (_solved && _lastGain > 0) ...<Widget>[
            const SizedBox(height: AppScale.space8),
            GameCoinBurst(
              key: ValueKey<String>('coins $_attempt $_index'),
              amount: _lastGain,
            ),
            if (_golden)
              Text(
                'Bonus doré ×2 !',
                style: type.labelMedium?.copyWith(
                  color: s.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
          if (_isBoss && !_solved && !_failed) ...<Widget>[
            const SizedBox(height: AppScale.space12),
            Text(
              'Niveau défi : une manche de plus et ${lightLabel(kCoinsBossBonus)} en bonus.',
              style: type.bodySmall?.copyWith(color: s.muted),
            ),
          ],
          const SizedBox(height: AppScale.space16),
          if (_failed)
            GameFailPanel(
              canRefill: _games?.canAfford(kRefillCost) ?? false,
              onRefill: _refill,
              onRetry: _restart,
              onExit: () => Get.back<void>(),
            )
          else ...<Widget>[
            Text(
              '${_round.type.title} · Manche ${_run.currentRound} sur ${_run.rounds}',
              style: type.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppScale.space12),
            _buildRound(),
            if (_run.isComplete) ...<Widget>[
              const SizedBox(height: AppScale.space16),
              GameResultPanel(
                score: _run.score,
                maxScore: _run.maxScore,
                coinsEarned: _coinsThisLevel,
              ),
              if (_isPathLevel && widget.level < kGameLevels) ...<Widget>[
                const SizedBox(height: AppScale.buttonGap),
                AppButton(
                  label: 'Niveau suivant',
                  icon: Icons.arrow_forward_rounded,
                  expanded: true,
                  onPressed: _nextLevel,
                ),
              ] else if (_isPathLevel) ...<Widget>[
                const SizedBox(height: AppScale.space12),
                Text(
                  'Tu as fini le parcours. Bravo !',
                  style: type.bodyMedium?.copyWith(color: s.muted),
                ),
              ],
              const SizedBox(height: AppScale.buttonGap),
              AppButton(
                label: 'Partager un verset',
                icon: Icons.ios_share_rounded,
                tone: AppButtonTone.outlined,
                expanded: true,
                onPressed: () =>
                    showVerseShareSheet(context, _lessonVerses.first),
              ),
              const SizedBox(height: AppScale.space24),
              AppButton(
                label: 'Rejouer le niveau',
                expanded: true,
                onPressed: _restart,
              ),
              const SizedBox(height: AppScale.buttonGap),
              AppButton(
                label: 'Retour au parcours',
                tone: AppButtonTone.outlined,
                expanded: true,
                onPressed: () => Get.back<void>(),
              ),
            ] else if (_solved) ...<Widget>[
              const SizedBox(height: AppScale.space24),
              AppButton(
                label: 'Continuer',
                icon: Icons.arrow_forward_rounded,
                expanded: true,
                onPressed: _next,
              ),
            ] else ...<Widget>[
              const SizedBox(height: AppScale.space16),
              Text(
                'Il te reste $_hearts cœur${_hearts > 1 ? 's' : ''}. Un indice coûte ${lightLabel(kHintCost)}.',
                style: type.bodySmall?.copyWith(color: s.muted),
              ),
            ],
          ],
          const SizedBox(height: AppScale.space24),
        ],
      ),
    );
  }
}
