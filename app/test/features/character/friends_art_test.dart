import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/features/character/character.dart';

void main() {
  test('4匹は40×40の正面と走行4コマを持ち、IDから取得できる', () {
    expect(CharacterCatalog.all.map((c) => c.id), [
      'hamster',
      'squirrel',
      'hedgehog',
      'guineapig',
    ]);
    for (final c in CharacterCatalog.all) {
      expect(CharacterCatalog.byId(c.id), same(c));
      expect(c.runFrames, hasLength(4));
      for (final sprite in [c.front, ...c.runFrames]) {
        expect(sprite.height, 40);
        expect(sprite.width, 40);
        for (final row in sprite.rows) {
          expect(row.length, 40);
          for (final code in row.split('')) {
            expect(code == '.' || sprite.palette.containsKey(code), isTrue);
          }
        }
      }
      for (var i = 0; i < 4; i++) {
        expect(c.runFrame(i).rows, isNot(equals(c.runFrame(i + 1).rows)));
      }
    }
  });
  test('キャラごとに名前の候補が異なる', () {
    expect(CharacterName.forCharacter('squirrel'), contains('くるみ'));
    expect(CharacterName.forCharacter('hedgehog'), contains('はり'));
    expect(CharacterName.forCharacter('guineapig'), contains('もる'));
  });
}
