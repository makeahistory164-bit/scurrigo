import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/character/nature_art.dart';
import '../features/character/pixel_sprite.dart';
import 'theme.dart';

/// 画面の左右の余白。iOS の標準レイアウトマージンにそろえる。
const double scurrigoGutter = 20;

/// タップできる要素の最小寸法（HIG: 44×44pt）。
const double scurrigoMinTapSize = 44;

BoxShadow scurrigoPanelShadow(ScurrigoColors c) => BoxShadow(
  color: c.shadow,
  offset: const Offset(0, 2),
  blurRadius: 16,
  spreadRadius: -8,
);

BoxShadow scurrigoSoftShadow(ScurrigoColors c) => BoxShadow(
  color: c.shadow,
  offset: const Offset(0, 2),
  blurRadius: 10,
  spreadRadius: -6,
);

class ScurrigoCard extends StatelessWidget {
  const ScurrigoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.color,
    this.border,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final BoxBorder? border;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? c.panel,
        borderRadius: BorderRadius.circular(radius),
        border: border,
        boxShadow: shadow ? [scurrigoPanelShadow(c)] : const [],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// 押している間だけ沈む・薄くなる、iOS らしい押下フィードバック。
///
/// Material の波紋は使わない。押した指の下で形が応えることで、
/// どこを押したかが分かるようにする。
class ScurrigoTapFeedback extends StatefulWidget {
  const ScurrigoTapFeedback({
    super.key,
    required this.onTap,
    required this.builder,
    this.onLongPress,
    this.haptic = false,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget Function(BuildContext context, bool pressed) builder;

  /// 決定的な操作（START・FINISH など）だけ触覚フィードバックを返す。
  final bool haptic;

  @override
  State<ScurrigoTapFeedback> createState() => _ScurrigoTapFeedbackState();
}

class _ScurrigoTapFeedbackState extends State<ScurrigoTapFeedback> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: enabled
          ? () {
              if (widget.haptic) {
                HapticFeedback.mediumImpact();
              }
              widget.onTap!();
            }
          : null,
      onLongPress: widget.onLongPress,
      child: widget.builder(context, _pressed),
    );
  }
}

