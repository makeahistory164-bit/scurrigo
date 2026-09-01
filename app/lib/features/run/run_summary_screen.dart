import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/adventure/adventure_label.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../core/weather/run_weather.dart';
import '../../data/repository/run_repository.dart';
import '../badges/badge_widgets.dart';
import '../collection/run_collection_screen.dart';
import '../character/character_view.dart';
import 'run_replay_screen.dart';

class RunSummaryScreen extends ConsumerStatefulWidget {
  const RunSummaryScreen({super.key, required this.details});

  final RunDetails details;

  @override
  ConsumerState<RunSummaryScreen> createState() => _RunSummaryScreenState();
}

class _RunSummaryScreenState extends ConsumerState<RunSummaryScreen> {
  RunWeather? _selectedWeather;
  List<EarnedBadge> _badges = const [];
  bool _loadingBadges = true;

  @override
  void initState() {
    super.initState();
    _selectedWeather = widget.details.summary.runWeather;
    WidgetsBinding.instance.addPostFrameCallback((_) => _evaluateBadges());
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.details.summary;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final adventure = AdventureLabel.forDistance(summary.distanceMeters);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('RUN SUMMARY'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const CharacterFront(size: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            adventure,
                            style: textTheme.titleLarge?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '保存しました',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SummaryMetric(
              label: '距離',
              value: formatDistance(summary.distanceMeters),
            ),
            _SummaryMetric(
              label: '時間',
              value: formatDuration(summary.duration.inMilliseconds),
            ),
            _SummaryMetric(
              label: '平均ペース',
              value: formatPace(summary.avgPaceSecondsPerKm),
            ),
            const SizedBox(height: 6),
            Text(
              '今日の天気',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final weather in RunWeather.values)
                  ChoiceChip(
                    selected: _selectedWeather == weather,
                    onSelected: (_) => _selectWeather(weather),
                    avatar: Text(weather.icon),
                    label: Text(weather.label),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              '獲得バッジ',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (_loadingBadges)
              const LinearProgressIndicator()
            else
              EarnedBadgeWrap(badges: _badges),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => RunReplayScreen(details: widget.details),
                  ),
                );
              },
              icon: const Icon(Icons.replay),
              label: const Text('もう一度見る'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const RunCollectionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.collections_bookmark),
              label: const Text('コレクションへ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _evaluateBadges() async {
    setState(() {
      _loadingBadges = true;
    });
    late final List<EarnedBadge> badges;
    try {
      badges = await ref
          .read(runRepositoryProvider)
          .evaluateBadgesForRun(widget.details.summary.id);
    } on Object {
      badges = const [];
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _badges = badges;
      _loadingBadges = false;
    });
  }

  Future<void> _selectWeather(RunWeather weather) async {
    setState(() {
      _selectedWeather = weather;
      _loadingBadges = true;
    });
    late final List<EarnedBadge> badges;
    try {
      badges = await ref
          .read(runRepositoryProvider)
          .updateRunWeather(runId: widget.details.summary.id, weather: weather);
    } on Object {
      badges = _badges;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _badges = badges;
      _loadingBadges = false;
    });
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                value,
                style: textTheme.titleLarge?.copyWith(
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
