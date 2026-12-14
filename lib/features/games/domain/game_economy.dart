/// The currency of the path: light, won by learning and spent to see a hint.
const String kCurrencyOne = 'lumière';
const String kCurrencyMany = 'lumières';

/// A number with its currency: "1 lumière", "20 lumières".
String lightLabel(int amount) =>
    '$amount ${amount.abs() == 1 ? kCurrencyOne : kCurrencyMany}';

/// The economy of the path: what a round, a level and a gift pay, and what a
/// hint costs.
const int kCoinsPerRound = 5;
const int kCoinsStreakBonus = 2;
const int kCoinsStreakCap = 10;
const int kCoinsLevelBonus = 10;
const int kCoinsThreeStarBonus = 10;
const int kCoinsBossBonus = 25;
const int kHintCost = 5;
const int kRefillCost = 20;
const int kHeartsPerLevel = 3;
const int kDailyGiftCoins = 20;
const int kDailyChallengeCoins = 15;
const int kStarterCoins = 20;
const int kDailyGoalRounds = 3;
const int kDailyGoalCoins = 10;
const int kStreakFreezeCost = 20;
const int kMaxStreakFreezes = 2;

/// One solved round in this many pays double: the golden surprise.
const int kGoldenBonusChance = 8;

/// What one solved round pays, before the level bonus.
int coinsForRoundStreak(int streak) {
  final int bonus = (streak - 1) * kCoinsStreakBonus;
  return kCoinsPerRound + (bonus < 0 ? 0 : (bonus > kCoinsStreakCap ? kCoinsStreakCap : bonus));
}
