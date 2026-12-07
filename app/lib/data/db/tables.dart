import 'package:drift/drift.dart';

class Runs extends Table {
  @override
  String get tableName => 'runs';

  TextColumn get id => text()();
  IntColumn get startedAt => integer().named('started_at')();
  IntColumn get finishedAt => integer().named('finished_at').nullable()();
  IntColumn get durationMs =>
      integer().named('duration_ms').withDefault(const Constant(0))();
  RealColumn get distanceM =>
      real().named('distance_m').withDefault(const Constant(0))();
  RealColumn get avgPaceSPerKm =>
      real().named('avg_pace_s_per_km').nullable()();
  TextColumn get weather => text().nullable()();
  TextColumn get thumbnailPath => text().named('thumbnail_path').nullable()();
  TextColumn get characterId =>
      text().named('character_id').withDefault(const Constant('hamster'))();
  TextColumn get status =>
      text().withDefault(const Constant(RunStatusValues.incomplete))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RoutePoints extends Table {
  @override
  String get tableName => 'route_points';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get runId => text()
      .named('run_id')
      .references(Runs, #id, onDelete: KeyAction.cascade)();
  IntColumn get seq => integer()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  RealColumn get altitude => real().nullable()();
  RealColumn get accuracyM => real().named('accuracy_m')();
  IntColumn get recordedAt => integer().named('recorded_at')();
  BoolColumn get isValid =>
      boolean().named('is_valid').withDefault(const Constant(true))();
}

class RunPolylineSimplified extends Table {
  @override
  String get tableName => 'run_polyline_simplified';

  TextColumn get runId => text()
      .named('run_id')
      .references(Runs, #id, onDelete: KeyAction.cascade)();
  TextColumn get encodedPolyline => text().named('encoded_polyline')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {runId};
}

class Badges extends Table {
  @override
  String get tableName => 'badges';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get condition => text()();
  IntColumn get sortOrder => integer().named('sort_order')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RunBadges extends Table {
  @override
  String get tableName => 'run_badges';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get runId => text()
      .named('run_id')
      .references(Runs, #id, onDelete: KeyAction.cascade)();
  TextColumn get badgeId => text()
      .named('badge_id')
      .references(Badges, #id, onDelete: KeyAction.cascade)();
  IntColumn get earnedAt => integer().named('earned_at')();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {runId, badgeId},
  ];
}

class Settings extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer().clientDefault(() => 1)();
  IntColumn get onboardingCompletedAt =>
      integer().named('onboarding_completed_at').nullable()();
  IntColumn get replayPlayCount =>
      integer().named('replay_play_count').withDefault(const Constant(0))();

  TextColumn get selectedCharacterId => text()
      .named('selected_character_id')
      .withDefault(const Constant('hamster'))();

  /// 初回に利用者がつけた、走るキャラクターの名前。未設定なら null。
  TextColumn get characterName => text().named('character_name').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class RunStatusValues {
  static const String incomplete = 'incomplete';
  static const String completed = 'completed';
}

@DataClassName('CharacterNameEntry')
class CharacterNames extends Table {
  TextColumn get characterId => text().named('character_id')();
  TextColumn get name => text()();
  @override
  Set<Column<Object>> get primaryKey => {characterId};
}
