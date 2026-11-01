import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';

void main() {
  group('AppDatabase migration', () {
    late Directory tempDirectory;

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp(
        'scurrigo_migration_test_',
      );
    });

    tearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('v2から最新へ上げても既存RUN・測位点・獲得バッジ・thumbnail_pathを失わない', () async {
      final databaseFile = File('${tempDirectory.path}/legacy-v2.sqlite');
      final database = AppDatabase(
        executor: NativeDatabase(
          databaseFile,
          setup: (rawDatabase) {
            rawDatabase
              ..execute('PRAGMA foreign_keys = ON')
              ..execute('''
CREATE TABLE runs (
  id TEXT NOT NULL PRIMARY KEY,
  started_at INTEGER NOT NULL,
  finished_at INTEGER NULL,
  duration_ms INTEGER NOT NULL DEFAULT 0,
  distance_m REAL NOT NULL DEFAULT 0,
  avg_pace_s_per_km REAL NULL,
  weather TEXT NULL,
  thumbnail_path TEXT NULL,
  status TEXT NOT NULL DEFAULT 'incomplete'
)
''')
              ..execute('''
CREATE TABLE route_points (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  run_id TEXT NOT NULL REFERENCES runs (id) ON DELETE CASCADE,
  seq INTEGER NOT NULL,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  altitude REAL NULL,
  accuracy_m REAL NOT NULL,
  recorded_at INTEGER NOT NULL,
  is_valid INTEGER NOT NULL DEFAULT 1
)
''')
              ..execute('''
CREATE TABLE run_polyline_simplified (
  run_id TEXT NOT NULL PRIMARY KEY REFERENCES runs (id) ON DELETE CASCADE,
  encoded_polyline TEXT NOT NULL,
  updated_at INTEGER NOT NULL
)
''')
              ..execute('''
CREATE TABLE badges (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  icon TEXT NOT NULL,
  condition TEXT NOT NULL,
  sort_order INTEGER NOT NULL
)
''')
              ..execute('''
CREATE TABLE run_badges (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  run_id TEXT NOT NULL REFERENCES runs (id) ON DELETE CASCADE,
  badge_id TEXT NOT NULL REFERENCES badges (id) ON DELETE CASCADE,
  earned_at INTEGER NOT NULL,
  UNIQUE (run_id, badge_id)
)
''')
              ..execute('''
INSERT INTO runs (
  id,
  started_at,
  finished_at,
  duration_ms,
  distance_m,
  avg_pace_s_per_km,
  weather,
  thumbnail_path,
  status
) VALUES (
  'legacy-run',
  1767225600000,
  1767227400000,
  1800000,
  5000.0,
  360.0,
  'rainy',
  'legacy-thumb.png',
  'completed'
)
''')
              ..execute('''
INSERT INTO route_points (
  run_id,
  seq,
  lat,
  lng,
  altitude,
  accuracy_m,
  recorded_at,
  is_valid
) VALUES
  ('legacy-run', 0, 35.0, 139.0, 12.0, 5.0, 1767225600000, 1),
  ('legacy-run', 1, 35.001, 139.001, 13.0, 5.0, 1767225660000, 1)
''')
              ..execute('''
INSERT INTO run_polyline_simplified (
  run_id,
  encoded_polyline,
  updated_at
) VALUES (
  'legacy-run',
  '',
  1767227400000
)
''')
              ..execute('''
INSERT INTO badges (
  id,
  name,
  icon,
  condition,
  sort_order
) VALUES (
  'first5k',
  'FIRST 5K',
  'star',
  '初めて5km達成',
  10
)
''')
              ..execute('''
INSERT INTO run_badges (
  run_id,
  badge_id,
  earned_at
) VALUES (
  'legacy-run',
  'first5k',
  1767227400000
)
''')
              ..execute('PRAGMA user_version = 2');
          },
        ),
      );
      addTearDown(database.close);

      final details = await RunRepository(database).getRunDetails('legacy-run');
      final settingsRows = await database.select(database.settings).get();
      final runBadgeRows = await database.select(database.runBadges).get();
      final polylineRows = await database
          .select(database.runPolylineSimplified)
          .get();

      expect(database.schemaVersion, 5);
      expect(settingsRows.single.characterName, isNull);
      expect(settingsRows, hasLength(1));
      expect(settingsRows.single.id, 1);
      expect(settingsRows.single.replayPlayCount, 0);
      expect(details, isNotNull);
      expect(details!.summary.thumbnailPath, 'legacy-thumb.png');
      expect(details.summary.weather, 'rainy');
      expect(details.routePoints, hasLength(2));
      expect(details.routePoints.first.point.latitude, 35.0);
      expect(details.simplifiedSegments.single, isNotEmpty);
      expect(polylineRows.single.runId, 'legacy-run');
      expect(runBadgeRows.single.badgeId, 'first5k');
    });

    test('v3からv4へ上げると、既存の設定を保ったまま名前の列が増える', () async {
      final databaseFile = File('${tempDirectory.path}/legacy-v3.sqlite');
      final database = AppDatabase(
        executor: NativeDatabase(
          databaseFile,
          setup: (rawDatabase) {
            rawDatabase
              ..execute('''CREATE TABLE runs (
                id TEXT NOT NULL PRIMARY KEY, started_at INTEGER NOT NULL,
                finished_at INTEGER NULL, duration_ms INTEGER NOT NULL DEFAULT 0,
                distance_m REAL NOT NULL DEFAULT 0, avg_pace_s_per_km REAL NULL,
                weather TEXT NULL, thumbnail_path TEXT NULL,
                status TEXT NOT NULL DEFAULT 'incomplete')''')
              ..execute('''
CREATE TABLE badges (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  icon TEXT NOT NULL,
  condition TEXT NOT NULL,
  sort_order INTEGER NOT NULL
)
''')
              ..execute('''
CREATE TABLE settings (
  id INTEGER NOT NULL PRIMARY KEY,
  onboarding_completed_at INTEGER NULL,
  replay_play_count INTEGER NOT NULL DEFAULT 0
)
''')
              ..execute(
                'INSERT INTO settings (id, onboarding_completed_at, '
                'replay_play_count) VALUES (1, 1767225600000, 7)',
              )
              ..execute('PRAGMA user_version = 3');
          },
        ),
      );
      addTearDown(database.close);

      final row = await database.select(database.settings).getSingle();

      expect(row.onboardingCompletedAt, 1767225600000);
      expect(row.replayPlayCount, 7);
      expect(row.characterName, isNull);
    });
  });
}
