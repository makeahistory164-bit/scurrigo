import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character.dart';
import '../character/character_view.dart';
import '../replay/route_painter.dart';
import 'run_replay_screen.dart';
import 'run_session_controller.dart';

class RunActiveScreen extends ConsumerWidget {
  const RunActiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(runSessionControllerProvider);
    final c = ScurrigoColors.of(context);

    // カウントダウン中に中止されたら、この画面を閉じてホームへ戻る。
    ref.listen(runSessionControllerProvider.select((s) => s.status), (
      previous,
      next,
    ) {
      final route = ModalRoute.of(context);
      if (previous == RunSessionStatus.countdown &&
          next == RunSessionStatus.idle &&
          context.mounted &&
          route != null &&
          route.isActive) {
        // 自分の画面だけを閉じる（上に別の画面が積まれていても巻き込まない）。
        if (route.isCurrent) {
          Navigator.of(context).pop();
        } else {
          Navigator.of(context).removeRoute(route);
        }
      }
    });

    return ProviderScope(
      overrides: [
        selectedCharacterProvider.overrideWithValue(
          CharacterCatalog.byId(state.characterId),
        ),
      ],
      child: PopScope(
        canPop: state.status == RunSessionStatus.idle,
        child: Scaffold(
          backgroundColor: c.sky,
          body: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 260),
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: state.isCountingDown
                ? _CountdownView(
                    key: const ValueKey('countdown'),
                    state: state,
                    characterName: ref.watch(
                      characterNameForProvider(state.characterId),
                    ),
                    onSkip: () => ref
                        .read(runSessionControllerProvider.notifier)
                        .skipCountdown(),
                    onCancel: () => ref
                        .read(runSessionControllerProvider.notifier)
                        .cancelCountdown(),
                  )
                : _RunningView(
                    key: const ValueKey('running'),
                    state: state,
                    onTogglePause: () {
                      final controller = ref.read(
                        runSessionControllerProvider.notifier,
                      );
                      HapticFeedback.lightImpact();
                      if (state.status == RunSessionStatus.paused) {
                        controller.resume();
                      } else {
                        controller.pause();
                      }
                    },
                    onFinish: state.status == RunSessionStatus.finishing
                        ? null
                        : () => _finish(context, ref),
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final confirm = await showScurrigoAlert<bool>(
      context: context,
      title: 'RUNを終了しますか？',
      message: 'GPSの記録を止めて、REPLAYを作ります。',
      barrierDismissible: true,
      actions: const [
        ScurrigoAlertAction(label: 'キャンセル', value: false),
        ScurrigoAlertAction(label: '終了', value: true, isDefault: true),
      ],
    );
    if (confirm != true || !context.mounted) {
      return;
    }

    var saveRun = true;
    final state = ref.read(runSessionControllerProvider);
    if (state.isShortRun) {
      final decision = await showScurrigoAlert<bool>(
        context: context,
        title: '記録が短すぎます',
        message: '30秒未満、または距離が0のRUNです。保存するか、破棄するか選んでください。',
        actions: const [
          ScurrigoAlertAction(label: '破棄', value: false, isDestructive: true),
          ScurrigoAlertAction(label: '保存', value: true, isDefault: true),
        ],
      );
      if (decision == null || !context.mounted) {
        return;
      }
      saveRun = decision;
    }

    final details = await ref
        .read(runSessionControllerProvider.notifier)
        .finish(saveRun: saveRun);
    if (!context.mounted) {
      return;
    }

    if (details == null) {
      Navigator.of(context).pop();
      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => RunReplayScreen(details: details),
      ),
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({
    super.key,
    required this.state,
    required this.onTogglePause,
    required this.onFinish,
  });

  final RunSessionState state;
  final VoidCallback onTogglePause;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final paused = state.status == RunSessionStatus.paused;
    final statusLabel = paused
        ? '一時停止中'
        : state.gpsSearching
        ? 'GPSを探しています'
        : state.validPoints.isEmpty
        ? 'GPS取得中'
        : 'GPS記録中';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          scurrigoGutter,
          4,
          scurrigoGutter,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: Center(
                child: Semantics(
                  header: true,
                  child: Text(
                    paused ? 'PAUSED' : 'RUNNING',
                    style: textTheme.labelMedium?.copyWith(letterSpacing: 2.4),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                label: 'ルート',
                image: true,
                child: RouteFieldFrame(
                  child: PlainRouteView(
                    points: state.validPoints,
                    segments: state.routeSegments,
                    showHamster: state.validPoints.isNotEmpty,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: StatusPill(
                label: statusLabel,
                searching: state.gpsSearching && !paused,
              ),
            ),
            const SizedBox(height: 12),
            ScurrigoMetricCard(
              label: '距離',
              value: formatDistance(state.distanceMeters),
              large: true,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ScurrigoMetricCard(
                    label: '時間',
                    value: formatDuration(state.elapsed.inMilliseconds),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ScurrigoMetricCard(
                    label: '平均ペース',
                    value: formatPace(state.avgPaceSecondsPerKm),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    // 主ボタンの厚みのぶん、副ボタンの面の高さをそろえる。
                    padding: const EdgeInsets.only(bottom: 5),
                    child: ScurrigoPressable(
                      onTap: onTogglePause,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 17,
                      ),
                      radius: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            paused
                                ? CupertinoIcons.play_fill
                                : CupertinoIcons.pause_fill,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              paused ? '再開' : '一時停止',
                              style: const TextStyle(fontSize: 17),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ScurrigoPrimaryButton(
                    label: 'FINISH',
                    icon: CupertinoIcons.flag_fill,
                    loading: state.status == RunSessionStatus.finishing,
                    onPressed: onFinish,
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

/// RUN START から計測開始までの「よーい」の間（FR-02-7〜9）。
///
/// 画面のどこをタップしてもスキップでき、中止ボタンでホームへ戻れる。
class _CountdownView extends StatefulWidget {
  const _CountdownView({
    super.key,
    required this.state,
    required this.characterName,
    required this.onSkip,
    required this.onCancel,
  });

  final RunSessionState state;
  final String characterName;
  final VoidCallback onSkip;
  final VoidCallback onCancel;

  @override
  State<_CountdownView> createState() => _CountdownViewState();
}

class _CountdownViewState extends State<_CountdownView> {
  @override
  void didUpdateWidget(covariant _CountdownView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.countdownRemaining != widget.state.countdownRemaining) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final remaining = widget.state.countdownRemaining;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasFix = widget.state.hasLocationFix;

    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GrassBand(height: 200, flowerCount: 1),
        ),
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'タップしてすぐにスタート',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.mediumImpact();
                widget.onSkip();
              },
            ),
          ),
        ),
        SafeArea(
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: scurrigoGutter),
              child: Column(
                children: [
                  const SizedBox(height: 44),
                  Text(
                    '${widget.characterName}、よーい',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: textTheme.titleLarge?.copyWith(
                      letterSpacing: 1,
                      color: c.muted,
                    ),
                  ),
                  const Spacer(),
                  // 数字はもともと十分に大きいので、文字サイズ設定での
                  // 拡大は控えめにする（画面からはみ出さないように）。
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: Semantics(
                      liveRegion: true,
                      label: 'スタートまで $remaining 秒',
                      excludeSemantics: true,
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 1.25,
                                end: 1,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          '$remaining',
                          key: ValueKey(remaining),
                          style: textTheme.displayLarge?.copyWith(
                            fontSize: 140,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const ExcludeSemantics(child: CharacterFront(size: 120)),
                  const SizedBox(height: 18),
                  StatusPill(
                    label: hasFix ? 'GPS準備OK' : 'GPSを探しています',
                    searching: !hasFix,
                  ),
                  const Spacer(),
                  Text(
                    'タップですぐにスタート',
                    style: textTheme.bodyMedium?.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: 96),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Center(
                child: ScurrigoPressable(
                  onTap: widget.onCancel,
                  radius: 999,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.xmark),
                      SizedBox(width: 8),
                      Text('中止', style: TextStyle(fontSize: 17)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
