import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/badges/badge_definition.dart';
import '../../core/badges/badge_evaluator.dart';
import '../../core/geo/douglas_peucker.dart';
import '../../core/geo/geo_point.dart';
import '../../core/geo/polyline_codec.dart';
import '../../core/weather/run_weather.dart';
import '../db/database.dart';
import '../db/tables.dart';
import '../storage/application_directory.dart';
import '../storage/run_thumbnail_generator.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final runRepositoryProvider = Provider<RunRepository>((ref) {
  return RunRepository(
    ref.watch(appDatabaseProvider),
    thumbnailGenerator: ref.watch(runThumbnailGeneratorProvider),
  );
});

final runThumbnailGeneratorProvider = Provider<RunThumbnailGenerator>((ref) {
  return const RouteThumbnailGenerator(
    applicationDirectory: PlatformApplicationDirectory(),
  );
});

/// サムネイルの置き場所。表示側はここと保存済みファイル名を結合して解決する。
///
/// 絶対パスをDBに持たせないのは、iOSがアプリ更新でデータコンテナのパスを
/// 変えるため。保存時のパスをそのまま使うと、更新のたびに全カードの
/// サムネイルが消える。
final thumbnailDirectoryProvider = FutureProvider<Directory?>((ref) {
  return ref.watch(runThumbnailGeneratorProvider).directory();
});

final completedRunsProvider = StreamProvider<List<RunSummary>>((ref) {
  return ref.watch(runRepositoryProvider).watchCompletedRuns();
});

final earnedBadgesByRunProvider =
    StreamProvider<Map<String, List<EarnedBadge>>>((ref) {
      return ref.watch(runRepositoryProvider).watchEarnedBadgesByRun();
    });

final badgeStatesProvider = StreamProvider<List<BadgeState>>((ref) {
  return ref.watch(runRepositoryProvider).watchBadgeStates();
});

final runDetailsProvider = FutureProvider.family<RunDetails?, String>((
  ref,
  runId,
) {
  return ref.watch(runRepositoryProvider).getRunDetails(runId);
});

