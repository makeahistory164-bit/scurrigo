import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/geo/geo_point.dart';
import '../../features/replay/route_painter.dart';
import 'application_directory.dart';

/// 保存済みの値からファイル名だけを取り出す。
///
/// 以前のバージョンは絶対パスを保存していた。iOSはアプリ更新でデータ
/// コンテナのパスが変わるため、その値はいずれ必ず無効になる。基底名だけを
/// 見ることで、旧形式の行も現在のディレクトリで解決できる。
String? thumbnailFileNameOf(String? stored) {
  if (stored == null || stored.isEmpty) {
    return null;
  }
  final normalized = stored.replaceAll(r'\', '/');
  final index = normalized.lastIndexOf('/');
  final name = index == -1 ? normalized : normalized.substring(index + 1);
  return name.isEmpty ? null : name;
}

abstract interface class RunThumbnailGenerator {
  /// 生成したファイル名を返す。絶対パスは返さない。
  Future<String?> generate({
    required String runId,
    required List<List<GeoPoint>> segments,
  });

  /// サムネイルの置き場所。利用できない場合は null。
  Future<Directory?> directory();
}

class NoopRunThumbnailGenerator implements RunThumbnailGenerator {
  const NoopRunThumbnailGenerator();

  @override
  Future<String?> generate({
    required String runId,
    required List<List<GeoPoint>> segments,
  }) async {
    return null;
  }

  @override
  Future<Directory?> directory() async => null;
}

class RouteThumbnailGenerator implements RunThumbnailGenerator {
  const RouteThumbnailGenerator({required this.applicationDirectory});

  static const Size _logicalSize = Size(320, 220);
  static const double _pixelRatio = 2;

  final ApplicationDirectory applicationDirectory;

  @override
  Future<String?> generate({
    required String runId,
    required List<List<GeoPoint>> segments,
  }) async {
    final directory = await _thumbnailDirectory();
    final fileName = '$runId.png';
    final file = File('${directory.path}/$fileName');
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final scaledCanvas = canvas..scale(_pixelRatio);
    final painter = RoutePainter(
      drawingData: RouteDrawingData.fromSegments(segments),
      progress: 1,
      colorScheme: _thumbnailColorScheme,
      showEndpoints: true,
    );

    painter.paint(scaledCanvas, _logicalSize);
    final image = await recorder.endRecording().toImage(
      (_logicalSize.width * _pixelRatio).round(),
      (_logicalSize.height * _pixelRatio).round(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      return null;
    }

    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return fileName;
  }

  @override
  Future<Directory?> directory() => _thumbnailDirectory();

  Future<Directory> _thumbnailDirectory() async {
    final documents = await applicationDirectory.documentsDirectory();
    final directory = Directory('${documents.path}/run_thumbnails');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }
}

const _thumbnailColorScheme = ColorScheme.light(
  primary: Color(0xff2f8f6b),
  onPrimary: Colors.white,
  primaryContainer: Color(0xffb8f1d8),
  onPrimaryContainer: Color(0xff063727),
  secondary: Color(0xff5f6f62),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xffdbe8dc),
  onSecondaryContainer: Color(0xff1b2b20),
  tertiary: Color(0xff7b6235),
  onTertiary: Colors.white,
  tertiaryContainer: Color(0xffffdda5),
  onTertiaryContainer: Color(0xff291800),
  error: Color(0xffba1a1a),
  onError: Colors.white,
  errorContainer: Color(0xffffdad6),
  onErrorContainer: Color(0xff410002),
  surface: Color(0xfffbfdf8),
  onSurface: Color(0xff191c19),
  surfaceContainerHighest: Color(0xffe6eae2),
  onSurfaceVariant: Color(0xff43483f),
  outline: Color(0xff73796f),
  outlineVariant: Color(0xffc3c8be),
);
