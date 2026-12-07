import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/badges/badge_definition.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Runs,
    RoutePoints,
    RunPolylineSimplified,
    Badges,
    RunBadges,
    Settings,
    CharacterNames,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
    : super(executor ?? driftDatabase(name: 'scurrigo'));

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(badges);
        await migrator.createTable(runBadges);
      }
      if (from < 3) {
        // v3 未満では settings を今の定義（character_name 込み）で作る。
        await migrator.createTable(settings);
      } else if (from < 4) {
        await migrator.addColumn(settings, settings.characterName);
      }
      if (from < 5) {
        await migrator.addColumn(runs, runs.characterId);
        if (from >= 3) {
          await migrator.addColumn(settings, settings.selectedCharacterId);
        }
        await migrator.createTable(characterNames);
        await customStatement(
          "INSERT OR IGNORE INTO character_names (character_id, name) SELECT 'hamster', character_name FROM settings WHERE id = 1 AND character_name IS NOT NULL",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _seedBadges();
      await _seedSettings();
    },
  );

  Future<void> _seedBadges() async {
    await batch((batch) {
      for (final badge in BadgeDefinition.all) {
        batch.insert(
          badges,
          BadgesCompanion.insert(
            id: badge.id,
            name: badge.name,
            icon: badge.icon,
            condition: badge.condition,
            sortOrder: badge.sortOrder,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  }

  Future<void> _seedSettings() async {
    await into(settings).insert(
      SettingsCompanion.insert(id: const Value<int>(1)),
      mode: InsertMode.insertOrIgnore,
    );
  }
}
