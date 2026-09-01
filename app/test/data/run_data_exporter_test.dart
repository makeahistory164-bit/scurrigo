import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/weather/run_weather.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/export/run_data_exporter.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/storage/application_directory.dart';

import '../helpers/geo_test_helpers.dart';

void main() {
  group('RunDataExporter', () {
    late AppDatabase database;
    late Directory tempDirectory;
    late RunRepository repository;

    setUp(() async {
      database = AppDatabase(executor: NativeDatabase.memory());
      tempDirectory = await Directory.systemTemp.createTemp(
        'scurrigo_export_test_',
      );
      repository = RunRepository(database, now: () => DateTime.utc(2026, 1, 3));
    });

    tearDown(() async {
      await database.close();
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('集計のみのJSONには緯度経度のキーを一切含めない', () async {
      await _completeRunWithRoute(repository);
      final exporter = RunDataExporter(
        database: database,
        applicationDirectory: _FakeApplicationDirectory(tempDirectory),
        now: () => DateTime(2026, 9, 1, 7, 5),
      );

      final payload = await exporter.buildPayload(RunExportKind.summary);
      final forbiddenKeys = _findForbiddenCoordinateKeys(payload);

      expect(forbiddenKeys, isEmpty);
      expect(jsonEncode(payload), isNot(contains('"lat"')));
      expect(jsonEncode(payload), isNot(contains('"lng"')));
      expect(jsonEncode(payload), isNot(contains('"latitude"')));
      expect(jsonEncode(payload), isNot(contains('"longitude"')));
    });

    test('完全版のJSONには測位点を含める', () async {
      await _completeRunWithRoute(repository);
      final exporter = RunDataExporter(
        database: database,
        applicationDirectory: _FakeApplicationDirectory(tempDirectory),
      );

      final payload = await exporter.buildPayload(RunExportKind.full);
      final runs = payload['runs']! as List<Object?>;
      final run = runs.single! as Map<String, Object?>;
      final routePoints = run['routePoints']! as List<Object?>;
      final firstPoint = routePoints.first! as Map<String, Object?>;

      expect(routePoints, hasLength(2));
      expect(firstPoint['lat'], isA<double>());
      expect(firstPoint['lng'], isA<double>());
      expect(firstPoint['accuracyMeters'], 5);
    });

    test('Documents直下に指定形式のファイル名でJSONを書き出す', () async {
      await _completeRunWithRoute(repository);
      final exporter = RunDataExporter(
        database: database,
        applicationDirectory: _FakeApplicationDirectory(tempDirectory),
        now: () => DateTime(2026, 9, 1, 7, 5),
      );

      final exported = await exporter.export(RunExportKind.summary);
      final file = File('${tempDirectory.path}/${exported.fileName}');
      final decoded = jsonDecode(await file.readAsString());

      expect(exported.fileName, 'scurrigo-summary-20260901-0705.json');
      expect(await file.exists(), isTrue);
      expect(_findForbiddenCoordinateKeys(decoded), isEmpty);
    });
  });
}

Future<void> _completeRunWithRoute(RunRepository repository) async {
  final startedAt = DateTime.utc(2026, 1, 1, 9);
  final runId = await repository.createRun(
    id: 'export-run',
    startedAt: startedAt,
  );
  final points = [
    testPoint(recordedAt: startedAt),
    testPoint(
      eastMeters: 1000,
      recordedAt: startedAt.add(const Duration(minutes: 6)),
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
    finishedAt: startedAt.add(const Duration(minutes: 6)),
    duration: const Duration(minutes: 6),
    distanceMeters: 1000,
    validPoints: points,
    validSegments: [points],
  );
  await repository.updateRunWeather(runId: runId, weather: RunWeather.sunny);
  await repository.evaluateBadgesForRun(runId);
}

List<String> _findForbiddenCoordinateKeys(Object? value, [String path = r'$']) {
  const forbidden = {'lat', 'lng', 'latitude', 'longitude'};
  final found = <String>[];

  if (value is Map) {
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final childPath = '$path.$key';
      if (forbidden.contains(key)) {
        found.add(childPath);
      }
      found.addAll(_findForbiddenCoordinateKeys(entry.value, childPath));
    }
  } else if (value is Iterable) {
    var index = 0;
    for (final item in value) {
      found.addAll(_findForbiddenCoordinateKeys(item, '$path[$index]'));
      index++;
    }
  }

  return found;
}

class _FakeApplicationDirectory implements ApplicationDirectory {
  const _FakeApplicationDirectory(this.directory);

  final Directory directory;

  @override
  Future<Directory> documentsDirectory() async => directory;
}
