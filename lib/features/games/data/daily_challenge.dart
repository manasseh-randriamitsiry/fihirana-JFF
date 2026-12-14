import 'package:fihirana/features/games/data/game_verses.dart';

/// The verse of the day: the same one for every player, and it changes at
/// midnight. It is picked from the date, so no server is needed.
GameVerse dailyChallengeVerse([DateTime? date]) {
  final DateTime day = date ?? DateTime.now();
  final int days = DateTime(day.year, day.month, day.day)
      .difference(DateTime(2026, 1, 1))
      .inDays;
  // A challenge stays short enough to write from memory in one sitting.
  final List<GameVerse> pool = gameVerses
      .where((GameVerse verse) => verse.words.length <= 14)
      .toList();
  final int index = days.abs() % pool.length;
  return pool[index];
}
