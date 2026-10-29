# -*- coding: utf-8 -*-
"""ひまわり畑と草原をモチーフにしたUI。C案の骨格（大きな角丸・余白・数値主役）を土台にする。"""
import io, json, sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import pixel
import props

W, H = 390, 844
PACE = "3'07\""

# ---- トークン ----
SKY   = '#fdf8ea'   # 空と紙。暖色寄りの生成り
GRASS = '#cbe8b4'   # 手前の草地
GRASS2= '#a9d68c'   # 奥の草地
PANEL = '#fffdf5'
INK   = '#2f2a1c'
MUTED = '#8b8168'
RULE  = '#ece2cc'
SUN   = '#f0b429'   # ひまわり。主要な操作だけに使う
SUND  = '#c98f12'
LEAF  = '#3f8a5c'   # 補助の緑
LEAFL = '#e4f2e6'

MARU = '"Zen Maru Gothic", "Hiragino Maru Gothic ProN", sans-serif'
KAKU = '"Zen Kaku Gothic New", "Hiragino Sans", sans-serif'

HEAD = '''<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Zen+Maru+Gothic:wght@500;700;900&family=Zen+Kaku+Gothic+New:wght@400;500;700&family=JetBrains+Mono:wght@400;700&display=swap">
  <style>
    body { margin: 0; }
    a { color: #3f8a5c; } a:hover { color: #2c6742; }
  </style>
</helmet>
'''
TAIL = '</x-dc>\n</body>\n</html>\n'

def write(name, body):
    io.open(name, 'w', encoding='utf-8').write(HEAD + body + TAIL)
    print('wrote', name)

def screen(inner):
    return (f'<div style="width:{W}px; height:{H}px; box-sizing:border-box; background:{SKY}; color:{INK}; '
            f'font-family:{KAKU}; overflow:hidden; display:flex; flex-direction:column; position:relative">{inner}</div>')

def card(inner, pad='20px 22px', radius='22px', extra=''):
    return (f'<div style="background:{PANEL}; border-radius:{radius}; padding:{pad}; '
            f'box-shadow:0 2px 16px -8px rgba(47,42,28,.22); {extra}">{inner}</div>')

def grass_band(height=118, flowers=((26, 0), (300, 1)), tufts=(96, 178, 246, 344)):
    """画面下部の草地。ひまわりと草をドット絵で散らす。"""
    fl = ''.join(f'<div style="position:absolute; left:{x}px; bottom:{18 if k==0 else 26}px">'
                 f'{props.sunflower(56 if k==0 else 44)}</div>' for x, k in flowers)
    tf = ''.join(f'<div style="position:absolute; left:{x}px; bottom:6px; opacity:.9">{props.grass(34)}</div>'
                 for x in tufts)
    return f'''<div style="position:absolute; left:0; right:0; bottom:0; height:{height}px; pointer-events:none">
  <div style="position:absolute; inset:0; background:{GRASS2}; border-radius:60% 40% 0 0 / 26px 26px 0 0"></div>
  <div style="position:absolute; left:0; right:0; bottom:0; height:{height-16}px; background:{GRASS};
       border-radius:44% 56% 0 0 / 20px 20px 0 0"></div>
  {tf}{fl}
</div>'''

def gps_pill(text='GPS記録中'):
    return (f'<div style="align-self:center; display:flex; align-items:center; gap:8px; background:{LEAFL}; '
            f'border-radius:999px; padding:7px 16px; font:700 12px {KAKU}; color:{LEAF}">'
            f'<span style="width:7px; height:7px; border-radius:50%; background:{LEAF}"></span>{text}</div>')

