import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/route_filter.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('RouteFilter', () {
    test('水平精度が30mちょうどなら採用し、30m超なら除外する', () {
      const filter = RouteFilter();
      final atLimit = testPoint(accuracyMeters: 30);
      final overLimit = testPoint(accuracyMeters: 30.0001);

      expect(filter.hasAcceptableAccuracy(atLimit), isTrue);
      expect(filter.hasAcceptableAccuracy(overLimit), isFalse);
    });

    test('直前の有効点から8.0m/sちょうどなら採用する', () {
      const filter = RouteFilter();
      final startedAt = DateTime.utc(2026);
      final previous = testPoint(recordedAt: startedAt);
      final candidate = testPoint(
        eastMeters: 8,
        recordedAt: startedAt.add(const Duration(seconds: 1)),
      );

      expect(filter.accepts(candidate, previous), isTrue);
    });

    test('直前の有効点から8.0m/sを超える点を除外する', () {
      const filter = RouteFilter();
      final startedAt = DateTime.utc(2026);
      final previous = testPoint(recordedAt: startedAt);
      final candidate = testPoint(
        eastMeters: 8.01,
        recordedAt: startedAt.add(const Duration(seconds: 1)),
      );

      expect(filter.accepts(candidate, previous), isFalse);
    });

    test('除外点は次の速度判定の基準にしない', () {
      const filter = RouteFilter();
      final startedAt = DateTime.utc(2026);
      final points = [
        testPoint(recordedAt: startedAt),
        testPoint(
          eastMeters: 100,
          recordedAt: startedAt.add(const Duration(seconds: 1)),
        ),
        testPoint(
          eastMeters: 4,
          recordedAt: startedAt.add(const Duration(seconds: 2)),
        ),
      ];

      final accepted = filter.filter(points);

      expect(accepted, [points[0], points[2]]);
    });

    test('0秒差で移動した点は除外する', () {
      const filter = RouteFilter();
      final startedAt = DateTime.utc(2026);
      final previous = testPoint(recordedAt: startedAt);
      final candidate = testPoint(eastMeters: 1, recordedAt: startedAt);

      expect(filter.accepts(candidate, previous), isFalse);
    });
  });
}
