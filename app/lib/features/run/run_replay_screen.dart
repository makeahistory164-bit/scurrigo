import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/replay/replay_duration.dart';
import '../../data/repository/run_repository.dart';
import '../../data/repository/settings_repository.dart';
import '../replay/route_painter.dart';
import 'run_summary_screen.dart';

class RunReplayScreen extends ConsumerStatefulWidget {
  const RunReplayScreen({super.key, required this.details});

  final RunDetails details;

  @override
  ConsumerState<RunReplayScreen> createState() => _RunReplayScreenState();
}

class _RunReplayScreenState extends ConsumerState<RunReplayScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _summaryTimer;
  bool _goalVisible = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ReplayDuration.forDistance(
        widget.details.summary.distanceMeters,
      ),
    )..addStatusListener(_handleStatus);
    _startReplay();
  }

  @override
  void dispose() {
    _summaryTimer?.cancel();
    _controller
      ..removeStatusListener(_handleStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routeSegments = widget.details.simplifiedSegments.isEmpty
        ? [widget.details.validPoints]
        : widget.details.simplifiedSegments;
    final routePoints = [for (final segment in routeSegments) ...segment];
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('RUN REPLAY'),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  // 走行アニメは再生時間に依存させず、常に 8fps で回す。
                  final elapsedMs =
                      _controller.value *
                      (_controller.duration?.inMilliseconds ?? 0);
                  return PlainRouteView(
                    points: routePoints,
                    segments: routeSegments,
                    progress: _controller.value,
                    showHamster: routePoints.isNotEmpty,
                    runFrame: (elapsedMs / 125).floor(),
                  );
                },
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: AnimatedOpacity(
                opacity: _goalVisible ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.flag, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${formatDistance(widget.details.summary.distanceMeters)} ゴール',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _restart,
                          child: const Text('もう一度'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    setState(() {
      _goalVisible = true;
    });
    _summaryTimer?.cancel();
    _summaryTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RunSummaryScreen(details: widget.details),
        ),
      );
    });
  }

  void _restart() {
    _summaryTimer?.cancel();
    setState(() {
      _goalVisible = false;
    });
    _controller
      ..reset()
      ..forward();
    _trackReplayStart();
  }

  void _startReplay() {
    _controller.forward();
    _trackReplayStart();
  }

  void _trackReplayStart() {
    unawaited(
      ref
          .read(settingsRepositoryProvider)
          .incrementReplayPlayCount()
          .catchError((Object _) => 0),
    );
  }
}
