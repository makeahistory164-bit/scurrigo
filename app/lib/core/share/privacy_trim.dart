import 'dart:math' as math;

import '../geo/geo_math.dart';
import '../geo/geo_point.dart';

/// 共有画像からスタート・ゴール周辺を隠す。
///
/// セグメント間の空白は距離に含めず、各セグメント内の道のりをつないだ
/// 全長の先頭と末尾から [trimMeters]（短いRUNは全長の15%）を取り除く。
List<List<GeoPoint>> trimRouteForPrivacy(
  List<List<GeoPoint>> segments, {
  double trimMeters = 200,
}) {
  final cleanSegments = [
    for (final segment in segments)
      if (segment.isNotEmpty) segment,
  ];
  final pointCount = cleanSegments.fold<int>(
    0,
    (count, segment) => count + segment.length,
  );
  if (pointCount <= 1) {
    return const [];
  }

  final lengths = [for (final segment in cleanSegments) _lengthOf(segment)];
  final totalLength = lengths.fold<double>(0, (sum, length) => sum + length);
  if (!totalLength.isFinite || totalLength <= 0) {
    return const [];
  }

  final cut = math.min(trimMeters, totalLength * 0.15);
  final visibleStart = cut;
  final visibleEnd = totalLength - cut;
  var traversed = 0.0;
  final result = <List<GeoPoint>>[];

  for (var i = 0; i < cleanSegments.length; i++) {
    final segment = cleanSegments[i];
    final segmentLength = lengths[i];
    final segmentStart = traversed;
    final segmentEnd = traversed + segmentLength;
    traversed = segmentEnd;

    if (segmentLength <= 0 ||
        segmentEnd <= visibleStart ||
        segmentStart >= visibleEnd) {
      continue;
    }

    final localStart = math.max(0.0, visibleStart - segmentStart);
    final localEnd = math.min(segmentLength, visibleEnd - segmentStart);
    final clipped = _clipSegment(segment, localStart, localEnd);
    if (clipped.length >= 2) {
      result.add(List<GeoPoint>.unmodifiable(clipped));
    }
  }

  return List<List<GeoPoint>>.unmodifiable(result);
}

double _lengthOf(List<GeoPoint> points) {
  var result = 0.0;
  for (var i = 1; i < points.length; i++) {
    result += GeoMath.distanceMeters(points[i - 1], points[i]);
  }
  return result;
}

List<GeoPoint> _clipSegment(
  List<GeoPoint> points,
  double startDistance,
  double endDistance,
) {
  if (points.length < 2 || endDistance <= startDistance) {
    return const [];
  }

  final cumulative = <double>[0];
  for (var i = 1; i < points.length; i++) {
    cumulative.add(
      cumulative.last + GeoMath.distanceMeters(points[i - 1], points[i]),
    );
  }

  final result = <GeoPoint>[_pointAt(points, cumulative, startDistance)];
  for (var i = 1; i < points.length - 1; i++) {
    if (cumulative[i] > startDistance && cumulative[i] < endDistance) {
      result.add(points[i]);
    }
  }
  final end = _pointAt(points, cumulative, endDistance);
  if (GeoMath.distanceMeters(result.last, end) > 0) {
    result.add(end);
  }
  return result;
}

GeoPoint _pointAt(
  List<GeoPoint> points,
  List<double> cumulative,
  double distance,
) {
  if (distance <= 0) {
    return points.first;
  }
  if (distance >= cumulative.last) {
    return points.last;
  }

  for (var i = 1; i < points.length; i++) {
    final edgeStart = cumulative[i - 1];
    final edgeEnd = cumulative[i];
    if (distance > edgeEnd || edgeEnd <= edgeStart) {
      continue;
    }
    final t = (distance - edgeStart) / (edgeEnd - edgeStart);
    return _interpolate(points[i - 1], points[i], t);
  }
  return points.last;
}

GeoPoint _interpolate(GeoPoint a, GeoPoint b, double t) {
  double? interpolateNullable(double? first, double? second) {
    if (first == null || second == null) {
      return first ?? second;
    }
    return first + (second - first) * t;
  }

  DateTime? recordedAt;
  if (a.recordedAt != null && b.recordedAt != null) {
    final startMicros = a.recordedAt!.microsecondsSinceEpoch;
    final endMicros = b.recordedAt!.microsecondsSinceEpoch;
    recordedAt = DateTime.fromMicrosecondsSinceEpoch(
      (startMicros + (endMicros - startMicros) * t).round(),
      isUtc: a.recordedAt!.isUtc,
    );
  }

  return GeoPoint(
    latitude: a.latitude + (b.latitude - a.latitude) * t,
    longitude: a.longitude + (b.longitude - a.longitude) * t,
    altitude: interpolateNullable(a.altitude, b.altitude),
    accuracyMeters: interpolateNullable(a.accuracyMeters, b.accuracyMeters),
    recordedAt: recordedAt,
  );
}
