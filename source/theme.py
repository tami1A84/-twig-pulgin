"""@twig の Omarchy テーマを書き出す：theme/twig と theme/twig-dark の、色のファイルと壁紙。

色は tami1A84/-twig の assets/tokens.css から。端末の色は、粘土のアイコンの色を読める濃さにしたもの。
見本の画像（preview.png）は画面を撮ったもので、ここでは作らない。
"""
from PIL import Image, ImageDraw, ImageFont

from paths import ROOT, cjk_font, round_font
from plain import bi, plain

THEMES = {
    'twig': dict(
        mode='light', accent='#111418', selection='#DEDEE4', muted='#6A7078',
        background='#FFFFFF', dark_background='#F5F5F7', darker_background='#EAEAEE', lighter_background='#ECECF0',
        foreground='#111418', dark_foreground='#575E66', light_foreground='#111418', bright_foreground='#000000',
        red='#B0503B', orange='#A9582A', yellow='#93601F', green='#4C7A3D', cyan='#3A7779', blue='#3F658E',
        magenta='#A14F5E', brown='#7D5A45',
        bright_red='#9A4230', bright_yellow='#7F5218', bright_green='#3F6832', bright_cyan='#2F6668',
        bright_blue='#31547A', bright_magenta='#8A404F',
        active='rgba(1114188c)', inactive='rgba(1114181f)',
        icon=dict(main='#3F658E', main_end='#7DB4CC', mark='#D2924F', paper='#F4EFE4', body='#E9E2D3', edge='#A9A193',
                  ink='#6B655B', shadow='#8D877B', contrast='#1F2A3A', red='#C4705A', orange='#D9743A'),
        marks=['#5E9EA0', '#D2924F', '#3F658E', '#7DB4CC', '#C4705A'], tag='#575E66', sep='#111418', sep_a=0.14),
    'twig-dark': dict(
        mode='dark', accent='#F5F5F7', selection='#2F2F35', muted='#8E8E96',
        background='#000000', dark_background='#111113', darker_background='#0A0A0B', lighter_background='#1C1C1F',
        foreground='#F5F5F7', dark_foreground='#A1A1AA', light_foreground='#F5F5F7', bright_foreground='#FFFFFF',
        red='#E09079', orange='#E89A66', yellow='#E8AE6E', green='#9BC284', cyan='#7FC0C1', blue='#8DB0DB',
        magenta='#DD9AA6', brown='#C2A08A',
        bright_red='#EBA893', bright_yellow='#F0C08A', bright_green='#B3D39F', bright_cyan='#9FD0E4',
        bright_blue='#A9C5E8', bright_magenta='#E9B3BC',
        active='rgba(f5f5f78c)', inactive='rgba(f5f5f724)',
        icon=dict(main='#5B86B5', main_end='#9FD0E4', mark='#E8AE6E', paper='#F4EFE4', body='#26282C', edge='#6D6A64',
                  ink='#6B655B', shadow='#15171A', contrast='#15171A', red='#E09079', orange='#E88A50'),
        marks=['#7FC0C1', '#E8AE6E', '#8DB0DB', '#9FD0E4', '#E09079'], tag='#A1A1AA', sep='#F5F5F7', sep_a=0.18),
}


def colors(p):
    def rows(*names):
        return ''.join(f'{n} = "{p[n]}"\n' for n in names)
    icon = ''.join(f'icon_{a} = "{b}"\n' for a, b in p['icon'].items())
    return f'''# @twig {"（明るい版）" if p["mode"] == "light" else "（暗い版）"}
# 白と黒で静かに。色を持つのは、粘土のアイコンとワードマークだけ。
mode = "{p["mode"]}"

# 操作の色は、文字と同じ
{rows("accent", "selection", "muted")}
# 地
{rows("background", "dark_background", "darker_background", "lighter_background")}
# 文字
{rows("foreground", "dark_foreground", "light_foreground", "bright_foreground")}
# 端末の中で意味を分ける色。粘土の色を、地の上で読める濃さ（4.5:1以上）にしたもの
{rows("red", "orange", "yellow", "green", "cyan", "blue", "magenta", "brown")}
{rows("bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue", "bright_magenta")}
# 窓の縁は細い1本
hyprland_active_border = "{p["active"]}"
hyprland_inactive_border = "{p["inactive"]}"

# ランチャーのアイコンは粘土の色
{icon}'''


