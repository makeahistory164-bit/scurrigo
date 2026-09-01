import 'package:flutter/material.dart';

import '../../data/repository/run_repository.dart';

class EarnedBadgeWrap extends StatelessWidget {
  const EarnedBadgeWrap({
    super.key,
    required this.badges,
    this.compact = false,
  });

  final List<EarnedBadge> badges;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) {
      return Text(
        '獲得バッジなし',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final badge in badges)
          BadgePill(
            icon: badge.definition.icon,
            label: compact ? null : badge.definition.name,
          ),
      ],
    );
  }
}

class BadgePill extends StatelessWidget {
  const BadgePill({super.key, required this.icon, this.label});

  final String icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: label == null ? 8 : 10,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon),
            if (label != null) ...[
              const SizedBox(width: 5),
              Text(
                label!,
                style: TextStyle(
                  color: colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
