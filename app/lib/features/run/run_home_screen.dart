import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/adventure/adventure_label.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../badges/badge_list_screen.dart';
import '../collection/run_collection_screen.dart';
import '../character/character.dart';
import '../character/character_cage.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_screen.dart';
import 'location_service.dart';
import '../store/friends_screen.dart';
import '../store/store_provider.dart';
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

    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark
          ? HomeMeadowColors.duskGrass.last
          : HomeMeadowColors.grass.last,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: dark ? HomeMeadowColors.dusk : HomeMeadowColors.sky,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        MediaQuery.paddingOf(context).top + 8,
                        16,
                        0,
                      ),
                      child: Column(
                        children: [
                          _Header(onOpenSettings: _openSettings),
                          const SizedBox(height: 12),
                          _AdventureBar(
                            totalDistanceMeters: totalDistance,
                            runCount: runs.length,
                            lastDistanceMeters: lastRun?.distanceMeters ?? 0,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: _MeadowHeight(
                      minHeight: 438 * MediaQuery.sizeOf(context).width / 390,
                      child: CharacterCage(
                        characters: ref.watch(ownedCharactersProvider),
                        selectedCharacterId: ref
                            .watch(selectedCharacterProvider)
                            .id,
                        onTap:
                            _runScreenOpen ||
                                ref.watch(characterChangesLockedProvider)
                            ? null
                            : () => openFriends(context, ref),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.panel,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            lastRun == null
                                ? 'さあ、最初の冒険へ。'
                                : '前回 ${formatDistance(lastRun.distanceMeters)}・${_monthDay(lastRun.startedAt)}',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      scurrigoGutter,
                      10,
                      scurrigoGutter,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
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
                ],
              ),
            ),
          ],
        ),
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

/// 累計と、前回の距離を基準にした次の冒険を1枚にまとめる。
class _AdventureBar extends StatelessWidget {
  const _AdventureBar({
    required this.totalDistanceMeters,
    required this.runCount,
    required this.lastDistanceMeters,
  });
  final double totalDistanceMeters;
  final int runCount;
  final double lastDistanceMeters;
  static const _thresholds = [
    1000.0,
    3000.0,
    5000.0,
    10000.0,
    21097.5,
    42195.0,
  ];

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final text = Theme.of(context).textTheme;
    final km = (totalDistanceMeters / 1000).toStringAsFixed(2);
    final next = _thresholds.where((m) => m > lastDistanceMeters).firstOrNull;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: '累計冒険距離 $km キロメートル、$runCount RUN',
            excludeSemantics: true,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '累計 ', style: text.bodySmall),
                      TextSpan(text: km, style: text.titleLarge),
                      TextSpan(text: ' km', style: text.bodySmall),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.leafLight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$runCount RUN',
                    style: text.labelSmall?.copyWith(color: c.leaf),
                  ),
                ),
              ],
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 4),
            Text(
              'つぎの「${AdventureLabel.forDistance(next)}」まで あと ${formatDistance(next - lastDistanceMeters)}',
              style: text.bodySmall?.copyWith(color: c.ink),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (lastDistanceMeters / next).clamp(0.0, 1.0),
                minHeight: 5,
                color: c.leaf,
                backgroundColor: c.rule,
              ),
            ),
          ],
        ],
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

/// 景色の最小の高さを、中身を測らずに親へ伝える。
///
/// [CharacterCage] は [LayoutBuilder] を使うので固有の高さを持てず、
/// [SliverFillRemaining] が測ろうとすると例外になる。
class _MeadowHeight extends SingleChildRenderObjectWidget {
  const _MeadowHeight({required this.minHeight, required super.child});

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeadowHeight(minHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeadowHeight renderObject,
  ) {
    renderObject.minHeight = minHeight;
  }
}

class _RenderMeadowHeight extends RenderProxyBox {
  _RenderMeadowHeight(this._minHeight);

  double _minHeight;

  set minHeight(double value) {
    if (value == _minHeight) {
      return;
    }
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => _minHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _minHeight;
}
