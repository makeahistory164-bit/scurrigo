import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../core/replay/replay_duration.dart';
import '../../data/repository/run_repository.dart';
import '../../data/repository/settings_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character.dart';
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ProviderScope(
      overrides: [
        selectedCharacterProvider.overrideWithValue(
          CharacterCatalog.byId(widget.details.summary.characterId),
        ),
      ],
      child: Scaffold(
        backgroundColor: c.sky,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('RUN REPLAY'),
          actions: [
            ScurrigoTextButton(label: 'スキップ', onPressed: _openSummary),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              scurrigoGutter,
              4,
              scurrigoGutter,
              12,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    label:
                        '${formatDistance(widget.details.summary.distanceMeters)} '
                        'のルートを${ref.watch(characterNameForProvider(widget.details.summary.characterId))}が走るREPLAY',
                    image: true,
                    excludeSemantics: true,
                    child: RouteFieldFrame(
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
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: AnimatedOpacity(
                    opacity: _goalVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: ScurrigoCard(
                      padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
                      child: Row(
                        children: [
                          Icon(CupertinoIcons.flag_fill, color: c.leaf),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${ref.watch(characterNameForProvider(widget.details.summary.characterId))}、'
                              '${formatDistance(widget.details.summary.distanceMeters)} ゴール！',
                              style: textTheme.titleMedium,
                            ),
                          ),
                          ScurrigoTextButton(
                            label: 'もう一度',
                            onPressed: _restart,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
    _summaryTimer = Timer(const Duration(milliseconds: 1200), _openSummary);
  }

  void _openSummary() {
    _summaryTimer?.cancel();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => RunSummaryScreen(details: widget.details),
      ),
    );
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
