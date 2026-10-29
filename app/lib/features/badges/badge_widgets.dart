import 'package:flutter/material.dart';

import '../../data/repository/run_repository.dart';
import '../../ui/theme.dart';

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
      return Text('獲得バッジなし', style: Theme.of(context).textTheme.bodySmall);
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
    final c = ScurrigoColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.leafLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: label == null ? 7 : 14,
          vertical: label == null ? 4 : 9,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Text(icon)),
            if (label != null) ...[
              const SizedBox(width: 6),
              Text(
                label!,
                style: TextStyle(
                  color: c.leaf,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