# ================= ホーム =================
def home():
    return screen(f'''
<div style="flex:1; display:flex; flex-direction:column; padding:30px 22px 0; position:relative; z-index:1">
  <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:22px">
    <div style="display:flex; align-items:center; gap:11px">
      {pixel.front(40)}
      <div>
        <div style="font:900 21px {MARU}; letter-spacing:.02em; line-height:1.1">SCURRIGO</div>
        <div style="font:400 11.5px {KAKU}; color:{MUTED}; margin-top:2px">今日も、とっとこ。</div>
      </div>
    </div>
    <div style="width:34px; height:34px; border-radius:50%; background:{PANEL};
         display:flex; align-items:center; justify-content:center; color:{MUTED}; font-size:14px">⚙</div>
  </div>

  {card(f"""
    <div style="font:500 11.5px {KAKU}; letter-spacing:.16em; color:{MUTED}">累計冒険距離</div>
    <div style="display:flex; align-items:baseline; gap:9px; margin-top:7px">
      <div style="font:900 50px {MARU}; line-height:.95; letter-spacing:-.02em">2.10</div>
      <div style="font:700 17px {MARU}; color:{MUTED}">km</div>
      <div style="margin-left:auto; background:{LEAFL}; color:{LEAF}; border-radius:999px;
           padding:5px 13px; font:700 12px {KAKU}">3 RUN</div>
    </div>""", '22px 22px')}

  <div style="margin-top:12px">{card(f"""
    <div style="display:flex; align-items:center; gap:12px">
      <div style="flex:none">{props.seed(30)}</div>
      <div style="flex:1">
        <div style="font:500 11px {KAKU}; letter-spacing:.14em; color:{MUTED}">つぎの冒険</div>
        <div style="font:700 14.5px {KAKU}; margin-top:3px">「近所のお散歩」まで あと <span style="color:{SUND}">0.38 km</span></div>
      </div>
    </div>
    <div style="height:8px; border-radius:999px; background:{RULE}; margin-top:13px; overflow:hidden">
      <div style="width:62%; height:100%; background:{SUN}; border-radius:999px"></div>
    </div>""", '16px 18px', '18px')}</div>

  <div style="flex:1; display:flex; align-items:flex-end; justify-content:center; padding-bottom:6px">
    <div style="text-align:center; position:relative; z-index:2">
      {pixel.front(112)}
      <div style="font:400 12px {KAKU}; color:{MUTED}; margin-top:8px">前回 0.62 km ・ 8月31日</div>
    </div>
  </div>
</div>

{grass_band(150, flowers=((16, 0), (312, 1)), tufts=(88, 168, 240, 350))}

<div style="position:relative; z-index:3; padding:0 22px 24px; display:flex; flex-direction:column; gap:11px">
  <div style="display:flex; gap:10px">
    <div style="flex:1; background:{PANEL}; border-radius:16px; padding:12px 0; text-align:center;
         font:700 13px {KAKU}; box-shadow:0 2px 10px -6px rgba(47,42,28,.3)">コレクション</div>
    <div style="flex:1; background:{PANEL}; border-radius:16px; padding:12px 0; text-align:center;
         font:700 13px {KAKU}; box-shadow:0 2px 10px -6px rgba(47,42,28,.3)">バッジ</div>
  </div>
  <div style="background:{SUN}; color:#43310a; border-radius:20px; padding:19px 0; text-align:center;
       font:900 19px {MARU}; letter-spacing:.1em; box-shadow:0 5px 0 {SUND}">RUN START</div>
</div>''')

