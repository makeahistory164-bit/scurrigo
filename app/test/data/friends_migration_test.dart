import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/data/repository/run_repository.dart';

void main() {
  test('v4→v5で旧名をコピーし、過去RUNと選択値をhamsterにする', () async {
    final database = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''CREATE TABLE settings (
        id INTEGER NOT NULL PRIMARY KEY,
        onboarding_completed_at INTEGER NULL,
        replay_play_count INTEGER NOT NULL DEFAULT 0,
        character_name TEXT NULL)''');
          raw.execute("INSERT INTO settings VALUES (1, 1234, 7, 'もち')");
          raw.execute('''CREATE TABLE runs (
        id TEXT NOT NULL PRIMARY KEY, started_at INTEGER NOT NULL,
        finished_at INTEGER NULL, duration_ms INTEGER NOT NULL DEFAULT 0,
        distance_m REAL NOT NULL DEFAULT 0, avg_pace_s_per_km REAL NULL,
        weather TEXT NULL, thumbnail_path TEXT NULL,
        status TEXT NOT NULL DEFAULT 'incomplete')''');
          raw.execute("INSERT INTO runs (id, started_at) VALUES ('old', 1234)");
          raw.execute(
            '''CREATE TABLE badges (
        id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL,
        icon TEXT NOT NULL, condition TEXT NOT NULL, sort_order INTEGER NOT NULL)''',
          );
          // getRunDetailsが使う、v4で存在するテーブル。
          raw.execute('''CREATE TABLE route_points (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, run_id TEXT NOT NULL,
        seq INTEGER NOT NULL, lat REAL NOT NULL, lng REAL NOT NULL,
        altitude REAL NULL, accuracy_m REAL NOT NULL, recorded_at INTEGER NOT NULL,
        is_valid INTEGER NOT NULL DEFAULT 1)''');
          raw.execute(
            '''CREATE TABLE run_polyline_simplified (
        run_id TEXT NOT NULL PRIMARY KEY, encoded_polyline TEXT NOT NULL, updated_at INTEGER NOT NULL)''',
          );
          raw.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(database.close);
    final repository = SettingsRepository(database);
    final settings = await repository.getSettings();
    expect(database.schemaVersion, 5);
    expect(settings.characterName, 'もち');
    expect(settings.selectedCharacterId, 'hamster');
    expect(settings.replayPlayCount, 7);
    expect(
      (await RunRepository(database).getRunDetails('old'))!.summary.characterId,
      'hamster',
    );
    await repository.setCharacterName('くるみ', characterId: 'squirrel');
    await repository.setCharacterName('ころ');
    expect(await repository.watchCharacterNames().first, {
      'hamster': 'ころ',
      'squirrel': 'くるみ',
    });
    // 旧列は移行時だけ読む。以後の変更で書き換えない。
    expect(
      (await database.select(database.settings).getSingle()).characterName,
      'もち',
    );
  });
}
