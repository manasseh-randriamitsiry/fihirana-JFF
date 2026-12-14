import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fihirana/core/utils/bible_book_order.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/missions.dart';
import 'package:fihirana/features/games/domain/saved_run.dart';
import 'package:fihirana/features/games/domain/verse_memory.dart';

/// One verse in the memory book: its review box and the day it comes back.
class VerseMemoryEntry {
  const VerseMemoryEntry({required this.box, required this.due});

  final int box;
  final DateTime due;
}

/// The progress of the path, the purse and the memory book.
///
/// It keeps the open level, the stars won per level, the coins, the daily
/// streak, the daily gift and which verses are learned or due for review.
class GamesController extends GetxController {
  final RxInt _unlocked = 1.obs;
  final RxMap<int, int> _stars = <int, int>{}.obs;
  final RxInt _coins = kStarterCoins.obs;
  final RxInt _dayStreak = 0.obs;
  final RxString _lastLessonDay = ''.obs;
  final RxString _lastGiftDay = ''.obs;
  final RxInt _learned = 0.obs;
  final RxInt _due = 0.obs;
  final RxString _lastChallengeDay = ''.obs;
  final RxInt _challengeBest = 0.obs;

  // Play data: it shows in the missions screen and helps tune the economy.
  final RxInt _roundsPlayed = 0.obs;
  final RxInt _hintsUsed = 0.obs;
  final RxInt _misses = 0.obs;
  final RxInt _lessonsDone = 0.obs;
  final RxInt _perfectLessons = 0.obs;
  final RxInt _bossWins = 0.obs;

  // This week: the missions start again each Monday.
  final RxString _weekKey = ''.obs;
  final RxInt _weekRounds = 0.obs;
  final RxInt _weekStars = 0.obs;
  final RxInt _weekLessons = 0.obs;
  final RxInt _weekBoss = 0.obs;
  final RxList<String> _claimedMissions = <String>[].obs;
  final RxList<String> _claimedAchievements = <String>[].obs;

  /// The level left open, if any.
  final Rx<SavedRun?> _savedRun = Rx<SavedRun?>(null);

  // The daily goal and the streak freeze.
  final RxString _todayKey = ''.obs;
  final RxInt _todayRounds = 0.obs;
  final RxBool _goalPaid = false.obs;
  final RxInt _freezes = 0.obs;

  // The ghost: the best score of last week, to beat this week.
  final RxInt _weekBest = 0.obs;
  final RxInt _lastWeekBest = 0.obs;

  // Misses and rounds per level, to spot a level that is too hard.
  final RxMap<int, int> _levelMisses = <int, int>{}.obs;
  final RxMap<int, int> _levelRounds = <int, int>{}.obs;

  final Map<String, VerseMemoryEntry> _memory =
      <String, VerseMemoryEntry>{};

