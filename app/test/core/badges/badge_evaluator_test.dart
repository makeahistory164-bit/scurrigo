import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/badges/badge_definition.dart';
import 'package:scurrigo/core/badges/badge_evaluator.dart';
import 'package:scurrigo/core/weather/run_weather.dart';

void main() {
  group('BadgeEvaluator', () {
    const evaluator = BadgeEvaluator();

    test('first5kは4999mでは獲得せず、5000mで獲得し、2回目は獲得しない', () {
      expect(
        evaluator.evaluate(_context(distanceMeters: 4999)).ids,
        isNot(contains(BadgeDefinition.first5k.id)),
      );
      expect(
        evaluator.evaluate(_context(distanceMeters: 5000)).ids,
        contains(BadgeDefinition.first5k.id),
      );
      expect(
        evaluator
            .evaluate(
              _context(
                distanceMeters: 6200,
                priorCompletedRuns: [_run(distanceMeters: 5000)],
                globallyEarnedBadgeIds: {BadgeDefinition.first5k.id},
              ),
            )
            .ids,
        isNot(contains(BadgeDefinition.first5k.id)),
      );
    });

    test('longestAdventureは初回で獲得し、同距離では獲得せず、上回れば獲得する', () {
      expect(
        evaluator.evaluate(_context(distanceMeters: 1200)).ids,
        contains(BadgeDefinition.longestAdventure.id),
      );
      expect(
        evaluator
            .evaluate(
              _context(
                distanceMeters: 1200,
                priorCompletedRuns: [_run(distanceMeters: 1200)],
              ),
            )
            .ids,
        isNot(contains(BadgeDefinition.longestAdventure.id)),
      );
      expect(
        evaluator
            .evaluate(
              _context(
                distanceMeters: 1200.1,
                priorCompletedRuns: [_run(distanceMeters: 1200)],
              ),
            )
            .ids,
        contains(BadgeDefinition.longestAdventure.id),
      );
    });

    test('earlyBirdはJSTの04:00を含み07:00を含まない', () {
      final cases = {
        _utcForJst(hour: 3, minute: 59): false,
        _utcForJst(hour: 4): true,
        _utcForJst(hour: 6, minute: 59): true,
        _utcForJst(hour: 7): false,
      };

      for (final entry in cases.entries) {
        expect(
          evaluator
              .evaluate(_context(startedAtUtc: entry.key, toLocalTime: _toJst))
              .ids,
          entry.value
              ? contains(BadgeDefinition.earlyBird.id)
              : isNot(contains(BadgeDefinition.earlyBird.id)),
          reason: 'UTC ${entry.key.toIso8601String()} をJSTで判定する',
        );
      }
    });

    test('rainyRunは天気未選択では獲得せず、rainyで獲得する', () {
      expect(
        evaluator.evaluate(_context(weather: null)).ids,
        isNot(contains(BadgeDefinition.rainyRun.id)),
      );
      expect(
        evaluator.evaluate(_context(weather: RunWeather.rainy)).ids,
        contains(BadgeDefinition.rainyRun.id),
      );
    });

    test('tenthAdventureは10件目だけ獲得する', () {
      expect(
        evaluator
            .evaluate(
              _context(
                priorCompletedRuns: List.generate(
                  8,
                  (index) => _run(runId: 'run-$index'),
                ),
              ),
            )
            .ids,
        isNot(contains(BadgeDefinition.tenthAdventure.id)),
      );
      expect(
        evaluator
            .evaluate(
              _context(
                priorCompletedRuns: List.generate(
                  9,
                  (index) => _run(runId: 'run-$index'),
                ),
              ),
            )
            .ids,
        contains(BadgeDefinition.tenthAdventure.id),
      );
      expect(
        evaluator
            .evaluate(
              _context(
                priorCompletedRuns: List.generate(
                  10,
                  (index) => _run(runId: 'run-$index'),
                ),
                globallyEarnedBadgeIds: {BadgeDefinition.tenthAdventure.id},
              ),
            )
            .ids,
        isNot(contains(BadgeDefinition.tenthAdventure.id)),
      );
    });

    test('同じRUNを2回評価しても重複しない', () {
      final first = evaluator.evaluate(
        _context(distanceMeters: 5000, weather: RunWeather.rainy),
      );

      final second = evaluator.evaluate(
        _context(
          distanceMeters: 5000,
          weather: RunWeather.rainy,
          globallyEarnedBadgeIds: first.ids.toSet(),
          currentRunBadgeIds: first.ids.toSet(),
        ),
      );

      expect(second, isEmpty);
    });
  });
}

extension on List<BadgeDefinition> {
  List<String> get ids => map((badge) => badge.id).toList();
}

BadgeEvaluationContext _context({
  String runId = 'current',
  DateTime? startedAtUtc,
  double distanceMeters = 1000,
  RunWeather? weather,
  List<BadgeRunFacts> priorCompletedRuns = const [],
  Set<String> globallyEarnedBadgeIds = const {},
  Set<String> currentRunBadgeIds = const {},
  LocalTimeConverter toLocalTime = _toJst,
}) {
  return BadgeEvaluationContext(
    currentRun: _run(
      runId: runId,
      startedAtUtc: startedAtUtc ?? DateTime.utc(2026, 1, 1),
      distanceMeters: distanceMeters,
      weather: weather,
    ),
    priorCompletedRuns: priorCompletedRuns,
    globallyEarnedBadgeIds: globallyEarnedBadgeIds,
    currentRunBadgeIds: currentRunBadgeIds,
    toLocalTime: toLocalTime,
  );
}

BadgeRunFacts _run({
  String runId = 'prior',
  DateTime? startedAtUtc,
  double distanceMeters = 1000,
  RunWeather? weather,
}) {
  return BadgeRunFacts(
    runId: runId,
    startedAtUtc: startedAtUtc ?? DateTime.utc(2026, 1, 1),
    distanceMeters: distanceMeters,
    weather: weather,
  );
}

DateTime _utcForJst({required int hour, int minute = 0}) {
  return DateTime.utc(2026, 1, 1, hour - 9, minute);
}

DateTime _toJst(DateTime utc) => utc.toUtc().add(const Duration(hours: 9));
