import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/character/hamster_art.dart';
import 'package:scurrigo/features/character/pixel_sprite.dart';

void main() {
  group('PixelSprite', () {
    test('同色の連続を1つの矩形にまとめる', () {
      final sprite = PixelSprite(
        rows: const ['.aa.', 'ab.a'],
        palette: const {'a': Color(0xffff0000), 'b': Color(0xff00ff00)},
      );
      expect(sprite.width, 4);
      expect(sprite.height, 2);
      // 1行目は aa の1本、2行目は a / b / a の3本。
      expect(sprite.runs.length, 4);
      final first = sprite.runs.first;
      expect(first.x, 1);
      expect(first.width, 2);
    });

    test("'.' と未定義の文字は矩形にしない", () {
      final sprite = PixelSprite(
        rows: const ['.z.a'],
        palette: const {'a': Color(0xffff0000)},
      );
      expect(sprite.runs.length, 1);
      expect(sprite.runs.single.x, 3);
    });
  });

  group('HamsterArt', () {
    test('すべての行が同じ幅で、正面と走行のサイズが揃っている', () {
      final sprites = <PixelSprite>[HamsterArt.front, ...HamsterArt.run];
      for (final sprite in sprites) {
        expect(sprite.rows, isNotEmpty);
        for (final row in sprite.rows) {
          expect(row.length, sprite.width, reason: '行の長さが揃っていない');
        }
        expect(sprite.width, HamsterArt.front.width);
        expect(sprite.height, HamsterArt.front.height);
      }
    });

    test('パレットにない文字を使っていない', () {
      final allowed = {...HamsterArt.palette.keys, '.'};
      for (final sprite in <PixelSprite>[HamsterArt.front, ...HamsterArt.run]) {
        for (final row in sprite.rows) {
          for (final ch in row.split('')) {
            expect(allowed, contains(ch), reason: '未定義の文字 $ch');
          }
        }
      }
    });

    test('走行は4コマあり、隣り合うコマが同一ではない', () {
      expect(HamsterArt.run.length, 4);
      for (var i = 0; i < HamsterArt.run.length; i++) {
        final a = HamsterArt.run[i].rows;
        final b = HamsterArt.run[(i + 1) % HamsterArt.run.length].rows;
        expect(a, isNot(equals(b)), reason: '$i コマ目と次のコマが同じ');
      }
    });
  });

  group('CharacterCatalog', () {
    test('未知のIDとnullはハムスターに落ちる', () {
      expect(CharacterCatalog.byId('hedgehog').id, 'hamster');
      expect(CharacterCatalog.byId(null).id, 'hamster');
      expect(CharacterCatalog.byId('hamster').id, 'hamster');
    });

    test('runFrameは範囲外の番号を折り返す', () {
      final c = CharacterCatalog.hamster;
      expect(identical(c.runFrame(4), c.runFrames[0]), isTrue);
      expect(identical(c.runFrame(5), c.runFrames[1]), isTrue);
      expect(identical(c.runFrame(-1), c.runFrames[1]), isTrue);
    });
  });
}
