import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/geo_point.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/app_data_reset_repository.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/data/storage/run_thumbnail_generator.dart';

import '../helpers/geo_test_helpers.dart';

void main() {
  group('AppDataResetRepository', () {
    late AppDatabase database;
    late Directory tempDirectory;
    late Directory thumbnailDirectory;

    setUp(() async {
      database = AppDatabase(executor: NativeDatabase.memory());
      tempDirectory = await Directory.systemTemp.createTemp(
        'scurrigo_reset_test_',
      );
      thumbnailDirectory = Directory('${tempDirectory.path}/run_thumbnails');
      await thumbnailDirectory.create();
    });

    tearDown(() async {
      await database.close();
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('RUN・測位点・獲得バッジ・サムネイルファイル・settingsを削除する', () async {
      final thumbnail = File('${thumbnailDirectory.path}/reset-run.png');
      await thumbnail.writeAsString('thumbnail');
      final thumbnailGenerator = _StaticThumbnailGenerator(
        fileName: 'reset-run.png',
        baseDirectory: thumbnailDirectory,
      );
      final runRepository = RunRepository(
        database,
        thumbnailGenerator: thumbnailGenerator,
        now: () => DateTime.utc(2026, 1, 3),
      );
      final settingsRepository = SettingsRepository(database);

      final runId = await _completeRun(runRepository);
      await runRepository.evaluateBadgesForRun(runId);
      await settingsRepository.completeOnboarding();
      await settingsRepository.incrementReplayPlayCount();

      expect(await _count(database, 'runs'), 1);
      expect(await _count(database, 'route_points'), 2);
      expect(await _count(database, 'run_badges'), greaterThan(0));
      expect(await _count(database, 'settings'), 1);
      expect(await thumbnail.exists(), isTrue);

      await AppDataResetRepository(
        database: database,
        thumbnailGenerator: thumbnailGenerator,
      ).deleteAllData();

      expect(await _count(database, 'runs'), 0);
      expect(await _count(database, 'route_points'), 0);
      expect(await _count(database, 'run_polyline_simplified'), 0);
      expect(await _count(database, 'run_badges'), 0);
      expect(await _count(database, 'settings'), 0);
      expect(await _count(database, 'badges'), greaterThan(0));
      expect(await thumbnail.exists(), isFalse);
      expect(await settingsRepository.shouldShowOnboarding(), isTrue);
    });
  });
}

Future<int> _count(AppDatabase database, String tableName) async {
  final rows = await database
      .customSelect('SELECT COUNT(*) AS c FROM $tableName')
      .get();
  return rows.single.read<int>('c');
}

Future<String> _completeRun(RunRepository repository) async {
  final startedAt = DateTime.utc(2026, 1, 1, 9);
  final runId = await repository.createRun(
    id: 'reset-run',
    startedAt: startedAt,
  );
  final points = [
    testPoint(recordedAt: startedAt),
    testPoint(
      eastMeters: 1200,
      recordedAt: startedAt.add(const Duration(minutes: 8)),
    ),
  ];

  for (var index = 0; index < points.length; index++) {
    await repository.insertRoutePoint(
      runId: runId,
      seq: index,
      point: points[index],
      isValid: true,
    );
  }

  await repository.completeRun(
    runId: runId,
    finishedAt: startedAt.add(const Duration(minutes: 8)),
    duration: const Duration(minutes: 8),
    distanceMeters: 1200,
    validPoints: points,
    validSegments: [points],
  );
  return runId;
}

class _StaticThumbnailGenerator implements RunThumbnailGenerator {
  const _StaticThumbnailGenerator({
    required this.fileName,
    required this.baseDirectory,
  });

  final String fileName;
  final Directory baseDirectory;

  @override
  Future<String?> generate({
    required String runId,
    required List<List<GeoPoint>> segments,
  }) async {
    return fileName;
  }

  @override
  Future<Directory?> directory() async => baseDirectory;
}
