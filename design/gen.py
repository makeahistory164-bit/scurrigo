# -*- coding: utf-8 -*-
import json, io, os
import pixel

B_BODY, B_BELLY, B_DARK, B_INK, B_BLUSH = "#d9a066", "#ffdfb0", "#c98f52", "#2b1a12", "#ff8f8f"
OUTL = "#4a2f20"
APP_BG, APP_TILE, APP_MINT, APP_GREEN, APP_INK = "#f2f8f4", "#dee5e0", "#a6f2c9", "#1b6b4c", "#191d1a"
ROUTE, ROUTE_GHOST, GRID = "#2f8f6b", "#b9c4bc", "#e4ebe5"

# ---- frame offsets for a 4-frame run cycle: (body bob, front foot dx, back foot dx) ----
FR = [(0, 3, -3), (-1, 0, 0), (0, -3, 3), (-1, 0, 0)]

def ham_a(size, f=0, flip=False):
    bob, fdx, bdx = FR[f % 4]
    t = ' transform="scale(-1,1) translate(-44,0)"' if flip else ''
    return f'''<svg viewBox="0 0 44 44" width="{size}" height="{size}" aria-hidden="true"><g{t}>
<circle cx="6.5" cy="25" r="3.6" fill="{B_BODY}"/>
<circle cx="14" cy="{10.5+bob}" r="5.4" fill="{B_BODY}"/><circle cx="26" cy="{9.5+bob}" r="5" fill="{B_BODY}"/>
<circle cx="14" cy="{11+bob}" r="2.5" fill="#f0b4bd"/><circle cx="26" cy="{10+bob}" r="2.3" fill="#f0b4bd"/>
<circle cx="21" cy="{23+bob}" r="15" fill="{B_BODY}"/>
<ellipse cx="24.5" cy="{27+bob}" rx="9.2" ry="8.6" fill="{B_BELLY}"/>
<ellipse cx="{15.5+bdx}" cy="37.6" rx="3.4" ry="2.2" fill="{B_DARK}"/>
<ellipse cx="{25.5+fdx}" cy="38" rx="3.4" ry="2.2" fill="{B_DARK}"/>
<circle cx="31.4" cy="{21+bob}" r="3.1" fill="{B_INK}"/><circle cx="32.5" cy="{19.9+bob}" r="1.05" fill="#fff"/>
<circle cx="35.2" cy="{26.4+bob}" r="2.7" fill="{B_BLUSH}" opacity="0.75"/>
<circle cx="36.7" cy="{22.6+bob}" r="1.7" fill="#e2748b"/></g></svg>'''

def ham_b(size, f=0, flip=False):
    bob, fdx, bdx = FR[f % 4]
    t = ' transform="scale(-1,1) translate(-44,0)"' if flip else ''
    return f'''<svg viewBox="0 0 44 44" width="{size}" height="{size}" aria-hidden="true"><g{t}>
<g fill="#e8b579" stroke="{OUTL}" stroke-width="2.2" stroke-linejoin="round">
<circle cx="6.5" cy="25" r="3.9"/><circle cx="14" cy="{10.5+bob}" r="5.6"/><circle cx="26" cy="{9.5+bob}" r="5.2"/>
<ellipse cx="{15.5+bdx}" cy="37.4" rx="3.6" ry="2.4"/><ellipse cx="{25.5+fdx}" cy="37.8" rx="3.6" ry="2.4"/>
<circle cx="21" cy="{23+bob}" r="14.6"/></g>
<ellipse cx="24.6" cy="{27+bob}" rx="8.8" ry="8.2" fill="#fff0d6"/>
<circle cx="31.4" cy="{21+bob}" r="3.2" fill="{OUTL}"/><circle cx="32.6" cy="{19.8+bob}" r="1.1" fill="#fff"/>
<circle cx="35.4" cy="{26.4+bob}" r="2.6" fill="{B_BLUSH}" opacity="0.85"/>
<circle cx="36.8" cy="{22.6+bob}" r="1.8" fill="{OUTL}"/></g></svg>'''

# 12x12 pixel sprite: rows of (x, w, color)
PIX = [
 [(2,2,'B'),(8,2,'B')],
 [(1,4,'B'),(7,4,'B')],
 [(1,10,'B')],
 [(0,11,'B')],
 [(0,9,'B'),(9,1,'K'),(10,2,'B')],
 [(0,2,'B'),(2,6,'C'),(8,3,'B'),(11,1,'P')],
 [(1,1,'B'),(2,7,'C'),(9,2,'B')],
 [(1,1,'B'),(2,7,'C'),(9,2,'B')],
 [(1,2,'B'),(3,5,'C'),(8,2,'B')],
 [(2,7,'B')],
]
PCOL = {'B': B_BODY, 'C': B_BELLY, 'K': B_INK, 'P': B_BLUSH}

