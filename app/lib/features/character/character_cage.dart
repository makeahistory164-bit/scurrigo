import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'cage_simulation.dart';
import 'character.dart';
import 'nature_art.dart';
import 'pixel_sprite.dart';

class CharacterCage extends StatefulWidget {
  const CharacterCage({
    super.key,
    required this.characters,
    required this.selectedCharacterId,
    this.onTap,
  });

  final List<Character> characters;
  final String selectedCharacterId;
  final VoidCallback? onTap;

  @override
  State<CharacterCage> createState() => _CharacterCageState();
}

class _CharacterCageState extends State<CharacterCage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  CageSimulation? _simulation;
  Duration? _lastTick;
  bool _disableAnimations = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _ticker = createTicker(_tick);
  }

  @override
  void didUpdateWidget(covariant CharacterCage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.characters.length != widget.characters.length ||
        List.generate(
          widget.characters.length,
          (i) => i,
        ).any((i) => oldWidget.characters[i].id != widget.characters[i].id)) {
      _simulation = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled && !_disableAnimations && _simulation != null) {
      _simulation!.arrangeStill();
    }
    _disableAnimations = disabled;
    _updateTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _updateTicker();
  }

  void _updateTicker() {
    final running =
        _foreground &&
        !_disableAnimations &&
        TickerMode.valuesOf(context).enabled;
    if (running && !_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    } else if (!running && _ticker.isActive) {
      _ticker.stop();
      _lastTick = null;
    }
  }

  void _tick(Duration elapsed) {
    final last = _lastTick;
    _lastTick = elapsed;
    if (last == null || _simulation == null) return;
    setState(() {
      _simulation!.advance(min(0.1, (elapsed - last).inMicroseconds / 1000000));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_simulation == null ||
            _simulation!.residents.length != widget.characters.length) {
          _simulation = CageSimulation(
            count: widget.characters.length,
            random: Random(),
            selectedIndex: widget.characters.indexWhere(
              (c) => c.id == widget.selectedCharacterId,
            ),
          );
        }
        final simulation = _simulation!;
        simulation.select(
          widget.characters.indexWhere(
            (c) => c.id == widget.selectedCharacterId,
          ),
          still: _disableAnimations,
        );
        final geometry = _CageGeometry(constraints.biggest);
        final order = List.generate(widget.characters.length, (i) => i)
          ..sort(
            (a, b) => simulation.residents[a].position.y.compareTo(
              simulation.residents[b].position.y,
            ),
          );
        final items = <({double depth, Widget child})>[];
        for (final flower in _sunflowers.where((f) => f.y >= 0 && f.y <= 1)) {
          items.add((depth: flower.y, child: _flower(flower, geometry)));
        }
        final grassRandom = Random(7);
        for (var i = 0; i < 46; i++) {
          final u = grassRandom.nextDouble() * 2.3 - 1.15;
          final v = pow(grassRandom.nextDouble(), .8).toDouble();
          items.add((
            depth: v,
            child: Positioned.fill(
              child: CustomPaint(painter: _Tuft(geometry, Point(u, v))),
            ),
          ));
        }
        for (final i in order) {
          final resident = simulation.residents[i];
          final v = resident.position.y;
          final dot = geometry.dot(v);
          final size = 40 * dot;
          final point = geometry.point(resident.position);
          final sprite =
              _disableAnimations || resident.motion == CageMotion.front
              ? widget.characters[i].front
              : widget.characters[i].runFrame(
                  resident.motion == CageMotion.walking
                      ? (resident.frameTime * 7).floor()
                      : 0,
                );
          final flipped =
              !_disableAnimations &&
              resident.motion != CageMotion.front &&
              resident.facesLeft;
          // 透明な余白ではなく、絵の最下段の接地点に影を合わせる。
          final bottomRow = sprite.runs.fold<int>(
            -1,
            (y, run) => max(y, run.y),
          );
          final feet = sprite.runs.where((run) => run.y == bottomRow);
          final footX = feet.isEmpty
              ? sprite.width / 2
              : (feet.map((r) => r.x).reduce(min) +
                        feet.map((r) => r.x + r.width).reduce(max)) /
                    2;
          final foot = Offset(
            (flipped ? sprite.width - footX : footX) * size / sprite.width,
            (bottomRow + 1) * size / sprite.height,
          );
          final top = point.dy - size + 4 * dot;
          final shadowTop = foot.dy - 3.4 * dot;
          items.add((
            depth: v,
            child: Positioned(
              key: ValueKey('cage-resident-$i'),
              left: point.dx - size / 2,
              top: top,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: foot.dx - 13 * dot,
                    top: shadowTop,
                    child: CustomPaint(
                      size: Size(26 * dot, 6.8 * dot),
                      painter: _Shadow(
                        geometry.point(const Point(0, 1)).dy - top - shadowTop,
                      ),
                    ),
                  ),
                  PixelSpriteView(
                    size: size,
                    sprite: sprite,
                    flipHorizontally: flipped,
                  ),
                ],
              ),
            ),
          ));
        }
        items.sort((a, b) => a.depth.compareTo(b.depth));
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: CustomPaint(painter: _Landscape(dark))),
            for (final flower in _sunflowers.where((f) => f.y < 0))
              _flower(flower, geometry),
            Positioned.fill(
              child: CustomPaint(painter: _Fence(geometry, false)),
            ),
            ...items.map((item) => item.child),
            Positioned.fill(
              child: CustomPaint(painter: _Fence(geometry, true)),
            ),
            for (final flower in _sunflowers.where((f) => f.y > 1))
              _flower(flower, geometry),
            Positioned.fill(
              child: ClipPath(
                clipper: _FenceClipper(geometry),
                child: Semantics(
                  label:
                      'ケージ。${widget.characters.map((c) => c.name).join('、')}がいます',
                  button: widget.onTap == null ? null : true,
                  onTap: widget.onTap,
                  excludeSemantics: true,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(onTap: widget.onTap),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _flower(Point<double> flower, _CageGeometry geometry) {
    final dot = geometry.dot(flower.y) * 1.35;
    final point = geometry.point(flower);
    // NatureArt は正方形のキャンバスに収まった既存の絵。
    final size = NatureArt.sunflower.width * dot;
    return Positioned(
      left: point.dx - size / 2,
      top: point.dy - size,
      child: ExcludeSemantics(
        child: PixelSpriteView(sprite: NatureArt.sunflower, size: size),
      ),
    );
  }
}

/// 正典の390pt幅に対する射影。景色は最小高さを持ち、縦だけ伸びる。
class _CageGeometry {
  const _CageGeometry(this.size);
  final Size size;
  double get scale => size.width / 390;
  double dot(double v) => (1.05 + 1.7 * v) * scale;
  Offset point(Point<double> p) => Offset(
    size.width / 2 + p.x * (100 + 76 * p.y) * scale,
    116 * scale + (size.height - 174 * scale) * p.y,
  );
  Path get boundary => Path()
    ..moveTo(point(const Point(-1.04, 0)).dx, point(const Point(-1.04, 0)).dy)
    ..lineTo(point(const Point(1.04, 0)).dx, point(const Point(1.04, 0)).dy)
    ..lineTo(point(const Point(1.04, 1)).dx, point(const Point(1.04, 1)).dy)
    ..lineTo(point(const Point(-1.04, 1)).dx, point(const Point(-1.04, 1)).dy)
    ..close();
}

/// ホームの景色専用の色。UIにはScurrigoColorsを使う。
class HomeMeadowColors {
  const HomeMeadowColors._();
  static const sky = Color(0xffdcefe6);
  static const dusk = Color(0xff5d5868);
  static const cloud = Color(0xfffdf8ea);
  static const duskCloud = Color(0xff777180);
  static const hills = [Color(0xffb7dca6), Color(0xff9fd08f)];
  static const grass = [
    Color(0xffcbe8b4),
    Color(0xffc2e3a9),
    Color(0xffb8dd9e),
    Color(0xffaed793),
    Color(0xffa4d088),
    Color(0xff9ac97d),
    Color(0xff90c272),
    Color(0xff86ba68),
  ];
  static const duskGrass = [
    Color(0xff52634c),
    Color(0xff4c6046),
    Color(0xff465b40),
    Color(0xff40563b),
    Color(0xff3b5136),
    Color(0xff364c32),
    Color(0xff31472e),
    Color(0xff2c422a),
  ];
  static const post = Color(0xff7c6647);
  static const postLight = Color(0xff94805d);
  static const rail = Color(0xff8e7853);
  static const trunk = Color(0xff7a5a38);
  static const tree = Color(0xff4f9862);
  static const treeLight = Color(0xff5fa871);
  static const tuftFar = Color(0xff7fb96a);
  static const tuftNear = Color(0xff5f9f55);
  static const shadow = Color(0x5227462a);
}

final _sunflowers = <Point<double>>[
  for (var i = 0; i < 9; i++) Point(-1.5 + .38 * i, -.13 + (i % 2) * .03),
  for (final p in [
    const Point(1.3, .04),
    const Point(1.72, .1),
    const Point(1.24, .2),
    const Point(1.6, .3),
    const Point(1.2, .42),
    const Point(1.16, .58),
  ]) ...[p, Point(-p.x, p.y + .02)],
  const Point(.8, 1.12),
  const Point(-.8, 1.12),
  const Point(.97, 1.14),
  const Point(-.97, 1.14),
];

class _Landscape extends CustomPainter {
  const _Landscape(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final g = _CageGeometry(size);
    final s = g.scale;
    final paint = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, Color c) {
      canvas.drawRect(
        Rect.fromLTWH(x * s, y * s, w * s, h * s),
        paint..color = c,
      );
    }

    canvas.drawRect(
      Offset.zero & size,
      paint..color = dark ? HomeMeadowColors.dusk : HomeMeadowColors.sky,
    );
    final cloudColor = dark
        ? HomeMeadowColors.duskCloud
        : HomeMeadowColors.cloud;
    for (final p in [
      const Point(42.0, 8.0),
      const Point(265.0, 12.0),
      const Point(164.0, 6.0),
    ]) {
      rect(p.x, p.y + 5, 32, 5, cloudColor);
      rect(p.x + 5, p.y, 20, 5, cloudColor);
    }
    // 雲の下に空を残す。ケージやキャラの射影は変えない。
    const sceneryOffset = 22.0;
    for (var i = 0; i < 2; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset((i == 0 ? 70 : 320) * s, (60 + sceneryOffset) * s),
          width: (i == 0 ? 340 : 380) * s,
          height: (i == 0 ? 68 : 88) * s,
        ),
        paint
          ..color = dark
              ? HomeMeadowColors.duskGrass[i]
              : HomeMeadowColors.hills[i],
      );
    }
    final random = Random(7);
    for (var i = 0; i < 9; i++) {
      final x = i * 48 - 6 + random.nextDouble() * 18;
      final t = (.6 + random.nextDouble() * .6) * 7;
      rect(x + t, 52 + sceneryOffset - t * 2, t, t * 2, HomeMeadowColors.trunk);
      rect(
        x,
        52 + sceneryOffset - t * 3.6,
        t * 3,
        t * 2.3,
        HomeMeadowColors.tree,
      );
      rect(
        x + t * .5,
        52 + sceneryOffset - t * 4.4,
        t * 2,
        t,
        HomeMeadowColors.treeLight,
      );
    }
    var y = (52 + sceneryOffset) * s;
    var h = 9 * s;
    final bands = dark ? HomeMeadowColors.duskGrass : HomeMeadowColors.grass;
    for (var i = 0; i < bands.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, i == 7 ? max(0, size.height - y) : h),
        paint..color = bands[i],
      );
      y += h;
      h *= 1.42;
    }
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => oldDelegate.dark != dark;
}

