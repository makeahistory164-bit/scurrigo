# -*- coding: utf-8 -*-
"""UIリニューアルの方向性3案を、実寸のiPhoneフレームで並べる。"""
import io, json, sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import pixel

W, H = 390, 844
PACE = '3\'07"'

HEAD = '''<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Klee+One:wght@400;600&family=DotGothic16&family=Zen+Maru+Gothic:wght@500;700;900&family=Zen+Kaku+Gothic+New:wght@400;500;700&family=JetBrains+Mono:wght@400;700&display=swap">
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

def write(name, body):
    io.open(name, 'w', encoding='utf-8').write(HEAD + body + TAIL)
    print('wrote', name)

# ---- 3方向のトークン ----
T = {
 'A': dict(name='冒険手帳', bg='#f7f1e3', panel='#fffdf6', ink='#3b3226', muted='#8a7c65',
           rule='#ded2ba', accent='#2f6d4f', warm='#c0703c', radius='4px',
           disp='"Klee One", "Hiragino Mincho ProN", serif',
           body='"Klee One", "Hiragino Sans", sans-serif'),
 'B': dict(name='ゲーム画面', bg='#14261e', panel='#1e3a2c', ink='#eafff2', muted='#7fae96',
           rule='#3f6b53', accent='#a6f2c9', warm='#eab67b', radius='0px',
           disp='"DotGothic16", "Hiragino Sans", sans-serif',
           body='"DotGothic16", "Hiragino Sans", sans-serif'),
 'C': dict(name='やわらかミニマル', bg='#fbf7f1', panel='#ffffff', ink='#2a241f', muted='#857b6e',
           rule='#eae2d6', accent='#1b6b4c', warm='#eab67b', radius='22px',
           disp='"Zen Maru Gothic", "Hiragino Maru Gothic ProN", sans-serif',
           body='"Zen Kaku Gothic New", "Hiragino Sans", sans-serif'),
}

def frame(t, inner, pad='0'):
    return (f'<div style="width:{W}px; height:{H}px; box-sizing:border-box; background:{t["bg"]}; '
            f'color:{t["ink"]}; font-family:{t["body"]}; overflow:hidden; padding:{pad}; '
            f'display:flex; flex-direction:column">{inner}</div>')

def route_svg(t, w=330, h=300, ham=44):
    return f'''<div style="position:relative; width:{w}px; height:{h}px">
<svg viewBox="0 0 {w} {h}" width="{w}" height="{h}" style="display:block">
<path d="M 46 {h-40} V 54 H {w-58} V {h-96}" fill="none" stroke="{t['rule']}" stroke-width="9"
      stroke-linecap="round" stroke-linejoin="round"/>
<path d="M 46 {h-40} V 54 H {w-58} V {h-150}" fill="none" stroke="{t['accent']}" stroke-width="9"
      stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="46" cy="{h-40}" r="7" fill="{t['accent']}" stroke="{t['panel']}" stroke-width="4"/>
</svg>
<div style="position:absolute; left:{w-58-ham//2}px; top:{h-150-ham//2}px">{pixel.run(ham)}</div>
</div>'''

# ================= 案A 冒険手帳 =================
GRID_A = ("background-image:linear-gradient(#e7dcc6 1px,transparent 1px),"
          "linear-gradient(90deg,#e7dcc6 1px,transparent 1px); background-size:26px 26px;")

def home_A():
    t = T['A']
    return frame(t, f'''
