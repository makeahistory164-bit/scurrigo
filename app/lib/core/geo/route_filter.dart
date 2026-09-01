import 'geo_math.dart';
import 'geo_point.dart';

class RouteFilter {
  const RouteFilter({
    this.maxAccuracyMeters = 30,
    this.maxSpeedMetersPerSecond = 8,
  });

  final double maxAccuracyMeters;
  final double maxSpeedMetersPerSecond;

  bool hasAcceptableAccuracy(GeoPoint point) {
    final accuracy = point.accuracyMeters;
    return accuracy == null || accuracy <= maxAccuracyMeters;
  }

  bool accepts(GeoPoint candidate, GeoPoint? previousValidPoint) {
    if (!hasAcceptableAccuracy(candidate)) {
      return false;
    }
    if (previousValidPoint == null) {
      return true;
    }

    final previousAt = previousValidPoint.recordedAt;
    final candidateAt = candidate.recordedAt;
    if (previousAt == null || candidateAt == null) {
      return true;
    }

    final elapsedSeconds =
        candidateAt.difference(previousAt).inMilliseconds / 1000;
    final distance = GeoMath.distanceMeters(previousValidPoint, candidate);
    if (elapsedSeconds <= 0) {
      return distance == 0;
    }

    final speed = distance / elapsedSeconds;
    return speed <= maxSpeedMetersPerSecond;
  }

  List<GeoPoint> filter(List<GeoPoint> points) {
    final accepted = <GeoPoint>[];
    GeoPoint? previousValidPoint;

    for (final point in points) {
      if (accepts(point, previousValidPoint)) {
        accepted.add(point);
        previousValidPoint = point;
      }
    }

    return accepted;
  }
}