/// 副ボタン・カード型のボタン。
class ScurrigoPressable extends StatelessWidget {
  const ScurrigoPressable({
    super.key,
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    this.radius = 18,
    this.color,
    this.foregroundColor,
    this.shadow = true,
    this.semanticLabel,
    this.border,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;
  final BoxBorder? border;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? foregroundColor;
  final bool shadow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final foreground = foregroundColor ?? c.ink;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: ScurrigoTapFeedback(
        onTap: onTap,
        onLongPress: onLongPress,
        builder: (context, pressed) {
          return AnimatedOpacity(
            duration: const Duration(milliseconds: 90),
            opacity: !enabled ? 0.45 : (pressed ? 0.6 : 1),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: scurrigoMinTapSize,
                minWidth: scurrigoMinTapSize,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color ?? c.panel,
                  borderRadius: BorderRadius.circular(radius),
                  border: border,
                  boxShadow: shadow ? [scurrigoSoftShadow(c)] : const [],
                ),
                child: IconTheme.merge(
                  data: IconThemeData(color: foreground, size: 20),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    child: Padding(padding: padding, child: child),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 主ボタン。画面の中で押すべき場所はいつもこれ1つ。
///
/// [tone] が sun のものは RUN START と FINISH にしか使わない。
enum ScurrigoButtonTone { sun, leaf }

class ScurrigoPrimaryButton extends StatelessWidget {
  const ScurrigoPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = ScurrigoButtonTone.sun,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ScurrigoButtonTone tone;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final enabled = onPressed != null && !loading;
    final isSun = tone == ScurrigoButtonTone.sun;
    final face = !enabled ? c.rule : (isSun ? c.sun : c.leaf);
    final edge = isSun ? c.sunDark : Color.lerp(c.leaf, Colors.black, 0.35)!;
    final foreground = !enabled ? c.muted : (isSun ? c.sunText : c.onLeaf);
    const depth = 5.0;
    final textStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w900,
      letterSpacing: isSun ? 1.6 : 0.4,
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: ScurrigoTapFeedback(
        onTap: enabled ? onPressed : null,
        haptic: isSun,
        builder: (context, pressed) {
          // 押すと面が厚みのぶん沈む。ゲームのボタンの手触り。
          final sink = enabled && pressed ? depth - 1 : 0.0;
          return Padding(
            padding: EdgeInsets.only(top: sink, bottom: depth - sink),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: face,
                borderRadius: BorderRadius.circular(20),
                boxShadow: enabled
                    ? [BoxShadow(color: edge, offset: Offset(0, depth - sink))]
                    : const [],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: CupertinoActivityIndicator(),
                    )
                  else if (icon != null) ...[
                    Icon(icon, color: foreground, size: 22),
                    const SizedBox(width: 10),
                  ],
                  // ラベルは折り返さず、入りきらないときだけ縮める。
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: textStyle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 文字だけのボタン（「あとで」など、主ボタンより一段弱い選択肢）。
class ScurrigoTextButton extends StatelessWidget {
  const ScurrigoTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    return CupertinoButton(
      onPressed: onPressed,
      minimumSize: const Size(scurrigoMinTapSize, scurrigoMinTapSize),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: onPressed == null ? c.muted : (color ?? c.leaf)),
      ),
    );
  }
}

class ScurrigoChip extends StatelessWidget {
  const ScurrigoChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final Widget? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    // sun は RUN START と FINISH 専用なので、選択は leaf で示す。
    final color = selected ? c.leafLight : c.panel;
    final textColor = selected ? c.leaf : c.ink;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: onTap != null,
      child: ScurrigoPressable(
        onTap: onTap,
        color: color,
        foregroundColor: textColor,
        shadow: !selected,
        // 色だけに頼らず、枠と太字でも選択を示す。
        border: Border.all(
          color: selected ? c.leaf : Colors.transparent,
          width: 1.5,
        ),
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[icon!, const SizedBox(width: 6)],
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// セクションの見出し。iOS のグループ化リストの見出しと同じ位置に置く。
class ScurrigoSectionLabel extends StatelessWidget {
  const ScurrigoSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.labelMedium),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// 数値を主役にしたカード。数値に色は付けない。
class ScurrigoMetricCard extends StatelessWidget {
  const ScurrigoMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.large = false,
  });

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: ScurrigoCard(
        padding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: large ? 16 : 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: textTheme.labelMedium),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: large
                    ? textTheme.displayMedium
                    : textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// iOS のインセットグループ化リスト。設定画面などで使う。
class ScurrigoGroupedSection extends StatelessWidget {
  const ScurrigoGroupedSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.dividerInset = 16,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;

  /// 区切り線の左の余白。アイコン付きの行では文字の頭にそろえる（58）。
  final double dividerInset;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.only(start: dividerInset),
            child: Divider(height: 0.5, thickness: 0.5, color: c.rule),
          ),
        );
      }
      rows.add(children[i]);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null) ScurrigoSectionLabel(header!),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ColoredBox(
              color: c.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                footer!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

/// グループ化リストの1行。行全体がタップ領域になる。
class ScurrigoListRow extends StatelessWidget {
  const ScurrigoListRow({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool? showChevron;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final titleColor = destructive ? c.danger : c.ink;
    final chevron = showChevron ?? (onTap != null && !destructive);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: destructive
                    ? c.danger.withValues(alpha: 0.14)
                    : c.leafLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: destructive ? c.danger : c.leaf,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyLarge?.copyWith(color: titleColor),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: textTheme.bodySmall),
                  ),
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: textTheme.bodyLarge?.copyWith(color: c.muted),
                ),
              ),
            ),
          ],
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          if (chevron) ...[
            const SizedBox(width: 6),
            Icon(CupertinoIcons.chevron_forward, size: 16, color: c.muted),
          ],
        ],
      ),
    );

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: scurrigoMinTapSize),
      child: content,
    );

    if (onTap == null) {
      return MergeSemantics(child: row);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: ScurrigoTapFeedback(
          onTap: onTap,
          builder: (context, pressed) => ColoredBox(
            color: pressed ? c.rule.withValues(alpha: 0.7) : Colors.transparent,
            child: row,
          ),
        ),
      ),
    );
  }
}

/// 画面の下に敷く草地。装飾なので読み上げない。
class GrassBand extends StatelessWidget {
  const GrassBand({
    super.key,
    this.height = 132,
    this.showFlowers = true,
    this.flowerCount = 2,
  });

  final double height;
  final bool showFlowers;

