import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/douglas_peucker.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('DouglasPeucker', () {
    test('0点、1点、2点はそのまま返す', () {
      final p0 = testPoint();
      final p1 = testPoint(eastMeters: 10);

      expect(DouglasPeucker.simplify(const []), isEmpty);
      expect(DouglasPeucker.simplify([p0]), [p0]);
      expect(DouglasPeucker.simplify([p0, p1]), [p0, p1]);
    });

    test('直線上で5m以内の中間点を削る', () {
      final start = testPoint();
      final middle = testPoint(eastMeters: 10, northMeters: 2);
      final end = testPoint(eastMeters: 20);

      final simplified = DouglasPeucker.simplify([
        start,
        middle,
        end,
      ], epsilonMeters: 5);

      expect(simplified, [start, end]);
    });

    test('5mを超えて曲がる中間点を残す', () {
      final start = testPoint();
      final middle = testPoint(eastMeters: 10, northMeters: 6);
      final end = testPoint(eastMeters: 20);

      final simplified = DouglasPeucker.simplify([
        start,
        middle,
        end,
      ], epsilonMeters: 5);

      expect(simplified, [start, middle, end]);
    });
  });
}