def ham_c(size, f=0, flip=False):
    bob, fdx, bdx = FR[f % 4]
    dy = 0 if bob == 0 else -1
    r = []
    for y, row in enumerate(PIX):
        for x, w, c in row:
            r.append(f'<rect x="{x}" y="{y+ (1 if dy==0 else 0)}" width="{w}" height="1" fill="{PCOL[c]}"/>')
    fx = 1 if fdx > 0 else (-1 if fdx < 0 else 0)
    fy = 11 if dy == 0 else 10
    r.append(f'<rect x="{3 - fx}" y="{fy}" width="2" height="1" fill="{B_DARK}"/>')
    r.append(f'<rect x="{7 + fx}" y="{fy}" width="2" height="1" fill="{B_DARK}"/>')
    t = ' transform="scale(-1,1) translate(-12,0)"' if flip else ''
    return (f'<svg viewBox="0 0 12 12" width="{size}" height="{size}" shape-rendering="crispEdges" '
            f'aria-hidden="true"><g{t}>' + ''.join(r) + '</g></svg>')


def ham_d_front(size, f=0, flip=False):
    return f'''<svg viewBox="0 0 44 44" width="{size}" height="{size}" aria-hidden="true">
<circle cx="11.5" cy="12" r="5.6" fill="{B_BODY}"/><circle cx="32.5" cy="12" r="5.6" fill="{B_BODY}"/>
<circle cx="11.5" cy="12.4" r="3.1" fill="#f0b4bd"/><circle cx="32.5" cy="12.4" r="3.1" fill="#f0b4bd"/>
<ellipse cx="8.6" cy="27" rx="5.2" ry="5.8" fill="{B_BODY}"/><ellipse cx="35.4" cy="27" rx="5.2" ry="5.8" fill="{B_BODY}"/>
<circle cx="22" cy="24" r="15.6" fill="{B_BODY}"/>
<ellipse cx="22" cy="29.6" rx="10.2" ry="7.6" fill="{B_BELLY}"/>
<circle cx="15.4" cy="22.6" r="3.4" fill="{B_INK}"/><circle cx="28.6" cy="22.6" r="3.4" fill="{B_INK}"/>
<circle cx="16.6" cy="21.3" r="1.2" fill="#ffffff"/><circle cx="29.8" cy="21.3" r="1.2" fill="#ffffff"/>
<ellipse cx="22" cy="27.2" rx="2" ry="1.5" fill="#e2748b"/>
<rect x="20.5" y="29.4" width="1.4" height="3.1" rx="0.6" fill="#fffdf6"/>
<rect x="22.1" y="29.4" width="1.4" height="3.1" rx="0.6" fill="#fffdf6"/>
<circle cx="11.8" cy="28.4" r="2.5" fill="{B_BLUSH}" opacity="0.7"/>
<circle cx="32.2" cy="28.4" r="2.5" fill="{B_BLUSH}" opacity="0.7"/></svg>'''

def ham_d(size, f=0, flip=False):
    bob, fdx, bdx = FR[f % 4]
    t = ' transform="scale(-1,1) translate(-44,0)"' if flip else ''
    return f'''<svg viewBox="0 0 44 44" width="{size}" height="{size}" aria-hidden="true"><g{t}>
<circle cx="4.8" cy="30" r="3.2" fill="{B_BODY}"/>
<ellipse cx="15" cy="{30+bob}" rx="10.6" ry="8.6" fill="{B_BODY}"/>
<ellipse cx="{12+bdx}" cy="38.6" rx="3.2" ry="2.1" fill="{B_DARK}"/>
<ellipse cx="{21+fdx}" cy="38.8" rx="3.2" ry="2.1" fill="{B_DARK}"/>
<circle cx="19.5" cy="{10.5+bob}" r="4.8" fill="{B_BODY}"/><circle cx="33" cy="{10+bob}" r="4.6" fill="{B_BODY}"/>
<circle cx="19.5" cy="{10.9+bob}" r="2.6" fill="#f0b4bd"/><circle cx="33" cy="{10.4+bob}" r="2.5" fill="#f0b4bd"/>
<ellipse cx="17.6" cy="{24+bob}" rx="4.4" ry="5" fill="{B_BODY}"/>
<circle cx="27" cy="{20+bob}" r="12.8" fill="{B_BODY}"/>
<ellipse cx="30.6" cy="{24.6+bob}" rx="8" ry="6.2" fill="{B_BELLY}"/>
<circle cx="23.4" cy="{18.6+bob}" r="2.7" fill="{B_INK}"/><circle cx="33" cy="{18.6+bob}" r="3.2" fill="{B_INK}"/>
<circle cx="24.3" cy="{17.5+bob}" r="0.95" fill="#ffffff"/><circle cx="34.1" cy="{17.4+bob}" r="1.1" fill="#ffffff"/>
<ellipse cx="34.6" cy="{22.8+bob}" rx="1.8" ry="1.4" fill="#e2748b"/>
<rect x="33.4" y="{24.8+bob}" width="1.3" height="2.8" rx="0.55" fill="#fffdf6"/>
<rect x="34.9" y="{24.8+bob}" width="1.3" height="2.8" rx="0.55" fill="#fffdf6"/>
<circle cx="21.6" cy="{23.4+bob}" r="2.3" fill="{B_BLUSH}" opacity="0.7"/>
<circle cx="37.4" cy="{22.6+bob}" r="2.1" fill="{B_BLUSH}" opacity="0.7"/></g></svg>'''

