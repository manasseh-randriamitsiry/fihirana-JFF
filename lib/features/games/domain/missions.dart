/// The weekly missions and the lasting achievements.
///
/// A mission starts again each Monday, an achievement stays for good. Each one
/// pays coins once, and only when its goal is reached.
enum WeeklyGoal { rounds, stars, lessons, boss }

class WeeklyMission {
  const WeeklyMission({
    required this.id,
    required this.title,
    required this.goal,
    required this.reward,
    required this.kind,
  });

  final String id;
  final String title;
  final int goal;
  final int reward;
  final WeeklyGoal kind;
}

const List<WeeklyMission> kWeeklyMissions = <WeeklyMission>[
  WeeklyMission(
    id: 'week_rounds',
    title: 'Joue 12 manches',
    goal: 12,
    reward: 15,
    kind: WeeklyGoal.rounds,
  ),
  WeeklyMission(
    id: 'week_stars',
    title: 'Gagne 9 étoiles',
    goal: 9,
    reward: 20,
    kind: WeeklyGoal.stars,
  ),
  WeeklyMission(
    id: 'week_lessons',
    title: 'Termine 3 niveaux',
    goal: 3,
    reward: 15,
    kind: WeeklyGoal.lessons,
  ),
  WeeklyMission(
    id: 'week_boss',
    title: 'Bats un niveau défi',
    goal: 1,
    reward: 25,
    kind: WeeklyGoal.boss,
  ),
];

enum AchievementGoal { lessons, perfect, rounds, verses, boss, streak }

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.goal,
    required this.reward,
    required this.kind,
  });

  final String id;
  final String title;
  final String description;
  final int goal;
  final int reward;
  final AchievementGoal kind;
}

const List<Achievement> kAchievements = <Achievement>[
  Achievement(
    id: 'first_lesson',
    title: 'Premier pas',
    description: 'Termine ton premier niveau.',
    goal: 1,
    reward: 10,
    kind: AchievementGoal.lessons,
  ),
  Achievement(
    id: 'perfect_3',
    title: 'Sans faute',
    description: 'Termine 3 niveaux avec trois étoiles.',
    goal: 3,
    reward: 15,
    kind: AchievementGoal.perfect,
  ),
  Achievement(
    id: 'rounds_100',
    title: 'Cent manches',
    description: 'Joue 100 manches.',
    goal: 100,
    reward: 25,
    kind: AchievementGoal.rounds,
  ),
  Achievement(
    id: 'verses_20',
    title: 'Vingt versets',
    description: 'Range 20 versets dans ta collection.',
    goal: 20,
    reward: 20,
    kind: AchievementGoal.verses,
  ),
  Achievement(
    id: 'boss_first',
    title: 'Vainqueur du défi',
    description: 'Bats ton premier niveau défi.',
    goal: 1,
    reward: 20,
    kind: AchievementGoal.boss,
  ),
  Achievement(
    id: 'streak_7',
    title: 'Sept jours de suite',
    description: 'Joue 7 jours d’affilée.',
    goal: 7,
    reward: 30,
    kind: AchievementGoal.streak,
  ),
];
