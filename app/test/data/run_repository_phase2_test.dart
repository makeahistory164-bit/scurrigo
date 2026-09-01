import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/badges/badge_definition.dart';
import 'package:scurrigo/core/geo/geo_point.dart';
import 'package:scurrigo/core/weather/run_weather.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/storage/run_thumbnail_generator.dart';

import '../helpers/geo_test_helpers.dart';

void main() {
  group('RunRepository Phase 2', () {
    late AppDatabase database;
    late Directory tempDirectory;

    setUp(() async {
      database = AppDatabase(executor: NativeDatabase.memory());
      tempDirectory = await Directory.systemTemp.createTemp(
        'scurrigo_repository_test_',
      );
    });

    tearDown(() async {
      await database.close();
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('RUN削除で関連行とサムネイルを消し、他RUNのバッジには触れない', () async {
      final thumbnail = File('${tempDirectory.path}/run-a.png');
      await thumbnail.writeAsString('thumbnail');
      final repository = RunRepository(
        database,
        thumbnailGenerator: _StaticThumbnailGenerator(const {
          'run-a': 'run-a.png',
        }, tempDirectory),
        now: _fixedNow,
      );

      final runA = await _completeRun(
        repository,
        id: 'run-a',
        startedAt: DateTime.utc(2026, 1, 1, 12),
        distanceMeters: 5000,
      );
      await repository.evaluateBadgesForRun(runA);
      final runB = await _completeRun(
        repository,
        id: 'run-b',
        startedAt: DateTime.utc(2026, 1, 2, 12),
        distanceMeters: 6000,
      );
      await repository.evaluateBadgesForRun(runB);

      expect(await thumbnail.exists(), isTrue);
      expect(await _routePointCount(database, runA), greaterThan(0));
      expect(await _polylineExists(database, runA), isTrue);
      expect(await _runBadgeIds(database, runA), isNotEmpty);
      expect(await _runBadgeIds(database, runB), contains('longestAdventure'));

      await repository.deleteRun(runA);

      expect(await _runExists(database, runA), isFalse);
      expect(await _routePointCount(database, runA), 0);
      expect(await _polylineExists(database, runA), isFalse);
      expect(await _runBadgeIds(database, runA), isEmpty);
      expect(await thumbnail.exists(), isFalse);
      expect(await _runExists(database, runB), isTrue);
      expect(await _runBadgeIds(database, runB), contains('longestAdventure'));
    });

    test('天気を後からrainyにするとrainyRunを追加し既存バッジを重複させない', () async {
      final repository = RunRepository(database, now: _fixedNow);
      final runId = await _completeRun(
        repository,
        id: 'rainy-test',
        startedAt: DateTime.utc(2026, 1, 1, 12),
        distanceMeters: 5000,
      );

      final initialBadges = await repository.evaluateBadgesForRun(runId);
      expect(initialBadges.ids, contains(BadgeDefinition.first5k.id));
      expect(initialBadges.ids, contains(BadgeDefinition.longestAdventure.id));
      expect(initialBadges.ids, isNot(contains(BadgeDefinition.rainyRun.id)));

      final afterWeather = await repository.updateRunWeather(
        runId: runId,
        weather: RunWeather.rainy,
      );
      expect(afterWeather.ids, contains(BadgeDefinition.rainyRun.id));
      expect(afterWeather.ids.where((id) => id == 'first5k'), hasLength(1));
      expect(
        afterWeather.ids.where((id) => id == 'longestAdventure'),
        hasLength(1),
      );
      expect(afterWeather.ids.where((id) => id == 'rainyRun'), hasLength(1));

      await repository.updateRunWeather(
        runId: runId,
        weather: RunWeather.rainy,
      );

      final persistedBadgeIds = await _runBadgeIds(database, runId);
      expect(persistedBadgeIds.where((id) => id == 'first5k'), hasLength(1));
      expect(
        persistedBadgeIds.where((id) => id == 'longestAdventure'),
        hasLength(1),
      );
      expect(persistedBadgeIds.where((id) => id == 'rainyRun'), hasLength(1));

      final details = await repository.getRunDetails(runId);
      expect(details!.summary.runWeather, RunWeather.rainy);
    });

    test('DB再オープン時のバッジ定義シードで獲得履歴を消さない', () async {
      await database.close();
      final databaseFile = File('${tempDirectory.path}/scurrigo.sqlite');
      final firstDatabase = AppDatabase(executor: NativeDatabase(databaseFile));
      database = firstDatabase;
      final firstRepository = RunRepository(firstDatabase, now: _fixedNow);
      final runId = await _completeRun(
        firstRepository,
        id: 'persisted-badge-test',
        startedAt: DateTime.utc(2026, 1, 1, 12),
        distanceMeters: 5000,
      );
      await firstRepository.evaluateBadgesForRun(runId);
      expect(
        await _runBadgeIds(firstDatabase, runId),
        contains(BadgeDefinition.first5k.id),
      );
      await firstDatabase.close();

      final secondDatabase = AppDatabase(
        executor: NativeDatabase(databaseFile),
      );
      database = secondDatabase;

      expect(
        await _runBadgeIds(secondDatabase, runId),
        contains(BadgeDefinition.first5k.id),
      );
    });
  });
}

Future<bool> _runExists(AppDatabase database, String runId) async {
  final row = await (database.select(
    database.runs,
  )..where((run) => run.id.equals(runId))).getSingleOrNull();
  return row != null;
}

Future<int> _routePointCount(AppDatabase database, String runId) async {
  final rows = await (database.select(
    database.routePoints,
  )..where((point) => point.runId.equals(runId))).get();
  return rows.length;
}

Future<bool> _polylineExists(AppDatabase database, String runId) async {
  final row = await (database.select(
    database.runPolylineSimplified,
  )..where((polyline) => polyline.runId.equals(runId))).getSingleOrNull();
  return row != null;
}

Future<List<String>> _runBadgeIds(AppDatabase database, String runId) async {
  final rows = await (database.select(
    database.runBadges,
  )..where((badge) => badge.runId.equals(runId))).get();
  return rows.map((badge) => badge.badgeId).toList();
}

extension on List<EarnedBadge> {
  List<String> get ids => map((badge) => badge.definition.id).toList();
}

Future<String> _completeRun(
  RunRepository repository, {
  required String id,
  required DateTime startedAt,
  required double distanceMeters,
}) async {
  final runId = await repository.createRun(id: id, startedAt: startedAt);
  final points = [
    testPoint(recordedAt: startedAt),
    testPoint(
      eastMeters: distanceMeters,
      recordedAt: startedAt.add(const Duration(minutes: 30)),
    ),
  ];

  for (var i = 0; i < points.length; i++) {
    await repository.insertRoutePoint(
      runId: runId,
      seq: i,
      point: points[i],
      isValid: true,
    );
  }

  await repository.completeRun(
    runId: runId,
    finishedAt: startedAt.add(const Duration(minutes: 30)),
    duration: const Duration(minutes: 30),
    distanceMeters: distanceMeters,
    validPoints: points,
    validSegments: [points],
  );

  return runId;
}

DateTime _fixedNow() => DateTime.utc(2026, 1, 3);

class _StaticThumbnailGenerator implements RunThumbnailGenerator {
  const _StaticThumbnailGenerator(this.fileNamesByRunId, this.baseDirectory);

  final Map<String, String> fileNamesByRunId;
  final Directory baseDirectory;

  @override
  Future<String?> generate({
    required String runId,
    required List<List<GeoPoint>> segments,
  }) async {
    return fileNamesByRunId[runId];
  }

  @override
  Future<Directory?> directory() async => baseDirectory;
}