# ================= RUN中 =================
def run():
    field = f'''<div style="position:relative; height:300px; border-radius:24px; overflow:hidden; background:{GRASS}">
  <div style="position:absolute; inset:0; background-image:
      linear-gradient(rgba(255,255,255,.5) 1px, transparent 1px),
      linear-gradient(90deg, rgba(255,255,255,.5) 1px, transparent 1px);
      background-size:34px 34px"></div>
  <div style="position:absolute; left:12px; bottom:8px">{props.grass(30)}</div>
  <div style="position:absolute; right:16px; top:12px">{props.sunflower(34)}</div>
  <svg viewBox="0 0 330 300" width="330" height="300" style="display:block; position:absolute; inset:0">
    <path d="M 52 258 V 62 H 268 V 214" fill="none" stroke="#ffffff" stroke-opacity=".75" stroke-width="11"
          stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 52 258 V 62 H 268 V 158" fill="none" stroke="{LEAF}" stroke-width="11"
          stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="52" cy="258" r="7.5" fill="{LEAF}" stroke="#ffffff" stroke-width="4"/>
  </svg>
  <div style="position:absolute; left:246px; top:136px">{pixel.run(46)}</div>
</div>'''
    def tile(label, val, unit=''):
        return (f'<div style="flex:1; background:{PANEL}; border-radius:18px; padding:14px 16px; '
                f'box-shadow:0 2px 14px -8px rgba(47,42,28,.2)">'
                f'<div style="font:500 10.5px {KAKU}; letter-spacing:.14em; color:{MUTED}">{label}</div>'
                f'<div style="font:900 25px {MARU}; margin-top:3px; line-height:1.1">{val}'
                f'<span style="font:700 12px {MARU}; color:{MUTED}"> {unit}</span></div></div>')
    return screen(f'''
<div style="flex:1; display:flex; flex-direction:column; padding:24px 22px 22px; gap:14px">
  <div style="text-align:center; font:700 12.5px {KAKU}; letter-spacing:.28em; color:{MUTED}">RUNNING</div>
  {field}
  {gps_pill()}
  {card(f"""
    <div style="font:500 11px {KAKU}; letter-spacing:.16em; color:{MUTED}">距離</div>
    <div style="font:900 50px {MARU}; line-height:1; margin-top:3px">0.62<span style="font:700 16px {MARU}; color:{MUTED}"> km</span></div>""",
    '18px 22px')}
  <div style="display:flex; gap:10px">{tile('時間','01:56')}{tile('平均ペース',PACE,'/km')}</div>
  <div style="flex:1"></div>
  <div style="display:flex; gap:10px">
    <div style="flex:1; background:{PANEL}; border-radius:18px; padding:16px 0; text-align:center;
         font:700 14px {KAKU}; box-shadow:0 2px 10px -6px rgba(47,42,28,.3)">一時停止</div>
    <div style="flex:1; background:{SUN}; color:#43310a; border-radius:18px; padding:16px 0; text-align:center;
         font:900 14px {MARU}; letter-spacing:.08em; box-shadow:0 4px 0 {SUND}">FINISH</div>
  </div>
</div>''')

