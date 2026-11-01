# -*- coding: utf-8 -*-
"""friends.py の正面と走行4コマを Dart に生成する（外部依存なし）。"""
from pathlib import Path
import friends

OUT = Path(__file__).resolve().parent.parent / 'app/lib/features/character'
CHARACTERS = [
    ('Squirrel', 'squirrel', friends.squirrel_front, friends.squirrel_run),
    ('Hedgehog', 'hedgehog', friends.hedgehog_front, friends.hedgehog_run),
    ('GuineaPig', 'guinea_pig', friends.guinea_front, friends.guinea_run),
]


def generate(name, filename, front, run):
    grids = [front()] + [run(frame) for frame in range(4)]
    colors = sorted({color for grid in grids for row in grid for color in row if color})
    symbols = {color: chr(ord('a') + index) for index, color in enumerate(colors)}
    palette = '\n'.join(f"    '{symbols[color]}': Color(0xff{color[1:]})," for color in colors)

    def block(label, frames):
        lines = [f'  static const List<List<String>> {label} = <List<String>>[']
        for grid in frames:
            lines.append('    <String>[')
            for row in grid:
                lines.append("      '" + ''.join(symbols.get(color, '.') for color in row) + "',")
            lines.append('    ],')
        lines.append('  ];')
        return '\n'.join(lines)

    source = f"""// design/gen_friends_dart.py が design/friends.py から生成。手で編集しない。
import 'package:flutter/material.dart';

import 'pixel_sprite.dart';

class {name}Art {{
  const {name}Art._();

  static const Map<String, Color> palette = <String, Color>{{
{palette}
  }};

{block('frontRows', grids[:1])}

{block('runRows', grids[1:])}

  static final PixelSprite front = PixelSprite(rows: frontRows.first, palette: palette);

  static final List<PixelSprite> run = <PixelSprite>[
    for (final rows in runRows) PixelSprite(rows: rows, palette: palette),
  ];
}}
"""
    (OUT / f'{filename}_art.dart').write_text(source, encoding='utf-8')


if __name__ == '__main__':
    for character in CHARACTERS:
        generate(*character)