def ham_e(size, f=0, flip=False):
    return pixel.run(size, f, flip)

HAM = {'A': ham_a, 'B': ham_b, 'C': ham_c, 'D': ham_d, 'E': ham_e}

HEAD = '''<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Zen+Maru+Gothic:wght@500;700;900&family=Zen+Kaku+Gothic+New:wght@400;500;700&display=swap">
  <style>
    body { margin: 0; }
    a { color: #1b6b4c; } a:hover { color: #12503a; }
  </style>
</helmet>
'''
TAIL = '''</x-dc>
</body>
</html>
'''
MARU = '"Zen Maru Gothic", "Hiragino Maru Gothic ProN", "Hiragino Sans", sans-serif'
KAKU = '"Zen Kaku Gothic New", "Hiragino Sans", sans-serif'

def write(name, body):
    io.open(name, 'w', encoding='utf-8').write(HEAD + body + TAIL)
    print('wrote', name)

def ham_now(size):
    return f'''<svg viewBox="0 0 44 44" width="{size}" height="{size}" aria-hidden="true">
<circle cx="20" cy="23" r="15" fill="{B_BODY}"/><circle cx="13" cy="11" r="5" fill="{B_BODY}"/>
<circle cx="25" cy="10" r="5" fill="{B_BODY}"/><circle cx="22" cy="27" r="9" fill="{B_BELLY}"/>
<circle cx="31" cy="22" r="3.4" fill="{B_INK}"/><circle cx="34" cy="27" r="3.2" fill="{B_BLUSH}"/>
<circle cx="6" cy="25" r="3.5" fill="{B_BODY}"/>
<g stroke="#5c3a28" stroke-width="1.6" stroke-linecap="round" fill="none">
<line x1="15" y1="36" x2="11" y2="40"/><line x1="25" y1="36" x2="29" y2="40"/>
<path d="M 33.6 29.0 A 5 5 0 0 1 30.2 31.9"/></g></svg>'''

SIZES = [(86, '空状態'), (58, 'サマリー'), (44, 'REPLAY'), (36, 'カード')]

DIRS = [
    ('E', 'もふドット', '参照イラストに寄せた案・約40×40ピクセル',
     '共有いただいたイラストから配色と描き方を写しました。輪郭が黒ではなく暖かい茶（#c38364）、正面がクリーム、背中がキャラメル、鼻と手足がコーラルです。フレーム間で体積がずれないので走行アニメも破綻せず、Flutter側は座標配列をCustomPainterで描くだけなので画像アセットも追加パッケージも要りません。',
     '参照イラストは約68×68ピクセルで陰影が細かく描き込まれています。ここでは約40×40まで落としているので、大きく表示すると密度の差が出ます。'),
    ('A', 'まるハム', '輪郭線なし・円だけで構成',
     '現状の延長。丸の重なりだけで作るので、どのサイズでも形が崩れません。いま実装されている絵に一番近く、差し替えコストが最小です。',
     '個性は弱め。他のかわいい系アプリに埋もれる危険があります。'),
    ('B', '線ハム', '太い輪郭線＋フラット塗り',
     '輪郭線がルートの緑線や地図の上でもキャラを分離するので、REPLAY中に一番見失いません。ステッカーやアイコンに展開しやすい形です。',
     '線幅が固定なので、36ptまで縮むと線が太く見えて表情が潰れがちです。'),
    ('D', 'エモジ寄せ', '顔が主役・頬袋と前歯あり',
     'ハムスターの絵文字が「かわいい」と認識される要素 — 大きな丸顔、小さい耳、クリーム色のマズル、離れた黒目、頬袋、前歯 — を入れた案です。初見での「ハムスターだ」という認識が4案で最も速くなります。',
     'Appleの絵文字の絵を写すことはできません（著作物）。ここにあるのは同じモチーフから描いた別の絵です。また顔が主役なので、走行時は斜め向きに崩す必要があります。'),
]

def size_strip(key, bg):
    cells = []
    for s, label in SIZES:
        cells.append(
            f'<div style="display:flex; flex-direction:column; align-items:center; gap:8px">'
            f'<div style="width:96px; height:96px; border-radius:10px; background:{bg}; '
            f'display:flex; align-items:center; justify-content:center">{HAM[key](s)}</div>'
            f'<div style="font:500 11px {KAKU}; color:#8a8378; letter-spacing:.04em">{s}pt<br>{label}</div></div>')
    return ('<div style="display:flex; gap:12px; align-items:flex-start">' + ''.join(cells) + '</div>')

