import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';

class BadgeListScreen extends ConsumerWidget {
  const BadgeListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statesAsync = ref.watch(badgeStatesProvider);

    return ScurrigoLargeTitlePage(
      title: 'バッジ',
      bottom: const GrassBand(height: 110),
      slivers: statesAsync.when(
        data: (states) {
          final earnedCount = states.where((state) => state.isEarned).length;
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter + 4,
                  16,
                  scurrigoGutter,
                  14,
                ),
                child: Text(
                  '${states.length}つのうち $earnedCountつ 獲得',
                  style: Theme.of(context).textTheme.titleSmall,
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
                  130,
                ),
                sliver: SliverList.separated(
                  itemCount: states.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _BadgeListTile(state: states[index]);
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
          SliverFillRemaining(child: Center(child: Text('バッジを読み込めませんでした'))),
        ],
      ),
    );
  }
}

class _BadgeListTile extends StatelessWidget {
  const _BadgeListTile({required this.state});

  final BadgeState state;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final earned = state.isEarned;

    final icon = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: earned ? c.sun : c.rule,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: earned
          ? Text(state.definition.icon, style: const TextStyle(fontSize: 26))
          : Icon(CupertinoIcons.lock_fill, color: c.muted, size: 20),
    );

    final body = Row(
      children: [
        ExcludeSemantics(child: icon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.definition.name,
                style: textTheme.titleMedium?.copyWith(
                  color: earned ? c.ink : c.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(state.definition.condition, style: textTheme.bodyMedium),
              if (state.earnedAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${formatRunDate(state.earnedAt!)} 獲得',
                  style: textTheme.labelSmall?.copyWith(
                    color: c.leaf,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return Semantics(
      label:
          '${state.definition.name}、${earned ? '獲得済み' : '未獲得'}。'
          '${state.definition.condition}',
      excludeSemantics: true,
      child: earned
          ? ScurrigoCard(padding: const EdgeInsets.all(14), child: body)
          : CustomPaint(
              painter: _DashedBorderPainter(color: c.muted, radius: 22),
              child: Padding(padding: const EdgeInsets.all(14), child: body),
            ),
    );
  }
}

/// 未獲得のバッジの破線の枠。
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          Radius.circular(radius),
        ),
      );
    const dash = 6.0;
    const gap = 5.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
