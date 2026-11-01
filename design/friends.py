# -*- coding: utf-8 -*-
"""追加キャラクターの試作（リス・ハリネズミ・モルモット）。アプリにはまだ組み込まない。

    python3 friends.py    # friends-preview.png を書き出す

pixel.py のハムスターと同じ文法で描く：40×40マス、同じ大きさの目と光、
同じ走行コマ（RUN_FRAMES）。正面の絵と横向きの4コマを1匹ずつ持つ。
"""
import os
import pixel
from pixel import N, ell, grid, outline, eye_glint, EYE, EYE_R, WHT, PINK, RUN_FRAMES
from gen_icon import write_png, hx

HERE = os.path.dirname(os.path.abspath(__file__))


def eyes_front(g):
    for cx in (14.6, 25.4):
        ell(g, cx, 15.4, EYE_R, EYE_R, EYE)
        eye_glint(g, cx, 15.4)


def eye_side(g, bob):
    ell(g, 29.2, 17.2 + bob, EYE_R, EYE_R, EYE)
    eye_glint(g, 29.2, 17.2 + bob)


def legs(g, f, top, foot):
    """ハムスターと同じ4本の脚。コマごとに前後へ動かす。"""
    bob, fdx, fdx2, bdx, bdx2 = RUN_FRAMES[f % 4]
    for x, y, dx, r in ((11.0, 31.0, bdx, 2.0), (15.5, 31.4, bdx2, 1.9),
                        (23.0, 31.2, fdx, 1.9), (26.5, 30.8, fdx2, 1.8)):
        ell(g, x + dx, y + bob, r, 2.3, top)
        ell(g, x + dx + 0.2, y + 2.0 + bob, r + 0.3, 1.3, foot)
    return bob


# ---------- リス（シマリス）：背中の縞と、大きなふさふさのしっぽ ----------
S_OUT, S_TAN, S_SHADE = '#a8703f', '#e0ac66', '#c98f4d'
S_DARK, S_CREAM, S_HI = '#5e4029', '#fdf3d9', '#feedd3'


def squirrel_front(f=0):
    g = grid(N)
    # しっぽは体の後ろ。右上へ立ち上がる。
    ell(g, 33.0, 15.0, 5.6, 11.0, S_DARK)
    ell(g, 33.0, 15.0, 3.8, 9.2, S_TAN)
    ell(g, 33.2, 15.0, 1.8, 7.0, S_CREAM)
    # 小さくとがった耳
    for cx in (10.5, 27.5):
        ell(g, cx, 5.8, 2.6, 3.4, S_TAN)
        ell(g, cx, 6.2, 1.2, 1.8, PINK)
    ell(g, 19.0, 27.0, 12.2, 11.4, S_TAN)
    ell(g, 19.0, 15.0, 11.8, 10.6, S_TAN)
    ell(g, 9.6, 19.0, 2.8, 3.4, S_CREAM)
    ell(g, 28.4, 19.0, 2.8, 3.4, S_CREAM)
    # 頭の縞
    ell(g, 19.0, 8.2, 1.4, 3.8, S_DARK)
    ell(g, 13.6, 9.2, 1.0, 3.0, S_DARK)
    ell(g, 24.4, 9.2, 1.0, 3.0, S_DARK)
    # 顔と腹
    ell(g, 19.0, 28.0, 9.2, 9.8, S_CREAM)
    ell(g, 19.0, 19.4, 7.4, 5.2, S_HI)
    # 目のまわりの白い縁取り
    for cx, cy in ((13.6, 15.4), (24.4, 15.4)):
        ell(g, cx, cy, 3.4, 3.4, S_CREAM)
        ell(g, cx, cy, EYE_R, EYE_R, EYE)
        eye_glint(g, cx, cy)
    ell(g, 19.0, 20.0, 1.6, 1.2, PINK)
    for x, y in ((17, 22), (18, 23), (19, 23), (20, 23), (21, 22)):
        g[y][x] = S_OUT
    ell(g, 15.4, 30.0, 2.2, 1.9, PINK)
    ell(g, 22.6, 30.0, 2.2, 1.9, PINK)
    ell(g, 12.0, 35.8, 3.0, 1.9, PINK)
    ell(g, 26.0, 35.8, 3.0, 1.9, PINK)
    outline(g, S_OUT)
    return g


