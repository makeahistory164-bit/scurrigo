import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/run/run_replay_screen.dart';

void main() {
  group('RunReplayScreen', () {
    testWidgets('自動再生ともう一度で再生回数を増やす', (tester) async {
      final database = AppDatabase(executor: NativeDatabase.memory());
      final settingsRepository = _CountingSettingsRepository(database);
      addTearDown(database.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(settingsRepository),
            // 名前は settings の監視ストリームから来るが、ここでは再生回数だけを
            // 見たいので固定値にする（drift の監視が fake async に残るため）。
            characterNameForProvider('hamster').overrideWithValue('ハム太'),
          ],
          child: MaterialApp(home: RunReplayScreen(details: _details())),
        ),
      );

      await tester.pump();

      expect(settingsRepository.incrementCount, 1);
      expect(find.textContaining('ハム太、'), findsOneWidget);

      await tester.tap(find.text('もう一度'));
      await tester.pump();

      expect(settingsRepository.incrementCount, 2);
    });
  });
}

RunDetails _details() {
  return RunDetails(
    summary: RunSummary(
      id: 'replay-test',
      startedAt: DateTime.utc(2026, 1, 1).toLocal(),
      finishedAt: DateTime.utc(2026, 1, 1, 0, 10).toLocal(),
      duration: const Duration(minutes: 10),
      distanceMeters: 1000,
      avgPaceSecondsPerKm: 600,
      weather: null,
      thumbnailPath: null,
      status: 'completed',
    ),
    routePoints: const [],
    simplifiedPoints: const [],
    simplifiedSegments: const [],
  );
}

class _CountingSettingsRepository extends SettingsRepository {
  // ignore: use_super_parameters
  _CountingSettingsRepository(AppDatabase database) : super(database);

  var incrementCount = 0;

  @override
  Future<int> incrementReplayPlayCount() async {
    incrementCount++;
    return incrementCount;
  }
}
