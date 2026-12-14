/// Every so many levels the path puts a harder one: one round more and a
/// bigger purse at the end.
const int kBossEvery = 8;

/// True for the levels that end a group: 8, 16, 24.
bool isBossLevel(int level) => level > 0 && level % kBossEvery == 0;
