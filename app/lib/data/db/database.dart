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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
    : super(executor ?? driftDatabase(name: 'scurrigo'));

  @override
  int get schemaVersion => 4;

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
