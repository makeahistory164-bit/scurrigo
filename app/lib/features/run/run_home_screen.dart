import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/adventure/adventure_label.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../badges/badge_list_screen.dart';
import '../collection/run_collection_screen.dart';
import '../character/character.dart';
import '../character/character_view.dart';
import '../character/nature_art.dart';
import '../character/pixel_sprite.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_screen.dart';
import 'location_service.dart';
import 'run_active_screen.dart';
import 'run_session_controller.dart';

class RunHomeScreen extends ConsumerStatefulWidget {
  const RunHomeScreen({super.key});

  @override
  ConsumerState<RunHomeScreen> createState() => _RunHomeScreenState();
}

class _RunHomeScreenState extends ConsumerState<RunHomeScreen> {
  bool _checkedRecovery = false;

  /// RUN画面を開いている間（遷移アニメーション中も含む）は true。
  ///
  /// 連打や遷移中のタップで RUN 画面が2枚重なると、カウントダウンを
  /// 中止しても下の1枚が残ってしまうため、ここで受け付けを止める。
  bool _runScreenOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRecovery());
  }

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final runsAsync = ref.watch(completedRunsProvider);
    final runs = runsAsync.valueOrNull ?? const <RunSummary>[];
    final totalDistance = runs.fold<double>(
      0,
      (sum, run) => sum + run.distanceMeters,
    );
    final lastRun = runs.isEmpty ? null : runs.first;
    final preparing =
        ref.watch(runSessionControllerProvider).status ==
        RunSessionStatus.preparing;
    final name = ref.watch(characterNameProvider);

    return Scaffold(
      backgroundColor: c.sky,
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GrassBand(height: 190, showFlowers: false),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      scurrigoGutter,
                      8,
                      scurrigoGutter,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(onOpenSettings: _openSettings),
                        const SizedBox(height: 18),
                        _TotalDistanceCard(
                          totalDistanceMeters: totalDistance,
                          runCount: runs.length,
                        ),
                        const SizedBox(height: 12),
                        _NextAdventureCard(
                          lastDistanceMeters: lastRun?.distanceMeters ?? 0,
                        ),
                        const Spacer(),
                        const SizedBox(height: 16),
                        // ひまわりは1本だけ、ハムスターの隣に。草地の花は
                        // ボタンに隠れるので出さない。
                        ExcludeSemantics(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const CharacterFront(size: 128),
                              const SizedBox(width: 4),
                              PixelSpriteView(
                                sprite: NatureArt.sunflower,
                                size: 64,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          header: true,
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lastRun == null
                              ? 'さあ、最初の冒険へ。'
                              : '前回 ${formatDistance(lastRun.distanceMeters)}'
                                    '・${_monthDay(lastRun.startedAt)}',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(color: c.ink),
                        ),
                        const Spacer(),
                        const SizedBox(height: 16),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ScurrigoPressable(
                                  onTap: _openCollection,
                                  child: const _ButtonLabel(
                                    icon: CupertinoIcons.square_grid_2x2,
                                    label: 'コレクション',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ScurrigoPressable(
                                  onTap: _openBadges,
                                  child: const _ButtonLabel(
                                    icon: CupertinoIcons.rosette,
                                    label: 'バッジ',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ScurrigoPrimaryButton(
                          label: 'RUN START',
                          icon: CupertinoIcons.play_fill,
                          loading: preparing,
                          onPressed: _startRun,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  void _openCollection() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RunCollectionScreen()),
    );
  }

  void _openBadges() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BadgeListScreen()));
  }

  static String _monthDay(DateTime dateTime) {
    final date = dateTime.toLocal();
    return '${date.month}月${date.day}日';
  }

  Future<void> _startRun() async {
    if (_runScreenOpen) {
      return;
    }
    _runScreenOpen = true;
    try {
      final readiness = await ref
          .read(runSessionControllerProvider.notifier)
          .start();
      if (!mounted) {
        return;
      }

      if (readiness == LocationReadiness.ready) {
        await _openRunScreen();
        return;
      }

      await _showLocationDialog(readiness);
    } finally {
      _runScreenOpen = false;
    }
  }

  Future<void> _openRunScreen() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const RunActiveScreen(),
      ),
    );
  }

  Future<void> _showLocationDialog(LocationReadiness readiness) async {
    final dialog = locationReadinessDialog(readiness);
    final action = await showScurrigoAlert<_LocationAction>(
      context: context,
      title: dialog.title,
      message: dialog.message,
      barrierDismissible: true,
      actions: [
        ScurrigoAlertAction(
          label: '閉じる',
          value: _LocationAction.close,
          isDefault: !dialog.opensLocationSettings && !dialog.opensAppSettings,
        ),
        if (dialog.opensLocationSettings)
          const ScurrigoAlertAction(
            label: '設定を開く',
            value: _LocationAction.locationSettings,
            isDefault: true,
          ),
        if (dialog.opensAppSettings)
          const ScurrigoAlertAction(
            label: '設定を開く',
            value: _LocationAction.appSettings,
            isDefault: true,
          ),
      ],
    );
    final controller = ref.read(runSessionControllerProvider.notifier);
    switch (action) {
      case _LocationAction.locationSettings:
        await controller.openLocationSettings();
      case _LocationAction.appSettings:
        await controller.openAppSettings();
      case _LocationAction.close || null:
        break;
    }
  }

  Future<void> _checkRecovery() async {
    if (_checkedRecovery || !mounted) {
      return;
    }
    _checkedRecovery = true;
    final incompleteRuns = await ref
        .read(runRepositoryProvider)
        .getIncompleteRunSummaries();
    if (!mounted || incompleteRuns.isEmpty) {
      return;
    }

    final run = incompleteRuns.first;
    final shouldRestore = await showScurrigoAlert<bool>(
      context: context,
      title: '未完了のRUNがあります',
      message: '${formatDistance(run.distanceMeters)} の記録を復元しますか？',
      actions: const [
        ScurrigoAlertAction(label: '破棄', value: false, isDestructive: true),
        ScurrigoAlertAction(label: '復元', value: true, isDefault: true),
      ],
    );

    if (!mounted || shouldRestore == null) {
      return;
    }

    if (shouldRestore) {
      final restored = await ref
          .read(runSessionControllerProvider.notifier)
          .restore(run.id);
      if (mounted && restored && !_runScreenOpen) {
        _runScreenOpen = true;
        try {
          await _openRunScreen();
        } finally {
          _runScreenOpen = false;
        }
      }
    } else {
      await ref.read(runRepositoryProvider).discardRun(run.id);
    }
  }
}

