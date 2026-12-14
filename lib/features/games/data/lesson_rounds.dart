import 'dart:math';

import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/boss_level.dart';
import 'package:fihirana/features/games/domain/round_type.dart';

/// One round of a lesson: its game and the verse (or verse pair) it shows.
class LessonRound {
  const LessonRound({required this.type, required this.verses});

  final RoundType type;

  /// One verse, or three for [RoundType.pairs].
  final List<GameVerse> verses;
}

/// Build the rounds of one level: mixed games, never the same verse twice.
/// A boss level adds one typed round, so it takes longer to win.
List<LessonRound> buildLesson(int level, Random random) {
  final List<RoundType> types = roundTypesForLevel(level);
  return _build(
    versesForLevel(level),
    isBossLevel(level)
        ? <RoundType>[...types, RoundType.typedRecall]
        : types,
    random,
  );
}

/// Build a review or challenge: mixed games over the verses handed in.
List<LessonRound> buildRounds(
  List<GameVerse> pool,
  List<RoundType> types,
  Random random,
) {
  final List<RoundType> usable = <RoundType>[
    for (final RoundType type in types)
      if (type != RoundType.pairs || pool.length >= 3) type,
  ];
  return _build(pool, usable, random);
}

/// A review: one round per due verse, up to five, each a different game.
/// Pairs stay out, because a review shows one verse per round.
List<LessonRound> buildReviewLesson(List<GameVerse> verses, Random random) {
  final List<RoundType> allowed = <RoundType>[
    for (final RoundType type in kRoundCycle)
      if (type != RoundType.pairs) type,
  ];
  final int offset = random.nextInt(allowed.length);
  final int count = verses.length < 5 ? verses.length : 5;
  final List<RoundType> types = <RoundType>[
    for (int i = 0; i < count; i++) allowed[(offset + i) % allowed.length],
  ];
  return buildRounds(verses, types, random);
}

/// The daily challenge: the same verse in three shapes.
List<LessonRound> buildChallengeLesson(GameVerse verse) {
  return buildRounds(
    <GameVerse>[verse],
    const <RoundType>[
      RoundType.wordOrder,
      RoundType.typedRecall,
      RoundType.fillGap,
    ],
    Random(verse.reference.hashCode),
  );
}

List<LessonRound> _build(
  List<GameVerse> pool,
  List<RoundType> types,
  Random random,
) {
  final List<GameVerse> source = List<GameVerse>.of(pool);
  final Set<String> used = <String>{};

  GameVerse take() {
    final List<GameVerse> free =
        source.where((GameVerse v) => !used.contains(v.reference)).toList();
    final List<GameVerse> from = free.isEmpty ? source : free;
    final GameVerse verse = from[random.nextInt(from.length)];
    used.add(verse.reference);
    return verse;
  }

  final List<LessonRound> rounds = <LessonRound>[];
  for (final RoundType type in types) {
    if (type == RoundType.pairs) {
      final List<GameVerse> group = <GameVerse>[];
      final int wanted = source.length < 3 ? source.length : 3;
      while (group.length < wanted) {
        final GameVerse verse = take();
        if (group.any((GameVerse v) => v.reference == verse.reference)) break;
        group.add(verse);
      }
      if (group.isNotEmpty) {
        rounds.add(LessonRound(type: type, verses: group));
      }
    } else if (source.isNotEmpty) {
      rounds.add(LessonRound(type: type, verses: <GameVerse>[take()]));
    }
  }
  return rounds;
}
