import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/db/tables.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/data/repository/user_records_repository.dart';

void main() {
  group('UserRecordsRepository', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase(executor: NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    test('総RUN数、累計距離、初回RUN日、2回目、再生回数を集計する', () async {
      final repository = UserRecordsRepository(database);
      final settings = const AppSettings(
        onboardingCompletedAt: null,
        replayPlayCount: 3,
      );

      await _insertCompletedRun(
        database,
        id: 'run-1',
        startedAt: DateTime.utc(2026, 1, 1, 9),
        distanceMeters: 1200,
      );
      await _insertCompletedRun(
        database,
        id: 'run-2',
        startedAt: DateTime.utc(2026, 1, 3, 9),
        distanceMeters: 3400,
      );

      final records = await repository.load(settings: settings);

      expect(records.totalRunCount, 2);
      expect(records.totalDistanceMeters, 4600);
      expect(records.firstRunDate, DateTime.utc(2026, 1, 1, 9).toLocal());
      expect(records.hasSecondRun, isTrue);
      expect(records.reranWithinSevenDays, isTrue);
      expect(records.replayPlayCount, 3);
    });

    test('初回から7日ちょうどの再RUNは7日以内として扱う', () async {
      final repository = UserRecordsRepository(database);
      final settings = const AppSettings(
        onboardingCompletedAt: null,
        replayPlayCount: 0,
      );

      await _insertCompletedRun(
        database,
        id: 'run-1',
        startedAt: DateTime.utc(2026, 1, 1),
      );
      await _insertCompletedRun(
        database,
        id: 'run-2',
        startedAt: DateTime.utc(2026, 1, 8),
      );

      final records = await repository.load(settings: settings);

      expect(records.reranWithinSevenDays, isTrue);
    });

    test('初回から7日を1ミリ秒超えた再RUNは7日以内ではない', () async {
      final repository = UserRecordsRepository(database);
      final settings = const AppSettings(
        onboardingCompletedAt: null,
        replayPlayCount: 0,
      );

      await _insertCompletedRun(
        database,
        id: 'run-1',
        startedAt: DateTime.utc(2026, 1, 1),
      );
      await _insertCompletedRun(
        database,
        id: 'run-2',
        startedAt: DateTime.utc(
          2026,
          1,
          8,
        ).add(const Duration(milliseconds: 1)),
      );

      final records = await repository.load(settings: settings);

      expect(records.reranWithinSevenDays, isFalse);
    });
  });
}

Future<void> _insertCompletedRun(
  AppDatabase database, {
  required String id,
  required DateTime startedAt,
  double distanceMeters = 1000,
}) async {
  await database
      .into(database.runs)
      .insert(
        RunsCompanion.insert(
          id: id,
          startedAt: startedAt.millisecondsSinceEpoch,
          finishedAt: Value(
            startedAt.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
          ),
          durationMs: const Value(600000),
          distanceM: Value(distanceMeters),
          status: const Value(RunStatusValues.completed),
        ),
      );
}
