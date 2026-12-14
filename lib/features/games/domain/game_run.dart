/// One play of a level: the rounds, the score and the end.
///
/// A round is worth 10 points without a miss and 5 points after one, so a
/// wrong try teaches the verse without throwing the round away.
class GameRun {
  GameRun({required this.rounds});

  /// Continue a level that was left open: the won rounds and their points.
  GameRun.resume({
    required this.rounds,
    required int completed,
    required int score,
  })  : _completed = completed.clamp(0, rounds),
        _score = score < 0 ? 0 : score;

  /// How many rounds the level has.
  final int rounds;

  int _completed = 0;
  int _score = 0;
  int _misses = 0;

  int get score => _score;

  /// How many rounds are behind the user.
  int get completedRounds => _completed;

  int get maxScore => rounds * 10;

  /// The round the user is on: the last one once the level is complete.
  int get currentRound => _completed >= rounds ? rounds : _completed + 1;

  bool get isComplete => _completed >= rounds;

  /// A wrong try in the current round.
  void miss() {
    _misses++;
  }

  /// The current round is solved: add its points and move on.
  void scoreRound() {
    _score += _misses == 0 ? 10 : 5;
    _completed++;
    _misses = 0;
  }

  /// Play the level from the first round again.
  void reset() {
    _completed = 0;
    _score = 0;
    _misses = 0;
  }
}

/// Three stars for a perfect level, two for a good one, one for a finished
/// one, none only if nothing was scored.
int starsForScore(int score, int maxScore) {
  if (maxScore <= 0) return 0;
  final double ratio = score / maxScore;
  if (ratio >= 1) return 3;
  if (ratio >= 0.8) return 2;
  if (ratio > 0) return 1;
  return 0;
}
