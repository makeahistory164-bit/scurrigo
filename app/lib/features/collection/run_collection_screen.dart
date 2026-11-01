import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../core/format/distance_format.dart';
import '../../core/format/duration_format.dart';
import '../../data/repository/run_repository.dart';
import '../../data/storage/run_thumbnail_generator.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../badges/badge_list_screen.dart';
import '../badges/badge_widgets.dart';
import '../character/character_view.dart';
import '../character/nature_art.dart';
import '../character/pixel_sprite.dart';
import '../share/share_editor_screen.dart';
import 'run_detail_screen.dart';

class RunCollectionScreen extends ConsumerWidget {
  const RunCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(completedRunsProvider);
    final badgesByRun =
        ref.watch(earnedBadgesByRunProvider).valueOrNull ??
        const <String, List<EarnedBadge>>{};
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return ScurrigoLargeTitlePage(
      title: 'コレクション',
      trailing: ScurrigoBarButton(
        icon: CupertinoIcons.rosette,
        label: 'バッジ',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const BadgeListScreen()),
          );
        },
      ),
      slivers: runsAsync.when(
        data: (runs) {
          if (runs.isEmpty) {
            return const [
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyCollection(),
              ),
            ];
          }

          final totalDistance = runs.fold<double>(
            0,
            (sum, run) => sum + run.distanceMeters,
          );
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter,
                  8,
                  scurrigoGutter,
                  16,
                ),
                child: _TotalDistanceHeader(
                  totalDistanceMeters: totalDistance,
                  runCount: runs.length,
                ),
              ),
            ),
            SliverSafeArea(
              top: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter,
                  0,
                  scurrigoGutter,
                  24,
                ),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    // 文字の拡大（Dynamic Type）に合わせてカードを伸ばす。
                    mainAxisExtent: 116 + 124 * textScale,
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
                      onLongPress: () => _showRunActions(context, ref, run),
                    );
                  },
                ),
              ),
            ),
          ];
        },
        loading: () => const [
          SliverFillRemaining(child: Center(child: ScurrigoActivity())),
        ],
        error: (_, _) => const [
          SliverFillRemaining(child: Center(child: Text('コレクションを読み込めませんでした'))),
        ],
      ),
    );
  }

  Future<void> _showRunActions(
    BuildContext context,
    WidgetRef ref,
    RunSummary run,
  ) async {
    HapticFeedback.mediumImpact();
    final action = await showCupertinoModalPopup<_RunAction>(
      context: context,
      builder: (context) {
        return CupertinoActionSheet(
          title: Text(
            '${formatRunDate(run.startedAt)}・${formatDistance(run.distanceMeters)}',
          ),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(context).pop(_RunAction.share),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.share, size: 20),
                  SizedBox(width: 8),
                  Text('共有'),
                ],
              ),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(context).pop(_RunAction.delete),
              child: const Text('このRUNを削除'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('キャンセル'),
          ),
        );
      },
    );
    if (action == null || !context.mounted) {
      return;
    }
    if (action == _RunAction.delete) {
      await confirmAndDeleteRun(context, ref, run);
      return;
    }

    final details = await ref.read(runRepositoryProvider).getRunDetails(run.id);
    if (!context.mounted) {
      return;
    }
    if (details == null) {
      await showScurrigoAlert<void>(
        context: context,
        title: 'RUNを開けませんでした',
        message: 'このRUNの記録が見つかりません。',
        actions: const [ScurrigoAlertAction(label: 'OK', value: null)],
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ShareEditorScreen(details: details),
      ),
    );
  }
}

enum _RunAction { share, delete }

/// RUNの削除を確認してから消す。コレクションと詳細の両方から使う。
Future<bool> confirmAndDeleteRun(
  BuildContext context,
  WidgetRef ref,
  RunSummary run,
) async {
  final confirmed = await showScurrigoAlert<bool>(
    context: context,
    title: 'RUNを削除しますか？',
    message: '${formatRunDate(run.startedAt)} の記録を削除します。この操作は元に戻せません。',
    barrierDismissible: true,
    actions: const [
      ScurrigoAlertAction(label: 'キャンセル', value: false, isDefault: true),
      ScurrigoAlertAction(label: '削除', value: true, isDestructive: true),
    ],
  );
  if (confirmed != true) {
    return false;
  }

  await ref.read(runRepositoryProvider).deleteRun(run.id);
  ref.invalidate(runDetailsProvider(run.id));
  return true;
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: '累計冒険距離 ${formatDistance(totalDistanceMeters)}、$runCount RUN',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: c.grass,
          child: Stack(
            children: [
              Positioned(
                right: 14,
                bottom: 6,
                child: PixelSpriteView(sprite: NatureArt.sunflower, size: 54),
              ),
              Positioned(
                right: 76,
                bottom: 4,
                child: PixelSpriteView(sprite: NatureArt.grass, size: 26),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 80, 16),
                child: Row(
                  children: [
                    const CharacterFront(size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '累計冒険距離・$runCount RUN',
                            style: textTheme.labelMedium?.copyWith(
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatDistance(totalDistanceMeters),
                              style: textTheme.displaySmall,
                            ),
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
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label:
          '${formatRunDate(run.startedAt)}、${formatDistance(run.distanceMeters)}、'
          '${formatDuration(run.duration.inMilliseconds)}'
          '${badges.isEmpty ? '' : '、バッジ ${badges.length}個'}',
      onLongPressHint: '共有または削除',
      excludeSemantics: true,
      child: ScurrigoTapFeedback(
        onTap: onTap,
        onLongPress: onLongPress,
        builder: (context, pressed) {
          return AnimatedScale(
            scale: pressed ? 0.97 : 1,
            duration: const Duration(milliseconds: 120),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.panel,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [scurrigoPanelShadow(c)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 116,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _RunThumbnail(path: run.thumbnailPath),
                          Positioned(
                            right: 6,
                            bottom: 4,
                            child: CharacterRunner(
                              size: 36,
                              characterId: run.characterId,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatRunDate(run.startedAt),
                              style: textTheme.labelSmall,
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatDistance(run.distanceMeters),
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              formatDuration(run.duration.inMilliseconds),
                              style: textTheme.bodySmall,
                            ),
                            const Spacer(),
                            SizedBox(
                              height:
                                  28 *
                                  MediaQuery.textScalerOf(context).scale(1),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: EarnedBadgeWrap(
                                  badges: badges,
                                  compact: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    final c = ScurrigoColors.of(context);

    return ColoredBox(
      color: c.grass,
      child: Center(child: Icon(CupertinoIcons.map, size: 34, color: c.leaf)),
    );
  }
}

class _EmptyCollection extends StatelessWidget {
  const _EmptyCollection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(scurrigoGutter),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ExcludeSemantics(child: CharacterFront(size: 96)),
                const SizedBox(height: 18),
                Text('冒険アルバムは空です', style: textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'RUNを完了するとカードがここに増えます',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ScurrigoPrimaryButton(
                  label: '最初の冒険に出よう',
                  tone: ScurrigoButtonTone.leaf,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
        const GrassBand(height: 110),
      ],
    );
  }
}
