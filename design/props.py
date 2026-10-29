# -*- coding: utf-8 -*-
"""ひまわりと草。ハムスターと同じ1ピクセル=1マスの文法で描く。"""
from pixel import grid, ell, svg

PETAL, PETAL_D = '#f5c542', '#dda42a'
CORE, CORE_D = '#8a5a2b', '#6d4520'
STEM, STEM_D = '#5f9e4c', '#477a39'
LEAF, LEAF_D = '#6fb257', '#528c42'
BLADE, BLADE_D = '#7cc063', '#5c9a4a'

def sunflower_grid():
    n = 18
    g = grid(n)
    for y in range(9, 18):                     # 茎
        g[y][8] = STEM; g[y][9] = STEM_D
    ell(g, 5.0, 12.5, 2.6, 1.5, LEAF)          # 葉
    ell(g, 5.0, 13.0, 2.0, 1.0, LEAF_D)
    ell(g, 12.6, 11.4, 2.5, 1.4, LEAF)
    ell(g, 12.6, 11.9, 1.9, 0.9, LEAF_D)
    ell(g, 8.6, 6.2, 5.4, 5.4, PETAL_D)        # 花びら
    ell(g, 8.6, 5.8, 5.0, 5.0, PETAL)
    ell(g, 8.6, 6.2, 2.6, 2.6, CORE_D)         # 種の部分
    ell(g, 8.6, 5.9, 2.2, 2.2, CORE)
    return g


def sunflower(size=64):
    return svg(sunflower_grid(), size)


def grass_grid():
    n = 18
    g = grid(n)
    base = 15
    # (根元x, 高さ, 傾き) 高さと向きを散らして棒状に見えないようにする
    for bx, h, lean in [(3, 5, -1), (6, 9, 1), (9, 6, -1), (12, 8, 1), (15, 4, -1)]:
        for i in range(h):
            y = base - i
            x = bx + round(lean * i / max(1, h - 1) * 2)
            if not (0 <= y < n and 0 <= x < n):
                continue
            g[y][x] = BLADE
            if i < h * 0.45 and 0 <= x + 1 < n:   # 根元だけ太らせて先を細くする
                g[y][x + 1] = BLADE_D
    return g


def grass(size=64):
    return svg(grass_grid(), size)


def seed_grid():
    """ひまわりの種。バッジや距離目標のマーカーに使う。"""
    n = 12
    g = grid(n)
    ell(g, 6, 6, 2.6, 4.0, CORE_D)
    ell(g, 6, 5.6, 2.0, 3.4, CORE)
    for y in range(3, 9):
        g[y][5] = '#c9a06a'
    return g


def seed(size=32):
    return svg(seed_grid(), size)
