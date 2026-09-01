import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import '../character/character_view.dart';
import '../run/location_service.dart';
import '../run/run_home_screen.dart';

class OnboardingGate extends ConsumerWidget {
  const OnboardingGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    return settingsAsync.when(
      data: (settings) {
        if (settings.onboardingCompletedAt == null) {
          return const LocationOnboardingScreen();
        }
        return const RunHomeScreen();
      },
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (_, _) => const Scaffold(
        body: SafeArea(child: Center(child: Text('起動できませんでした'))),
      ),
    );
  }
}

class LocationOnboardingScreen extends ConsumerStatefulWidget {
  const LocationOnboardingScreen({super.key});

  @override
  ConsumerState<LocationOnboardingScreen> createState() =>
      _LocationOnboardingScreenState();
}

class _LocationOnboardingScreenState
    extends ConsumerState<LocationOnboardingScreen> {
  bool _requesting = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: CharacterFront(size: 92),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              '位置情報の使い方',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'SCURRIGOは、RUNの軌跡を記録してハムスターのREPLAYを作るために位置情報を使います。',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            const _OnboardingPoint(
              icon: Icons.directions_run,
              title: 'RUN中のみ取得',
              body: 'RUN STARTを押してからRUN FINISHまでの間だけ使います。',
            ),
            const _OnboardingPoint(
              icon: Icons.phone_iphone,
              title: '端末内に保存',
              body: '記録したRUNとGPSの測位点は、この端末の中だけに保存します。',
            ),
            const _OnboardingPoint(
              icon: Icons.cloud_off,
              title: 'サーバーへ送らない',
              body: '広告SDK、分析SDK、クラウド同期は使いません。',
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _requesting ? null : _requestPermission,
              icon: _requesting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.location_on),
              label: const Text('はじめる'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _requesting ? null : _completeOnboarding,
              child: const Text('あとで'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestPermission() async {
    setState(() {
      _requesting = true;
    });

    final readiness = await ref.read(locationServiceProvider).ensureReady();
    if (!mounted) {
      return;
    }

    setState(() {
      _requesting = false;
    });

    if (readiness != LocationReadiness.ready) {
      await _showLocationDialog(readiness);
    }
    if (!mounted) {
      return;
    }

    await _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    await ref.read(settingsRepositoryProvider).completeOnboarding();
  }

  Future<void> _showLocationDialog(LocationReadiness readiness) {
    final dialog = locationReadinessDialog(readiness);
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(dialog.title),
          content: Text(dialog.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('閉じる'),
            ),
            if (dialog.opensLocationSettings)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref.read(locationServiceProvider).openLocationSettings();
                },
                child: const Text('位置情報設定'),
              ),
            if (dialog.opensAppSettings)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref.read(locationServiceProvider).openAppSettings();
                },
                child: const Text('アプリ設定'),
              ),
          ],
        );
      },
    );
  }
}

class _OnboardingPoint extends StatelessWidget {
  const _OnboardingPoint({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

LocationReadinessDialog locationReadinessDialog(LocationReadiness readiness) {
  return switch (readiness) {
    LocationReadiness.serviceDisabled => const LocationReadinessDialog(
      title: '位置情報サービスがオフです',
      message:
          '端末の位置情報サービスがオフです。設定アプリで「プライバシーとセキュリティ」'
          '→「位置情報サービス」をオンにしてください。',
      opensLocationSettings: true,
    ),
    LocationReadiness.denied => const LocationReadinessDialog(
      title: '位置情報が必要です',
      message:
          'RUNを記録するには位置情報の許可が必要です。設定アプリでSCURRIGOの'
          '位置情報を「Appの使用中のみ許可」にしてください。',
      opensAppSettings: true,
    ),
    LocationReadiness.deniedForever => const LocationReadinessDialog(
      title: '位置情報が許可されていません',
      message:
          'RUNを記録できないのは、SCURRIGOの位置情報が許可されていないためです。'
          '設定アプリでSCURRIGOを開き、位置情報を「Appの使用中のみ許可」にしてください。',
      opensAppSettings: true,
    ),
    LocationReadiness.unavailable => const LocationReadinessDialog(
      title: '位置情報を利用できません',
      message: 'この端末では位置情報を利用できません。位置情報に対応した端末でRUNを記録してください。',
    ),
    LocationReadiness.ready => const LocationReadinessDialog(
      title: '',
      message: '',
    ),
  };
}

class LocationReadinessDialog {
  const LocationReadinessDialog({
    required this.title,
    required this.message,
    this.opensAppSettings = false,
    this.opensLocationSettings = false,
  });

  final String title;
  final String message;
  final bool opensAppSettings;
  final bool opensLocationSettings;
}