<div style="{GRID_A} flex:1; display:flex; flex-direction:column; padding:26px 22px 22px">
  <div style="display:flex; align-items:flex-end; justify-content:space-between; margin-bottom:26px">
    <div>
      <div style="font:600 30px {t['disp']}; letter-spacing:.04em; line-height:1">SCURRIGO</div>
      <div style="font:400 13px {t['body']}; color:{t['muted']}; margin-top:5px">今日も、とっとこ。</div>
    </div>
    <div style="width:30px; height:30px; border:1.5px solid {t['rule']}; border-radius:50%;
         display:flex; align-items:center; justify-content:center; font-size:14px; color:{t['muted']}">⚙</div>
  </div>

  <div style="background:{t['panel']}; border:1.5px solid {t['ink']}; border-radius:{t['radius']};
       padding:20px 22px; box-shadow:4px 4px 0 {t['rule']}; position:relative">
    <div style="font:400 11px {t['body']}; letter-spacing:.18em; color:{t['muted']}">累計冒険距離</div>
    <div style="display:flex; align-items:baseline; gap:8px; margin-top:6px">
      <div style="font:600 46px {t['disp']}; line-height:1; letter-spacing:-.01em">2.10</div>
      <div style="font:400 17px {t['body']}; color:{t['muted']}">km</div>
    </div>
    <div style="position:absolute; right:18px; top:16px; transform:rotate(-9deg);
         border:2px solid {t['warm']}; color:{t['warm']}; border-radius:3px; padding:3px 9px;
         font:600 12px {t['body']}; letter-spacing:.1em">3 RUN</div>
  </div>

  <div style="flex:1; display:flex; align-items:center; justify-content:center; padding:18px 0">
    <div style="text-align:center">
      {pixel.front(120)}
      <div style="font:400 12px {t['body']}; color:{t['muted']}; margin-top:10px">前回 0.62 km ・ 8月31日</div>
    </div>
  </div>

  <div style="display:flex; gap:10px; margin-bottom:14px">
    <div style="flex:1; border:1.5px dashed {t['rule']}; border-radius:{t['radius']}; padding:11px 0;
         text-align:center; font:600 13px {t['body']}; color:{t['ink']}">コレクション</div>
    <div style="flex:1; border:1.5px dashed {t['rule']}; border-radius:{t['radius']}; padding:11px 0;
         text-align:center; font:600 13px {t['body']}; color:{t['ink']}">バッジ</div>
  </div>
  <div style="background:{t['accent']}; color:#fdfaf2; border-radius:{t['radius']}; padding:19px 0;
       text-align:center; font:600 19px {t['disp']}; letter-spacing:.1em; box-shadow:4px 4px 0 {t['ink']}">RUN START</div>
</div>''')

def run_A():
    t = T['A']
    return frame(t, f'''
<div style="{GRID_A} flex:1; display:flex; flex-direction:column; padding:22px 22px 20px">
  <div style="text-align:center; font:600 15px {t['disp']}; letter-spacing:.3em; color:{t['muted']}; margin-bottom:14px">RUNNING</div>
  <div style="background:{t['panel']}; border:1.5px solid {t['ink']}; border-radius:{t['radius']};
       padding:14px; box-shadow:4px 4px 0 {t['rule']}; display:flex; justify-content:center">
    {route_svg(t, 300, 268, 42)}
  </div>
  <div style="margin:16px 0 14px; display:flex; align-items:center; gap:8px; font:400 12px {t['body']}; color:{t['accent']}">
    <span style="width:8px; height:8px; border-radius:50%; background:{t['accent']}"></span>GPS記録中
  </div>
  <div style="background:{t['panel']}; border:1.5px solid {t['ink']}; border-radius:{t['radius']};
       box-shadow:4px 4px 0 {t['rule']}; padding:16px 20px; display:flex; flex-direction:column; gap:12px">
    <div style="display:flex; align-items:baseline; justify-content:space-between; border-bottom:1px dotted {t['rule']}; padding-bottom:11px">
      <span style="font:400 12px {t['body']}; letter-spacing:.14em; color:{t['muted']}">距離</span>
      <span style="font:600 34px {t['disp']}; line-height:1">0.62<span style="font:400 14px {t['body']}; color:{t['muted']}"> km</span></span>
    </div>
    <div style="display:flex; gap:20px">
      <div style="flex:1"><div style="font:400 11px {t['body']}; letter-spacing:.14em; color:{t['muted']}">時間</div>
        <div style="font:600 22px {t['disp']}; margin-top:2px">01:56</div></div>
      <div style="flex:1"><div style="font:400 11px {t['body']}; letter-spacing:.14em; color:{t['muted']}">平均ペース</div>
        <div style="font:600 22px {t['disp']}; margin-top:2px">3'07"</div></div>
    </div>
  </div>
  <div style="flex:1"></div>
  <div style="display:flex; gap:10px">
    <div style="flex:1; border:1.5px solid {t['ink']}; border-radius:{t['radius']}; padding:15px 0;
         text-align:center; font:600 15px {t['body']}; background:{t['panel']}">一時停止</div>
    <div style="flex:1; background:{t['warm']}; color:#fffaf3; border-radius:{t['radius']}; padding:15px 0;
         text-align:center; font:600 15px {t['disp']}; letter-spacing:.08em; box-shadow:3px 3px 0 {t['ink']}">FINISH</div>
  </div>
