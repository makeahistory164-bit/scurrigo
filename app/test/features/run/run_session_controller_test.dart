import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/geo_point.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/run/location_service.dart';
import 'package:scurrigo/features/run/run_session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('RunSessionController', () {
    test('FINISH時に位置情報の購読をcancelする', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          locationServiceProvider.overrideWithValue(locationService),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);

      expect(await controller.start(), LocationReadiness.ready);
      // RUN START 後はカウントダウンを挟む。ここでは計測後の挙動を見るので飛ばす。
      await controller.skipCountdown();
      locationService.add(
        RunLocation(
          latitude: 35,
          longitude: 139,
          accuracyMeters: 5,
          recordedAt: DateTime.utc(2026),
        ),
      );

      final details = await controller.finish(saveRun: true);

      expect(details, isNotNull);
      expect(locationService.cancelCount, 1);
    });

    test('cancelが永久に完了しなくてもFINISHは完了してRUNを保存する', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _NeverCompletingCancelLocationService();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          locationServiceProvider.overrideWithValue(locationService),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);

      expect(await controller.start(), LocationReadiness.ready);
      // RUN START 後はカウントダウンを挟む。ここでは計測後の挙動を見るので飛ばす。
      await controller.skipCountdown();

      final details = await controller
          .finish(saveRun: true)
          .timeout(const Duration(seconds: 3));

      expect(details, isNotNull);
      expect(details!.summary.status, 'completed');
      expect(locationService.cancelRequested, isTrue);
    });

    test('復元後の最初の有効点は距離加算せず、2点目以降は加算する', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final repository = RunRepository(database);
      final locationService = _FakeLocationService();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          locationServiceProvider.overrideWithValue(locationService),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final startedAt = DateTime.utc(2026);
      final runId = await repository.createRun(
        id: 'restore-distance-test',
        startedAt: startedAt,
      );
      final previousStart = testPoint(recordedAt: startedAt);
      final previousEnd = testPoint(
        eastMeters: 500,
        recordedAt: startedAt.add(const Duration(minutes: 5)),
      );
      await repository.insertRoutePoint(
        runId: runId,
        seq: 0,
        point: previousStart,
        isValid: true,
      );
      await repository.insertRoutePoint(
        runId: runId,
        seq: 1,
        point: previousEnd,
        isValid: true,
      );
      await repository.updateRunProgress(
        runId: runId,
        duration: const Duration(minutes: 5),
        distanceMeters: 500,
      );

      final controller = container.read(runSessionControllerProvider.notifier);

      expect(await controller.restore(runId), isTrue);
      locationService.add(
        _locationFromPoint(
          testPoint(
            eastMeters: 700,
            recordedAt: startedAt.add(const Duration(minutes: 10)),
          ),
        ),
      );
      await _waitForRoutePointCount(container, 3);
      expect(
        container.read(runSessionControllerProvider).distanceMeters,
        closeTo(500, 0.5),
      );
      expect(
        container.read(runSessionControllerProvider).routeSegments,
        hasLength(2),
      );

      locationService.add(
        _locationFromPoint(
          testPoint(
            eastMeters: 708,
            recordedAt: startedAt.add(const Duration(minutes: 10, seconds: 2)),
          ),
        ),
      );
      await _waitForRoutePointCount(container, 4);
      expect(
        container.read(runSessionControllerProvider).distanceMeters,
        closeTo(508, 0.5),
      );
      final state = container.read(runSessionControllerProvider);
      expect(state.routeSegments, hasLength(2));
      expect(state.routeSegments.first, hasLength(2));
      expect(state.routeSegments.last, hasLength(2));

      final details = await controller.finish(saveRun: true);

      expect(details, isNotNull);
      expect(details!.simplifiedSegments, hasLength(2));
    });

    test('RUN STARTでカウントダウンに入り、測位を先行して始める', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = _container(database, locationService);
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);
      expect(await controller.start(), LocationReadiness.ready);

      final state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.countdown);
      expect(state.countdownRemaining, 5);
      expect(state.runId, isNull);
      expect(locationService.listenCount, 1);
      expect(await database.select(database.runs).get(), isEmpty);
    });

    test('カウントダウン中に届いた測位点は距離に加算しない', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = _container(database, locationService);
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);
      await controller.start();

      final base = DateTime.now().toUtc();
      // 走り出す前に 100m 先まで動いた（GPSのぶれ、または待機中の移動）。
      locationService
        ..add(
          _locationFromPoint(
            testPoint(recordedAt: base.subtract(const Duration(seconds: 3))),
          ),
        )
        ..add(
          _locationFromPoint(
            testPoint(
              eastMeters: 100,
              recordedAt: base.subtract(const Duration(seconds: 1)),
            ),
          ),
        );
      await _settle();

      var state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.countdown);
      expect(state.distanceMeters, 0);
      expect(state.routePoints, isEmpty);
      expect(state.hasLocationFix, isTrue);

      await controller.skipCountdown();

      // 計測開始時点の位置（最後に届いた点）が起点になる。
      state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.running);
      expect(state.distanceMeters, 0);
      expect(state.validPoints, hasLength(1));

      locationService.add(
        _locationFromPoint(
          testPoint(
            eastMeters: 108,
            recordedAt: base.add(const Duration(seconds: 2)),
          ),
        ),
      );
      await _waitForRoutePointCount(container, 2);

      state = container.read(runSessionControllerProvider);
      expect(state.distanceMeters, closeTo(8, 0.5));

      final details = await controller.finish(saveRun: true);
      expect(details!.summary.distanceMeters, closeTo(8, 0.5));
      // DBにもカウントダウン中の点は入っていない。
      expect(details.routePoints, hasLength(2));
    });

    test('カウントダウンを中止するとrunsに行を残さず、測位も止める', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = _container(database, locationService);
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);
      await controller.start();
      locationService.add(
        _locationFromPoint(testPoint(recordedAt: DateTime.now().toUtc())),
      );
      await _settle();

      await controller.cancelCountdown();

      final state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.idle);
      expect(locationService.cancelCount, 1);
      final rows = await database.select(database.runs).get();
      expect(rows, isEmpty);
      final points = await database.select(database.routePoints).get();
      expect(points, isEmpty);
    });

    test('カウントダウンが0になると自動で計測を始める', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = _container(
        database,
        locationService,
        countdownSeconds: 1,
      );
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);
      await controller.start();
      expect(
        container.read(runSessionControllerProvider).status,
        RunSessionStatus.countdown,
      );

      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (container.read(runSessionControllerProvider).status ==
            RunSessionStatus.running) {
          break;
        }
      }

      final state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.running);
      expect(state.runId, isNotNull);
      final rows = await database.select(database.runs).get();
      expect(rows, hasLength(1));
    });

    test('スキップしても計測が正常に始まり、保存できる', () async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final locationService = _FakeLocationService();
      final container = _container(database, locationService);
      addTearDown(() async {
        container.dispose();
        await database.close();
      });

      final controller = container.read(runSessionControllerProvider.notifier);
      await controller.start();
      await controller.skipCountdown();

      var state = container.read(runSessionControllerProvider);
      expect(state.status, RunSessionStatus.running);
      expect(state.runId, isNotNull);
      // 測位の購読は張り直さない。先行して始めたものをそのまま使う。
      expect(locationService.listenCount, 1);
      expect(locationService.cancelCount, 0);

      final base = DateTime.now().toUtc();
      locationService
        ..add(_locationFromPoint(testPoint(recordedAt: base)))
        ..add(
          _locationFromPoint(
            testPoint(
              eastMeters: 10,
              recordedAt: base.add(const Duration(seconds: 3)),
            ),
          ),
        );
      await _waitForRoutePointCount(container, 2);
      state = container.read(runSessionControllerProvider);
      expect(state.distanceMeters, closeTo(10, 0.5));

      final details = await controller.finish(saveRun: true);
      expect(details, isNotNull);
      expect(details!.summary.status, 'completed');
    });
  });
}

