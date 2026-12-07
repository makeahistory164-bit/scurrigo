import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final shareServiceProvider = Provider<ShareService>((ref) {
  return const MethodChannelShareService();
});

abstract interface class ShareService {
  Future<String?> pickPhoto();

  Future<String?> takePhoto();

  Future<void> openSettings();

  Future<bool> shareImage(String path);
}

class MethodChannelShareService implements ShareService {
  const MethodChannelShareService();

  static const _channel = MethodChannel('scurrigo/share');

  @override
  Future<String?> pickPhoto() => _channel.invokeMethod<String>('pickPhoto');

  @override
  Future<String?> takePhoto() => _channel.invokeMethod<String>('takePhoto');

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<bool> shareImage(String path) async {
    return await _channel.invokeMethod<bool>('shareImage', <String, Object>{
          'path': path,
        }) ??
        false;
  }
}
