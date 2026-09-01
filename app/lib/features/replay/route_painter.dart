import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/geo/geo_math.dart';
import '../../core/geo/geo_point.dart';
import '../character/character_view.dart';

abstract class RouteView extends StatelessWidget {
  const RouteView({super.key});
}

class PlainRouteView extends RouteView {
  PlainRouteView({
    super.key,
    required List<GeoPoint> points,
    List<List<GeoPoint>>? segments,
    this.progress = 1,
    this.showHamster = false,
    this.showEndpoints = true,
    this.runFrame = 0,
  }) : drawingData = segments == null
           ? RouteDrawingData.fromPoints(points)
           : RouteDrawingData.fromSegments(segments);

  final RouteDrawingData drawingData;
  final double progress;
  final bool showHamster;
  final bool showEndpoints;

  /// 走行アニメのコマ番号。呼び出し側が経過時間から決める。
  final int runFrame;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 320.0;
        final size = Size(width, height);
        final marker = drawingData.markerFor(progress, size);

        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: RoutePainter(
                drawingData: drawingData,
                progress: progress,
                colorScheme: colorScheme,
                showEndpoints: showEndpoints,
              ),
            ),
            if (showHamster && marker != null)
              Positioned(
                left: marker.offset.dx - 22,
                top: marker.offset.dy - 22,
                child: CharacterRunner(
                  frame: runFrame,
                  facingRight: marker.facingRight,
                ),
              ),
          ],
        );
      },
    );
  }
}

class RoutePainter extends CustomPainter {
  RoutePainter({
    required this.drawingData,
    required this.progress,
    required this.colorScheme,
    required this.showEndpoints,
  });

  final RouteDrawingData drawingData;
  final double progress;
  final ColorScheme colorScheme;
  final bool showEndpoints;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..color = colorScheme.surfaceContainerHighest;
    final gridPaint = Paint()
      ..color = colorScheme.outlineVariant.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    final routePaint = Paint()
      ..color = colorScheme.outline.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final progressPaint = Paint()
      ..color = const Color(0xff2f8f6b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRect(Offset.zero & size, backgroundPaint);
    _drawGrid(canvas, size, gridPaint);

    if (drawingData.points.isEmpty) {
      _drawEmptyState(canvas, size, colorScheme);
      return;
    }

    canvas.drawPath(drawingData.pathFor(size, 1), routePaint);
    canvas.drawPath(drawingData.pathFor(size, progress), progressPaint);

    if (showEndpoints) {
      _drawEndpoints(canvas, size, colorScheme);
    }
  }

  void _drawGrid(Canvas canvas, Size size, Paint paint) {
    const step = 44.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawEmptyState(Canvas canvas, Size size, ColorScheme colorScheme) {
    final paint = Paint()
      ..color = colorScheme.outline.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, 18, paint);
    canvas.drawLine(center.translate(-8, 8), center.translate(14, -14), paint);
  }

  void _drawEndpoints(Canvas canvas, Size size, ColorScheme colorScheme) {
    final start = drawingData.offsetAtIndex(0, size);
    final goal = drawingData.offsetAtIndex(drawingData.points.length - 1, size);
    final startPaint = Paint()..color = const Color(0xff2f8f6b);
    final goalPaint = Paint()..color = const Color(0xffd24b4b);
    final ringPaint = Paint()
      ..color = colorScheme.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas
      ..drawCircle(start, 7, startPaint)
      ..drawCircle(start, 7, ringPaint)
      ..drawCircle(goal, 7, goalPaint)
      ..drawCircle(goal, 7, ringPaint);
  }

  @override
  bool shouldRepaint(covariant RoutePainter oldDelegate) {
    return oldDelegate.drawingData != drawingData ||
        oldDelegate.progress != progress ||
        oldDelegate.colorScheme != colorScheme ||
        oldDelegate.showEndpoints != showEndpoints;
  }
}

class RouteDrawingData {
  RouteDrawingData._({
    required this.points,
    required this.vertices,
    required this.cumulativeDistances,
  });

  factory RouteDrawingData.fromPoints(List<GeoPoint> points) {
    return RouteDrawingData.fromSegments([points]);
  }

  factory RouteDrawingData.fromSegments(List<List<GeoPoint>> segments) {
    final cleanedSegments = [
      for (final segment in segments)
        if (segment.isNotEmpty) segment,
    ];
    final points = [for (final segment in cleanedSegments) ...segment];

    if (points.isEmpty) {
      return RouteDrawingData._(
        points: const [],
        vertices: const [],
        cumulativeDistances: const [],
      );
    }

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;
    for (final point in points) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLng = math.min(minLng, point.longitude);
      maxLng = math.max(maxLng, point.longitude);
    }