def preview(key):
    if key not in ('D', 'E'):
        return HAM[key](160)
    if key == 'E':
        lab = 'font:500 11px ' + KAKU + '; color:#8a8378; margin-top:6px; text-align:center'
        return (f'<div><div style="display:flex; align-items:center; justify-content:center">{pixel.front(150)}</div>'
                f'<div style="{lab}">正面（静止用）</div></div>'
                f'<div><div style="display:flex; align-items:center; justify-content:center">{pixel.run(150)}</div>'
                f'<div style="{lab}">横向き（走行用）</div></div>')
    lab = 'font:500 11px ' + KAKU + '; color:#8a8378; margin-top:6px; text-align:center'
    return (f'<div><div style="display:flex; align-items:center; justify-content:center">{ham_d_front(140)}</div>'
            f'<div style="{lab}">正面（静止用）</div></div>'
            f'<div><div style="display:flex; align-items:center; justify-content:center">{ham_d(140)}</div>'
            f'<div style="{lab}">斜め（走行用）</div></div>')

def build_main():
    cards = []
    for key, name, sub, why, cost in DIRS:
        cards.append(f'''<div style="display:flex; flex-direction:column; gap:16px; background:#ffffff; border:1px solid #e6e0d6; border-radius:16px; padding:24px">
  <div style="display:flex; flex-direction:column; gap:4px">
    <div style="font:700 12px {KAKU}; letter-spacing:.18em; color:{APP_GREEN}">案 {key}</div>
    <div style="font:900 26px {MARU}; color:#2a241d">{name}</div>
    <div style="font:400 13px {KAKU}; color:#8a8378">{sub}</div>
  </div>
  <div style="height:200px; border-radius:12px; background:{GRID}; display:flex; align-items:center; justify-content:center; gap:28px">{preview(key)}</div>
  <div style="font:400 13.5px {KAKU}; color:#4a453d; line-height:1.75">{why}</div>
  <div style="font:400 13px {KAKU}; color:#9a5b3c; line-height:1.7; padding-left:12px; border-left:2px solid #e0c9ba">トレードオフ：{cost}</div>
  <div style="font:700 11px {KAKU}; letter-spacing:.14em; color:#8a8378; margin-top:4px">実寸で見る</div>
  {size_strip(key, GRID)}
</div>''')
    now_cells = ''.join(
        f'<div style="display:flex; flex-direction:column; align-items:center; gap:8px">'
        f'<div style="width:96px; height:96px; border-radius:10px; background:{GRID}; display:flex; align-items:center; justify-content:center">{ham_now(s)}</div>'
        f'<div style="font:500 11px {KAKU}; color:#8a8378">{s}pt</div></div>' for s, _ in SIZES)
    return f'''<div style="width:1180px; min-height:1900px; box-sizing:border-box; padding:56px; background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:40px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:{APP_GREEN}">SCURRIGO / CHARACTER</div>
    <div style="font:900 40px {MARU}; color:#2a241d">キャラクター方向性</div>
    <div style="font:400 15px {KAKU}; color:#6b655c; line-height:1.8; max-width:74ch">ハムスターはアプリ内で 36〜86pt でしか表示されません。大きい絵を縮めると必ず潰れるので、最初から実寸で見比べて決めます。1案を選んでください。選んだ案でポーズと走行フレームを作り込みます。</div>
  </div>
  <div style="display:grid; grid-template-columns:repeat(2, minmax(0,1fr)); gap:24px">{''.join(cards)}</div>
  <div style="margin-top:44px; padding-top:32px; border-top:1px solid #e6e0d6; display:flex; gap:40px; align-items:flex-start">
    <div style="display:flex; flex-direction:column; gap:6px; width:300px">
      <div style="font:700 16px {MARU}; color:#2a241d">現状（実装済み）</div>
      <div style="font:400 13px {KAKU}; color:#6b655c; line-height:1.75">hamster_marker.dart の 61 行。円と線とアークだけの1ポーズで、足が線画なので小さくすると消えます。案Aはこれを整えた延長線上にあります。</div>
    </div>
    <div style="display:flex; gap:10px">{now_cells}</div>
  </div>
</div>'''

def build_poses():
    rows = []
    for key, name, _, _, _ in DIRS:
        frames = ''.join(
            f'<div style="display:flex; flex-direction:column; align-items:center; gap:8px">'
            f'<div style="width:108px; height:108px; border-radius:12px; background:{GRID}; display:flex; align-items:center; justify-content:center">{HAM[key](80, f)}</div>'
            f'<div style="font:500 11px {KAKU}; color:#8a8378">{f+1}</div></div>' for f in range(4))
        rows.append(f'''<div style="display:flex; align-items:center; gap:32px">
  <div style="width:150px; display:flex; flex-direction:column; gap:2px">
    <div style="font:700 11px {KAKU}; letter-spacing:.16em; color:{APP_GREEN}">案 {key}</div>
    <div style="font:900 22px {MARU}; color:#2a241d">{name}</div>
  </div>
  <div style="display:flex; gap:12px">{frames}</div>
  <div style="display:flex; flex-direction:column; align-items:center; gap:8px; margin-left:20px; padding-left:32px; border-left:1px dashed #ddd6ca">
    <div style="width:108px; height:108px; border-radius:12px; background:{GRID}; display:flex; align-items:center; justify-content:center">{HAM[key](80, 0, True)}</div>
    <div style="font:500 11px {KAKU}; color:#8a8378">左向き</div>
  </div>
</div>''')
    return f'''<div style="width:1180px; min-height:900px; box-sizing:border-box; padding:56px; background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:36px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:{APP_GREEN}">SCURRIGO / RUN CYCLE</div>
    <div style="font:900 34px {MARU}">走行4フレーム</div>
    <div style="font:400 14.5px {KAKU}; color:#6b655c; line-height:1.8; max-width:78ch">1・3 が接地、2・4 が跳ね（体が1px上がる）。REPLAY では 8fps 前後で回す想定です。左向きは FR-06-5 のとおり左右反転で作るので、非対称な要素を顔に入れないことが条件になります。</div>
  </div>
  <div style="display:flex; flex-direction:column; gap:28px">{''.join(rows)}</div>
</div>'''