# ================= サマリー =================
def summary():
    chips = ''.join(
        f'<div style="display:flex; align-items:center; gap:6px; padding:9px 14px; border-radius:999px; '
        f'background:{SUN if sel else PANEL}; color:{"#43310a" if sel else MUTED}; '
        f'font:700 12.5px {KAKU}; box-shadow:0 2px 10px -6px rgba(47,42,28,.3)">'
        f'<span style="font-size:14px">{ic}</span>{lb}</div>'
        for ic, lb, sel in [('☀️','晴れ',True),('🌤','くもり',False),('☔','雨',False),('❄️','雪',False)])
    badges = ''.join(
        f'<div style="display:flex; align-items:center; gap:9px; padding:11px 16px; border-radius:14px; '
        f'background:{LEAFL}"><span style="font-size:17px">{ic}</span>'
        f'<span style="font:700 12.5px {KAKU}; color:{LEAF}; letter-spacing:.05em">{lb}</span></div>'
        for ic, lb in [('⭐','FIRST 5K'),('👑','LONGEST ADVENTURE')])
    rows = ''.join(
        f'<div style="display:flex; align-items:baseline; justify-content:space-between; '
        f'padding:13px 0; border-bottom:1px solid {RULE}">'
        f'<span style="font:500 12.5px {KAKU}; color:{MUTED}">{k}</span>'
        f'<span style="font:900 26px {MARU}">{v}</span></div>'
        for k, v in [('距離','5.23 km'),('時間','31:42'),('平均ペース',"6'04\"")])
    return screen(f'''
<div style="flex:1; display:flex; flex-direction:column; padding:24px 22px 0; gap:14px; position:relative; z-index:1">
  <div style="text-align:center; font:700 12.5px {KAKU}; letter-spacing:.28em; color:{MUTED}">RUN SUMMARY</div>

  <div style="background:linear-gradient(180deg, {SUN} 0%, #f7c752 100%); border-radius:24px;
       padding:20px 22px; display:flex; align-items:center; gap:14px; box-shadow:0 5px 0 {SUND}">
    <div style="flex:none">{props.sunflower(58)}</div>
    <div>
      <div style="font:900 25px {MARU}; color:#43310a; line-height:1.25">ひまわりの種を<br>探しに行く</div>
      <div style="font:500 12px {KAKU}; color:#6b5216; margin-top:5px">5.23 km の冒険を保存しました</div>
    </div>
  </div>

  {card(rows.replace('border-bottom:1px solid ' + RULE, 'border-bottom:1px solid ' + RULE, 2), '4px 22px 8px')}

  <div>
    <div style="font:700 13px {MARU}; margin-bottom:9px">今日の天気</div>
    <div style="display:flex; gap:8px; flex-wrap:wrap">{chips}</div>
  </div>
  <div>
    <div style="font:700 13px {MARU}; margin-bottom:9px">獲得バッジ</div>
    <div style="display:flex; gap:8px; flex-wrap:wrap">{badges}</div>
  </div>
</div>

{grass_band(126, flowers=((22, 1), (318, 1)), tufts=(102, 190, 268))}

<div style="position:relative; z-index:3; padding:0 22px 24px; display:flex; flex-direction:column; gap:10px">
  <div style="background:{PANEL}; border-radius:18px; padding:15px 0; text-align:center;
       font:700 14px {KAKU}; box-shadow:0 2px 10px -6px rgba(47,42,28,.3)">↺ もう一度見る</div>
  <div style="background:{LEAF}; color:#ffffff; border-radius:18px; padding:16px 0; text-align:center;
       font:900 14.5px {MARU}; letter-spacing:.08em; box-shadow:0 4px 0 #2c6742">コレクションへ</div>
</div>''')

# ================= コレクション =================
def collection():
    cards = []
    for date, dist, dur, d, bs in [
        ('8/31','5.23 km','31:42','M 30 150 V 44 H 150 V 118', ['⭐']),
        ('8/29','3.10 km','19:04','M 40 132 H 132 V 40 H 158', []),
        ('8/27','7.41 km','46:20','M 26 46 V 140 H 130 V 52 H 160 V 140', ['👑']),
        ('8/24','2.05 km','13:38','M 40 128 Q 100 30 160 116', []),
    ]:
        chips = ''.join(f'<span style="width:24px; height:24px; border-radius:8px; background:{LEAFL}; '
                        f'display:inline-flex; align-items:center; justify-content:center; font-size:12px">{b}</span>'
                        for b in bs)
        badge_row = (f'<div style="display:flex; gap:5px; margin-top:6px">{chips}</div>' if bs else
                     f'<div style="font:400 10.5px {KAKU}; color:{MUTED}; margin-top:8px">獲得バッジなし</div>')
        cards.append(f'''<div style="background:{PANEL}; border-radius:18px; overflow:hidden;
     box-shadow:0 2px 14px -8px rgba(47,42,28,.25)">
  <div style="position:relative; height:112px; background:{GRASS}">
    <div style="position:absolute; inset:0; background-image:
        linear-gradient(rgba(255,255,255,.5) 1px,transparent 1px),
        linear-gradient(90deg,rgba(255,255,255,.5) 1px,transparent 1px); background-size:22px 22px"></div>
    <svg viewBox="0 0 172 168" width="100%" height="100%" preserveAspectRatio="xMidYMid meet"
         style="display:block; position:absolute; inset:0">
      <path d="{d}" fill="none" stroke="{LEAF}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>
    <div style="position:absolute; right:6px; bottom:4px">{pixel.run(34)}</div>
  </div>
  <div style="padding:11px 13px 13px">
    <div style="font:400 11px {KAKU}; color:{MUTED}">{date}</div>
    <div style="font:900 22px {MARU}; margin-top:1px">{dist}</div>
    <div style="font:400 11.5px {KAKU}; color:{MUTED}">{dur}</div>{badge_row}
  </div>
</div>''')
    return screen(f'''
<div style="flex:1; display:flex; flex-direction:column; padding:24px 20px 0; gap:14px; overflow:hidden">
  <div style="display:flex; align-items:center; gap:10px">
    <div style="font:700 15px {KAKU}; color:{MUTED}">‹</div>
    <div style="flex:1; text-align:center; font:900 17px {MARU}; letter-spacing:.04em">RUN COLLECTION</div>
    <div style="font-size:15px; color:{MUTED}">🏅</div>
  </div>

  <div style="position:relative; border-radius:22px; overflow:hidden; background:{GRASS};
       padding:18px 20px; display:flex; align-items:center; gap:14px">
    <div style="position:absolute; right:10px; top:8px; opacity:.85">{props.sunflower(40)}</div>
    <div style="position:absolute; right:64px; bottom:6px; opacity:.75">{props.grass(26)}</div>
    {pixel.front(48)}
    <div>
      <div style="font:500 11px {KAKU}; color:#4a6b3d">累計冒険距離</div>
      <div style="font:900 30px {MARU}; color:#2c4a22; line-height:1.15">24.8 km</div>
    </div>
  </div>

  <div style="display:grid; grid-template-columns:repeat(2, minmax(0,1fr)); gap:12px">{''.join(cards)}</div>
</div>''')

