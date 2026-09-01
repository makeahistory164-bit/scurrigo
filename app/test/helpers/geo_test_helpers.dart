import 'dart:math' as math;

import 'package:scurrigo/core/geo/geo_math.dart';
import 'package:scurrigo/core/geo/geo_point.dart';

GeoPoint testPoint({
  double northMeters = 0,
  double eastMeters = 0,
  double accuracyMeters = 5,
  DateTime? recordedAt,
}) {
  final latitude = northMeters / GeoMath.earthRadiusMeters * 180 / math.pi;
  final longitude = eastMeters / GeoMath.earthRadiusMeters * 180 / math.pi;

  return GeoPoint(
    latitude: latitude,
    longitude: longitude,
    accuracyMeters: accuracyMeters,
    recordedAt: recordedAt,
  );
}
