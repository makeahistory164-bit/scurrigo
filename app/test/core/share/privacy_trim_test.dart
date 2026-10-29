import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/geo/geo_math.dart';
import 'package:scurrigo/core/geo/geo_point.dart';
import 'package:scurrigo/core/share/privacy_trim.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  group('trimRouteForPrivacy', () {
    test('長いRUNは先頭と末尾を200mずつ切る', () {
      final result = trimRouteForPrivacy([
        [
          testPoint(eastMeters: 0),
          testPoint(eastMeters: 1000),
          testPoint(eastMeters: 2000),
        ],
      ]);

      expect(result, hasLength(1));
      expect(_eastMeters(result.single.first), closeTo(200, 0.5));
      expect(_eastMeters(result.single.last), closeTo(1800, 0.5));
    });

    test('短いRUNは全長の15%を切る', () {
      final result = trimRouteForPrivacy([
        [testPoint(eastMeters: 0), testPoint(eastMeters: 1000)],
      ]);

      expect(_eastMeters(result.single.first), closeTo(150, 0.5));
      expect(_eastMeters(result.single.last), closeTo(850, 0.5));
    });

    test('切る位置を線分の途中に補間する', () {
      final result = trimRouteForPrivacy([
        [testPoint(eastMeters: 0), testPoint(eastMeters: 3000)],
      ]);

      expect(result.single, hasLength(2));
      expect(_eastMeters(result.single.first), closeTo(200, 0.5));
      expect(_eastMeters(result.single.last), closeTo(2800, 0.5));
    });

    test('切り取り距離がセグメントの切れ目をまたぐ', () {
      final result = trimRouteForPrivacy([
        [testPoint(eastMeters: 0), testPoint(eastMeters: 100)],
        [testPoint(eastMeters: 1000), testPoint(eastMeters: 2900)],
      ]);

      expect(result, hasLength(1));
      expect(_eastMeters(result.single.first), closeTo(1100, 0.5));
      expect(_eastMeters(result.single.last), closeTo(2700, 0.5));
    });

    test('全長0・1点・空は空を返す', () {
      expect(trimRouteForPrivacy(const []), isEmpty);
      expect(
        trimRouteForPrivacy([
          [testPoint(eastMeters: 10)],
        ]),
        isEmpty,
      );
      expect(
        trimRouteForPrivacy([
          [testPoint(eastMeters: 10), testPoint(eastMeters: 10)],
        ]),
        isEmpty,
      );
    });
  });
}

double _eastMeters(GeoPoint point) {
  return GeoMath.distanceMeters(testPoint(), point);
}