class RunRepository {
  RunRepository(
    this._database, {
    this.thumbnailGenerator = const NoopRunThumbnailGenerator(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const Duration _thumbnailTimeout = Duration(seconds: 2);

  final AppDatabase _database;
  final RunThumbnailGenerator thumbnailGenerator;
  final DateTime Function() _now;
  final math.Random _random = math.Random.secure();

  Future<String> createRun({
    DateTime? startedAt,
    String? id,
    String characterId = 'hamster',
  }) async {
    final runId = id ?? _createRunId();
    final start = (startedAt ?? DateTime.now()).toUtc();

    await _database
        .into(_database.runs)
        .insert(
          RunsCompanion.insert(
            id: runId,
            characterId: Value(characterId),
            startedAt: start.millisecondsSinceEpoch,
          ),
        );

    return runId;
  }

  Future<void> insertRoutePoint({
    required String runId,
    required int seq,
    required GeoPoint point,
    required bool isValid,
  }) async {
    final recordedAt = (point.recordedAt ?? DateTime.now()).toUtc();

    await _database
        .into(_database.routePoints)
        .insert(
          RoutePointsCompanion.insert(
            runId: runId,
            seq: seq,
            lat: point.latitude,
            lng: point.longitude,
            altitude: Value(point.altitude),
            accuracyM: point.accuracyMeters ?? 0,
            recordedAt: recordedAt.millisecondsSinceEpoch,
            isValid: Value(isValid),
          ),
        );
  }

  Future<void> updateRunProgress({
    required String runId,
    required Duration duration,
    required double distanceMeters,
  }) async {
    await (_database.update(
      _database.runs,
    )..where((run) => run.id.equals(runId))).write(
      RunsCompanion(
        durationMs: Value(duration.inMilliseconds),
        distanceM: Value(distanceMeters),
        avgPaceSPerKm: Value(_avgPace(duration, distanceMeters)),
      ),
    );
  }

  Future<void> completeRun({
    required String runId,
    required DateTime finishedAt,
    required Duration duration,
    required double distanceMeters,
    required List<GeoPoint> validPoints,
    List<List<GeoPoint>>? validSegments,
  }) async {
    final sourceSegments = _cleanSegments(validSegments);
    final simplifiedSegments = sourceSegments.isEmpty
        ? [DouglasPeucker.simplify(validPoints, epsilonMeters: 5)]
        : [
            for (final segment in sourceSegments)
              DouglasPeucker.simplify(segment, epsilonMeters: 5),
          ];
    final encodedPolyline = PolylineCodec.encodeSegments(simplifiedSegments);
    final thumbnailPath = await _createThumbnail(
      runId: runId,
      segments: simplifiedSegments,
    );

    await _database.transaction(() async {
      await (_database.update(
        _database.runs,
      )..where((run) => run.id.equals(runId))).write(
        RunsCompanion(
          finishedAt: Value(finishedAt.toUtc().millisecondsSinceEpoch),
          durationMs: Value(duration.inMilliseconds),
          distanceM: Value(distanceMeters),
          avgPaceSPerKm: Value(_avgPace(duration, distanceMeters)),
          thumbnailPath: Value(thumbnailPath),
          status: const Value(RunStatusValues.completed),
        ),
      );

      await (_database.delete(
        _database.runPolylineSimplified,
      )..where((row) => row.runId.equals(runId))).go();
      await _database
          .into(_database.runPolylineSimplified)
          .insert(
            RunPolylineSimplifiedCompanion.insert(
              runId: runId,
              encodedPolyline: encodedPolyline,
              updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
            ),
          );
    });
  }

  Future<void> discardRun(String runId) async {
    await deleteRun(runId);
  }

  Future<void> deleteRun(String runId) async {
    final runRow = await (_database.select(
      _database.runs,
    )..where((run) => run.id.equals(runId))).getSingleOrNull();

    await (_database.delete(
      _database.runs,
    )..where((run) => run.id.equals(runId))).go();

    await _deleteThumbnail(runRow?.thumbnailPath);
  }

  Stream<List<RunSummary>> watchCompletedRuns() {
    final query = _database.select(_database.runs)
      ..where((run) => run.status.equals(RunStatusValues.completed))
      ..orderBy([
        (run) =>
            OrderingTerm(expression: run.finishedAt, mode: OrderingMode.desc),
      ]);

    return query.watch().map((rows) => rows.map(_summaryFromRow).toList());
  }

  Future<List<RunSummary>> getIncompleteRunSummaries() async {
    final query = _database.select(_database.runs)
      ..where((run) => run.status.equals(RunStatusValues.incomplete))
      ..orderBy([(run) => OrderingTerm.asc(run.startedAt)]);
    final rows = await query.get();
    return rows.map(_summaryFromRow).toList();
  }

  Future<RunDetails?> getRunDetails(String runId) async {
    final runRow = await (_database.select(
      _database.runs,
    )..where((run) => run.id.equals(runId))).getSingleOrNull();
    if (runRow == null) {
      return null;
    }

    final pointRows =
        await (_database.select(_database.routePoints)
              ..where((point) => point.runId.equals(runId))
              ..orderBy([(point) => OrderingTerm.asc(point.seq)]))
            .get();
    final simplifiedRow = await (_database.select(
      _database.runPolylineSimplified,
    )..where((row) => row.runId.equals(runId))).getSingleOrNull();

    final routePoints = pointRows.map(_routePointFromRow).toList();
    final simplifiedSegments =
        simplifiedRow == null || simplifiedRow.encodedPolyline.isEmpty
        ? [
            routePoints
                .where((point) => point.isValid)
                .map((point) => point.point)
                .toList(),
          ]
        : PolylineCodec.decodeSegments(simplifiedRow.encodedPolyline);
    final simplifiedPoints = [
      for (final segment in simplifiedSegments) ...segment,
    ];

    return RunDetails(
      summary: _summaryFromRow(runRow),
      routePoints: routePoints,
      simplifiedPoints: simplifiedPoints,
      simplifiedSegments: simplifiedSegments,
    );
  }

  Future<RunDetails?> restoreIncompleteRun(String runId) =>
      getRunDetails(runId);

  Future<double> completedTotalDistanceMeters() async {
    final rows = await (_database.select(
      _database.runs,
    )..where((run) => run.status.equals(RunStatusValues.completed))).get();
    return rows.fold<double>(0, (sum, run) => sum + run.distanceM);
  }

  Future<List<EarnedBadge>> evaluateBadgesForRun(String runId) async {
    await _database.transaction(() async {
      final currentRow = await (_database.select(
        _database.runs,
      )..where((run) => run.id.equals(runId))).getSingleOrNull();
      if (currentRow == null ||
          currentRow.status != RunStatusValues.completed ||
          currentRow.finishedAt == null) {
        return;
      }

      final priorRows =
          await (_database.select(_database.runs)
                ..where(
                  (run) =>
                      run.status.equals(RunStatusValues.completed) &
                      run.finishedAt.isSmallerThanValue(currentRow.finishedAt!),
                )
                ..orderBy([(run) => OrderingTerm.asc(run.finishedAt)]))
              .get();
      final globalBadgeRows = await _database.select(_database.runBadges).get();
      final currentBadgeRows = await (_database.select(
        _database.runBadges,
      )..where((badge) => badge.runId.equals(runId))).get();
      final context = BadgeEvaluationContext(
        currentRun: _badgeFactsFromRow(currentRow),
        priorCompletedRuns: priorRows.map(_badgeFactsFromRow).toList(),
        globallyEarnedBadgeIds: globalBadgeRows
            .map((badge) => badge.badgeId)
            .toSet(),
        currentRunBadgeIds: currentBadgeRows
            .map((badge) => badge.badgeId)
            .toSet(),
      );
      final awards = const BadgeEvaluator().evaluate(context);
      if (awards.isEmpty) {
        return;
      }

      final earnedAt = _now().toUtc().millisecondsSinceEpoch;
      for (final award in awards) {
        await _database
            .into(_database.runBadges)
            .insert(
              RunBadgesCompanion.insert(
                runId: runId,
                badgeId: award.id,
                earnedAt: earnedAt,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });

    return getBadgesForRun(runId);
  }

  Future<List<EarnedBadge>> updateRunWeather({
    required String runId,
    required RunWeather? weather,
  }) async {
    await (_database.update(_database.runs)
          ..where((run) => run.id.equals(runId)))
        .write(RunsCompanion(weather: Value(weather?.id)));

    return evaluateBadgesForRun(runId);
  }

  Future<List<EarnedBadge>> getBadgesForRun(String runId) async {
    final rows = await (_database.select(
      _database.runBadges,
    )..where((badge) => badge.runId.equals(runId))).get();

    return _earnedBadgesFromRows(rows);
  }

  Stream<Map<String, List<EarnedBadge>>> watchEarnedBadgesByRun() {
    return _database.select(_database.runBadges).watch().map((rows) {
      final badgesByRun = <String, List<EarnedBadge>>{};
      for (final row in rows) {
        final badge = _earnedBadgeFromRow(row);
        badgesByRun.putIfAbsent(row.runId, () => []).add(badge);
      }
      for (final badges in badgesByRun.values) {
        badges.sort(_compareEarnedBadges);
      }
      return badgesByRun;
    });
  }

  Stream<List<BadgeState>> watchBadgeStates() {
    return _database.select(_database.runBadges).watch().map((rows) {
      final firstEarnedAtByBadge = <String, int>{};
      for (final row in rows) {
        final earnedAt = firstEarnedAtByBadge[row.badgeId];
        if (earnedAt == null || row.earnedAt < earnedAt) {
          firstEarnedAtByBadge[row.badgeId] = row.earnedAt;
        }
      }

      return [
        for (final definition in BadgeDefinition.all)
          BadgeState(
            definition: definition,
            earnedAt: firstEarnedAtByBadge[definition.id] == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    firstEarnedAtByBadge[definition.id]!,
                    isUtc: true,
                  ).toLocal(),
          ),
      ];
    });
  }

  String _createRunId() {
    final micros = DateTime.now().toUtc().microsecondsSinceEpoch.toRadixString(
      16,
    );
    final random = _random
        .nextInt(0x7fffffff)
        .toRadixString(16)
        .padLeft(8, '0');
    return '$micros-$random';
  }

  static double? _avgPace(Duration duration, double distanceMeters) {
    if (distanceMeters <= 0 || duration <= Duration.zero) {
      return null;
    }
    return duration.inSeconds / (distanceMeters / 1000);
  }

  Future<String?> _createThumbnail({
    required String runId,
    required List<List<GeoPoint>> segments,
  }) async {
    try {
      return await thumbnailGenerator
          .generate(runId: runId, segments: segments)
          .timeout(_thumbnailTimeout);
    } on Object {
      return null;
    }
  }

  Future<void> _deleteThumbnail(String? path) async {
    final fileName = thumbnailFileNameOf(path);
    if (fileName == null) {
      return;
    }

    try {
      final directory = await thumbnailGenerator.directory();
      if (directory == null) {
        return;
      }
      final file = File('${directory.path}/$fileName');
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // RUN削除の完了を優先し、画像ファイル削除の失敗はUIへ波及させない。
    }
  }

  static List<List<GeoPoint>> _cleanSegments(List<List<GeoPoint>>? segments) {
    if (segments == null) {
      return const [];
    }

    return [
      for (final segment in segments)
        if (segment.isNotEmpty) List<GeoPoint>.unmodifiable(segment),
    ];
  }

  static RunSummary _summaryFromRow(Run row) {
    return RunSummary(
      id: row.id,
      characterId: row.characterId,
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        row.startedAt,
        isUtc: true,
      ).toLocal(),
      finishedAt: row.finishedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row.finishedAt!,
              isUtc: true,
            ).toLocal(),
      duration: Duration(milliseconds: row.durationMs),
      distanceMeters: row.distanceM,
      avgPaceSecondsPerKm: row.avgPaceSPerKm,
      weather: row.weather,
      thumbnailPath: row.thumbnailPath,
      status: row.status,
    );
  }

  static RunRoutePoint _routePointFromRow(RoutePoint row) {
    return RunRoutePoint(
      seq: row.seq,
      point: GeoPoint(
        latitude: row.lat,
        longitude: row.lng,
        altitude: row.altitude,
        accuracyMeters: row.accuracyM,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(
          row.recordedAt,
          isUtc: true,
        ).toLocal(),
      ),
      isValid: row.isValid,
    );
  }

  static BadgeRunFacts _badgeFactsFromRow(Run row) {
    return BadgeRunFacts(
      runId: row.id,
      startedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        row.startedAt,
        isUtc: true,
      ),
      distanceMeters: row.distanceM,
      weather: RunWeather.fromId(row.weather),
    );
  }

  static List<EarnedBadge> _earnedBadgesFromRows(List<RunBadge> rows) {
    final badges = rows.map(_earnedBadgeFromRow).toList();
    badges.sort(_compareEarnedBadges);
    return badges;
  }

  static EarnedBadge _earnedBadgeFromRow(RunBadge row) {
    return EarnedBadge(
      definition: BadgeDefinition.byId(row.badgeId),
      earnedAt: DateTime.fromMillisecondsSinceEpoch(
        row.earnedAt,
        isUtc: true,
      ).toLocal(),
    );
  }

  static int _compareEarnedBadges(EarnedBadge a, EarnedBadge b) {
    final byOrder = a.definition.sortOrder.compareTo(b.definition.sortOrder);
    if (byOrder != 0) {
      return byOrder;
    }
    return a.earnedAt.compareTo(b.earnedAt);
  }
}

class RunSummary {
  const RunSummary({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.duration,
    required this.distanceMeters,
    required this.avgPaceSecondsPerKm,
    required this.weather,
    required this.thumbnailPath,
    required this.status,
    this.characterId = 'hamster',
  });

  final String id;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final Duration duration;
  final double distanceMeters;
  final double? avgPaceSecondsPerKm;
  final String? weather;
  final String? thumbnailPath;
  final String status;
  final String characterId;

  bool get isShortRun =>
      distanceMeters <= 0 || duration < const Duration(seconds: 30);

  RunWeather? get runWeather => RunWeather.fromId(weather);
}

class RunRoutePoint {
  const RunRoutePoint({
    required this.seq,
    required this.point,
    required this.isValid,
  });

  final int seq;
  final GeoPoint point;
  final bool isValid;
}

class RunDetails {
  const RunDetails({
    required this.summary,
    required this.routePoints,
    required this.simplifiedPoints,
    required this.simplifiedSegments,
  });

  final RunSummary summary;
  final List<RunRoutePoint> routePoints;
  final List<GeoPoint> simplifiedPoints;
  final List<List<GeoPoint>> simplifiedSegments;

  List<GeoPoint> get validPoints => [
    for (final routePoint in routePoints)
      if (routePoint.isValid) routePoint.point,
  ];
}

class EarnedBadge {
  const EarnedBadge({required this.definition, required this.earnedAt});

  final BadgeDefinition definition;
  final DateTime earnedAt;
}

class BadgeState {
  const BadgeState({required this.definition, required this.earnedAt});

  final BadgeDefinition definition;
  final DateTime? earnedAt;

  bool get isEarned => earnedAt != null;
}
