import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../data/repository/run_repository.dart';

class BadgeListScreen extends ConsumerWidget {
  const BadgeListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statesAsync = ref.watch(badgeStatesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('バッジ')),
      body: SafeArea(
        child: statesAsync.when(
          data: (states) {
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: states.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _BadgeListTile(state: states[index]);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: Text('バッジを読み込めませんでした')),
        ),
      ),
    );
  }
}

class _BadgeListTile extends StatelessWidget {
  const _BadgeListTile({required this.state});

  final BadgeState state;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final earned = state.isEarned;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: earned
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: earned ? colorScheme.primary : colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: earned
                  ? colorScheme.surface
                  : colorScheme.surface.withValues(alpha: 0.62),
              child: earned
                  ? Text(
                      state.definition.icon,
                      style: const TextStyle(fontSize: 23),
                    )
                  : Icon(
                      Icons.lock_outline,
                      color: colorScheme.onSurfaceVariant,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.definition.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: earned
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    state.definition.condition,
                    style: textTheme.bodyMedium?.copyWith(
                      color: earned
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (state.earnedAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${formatRunDate(state.earnedAt!)} 獲得',
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