</div>''')

# ================= 案B ゲーム画面 =================
def panel_B(t, inner, pad='14px 16px'):
    return (f'<div style="background:{t["panel"]}; border:3px solid {t["rule"]}; '
            f'box-shadow:inset 0 0 0 1px {t["bg"]}; padding:{pad}">{inner}</div>')

def home_B():
    t = T['B']
    return frame(t, f'''
<div style="flex:1; display:flex; flex-direction:column; padding:22px 18px 20px; gap:14px">
  <div style="display:flex; align-items:center; justify-content:space-between">
    <div style="font:400 24px {t['disp']}; letter-spacing:.06em; color:{t['accent']}">SCURRIGO</div>
    <div style="border:2px solid {t['rule']}; padding:3px 8px; font:400 12px {t['disp']}; color:{t['muted']}">SET</div>
  </div>
  <div style="font:400 12px {t['body']}; color:{t['muted']}; margin-top:-8px">今日も、とっとこ。</div>

  {panel_B(t, f"""
    <div style="font:400 12px {t['disp']}; letter-spacing:.14em; color:{t['muted']}">ソウケイ ボウケン キョリ</div>
    <div style="display:flex; align-items:baseline; gap:6px; margin-top:8px">
      <div style="font:400 40px {t['disp']}; color:{t['accent']}; line-height:1; letter-spacing:.02em">2.10</div>
      <div style="font:400 16px {t['disp']}; color:{t['ink']}">km</div>
      <div style="margin-left:auto; font:400 15px {t['disp']}; color:{t['warm']}">3 RUN</div>
    </div>""", '16px 18px')}

  <div style="flex:1; display:flex; align-items:center; justify-content:center; position:relative">
    <div style="position:absolute; inset:0;
      background-image:linear-gradient({t['rule']}22 2px,transparent 2px),linear-gradient(90deg,{t['rule']}22 2px,transparent 2px);
      background-size:30px 30px"></div>
    <div style="position:relative; text-align:center">
      {pixel.front(132)}
      <div style="font:400 12px {t['disp']}; color:{t['muted']}; margin-top:12px">ゼンカイ 0.62 km</div>
    </div>
  </div>

  <div style="display:flex; gap:10px">
    <div style="flex:1; border:3px solid {t['rule']}; padding:11px 0; text-align:center;
         font:400 14px {t['disp']}; color:{t['ink']}">コレクション</div>
    <div style="flex:1; border:3px solid {t['rule']}; padding:11px 0; text-align:center;
         font:400 14px {t['disp']}; color:{t['ink']}">バッジ</div>
  </div>
  <div style="background:{t['accent']}; color:{t['bg']}; border:3px solid {t['ink']};
       padding:18px 0; text-align:center; font:400 22px {t['disp']}; letter-spacing:.12em">▶ RUN START</div>
</div>''')

def run_B():
    t = T['B']
    return frame(t, f'''
