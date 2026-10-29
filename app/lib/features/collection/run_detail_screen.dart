import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/pace_format.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../badges/badge_widgets.dart';
import '../replay/route_painter.dart';
import '../run/run_replay_screen.dart';
import '../share/share_editor_screen.dart';
import 'run_collection_screen.dart';

class RunDetailScreen extends ConsumerWidget {
  const RunDetailScreen({super.key, required this.runId});

  final String runId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(runDetailsProvider(runId));
    final badges =
        ref.watch(earnedBadgesByRunProvider).valueOrNull?[runId] ??
        const <EarnedBadge>[];
    final details = detailsAsync.valueOrNull;
    final c = ScurrigoColors.of(context);

    return Scaffold(
      backgroundColor: c.sky,
      appBar: AppBar(
        title: Text(
          details == null ? 'RUNの記録' : formatRunDate(details.summary.startedAt),
        ),
        actions: [
          if (details != null)
            ScurrigoBarButton(
              icon: CupertinoIcons.share,
              label: 'このRUNを共有',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => ShareEditorScreen(details: details),
                  ),
                );
              },
            ),
          if (details != null)
            ScurrigoBarButton(
              icon: CupertinoIcons.trash,
              label: 'このRUNを削除',
              color: c.danger,
              onPressed: () async {
                final deleted = await confirmAndDeleteRun(
                  context,
                  ref,
                  details.summary,
                );
                if (deleted && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: detailsAsync.when(
          data: (details) {
            if (details == null) {
              return const Center(child: Text('RUNが見つかりません'));
            }
            return _RunDetailBody(details: details, badges: badges);
          },
          loading: () => const Center(child: ScurrigoActivity()),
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
    final weather = summary.runWeather;

    return ListView(
      padding: const EdgeInsets.fromLTRB(scurrigoGutter, 8, scurrigoGutter, 28),
      children: [
        Semantics(
          label: 'ルート',
          image: true,
          excludeSemantics: true,
          child: RouteFieldFrame(
            height: 260,
            child: PlainRouteView(
              points: details.simplifiedPoints,
              segments: details.simplifiedSegments,
              showHamster: details.simplifiedPoints.isNotEmpty,
            ),
          ),
        ),
        const SizedBox(height: 22),
        ScurrigoGroupedSection(
          header: formatRunDateTime(summary.startedAt),
          children: [
            ScurrigoListRow(
              title: '距離',
              value: formatDistance(summary.distanceMeters),
            ),
            ScurrigoListRow(
              title: '時間',
              value: formatDuration(summary.duration.inMilliseconds),
            ),
            ScurrigoListRow(
              title: '平均ペース',
              value: formatPace(summary.avgPaceSecondsPerKm),
            ),
            ScurrigoListRow(
              title: '天気',
              value: weather == null
                  ? '未選択'
                  : '${weather.icon} ${weather.label}',
            ),
          ],
        ),
        const ScurrigoSectionLabel('獲得バッジ'),
        EarnedBadgeWrap(badges: badges),
        const SizedBox(height: 28),
        ScurrigoPrimaryButton(
          label: 'REPLAYを見る',
          icon: CupertinoIcons.play_fill,
          tone: ScurrigoButtonTone.leaf,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => RunReplayScreen(details: details),
              ),
            );
          },
        ),
      ],
    );
  }
}
