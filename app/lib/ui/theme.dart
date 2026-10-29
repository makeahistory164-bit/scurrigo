import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 「ひまわり畑と草原」の配色トークン。
///
/// 値の正典は docs/ui-renewal-brief.md。ただし Human Interface Guidelines の
/// コントラスト基準（本文 4.5:1 以上）を満たすよう、文字に使う muted と leaf は
/// ブリーフの値より一段濃くしている。ダークモードは同じ役割で別の値を持つ。
@immutable
class ScurrigoColors extends ThemeExtension<ScurrigoColors> {
  const ScurrigoColors({
    required this.sky,
    required this.grass,
    required this.grass2,
    required this.panel,
    required this.sun,
    required this.sunDark,
    required this.sunText,
    required this.leaf,
    required this.leafLight,
    required this.onLeaf,
    required this.ink,
    required this.muted,
    required this.rule,
    required this.danger,
    required this.shadow,
  });

  /// 画面の地。白ではなく生成り。
  final Color sky;

  /// 手前の草地。画面下部の帯、ルートの地。
  final Color grass;

  /// 奥の草地。grass と重ねて奥行きを作る。
  final Color grass2;

  /// カード。sky よりわずかに明るい。
  final Color panel;

  /// ひまわり。RUN START と FINISH にだけ使う。
  final Color sun;

  /// sun のボタンの厚み。
  final Color sunDark;

  /// sun の上に載せる文字。
  final Color sunText;

  /// 補助の緑。ルート線・GPS状態・バッジ。
  final Color leaf;

  /// leaf の淡い地。
  final Color leafLight;

  /// leaf の上に載せる文字。
  final Color onLeaf;

  /// 本文。
  final Color ink;

  /// 補助文字。
  final Color muted;

  /// 罫・トラック。
  final Color rule;

  /// 取り消せない操作。
  final Color danger;

  /// カードの影。
  final Color shadow;

  static const ScurrigoColors light = ScurrigoColors(
    sky: Color(0xfffdf8ea),
    grass: Color(0xffcbe8b4),
    grass2: Color(0xffa9d68c),
    panel: Color(0xfffffdf5),
    sun: Color(0xfff0b429),
    sunDark: Color(0xffc98f12),
    sunText: Color(0xff43310a),
    leaf: Color(0xff2f7149),
    leafLight: Color(0xffe4f2e6),
    onLeaf: Color(0xffffffff),
    ink: Color(0xff2f2a1c),
    muted: Color(0xff6f664d),
    rule: Color(0xffece2cc),
    danger: Color(0xffc62f2f),
    shadow: Color(0x382f2a1c),
  );

  static const ScurrigoColors dark = ScurrigoColors(
    sky: Color(0xff17150f),
    grass: Color(0xff2a3d24),
    grass2: Color(0xff34502b),
    panel: Color(0xff24211a),
    sun: Color(0xfff0b429),
    sunDark: Color(0xff9a6c0b),
    sunText: Color(0xff2b1f05),
    leaf: Color(0xff8fd1a8),
    leafLight: Color(0xff22362a),
    onLeaf: Color(0xff10241a),
    ink: Color(0xfff4eedd),
    muted: Color(0xffb3a98f),
    rule: Color(0xff3a3528),
    danger: Color(0xffff6b5e),
    shadow: Color(0x66000000),
  );

