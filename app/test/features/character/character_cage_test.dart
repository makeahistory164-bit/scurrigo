import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/character/character_cage.dart';
import 'package:scurrigo/features/character/pixel_sprite.dart';
import 'package:scurrigo/ui/theme.dart';

void main() {
  Widget cage({
    bool disabled = false,
    bool enabled = true,
    VoidCallback? onTap,
    String selectedId = 'hamster',
  }) => MaterialApp(
    theme: buildScurrigoTheme(Brightness.light),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disabled),
      child: TickerMode(
        enabled: enabled,
        child: Center(
          child: SizedBox(
            width: 272,
            height: 200,
            child: CharacterCage(
              characters: CharacterCatalog.all,
              selectedCharacterId: selectedId,
              onTap: onTap,
            ),
          ),
        ),
      ),
    ),
  );
  List<Offset> positions(WidgetTester tester) => List.generate(
    4,
    (i) => tester.getTopLeft(find.byKey(ValueKey('cage-resident-$i'))),
  );

  testWidgets('動きを減らす設定で4匹が正面向きで静止する', (tester) async {
    await tester.pumpWidget(cage(disabled: true));
    final before = positions(tester);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(positions(tester), before);
    final sprites = tester
        .widgetList<PixelSpriteView>(
          find.descendant(
            of: find.byType(CharacterCage),
            matching: find.byType(PixelSpriteView),
          ),
        )
        .where(
          (sprite) => CharacterCatalog.all.any(
            (c) => identical(sprite.sprite, c.front),
          ),
        );
    expect(sprites.length, 4);
    for (final sprite in sprites) {
      expect(sprite.flipHorizontally, isFalse);
    }
  });

  testWidgets('動きを減らす設定でも選択変更で前後の配置が更新される', (tester) async {
    await tester.pumpWidget(cage(disabled: true));
    final before = positions(tester);
    await tester.pumpWidget(cage(disabled: true, selectedId: 'guineapig'));
    final after = positions(tester);
    expect(after[0].dy, lessThan(before[0].dy));
    expect(after[3].dy, greaterThan(before[3].dy));
    await tester.pump(const Duration(seconds: 10));
    expect(positions(tester), after);
  });

  testWidgets('TickerModeとバックグラウンドで停止し、復帰時に再開する', (tester) async {
    await tester.pumpWidget(cage());
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpWidget(cage(enabled: false));
    final before = positions(tester);
    await tester.pump(const Duration(seconds: 20));
    expect(positions(tester), before);
    await tester.pumpWidget(cage());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final paused = positions(tester);
    await tester.pump(const Duration(seconds: 20));
    expect(positions(tester), paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(positions(tester), isNot(paused));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('正面と走行中の影が反転と奥行きに応じて足元に付く', (tester) async {
    Future<void> checkFeet() async {
      for (var i = 0; i < 4; i++) {
        final resident = find.byKey(ValueKey('cage-resident-$i'));
        final spriteFinder = find.descendant(
          of: resident,
          matching: find.byType(PixelSpriteView),
        );
        final view = tester.widget<PixelSpriteView>(spriteFinder);
        final runs = view.sprite.runs;
        final bottom = runs.map((r) => r.y).reduce((a, b) => a > b ? a : b);
        final feet = runs.where((r) => r.y == bottom);
        final left = feet.map((r) => r.x).reduce((a, b) => a < b ? a : b);
        final right = feet
            .map((r) => r.x + r.width)
            .reduce((a, b) => a > b ? a : b);
        var x = (left + right) / 2;
        if (view.flipHorizontally) x = view.sprite.width - x;
        final expected =
            tester.getTopLeft(spriteFinder) +
            Offset(
              x * view.size / view.sprite.width,
              (bottom + 1) * view.size / view.sprite.height,
            );
        final shadow = find
            .descendant(of: resident, matching: find.byType(CustomPaint))
            .first;
        expect((tester.getCenter(shadow) - expected).distance, lessThan(.001));
      }
    }

    await tester.pumpWidget(cage(disabled: true));
    await checkFeet();
    await tester.pumpWidget(cage());
    for (var frame = 0; frame < 120; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
      await checkFeet();
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ケージ全体のタップはonTapがある場合だけ有効', (tester) async {
    var taps = 0;
    await tester.pumpWidget(cage(disabled: true, onTap: () => taps++));
    await tester.tapAt(
      tester.getCenter(find.byType(CharacterCage)) + const Offset(0, 15),
    );
    expect(taps, 1);
    await tester.pumpWidget(cage(disabled: true));
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
  });
}
