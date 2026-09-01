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
  });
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
      onCancel: () {
        cancelCount++;
      },
    );
  }

  late final StreamController<RunLocation> _controller;
  var cancelCount = 0;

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
