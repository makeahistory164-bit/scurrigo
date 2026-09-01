import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../data/repository/run_repository.dart';
import '../../data/storage/run_thumbnail_generator.dart';
import '../badges/badge_list_screen.dart';
import '../badges/badge_widgets.dart';
import '../character/character_view.dart';
import 'run_detail_screen.dart';

class RunCollectionScreen extends ConsumerWidget {
  const RunCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(completedRunsProvider);
    final badgesByRun =
        ref.watch(earnedBadgesByRunProvider).valueOrNull ??
        const <String, List<EarnedBadge>>{};

    return Scaffold(
      appBar: AppBar(
        title: const Text('RUN COLLECTION'),
        actions: [
          IconButton(
            tooltip: 'バッジ',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BadgeListScreen(),
                ),
              );
            },
            icon: const Icon(Icons.workspace_premium),
          ),
        ],
      ),
      body: SafeArea(
        child: runsAsync.when(
          data: (runs) {
            if (runs.isEmpty) {
              return const _EmptyCollection();
            }

            final totalDistance = runs.fold<double>(
              0,
              (sum, run) => sum + run.distanceMeters,
            );
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: _TotalDistanceHeader(
                      totalDistanceMeters: totalDistance,
                      runCount: runs.length,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemCount: runs.length,
                    itemBuilder: (context, index) {
                      final run = runs[index];
                      return _RunCard(
                        run: run,
                        badges: badgesByRun[run.id] ?? const <EarnedBadge>[],
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => RunDetailScreen(runId: run.id),
                            ),
                          );
                        },
                        onLongPress: () => _confirmDelete(context, ref, run),
                      );
                    },
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: Text('コレクションを読み込めませんでした')),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RunSummary run,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('RUNを削除しますか？'),
          content: Text('${formatRunDate(run.startedAt)} の記録を削除します。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('削除'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }

    await ref.read(runRepositoryProvider).deleteRun(run.id);
    ref.invalidate(runDetailsProvider(run.id));
  }
}

class _TotalDistanceHeader extends StatelessWidget {
  const _TotalDistanceHeader({
    required this.totalDistanceMeters,
    required this.runCount,
  });

  final double totalDistanceMeters;
  final int runCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CharacterFront(size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '累計冒険距離',
                    style: textTheme.labelLarge?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDistance(totalDistanceMeters),
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$runCount RUN',
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.run,
    required this.badges,
    required this.onTap,
    required this.onLongPress,
  });

  final RunSummary run;
  final List<EarnedBadge> badges;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _RunThumbnail(path: run.thumbnailPath),
                  const Positioned(
                    right: 8,
                    bottom: 8,
                    child: CharacterRunner(size: 36),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatRunDate(run.startedAt),
                    style: textTheme.labelLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatDistance(run.distanceMeters),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatDuration(run.duration.inMilliseconds),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: EarnedBadgeWrap(badges: badges, compact: true),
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
}

class _RunThumbnail extends ConsumerWidget {
  const _RunThumbnail({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fileName = thumbnailFileNameOf(path);
    if (fileName == null) {
      return const _FallbackThumbnail();
    }

    // DBはファイル名しか持たない。iOSはアプリ更新でコンテナのパスが変わるので、
    // 表示のたびに現在のディレクトリと結合して解決する。
    final directory = ref.watch(thumbnailDirectoryProvider).valueOrNull;
    if (directory == null) {
      return const _FallbackThumbnail();
    }

    return Image.file(
      File('${directory.path}/$fileName'),
      fit: BoxFit.cover,
      errorBuilder: (context, _, _) => const _FallbackThumbnail(),
    );
  }
}

class _FallbackThumbnail extends StatelessWidget {
  const _FallbackThumbnail();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surface,
      child: Center(
        child: Icon(Icons.route, size: 38, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _EmptyCollection extends StatelessWidget {
  const _EmptyCollection();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CharacterFront(size: 86),
            const SizedBox(height: 18),
            Text(
              '冒険アルバムは空です',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'RUNを完了するとカードがここに増えます',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.directions_run),
              label: const Text('最初の冒険に出よう'),
            ),
          ],
        ),
      ),
    );
  }
}