def sw(hexv, name, note):
    ink = '#ffffff' if hexv in (APP_GREEN, B_INK, OUTL, '#0f3f2c') else '#2a241d'
    return (f'<div style="display:flex; flex-direction:column; gap:8px">'
            f'<div style="height:88px; border-radius:12px; background:{hexv}; border:1px solid rgba(0,0,0,.08); '
            f'display:flex; align-items:flex-end; padding:10px; box-sizing:border-box">'
            f'<span style="font:700 12px {KAKU}; color:{ink}; opacity:.85">{hexv}</span></div>'
            f'<div style="font:700 13px {KAKU}; color:#2a241d">{name}</div>'
            f'<div style="font:400 11.5px {KAKU}; color:#8a8378; line-height:1.6">{note}</div></div>')

def build_palette():
    app = [(APP_BG,'surface','画面の地。theme.dart のシードから生成'),
           (APP_TILE,'surfaceContainer','距離・時間タイルの地'),
           (APP_MINT,'secondaryContainer','サマリーの帯、累計バナー'),
           (APP_GREEN,'primary','RUN START、FINISH'),
           (ROUTE,'seed #2f8f6b','ColorScheme.fromSeed の種'),
           (APP_INK,'onSurface','本文')]
    chara = [(pixel.CREAM,'cream','顔の前面・お腹'),(pixel.HI,'highlight','マズルの明るい面'),
             (pixel.MID,'mid','クリームとタンの中間'),(pixel.TAN,'tan','背中・頭・耳'),
             (pixel.SHADE,'shade','頭の上の陰'),(pixel.OUTL,'outline','輪郭。黒を使わない'),
             (pixel.EYE,'eye','目。黒ではなく暗い赤茶'),(pixel.PINK,'pink','鼻・耳の内側・手足'),
             ('#c8ebc1','mint','参照イラストの背景')]
    rows = ''.join(
        f'<tr><td style="padding:11px 0; border-bottom:1px solid #ece6dc; font:700 14px {KAKU}">{s}pt</td>'
        f'<td style="padding:11px 0; border-bottom:1px solid #ece6dc; font:400 13.5px {KAKU}; color:#4a453d">{w}</td>'
        f'<td style="padding:11px 0; border-bottom:1px solid #ece6dc; font:400 12px {KAKU}; color:#8a8378">{f}</td></tr>'
        for s, w, f in [(86,'コレクションの空状態','run_collection_screen.dart:328'),
                        (58,'RUN サマリーの帯','run_summary_screen.dart:61'),
                        (52,'ホームのタイトル横','run_home_screen.dart:49'),
                        (48,'コレクションの累計バナー','run_collection_screen.dart:158'),
                        (44,'RUN REPLAY（既定値）','route_painter.dart:60'),
                        (36,'RUN カードのサムネ上','run_collection_screen.dart:231')])
    return f'''<div style="width:1180px; min-height:780px; box-sizing:border-box; padding:56px; background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:36px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:{APP_GREEN}">SCURRIGO / TOKENS</div>
    <div style="font:900 34px {MARU}">配色と実寸の規定</div>
    <div style="font:400 14.5px {KAKU}; color:#6b655c; line-height:1.8; max-width:78ch">上段はアプリの実測値、下段は共有いただいた参照イラストから実際に抽出した色です。輪郭に黒を使わず暖かい茶でとめる、目も純黒にしない、という2点がこの絵柄の肝でした。</div>
  </div>
  <div style="display:flex; gap:56px; align-items:flex-start">
    <div style="flex:1">
      <div style="font:700 13px {KAKU}; letter-spacing:.12em; color:#8a8378; margin-bottom:16px">アプリ</div>
      <div style="display:grid; grid-template-columns:repeat(3, minmax(0,1fr)); gap:18px">{''.join(sw(*a) for a in app)}</div>
      <div style="font:700 13px {KAKU}; letter-spacing:.12em; color:#8a8378; margin:32px 0 16px">キャラクター（参照イラストから抽出）</div>
      <div style="display:grid; grid-template-columns:repeat(3, minmax(0,1fr)); gap:18px">{''.join(sw(*c) for c in chara)}</div>
    </div>
    <div style="width:420px">
      <div style="font:700 13px {KAKU}; letter-spacing:.12em; color:#8a8378; margin-bottom:16px">表示サイズと使用箇所</div>
      <table style="width:100%; border-collapse:collapse">{rows}</table>
      <div style="margin-top:22px; padding:16px 18px; background:#fff; border:1px solid #e6e0d6; border-radius:12px; font:400 12.5px {KAKU}; color:#6b655c; line-height:1.8">最小は 36pt。ここで読めない描き込みは入れない、が唯一の制約です。</div>
    </div>
  </div>
</div>'''

