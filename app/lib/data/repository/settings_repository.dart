import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import 'run_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

final shouldShowOnboardingProvider = FutureProvider<bool>((ref) {
  return ref.watch(settingsRepositoryProvider).shouldShowOnboarding();
});

class SettingsRepository {
  SettingsRepository(this._database, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _now;

  Stream<AppSettings> watchSettings() {
    final query = _database.select(_database.settings)
      ..where((row) => row.id.equals(1));
    return query
        .join([
          leftOuterJoin(
            _database.characterNames,
            _database.characterNames.characterId.equals('hamster'),
          ),
        ])
        .watch()
        .map((rows) {
          final row = rows.isEmpty ? null : rows.first;
          return _settingsFromRow(
            row?.readTableOrNull(_database.settings),
            row?.readTableOrNull(_database.characterNames)?.name,
          );
        });
  }

  Future<AppSettings> getSettings() async {
    return _settingsFromRow(
      await _readSettingsRow(),
      (await (_database.select(_database.characterNames)
                ..where((row) => row.characterId.equals('hamster')))
              .getSingleOrNull())
          ?.name,
    );
  }

  Future<bool> shouldShowOnboarding() async {
    final settings = await getSettings();
    return settings.onboardingCompletedAt == null;
  }

  Future<void> completeOnboarding({DateTime? completedAt}) async {
    final timestamp = (completedAt ?? _now()).toUtc().millisecondsSinceEpoch;
    await _database
        .into(_database.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(
            id: const Value<int>(1),
            onboardingCompletedAt: Value(timestamp),
          ),
        );
  }

  /// 走るキャラクターの名前を保存する。前後の空白は落とし、空なら未設定に戻す。
  Future<void> setCharacterName(
    String name, {
    String characterId = 'hamster',
  }) async {
    final trimmed = name.trim();
    await _ensureSettingsRow();
    if (trimmed.isEmpty) {
      await (_database.delete(
        _database.characterNames,
      )..where((row) => row.characterId.equals(characterId))).go();
    } else {
      await _database
          .into(_database.characterNames)
          .insertOnConflictUpdate(
            CharacterNamesCompanion.insert(
              characterId: characterId,
              name: trimmed,
            ),
          );
    }
  }

  Stream<Map<String, String>> watchCharacterNames() => _database
      .select(_database.characterNames)
      .watch()
      .map((rows) => {for (final row in rows) row.characterId: row.name});

  Future<void> selectCharacter(String characterId) async {
    await _ensureSettingsRow();
    await (_database.update(_database.settings)
          ..where((row) => row.id.equals(1)))
        .write(SettingsCompanion(selectedCharacterId: Value(characterId)));
  }

  Future<int> incrementReplayPlayCount() async {
    await _ensureSettingsRow();
    return _database.transaction(() async {
      final current = await getSettings();
      final nextCount = current.replayPlayCount + 1;
      await (_database.update(_database.settings)
            ..where((row) => row.id.equals(1)))
          .write(SettingsCompanion(replayPlayCount: Value(nextCount)));
      return nextCount;
    });
  }

  Future<void> deleteSettingsRow() async {
    await (_database.delete(
      _database.settings,
    )..where((row) => row.id.equals(1))).go();
  }

  Future<Setting?> _readSettingsRow() {
    return (_database.select(
      _database.settings,
    )..where((row) => row.id.equals(1))).getSingleOrNull();
  }

  Future<void> _ensureSettingsRow() async {
    await _database
        .into(_database.settings)
        .insert(
          SettingsCompanion.insert(id: const Value<int>(1)),
          mode: InsertMode.insertOrIgnore,
        );
  }

  static AppSettings _settingsFromRow(Setting? row, String? hamsterName) {
    return AppSettings(
      onboardingCompletedAt: row?.onboardingCompletedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row!.onboardingCompletedAt!,
              isUtc: true,
            ).toLocal(),
      replayPlayCount: row?.replayPlayCount ?? 0,
      characterName: hamsterName,
      selectedCharacterId: row?.selectedCharacterId ?? 'hamster',
    );
  }
}

class AppSettings {
  const AppSettings({
    required this.onboardingCompletedAt,
    required this.replayPlayCount,
    this.characterName,
    this.selectedCharacterId = 'hamster',
  });

  final DateTime? onboardingCompletedAt;
  final int replayPlayCount;

  /// 利用者がつけたキャラクターの名前。未設定なら null。
  final String? characterName;
  final String selectedCharacterId;
}
