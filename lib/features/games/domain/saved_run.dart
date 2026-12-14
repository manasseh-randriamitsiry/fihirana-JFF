import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/data/lesson_rounds.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/round_type.dart';

/// A level left in the middle: the rounds it plays, the round on screen and
/// what the user has won so far. The path reads it to offer to continue.
class SavedRun {
  const SavedRun({
    required this.level,
    required this.index,
    required this.completed,
    required this.hearts,
    required this.streak,
    required this.coins,
    required this.score,
    required this.rounds,
  });

  final int level;

  /// The round on screen, from 0.
  final int index;

  /// How many rounds are won.
  final int completed;
  final int hearts;
  final int streak;

  /// The coins won in this level so far.
  final int coins;
  final int score;
  final List<LessonRound> rounds;

  Map<String, Object> toJson() => <String, Object>{
        'level': level,
        'index': index,
        'completed': completed,
        'hearts': hearts,
        'streak': streak,
        'coins': coins,
        'score': score,
        'rounds': <Map<String, Object>>[
          for (final LessonRound round in rounds)
            <String, Object>{
              'type': round.type.name,
              'refs': <String>[
                for (final GameVerse verse in round.verses) verse.reference,
              ],
            },
        ],
      };

  /// Read a saved run. It returns null when the data cannot be trusted, so a
  /// broken save never blocks the level.
  static SavedRun? fromJson(Map<String, dynamic> json) {
    try {
      final List<LessonRound> rounds = <LessonRound>[
        for (final dynamic raw in json['rounds'] as List<dynamic>)
          LessonRound(
            type: RoundType.values.byName((raw as Map<String, dynamic>)['type'] as String),
            verses: <GameVerse>[
              for (final dynamic reference in raw['refs'] as List<dynamic>)
                if (gameVersesByReference[reference as String] != null)
                  gameVersesByReference[reference]!,
            ],
          ),
      ]..removeWhere((LessonRound round) => round.verses.isEmpty);
      if (rounds.isEmpty) return null;
      return SavedRun(
        level: (json['level'] as num).toInt(),
        index: (json['index'] as num).toInt().clamp(0, rounds.length - 1),
        completed: (json['completed'] as num).toInt().clamp(0, rounds.length),
        hearts: (json['hearts'] as num).toInt().clamp(0, kHeartsPerLevel),
        streak: (json['streak'] as num).toInt(),
        coins: (json['coins'] as num).toInt(),
        score: (json['score'] as num).toInt(),
        rounds: rounds,
      );
    } catch (_) {
      return null;
    }
  }
}