def icon_svg(size, variant, radius_ratio=0.2237):
    r = size * radius_ratio
    ham = pixel.front(int(size * (0.46 if variant == 'route' else 0.64)))
    route = ('<path d="M 170 838 V 372 H 640" fill="none" stroke="#a6f2c9" stroke-width="56" '
             'stroke-linecap="round" stroke-linejoin="round"/>'
             '<circle cx="170" cy="838" r="44" fill="#ffffff"/>') if variant == 'route' else ''
    inner = (f'<svg viewBox="0 0 1024 1024" width="{size}" height="{size}" style="display:block">'
             f'<rect width="1024" height="1024" fill="{APP_GREEN}"/>{route}</svg>')
    pos = ('left:66%; top:36%;' if variant == 'route' else 'left:50%; top:52%;')
    return (f'<div style="position:relative; width:{size}px; height:{size}px; border-radius:{r}px; overflow:hidden; '
            f'box-shadow:0 {round(size*0.02,1)}px {round(size*0.06,1)}px rgba(15,63,44,.22)">{inner}'
            f'<div style="position:absolute; {pos} transform:translate(-50%,-50%)">{ham}</div></div>')


def build_icon():
    def col(variant, name, note):
        prev = ''.join(
            f'<div style="display:flex; flex-direction:column; align-items:center; gap:8px">{icon_svg(p, variant)}'
            f'<div style="font:500 11px {KAKU}; color:#8a8378">{p}px</div></div>' for p in (180, 120, 60))
        return f'''<div style="display:flex; flex-direction:column; gap:20px; align-items:flex-start">
  <div style="display:flex; flex-direction:column; gap:3px">
    <div style="font:900 22px {MARU}; color:#2a241d">{name}</div>
    <div style="font:400 12.5px {KAKU}; color:#8a8378; line-height:1.7; max-width:38ch">{note}</div>
  </div>
  {icon_svg(300, variant)}
  <div style="display:flex; gap:20px; align-items:flex-end">{prev}</div>
</div>'''
    return f'''<div style="width:1180px; min-height:720px; box-sizing:border-box; padding:56px; background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:40px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:{APP_GREEN}">SCURRIGO / APP ICON</div>
    <div style="font:900 34px {MARU}">アプリアイコン</div>
    <div style="font:400 14.5px {KAKU}; color:#6b655c; line-height:1.8; max-width:78ch">書き出しは 1024×1024、角丸なし・透過なしで提出します（角丸は OS が付けます）。ここでの角丸はホーム画面での見え方の確認用です。</div>
  </div>
  <div style="display:flex; gap:72px">
    {col('route', 'ルート＋ハム', 'GPSアプリだと一目でわかる。ただし60pxではルート線が細部として潰れ、情報量が多く見えます。')}
    {col('solo', 'ハムだけ', '60pxでの識別性が最も高い。ランニングアプリだとアイコンだけでは伝わらないのが弱点です。')}
  </div>
</div>'''

SHOT_BG, CREAM, SUBTLE = '#0f3f2c', '#f4ede0', '#9fd4bb'
GRIDBG = (f'background-color:#dfe7e1; background-image:linear-gradient({GRID} 2px, transparent 2px),'
          f'linear-gradient(90deg, {GRID} 2px, transparent 2px); background-size:125px 125px;')

def phone(inner):
    return (f'<div style="width:1000px; height:2000px; border-radius:68px; overflow:hidden; background:{APP_BG}; '
            f'box-shadow:0 40px 90px rgba(0,0,0,.35); flex:none">{inner}</div>')

def shot(headline, sub, inner):
    lines = ''.join(f'<div>{l}</div>' for l in headline)
    return f'''<div style="width:1290px; height:2796px; box-sizing:border-box; background:{SHOT_BG}; font-family:{KAKU}; display:flex; flex-direction:column; align-items:center; padding:130px 0 0">
  <div style="display:flex; flex-direction:column; gap:14px; align-items:center; text-align:center; margin-bottom:70px">
    <div style="font:900 78px {MARU}; color:{CREAM}; line-height:1.34; letter-spacing:.01em">{lines}</div>
    <div style="font:500 32px {KAKU}; color:{SUBTLE}; line-height:1.6">{sub}</div>
  </div>
  {phone(inner)}
</div>'''

def mini_route(d, w=380, h=200):
    return (f'<svg viewBox="0 0 {w} {h}" width="100%" height="100%" style="display:block">'
            f'<path d="{d}" fill="none" stroke="{ROUTE}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<circle cx="{d.split()[1]}" cy="{d.split()[2]}" r="11" fill="{ROUTE}" stroke="#fff" stroke-width="6"/></svg>')