  static ScurrigoColors of(BuildContext context) {
    return Theme.of(context).extension<ScurrigoColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  ScurrigoColors copyWith({
    Color? sky,
    Color? grass,
    Color? grass2,
    Color? panel,
    Color? sun,
    Color? sunDark,
    Color? sunText,
    Color? leaf,
    Color? leafLight,
    Color? onLeaf,
    Color? ink,
    Color? muted,
    Color? rule,
    Color? danger,
    Color? shadow,
  }) {
    return ScurrigoColors(
      sky: sky ?? this.sky,
      grass: grass ?? this.grass,
      grass2: grass2 ?? this.grass2,
      panel: panel ?? this.panel,
      sun: sun ?? this.sun,
      sunDark: sunDark ?? this.sunDark,
      sunText: sunText ?? this.sunText,
      leaf: leaf ?? this.leaf,
      leafLight: leafLight ?? this.leafLight,
      onLeaf: onLeaf ?? this.onLeaf,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      rule: rule ?? this.rule,
      danger: danger ?? this.danger,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  ScurrigoColors lerp(ScurrigoColors? other, double t) {
    if (other == null) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return ScurrigoColors(
      sky: mix(sky, other.sky),
      grass: mix(grass, other.grass),
      grass2: mix(grass2, other.grass2),
      panel: mix(panel, other.panel),
      sun: mix(sun, other.sun),
      sunDark: mix(sunDark, other.sunDark),
      sunText: mix(sunText, other.sunText),
      leaf: mix(leaf, other.leaf),
      leafLight: mix(leafLight, other.leafLight),
      onLeaf: mix(onLeaf, other.onLeaf),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      rule: mix(rule, other.rule),
      danger: mix(danger, other.danger),
      shadow: mix(shadow, other.shadow),
    );
  }
}

/// iOS のテキストスタイル（Large Title〜Caption）に寄せた階層。
///
/// フォントは同梱せずシステムフォントを使う。サイズはすべて Dynamic Type の
/// 倍率（MediaQuery.textScaler）でそのまま拡大されるので、固定の高さに
/// 文字を閉じ込めないこと。
TextTheme _buildTextTheme(ScurrigoColors c) {
  TextStyle style(
    double size,
    FontWeight weight, {
    double height = 1.3,
    double letterSpacing = 0,
    Color? color,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? c.ink,
    );
  }

  return TextTheme(
    // 数値が主役。大きく太く、字間を締める。
    displayLarge: style(64, FontWeight.w900, height: 1.05, letterSpacing: -1),
    displayMedium: style(48, FontWeight.w900, height: 1.1, letterSpacing: -0.5),
    displaySmall: style(34, FontWeight.w900, height: 1.1, letterSpacing: -0.5),
    // Large Title / Title 1 / Title 2
    headlineLarge: style(34, FontWeight.w800, height: 1.2),
    headlineMedium: style(28, FontWeight.w800, height: 1.2),
    headlineSmall: style(22, FontWeight.w800, height: 1.25),
    // Title 3 / Headline / Subheadline(強調)
    titleLarge: style(20, FontWeight.w800),
    titleMedium: style(17, FontWeight.w700),
    titleSmall: style(15, FontWeight.w700),
    // Body / Subheadline / Footnote
    bodyLarge: style(17, FontWeight.w400, height: 1.45),
    bodyMedium: style(15, FontWeight.w400, height: 1.45, color: c.muted),
    bodySmall: style(13, FontWeight.w400, height: 1.4, color: c.muted),
    // ラベルは小さく、字間を開ける。
    labelLarge: style(15, FontWeight.w700),
    labelMedium: style(13, FontWeight.w700, letterSpacing: 1.2, color: c.muted),
    labelSmall: style(12, FontWeight.w700, letterSpacing: 1.2, color: c.muted),
  );
}

ThemeData buildScurrigoTheme(Brightness brightness) {
  final c = brightness == Brightness.dark
      ? ScurrigoColors.dark
      : ScurrigoColors.light;
  final textTheme = _buildTextTheme(c);

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: c.leaf,
    onPrimary: c.onLeaf,
    primaryContainer: c.leafLight,
    onPrimaryContainer: c.leaf,
    secondary: c.sun,
    onSecondary: c.sunText,
    secondaryContainer: c.leafLight,
    onSecondaryContainer: c.leaf,
    tertiary: c.sunDark,
    onTertiary: c.sunText,
    error: c.danger,
    onError: c.sky,
    surface: c.sky,
    onSurface: c.ink,
    onSurfaceVariant: c.muted,
    surfaceContainerLowest: c.panel,
    surfaceContainerLow: c.panel,
    surfaceContainer: c.panel,
    surfaceContainerHigh: c.panel,
    surfaceContainerHighest: c.panel,
    outline: c.muted,
    outlineVariant: c.rule,
    shadow: c.shadow,
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: colorScheme,
    useMaterial3: true,
    extensions: <ThemeExtension<dynamic>>[c],
    scaffoldBackgroundColor: c.sky,
    canvasColor: c.sky,
    textTheme: textTheme,
    dividerColor: c.rule,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.ink.withValues(alpha: 0.06),
    // iOS の標準どおり、左端からのスワイプで戻れる遷移にそろえる。
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: c.leaf,
      scaffoldBackgroundColor: c.sky,
      barBackgroundColor: c.sky.withValues(alpha: 0.92),
      textTheme: CupertinoTextThemeData(
        primaryColor: c.leaf,
        textStyle: textTheme.bodyLarge,
        navTitleTextStyle: textTheme.titleMedium,
        navLargeTitleTextStyle: textTheme.headlineLarge,
      ),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: c.sky,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.titleMedium,
      iconTheme: IconThemeData(color: c.leaf),
      actionsIconTheme: IconThemeData(color: c.leaf),
    ),
    iconTheme: IconThemeData(color: c.ink),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.leaf,
      linearTrackColor: c.rule,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.leaf,
        minimumSize: const Size(44, 44),
        textStyle: textTheme.titleMedium,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.leaf,
        foregroundColor: c.onLeaf,
        minimumSize: const Size(120, 52),
        textStyle: textTheme.titleMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );
}
