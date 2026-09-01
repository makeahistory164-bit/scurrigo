# -*- coding: utf-8 -*-
"""アプリアイコンを pixel.py のドット絵から生成する。

    python3 gen_icon.py            # 比較用PNGだけ作る
    python3 gen_icon.py --write    # ios/Runner の AppIcon 一式を書き出す

App Store のアイコンはアルファ不可なので、不透明なRGBで出力する。
サイズごとにドット絵を整数倍で描き直すため、どのサイズでも輪郭がにじまない。
"""
import zlib, struct, sys, os
import pixel

GREEN = (0x1b, 0x6b, 0x4c)
MINT = (0xa6, 0xf2, 0xc9)
WHITE = (0xff, 0xff, 0xff)
N = pixel.N
HERE = os.path.dirname(os.path.abspath(__file__))
ICONSET = os.path.join(HERE, '..', 'app', 'ios', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')

SIZES = {
    'Icon-App-20x20@1x.png': 20, 'Icon-App-20x20@2x.png': 40, 'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29, 'Icon-App-29x29@2x.png': 58, 'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40, 'Icon-App-40x40@2x.png': 80, 'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120, 'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76, 'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
}


def write_png(path, rows):
    """rows は (r,g,b) のリストのリスト。アルファなしで書き出す。"""
    h, w = len(rows), len(rows[0])
    raw = b''.join(b'\x00' + bytes(v for px in r for v in px) for r in rows)
    def ck(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    open(path, 'wb').write(
        b'\x89PNG\r\n\x1a\n'
        + ck(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
        + ck(b'IDAT', zlib.compress(raw, 9)) + ck(b'IEND', b''))


def hx(c):
    return (int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16))


def render(size, variant):
    rows = [[GREEN] * size for _ in range(size)]

    def rect(x, y, w, h, col):
        for yy in range(max(0, y), min(size, y + h)):
            for xx in range(max(0, x), min(size, x + w)):
                rows[yy][xx] = col

    if variant == 'route':
        # ルート線。太さと位置を比率で決め、どのサイズでも同じ形になるようにする。
        t = max(2, round(size * 0.052))
        left, right = round(size * 0.17), round(size * 0.60)
        top, bottom = round(size * 0.36), round(size * 0.80)
        rect(left, top, t, bottom - top, MINT)
        rect(left, top, right - left, t, MINT)
        d = max(2, round(size * 0.045))
        rect(left + t // 2 - d // 2, bottom - d // 2, d, d, WHITE)
        scale = max(1, round(size * 0.46 / N))
        ox, oy = round(size * 0.50), round(size * 0.30)
    else:
        scale = max(1, round(size * 0.64 / N))
        ox = (size - N * scale) // 2
        oy = (size - N * scale) // 2 + round(size * 0.02)

    grid = pixel.front_grid()
    for y in range(N):
        for x in range(N):
            c = grid[y][x]
            if c is None:
                continue
            rect(ox + x * scale, oy + y * scale, scale, scale, hx(c))
    return rows


def main():
    if '--write' in sys.argv:
        for name, size in SIZES.items():
            write_png(os.path.join(ICONSET, name), render(size, 'solo'))
        print(f'AppIcon {len(SIZES)} ファイルを書き出しました')
        return

    # 比較用：2案 × 4サイズ
    pad, gap = 24, 24
    previews = [1024 // 4, 180, 120, 60]
    W = pad * 2 + sum(previews) + gap * (len(previews) - 1)
    H = pad * 3 + previews[0] * 2
    rows = [[(0xf5, 0xf5, 0xf2)] * W for _ in range(H)]
    for vi, variant in enumerate(['solo', 'route']):
        ox, oy = pad, pad + vi * (previews[0] + pad)
        for s in previews:
            img = render(s, variant)
            for y in range(s):
                for x in range(s):
                    rows[oy + y][ox + x] = img[y][x]
            ox += s + gap
    write_png('/private/tmp/claude-501/-Users-yaritahiroshi------/3279e39e-5bdc-4171-8433-49708d736e7f/scratchpad/icon_compare.png', rows)
    print('上段=ハムだけ / 下段=ルート＋ハム、各 256・180・120・60px')


if __name__ == '__main__':
    main()