enum _LocationAction { close, locationSettings, appSettings }

class _Header extends StatelessWidget {
  const _Header({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        const ExcludeSemantics(child: CharacterFront(size: 44)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'SCURRIGO',
                  style: textTheme.titleLarge?.copyWith(letterSpacing: 1.6),
                ),
              ),
              Text('今日も、とっとこ。', style: textTheme.bodySmall),
            ],
          ),
        ),
        ScurrigoBarButton(
          icon: CupertinoIcons.gear,
          label: '設定',
          color: c.muted,
          onPressed: onOpenSettings,
        ),
      ],
    );
  }
}

class _TotalDistanceCard extends StatelessWidget {
  const _TotalDistanceCard({
    required this.totalDistanceMeters,
    required this.runCount,
  });

  final double totalDistanceMeters;
  final int runCount;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final km = (totalDistanceMeters / 1000).toStringAsFixed(2);
    return Semantics(
      label: '累計冒険距離 $km キロメートル、$runCount RUN',
      excludeSemantics: true,
      child: ScurrigoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('累計冒険距離', style: textTheme.labelMedium),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: km, style: textTheme.displayMedium),
                          TextSpan(
                            text: ' km',
                            style: textTheme.titleLarge?.copyWith(
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.leafLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: Text(
                        '$runCount RUN',
                        style: textTheme.labelMedium?.copyWith(
                          color: c.leaf,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 前回の距離から見た、次の冒険ラベルまでの道のり。
class _NextAdventureCard extends StatelessWidget {
  const _NextAdventureCard({required this.lastDistanceMeters});

  final double lastDistanceMeters;

  static const List<double> _thresholds = [
    1000,
    3000,
    5000,
    10000,
    21097.5,
    42195,
  ];

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final next = _thresholds
        .where((meters) => meters > lastDistanceMeters)
        .firstOrNull;
    if (next == null) {
      return const SizedBox.shrink();
    }
    final label = AdventureLabel.forDistance(next);
    final remaining = next - lastDistanceMeters;
    final progress = (lastDistanceMeters / next).clamp(0.0, 1.0);

    return Semantics(
      label: 'つぎの冒険。「$label」まで あと ${formatDistance(remaining)}',
      excludeSemantics: true,
      child: ScurrigoCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PixelSpriteView(sprite: NatureArt.seed, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('つぎの冒険', style: textTheme.labelMedium),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          style: textTheme.titleSmall,
                          children: [
                            TextSpan(text: '「$label」まで あと '),
                            TextSpan(
                              text: formatDistance(remaining),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: c.leaf,
                backgroundColor: c.rule,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