# ================= バッジ =================
def badges():
    items = [('⭐','FIRST 5K','初めて5kmを達成する',True),
             ('👑','LONGEST ADVENTURE','自己最長距離を更新する',True),
             ('🌅','EARLY BIRD','04:00〜07:00 にRUNを開始する',False),
             ('☔','RAINY RUN','雨の日として記録する',False),
             ('🐹','10th ADVENTURE','通算10回目のRUNを完了する',False)]
    rows = ''.join(f'''<div style="display:flex; align-items:center; gap:14px; background:{PANEL if got else 'transparent'};
     border:{'none' if got else f'1.5px dashed {RULE}'}; border-radius:18px; padding:14px 16px;
     box-shadow:{'0 2px 14px -8px rgba(47,42,28,.25)' if got else 'none'}">
  <div style="width:46px; height:46px; border-radius:14px; flex:none; display:flex; align-items:center;
       justify-content:center; background:{SUN if got else RULE}; font-size:20px">{ic if got else ''}</div>
  <div style="flex:1">
    <div style="font:900 14.5px {MARU}; color:{INK if got else MUTED}; letter-spacing:.03em">{name}</div>
    <div style="font:400 11.5px {KAKU}; color:{MUTED}; margin-top:2px">{cond}</div>
  </div>
  {f'<div style="font:700 10.5px {KAKU}; color:{SUND}">獲得</div>' if got else ''}
</div>''' for ic, name, cond, got in items)
    return screen(f'''
<div style="flex:1; display:flex; flex-direction:column; padding:24px 20px 0; gap:14px; position:relative; z-index:1">
  <div style="display:flex; align-items:center; gap:10px">
    <div style="font:700 15px {KAKU}; color:{MUTED}">‹</div>
    <div style="flex:1; text-align:center; font:900 17px {MARU}; letter-spacing:.04em">バッジ</div>
    <div style="width:15px"></div>
  </div>
  <div style="font:400 12px {KAKU}; color:{MUTED}; text-align:center; margin-top:-4px">5つのうち 2つ 獲得</div>
  <div style="display:flex; flex-direction:column; gap:10px; margin-top:4px">{rows}</div>
</div>
{grass_band(104, flowers=((24, 1), (306, 0)), tufts=(110, 200, 272))}''')

