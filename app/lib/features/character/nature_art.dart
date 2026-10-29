// このファイルは scurrigo/design/gen_dart.py が生成する。手で編集しない。
// 元データは scurrigo/design/props.py。ハムスターと同じ1マス=1ピクセルの文法で描く。
import 'package:flutter/material.dart';

import 'pixel_sprite.dart';

/// ひまわり・草・種。UIの装飾に使う。
class NatureArt {
  const NatureArt._();

  static const Map<String, Color> palette = <String, Color>{
    'y': Color(0xfff5c542), // 花びら
    'Y': Color(0xffdda42a), // 花びらの陰
    'k': Color(0xff8a5a2b), // 種の面
    'K': Color(0xff6d4520), // 種の陰
    'g': Color(0xff5f9e4c), // 茎
    'G': Color(0xff477a39), // 茎の陰
    'l': Color(0xff6fb257), // 葉
    'L': Color(0xff528c42), // 葉の陰
    'b': Color(0xff7cc063), // 草
    'B': Color(0xff5c9a4a), // 草の陰
    'n': Color(0xffc9a06a), // 種の筋
  };

  static const List<List<String>> sunflowerRows = <List<String>>[
    <String>[
      '..................',
      '......yyyyy.......',
      '.....yyyyyyyY.....',
      '....yyyyyyyyy.....',
      '...YyyykkkKyyY....',
      '...Yyykkkkkyyy....',
      '...Yyykkkkkyyy....',
      '...YyyKkkkKyyY....',
      '....yyyKKKyyy.....',
      '....YyyyyyyyY.....',
      '.....YYyyyYYlll...',
      '...llll.YYlLLLl...',
      '..lLLLLlgG.LLL....',
      '...LLLL.gG........',
      '........gG........',
      '........gG........',
      '........gG........',
      '........gG........',
    ],
  ];

  static const List<List<String>> grassRows = <List<String>>[
    <String>[
      '..................',
      '..................',
      '..................',
      '..................',
      '..................',
      '..................',
      '..................',
      '........b.........',
      '........b.....b...',
      '........b.....b...',
      '.......b.....b....',
      '.b.....bB....b....',
      '.b.....bb....bB...',
      '..bB..bBbB...bb...',
      '...bB.bB.bB.bBbB..',
      '...bB.bB.bB.bB.bB.',
      '..................',
      '..................',
    ],
  ];

  static const List<List<String>> seedRows = <List<String>>[
    <String>[
      '............',
      '............',
      '.....kk.....',
      '....knkk....',
      '....knkk....',
      '...KknkkK...',
      '...KknkkK...',
      '....knkk....',
      '....KnkK....',
      '.....KK.....',
      '............',
      '............',
    ],
  ];

  static final PixelSprite sunflower = PixelSprite(rows: sunflowerRows.first, palette: palette);
  static final PixelSprite grass = PixelSprite(rows: grassRows.first, palette: palette);
  static final PixelSprite seed = PixelSprite(rows: seedRows.first, palette: palette);
}