def squirrel_run(f=0):
    bob = RUN_FRAMES[f % 4][0]
    g = grid(N)
    # しっぽは背中側へ大きく立てる。走るコマで少し揺らす。
    sway = 1 if f % 2 else 0
    ell(g, 7.0, 15.0 + sway, 6.4, 10.0, S_DARK)
    ell(g, 7.0, 15.0 + sway, 4.6, 8.2, S_TAN)
    ell(g, 7.2, 15.0 + sway, 2.2, 6.0, S_CREAM)
    legs(g, f, S_TAN, PINK)
    ell(g, 24.4, 7.4 + bob, 2.4, 3.2, S_OUT)
    ell(g, 20.8, 7.4 + bob, 2.6, 3.4, S_TAN)
    ell(g, 15.0, 22.0 + bob, 8.0, 8.8, S_TAN)
    ell(g, 18.0, 22.0 + bob, 9.4, 9.2, S_TAN)
    ell(g, 26.5, 18.6 + bob, 7.8, 7.6, S_TAN)
    # 背中の縞：黒・白・黒を弧で重ねる
    ell(g, 17.0, 15.6 + bob, 8.6, 2.2, S_DARK)
    ell(g, 17.0, 19.0 + bob, 9.2, 1.8, S_CREAM)
    ell(g, 17.0, 22.4 + bob, 8.8, 1.2, S_DARK)
    ell(g, 26.0, 11.8 + bob, 1.2, 2.6, S_DARK)
    ell(g, 19.0, 28.0 + bob, 8.4, 3.2, S_CREAM)
    ell(g, 29.5, 21.6 + bob, 5.0, 3.8, S_CREAM)
    ell(g, 29.8, 20.8 + bob, 3.2, 2.2, S_HI)
    ell(g, 20.8, 7.8 + bob, 1.2, 1.8, PINK)
    ell(g, 29.2, 17.2 + bob, 3.4, 3.4, S_CREAM)
    eye_side(g, bob)
    ell(g, 33.6, 20.8 + bob, 1.3, 1.1, PINK)
    outline(g, S_OUT)
    return g


# ---------- ハリネズミ：とげの背中、大きな丸い耳、黒い鼻 ----------
H_OUT, H_SPINE, H_DARK, H_LIGHT = '#6f5a43', '#b49a76', '#8a7254', '#e6d6b8'
H_FACE, H_MID, H_EAR, H_NOSE = '#fbf3e6', '#ead9c8', '#d8b3a4', '#3a2a26'


def spines(g, mask):
    """とげの地を、斜めに並ぶ濃淡のマスで埋める。"""
    for y in range(N):
        for x in range(N):
            if g[y][x] == mask:
                k = (x + 2 * y) % 5
                if k == 0:
                    g[y][x] = H_DARK
                elif k == 2:
                    g[y][x] = H_LIGHT


def spike_edge(g, step=3):
    """とげの輪郭をギザギザにする。外側へ1マスおきに飛び出させる。"""
    spine = {H_SPINE, H_DARK, H_LIGHT}
    add = []
    for y in range(N):
        for x in range(N):
            if g[y][x] is None and (x + y) % step == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1)):
                    a, b = x + dx, y + dy
                    if 0 <= a < N and 0 <= b < N and g[b][a] in spine:
                        add.append((x, y))
                        break
    for x, y in add:
        g[y][x] = H_DARK


def hedgehog_front(f=0):
    g = grid(N)
    ell(g, 20.0, 18.0, 16.0, 15.0, H_SPINE)
    spines(g, H_SPINE)
    spike_edge(g)
    # 耳は顔の両脇
    for cx in (7.6, 32.4):
        ell(g, cx, 16.0, 4.0, 4.2, H_EAR)
        ell(g, cx, 16.4, 2.2, 2.4, PINK)
    # 顔と腹
    ell(g, 20.0, 28.0, 12.2, 10.6, H_MID)
    ell(g, 20.0, 28.4, 10.6, 9.6, H_FACE)
    ell(g, 20.0, 18.4, 9.6, 7.4, H_FACE)
    eyes_front(g)
    ell(g, 20.0, 20.4, 1.9, 1.5, H_NOSE)
    for x, y in ((18, 23), (19, 24), (20, 24), (21, 24), (22, 23)):
        g[y][x] = H_DARK
    ell(g, 16.4, 31.0, 2.2, 1.8, PINK)
    ell(g, 23.6, 31.0, 2.2, 1.8, PINK)
    ell(g, 12.8, 36.0, 3.0, 1.8, PINK)
    ell(g, 27.2, 36.0, 3.0, 1.8, PINK)
    outline(g, H_OUT)
    return g


def hedgehog_run(f=0):
    bob = RUN_FRAMES[f % 4][0]
    g = grid(N)
    legs(g, f, H_EAR, PINK)
    ell(g, 16.0, 19.0 + bob, 13.6, 12.0, H_SPINE)
    ell(g, 21.0, 13.6 + bob, 8.0, 6.4, H_SPINE)
    spines(g, H_SPINE)
    spike_edge(g)
    # 腹と顔
    ell(g, 18.0, 27.2 + bob, 11.0, 4.8, H_FACE)
    ell(g, 27.5, 20.0 + bob, 7.8, 7.0, H_FACE)
    ell(g, 30.0, 22.4 + bob, 4.8, 3.4, H_MID)
    # 耳
    ell(g, 23.4, 11.2 + bob, 3.8, 4.0, H_EAR)
    ell(g, 23.4, 11.6 + bob, 2.1, 2.3, PINK)
    eye_side(g, bob)
    ell(g, 34.2, 22.0 + bob, 1.6, 1.3, H_NOSE)
    outline(g, H_OUT)
    return g