<div style="flex:1; display:flex; flex-direction:column; padding:20px 18px; gap:12px">
  <div style="text-align:center; font:400 16px {t['disp']}; letter-spacing:.3em; color:{t['accent']}">- RUNNING -</div>
  {panel_B(t, f'<div style="display:flex; justify-content:center">{route_svg(t, 296, 264, 44)}</div>', '12px')}
  <div style="display:flex; align-items:center; gap:8px; font:400 13px {t['disp']}; color:{t['accent']}">
    <span style="width:10px; height:10px; background:{t['accent']}"></span>GPS キロク チュウ
  </div>
  {panel_B(t, f"""
    <div style="font:400 12px {t['disp']}; letter-spacing:.14em; color:{t['muted']}">キョリ</div>
    <div style="font:400 44px {t['disp']}; color:{t['accent']}; line-height:1.1; letter-spacing:.02em">0.62<span style="font-size:17px; color:{t['ink']}"> km</span></div>
    <div style="display:flex; gap:16px; margin-top:12px; border-top:2px solid {t['rule']}; padding-top:12px">
      <div style="flex:1"><div style="font:400 11px {t['disp']}; color:{t['muted']}">ジカン</div>
        <div style="font:400 21px {t['disp']}; color:{t['ink']}; margin-top:3px">01:56</div></div>
      <div style="flex:1"><div style="font:400 11px {t['disp']}; color:{t['muted']}">ペース</div>
        <div style="font:400 21px {t['disp']}; color:{t['ink']}; margin-top:3px">3'07"</div></div>
    </div>""", '16px 18px')}
  <div style="flex:1"></div>
  <div style="display:flex; gap:10px">
    <div style="flex:1; border:3px solid {t['rule']}; padding:15px 0; text-align:center;
         font:400 15px {t['disp']}; color:{t['ink']}">‖ ポーズ</div>
    <div style="flex:1; background:{t['warm']}; color:{t['bg']}; border:3px solid {t['ink']};
         padding:15px 0; text-align:center; font:400 15px {t['disp']}; letter-spacing:.1em">■ FINISH</div>
  </div>
</div>''')

# ================= 案C やわらかミニマル =================
def home_C():
    t = T['C']
    return frame(t, f'''
<div style="flex:1; display:flex; flex-direction:column; padding:30px 22px 24px">
  <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:30px">
    <div style="display:flex; align-items:center; gap:12px">
      {pixel.front(42)}
      <div>
        <div style="font:900 22px {t['disp']}; letter-spacing:.02em; line-height:1.1">SCURRIGO</div>
        <div style="font:400 12px {t['body']}; color:{t['muted']}; margin-top:3px">今日も、とっとこ。</div>
      </div>
    </div>
    <div style="width:36px; height:36px; border-radius:50%; background:{t['panel']};
         display:flex; align-items:center; justify-content:center; color:{t['muted']}; font-size:15px">⚙</div>
  </div>

  <div style="background:{t['panel']}; border-radius:{t['radius']}; padding:26px 24px;
       box-shadow:0 2px 20px -8px rgba(42,36,31,.16)">
    <div style="font:500 12px {t['body']}; letter-spacing:.16em; color:{t['muted']}">累計冒険距離</div>
    <div style="display:flex; align-items:baseline; gap:9px; margin-top:8px">
      <div style="font:900 54px {t['disp']}; line-height:.95; letter-spacing:-.02em">2.10</div>
      <div style="font:700 18px {t['disp']}; color:{t['muted']}">km</div>
      <div style="margin-left:auto; background:#e8f5ee; color:{t['accent']}; border-radius:999px;
           padding:5px 13px; font:700 12px {t['body']}; letter-spacing:.06em">3 RUN</div>
    </div>
  </div>

  <div style="flex:1; display:flex; align-items:center; justify-content:center">
    <div style="text-align:center">
      <div style="width:176px; height:176px; border-radius:50%; background:#eef6f0;
           display:flex; align-items:center; justify-content:center; margin:0 auto">{pixel.front(126)}</div>
      <div style="font:400 12.5px {t['body']}; color:{t['muted']}; margin-top:14px">前回 0.62 km ・ 8月31日</div>
    </div>
  </div>

  <div style="display:flex; gap:10px; margin-bottom:12px">
    <div style="flex:1; background:{t['panel']}; border-radius:16px; padding:13px 0; text-align:center;
         font:700 13.5px {t['body']}; color:{t['ink']}">コレクション</div>
    <div style="flex:1; background:{t['panel']}; border-radius:16px; padding:13px 0; text-align:center;
         font:700 13.5px {t['body']}; color:{t['ink']}">バッジ</div>
  </div>
  <div style="background:{t['accent']}; color:#fff; border-radius:20px; padding:20px 0; text-align:center;
       font:900 19px {t['disp']}; letter-spacing:.1em; box-shadow:0 8px 22px -10px {t['accent']}">RUN START</div>