ProviderContainer _container(
  AppDatabase database,
  LocationService locationService, {
  int countdownSeconds = 5,
}) {
  return ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      locationServiceProvider.overrideWithValue(locationService),
      runCountdownSecondsProvider.overrideWithValue(countdownSeconds),
    ],
  );
}

Future<void> _settle() async {
  for (var i = 0; i < 4; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

RunLocation _locationFromPoint(GeoPoint point) {
  return RunLocation(
    latitude: point.latitude,
    longitude: point.longitude,
    accuracyMeters: point.accuracyMeters ?? 5,
    recordedAt: point.recordedAt ?? DateTime.now().toUtc(),
    altitude: point.altitude,
  );
}

Future<void> _waitForRoutePointCount(
  ProviderContainer container,
  int expectedCount,
) async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 25));
    final count = container
        .read(runSessionControllerProvider)
        .routePoints
        .length;
    if (count >= expectedCount) {
      return;
    }
  }

  final count = container.read(runSessionControllerProvider).routePoints.length;
  expect(count, greaterThanOrEqualTo(expectedCount));
}

class _FakeLocationService implements LocationService {
  _FakeLocationService() {
    _controller = StreamController<RunLocation>(
      onListen: () {
        listenCount++;
      },
      onCancel: () {
        cancelCount++;
      },
    );
  }

  late final StreamController<RunLocation> _controller;
  var cancelCount = 0;
  var listenCount = 0;

  void add(RunLocation location) {
    _controller.add(location);
  }

  @override
  Future<LocationReadiness> checkReadiness() async => LocationReadiness.ready;

  @override
  Future<LocationReadiness> ensureReady() async => LocationReadiness.ready;

  @override
  Stream<RunLocation> watchLocation() => _controller.stream;

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class _NeverCompletingCancelLocationService implements LocationService {
  _NeverCompletingCancelLocationService() {
    _controller = StreamController<RunLocation>(
      onCancel: () {
        cancelRequested = true;
        return _cancelCompleter.future;
      },
    );
  }

  late final StreamController<RunLocation> _controller;
  final _cancelCompleter = Completer<void>();
  var cancelRequested = false;

  @override
  Future<LocationReadiness> checkReadiness() async => LocationReadiness.ready;

  @override
  Future<LocationReadiness> ensureReady() async => LocationReadiness.ready;

  @override
  Stream<RunLocation> watchLocation() => _controller.stream;

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}
