import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../character/character.dart';

import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../core/geo/geo_point.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character_view.dart';
import '../replay/route_painter.dart';
import 'share_options.dart';

class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.details,
    required this.segments,
    required this.characterName,
    required this.badges,
    required this.options,
    this.photoPath,
  });

  static const size = Size(360, 640);

  final RunDetails details;
  final List<List<GeoPoint>> segments;
  final String characterName;
  final List<EarnedBadge> badges;
  final ShareOptions options;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        options.background == ShareBackground.photo && photoPath != null;
    final child = options.layout == ShareLayout.route
        ? _RouteFirstCard(
            details: details,
            segments: segments,
            characterName: characterName,
            badges: badges,
            options: options,
            photoPath: hasPhoto ? photoPath : null,
          )
        : _MetricsFirstCard(
            details: details,
            segments: segments,
            characterName: characterName,
            badges: badges,
            options: options,
            photoPath: hasPhoto ? photoPath : null,
          );

    // 共有画像は端末のテーマ・文字サイズに左右されない。
    return ProviderScope(
      overrides: [
        selectedCharacterProvider.overrideWithValue(
          CharacterCatalog.byId(details.summary.characterId),
        ),
      ],
      child: Theme(
        data: buildScurrigoTheme(Brightness.light),
        child: MediaQuery(
          data: const MediaQueryData(
            size: size,
            devicePixelRatio: 1,
            textScaler: TextScaler.noScaling,
            platformBrightness: Brightness.light,
          ),
          child: SizedBox.fromSize(size: size, child: child),
        ),
      ),
    );
  }
}

class _RouteFirstCard extends StatelessWidget {
  const _RouteFirstCard({
    required this.details,
    required this.segments,
    required this.characterName,
    required this.badges,
    required this.options,
    required this.photoPath,
  });

