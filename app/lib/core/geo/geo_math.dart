import 'dart:math' as math;

import 'geo_point.dart';

class GeoMath {
  static const double earthRadiusMeters = 6371008.8;

  static double distanceMeters(GeoPoint a, GeoPoint b) {
    if (a.latitude == b.latitude && a.longitude == b.longitude) {
      return 0;
    }

    final lat1 = _radians(a.latitude);
    final lat2 = _radians(b.latitude);
    final deltaLat = _radians(b.latitude - a.latitude);
    final deltaLng = _radians(b.longitude - a.longitude);

    final h =
        math.sin(deltaLat / 2) * math.sin(deltaLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(deltaLng / 2) *
            math.sin(deltaLng / 2);
    final centralAngle = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));

    return earthRadiusMeters * centralAngle;
  }

  static double bearing(GeoPoint a, GeoPoint b) {
    if (a.latitude == b.latitude && a.longitude == b.longitude) {
      return 0;
    }

    final lat1 = _radians(a.latitude);
    final lat2 = _radians(b.latitude);
    final deltaLng = _radians(b.longitude - a.longitude);

    final y = math.sin(deltaLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(deltaLng);
    final degrees = _degrees(math.atan2(y, x));

    return (degrees + 360) % 360;
  }

  static double _radians(double degrees) => degrees * math.pi / 180;

  static double _degrees(double radians) => radians * 180 / math.pi;
}
