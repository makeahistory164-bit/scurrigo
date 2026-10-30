# -*- coding: utf-8 -*-
"""参照イラストから抽出した配色で、ドット絵ハムスターをラスタライズする。"""

CREAM, HI, MID, TAN = '#fdf3d9', '#feedd3', '#edccb2', '#eab67b'
OUTL, EYE, PINK, WHT = '#c38364', '#2b0201', '#fdab9c', '#fffdf8'
SHADE = '#dcae72'

# 目の描き方。EYE_R を小さくすると参照写真のような点目になる。
EYE_R = 2.3
EYE_HIGHLIGHT = True

def eye_glint(g, cx, cy):
    """目の左上寄りに1マスの光を入れる。周りを黒で囲んで光に見えるようにする。"""
    cells = [(y, x) for y, row in enumerate(g) for x, c in enumerate(row)
             if c == EYE and abs(x + 0.5 - cx) <= 3 and abs(y + 0.5 - cy) <= 3]
    top = min(y for y, _ in cells)
    left = min(x for _, x in cells)
    g[top + 1][left + 1] = WHT

def grid(n):
    return [[None] * n for _ in range(n)]

def ell(g, cx, cy, rx, ry, col):
    n = len(g)
    for y in range(n):
        for x in range(n):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                g[y][x] = col

def outline(g, col=OUTL):
    n = len(g)
    add = []
    for y in range(n):
        for x in range(n):
            if g[y][x] is not None:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, b = x + dx, y + dy
                if 0 <= a < n and 0 <= b < n and g[b][a] is not None:
                    add.append((x, y)); break
    for x, y in add:
        g[y][x] = col

def svg(g, size, flip=False):
    n = len(g)
    parts = []
    for y in range(n):
        x = 0
        while x < n:
            c = g[y][x]
            if c is None:
                x += 1; continue
            w = 1
            while x + w < n and g[y][x + w] == c:
                w += 1
            parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="1" fill="{c}"/>')
            x += w
    t = f' transform="scale(-1,1) translate(-{n},0)"' if flip else ''
    return (f'<svg viewBox="0 0 {n} {n}" width="{size}" height="{size}" shape-rendering="crispEdges" '
            f'aria-hidden="true"><g{t}>' + ''.join(parts) + '</g></svg>')

N = 40

def front_grid(f=0):
    g = grid(N)
    ell(g, 9.5, 7.0, 4.4, 4.4, TAN); ell(g, 30.5, 7.0, 4.4, 4.4, TAN)
    ell(g, 20, 26.5, 13.6, 11.8, TAN)
    ell(g, 20, 15.0, 12.6, 11.2, TAN)
    ell(g, 7.4, 17.5, 4.2, 4.8, TAN); ell(g, 32.6, 17.5, 4.2, 4.8, TAN)
    ell(g, 20, 10.5, 10.5, 6.0, SHADE)
    ell(g, 20, 27.0, 11.8, 11.4, MID)
    ell(g, 20, 27.5, 10.2, 10.2, CREAM)
    ell(g, 20, 18.6, 9.2, 7.0, CREAM)
    ell(g, 20, 16.5, 6.4, 4.4, HI)
    ell(g, 9.5, 7.4, 2.4, 2.4, PINK); ell(g, 30.5, 7.4, 2.4, 2.4, PINK)
    ell(g, 14.6, 15.4, EYE_R, EYE_R, EYE); ell(g, 25.4, 15.4, EYE_R, EYE_R, EYE)
    if EYE_HIGHLIGHT:
        eye_glint(g, 14.6, 15.4); eye_glint(g, 25.4, 15.4)
    ell(g, 20, 20.2, 1.7, 1.3, PINK)
    for x, y in ((18, 22), (19, 23), (20, 23), (21, 23), (22, 22)):
        g[y][x] = OUTL
    ell(g, 16.4, 30.5, 2.3, 1.9, PINK); ell(g, 23.6, 30.5, 2.3, 1.9, PINK)
    ell(g, 12.8, 35.8, 3.1, 1.9, PINK); ell(g, 27.2, 35.8, 3.1, 1.9, PINK)
    outline(g)
    return g

def front(size=160, f=0, flip=False):
    return svg(front_grid(f), size, flip)

# (体の上下, 前脚1, 前脚2, 後脚1, 後脚2)
RUN_FRAMES = [(0, 3, 1, -3, -1), (-1, -1, 0, 1, 0), (0, -3, -1, 3, 1), (-1, 1, 0, -1, 0)]
FR4 = [(f[0], f[1], f[3]) for f in RUN_FRAMES]

def run_grid(f=0):
    bob, fdx, fdx2, bdx, bdx2 = RUN_FRAMES[f % 4]
    g = grid(N)
    # 脚は体より先に描いて奥に置く。丸い体なので短く太く。
    ell(g, 11.0 + bdx, 31.0 + bob, 2.0, 2.4, TAN)
    ell(g, 10.6 + bdx, 33.0 + bob, 2.4, 1.4, PINK)
    ell(g, 15.5 + bdx2, 31.4 + bob, 1.9, 2.2, TAN)
    ell(g, 15.2 + bdx2, 33.3 + bob, 2.2, 1.3, PINK)
    ell(g, 23.0 + fdx, 31.2 + bob, 1.9, 2.2, TAN)
    ell(g, 23.4 + fdx, 33.1 + bob, 2.2, 1.3, PINK)
    ell(g, 26.5 + fdx2, 30.8 + bob, 1.8, 2.1, TAN)
    ell(g, 26.9 + fdx2, 32.6 + bob, 2.1, 1.3, PINK)
    # しっぽ
    ell(g, 4.4, 26.0 + bob, 2.1, 1.7, PINK)
    # 耳（奥は輪郭色の濃い茶、手前だけピンクの内側）
    ell(g, 27.4, 7.6 + bob, 2.9, 3.1, OUTL)
    ell(g, 22.2, 8.0 + bob, 3.6, 3.8, TAN)
    # 尻・胴・頭。横長にせず、ほぼ丸で重ねる。
    ell(g, 14.0, 21.6 + bob, 8.6, 9.2, TAN)
    ell(g, 18.0, 22.0 + bob, 9.6, 9.4, TAN)
    ell(g, 26.5, 18.6 + bob, 8.0, 7.8, TAN)
    # 背中の陰
    ell(g, 18.0, 14.8 + bob, 10.0, 4.2, SHADE)
    ell(g, 26.5, 13.2 + bob, 6.5, 3.0, SHADE)
    # 腹のクリーム
    ell(g, 19.0, 25.4 + bob, 9.4, 5.8, MID)
    ell(g, 19.0, 25.8 + bob, 8.6, 5.0, CREAM)
    # マズル
    ell(g, 29.5, 21.6 + bob, 5.2, 4.0, CREAM)
    ell(g, 29.8, 20.8 + bob, 3.3, 2.2, HI)
    # 手前の耳の内側
    ell(g, 22.2, 8.4 + bob, 2.1, 2.2, PINK)
    # 目はひとつだけ
    ell(g, 29.2, 17.2 + bob, EYE_R, EYE_R, EYE)
    if EYE_HIGHLIGHT:
        eye_glint(g, 29.2, 17.2 + bob)
    # 鼻
    ell(g, 33.6, 20.8 + bob, 1.3, 1.1, PINK)
    outline(g)
    return g

def run(size=160, f=0, flip=False):
    return svg(run_grid(f), size, flip)
