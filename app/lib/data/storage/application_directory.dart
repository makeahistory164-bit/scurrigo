import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final applicationDirectoryProvider = Provider<ApplicationDirectory>((ref) {
  return const PlatformApplicationDirectory();
});

abstract interface class ApplicationDirectory {
  Future<Directory> documentsDirectory();
}

class PlatformApplicationDirectory implements ApplicationDirectory {
  const PlatformApplicationDirectory();

  static const _channel = MethodChannel('scurrigo/application_directory');

  @override
  Future<Directory> documentsDirectory() async {
    final path = await _channel.invokeMethod<String>('documentsDirectory');
    if (path == null || path.isEmpty) {
      throw StateError('ドキュメントディレクトリを取得できませんでした');
    }

    return Directory(path);
  }
}
