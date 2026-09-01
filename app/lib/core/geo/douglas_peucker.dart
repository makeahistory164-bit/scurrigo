import 'dart:math' as math;

import 'geo_math.dart';
import 'geo_point.dart';

class DouglasPeucker {
  static List<GeoPoint> simplify(
    List<GeoPoint> points, {
    double epsilonMeters = 5,
  }) {
    if (points.length <= 2) {
      return List<GeoPoint>.unmodifiable(points);
    }

    final keep = List<bool>.filled(points.length, false);
    keep.first = true;
    keep.last = true;
    _simplifyRange(points, 0, points.length - 1, epsilonMeters, keep);

    return List<GeoPoint>.unmodifiable([
      for (var i = 0; i < points.length; i++)
        if (keep[i]) points[i],
    ]);
  }

  static void _simplifyRange(
    List<GeoPoint> points,
    int start,
    int end,
    double epsilonMeters,
    List<bool> keep,
  ) {
    if (end <= start + 1) {
      return;
    }

    var maxDistance = -1.0;
    var maxIndex = start;
    for (var i = start + 1; i < end; i++) {
      final distance = _perpendicularDistanceMeters(
        points[i],
        points[start],
        points[end],
      );
      if (distance > maxDistance) {
        maxDistance = distance;
        maxIndex = i;
      }
    }

    if (maxDistance > epsilonMeters) {
      keep[maxIndex] = true;
      _simplifyRange(points, start, maxIndex, epsilonMeters, keep);
      _simplifyRange(points, maxIndex, end, epsilonMeters, keep);
    }
  }

  static double _perpendicularDistanceMeters(
    GeoPoint point,
    GeoPoint start,
    GeoPoint end,
  ) {
    final segmentLength = GeoMath.distanceMeters(start, end);
    if (segmentLength == 0) {
      return GeoMath.distanceMeters(point, start);
    }

    final originLat = start.latitude * math.pi / 180;
    final endLat = end.latitude * math.pi / 180;
    final meanLat = (originLat + endLat) / 2;

    double x(GeoPoint p) {
      return (p.longitude - start.longitude) *
          math.pi /
          180 *
          GeoMath.earthRadiusMeters *
          math.cos(meanLat);
    }

    double y(GeoPoint p) {
      return (p.latitude - start.latitude) *
          math.pi /
          180 *
          GeoMath.earthRadiusMeters;
    }

    final px = x(point);
    final py = y(point);
    final sx = x(end);
    final sy = y(end);
    final lengthSquared = sx * sx + sy * sy;
    if (lengthSquared == 0) {
      return math.sqrt(px * px + py * py);
    }

    final rawT = (px * sx + py * sy) / lengthSquared;
    final t = rawT.clamp(0.0, 1.0).toDouble();
    final projectionX = t * sx;
    final projectionY = t * sy;
    final dx = px - projectionX;
    final dy = py - projectionY;

    return math.sqrt(dx * dx + dy * dy);
  }
}
