import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get/get_navigation/src/root/get_material_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fihirana/core/design_system/app_theme.dart';
import 'package:fihirana/features/games/data/daily_challenge.dart';
import 'package:fihirana/features/games/data/game_verses.dart';
import 'package:fihirana/features/games/data/lesson_rounds.dart';
import 'package:fihirana/features/games/domain/boss_level.dart';
import 'package:fihirana/features/games/domain/game_economy.dart';
import 'package:fihirana/features/games/domain/game_run.dart';
import 'package:fihirana/features/games/domain/missions.dart';
import 'package:fihirana/features/games/domain/saved_run.dart';
import 'package:fihirana/features/games/domain/round_type.dart';
import 'package:fihirana/features/games/domain/verse_answer.dart';
import 'package:fihirana/features/games/domain/verse_memory.dart';
import 'package:fihirana/features/games/presentation/controllers/games_controller.dart';
import 'package:fihirana/features/games/presentation/pages/collection_screen.dart';
import 'package:fihirana/features/games/presentation/pages/games_home_screen.dart';
import 'package:fihirana/features/games/presentation/pages/lesson_screen.dart';
import 'package:fihirana/features/games/presentation/widgets/game_pieces.dart';
import 'package:fihirana/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the typed answer ignores accents, case and punctuation', () {
    expect(verseMatches('ny teninao no fanilo', 'Ny teninao no fanilo.'),
        isTrue);
    expect(verseMatches('ny  TENINAO, no fanilo!', 'Ny teninao no fanilo.'),
        isTrue);
    expect(verseMatches('ny teninao', 'Ny teninao no fanilo.'), isFalse);
    expect(normalizeVerse('Ny zanak’ondry'), 'ny zanak ondry');
  });

  test('stars and coins follow the rules', () {
    expect(starsForScore(30, 30), 3);
    expect(starsForScore(24, 30), 2);
    expect(starsForScore(10, 30), 1);
    expect(coinsForRoundStreak(1), kCoinsPerRound);
    expect(coinsForRoundStreak(4), kCoinsPerRound + 3 * kCoinsStreakBonus);
    expect(coinsForRoundStreak(60), kCoinsPerRound + kCoinsStreakCap);
    expect(lightLabel(1), '1 lumière');
    expect(lightLabel(20), '20 lumières');
  });

  test('a verse moves up a box and waits longer each time', () {
    final DateTime day = DateTime(2026, 1, 1);
    expect(nextReviewBox(-1, 3), 1);
    expect(nextReviewBox(-1, 1), 0);
    expect(nextReviewBox(2, 3), 3);
    expect(nextReviewBox(5, 3), 5);
    expect(nextReviewDue(day, 0), DateTime(2026, 1, 2));
    expect(nextReviewDue(day, 2), DateTime(2026, 1, 8));
  });

  testWidgets('a learned verse is due when its day comes', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));

    await games.recordLearnedLesson(
      <String>[gameVerses.first.reference],
      3,
      now: DateTime.now().subtract(const Duration(days: 10)),
    );
    expect(games.learnedCount, 1);
    expect(games.dueCount, 1);
    expect(games.dueReviewVerses().single.reference, gameVerses.first.reference);
    expect(games.memoryFor(gameVerses.first.reference)!.box, 1);

    await games.recordReviewLesson(<String>[gameVerses.first.reference]);
    expect(games.memoryFor(gameVerses.first.reference)!.box, 2);
    expect(games.dueCount, 0);
    expect(games.learnedVerses.single.reference, gameVerses.first.reference);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('games_memory'), contains(gameVerses.first.reference));
  });

  testWidgets('the typed recall accepts the verse and pays for it',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_coins': 100,
    });
    Get.put(GamesController());
    addTearDown(Get.reset);
    final GameVerse verse = gameVerses.first;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildFihiranaTheme(
        ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LessonScreen(
        level: 1,
        rounds: <LessonRound>[
          LessonRound(
            type: RoundType.typedRecall,
            verses: <GameVerse>[verse],
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    final Finder input = find.byType(TextField);
    await tester.ensureVisible(input);
    await tester.tap(find.text('Indice · 5'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text.trim(),
        verse.words.first);

    await tester.enterText(input, verse.text);
    await tester.pumpAndSettle();
    final Finder check = find.text('Vérifier');
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(find.text('Bravo, tu as écrit le verset.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the daily challenge pays once a day', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_coins': 50,
    });
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));
    expect(games.challengeDone, isFalse);
    await games.completeChallenge(20);
    expect(games.coins, 65);
    expect(games.challengeDone, isTrue);
    expect(games.challengeBest, 20);
    await games.completeChallenge(30);
    expect(games.coins, 65);
    expect(games.challengeBest, 30);
  });

  testWidgets('the daily challenge has a verse for every day', (WidgetTester tester) async {
    final GameVerse today = dailyChallengeVerse(DateTime(2026, 12, 14));
    final GameVerse tomorrow = dailyChallengeVerse(DateTime(2026, 12, 15));
    expect(gameVerses.map((GameVerse v) => v.reference), contains(today.reference));
    expect(today.reference, isNot(tomorrow.reference));
  });

  testWidgets('the collection lists learned verses', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_memory': '{"Jaona 14:6":[2,"2020-01-01"]}',
    });
    Get.put(GamesController());
    addTearDown(Get.reset);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildFihiranaTheme(
        ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const CollectionScreen(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Jaona 14:6'), findsOneWidget);
    expect(find.textContaining('1 verset appris'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the path opens the review of a due verse',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_memory': '{"Jaona 14:6":[0,"2020-01-01"]}',
    });
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: buildFihiranaTheme(
        ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const GamesHomeScreen(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('1 verset à revoir'), findsOneWidget);
    final Finder review = find.text('Révision');
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Commencer la révision'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a letter drops into a square case',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildFihiranaTheme(
        ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LessonScreen(
        level: 1,
        rounds: <LessonRound>[
          LessonRound(
            type: RoundType.letterScramble,
            verses: <GameVerse>[
              GameVerse(reference: 'Test 1:1', text: 'fanilo'),
            ],
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(GameEmptySlot), findsNWidgets(6));

    final Offset start =
        tester.getCenter(find.byType(GameSquareChip).first);
    final Offset target =
        tester.getCenter(find.byType(GameEmptySlot).at(1));
    final TestGesture gesture = await tester.startGesture(start);
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(GameEmptySlot), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a word drops into the answer square',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildFihiranaTheme(
        ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LessonScreen(
        level: 1,
        rounds: <LessonRound>[
          LessonRound(
            type: RoundType.wordOrder,
            verses: <GameVerse>[
              GameVerse(reference: 'Test 1:2', text: 'Ny teninao'),
            ],
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(GameEmptySlot), findsNWidgets(2));

    final Offset start = tester.getCenter(find.byType(GameChip).first);
    final Offset target =
        tester.getCenter(find.byType(GameEmptySlot).first);
    final TestGesture gesture = await tester.startGesture(start);
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(GameEmptySlot), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('a boss level adds one round and pays more', () {
    expect(isBossLevel(8), isTrue);
    expect(isBossLevel(1), isFalse);
    expect(buildLesson(1, Random(1)).length, kRoundsPerLevel);
    expect(buildLesson(8, Random(1)).length, kRoundsPerLevel + 1);
    expect(coinsForRoundStreak(1), kCoinsPerRound);
  });

  test('a saved run comes back from its JSON', () {
    final SavedRun run = SavedRun(
      level: 4,
      index: 1,
      completed: 1,
      hearts: 2,
      streak: 1,
      coins: 15,
      score: 10,
      rounds: <LessonRound>[
        LessonRound(
          type: RoundType.wordOrder,
          verses: <GameVerse>[gameVerses[0]],
        ),
        LessonRound(
          type: RoundType.fillGap,
          verses: <GameVerse>[gameVerses[1]],
        ),
      ],
    );
    final SavedRun? back = SavedRun.fromJson(
      Map<String, dynamic>.from(run.toJson()),
    );
    expect(back, isNotNull);
    expect(back!.level, 4);
    expect(back.index, 1);
    expect(back.hearts, 2);
    expect(back.rounds.length, 2);
    expect(back.rounds.first.type, RoundType.wordOrder);
    expect(back.rounds.first.verses.single.reference,
        gameVerses[0].reference);
    expect(SavedRun.fromJson(<String, dynamic>{'level': 1}), isNull);
  });

  testWidgets('a saved level waits on the path and loads again',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));
    await games.saveRun(SavedRun(
      level: 2,
      index: 1,
      completed: 1,
      hearts: 2,
      streak: 0,
      coins: 5,
      score: 10,
      rounds: <LessonRound>[
        LessonRound(
          type: RoundType.wordOrder,
          verses: <GameVerse>[gameVerses[0]],
        ),
        LessonRound(
          type: RoundType.findReference,
          verses: <GameVerse>[gameVerses[1]],
        ),
      ],
    ));
    expect(games.savedRunFor(2)?.index, 1);
    await games.clearSavedRun();
    expect(games.savedRun, isNull);

    await games.saveRun(SavedRun(
      level: 3,
      index: 0,
      completed: 0,
      hearts: 3,
      streak: 0,
      coins: 0,
      score: 0,
      rounds: <LessonRound>[
        LessonRound(
          type: RoundType.wordOrder,
          verses: <GameVerse>[gameVerses[0]],
        ),
      ],
    ));
    Get.reset();
    final GamesController again = Get.put(GamesController());
    await tester.pump(const Duration(milliseconds: 20));
    expect(again.savedRunFor(3)?.level, 3);
    expect(again.savedRunFor(2), isNull);
  });

  testWidgets('missions and successes pay once', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_coins': 20,
    });
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));

    for (int i = 0; i < 12; i++) {
      await games.recordRoundPlayed();
    }
    expect(games.weeklyProgress(WeeklyGoal.rounds), 12);
    expect(games.claimableCount, greaterThanOrEqualTo(1));
    expect(await games.claimWeeklyMission(kWeeklyMissions.first), isTrue);
    expect(games.coins, 45);
    expect(await games.claimWeeklyMission(kWeeklyMissions.first), isFalse);
    expect(games.coins, 45);

    await games.recordLessonFinished(3);
    expect(games.achievementProgress(AchievementGoal.lessons), 1);
    expect(await games.claimAchievement(kAchievements.first), isTrue);
    expect(games.coins, 55);
    expect(await games.claimAchievement(kAchievements.first), isFalse);
    expect(games.lessonsDone, 1);
    expect(games.perfectLessons, 1);
  });

  testWidgets('the daily goal pays once a day', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_coins': 20,
    });
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));
    await games.recordRoundPlayed(level: 1);
    await games.recordRoundPlayed(level: 1);
    expect(games.coins, 20);
    await games.recordRoundPlayed(level: 1);
    expect(games.todayRounds, 3);
    expect(games.dailyGoalDone, isTrue);
    expect(games.coins, 20 + kDailyGoalCoins);
    await games.recordRoundPlayed(level: 1);
    expect(games.coins, 20 + kDailyGoalCoins);
  });

  testWidgets('a hard level is spotted and a freeze can be bought',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_coins': 50,
    });
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));

    for (int i = 0; i < 3; i++) {
      await games.recordRoundPlayed(level: 6);
    }
    for (int i = 0; i < 2; i++) {
      await games.recordMissTry(level: 6);
    }
    expect(games.isLevelHard(6), isTrue);
    expect(games.hardLevels, contains(6));
    expect(games.isLevelHard(1), isFalse);

    expect(await games.buyStreakFreeze(), isTrue);
    expect(games.freezes, 1);
    expect(games.coins, 50 + kDailyGoalCoins - kStreakFreezeCost);
    expect(await games.buyStreakFreeze(), isTrue);
    expect(await games.buyStreakFreeze(), isFalse);
    expect(games.freezes, kMaxStreakFreezes);
  });

  testWidgets('a new week clears the weekly missions',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'games_week_key': '2020-01-06',
      'games_week_rounds': 7,
      'games_claimed_missions': <String>['week_rounds'],
    });
    final GamesController games = Get.put(GamesController());
    addTearDown(Get.reset);
    await tester.pump(const Duration(milliseconds: 20));
    expect(games.weeklyProgress(WeeklyGoal.rounds), 0);
    expect(games.missionClaimed('week_rounds'), isFalse);
  });
}
