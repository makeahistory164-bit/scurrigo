class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.icon,
    required this.condition,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String icon;
  final String condition;
  final int sortOrder;

  static const first5k = BadgeDefinition(
    id: 'first5k',
    name: 'FIRST 5K',
    icon: '⭐',
    condition: '初めて5kmを達成する',
    sortOrder: 10,
  );

  static const longestAdventure = BadgeDefinition(
    id: 'longestAdventure',
    name: 'LONGEST ADVENTURE',
    icon: '👑',
    condition: '自己最長距離を更新する',
    sortOrder: 20,
  );

  static const earlyBird = BadgeDefinition(
    id: 'earlyBird',
    name: 'EARLY BIRD',
    icon: '🌅',
    condition: '04:00〜07:00 にRUNを開始する',
    sortOrder: 30,
  );

  static const rainyRun = BadgeDefinition(
    id: 'rainyRun',
    name: 'RAINY RUN',
    icon: '☔',
    condition: '雨の日として記録する',
    sortOrder: 40,
  );

  static const tenthAdventure = BadgeDefinition(
    id: 'tenthAdventure',
    name: '10th ADVENTURE',
    icon: '🐹',
    condition: '通算10回目のRUNを完了する',
    sortOrder: 50,
  );

  static const all = [
    first5k,
    longestAdventure,
    earlyBird,
    rainyRun,
    tenthAdventure,
  ];

  static BadgeDefinition byId(String id) {
    for (final definition in all) {
      if (definition.id == id) {
        return definition;
      }
    }
    throw ArgumentError.value(id, 'id', 'Unknown badge id');
  }
}