    final rawLatSpan = maxLat - minLat;
    final rawLngSpan = maxLng - minLng;
    final latSpan = math.max(rawLatSpan, 0.00001);
    final lngSpan = math.max(rawLngSpan, 0.00001);
    final vertices = <RouteVertex>[];
    final cumulative = <double>[];
    for (final segment in cleanedSegments) {
      for (var i = 0; i < segment.length; i++) {
        final point = segment[i];
        final startsSegment = i == 0;
        vertices.add(
          RouteVertex(
            normalizedOffset: Offset(
              rawLngSpan == 0 ? 0.5 : (point.longitude - minLng) / lngSpan,
              rawLatSpan == 0 ? 0.5 : 1 - (point.latitude - minLat) / latSpan,
            ),
            startsSegment: startsSegment,
          ),
        );

        if (cumulative.isEmpty) {
          cumulative.add(0);
        } else if (startsSegment) {
          cumulative.add(cumulative.last);
        } else {
          final previous = segment[i - 1];
          cumulative.add(
            cumulative.last + GeoMath.distanceMeters(previous, point),
          );
        }
      }
    }

    return RouteDrawingData._(
      points: List<GeoPoint>.unmodifiable(points),
      vertices: List<RouteVertex>.unmodifiable(vertices),
      cumulativeDistances: List<double>.unmodifiable(cumulative),
    );
  }

  final List<GeoPoint> points;
  final List<RouteVertex> vertices;
  final List<double> cumulativeDistances;

  double get totalDistanceMeters =>
      cumulativeDistances.isEmpty ? 0 : cumulativeDistances.last;

  Path pathFor(Size size, double progress) {
    final path = Path();
    if (vertices.isEmpty) {
      return path;
    }

    path.moveToOffset(offsetAtIndex(0, size));
    if (vertices.length == 1 || totalDistanceMeters == 0) {
      return path;
    }

    final target = totalDistanceMeters * progress.clamp(0.0, 1.0).toDouble();
    for (var i = 1; i < vertices.length; i++) {
      final startDistance = cumulativeDistances[i - 1];
      final endDistance = cumulativeDistances[i];
      if (vertices[i].startsSegment) {
        if (endDistance <= target) {
          path.moveToOffset(offsetAtIndex(i, size));
        }
        continue;
      }
      if (endDistance <= target) {
        path.lineToOffset(offsetAtIndex(i, size));
        continue;
      }
      if (endDistance > startDistance) {
        final segmentT =
            (target - startDistance) / (endDistance - startDistance);
        final start = offsetAtIndex(i - 1, size);
        final end = offsetAtIndex(i, size);
        path.lineToOffset(Offset.lerp(start, end, segmentT)!);
      }
      break;
    }

    return path;
  }

  Offset offsetAtIndex(int index, Size size) {
    return _fit(vertices[index].normalizedOffset, size);
  }

  RouteMarker? markerFor(double progress, Size size) {
    if (vertices.isEmpty) {
      return null;
    }
    if (vertices.length == 1 || totalDistanceMeters == 0) {
      return RouteMarker(offset: offsetAtIndex(0, size), bearingDegrees: 0);
    }

    final target = totalDistanceMeters * progress.clamp(0.0, 1.0).toDouble();
    for (var i = 1; i < vertices.length; i++) {
      if (vertices[i].startsSegment) {
        continue;
      }
      final startDistance = cumulativeDistances[i - 1];
      final endDistance = cumulativeDistances[i];
      if (target <= endDistance && endDistance > startDistance) {
        final segmentT =
            (target - startDistance) / (endDistance - startDistance);
        final start = offsetAtIndex(i - 1, size);
        final end = offsetAtIndex(i, size);
        return RouteMarker(
          offset: Offset.lerp(start, end, segmentT)!,
          bearingDegrees: GeoMath.bearing(points[i - 1], points[i]),
        );
      }
    }

    return RouteMarker(
      offset: offsetAtIndex(vertices.length - 1, size),
      bearingDegrees: _lastBearing(),
    );
  }

  double _lastBearing() {
    for (var i = points.length - 1; i > 0; i--) {
      if (!vertices[i].startsSegment &&
          cumulativeDistances[i] > cumulativeDistances[i - 1]) {
        return GeoMath.bearing(points[i - 1], points[i]);
      }
    }
    return 0;
  }

  Offset _fit(Offset normalized, Size size) {
    const padding = 28.0;
    final drawableWidth = math.max(size.width - padding * 2, 1);
    final drawableHeight = math.max(size.height - padding * 2, 1);
    final scale = math.min(drawableWidth, drawableHeight);
    final left = (size.width - scale) / 2;
    final top = (size.height - scale) / 2;

    return Offset(left + normalized.dx * scale, top + normalized.dy * scale);
  }
}

class RouteVertex {
  const RouteVertex({
    required this.normalizedOffset,
    required this.startsSegment,
  });

  final Offset normalizedOffset;
  final bool startsSegment;
}

class RouteMarker {
  const RouteMarker({required this.offset, required this.bearingDegrees});

  final Offset offset;
  final double bearingDegrees;

  bool get facingRight => bearingDegrees <= 180;
}

extension on Path {
  void moveToOffset(Offset offset) {
    moveTo(offset.dx, offset.dy);
  }

  void lineToOffset(Offset offset) {
    lineTo(offset.dx, offset.dy);
  }
}
