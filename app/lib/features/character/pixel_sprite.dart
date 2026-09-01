import 'package:flutter/material.dart';

/// 1文字＝1ピクセルの行データを、矩形の並びとして保持する。
///
/// 行を走査して同色の連続をひとつの矩形にまとめるため、描画時のコストは
/// ピクセル数ではなく「色が変わる回数」に比例する。
class PixelSprite {
  PixelSprite({required this.rows, required this.palette})
    : assert(rows.isNotEmpty, 'rows が空'),
      width = rows.first.length,
      height = rows.length,
      _runs = _buildRuns(rows, palette);

  final List<String> rows;
  final Map<String, Color> palette;
  final int width;
  final int height;
  final List<PixelRun> _runs;

  List<PixelRun> get runs => _runs;

  static List<PixelRun> _buildRuns(
    List<String> rows,
    Map<String, Color> palette,
  ) {
    final result = <PixelRun>[];
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      var x = 0;
      while (x < row.length) {
        final ch = row[x];
        final color = palette[ch];
        if (color == null) {
          x++;
          continue;
        }
        var w = 1;
        while (x + w < row.length && row[x + w] == ch) {
          w++;
        }
        result.add(PixelRun(x: x, y: y, width: w, color: color));
        x += w;
      }
    }
    return result;
  }
}

class PixelRun {
  const PixelRun({
    required this.x,
    required this.y,
    required this.width,
    required this.color,
  });

  final int x;
  final int y;
  final int width;
  final Color color;
}

class PixelSpritePainter extends CustomPainter {
  const PixelSpritePainter({required this.sprite});

  final PixelSprite sprite;

  @override
  void paint(Canvas canvas, Size size) {
    if (sprite.width == 0 || sprite.height == 0) {
      return;
    }
    final sx = size.width / sprite.width;
    final sy = size.height / sprite.height;
    // 端数拡大でピクセル間に隙間が出ないよう、わずかに重ねて塗る。
    final overlapX = sx * 0.02;
    final overlapY = sy * 0.02;
    final paint = Paint()..isAntiAlias = false;

    for (final run in sprite.runs) {
      paint.color = run.color;
      canvas.drawRect(
        Rect.fromLTWH(
          run.x * sx,
          run.y * sy,
          run.width * sx + overlapX,
          sy + overlapY,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PixelSpritePainter oldDelegate) =>
      !identical(oldDelegate.sprite, sprite);
}

/// スプライト1枚を描くだけのウィジェット。左右反転に対応する。
class PixelSpriteView extends StatelessWidget {
  const PixelSpriteView({
    super.key,
    required this.sprite,
    required this.size,
    this.flipHorizontally = false,
  });

  final PixelSprite sprite;
  final double size;
  final bool flipHorizontally;

  @override
  Widget build(BuildContext context) {
    final painted = CustomPaint(
      size: Size.square(size),
      painter: PixelSpritePainter(sprite: sprite),
    );
    if (!flipHorizontally) {
      return painted;
    }
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(-1, 1, 1),
      child: painted,
    );
  }
}
