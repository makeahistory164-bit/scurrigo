import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/adventure/adventure_label.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../core/weather/run_weather.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../badges/badge_widgets.dart';
import '../collection/run_collection_screen.dart';
import '../character/character.dart';
import '../character/character_view.dart';
import '../character/nature_art.dart';
import '../character/pixel_sprite.dart';
import '../share/share_editor_screen.dart';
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final adventure = AdventureLabel.forDistance(summary.distanceMeters);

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
          title: const Text('RUN SUMMARY'),
          actions: [
            ScurrigoTextButton(
              label: '完了',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GrassBand(height: 120, flowerCount: 1),
            ),
            SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter,
                  8,
                  scurrigoGutter,
                  140,
                ),
                children: [
                  _AdventureBanner(
                    characterName: ref.watch(
                      characterNameForProvider(
                        widget.details.summary.characterId,
                      ),
                    ),
                    adventure: adventure,
                    distance: formatDistance(summary.distanceMeters),
                  ),
                  const SizedBox(height: 18),
                  ScurrigoGroupedSection(
                    children: [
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
                    ],
                  ),
                  const ScurrigoSectionLabel('今日の天気'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final weather in RunWeather.values)
                        ScurrigoChip(
                          selected: _selectedWeather == weather,
                          onTap: () => _selectWeather(weather),
                          icon: ExcludeSemantics(child: Text(weather.icon)),
                          label: weather.label,
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  ScurrigoSectionLabel(
                    '獲得バッジ',
                    trailing: _loadingBadges
                        ? const ScurrigoActivity(radius: 8)
                        : null,
                  ),
                  if (_loadingBadges && _badges.isEmpty)
                    Text('確認しています…', style: textTheme.bodyMedium)
                  else
                    EarnedBadgeWrap(badges: _badges),
                  const SizedBox(height: 28),
                  ScurrigoPrimaryButton(
                    label: 'SHARE YOUR RUN',
                    icon: CupertinoIcons.share,
                    tone: ScurrigoButtonTone.leaf,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) =>
                              ShareEditorScreen(details: widget.details),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '写真に軌跡と${ref.watch(characterNameForProvider(widget.details.summary.characterId))}を重ねた画像をつくります',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ScurrigoPressable(
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    RunReplayScreen(details: widget.details),
                              ),
                            );
                          },
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: const Center(child: Text('もう一度見る')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ScurrigoPressable(
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => const RunCollectionScreen(),
                              ),
                            );
                          },
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: const Center(child: Text('コレクションへ')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
      // 記録の詳細画面がキャッシュした古い天気を表示しないようにする。
      ref.invalidate(runDetailsProvider(widget.details.summary.id));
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

class _AdventureBanner extends StatelessWidget {
  const _AdventureBanner({
    required this.characterName,
    required this.adventure,
    required this.distance,
  });

  final String characterName;
  final String adventure;
  final String distance;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: '$adventure。$characterNameと $distance の冒険を保存しました',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.sun,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: c.sunDark, offset: const Offset(0, 5))],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 18, 18),
          child: Row(
            children: [
              PixelSpriteView(sprite: NatureArt.sunflower, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adventure,
                      style: textTheme.headlineSmall?.copyWith(
                        color: c.sunText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$characterNameと $distance の冒険を保存しました',
                      style: textTheme.bodyMedium?.copyWith(color: c.sunText),
                    ),
                  ],
                ),
              ),
              const ExcludeSemantics(child: CharacterFront(size: 52)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                label,
                style: textTheme.bodyLarge?.copyWith(
                  color: ScurrigoColors.of(context).muted,
                ),
              ),
            ),
            Text(value, style: textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