  /// ひまわりは1画面に1〜2本まで。
  final int flowerCount;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.grass2,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.elliptical(width * 0.46, 26),
                        topRight: Radius.elliptical(width * 0.56, 26),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  top: 16,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.grass,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.elliptical(width * 0.56, 20),
                        topRight: Radius.elliptical(width * 0.44, 20),
                      ),
                    ),
                  ),
                ),
                for (final ratio in const [0.26, 0.46, 0.66, 0.9])
                  Positioned(
                    left: width * ratio - 17,
                    bottom: 8,
                    child: PixelSpriteView(sprite: NatureArt.grass, size: 34),
                  ),
                if (showFlowers && flowerCount >= 1)
                  Positioned(
                    left: 18,
                    bottom: 20,
                    child: PixelSpriteView(
                      sprite: NatureArt.sunflower,
                      size: 56,
                    ),
                  ),
                if (showFlowers && flowerCount >= 2)
                  Positioned(
                    right: 22,
                    bottom: 30,
                    child: PixelSpriteView(
                      sprite: NatureArt.sunflower,
                      size: 44,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// ルートを描く草地のフィールド。
class RouteFieldFrame extends StatelessWidget {
  const RouteFieldFrame({
    super.key,
    required this.child,
    this.height,
    this.radius = 24,
  });

  final Widget child;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final framed = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(color: c.grass, child: child),
    );
    if (height == null) {
      return framed;
    }
    return SizedBox(height: height, child: framed);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, this.searching = false});

  final String label;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final foreground = searching ? c.muted : c.leaf;
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: searching ? c.rule : c.leafLight,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (searching)
                const SizedBox.square(
                  dimension: 12,
                  child: CupertinoActivityIndicator(radius: 6),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: foreground,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 13,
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

/// iOS のナビゲーションバー付きの画面。
///
/// 一覧系の画面（コレクション・バッジ・設定）は大きなタイトルで始まり、
/// スクロールすると通常のタイトルに縮む。HIG のナビゲーションバーの作法。
class ScurrigoLargeTitlePage extends StatelessWidget {
  const ScurrigoLargeTitlePage({
    super.key,
    required this.title,
    required this.slivers,
    this.trailing,
    this.bottom,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? trailing;

  /// スクロールせず画面下に置くもの（草地など）。
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      backgroundColor: c.sky,
      body: Stack(
        children: [
          if (bottom != null)
            Positioned(left: 0, right: 0, bottom: 0, child: bottom!),
          CustomScrollView(
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: Text(title),
                backgroundColor: c.sky.withValues(alpha: 0.92),
                border: Border(bottom: BorderSide(color: c.rule, width: 0.5)),
                automaticallyImplyLeading: canPop,
                previousPageTitle: canPop ? '戻る' : null,
                trailing: trailing,
              ),
              ...slivers,
            ],
          ),
        ],
      ),
    );
  }
}

/// ナビゲーションバーの右側に置くアイコンボタン。
class ScurrigoBarButton extends StatelessWidget {
  const ScurrigoBarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(scurrigoMinTapSize, scurrigoMinTapSize),
          onPressed: onPressed,
          child: Icon(icon, color: color ?? c.leaf, size: 24),
        ),
      ),
    );
  }
}

/// HIG のアラート。iOS ではシステムのアラートと同じ見た目になる。
class ScurrigoAlertAction<T> {
  const ScurrigoAlertAction({
    required this.label,
    required this.value,
    this.isDefault = false,
    this.isDestructive = false,
    this.isCancel = false,
  });

  final String label;
  final T value;
  final bool isDefault;
  final bool isDestructive;
  final bool isCancel;
}

Future<T?> showScurrigoAlert<T>({
  required BuildContext context,
  required String title,
  String? message,
  required List<ScurrigoAlertAction<T>> actions,
  bool barrierDismissible = false,
}) {
  return showCupertinoDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) {
      return CupertinoAlertDialog(
        title: Text(title),
        content: message == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(message),
              ),
        actions: [
          for (final action in actions)
            CupertinoDialogAction(
              isDefaultAction: action.isDefault,
              isDestructiveAction: action.isDestructive,
              onPressed: () => Navigator.of(context).pop(action.value),
              child: Text(action.label),
            ),
        ],
      );
    },
  );
}

/// 押せない状態の進捗表示。iOS ではアクティビティインジケーターを使う。
class ScurrigoActivity extends StatelessWidget {
  const ScurrigoActivity({super.key, this.radius = 10});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return CupertinoActivityIndicator(radius: radius);
  }
}