# ================= 説明とトークン =================
def sw(hexv, name, note, dark=False):
    return (f'<div style="display:flex; flex-direction:column; gap:7px">'
            f'<div style="height:72px; border-radius:14px; background:{hexv}; border:1px solid rgba(0,0,0,.07); '
            f'display:flex; align-items:flex-end; padding:9px; box-sizing:border-box">'
            f'<span style="font:700 11px {KAKU}; color:{"#fff" if dark else "#2f2a1c"}; opacity:.85">{hexv}</span></div>'
            f'<div style="font:700 12.5px {KAKU}">{name}</div>'
            f'<div style="font:400 11px {KAKU}; color:#8a8378; line-height:1.6">{note}</div></div>')

def main():
    toks = [(SKY,'sky','画面の地。白ではなく生成りにして紙の温度を出す'),
            (GRASS,'grass','手前の草地。画面下部の帯と、ルートの地に使う'),
            (GRASS2,'grass2','奥の草地。手前との2層で奥行きを作る'),
            (PANEL,'panel','カード。sky よりわずかに明るい'),
            (SUN,'sun','ひまわり。RUN START と FINISH だけに使う'),
            (LEAF,'leaf','補助の緑。ルート線・GPS状態・バッジ',True),
            (INK,'ink','本文。黒ではなく暖色寄りの濃茶',True),
            (MUTED,'muted','補助文字',True)]
    return f'''<div style="width:1240px; min-height:900px; box-sizing:border-box; padding:52px 56px;
  background:#faf7f2; font-family:{KAKU}; color:#2a241d">
  <div style="display:flex; flex-direction:column; gap:10px; margin-bottom:34px">
    <div style="font:700 12px {KAKU}; letter-spacing:.22em; color:{LEAF}">SCURRIGO / UI RENEWAL</div>
    <div style="font:900 38px {MARU}">ひまわり畑と草原</div>
    <div style="font:400 14.5px {KAKU}; color:#6b655c; line-height:1.85; max-width:80ch">
      C案の骨格（大きな角丸・広い余白・数値が主役）を土台に、ゲーム画面としての世界を載せています。
      装飾のひまわりと草は、ハムスターと<b>同じ1ピクセル＝1マスの文法</b>で描いてあるので、
      素材を貼ったようには見えません。<b>ひまわりの黄色は RUN START と FINISH にしか使わず</b>、
      画面の中で押すべき場所が常に1つだけになります。
    </div>
  </div>

  <div style="display:flex; gap:36px; align-items:flex-start; margin-bottom:38px">
    <div style="flex:1">
      <div style="font:700 13px {KAKU}; letter-spacing:.12em; color:#8a8378; margin-bottom:14px">配色</div>
      <div style="display:grid; grid-template-columns:repeat(4, minmax(0,1fr)); gap:16px">
        {''.join(sw(*t) for t in toks)}</div>
    </div>
    <div style="width:300px">
      <div style="font:700 13px {KAKU}; letter-spacing:.12em; color:#8a8378; margin-bottom:14px">ドット絵の小物</div>
      <div style="display:flex; gap:18px; align-items:flex-end; background:{GRASS}; border-radius:16px; padding:18px 20px">
        {props.sunflower(64)}{props.grass(48)}{props.seed(38)}{pixel.front(56)}
      </div>
      <div style="font:400 11.5px {KAKU}; color:#8a8378; line-height:1.7; margin-top:12px">
        ひまわり・草・種は <span style="font-family:'JetBrains Mono',monospace; font-size:11px">design/ui/props.py</span> で生成。
        ハムスターと同じ生成器なので、線の太さと色数が揃う。
      </div>
    </div>
  </div>

  <div style="display:grid; grid-template-columns:repeat(2, minmax(0,1fr)); gap:20px">
    <div style="background:#fff; border:1px solid #e6e0d6; border-radius:16px; padding:22px 24px">
      <div style="font:900 17px {MARU}; margin-bottom:10px">思想と噛み合っている点</div>
      <div style="font:400 13.5px {KAKU}; color:#4a453d; line-height:1.85">
        「速くなくていい」を掲げるアプリで、数値だけが光ると意味が反転します。
        この案では<b>数値は大きいが色を持たず</b>、色を持つのはひまわり（次の行動）と
        ハムスター（主役）だけ。画面構成そのものが「主役はタイムではない」と言っています。
      </div>
    </div>
    <div style="background:#fff; border:1px solid #e6e0d6; border-radius:16px; padding:22px 24px">
      <div style="font:900 17px {MARU}; margin-bottom:10px; color:#9a5b3c">確認してほしいこと</div>
      <div style="font:400 13.5px {KAKU}; color:#4a453d; line-height:1.85">
        ホームの<b>「つぎの冒険」カードは新しい機能です。</b>FR-10 の距離ラベルを
        「あと 0.38 km で近所のお散歩」という目標に変えています。見た目だけの変更ではないので、
        入れるかどうか判断してください。不要なら外して実装できます。
      </div>
    </div>
  </div>
</div>'''

