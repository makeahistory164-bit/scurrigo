import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/character/character_cage.dart';
import 'package:scurrigo/features/character/pixel_sprite.dart';
import 'package:scurrigo/features/run/location_service.dart';
import 'package:scurrigo/features/run/run_home_screen.dart';
import 'package:scurrigo/ui/theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('320×568、文字倍率$scale、$brightnessでスクロールしてRUNを押せる', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final database = AppDatabase(executor: NativeDatabase.memory());
        addTearDown(database.close);
        final location = _LocationService();
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            locationServiceProvider.overrideWithValue(location),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildScurrigoTheme(brightness),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: const RunHomeScreen(),
            ),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        expect(tester.takeException(), isNull);
        final cage = tester.widget<CharacterCage>(find.byType(CharacterCage));
        expect(cage.characters.length, 1);
        expect(cage.onTap, isNotNull);
        expect(
          find.descendant(
            of: find.byType(CharacterCage),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is PixelSpriteView &&
                  identical(widget.sprite, cage.characters.single.front),
            ),
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('RUN START'));
        await tester.pump();
        await tester.runAsync(() async {
          await tester.tap(find.text('RUN START'));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump(const Duration(milliseconds: 300));
        expect(location.requests, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

class _LocationService implements LocationService {
  int requests = 0;

  @override
  Future<LocationReadiness> checkReadiness() async => LocationReadiness.ready;

  @override
  Future<LocationReadiness> ensureReady() async {
    requests++;
    return LocationReadiness.ready;
  }

  @override
  Stream<RunLocation> watchLocation() => const Stream.empty();

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}
