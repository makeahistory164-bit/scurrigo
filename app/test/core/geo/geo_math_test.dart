import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/geo_math.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('GeoMath', () {
    test('同じ座標の距離と方位は0', () {
      final point = testPoint();

      expect(GeoMath.distanceMeters(point, point), 0);
      expect(GeoMath.bearing(point, point), 0);
    });

    test('Haversine式で赤道上の1kmを計算する', () {
      final start = testPoint();
      final end = testPoint(eastMeters: 1000);

      expect(GeoMath.distanceMeters(start, end), closeTo(1000, 0.001));
    });

    test('方位を0-360度で返す', () {
      final start = testPoint();

      expect(GeoMath.bearing(start, testPoint(northMeters: 10)), closeTo(0, 1));
      expect(GeoMath.bearing(start, testPoint(eastMeters: 10)), closeTo(90, 1));
      expect(
        GeoMath.bearing(start, testPoint(northMeters: -10)),
        closeTo(180, 1),
      );
      expect(
        GeoMath.bearing(start, testPoint(eastMeters: -10)),
        closeTo(270, 1),
      );
    });
  });
}
