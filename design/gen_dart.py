# -*- coding: utf-8 -*-
"""pixel.py のドット絵を Flutter 側の hamster_art.dart として書き出す。

    python3 gen_dart.py
"""
import io, os
import pixel

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   '..', 'app', 'lib', 'features', 'character', 'hamster_art.dart')

CHARS = {
    None: '.', pixel.OUTL: 'o', pixel.TAN: 't', pixel.SHADE: 's', pixel.MID: 'm',
    pixel.CREAM: 'c', pixel.HI: 'h', pixel.EYE: 'e', pixel.PINK: 'p', pixel.WHT: 'w',
}
PAL = [('o', pixel.OUTL, '輪郭'), ('t', pixel.TAN, '背中・耳'), ('s', pixel.SHADE, '背中の陰'),
       ('m', pixel.MID, '中間'), ('c', pixel.CREAM, '腹・顔の前面'), ('h', pixel.HI, 'マズルの明るい面'),
       ('e', pixel.EYE, '目'), ('p', pixel.PINK, '鼻・耳の内側・手足・しっぽ'), ('w', pixel.WHT, '目のハイライト')]


def rows(g):
    return [''.join(CHARS[c] for c in row) for row in g]


def block(name, grids, indent='  '):
    out = [f'{indent}static const List<List<String>> {name} = <List<String>>[']
    for g in grids:
        out.append(f'{indent}  <String>[')
        for r in rows(g):
            out.append(f"{indent}    '{r}',")
        out.append(f'{indent}  ],')
    out.append(f'{indent}];')
    return '\n'.join(out)


def main():
    pal_lines = '\n'.join(f"    '{ch}': Color(0xff{hx[1:]}), // {note}" for ch, hx, note in PAL)
    src = f'''// このファイルは scurrigo/design/gen_dart.py が生成する。手で編集しない。
// 元データは scurrigo/design/pixel.py。参照イラストから抽出した配色を使う。
import 'package:flutter/material.dart';

import 'pixel_sprite.dart';

/// ハムスター。1文字＝1ピクセル。'.' は透明。
class HamsterArt {{
  const HamsterArt._();

  static const Map<String, Color> palette = <String, Color>{{
{pal_lines}
  }};

{block('frontRows', [pixel.front_grid()])}

{block('runRows', [pixel.run_grid(f) for f in range(4)])}

  static final PixelSprite front = PixelSprite(rows: frontRows.first, palette: palette);

  static final List<PixelSprite> run = <PixelSprite>[
    for (final rows in runRows) PixelSprite(rows: rows, palette: palette),
  ];
}}
'''
    io.open(OUT, 'w', encoding='utf-8').write(src)
    print('wrote', os.path.normpath(OUT))


if __name__ == '__main__':
    main()