class _Fence extends CustomPainter {
  const _Fence(this.geometry, this.front);
  final _CageGeometry geometry;
  final bool front;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = c);
    final v = front ? 1.0 : 0.0;
    final d = geometry.dot(v);
    for (var i = 0; i <= 8; i++) {
      final p = geometry.point(Point(-1.04 + 2.08 * i / 8, v));
      rect(p.dx - 2 * d, p.dy - 15 * d, 4 * d, 17 * d, HomeMeadowColors.post);
      rect(
        p.dx - 2 * d,
        p.dy - 15 * d,
        1.3 * d,
        17 * d,
        HomeMeadowColors.postLight,
      );
    }
    final left = geometry.point(Point(-1.04, v));
    final right = geometry.point(Point(1.04, v));
    for (final k in front ? [9.5, 4.5] : [11.0, 6.0]) {
      rect(
        front ? 0 : left.dx,
        left.dy - k * d,
        front ? size.width : right.dx - left.dx,
        (front ? 2.8 : 2.5) * d,
        HomeMeadowColors.rail,
      );
    }
    if (!front) {
      for (final side in [-1.04, 1.04]) {
        for (final k in [11, 6]) {
          final a = geometry.point(Point(side, 0));
          final b = geometry.point(Point(side, 1));
          canvas.drawLine(
            a - Offset(0, k * geometry.dot(0)),
            b - Offset(0, k * geometry.dot(1)),
            (paint
              ..color = HomeMeadowColors.rail
              ..strokeWidth = 5 * geometry.scale),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Fence oldDelegate) =>
      oldDelegate.geometry.size != geometry.size || oldDelegate.front != front;
}

class _Shadow extends CustomPainter {
  const _Shadow(this.frontLimit);
  final double frontLimit;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, max(0, frontLimit)));
    canvas.drawOval(
      Offset.zero & size,
      Paint()..color = HomeMeadowColors.shadow,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Shadow oldDelegate) =>
      oldDelegate.frontLimit != frontLimit;
}

class _FenceClipper extends CustomClipper<Path> {
  const _FenceClipper(this.geometry);
  final _CageGeometry geometry;
  @override
  Path getClip(Size size) => geometry.boundary;
  @override
  bool shouldReclip(_FenceClipper oldClipper) =>
      geometry.size != oldClipper.geometry.size;
}

class _Tuft extends CustomPainter {
  const _Tuft(this.geometry, this.position);
  final _CageGeometry geometry;
  final Point<double> position;
  @override
  void paint(Canvas canvas, Size size) {
    final p = geometry.point(position);
    final d = geometry.dot(position.y) * .95;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = position.y < .5
          ? HomeMeadowColors.tuftFar
          : HomeMeadowColors.tuftNear;
    for (final x in [-3.0, -.6, 2.0]) {
      final height = x == -.6 ? 5 * d : 3 * d;
      canvas.drawRect(
        Rect.fromLTWH(p.dx + x * d, p.dy - height, 1.2 * d, height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Tuft oldDelegate) =>
      geometry.size != oldDelegate.geometry.size ||
      position != oldDelegate.position;
}