write('Main.dc.html', main())
write('Home.dc.html', home())
write('Run.dc.html', run())
write('Summary.dc.html', summary())
write('Collection.dc.html', collection())
write('Badges.dc.html', badges())

Y = 900
canvas = {
  "pages": [{"id": "page-1", "name": "ひまわり畑と草原"}, {"id": "page-2", "name": "検討した3方向"}],
  "artboards": [
    {"file": "Main.dc.html", "x": 0, "y": 0, "w": 1240, "h": 900, "page": "page-1", "title": "ひまわり畑と草原"},
    {"file": "Home.dc.html",       "x": 0,    "y": Y+160, "w": W, "h": H, "page": "page-1", "title": "ホーム"},
    {"file": "Run.dc.html",        "x": 470,  "y": Y+160, "w": W, "h": H, "page": "page-1", "title": "RUN中"},
    {"file": "Summary.dc.html",    "x": 940,  "y": Y+160, "w": W, "h": H, "page": "page-1", "title": "サマリー"},
    {"file": "Collection.dc.html", "x": 1410, "y": Y+160, "w": W, "h": H, "page": "page-1", "title": "コレクション"},
    {"file": "Badges.dc.html",     "x": 1880, "y": Y+160, "w": W, "h": H, "page": "page-1", "title": "バッジ"},
    {"file": "DirAHome.dc.html", "x": 0,    "y": 0, "w": W, "h": H, "page": "page-2", "title": "A 冒険手帳 ／ ホーム"},
    {"file": "DirARun.dc.html",  "x": 470,  "y": 0, "w": W, "h": H, "page": "page-2", "title": "A 冒険手帳 ／ RUN中"},
    {"file": "DirBHome.dc.html", "x": 1040, "y": 0, "w": W, "h": H, "page": "page-2", "title": "B ゲーム画面 ／ ホーム"},
    {"file": "DirBRun.dc.html",  "x": 1510, "y": 0, "w": W, "h": H, "page": "page-2", "title": "B ゲーム画面 ／ RUN中"},
    {"file": "DirCHome.dc.html", "x": 2080, "y": 0, "w": W, "h": H, "page": "page-2", "title": "C やわらかミニマル ／ ホーム"},
    {"file": "DirCRun.dc.html",  "x": 2550, "y": 0, "w": W, "h": H, "page": "page-2", "title": "C やわらかミニマル ／ RUN中"}
  ],
  "annotations": [
    {"id": "note-final", "x": 0, "y": -150, "w": 560, "page": "page-1",
     "text": "C案の骨格に、ひまわりと草原の世界を載せた案。\n装飾はハムスターと同じドット絵の生成器で描いている。"},
    {"id": "note-dirs", "x": 0, "y": -150, "w": 520, "page": "page-2",
     "text": "最初に比較した3方向。記録として残してある。"}
  ],
  "launch": {"view": "canvas", "page": "page-1"}
}
io.open('canvas.json', 'w', encoding='utf-8').write(json.dumps(canvas, ensure_ascii=False, indent=2))
print('wrote canvas.json')