def build_shot1():
    inner = f'''<div style="display:flex; flex-direction:column; height:100%">
  <div style="text-align:center; font:500 46px {MARU}; color:{APP_INK}; padding:60px 0 40px">RUN REPLAY</div>
  <div style="flex:1; position:relative; {GRIDBG}">
    <svg viewBox="0 0 1000 1560" width="1000" height="1560" style="display:block; position:absolute; inset:0">
      <path d="M 200 1300 V 380 H 760 V 1060 H 330" fill="none" stroke="{ROUTE_GHOST}" stroke-width="26" stroke-linecap="round" stroke-linejoin="round"/>
      <path d="M 200 1300 V 380 H 760 V 800" fill="none" stroke="{ROUTE}" stroke-width="26" stroke-linecap="round" stroke-linejoin="round"/>
      <circle cx="200" cy="1300" r="20" fill="{ROUTE}" stroke="#ffffff" stroke-width="10"/>
    </svg>
    <div style="position:absolute; left:702px; top:742px">{pixel.run(116, 0)}</div>
  </div>
</div>'''
    return shot(['走った道が、', 'ハムスターの冒険になる。'],
                'GPSで記録したルートの上を、ハムスターがスタートからゴールまで走ります。', inner)

def build_shot2():
    cards = [('8/29', '5.23 km', '31:42', 'M 40 160 V 60 H 200 V 140 H 330', ['⭐']),
             ('8/27', '3.10 km', '19:04', 'M 50 150 H 180 V 55 H 320', []),
             ('8/24', '7.41 km', '46:20', 'M 40 60 V 150 H 190 V 70 H 340 V 150', ['👑']),
             ('8/22', '2.05 km', '13:38', 'M 60 140 Q 190 40 330 130', []),
             ('8/19', '4.62 km', '28:11', 'M 50 60 H 170 V 150 H 330 V 70', ['🌅']),
             ('8/17', '6.08 km', '38:55', 'M 40 130 V 60 H 200 V 150 H 340 V 90', ['☔'])]
    out = []
    for date, dist, dur, d, badges in cards:
        chips = ''.join(f'<div style="width:60px; height:60px; border-radius:14px; background:{APP_MINT}; display:flex; align-items:center; justify-content:center; font-size:30px">{b}</div>' for b in badges)
        badge_row = (f'<div style="display:flex; gap:10px; margin-top:6px">{chips}</div>' if badges
                     else f'<div style="font:400 24px {KAKU}; color:#8d968f; margin-top:12px">獲得バッジなし</div>')
        out.append(f'''<div style="border-radius:24px; overflow:hidden; background:{APP_TILE}; display:flex; flex-direction:column">
  <div style="height:200px; position:relative; {GRIDBG}">{mini_route(d)}
    <div style="position:absolute; right:16px; bottom:14px">{pixel.run(58, 0)}</div></div>
  <div style="padding:22px 24px 26px; display:flex; flex-direction:column; gap:4px">
    <div style="font:400 24px {KAKU}; color:#6b746e">{date}</div>
    <div style="font:700 42px {KAKU}; color:{APP_INK}">{dist}</div>
    <div style="font:400 26px {KAKU}; color:#6b746e">{dur}</div>{badge_row}
  </div></div>''')
    inner = f'''<div style="display:flex; flex-direction:column; height:100%; padding:60px 40px 0; box-sizing:border-box">
  <div style="text-align:center; font:500 44px {MARU}; color:{APP_INK}; padding-bottom:36px">RUN COLLECTION</div>
  <div style="display:flex; align-items:center; gap:26px; background:{APP_MINT}; border-radius:26px; padding:30px 34px; margin-bottom:34px">
    {pixel.front(88)}
    <div style="display:flex; flex-direction:column; gap:2px; flex-grow:1">
      <div style="font:500 26px {KAKU}; color:#0f4a35">累計冒険距離</div>
      <div style="font:900 56px {MARU}; color:#0f4a35">24.8 km</div>
    </div>
    <div style="font:700 34px {KAKU}; color:#0f4a35">18 RUN</div>
  </div>
  <div style="display:grid; grid-template-columns:repeat(2, minmax(0,1fr)); gap:30px">{''.join(out)}</div>
</div>'''
    return shot(['走るたび、', '冒険カードが増える。'],
                '1回のRUNが1枚のカードになって、ハムスターとの思い出として貯まっていきます。', inner)