</div>''')

def run_C():
    t = T['C']
    def tile(label, val, unit='', big=False):
        return (f'<div style="flex:1; background:{t["panel"]}; border-radius:18px; padding:15px 16px">'
                f'<div style="font:500 11px {t["body"]}; letter-spacing:.14em; color:{t["muted"]}">{label}</div>'
                f'<div style="font:900 {"26" if not big else "34"}px {t["disp"]}; margin-top:4px; line-height:1.1">{val}'
                f'<span style="font:700 13px {t["disp"]}; color:{t["muted"]}"> {unit}</span></div></div>')
    pace_tile = tile('平均ペース', PACE, '/km')
    time_tile = tile('時間', '01:56')
    return frame(t, f'''
<div style="flex:1; display:flex; flex-direction:column; padding:26px 22px 24px; gap:16px">
  <div style="text-align:center; font:700 13px {t['body']}; letter-spacing:.28em; color:{t['muted']}">RUNNING</div>
  <div style="background:{t['panel']}; border-radius:26px; padding:16px; display:flex; justify-content:center;
       box-shadow:0 2px 20px -8px rgba(42,36,31,.14)">{route_svg(t, 300, 292, 46)}</div>
  <div style="align-self:center; display:flex; align-items:center; gap:8px; background:#e8f5ee;
       border-radius:999px; padding:7px 16px; font:700 12px {t['body']}; color:{t['accent']}">
    <span style="width:7px; height:7px; border-radius:50%; background:{t['accent']}"></span>GPS記録中</div>
  <div style="background:{t['panel']}; border-radius:22px; padding:20px 22px;
       box-shadow:0 2px 20px -8px rgba(42,36,31,.14)">
    <div style="font:500 11px {t['body']}; letter-spacing:.16em; color:{t['muted']}">距離</div>
    <div style="font:900 52px {t['disp']}; line-height:1; margin-top:4px">0.62<span style="font:700 17px {t['disp']}; color:{t['muted']}"> km</span></div>
  </div>
  <div style="display:flex; gap:10px">{time_tile}{pace_tile}</div>
  <div style="flex:1"></div>
  <div style="display:flex; gap:10px">
    <div style="flex:1; background:{t['panel']}; border-radius:18px; padding:17px 0; text-align:center;
         font:700 14.5px {t['body']}; color:{t['ink']}">一時停止</div>
    <div style="flex:1; background:{t['warm']}; color:#4a3418; border-radius:18px; padding:17px 0;
         text-align:center; font:900 14.5px {t['disp']}; letter-spacing:.08em">FINISH</div>
  </div>
</div>''')

# ================= 説明のアートボード =================
MARU = '"Zen Maru Gothic", "Hiragino Maru Gothic ProN", sans-serif'
KAKU = '"Zen Kaku Gothic New", "Hiragino Sans", sans-serif'

CARDS = [
 ('A', '冒険手帳', '紙とインク',
  '方眼紙にスタンプを押していく手帳。記録が「書き込まれて溜まる」感覚を、影の落ちたカードと点線の罫で作る。コレクションという商品の中核と最も直結する。',
  '手書き風フォントは長文で読みにくく、RUN中の視認性は3案で最も低い。走りながら見る画面には向かない。'),
 ('B', 'ゲーム画面', 'ドット絵と同じ世界',
  'キャラクターと完全に同じ世界に寄せる。太い枠、深緑の地、ミントの数値。日本語のドット絵フォント DotGothic16 を使うので、文字までドット絵になる。',
  '「大人が毎日使うランニングアプリ」からは離れる。カタカナ表記が増え、初心者ランナーというターゲットに刺さるかは賭けになる。'),
 ('C', 'やわらかミニマル', '数値が主役',
  '角丸を大きく取り、余白を増やし、数値をとにかく大きく見せる。Material のグレーを捨てて暖色寄りの中間色に置き換え、ドット絵のハムスターだけが色を持つ。',
  '3案で最も安全だが、最も記憶に残らない。他のかわいい系アプリと並んだとき見分けがつかない危険がある。'),
]

def build_main():
    cards = ''.join(f'''<div style="display:flex; flex-direction:column; gap:12px; background:#ffffff;
  border:1px solid #e6e0d6; border-radius:16px; padding:22px 24px">
  <div style="display:flex; align-items:baseline; gap:10px">
    <span style="font:700 12px {KAKU}; letter-spacing:.18em; color:#1b6b4c">案 {k}</span>
    <span style="font:900 24px {MARU}; color:#2a241d">{n}</span>
    <span style="font:400 12.5px {KAKU}; color:#8a8378; margin-left:auto">{s}</span>
  </div>
  <div style="font:400 13.5px {KAKU}; color:#4a453d; line-height:1.8">{w}</div>
  <div style="font:400 13px {KAKU}; color:#9a5b3c; line-height:1.7; padding-left:12px; border-left:2px solid #e0c9ba">
    トレードオフ：{c}</div>
