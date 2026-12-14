import 'package:fihirana/features/games/data/game_verses.dart';

/// One round of the path. Every level mixes several of them.
enum RoundType {
  wordOrder,
  fillGap,
  findReference,
  letterScramble,
  pairs,
  typedRecall,
}

/// The order the rounds rotate through, level after level.
const List<RoundType> kRoundCycle = <RoundType>[
  RoundType.wordOrder,
  RoundType.fillGap,
  RoundType.findReference,
  RoundType.letterScramble,
  RoundType.pairs,
  RoundType.typedRecall,
];

/// The rounds of one level: three different games, shifted by one each level,
/// so two levels never open the same way.
List<RoundType> roundTypesForLevel(int level) {
  return <RoundType>[
    for (int i = 0; i < kRoundsPerLevel; i++)
      kRoundCycle[(level - 1 + i) % kRoundCycle.length],
  ];
}

extension RoundTypeText on RoundType {
  String get title => switch (this) {
        RoundType.wordOrder => 'Ordre des mots',
        RoundType.fillGap => 'Mot manquant',
        RoundType.findReference => 'Quel verset ?',
        RoundType.letterScramble => 'Lettres mélangées',
        RoundType.pairs => 'Paires',
        RoundType.typedRecall => 'Rappel écrit',
      };
}