  SharedPreferences? _prefs;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final int? level = prefs.getInt(_levelKey);
    if (level != null) {
      _unlocked.value = level.clamp(1, kGameLevels);
    }
    for (int level = 1; level <= kGameLevels; level++) {
      final int? stars = prefs.getInt(_starsKey(level));
      if (stars != null) _stars[level] = stars;
    }
    _coins.value = prefs.getInt(_coinsKey) ?? kStarterCoins;
    _dayStreak.value = prefs.getInt(_streakKey) ?? 0;
    _lastLessonDay.value = prefs.getString(_lessonDayKey) ?? '';
    _lastGiftDay.value = prefs.getString(_giftDayKey) ?? '';
    _lastChallengeDay.value = prefs.getString(_challengeDayKey) ?? '';
    _challengeBest.value = prefs.getInt(_challengeBestKey) ?? 0;
    _roundsPlayed.value = prefs.getInt(_roundsPlayedKey) ?? 0;
    _hintsUsed.value = prefs.getInt(_hintsUsedKey) ?? 0;
    _misses.value = prefs.getInt(_missesKey) ?? 0;
    _lessonsDone.value = prefs.getInt(_lessonsDoneKey) ?? 0;
    _perfectLessons.value = prefs.getInt(_perfectLessonsKey) ?? 0;
    _bossWins.value = prefs.getInt(_bossWinsKey) ?? 0;
    _weekKey.value = prefs.getString(_weekKeyKey) ?? '';
    _weekRounds.value = prefs.getInt(_weekRoundsKey) ?? 0;
    _weekStars.value = prefs.getInt(_weekStarsKey) ?? 0;
    _weekLessons.value = prefs.getInt(_weekLessonsKey) ?? 0;
    _weekBoss.value = prefs.getInt(_weekBossKey) ?? 0;
    _claimedMissions.assignAll(
      prefs.getStringList(_claimedMissionsKey) ?? const <String>[],
    );
    _claimedAchievements.assignAll(
      prefs.getStringList(_claimedAchievementsKey) ?? const <String>[],
    );
    _todayKey.value = prefs.getString(_todayKeyKey) ?? '';
    _todayRounds.value = prefs.getInt(_todayRoundsKey) ?? 0;
    _goalPaid.value = prefs.getBool(_goalPaidKey) ?? false;
    _freezes.value = prefs.getInt(_freezesKey) ?? 0;
    _weekBest.value = prefs.getInt(_weekBestKey) ?? 0;
    _lastWeekBest.value = prefs.getInt(_lastWeekBestKey) ?? 0;
    for (int level = 1; level <= kGameLevels; level++) {
      final int? misses = prefs.getInt(_levelMissesKey(level));
      if (misses != null) _levelMisses[level] = misses;
      final int? rounds = prefs.getInt(_levelRoundsKey(level));
      if (rounds != null) _levelRounds[level] = rounds;
    }
    _readSavedRun(prefs.getString(_savedRunKey));
    _readMemory(prefs.getString(_memoryKey));
    _rollDay();
    _rollWeek();
    refreshDue();
  }

  void _readSavedRun(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      _savedRun.value =
          SavedRun.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _savedRun.value = null;
    }
  }

  void _readMemory(String? raw) {
    _memory.clear();
    if (raw == null || raw.isEmpty) {
      _learned.value = 0;
      return;
    }
    try {
      final Map<String, dynamic> data =
          jsonDecode(raw) as Map<String, dynamic>;
      data.forEach((String reference, dynamic value) {
        final List<dynamic> pair = value as List<dynamic>;
        _memory[reference] = VerseMemoryEntry(
          box: pair[0] as int,
          due: DateTime.parse(pair[1] as String),
        );
      });
    } catch (_) {
      _memory.clear();
    }
    _learned.value = _memory.length;
  }

  int get unlockedLevel => _unlocked.value.clamp(1, kGameLevels);

  int starsFor(int level) => _stars[level] ?? 0;

  int get totalStars =>
      _stars.values.fold<int>(0, (int sum, int stars) => sum + stars);

  int get coins => _coins.value;

  /// How many days in a row the user played.
  int get dayStreak => _dayStreak.value;

  /// How many verses are in the memory book.
  int get learnedCount => _learned.value;

  /// How many learned verses are ready for review today.
  int get dueCount => _due.value;

  bool canAfford(int price) => _coins.value >= price;

  VerseMemoryEntry? memoryFor(String reference) => _memory[reference];

  /// The play data, for the missions screen and for tuning the economy.
  int get roundsPlayed => _roundsPlayed.value;
  int get hintsUsed => _hintsUsed.value;
  int get misses => _misses.value;
  int get lessonsDone => _lessonsDone.value;
  int get perfectLessons => _perfectLessons.value;
  int get bossWins => _bossWins.value;

  /// The level left open, so the path can offer to continue it.
  SavedRun? get savedRun => _savedRun.value;

  SavedRun? savedRunFor(int level) {
    final SavedRun? run = _savedRun.value;
    return run != null && run.level == level ? run : null;
  }

  Future<void> saveRun(SavedRun run) async {
    _savedRun.value = run;
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_savedRunKey, jsonEncode(run.toJson()));
  }

  Future<void> clearSavedRun() async {
    if (_savedRun.value == null) return;
    _savedRun.value = null;
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.remove(_savedRunKey);
  }

  /// The daily goal: a few rounds, a small reward, once a day.
  int get todayRounds => _todayRounds.value;
  int get dailyGoal => kDailyGoalRounds;
  bool get dailyGoalDone => _goalPaid.value;

  /// The streak freezes the user owns.
  int get freezes => _freezes.value;

  bool get canBuyFreeze =>
      _freezes.value < kMaxStreakFreezes && canAfford(kStreakFreezeCost);

  /// Buy a freeze with coins. Returns false when the purse or the pouch is
  /// full.
  Future<bool> buyStreakFreeze() async {
    if (_freezes.value >= kMaxStreakFreezes) return false;
    if (!await spend(kStreakFreezeCost)) return false;
    _freezes.value++;
    await _save();
    return true;
  }

  /// The score to beat this week: the best level score of last week.
  int get ghostScore => _lastWeekBest.value;

  /// The best level score of this week.
  int get weekBestScore => _weekBest.value;

  int missesForLevel(int level) => _levelMisses[level] ?? 0;

  int roundsForLevel(int level) => _levelRounds[level] ?? 0;

  double missRateForLevel(int level) {
    final int rounds = roundsForLevel(level);
    return rounds == 0 ? 0 : missesForLevel(level) / rounds;
  }

  /// A level with many misses gets fewer choices, so it stays fair.
  bool isLevelHard(int level) =>
      roundsForLevel(level) >= 3 && missRateForLevel(level) > 0.3;

  List<int> get hardLevels => <int>[
        for (int level = 1; level <= kGameLevels; level++)
          if (isLevelHard(level)) level,
      ];

  /// How far this week's mission has come.
  int weeklyProgress(WeeklyGoal goal) => switch (goal) {
        WeeklyGoal.rounds => _weekRounds.value,
        WeeklyGoal.stars => _weekStars.value,
        WeeklyGoal.lessons => _weekLessons.value,
        WeeklyGoal.boss => _weekBoss.value,
      };

  /// How far a lasting achievement has come.
  int achievementProgress(AchievementGoal goal) => switch (goal) {
        AchievementGoal.lessons => _lessonsDone.value,
        AchievementGoal.perfect => _perfectLessons.value,
        AchievementGoal.rounds => _roundsPlayed.value,
        AchievementGoal.verses => learnedCount,
        AchievementGoal.boss => _bossWins.value,
        AchievementGoal.streak => _dayStreak.value,
      };

  bool missionClaimed(String id) => _claimedMissions.contains(id);

  bool achievementClaimed(String id) => _claimedAchievements.contains(id);

  /// How many rewards wait for the user.
  int get claimableCount {
    int count = 0;
    for (final WeeklyMission mission in kWeeklyMissions) {
      if (!missionClaimed(mission.id) &&
          weeklyProgress(mission.kind) >= mission.goal) {
        count++;
      }
    }
    for (final Achievement achievement in kAchievements) {
      if (!achievementClaimed(achievement.id) &&
          achievementProgress(achievement.kind) >= achievement.goal) {
        count++;
      }
    }
    return count;
  }

  /// Take a finished mission. It pays once.
  Future<bool> claimWeeklyMission(WeeklyMission mission) async {
    _rollWeek();
    if (missionClaimed(mission.id)) return false;
    if (weeklyProgress(mission.kind) < mission.goal) return false;
    _claimedMissions.add(mission.id);
    _coins.value += mission.reward;
    await _save();
    return true;
  }

  /// Take a finished achievement. It pays once, for good.
  Future<bool> claimAchievement(Achievement achievement) async {
    if (achievementClaimed(achievement.id)) return false;
    if (achievementProgress(achievement.kind) < achievement.goal) {
      return false;
    }
    _claimedAchievements.add(achievement.id);
    _coins.value += achievement.reward;
    await _save();
    return true;
  }

  /// One more round won in a lesson. A path level also counts its misses, so
  /// the app can spot a level that is too hard.
  Future<void> recordRoundPlayed({int? level}) async {
    _rollWeek();
    _rollDay();
    _roundsPlayed.value++;
    _weekRounds.value++;
    _todayRounds.value++;
    if (level != null) {
      _levelRounds[level] = roundsForLevel(level) + 1;
    }
    if (!_goalPaid.value && _todayRounds.value >= kDailyGoalRounds) {
      _goalPaid.value = true;
      _coins.value += kDailyGoalCoins;
    }
    await _save();
  }

  /// One wrong try.
  Future<void> recordMissTry({int? level}) async {
    _misses.value++;
    if (level != null) {
      _levelMisses[level] = missesForLevel(level) + 1;
    }
    await _save();
  }

  /// One hint paid.
  Future<void> recordHint() async {
    _hintsUsed.value++;
    await _save();
  }

  /// A path level is finished: its stars add to this week's missions, and its
  /// score becomes the ghost to beat next week.
  Future<void> recordLessonFinished(
    int stars, {
    bool boss = false,
    int score = 0,
  }) async {
    _rollWeek();
    _lessonsDone.value++;
    _weekLessons.value++;
    _weekStars.value += stars;
    if (score > _weekBest.value) _weekBest.value = score;
    if (stars == 3) _perfectLessons.value++;
    if (boss) {
      _bossWins.value++;
      _weekBoss.value++;
    }
    await _save();
  }

  /// A new day starts at midnight: the daily goal starts again.
  void _rollDay() {
    final String key = _dayKey();
    if (_todayKey.value == key) return;
    _todayKey.value = key;
    _todayRounds.value = 0;
    _goalPaid.value = false;
  }

  /// A new week starts on Monday: the missions start again and last week's
  /// best score becomes the ghost to beat.
  void _rollWeek() {
    final String key = _weekStartKey();
    if (_weekKey.value == key) return;
    if (_weekKey.value.isNotEmpty) {
      _lastWeekBest.value = _weekBest.value;
    }
    _weekKey.value = key;
    _weekBest.value = 0;
    _weekRounds.value = 0;
    _weekStars.value = 0;
    _weekLessons.value = 0;
    _weekBoss.value = 0;
    _claimedMissions.clear();
  }

  /// Recompute the review badge. The day changes while the app is open, so the
  /// path calls this when it opens and when a lesson ends.
  void refreshDue() {
    final DateTime today = _dateOnly(DateTime.now());
    int count = 0;
    for (final MapEntry<String, VerseMemoryEntry> entry
        in _memory.entries) {
      if (!gameVersesByReference.containsKey(entry.key)) continue;
      if (!entry.value.due.isAfter(today)) count++;
    }
    _due.value = count;
  }

  /// The verses to review now, the oldest due first.
  List<GameVerse> dueReviewVerses({int limit = 8}) {
    final DateTime today = _dateOnly(DateTime.now());
    final List<MapEntry<String, VerseMemoryEntry>> due = _memory.entries
        .where((MapEntry<String, VerseMemoryEntry> entry) =>
            !entry.value.due.isAfter(today))
        .toList()
      ..sort((MapEntry<String, VerseMemoryEntry> a,
              MapEntry<String, VerseMemoryEntry> b) =>
          a.value.due.compareTo(b.value.due));
    final List<GameVerse> verses = <GameVerse>[];
    for (final MapEntry<String, VerseMemoryEntry> entry in due) {
      final GameVerse? verse = gameVersesByReference[entry.key];
      if (verse != null) verses.add(verse);
      if (verses.length >= limit) break;
    }
    return verses;
  }

  /// Every learned verse, in the order of the Bible.
  List<GameVerse> get learnedVerses {
    final List<GameVerse> verses = <GameVerse>[
      for (final String reference in _memory.keys)
        if (gameVersesByReference[reference] != null)
          gameVersesByReference[reference]!,
    ];
    verses.sort((GameVerse a, GameVerse b) {
      final List<String> partsA = a.reference.split(' ');
      final List<String> partsB = b.reference.split(' ');
      final String bookA = partsA.first;
      final String bookB = partsB.first;
      final int byBook = BibleBookOrder.getBookOrderPosition(bookA)
          .compareTo(BibleBookOrder.getBookOrderPosition(bookB));
      if (byBook != 0) return byBook;
      final List<String> numberA = partsA.last.split(':');
      final List<String> numberB = partsB.last.split(':');
      final int chapterA = int.tryParse(numberA.first) ?? 0;
      final int chapterB = int.tryParse(numberB.first) ?? 0;
      if (chapterA != chapterB) return chapterA.compareTo(chapterB);
      return (int.tryParse(numberA.last) ?? 0)
          .compareTo(int.tryParse(numberB.last) ?? 0);
    });
    return verses;
  }

  /// Add coins to the purse.
  Future<void> earn(int amount) async {
    if (amount <= 0) return;
    _coins.value += amount;
    await _save();
  }

  /// Pay a price. Returns false when the purse is too light.
  Future<bool> spend(int price) async {
    if (!canAfford(price)) return false;
    _coins.value -= price;
    await _save();
    return true;
  }

  /// The gift is there once per day.
  bool get giftAvailable => _lastGiftDay.value != _dayKey();

  /// The daily challenge pays its bonus once per day.
  bool get challengeDone => _lastChallengeDay.value == _dayKey();

  int get challengeBest => _challengeBest.value;

  /// A finished daily challenge: the bonus once, then only the best score.
  Future<void> completeChallenge(int score) async {
    if (score > _challengeBest.value) _challengeBest.value = score;
    if (!challengeDone) {
      _lastChallengeDay.value = _dayKey();
      _coins.value += kDailyChallengeCoins;
    }
    await _save();
  }

  /// Take the daily gift. Returns the coins won, or 0 when it is not available.
  Future<int> claimDailyGift() async {
    if (!giftAvailable) return 0;
    _lastGiftDay.value = _dayKey();
    _coins.value += kDailyGiftCoins;
    await _save();
    return kDailyGiftCoins;
  }

  /// Count today as a day played. A missed day starts the streak again, unless
  /// the user owns a freeze for it.
  Future<void> recordLessonDay() async {
    final DateTime now = DateTime.now();
    final String today = _dayKey(now);
    if (_lastLessonDay.value == today) return;
    final String yesterday =
        _dayKey(now.subtract(const Duration(days: 1)));
    final String dayBefore =
        _dayKey(now.subtract(const Duration(days: 2)));
    if (_lastLessonDay.value == yesterday) {
      _dayStreak.value += 1;
    } else if (_lastLessonDay.value == dayBefore && _freezes.value > 0) {
      _freezes.value--;
      _dayStreak.value += 1;
    } else {
      _dayStreak.value = 1;
    }
    _lastLessonDay.value = today;
    await _save();
  }

  /// A finished level keeps its best stars and opens the next one.
  Future<void> recordLevel(int level, int stars) async {
    if (stars > starsFor(level)) _stars[level] = stars;
    if (level >= unlockedLevel) {
      _unlocked.value = (level + 1).clamp(1, kGameLevels);
    }
    await _save();
  }

  /// A level finished: its verses enter the memory book, or move up a box.
  Future<void> recordLearnedLesson(
    List<String> references,
    int stars, {
    DateTime? now,
  }) async {
    final DateTime day = _dateOnly(now ?? DateTime.now());
    for (final String reference in references.toSet()) {
      final int box =
          nextReviewBox(_memory[reference]?.box ?? -1, stars);
      _memory[reference] = VerseMemoryEntry(
        box: box,
        due: nextReviewDue(day, box),
      );
    }
    _learned.value = _memory.length;
    refreshDue();
    await _save();
  }

  /// A review finished: each verse it showed moves up one box.
  Future<void> recordReviewLesson(
    List<String> references, {
    DateTime? now,
  }) async {
    final DateTime day = _dateOnly(now ?? DateTime.now());
    for (final String reference in references.toSet()) {
      final int box =
          nextReviewBox(_memory[reference]?.box ?? 0, 3);
      _memory[reference] = VerseMemoryEntry(
        box: box,
        due: nextReviewDue(day, box),
      );
    }
    _learned.value = _memory.length;
    refreshDue();
    await _save();
  }

  Future<void> _save() async {
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setInt(_levelKey, _unlocked.value);
    await prefs.setInt(_coinsKey, _coins.value);
    await prefs.setInt(_streakKey, _dayStreak.value);
    await prefs.setString(_lessonDayKey, _lastLessonDay.value);
    await prefs.setString(_giftDayKey, _lastGiftDay.value);
    await prefs.setString(_challengeDayKey, _lastChallengeDay.value);
    await prefs.setInt(_challengeBestKey, _challengeBest.value);
    await prefs.setInt(_roundsPlayedKey, _roundsPlayed.value);
    await prefs.setInt(_hintsUsedKey, _hintsUsed.value);
    await prefs.setInt(_missesKey, _misses.value);
    await prefs.setInt(_lessonsDoneKey, _lessonsDone.value);
    await prefs.setInt(_perfectLessonsKey, _perfectLessons.value);
    await prefs.setInt(_bossWinsKey, _bossWins.value);
    await prefs.setString(_weekKeyKey, _weekKey.value);
    await prefs.setInt(_weekRoundsKey, _weekRounds.value);
    await prefs.setInt(_weekStarsKey, _weekStars.value);
    await prefs.setInt(_weekLessonsKey, _weekLessons.value);
    await prefs.setInt(_weekBossKey, _weekBoss.value);
    await prefs.setStringList(_claimedMissionsKey, _claimedMissions.toList());
    await prefs.setStringList(
      _claimedAchievementsKey,
      _claimedAchievements.toList(),
    );
    await prefs.setString(_todayKeyKey, _todayKey.value);
    await prefs.setInt(_todayRoundsKey, _todayRounds.value);
    await prefs.setBool(_goalPaidKey, _goalPaid.value);
    await prefs.setInt(_freezesKey, _freezes.value);
    await prefs.setInt(_weekBestKey, _weekBest.value);
    await prefs.setInt(_lastWeekBestKey, _lastWeekBest.value);
    await prefs.setString(_memoryKey, _encodeMemory());
    for (final MapEntry<int, int> entry in _stars.entries) {
      await prefs.setInt(_starsKey(entry.key), entry.value);
    }
    for (final MapEntry<int, int> entry in _levelMisses.entries) {
      await prefs.setInt(_levelMissesKey(entry.key), entry.value);
    }
    for (final MapEntry<int, int> entry in _levelRounds.entries) {
      await prefs.setInt(_levelRoundsKey(entry.key), entry.value);
    }
  }

  String _encodeMemory() {
    final Map<String, List<Object>> data = <String, List<Object>>{
      for (final MapEntry<String, VerseMemoryEntry> entry
          in _memory.entries)
        entry.key: <Object>[
          entry.value.box,
          _dateKey(entry.value.due),
        ],
    };
    return jsonEncode(data);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _dateKey(DateTime date) {
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _dayKey([DateTime? date]) => _dateKey(date ?? DateTime.now());

  /// The Monday that opens the current week.
  String _weekStartKey([DateTime? date]) {
    final DateTime day = _dateOnly(date ?? DateTime.now());
    return _dateKey(day.subtract(Duration(days: day.weekday - 1)));
  }

  static const String _levelKey = 'games_path_level';
  static const String _coinsKey = 'games_coins';
  static const String _streakKey = 'games_day_streak';
  static const String _lessonDayKey = 'games_last_lesson_day';
  static const String _giftDayKey = 'games_last_gift_day';
  static const String _challengeDayKey = 'games_last_challenge_day';
  static const String _challengeBestKey = 'games_challenge_best';
  static const String _roundsPlayedKey = 'games_rounds_played';
  static const String _hintsUsedKey = 'games_hints_used';
  static const String _missesKey = 'games_misses';
  static const String _lessonsDoneKey = 'games_lessons_done';
  static const String _perfectLessonsKey = 'games_perfect_lessons';
  static const String _bossWinsKey = 'games_boss_wins';
  static const String _weekKeyKey = 'games_week_key';
  static const String _weekRoundsKey = 'games_week_rounds';
  static const String _weekStarsKey = 'games_week_stars';
  static const String _weekLessonsKey = 'games_week_lessons';
  static const String _weekBossKey = 'games_week_boss';
  static const String _claimedMissionsKey = 'games_claimed_missions';
  static const String _claimedAchievementsKey = 'games_claimed_achievements';
  static const String _savedRunKey = 'games_saved_run';
  static const String _todayKeyKey = 'games_today_key';
  static const String _todayRoundsKey = 'games_today_rounds';
  static const String _goalPaidKey = 'games_daily_goal_paid';
  static const String _freezesKey = 'games_streak_freezes';
  static const String _weekBestKey = 'games_week_best';
  static const String _lastWeekBestKey = 'games_last_week_best';
  static const String _memoryKey = 'games_memory';

  String _starsKey(int level) => 'games_path_stars_$level';
  String _levelMissesKey(int level) => 'games_level_misses_$level';
  String _levelRoundsKey(int level) => 'games_level_rounds_$level';
}

/// Save a finished level when the games section is open.
Future<void> recordLessonResult(int level, int stars) async {
  if (!Get.isRegistered<GamesController>()) return;
  await Get.find<GamesController>().recordLevel(level, stars);
}

/// Add the verses of a finished level to the memory book.
Future<void> recordLessonVerses(
  List<String> references,
  int stars,
) async {
  if (!Get.isRegistered<GamesController>()) return;
  await Get.find<GamesController>().recordLearnedLesson(references, stars);
}

/// Move the verses of a finished review up a box.
Future<void> recordReviewedVerses(List<String> references) async {
  if (!Get.isRegistered<GamesController>()) return;
  await Get.find<GamesController>().recordReviewLesson(references);
}

/// Pay into the purse when the games section is open.
Future<void> earnGameCoins(int amount) async {
  if (!Get.isRegistered<GamesController>()) return;
  await Get.find<GamesController>().earn(amount);
}