</div>''' for k, n, s, w, c in CARDS)
    return f'''<div style="width:1240px; min-height:640px; box-sizing:border-box; padding:52px 56px;
  background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:34px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:#1b6b4c">SCURRIGO / UI RENEWAL</div>
    <div style="font:900 38px {MARU}">UIの方向性</div>
    <div style="font:400 14.5px {KAKU}; color:#6b655c; line-height:1.85; max-width:80ch">
      いまのUIは <span style="font-family:'JetBrains Mono',monospace; font-size:13px">ColorScheme.fromSeed</span> による Material 3 の既定のままで、
      灰色のタイルと標準のボタンでできています。ドット絵のハムスターだけが世界観を持ち、
      その周りが追いついていません。<b>3案を、落ち着いた画面（ホーム）と数値が主役の画面（RUN中）の両方で比べてください。</b>
      どちらか片方だけで成立する案を選ぶと、あとで必ず破綻します。
    </div>
  </div>
  <div style="display:grid; grid-template-columns:repeat(3, minmax(0,1fr)); gap:20px">{cards}</div>
  <div style="margin-top:32px; padding:18px 22px; background:#fff; border:1px solid #e6e0d6; border-radius:14px;
       font:400 13px {KAKU}; color:#6b655c; line-height:1.8">
    1案を選んでください。選んだ方向でコレクション・サマリー・バッジ・設定まで作り込み、そのうえで実装に入ります。
    実装は既存の <span style="font-family:'JetBrains Mono',monospace; font-size:12px">buildScurrigoTheme()</span> を差し替える形で、
    画面のロジックには触れません。
  </div>
</div>'''

write('Main.dc.html', build_main())
for key, hf, rf in [('A', home_A, run_A), ('B', home_B, run_B), ('C', home_C, run_C)]:
    write(f'Dir{key}Home.dc.html', hf())
    write(f'Dir{key}Run.dc.html', rf())

canvas = {
  "artboards": [
    {"file": "Main.dc.html", "x": 0, "y": 0, "w": 1240, "h": 640, "title": "UIの方向性"},
    {"file": "DirAHome.dc.html", "x": 0,    "y": 800, "w": W, "h": H, "title": "A 冒険手帳 ／ ホーム"},
    {"file": "DirARun.dc.html",  "x": 470,  "y": 800, "w": W, "h": H, "title": "A 冒険手帳 ／ RUN中"},
    {"file": "DirBHome.dc.html", "x": 1040, "y": 800, "w": W, "h": H, "title": "B ゲーム画面 ／ ホーム"},
    {"file": "DirBRun.dc.html",  "x": 1510, "y": 800, "w": W, "h": H, "title": "B ゲーム画面 ／ RUN中"},
    {"file": "DirCHome.dc.html", "x": 2080, "y": 800, "w": W, "h": H, "title": "C やわらかミニマル ／ ホーム"},
    {"file": "DirCRun.dc.html",  "x": 2550, "y": 800, "w": W, "h": H, "title": "C やわらかミニマル ／ RUN中"}
  ],
  "annotations": [
    {"id": "pick", "x": 0, "y": -150, "w": 520,
     "text": "1案を選んでください。\n選んだ方向で残りの画面まで作り込み、そのあと実装に入ります。"}
  ],
  "launch": {"view": "canvas"}
}
io.open('canvas.json', 'w', encoding='utf-8').write(json.dumps(canvas, ensure_ascii=False, indent=2))
print('wrote canvas.json')