# ---------- モルモット：白地に茶の大きなぶち、しっぽなし ----------
G_OUT, G_WHITE, G_SOFT = '#9a7a62', '#fffaf0', '#efe3d3'
G_BROWN, G_DARK, G_GOLD = '#a8693a', '#6e4427', '#d99a4e'


def guinea_front(f=0):
    g = grid(N)
    # 垂れた小さな耳
    ell(g, 8.0, 9.4, 3.8, 3.0, G_DARK)
    ell(g, 32.0, 9.4, 3.8, 3.0, G_BROWN)
    ell(g, 8.0, 9.8, 2.0, 1.6, PINK)
    ell(g, 32.0, 9.8, 2.0, 1.6, PINK)
    # 丸い体と頭
    ell(g, 20.0, 26.5, 15.0, 11.8, G_WHITE)
    ell(g, 20.0, 15.5, 13.6, 11.6, G_WHITE)
    # 目のまわりのぶち
    ell(g, 11.0, 15.0, 6.4, 8.0, G_BROWN)
    ell(g, 29.0, 15.0, 6.4, 8.0, G_DARK)
    ell(g, 9.4, 19.4, 3.2, 3.0, G_GOLD)
    ell(g, 30.6, 19.4, 3.2, 3.0, G_BROWN)
    # 鼻すじの白
    ell(g, 20.0, 12.0, 3.6, 8.6, G_WHITE)
    ell(g, 20.0, 21.0, 8.0, 4.6, G_WHITE)
    eyes_front(g)
    ell(g, 20.0, 20.8, 1.8, 1.3, PINK)
    for x, y in ((18, 23), (19, 24), (20, 24), (21, 24), (22, 23)):
        g[y][x] = G_OUT
    # 腹の陰と足
    ell(g, 7.0, 29.0, 2.0, 5.0, G_SOFT)
    ell(g, 33.0, 29.0, 2.0, 5.0, G_SOFT)
    ell(g, 16.4, 30.5, 2.2, 1.8, PINK)
    ell(g, 23.6, 30.5, 2.2, 1.8, PINK)
    ell(g, 12.0, 36.8, 3.2, 1.7, PINK)
    ell(g, 28.0, 36.8, 3.2, 1.7, PINK)
    outline(g, G_OUT)
    return g


def guinea_run(f=0):
    bob = RUN_FRAMES[f % 4][0]
    g = grid(N)
    legs(g, f, G_WHITE, PINK)
    # 横長のかまぼこ形。しっぽはない。
    ell(g, 13.0, 21.0 + bob, 10.6, 10.4, G_WHITE)
    ell(g, 19.0, 21.0 + bob, 11.0, 10.6, G_WHITE)
    ell(g, 28.0, 19.4 + bob, 8.0, 8.4, G_WHITE)
    # 尻の茶ぶち
    ell(g, 8.0, 18.0 + bob, 6.4, 8.4, G_BROWN)
    ell(g, 9.0, 13.6 + bob, 4.4, 3.2, G_DARK)
    # 顔の茶ぶち
    ell(g, 24.6, 15.4 + bob, 6.4, 6.0, G_BROWN)
    ell(g, 23.4, 18.8 + bob, 3.6, 3.0, G_GOLD)
    # 垂れた耳
    ell(g, 22.6, 11.0 + bob, 3.4, 2.8, G_DARK)
    ell(g, 22.6, 11.4 + bob, 1.8, 1.4, PINK)
    eye_side(g, bob)
    ell(g, 34.4, 22.6 + bob, 1.4, 1.1, PINK)
    outline(g, G_OUT)
    return g


CHARACTERS = [
    (pixel.front_grid, pixel.run_grid),
    (squirrel_front, squirrel_run),
    (hedgehog_front, hedgehog_run),
    (guinea_front, guinea_run),
]


def sheet(path, scale=7):
    """左からハムスター（比較用）・リス・ハリネズミ・モルモット。上段が正面、下2段が走り。"""
    cell = N * scale
    gap = 24
    cols, rows_n = len(CHARACTERS), 3
    w = gap + (cell + gap) * cols
    h = gap + (cell + gap) * rows_n
    bg = hx('#fdf8ea')
    rows = [[bg] * w for _ in range(h)]

    def blit(g, ox, oy):
        for y in range(N):
            for x in range(N):
                if g[y][x] is None:
                    continue
                c = hx(g[y][x])
                for yy in range(scale):
                    row = rows[oy + y * scale + yy]
                    for xx in range(scale):
                        row[ox + x * scale + xx] = c

    for ci, (front, run) in enumerate(CHARACTERS):
        ox = gap + ci * (cell + gap)
        blit(front(), ox, gap)
        blit(run(0), ox, gap + cell + gap)
        blit(run(2), ox, gap + 2 * (cell + gap))
    write_png(path, rows)


if __name__ == '__main__':
    out = os.path.join(HERE, 'friends-preview.png')
    sheet(out)
    print('wrote', out)