def shell(p):
    f, b, m, s, a = p['foreground'], p['background'], p['muted'], p['sep'], p['sep_a']

    def card(extra=''):
        return f'''background       = "{b}"
background-alpha = 1.0
text             = "{f}"
border           = "{s}"
border-alpha     = {a}
border-width     = 1
{extra}'''
    menu = f'''background                = "{b}"
background-alpha          = 1.0
text                      = "{f}"
border                    = "{s}"
border-alpha              = {a}
border-width              = 1
scrim                     = "{b}"
scrim-alpha               = 0.6
selected-background       = "{f}"
selected-background-alpha = 0.08
selected-text             = "{f}"
selected-border           = "{f}"
selected-border-width     = 0
selected-border-alpha     = 0
'''
    return {
        'bar': f'''background       = "{b}"
background-alpha = 1.0
text             = "{f}"
active           = "{p["red"]}"
scale-with-font  = true
size-horizontal  = 26
size-vertical    = 28
''',
        'controls': f'''# 面の濃淡だけで状態を伝える。線は足さない
normal-color        = "{f}"
normal-fill-alpha   = 0.05
normal-border       = "{f}"
normal-border-width = 0
normal-border-alpha = 0

hover-cursor-color        = "{f}"
hover-cursor-fill-alpha   = 0.10
hover-cursor-border       = "{f}"
hover-cursor-border-width = 0
hover-cursor-border-alpha = 0

# キーボードで選んでいる場所は、輪で分かるようにする
focus-color        = "{f}"
focus-fill-alpha   = 0.10
focus-border       = "{f}"
focus-border-width = 2
focus-border-alpha = 1.0

selected-color        = "{f}"
selected-fill-alpha   = 0.16
selected-border       = "{f}"
selected-border-width = 0
selected-border-alpha = 1.0

pressed-fill-alpha   = 0.22
selection-fill-alpha = 0.25
''',
        'popups': card(),
        'tooltip': card(),
        'notifications': card(f'countdown        = "{m}"\n'),
        'menu': menu,
        'launcher': menu,
        'polkit': card(f'''text-error       = "{p["red"]}"
border-error     = "{p["red"]}"
scrim            = "{b}"
scrim-alpha      = 0.6
accent           = "{f}"
'''),
        'lock': f'''background       = "{b}"
background-alpha = 0.92
text             = "{f}"
placeholder      = "{m}"
text-error       = "{p["red"]}"
border           = "{s}"
border-active    = "{s}"
border-error     = "{p["red"]}"
border-alpha     = {a}
border-width     = 1
border-active-width = 1
border-error-width = 2
selection        = "{f}"
selection-alpha  = 0.2
''',
        'image-picker': f'''text                    = "{f}"
selected-border         = "{f}"
selected-border-alpha   = 1.0
unselected-border       = "{f}"
unselected-border-alpha = 0.14
''',
    }


def hyprland(p):
    def rgb(name):
        return f'rgb({p[name][1:]})'
    return f'''-- @twig: 細い縁と、やわらかい角。影とぼかしは使わない（古いノートでも軽いまま）。
-- 自分の好みは ~/.config/hypr/looknfeel.lua に書けば、そちらが勝つ。
hl.config({{
  general = {{
    border_size = 1,
    col = {{ active_border = "{p["active"]}", inactive_border = "{p["inactive"]}" }},
  }},
  decoration = {{
    rounding = 12,
    shadow = {{ enabled = false }},
    blur = {{ enabled = false }},
  }},
  group = {{
    col = {{ border_active = "{p["active"]}", border_inactive = "{p["inactive"]}" }},
    groupbar = {{
      text_color = "{rgb("foreground")}",
      text_color_inactive = "{rgb("muted")}",
      gradient_rounding = 8,
      col = {{ active = "{rgb("selection")}", inactive = "{rgb("dark_background")}" }},
    }},
  }},
  misc = {{ background_color = "{rgb("background")}" }},
}})
'''


W, H = 3840, 2160   # この大きさで描いて、2560x1440 に縮めて書き出す
OUT = (2560, 1440)


def center_text(d, cx, y, parts, font, track=0):
    x = cx - (sum(d.textlength(t, font=font) + track for t, _ in parts) - track) / 2
    for t, c in parts:
        d.text((x, y), t, font=font, fill=c, anchor='ls')
        x += d.textlength(t, font=font) + track


def walls(p):
    # 1 ワードマークとタグライン
    a = Image.new('RGB', (W, H), p['background'])
    d = ImageDraw.Draw(a)
    center_text(d, W / 2, H * 0.515, list(zip('@twig', p['marks'])), ImageFont.truetype(round_font(), 300), -0.03 * 300)
    cjk = ImageFont.truetype(cjk_font(), 56, index=0)
    cjk.set_variation_by_axes([700])
    center_text(d, W / 2, H * 0.515 + 150, [('ノスターは広大だわ', p['tag'])], cjk)
    # 2 8つのアイコン。4つずつ2段（家族の順）
    b = Image.new('RGB', (W, H), p['background'])
    c, g = 430, 70
    x0, y0 = (W - 4 * c - 3 * g) // 2, (H - 2 * c - g) // 2
    for i, n in enumerate(bi.APPS):
        im = bi.cut_out(bi.SRC / f'{n}.jpg') if p['mode'] == 'light' else plain(n)
        im = im.resize((c, c), Image.LANCZOS)
        b.paste(im, (x0 + i % 4 * (c + g), y0 + i // 4 * (c + g)), im)
    # 3 何も置かない
    return {'1-twig': a, '2-family': b, '3-quiet': Image.new('RGB', (W, H), p['background'])}


for name, p in THEMES.items():
    out = ROOT / 'theme' / name
    (out / 'backgrounds').mkdir(parents=True, exist_ok=True)
    (out / 'colors.toml').write_text(colors(p))
    (out / 'hyprland.lua').write_text(hyprland(p))
    for section, body in shell(p).items():
        (out / f'shell.{section}.toml').write_text(body)
    for key, im in walls(p).items():
        im.resize(OUT, Image.LANCZOS).save(out / 'backgrounds' / f'{key}-{p["mode"]}.png', optimize=True)
