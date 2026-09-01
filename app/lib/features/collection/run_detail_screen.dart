import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../data/repository/run_repository.dart';
import '../badges/badge_widgets.dart';
import '../replay/route_painter.dart';
import '../run/run_replay_screen.dart';

class RunDetailScreen extends ConsumerWidget {
  const RunDetailScreen({super.key, required this.runId});

  final String runId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(runDetailsProvider(runId));
    final badges =
        ref.watch(earnedBadgesByRunProvider).valueOrNull?[runId] ??
        const <EarnedBadge>[];

    return Scaffold(
      appBar: AppBar(title: const Text('RUN DETAIL')),
      body: SafeArea(
        child: detailsAsync.when(
          data: (details) {
            if (details == null) {
              return const Center(child: Text('RUNが見つかりません'));
            }
            return _RunDetailBody(details: details, badges: badges);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: Text('RUNを読み込めませんでした')),
        ),
      ),
    );
  }
}

class _RunDetailBody extends StatelessWidget {
  const _RunDetailBody({required this.details, required this.badges});

  final RunDetails details;
  final List<EarnedBadge> badges;

  @override
  Widget build(BuildContext context) {
    final summary = details.summary;
    final textTheme = Theme.of(context).textTheme;
    final weather = summary.runWeather;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        SizedBox(
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: PlainRouteView(
              points: details.simplifiedPoints,
              segments: details.simplifiedSegments,
              showHamster: details.simplifiedPoints.isNotEmpty,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          formatRunDateTime(summary.startedAt),
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        _MetricRow(label: '距離', value: formatDistance(summary.distanceMeters)),
        _MetricRow(
          label: '時間',
          value: formatDuration(summary.duration.inMilliseconds),
        ),
        _MetricRow(
          label: '平均ペース',
          value: formatPace(summary.avgPaceSecondsPerKm),
        ),
        _MetricRow(
          label: '天気',
          value: weather == null ? '未選択' : '${weather.icon} ${weather.label}',
        ),
        const SizedBox(height: 18),
        Text(
          '獲得バッジ',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        EarnedBadgeWrap(badges: badges),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RunReplayScreen(details: details),
              ),
            );
          },
          icon: const Icon(Icons.play_arrow),
          label: const Text('REPLAYを見る'),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                value,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