def build_shot3():
    tiles = ''.join(
        f'<div style="display:flex; align-items:center; justify-content:space-between; background:{APP_TILE}; border-radius:22px; padding:32px 36px">'
        f'<div style="font:400 34px {KAKU}; color:#3f4a44">{k}</div>'
        f'<div style="font:700 52px {KAKU}; color:{APP_INK}">{v}</div></div>'
        for k, v in [('距離', '5.23 km'), ('時間', '31:42'), ('平均ペース', '6\'04" /km')])
    weather = ''.join(
        f'<div style="display:flex; align-items:center; gap:12px; padding:20px 26px; border-radius:999px; '
        f'border:2px solid {"transparent" if sel else "#c9d4cd"}; background:{APP_MINT if sel else "transparent"}">'
        f'<span style="font-size:32px">{ic}</span><span style="font:500 30px {KAKU}; color:{APP_INK}">{lb}</span></div>'
        for ic, lb, sel in [('☀️', '晴れ', False), ('🌤', 'くもり', False), ('☔', '雨', True), ('❄️', '雪', False)])
    badges = ''.join(
        f'<div style="display:flex; align-items:center; gap:14px; padding:18px 28px; border-radius:16px; background:{APP_MINT}">'
        f'<span style="font-size:34px">{ic}</span><span style="font:700 28px {KAKU}; color:#0f4a35; letter-spacing:.06em">{lb}</span></div>'
        for ic, lb in [('⭐', 'FIRST 5K'), ('👑', 'LONGEST ADVENTURE')])
    inner = f'''<div style="display:flex; flex-direction:column; height:100%; padding:60px 40px 0; box-sizing:border-box; gap:30px">
  <div style="text-align:center; font:500 44px {MARU}; color:{APP_INK}">RUN SUMMARY</div>
  <div style="display:flex; align-items:center; gap:28px; background:{APP_MINT}; border-radius:26px; padding:36px 38px">
    {pixel.front(130)}
    <div style="display:flex; flex-direction:column; gap:6px">
      <div style="font:900 52px {MARU}; color:#0f4a35">森まで大冒険</div>
      <div style="font:500 28px {KAKU}; color:#2c6a52">保存しました</div>
    </div>
  </div>
  <div style="display:flex; flex-direction:column; gap:20px">{tiles}</div>
  <div style="display:flex; flex-direction:column; gap:18px">
    <div style="font:700 32px {MARU}; color:{APP_INK}">今日の天気</div>
    <div style="display:flex; gap:16px">{weather}</div>
  </div>
  <div style="display:flex; flex-direction:column; gap:18px">
    <div style="font:700 32px {MARU}; color:{APP_INK}">獲得バッジ</div>
    <div style="display:flex; gap:16px; flex-wrap:wrap">{badges}</div>
  </div>
  <div style="margin-top:auto; padding-bottom:56px; display:flex; flex-direction:column; gap:20px">
    <div style="border:2px solid #b8c6bf; border-radius:18px; padding:30px 0; text-align:center; font:500 34px {KAKU}; color:{APP_GREEN}">もう一度見る</div>
    <div style="background:{APP_GREEN}; border-radius:18px; padding:32px 0; text-align:center; font:500 34px {KAKU}; color:#ffffff">コレクションへ</div>
  </div>
</div>'''
    return shot(['速くなくていい。', '今日も、とっとこ。'],
                '数字で追い込まないランニング。距離は「森まで大冒険」に翻訳されます。', inner)

write('Main.dc.html', build_main())
write('Poses.dc.html', build_poses())
write('Palette.dc.html', build_palette())
write('AppIcon.dc.html', build_icon())
write('Screenshot1.dc.html', build_shot1())
write('Screenshot2.dc.html', build_shot2())
write('Screenshot3.dc.html', build_shot3())

canvas = {
  "pages": [{"id": "page-1", "name": "キャラクター"}, {"id": "page-2", "name": "ストア素材"}],
  "artboards": [
    {"file": "Main.dc.html",  "x": 0,    "y": 0,    "w": 1180, "h": 1900, "page": "page-1", "title": "キャラクター方向性"},
    {"file": "Poses.dc.html", "x": 1300, "y": 0,    "w": 1180, "h": 900,  "page": "page-1", "title": "走行4フレーム"},
    {"file": "Palette.dc.html","x": 1300,"y": 1040, "w": 1180, "h": 780,  "page": "page-1", "title": "配色と実寸"},
    {"file": "AppIcon.dc.html","x": 0,   "y": 0,    "w": 1180, "h": 720,  "page": "page-2", "title": "アプリアイコン"},
    {"file": "Screenshot1.dc.html", "x": 1300, "y": 0, "w": 1290, "h": 2796, "page": "page-2", "title": "スクリーンショット 1"},
    {"file": "Screenshot2.dc.html", "x": 2700, "y": 0, "w": 1290, "h": 2796, "page": "page-2", "title": "スクリーンショット 2"},
    {"file": "Screenshot3.dc.html", "x": 4100, "y": 0, "w": 1290, "h": 2796, "page": "page-2", "title": "スクリーンショット 3"}
  ],
  "annotations": [
    {"id": "pick-one", "x": 0, "y": -150, "w": 460, "page": "page-1",
     "text": "案を1つ選んでください。\n選んだ案でポーズと走行フレームを作り込み、ストア素材も差し替えます。\n\n案Dは絵文字の絵を写したものではありません。同じモチーフから描いた別の絵です。"},
    {"id": "store-note", "x": 0, "y": -150, "w": 520, "page": "page-2",
     "text": "スクリーンショットは 1290×2796（iPhone 6.9インチ）。\n数値は見本です。実データに差し替えてから提出してください。"}
  ],
  "launch": {"view": "canvas", "page": "page-1"}
}
io.open('canvas.json', 'w', encoding='utf-8').write(json.dumps(canvas, ensure_ascii=False, indent=2))
print('wrote canvas.json')