  final RunDetails details;
  final List<List<GeoPoint>> segments;
  final String characterName;
  final List<EarnedBadge> badges;
  final ShareOptions options;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final onPhoto = photoPath != null;
    final foreground = onPhoto ? Colors.white : ScurrigoColors.light.ink;
    final muted = onPhoto
        ? Colors.white.withValues(alpha: 0.85)
        : ScurrigoColors.light.muted;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ShareBackground(photoPath: photoPath, overlay: onPhoto),
          if (!onPhoto)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GrassBand(height: 170, flowerCount: 1),
            ),
          Positioned(
            left: 30,
            top: 104,
            width: 300,
            height: 240,
            child: _ShareRoute(
              segments: segments,
              routeColor: onPhoto ? Colors.white : ScurrigoColors.light.leaf,
              outlineColor: onPhoto
                  ? const Color(0x59101208)
                  : Colors.transparent,
              routeWidth: 6,
              outlineWidth: onPhoto ? 11 : 0,
              hamsterSize: 46,
            ),
          ),
          Positioned(
            left: 30,
            right: 30,
            top: 350,
            child: DefaultTextStyle(
              style: TextStyle(color: foreground),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (options.showDistance)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            _distanceNumber(details.summary.distanceMeters),
                            maxLines: 1,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 76,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'KM',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  if (options.showDuration || options.showPace)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          if (options.showDuration)
                            Text(
                              formatDuration(
                                details.summary.duration.inMilliseconds,
                              ),
                              style: TextStyle(
                                color: foreground,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          if (options.showDuration && options.showPace)
                            const SizedBox(width: 22),
                          if (options.showPace)
                            Flexible(
                              child: Text(
                                formatPace(details.summary.avgPaceSecondsPerKm),
                                maxLines: 1,
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (options.showName ||
                      (options.showBadge && badges.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        children: [
                          if (options.showName)
                            _OverlayChip(
                              label: '$characterName と走った',
                              foreground: foreground,
                              onPhoto: onPhoto,
                            ),
                          if (options.showBadge && badges.isNotEmpty)
                            _OverlayChip(
                              label: badges
                                  .map((badge) => badge.definition.name)
                                  .join('・'),
                              icon: Icons.star_border_rounded,
                              foreground: foreground,
                              onPhoto: onPhoto,
                            ),
                        ],
                      ),
                    ),
                  // ブランドは日付と同じ行に置き、バッジと重ねない。
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        if (options.showDate)
                          Text(
                            _shareDate(details.summary.startedAt),
                            style: TextStyle(
                              color: muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        const Spacer(),
                        _Brand(foreground: foreground),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsFirstCard extends StatelessWidget {
  const _MetricsFirstCard({
    required this.details,
    required this.segments,
    required this.characterName,
    required this.badges,
    required this.options,
    required this.photoPath,
  });

  final RunDetails details;
  final List<List<GeoPoint>> segments;
  final String characterName;
  final List<EarnedBadge> badges;
  final ShareOptions options;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final onPhoto = photoPath != null;
    final foreground = onPhoto ? Colors.white : ScurrigoColors.light.ink;
    final muted = onPhoto
        ? Colors.white.withValues(alpha: 0.85)
        : ScurrigoColors.light.muted;
    final panel = onPhoto
        ? Colors.white.withValues(alpha: 0.22)
        : ScurrigoColors.light.panel;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ShareBackground(photoPath: photoPath, overlay: onPhoto),
          if (!onPhoto)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GrassBand(height: 170, flowerCount: 1),
            ),
          Positioned(
            left: 24,
            right: 24,
            top: 88,
            child: Column(
              children: [
                if (options.showName)
                  Text(
                    '$characterName と走った冒険',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.4,
                    ),
                  ),
                if (options.showDistance)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _distanceNumber(details.summary.distanceMeters),
                            style: TextStyle(
                              color: foreground,
                              fontSize: 96,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'KM',
                        style: TextStyle(
                          color: muted,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                if (options.showDuration || options.showPace)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (options.showDuration)
                          _MetricTile(
                            label: '時間',
                            value: formatDuration(
                              details.summary.duration.inMilliseconds,
                            ),
                            panel: panel,
                            foreground: foreground,
                            muted: muted,
                          ),
                        if (options.showDuration && options.showPace)
                          const SizedBox(width: 10),
                        if (options.showPace)
                          _MetricTile(
                            label: 'ペース',
                            value: _paceNumber(
                              details.summary.avgPaceSecondsPerKm,
                            ),
                            panel: panel,
                            foreground: foreground,
                            muted: muted,
                          ),
                      ],
                    ),
                  ),
                if (options.showBadge && badges.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _OverlayChip(
                      label: badges
                          .map((badge) => badge.definition.name)
                          .join('・'),
                      icon: Icons.star_border_rounded,
                      foreground: foreground,
                      onPhoto: onPhoto,
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 40,
            top: 326,
            width: 280,
            height: 144,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: ColoredBox(
                color: onPhoto
                    ? Colors.white.withValues(alpha: 0.2)
                    : ScurrigoColors.light.grass,
                child: _ShareRoute(
                  segments: segments,
                  routeColor: onPhoto
                      ? Colors.white
                      : ScurrigoColors.light.leaf,
                  outlineColor: onPhoto
                      ? const Color(0x59101208)
                      : Colors.transparent,
                  routeWidth: 9,
                  outlineWidth: onPhoto ? 13 : 0,
                  hamsterSize: 36,
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 480,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (options.showDate) ...[
                  Text(
                    _shareDate(details.summary.startedAt),
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                _Brand(foreground: onPhoto ? Colors.white : null),
              ],
            ),
          ),
          if (!onPhoto) ...[
            const Positioned(
              left: 144,
              bottom: 50,
              child: CharacterFront(size: 72),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShareBackground extends StatelessWidget {
  const _ShareBackground({required this.photoPath, required this.overlay});

  final String? photoPath;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: ScurrigoColors.light.sky),
        if (photoPath != null)
          Image.file(
            File(photoPath!),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        if (overlay) const ColoredBox(color: Color(0x47121410)),
      ],
    );
  }
}

class _ShareRoute extends StatelessWidget {
  const _ShareRoute({
    required this.segments,
    required this.routeColor,
    required this.outlineColor,
    required this.routeWidth,
    required this.outlineWidth,
    required this.hamsterSize,
  });

  final List<List<GeoPoint>> segments;
  final Color routeColor;
  final Color outlineColor;
  final double routeWidth;
  final double outlineWidth;
  final double hamsterSize;

  @override
  Widget build(BuildContext context) {
    final drawingData = RouteDrawingData.fromSegments(segments);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final marker = drawingData.markerFor(1, size);
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _ShareRoutePainter(
                drawingData: drawingData,
                routeColor: routeColor,
                outlineColor: outlineColor,
                routeWidth: routeWidth,
                outlineWidth: outlineWidth,
              ),
            ),
            if (marker != null)
              Positioned(
                left: marker.offset.dx - hamsterSize / 2,
                top: marker.offset.dy - hamsterSize / 2,
                child: CharacterRunner(
                  size: hamsterSize,
                  frame: 1,
                  facingRight: marker.facingRight,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ShareRoutePainter extends CustomPainter {
  const _ShareRoutePainter({
    required this.drawingData,
    required this.routeColor,
    required this.outlineColor,
    required this.routeWidth,
    required this.outlineWidth,
  });

  final RouteDrawingData drawingData;
  final Color routeColor;
  final Color outlineColor;
  final double routeWidth;
  final double outlineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawingData.points.isEmpty) {
      return;
    }
    final path = drawingData.pathFor(size, 1);
    if (outlineWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = routeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = routeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ShareRoutePainter oldDelegate) {
    return oldDelegate.drawingData != drawingData ||
        oldDelegate.routeColor != routeColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.routeWidth != routeWidth ||
        oldDelegate.outlineWidth != outlineWidth;
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.panel,
    required this.foreground,
    required this.muted,
  });

  final String label;
  final String value;
  final Color panel;
  final Color foreground;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x262f2a1c),
            offset: Offset(0, 2),
            blurRadius: 12,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: foreground,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip({
    required this.label,
    required this.foreground,
    required this.onPhoto,
    this.icon,
  });

  final String label;
  final Color foreground;
  final bool onPhoto;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onPhoto
            ? Colors.white.withValues(alpha: 0.22)
            : ScurrigoColors.light.panel,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: 5),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 250),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.foreground});

  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final color = foreground ?? ScurrigoColors.light.leaf;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CharacterFront(size: 20),
        const SizedBox(width: 6),
        Text(
          'SCURRIGO',
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.4,
          ),
        ),
      ],
    );
  }
}

String _distanceNumber(double meters) {
  final safeMeters = meters.isFinite
      ? meters.clamp(0.0, double.infinity).toDouble()
      : 0.0;
  return (safeMeters / 1000).toStringAsFixed(2);
}

String _paceNumber(double? secondsPerKm) {
  return formatPace(secondsPerKm).replaceFirst(' /km', '');
}

String _shareDate(DateTime value) {
  final date = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${date.year}.${two(date.month)}.${two(date.day)}';
}
