import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/run/location_service.dart';
import 'package:scurrigo/features/run/run_active_screen.dart';
import 'package:scurrigo/features/run/run_session_controller.dart';
import 'package:scurrigo/ui/theme.dart';

void main() {
  group('RunActiveScreen のカウントダウン', () {
    testWidgets('中止するとRUNを残さずホームへ戻る', (tester) async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      addTearDown(database.close);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          locationServiceProvider.overrideWithValue(_FakeLocationService()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildScurrigoTheme(Brightness.light),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      await container
                          .read(runSessionControllerProvider.notifier)
                          .start();
                      if (!context.mounted) {
                        return;
                      }
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => const RunActiveScreen(),
                        ),
                      );
                    },
                    child: const Text('HOME START'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('HOME START'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await _pumpFor(tester);
      expect(find.textContaining('よーい'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.text('中止'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await _pumpFor(tester);

      expect(
        container.read(runSessionControllerProvider).status,
        RunSessionStatus.idle,
      );
      expect(find.byType(RunActiveScreen), findsNothing);
      expect(find.text('HOME START'), findsOneWidget);
      final rows = await tester.runAsync(
        () => database.select(database.runs).get(),
      );
      expect(rows, isEmpty);
    });
  });
}

/// GPSを探している間はインジケーターが回り続けるので、pumpAndSettle は使えない。
Future<void> _pumpFor(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _FakeLocationService implements LocationService {
  final _controller = StreamController<RunLocation>.broadcast();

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
