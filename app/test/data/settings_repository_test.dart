import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';

void main() {
  group('SettingsRepository', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase(executor: NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    test('オンボーディング未完了なら表示し、完了後は表示しない', () async {
      final completedAt = DateTime.utc(2026, 9, 1, 12, 34);
      final repository = SettingsRepository(database, now: () => completedAt);

      expect(await repository.shouldShowOnboarding(), isTrue);

      await repository.completeOnboarding();

      expect(await repository.shouldShowOnboarding(), isFalse);
      final settings = await repository.getSettings();
      expect(settings.onboardingCompletedAt, completedAt.toLocal());
    });

    test('RUN REPLAY再生回数は再生のたびに1ずつ増える', () async {
      final repository = SettingsRepository(database);

      expect((await repository.getSettings()).replayPlayCount, 0);
      expect(await repository.incrementReplayPlayCount(), 1);
      expect(await repository.incrementReplayPlayCount(), 2);
      expect((await repository.getSettings()).replayPlayCount, 2);
    });

    test('settings行が削除済みでも再生回数を増やすと復旧する', () async {
      final repository = SettingsRepository(database);

      await repository.deleteSettingsRow();

      expect(await repository.shouldShowOnboarding(), isTrue);
      expect(await repository.incrementReplayPlayCount(), 1);
      final rows = await database.select(database.settings).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, 1);
      expect(rows.single.replayPlayCount, 1);
    });
  });
}
