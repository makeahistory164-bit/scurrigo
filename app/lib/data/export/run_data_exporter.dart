import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../db/tables.dart';
import '../repository/run_repository.dart';
import '../repository/settings_repository.dart';
import '../repository/user_records_repository.dart';
import '../storage/application_directory.dart';
import '../storage/run_thumbnail_generator.dart';

final runDataExporterProvider = Provider<RunDataExporter>((ref) {
  return RunDataExporter(
    database: ref.watch(appDatabaseProvider),
    applicationDirectory: ref.watch(applicationDirectoryProvider),
  );
});

enum RunExportKind { full, summary }

class RunDataExporter {
  RunDataExporter({
    required this.database,
    required this.applicationDirectory,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppDatabase database;
  final ApplicationDirectory applicationDirectory;
  final DateTime Function() _now;

  Future<RunExportFile> export(RunExportKind kind) async {
    final payload = await buildPayload(kind);
    final documentsDirectory = await applicationDirectory.documentsDirectory();
    if (!await documentsDirectory.exists()) {
      await documentsDirectory.create(recursive: true);
    }

    final fileName = _fileName(kind, _now());
    final file = File('${documentsDirectory.path}/$fileName');
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString('${encoder.convert(payload)}\n', flush: true);
    return RunExportFile(kind: kind, fileName: fileName, path: file.path);
  }

  Future<Map<String, Object?>> buildPayload(RunExportKind kind) {
    return switch (kind) {
      RunExportKind.full => _buildFullPayload(),
      RunExportKind.summary => _buildSummaryPayload(),
    };
  }

  Future<Map<String, Object?>> _buildFullPayload() async {
    final runs = await (database.select(
      database.runs,
    )..orderBy([(run) => OrderingTerm.asc(run.startedAt)])).get();
    final points =
        await (database.select(database.routePoints)..orderBy([
              (point) => OrderingTerm.asc(point.runId),
              (point) => OrderingTerm.asc(point.seq),
            ]))
            .get();
    final polylines = await database
        .select(database.runPolylineSimplified)
        .get();
    final runBadges = await (database.select(
      database.runBadges,
    )..orderBy([(badge) => OrderingTerm.asc(badge.earnedAt)])).get();
    final badges = await (database.select(
      database.badges,
    )..orderBy([(badge) => OrderingTerm.asc(badge.sortOrder)])).get();
    final settings = await _loadSettings();

    final pointsByRun = <String, List<RoutePoint>>{};
    for (final point in points) {
      pointsByRun.putIfAbsent(point.runId, () => []).add(point);
    }

    final polylineByRun = <String, RunPolylineSimplifiedData>{};
    for (final polyline in polylines) {
      polylineByRun[polyline.runId] = polyline;
    }

    final badgesByRun = <String, List<RunBadge>>{};
    for (final badge in runBadges) {
      badgesByRun.putIfAbsent(badge.runId, () => []).add(badge);
    }

    return {
      'app': 'SCURRIGO',
      'schemaVersion': database.schemaVersion,
      'exportKind': 'full',
      'exportedAt': _now().toUtc().toIso8601String(),
      'settings': {
        'onboardingCompletedAt': settings.onboardingCompletedAt
            ?.toUtc()
            .toIso8601String(),
        'replayPlayCount': settings.replayPlayCount,
        'selectedCharacterId': settings.selectedCharacterId,
      },
      'characterNames': {
        for (final row in await database.select(database.characterNames).get())
          row.characterId: row.name,
      },
      'badges': [
        for (final badge in badges)
          {
            'id': badge.id,
            'name': badge.name,
            'icon': badge.icon,
            'condition': badge.condition,
            'sortOrder': badge.sortOrder,
          },
      ],
      'runs': [
        for (final run in runs)
          {
            'id': run.id,
            'characterId': run.characterId,
            'startedAt': _iso(run.startedAt),
            'finishedAt': _nullableIso(run.finishedAt),
            'durationMs': run.durationMs,
            'distanceMeters': run.distanceM,
            'averagePaceSecondsPerKm': run.avgPaceSPerKm,
            'weather': run.weather,
            'thumbnailFileName': thumbnailFileNameOf(run.thumbnailPath),
            'status': run.status,
            'simplifiedPolyline': polylineByRun[run.id]?.encodedPolyline,
            'routePoints': [
              for (final point in pointsByRun[run.id] ?? const <RoutePoint>[])
                {
                  'seq': point.seq,
                  'lat': point.lat,
                  'lng': point.lng,
                  'altitude': point.altitude,
                  'accuracyMeters': point.accuracyM,
                  'recordedAt': _iso(point.recordedAt),
                  'isValid': point.isValid,
                },
            ],
            'badges': [
              for (final badge in badgesByRun[run.id] ?? const <RunBadge>[])
                {'id': badge.badgeId, 'earnedAt': _iso(badge.earnedAt)},
            ],
          },
      ],
    };
  }

  Future<Map<String, Object?>> _buildSummaryPayload() async {
    final runs =
        await (database.select(database.runs)
              ..where((run) => run.status.equals(RunStatusValues.completed))
              ..orderBy([(run) => OrderingTerm.asc(run.startedAt)]))
            .get();
    final runBadges = await (database.select(
      database.runBadges,
    )..orderBy([(badge) => OrderingTerm.asc(badge.earnedAt)])).get();
    final settings = await _loadSettings();
    final records = await UserRecordsRepository(database)
        .load(settings: settings);

    final badgesByRun = <String, List<RunBadge>>{};
    for (final badge in runBadges) {
      badgesByRun.putIfAbsent(badge.runId, () => []).add(badge);
    }

    return {
      'app': 'SCURRIGO',
      'schemaVersion': database.schemaVersion,
      'exportKind': 'summary',
      'exportedAt': _now().toUtc().toIso8601String(),
      'records': records.toJson(),
      'runs': [
        for (var index = 0; index < runs.length; index++)
          {
            'runNumber': index + 1,
            'characterId': runs[index].characterId,
            'startedAt': _iso(runs[index].startedAt),
            'finishedAt': _nullableIso(runs[index].finishedAt),
            'durationMs': runs[index].durationMs,
            'distanceMeters': runs[index].distanceM,
            'averagePaceSecondsPerKm': runs[index].avgPaceSPerKm,
            'weather': runs[index].weather,
            'badges': [
              for (final badge
                  in badgesByRun[runs[index].id] ?? const <RunBadge>[])
                {'id': badge.badgeId, 'earnedAt': _iso(badge.earnedAt)},
            ],
          },
      ],
    };
  }

  Future<AppSettings> _loadSettings() {
    return SettingsRepository(database).getSettings();
  }

  static String _fileName(RunExportKind kind, DateTime now) {
    final prefix = switch (kind) {
      RunExportKind.full => 'scurrigo',
      RunExportKind.summary => 'scurrigo-summary',
    };
    final year = now.year.toString().padLeft(4, '0');
    return '$prefix-$year${_two(now.month)}${_two(now.day)}-'
        '${_two(now.hour)}${_two(now.minute)}.json';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _iso(int millisecondsSinceEpoch) {
    return DateTime.fromMillisecondsSinceEpoch(
      millisecondsSinceEpoch,
      isUtc: true,
    ).toIso8601String();
  }

  static String? _nullableIso(int? millisecondsSinceEpoch) {
    return millisecondsSinceEpoch == null ? null : _iso(millisecondsSinceEpoch);
  }
}

class RunExportFile {
  const RunExportFile({
    required this.kind,
    required this.fileName,
    required this.path,
  });

  final RunExportKind kind;
  final String fileName;
  final String path;
}
