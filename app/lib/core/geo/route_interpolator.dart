import 'geo_math.dart';
import 'geo_point.dart';

class RouteSample {
  const RouteSample({
    required this.point,
    required this.bearingDegrees,
    required this.distanceMeters,
  });

  final GeoPoint point;
  final double bearingDegrees;
  final double distanceMeters;
}

class RouteInterpolator {
  factory RouteInterpolator(List<GeoPoint> points) {
    final copiedPoints = List<GeoPoint>.unmodifiable(points);
    final cumulativeDistances = _buildCumulativeDistances(copiedPoints);
    return RouteInterpolator._(copiedPoints, cumulativeDistances);
  }

  const RouteInterpolator._(this.points, this.cumulativeDistances);

  final List<GeoPoint> points;
  final List<double> cumulativeDistances;

  double get totalDistanceMeters =>
      cumulativeDistances.isEmpty ? 0 : cumulativeDistances.last;

  RouteSample? sampleAt(double t) {
    if (points.isEmpty) {
      return null;
    }
    if (points.length == 1 || totalDistanceMeters == 0) {
      return RouteSample(
        point: points.first,
        bearingDegrees: 0,
        distanceMeters: 0,
      );
    }

    final progress = t.clamp(0.0, 1.0).toDouble();
    final targetDistance = totalDistanceMeters * progress;
    if (targetDistance <= 0) {
      return RouteSample(
        point: points.first,
        bearingDegrees: _firstNonZeroBearing(),
        distanceMeters: 0,
      );
    }
    if (targetDistance >= totalDistanceMeters) {
      return RouteSample(
        point: points.last,
        bearingDegrees: _lastNonZeroBearing(),
        distanceMeters: totalDistanceMeters,
      );
    }

    final segmentEndIndex = _segmentEndIndexForDistance(targetDistance);
    final start = points[segmentEndIndex - 1];
    final end = points[segmentEndIndex];
    final segmentStartDistance = cumulativeDistances[segmentEndIndex - 1];
    final segmentDistance =
        cumulativeDistances[segmentEndIndex] - segmentStartDistance;
    final segmentT = segmentDistance == 0
        ? 0.0
        : (targetDistance - segmentStartDistance) / segmentDistance;

    return RouteSample(
      point: GeoPoint(
        latitude: _lerp(start.latitude, end.latitude, segmentT),
        longitude: _lerp(start.longitude, end.longitude, segmentT),
        altitude: _lerpNullable(start.altitude, end.altitude, segmentT),
        accuracyMeters: _lerpNullable(
          start.accuracyMeters,
          end.accuracyMeters,
          segmentT,
        ),
        recordedAt: _lerpDateTime(start.recordedAt, end.recordedAt, segmentT),
      ),
      bearingDegrees: GeoMath.bearing(start, end),
      distanceMeters: targetDistance,
    );
  }

  List<GeoPoint> partialRoute(double t) {
    if (points.isEmpty) {
      return const [];
    }
    if (points.length == 1 || totalDistanceMeters == 0) {
      return [points.first];
    }

    final progress = t.clamp(0.0, 1.0).toDouble();
    if (progress <= 0) {
      return [points.first];
    }
    if (progress >= 1) {
      return List<GeoPoint>.unmodifiable(points);
    }

    final sample = sampleAt(progress);
    if (sample == null) {
      return const [];
    }
    final segmentEndIndex = _segmentEndIndexForDistance(sample.distanceMeters);

    return List<GeoPoint>.unmodifiable([
      for (var i = 0; i < segmentEndIndex; i++) points[i],
      sample.point,
    ]);
  }

  int _segmentEndIndexForDistance(double targetDistance) {
    for (var i = 1; i < cumulativeDistances.length; i++) {
      if (cumulativeDistances[i] >= targetDistance &&
          cumulativeDistances[i] > cumulativeDistances[i - 1]) {
        return i;
      }
    }
    return points.length - 1;
  }

  double _firstNonZeroBearing() {
    for (var i = 1; i < points.length; i++) {
      if (cumulativeDistances[i] > cumulativeDistances[i - 1]) {
        return GeoMath.bearing(points[i - 1], points[i]);
      }
    }
    return 0;
  }

  double _lastNonZeroBearing() {
    for (var i = points.length - 1; i > 0; i--) {
      if (cumulativeDistances[i] > cumulativeDistances[i - 1]) {
        return GeoMath.bearing(points[i - 1], points[i]);
      }
    }
    return 0;
  }

  static List<double> _buildCumulativeDistances(List<GeoPoint> points) {
    if (points.isEmpty) {
      return const [];
    }

    final distances = <double>[0];
    for (var i = 1; i < points.length; i++) {
      distances.add(
        distances.last + GeoMath.distanceMeters(points[i - 1], points[i]),
      );
    }
    return List<double>.unmodifiable(distances);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double? _lerpNullable(double? a, double? b, double t) {
    if (a == null && b == null) {
      return null;
    }
    return _lerp(a ?? b ?? 0, b ?? a ?? 0, t);
  }

  static DateTime? _lerpDateTime(DateTime? a, DateTime? b, double t) {
    if (a == null || b == null) {
      return a ?? b;
    }
    final millis = _lerp(
      a.millisecondsSinceEpoch.toDouble(),
      b.millisecondsSinceEpoch.toDouble(),
      t,
    ).round();
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: a.isUtc);
  }
}
