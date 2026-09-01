import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../replay/route_painter.dart';
import 'run_replay_screen.dart';
import 'run_session_controller.dart';

class RunActiveScreen extends ConsumerWidget {
  const RunActiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(runSessionControllerProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('RUN'),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: PlainRouteView(
                      points: state.validPoints,
                      segments: state.routeSegments,
                      showHamster: state.validPoints.isNotEmpty,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (state.gpsSearching)
                  _StatusBanner(
                    color: colorScheme.tertiaryContainer,
                    textColor: colorScheme.onTertiaryContainer,
                    label: 'GPSを探しています',
                  )
                else
                  _StatusBanner(
                    color: colorScheme.secondaryContainer,
                    textColor: colorScheme.onSecondaryContainer,
                    label: state.validPoints.isEmpty ? 'GPS取得中' : 'GPS記録中',
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: '距離',
                        value: formatDistance(state.distanceMeters),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: '時間',
                        value: formatDuration(state.elapsed.inMilliseconds),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: '平均ペース',
                        value: formatPace(state.avgPaceSecondsPerKm),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: state.status == RunSessionStatus.paused
                            ? () => ref
                                  .read(runSessionControllerProvider.notifier)
                                  .resume()
                            : () => ref
                                  .read(runSessionControllerProvider.notifier)
                                  .pause(),
                        icon: Icon(
                          state.status == RunSessionStatus.paused
                              ? Icons.play_arrow
                              : Icons.pause,
                        ),
                        label: Text(
                          state.status == RunSessionStatus.paused
                              ? '再開'
                              : '一時停止',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: state.status == RunSessionStatus.finishing
                            ? null
                            : () => _finish(context, ref),
                        icon: const Icon(Icons.flag),
                        label: const Text('FINISH'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('RUNを終了しますか？'),
          content: const Text('GPS記録を停止します。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('終了'),
            ),
          ],
        );
      },
    );
    if (confirm != true || !context.mounted) {
      return;
    }

    var saveRun = true;
    final state = ref.read(runSessionControllerProvider);
    if (state.isShortRun) {
      final decision = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text('記録が短すぎます'),
            content: const Text('保存するか、破棄するか選んでください。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('破棄'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('保存'),
              ),
            ],
          );
        },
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.color,
    required this.textColor,
    required this.label,
  });

  final Color color;
  final Color textColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.gps_fixed, size: 18, color: textColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
