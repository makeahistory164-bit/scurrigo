import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appInfoServiceProvider = Provider<AppInfoService>((ref) {
  return const PlatformAppInfoService();
});

final appInfoProvider = FutureProvider<AppInfo>((ref) {
  return ref.watch(appInfoServiceProvider).appInfo();
});

abstract interface class AppInfoService {
  Future<AppInfo> appInfo();
}

class PlatformAppInfoService implements AppInfoService {
  const PlatformAppInfoService();

  static const _channel = MethodChannel('scurrigo/app_info');

  @override
  Future<AppInfo> appInfo() async {
    try {
      final result = await _channel.invokeMapMethod<String, String>('appInfo');
      return AppInfo(
        appName: result?['appName'] ?? 'SCURRIGO',
        version: result?['version'] ?? '1.0.0',
        buildNumber: result?['buildNumber'] ?? '1',
      );
    } on MissingPluginException {
      return const AppInfo(
        appName: 'SCURRIGO',
        version: '1.0.0',
        buildNumber: '1',
      );
    }
  }
}

class AppInfo {
  const AppInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
  });

  final String appName;
  final String version;
  final String buildNumber;

  String get versionLabel => '$version ($buildNumber)';
}
