import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character.dart';
import '../character/character_naming_screen.dart';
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
        // 初回は「名前をつける → 位置情報の説明」の順。保存のたびに
        // settings が流れてくるので、次のステップへは自動で進む。
        final Widget page;
        if (settings.onboardingCompletedAt != null) {
          page = const RunHomeScreen(key: ValueKey('home'));
        } else if (settings.characterName == null) {
          page = const CharacterNamingScreen(key: ValueKey('naming'));
        } else {
          page = const LocationOnboardingScreen(key: ValueKey('location'));
        }
        return AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          child: page,
        );
      },
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: ScurrigoActivity())),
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = ref.watch(characterNameProvider);

    return Scaffold(
      backgroundColor: c.sky,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter + 4,
                  24,
                  scurrigoGutter + 4,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '2 / 2',
                      textAlign: TextAlign.center,
                      style: textTheme.labelMedium,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: SizedBox(
                            width: 148,
                            height: 148,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ColoredBox(color: c.grass),
                                ),
                                const Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: GrassBand(
                                    height: 46,
                                    showFlowers: false,
                                  ),
                                ),
                                const Center(child: CharacterFront(size: 100)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      header: true,
                      child: Text(
                        '位置情報の使い方',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'SCURRIGOは、RUNの軌跡を記録して「$name」のREPLAYを作るために位置情報を使います。',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: 28),
                    const _OnboardingPoint(
                      icon: CupertinoIcons.play_circle_fill,
                      title: 'RUN中のみ取得',
                      body: 'RUN STARTを押してからRUN FINISHまでの間だけ使います。',
                    ),
                    const _OnboardingPoint(
                      icon: CupertinoIcons.device_phone_portrait,
                      title: '端末内に保存',
                      body: '記録したRUNとGPSの測位点は、この端末の中だけに保存します。',
                    ),
                    const _OnboardingPoint(
                      icon: CupertinoIcons.cloud,
                      title: 'サーバーへ送らない',
                      body: '広告SDK、分析SDK、クラウド同期は使いません。',
                    ),
                    const Spacer(),
                    const SizedBox(height: 24),
                    ScurrigoPrimaryButton(
                      label: 'はじめる',
                      icon: CupertinoIcons.location_fill,
                      tone: ScurrigoButtonTone.leaf,
                      loading: _requesting,
                      onPressed: _requestPermission,
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: ScurrigoTextButton(
                        label: 'あとで',
                        onPressed: _requesting ? null : _completeOnboarding,
                      ),
                    ),
                  ],
                ),
              ),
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

  Future<void> _showLocationDialog(LocationReadiness readiness) async {
    final dialog = locationReadinessDialog(readiness);
    final openSettings = await showScurrigoAlert<bool>(
      context: context,
      title: dialog.title,
      message: dialog.message,
      barrierDismissible: true,
      actions: [
        ScurrigoAlertAction(
          label: '閉じる',
          value: false,
          isDefault: !dialog.opensLocationSettings && !dialog.opensAppSettings,
        ),
        if (dialog.opensLocationSettings || dialog.opensAppSettings)
          const ScurrigoAlertAction(
            label: '設定を開く',
            value: true,
            isDefault: true,
          ),
      ],
    );
    if (openSettings != true) {
      return;
    }
    final locationService = ref.read(locationServiceProvider);
    if (dialog.opensLocationSettings) {
      await locationService.openLocationSettings();
    } else {
      await locationService.openAppSettings();
    }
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: ScurrigoCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.leafLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: c.leaf, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(body, style: textTheme.bodyMedium),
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
