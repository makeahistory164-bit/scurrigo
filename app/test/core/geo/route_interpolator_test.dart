import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/geo_math.dart';
import 'package:scurrigo/core/geo/route_interpolator.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('RouteInterpolator', () {
    test('0点ではサンプルを返さない', () {
      final interpolator = RouteInterpolator(const []);

      expect(interpolator.sampleAt(0.5), isNull);
      expect(interpolator.partialRoute(0.5), isEmpty);
    });

    test('1点では同じ座標を返す', () {
      final point = testPoint();
      final interpolator = RouteInterpolator([point]);

      final sample = interpolator.sampleAt(0.5);

      expect(sample?.point, point);
      expect(sample?.bearingDegrees, 0);
      expect(sample?.distanceMeters, 0);
    });

    test('2点間を距離基準で補間する', () {
      final start = testPoint();
      final end = testPoint(eastMeters: 100);
      final interpolator = RouteInterpolator([start, end]);

      final sample = interpolator.sampleAt(0.5)!;

      expect(GeoMath.distanceMeters(start, sample.point), closeTo(50, 0.001));
      expect(sample.bearingDegrees, closeTo(90, 1));
      expect(sample.distanceMeters, closeTo(50, 0.001));
    });

    test('点のインデックスではなく累積距離で補間する', () {
      final points = [
        testPoint(),
        testPoint(eastMeters: 10),
        testPoint(eastMeters: 100),
      ];
      final interpolator = RouteInterpolator(points);

      final sample = interpolator.sampleAt(0.5)!;

      expect(
        GeoMath.distanceMeters(points.first, sample.point),
        closeTo(50, 1),
      );
    });

    test('progressを0から1にクランプし、部分軌跡を返す', () {
      final points = [
        testPoint(),
        testPoint(eastMeters: 10),
        testPoint(eastMeters: 100),
      ];
      final interpolator = RouteInterpolator(points);

      expect(interpolator.sampleAt(-1)?.point, points.first);
      expect(interpolator.sampleAt(2)?.point, points.last);
      expect(interpolator.partialRoute(0), [points.first]);
      expect(interpolator.partialRoute(1), points);
      expect(interpolator.partialRoute(0.5), hasLength(3));
    });
  });
}
