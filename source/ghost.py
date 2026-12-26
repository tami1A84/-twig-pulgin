"""隅のゴーストの11コマを組んで書き出す：plugins/atwig.ghost/art/ostrich.png と docs/ghost-motion.gif。

コマの形は下の FRAMES。0が頭を砂に入れた姿、最後が頭を出した姿。コマの数を変えたら Service.qml の last も直す。
"""
import math
import random

import numpy as np
from PIL import Image as I, ImageChops as C, ImageDraw as D, ImageFilter as L
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

from ghost_parts import GRAIN, HEAD, NECK, PET, SAND
from paths import ROOT

W, H = 500, 396   # 組み立て用の幅。書き出すときに左右を返して 480 に切る。画面の下端が地面
BROWN = (.60, .535, .51)


def tint(im, f):
    a = np.asarray(im).astype(float).copy()
    a[..., :3] = np.clip(a[..., :3] * np.array(f), 0, 255)
    return I.fromarray(a.astype('uint8'), 'RGBA')


def stamp(cv, im, cx, cy, rot=0, sc=1.0, sh=.38, flip=False):
    if flip:
        im = im.transpose(I.FLIP_LEFT_RIGHT)
    k = 2
    im = im.resize((max(1, round(im.width * sc * k)), max(1, round(im.height * sc * k))), I.LANCZOS).rotate(rot, I.BICUBIC, expand=True)
    im = im.resize((max(1, im.width // k), max(1, im.height // k)), I.LANCZOS)
    x, y = round(cx - im.width / 2), round(cy - im.height / 2)
    if sh:
        a = I.new('L', cv.size, 0)
        a.paste(im.getchannel('A'), (x + 2, y + 4))
        a = C.multiply(a.filter(L.GaussianBlur(3)).point(lambda v: int(v * sh)), cv.getchannel('A'))
        s = I.new('RGBA', cv.size, (25, 15, 10, 255))
        s.putalpha(a)
        cv.alpha_composite(s)
    t = I.new('RGBA', cv.size)
    t.paste(im, (x, y))
    cv.alpha_composite(t)


def feather(cv, i, x, y, ang, sc, col=(1, 1, 1), sh=.38):
    """ang は羽の先の向き（画面、時計回り、0=右）。もとの羽は先が左下を向いている。"""
    stamp(cv, tint(PET[i], col), x, y, rot=-(ang - [128, 118, 112][i]), sc=sc, sh=sh)


def body(cv):
    r = random.Random(7)
    # 尾：クリームの羽
    for k, (a, s) in enumerate([(178, 1.5), (196, 1.6), (214, 1.7), (232, 1.65), (250, 1.5), (186, 1.25), (206, 1.4), (224, 1.4), (242, 1.25)]):
        q = math.radians(a)
        R = 92 if k < 5 else 74
        feather(cv, k % 3, 134 + R * .94 * math.cos(q), 334 + R * .92 * math.sin(q), a, s * .95)
    cx, cy, rx, ry = 138, 352, 84, 100
    m = I.new('L', (W * 2, H * 2), 0)
    D.Draw(m).ellipse([2 * (cx - rx), 2 * (cy - ry), 2 * (cx + rx), 2 * (cy + ry)], fill=255)
    b = I.new('RGBA', (W, H), (92, 76, 68, 255))
    b.putalpha(m.resize((W, H), I.LANCZOS))
    cv.alpha_composite(b)
    # 下の段から上へ、うろこのように重ねる
    lay = I.new('RGBA', (W, H))
    ax, ay = 182, 278
    for R in range(176, 8, -19):
        n = max(6, int(R * 3.3 / 21))
        for j in range(n):
            a = math.radians(28 + (j + .5 * ((R // 19) % 2)) * 250 / n + r.uniform(-4, 4))
            x, y = ax + R * math.cos(a), ay + R * math.sin(a)
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 > 1.0 or y > H + 20:
                continue
            v = r.uniform(.93, 1.07)
            feather(lay, r.randrange(3), x, y, math.degrees(a), r.uniform(1.0, 1.15), tuple(c * v for c in BROWN), .5)
    cv.alpha_composite(lay)
    # 全体のまるみ
    yy, xx = np.mgrid[0:H, 0:W]
    nx, ny = (xx - cx) / rx, (yy - cy) / ry
    light = np.clip(1.08 - .42 * np.clip(.45 * nx + .75 * ny + .12, -.3, 1), .5, 1.18)
    A = np.asarray(cv).astype(float).copy()
    w = (nx ** 2 + ny ** 2 < 1.35)[..., None]
    A[..., :3] = np.where(w, np.clip(A[..., :3] * light[..., None], 0, 255), A[..., :3])
    return I.fromarray(A.astype('uint8'), 'RGBA')


def ruff(cv):
    for i, (a, R) in enumerate([(200, 30), (172, 32), (146, 34), (120, 34), (96, 32), (72, 30)]):
        q = math.radians(a)
        feather(cv, i % 3, 176 + R * math.cos(q), 292 + R * math.sin(q), a, 1.05)


def sand(cv, x, y, sc, flip=False):
    stamp(cv, SAND.crop((0, 0, 324, 100)).resize((324, 120), I.LANCZOS), x, y, sc=sc, sh=.45, flip=flip)


def bezier(P, n):
    t = np.linspace(0, 1, n)[:, None]
    P = np.array(P, float)
    return (1 - t) ** 3 * P[0] + 3 * (1 - t) ** 2 * t * P[1] + 3 * (1 - t) * t * t * P[2] + t ** 3 * P[3]


def neck(A, ta, J, up, la, lj, w0=66, w1=52):
    """Aから首をのばし、頭のつけ根Jへ。upは頭の上の向き"""
    S = 2
    P = bezier([A, (A[0] + ta[0] * la, A[1] + ta[1] * la), (J[0] - up[0] * lj, J[1] - up[1] * lj), J], 160)
    d = np.gradient(P, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None]
    N = np.stack([-d[:, 1], d[:, 0]], 1)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    yy, xx = np.mgrid[0:H * S, 0:W * S]
    q = np.stack([xx.ravel(), yy.ravel()], 1) / S + .25
    dist, ix = cKDTree(P).query(q, distance_upper_bound=45)
    ok = np.isfinite(dist)
    ix = np.where(ok, ix, 0)
    lat = ((q - P[ix]) * N[ix]).sum(1)
    wd = np.interp(s[ix], [0, s[-1] * .55, s[-1]], [w0, w1, w1]) / 2
    al = np.clip((wd - np.abs(dist)) * S + .5, 0, 1) * ok
    u = np.clip(.5 + lat / wd / 2, 0, 1) * 63
    v = (s[ix] * .72 + 20) % 246
    v = np.where(v > 123, 246 - v, v)
    ed = .80 + .20 * np.clip(1 - np.abs(lat / wd) ** 3, 0, 1)
    nl = N[ix] * np.sign(lat)[:, None]
    li = 1 + .13 * np.clip(np.abs(lat / wd), 0, 1) * (-(nl[:, 0] * .5 + nl[:, 1] * .85))
    out = np.zeros((len(q), 4))
    for c in range(3):
        out[:, c] = np.clip(map_coordinates(NECK[..., c], [v, u], order=1) * ed * li * 1.02, 0, 255)
    out[:, 3] = al * 255
    return I.fromarray(out.reshape(H * S, W * S, 4).round().astype('uint8'), 'RGBA').resize((W, H), I.LANCZOS)


# 首の下のほうをぼかして消す。最後に全体を返すので、顔はもとの向きになる
_head = np.asarray(HEAD).copy()
_head[..., 3] = (_head[..., 3] * np.clip((322 - np.arange(398)[:, None]) / 22, 0, 1)).astype('uint8')
_head = I.fromarray(_head).transpose(I.FLIP_LEFT_RIGHT)
HS, JX, JY = .70, 144, 296


def head(J, ang):
    """ang: 上の向き（0=まっすぐ、180=さかさ、時計回り）"""
    k, R = 2, 560
    h = _head.resize((round(340 * HS * k), round(398 * HS * k)), I.LANCZOS)
    t = I.new('RGBA', (R * 2, R * 2))
    t.paste(h, (round(R - JX * HS * k), round(R - JY * HS * k)))
    t = t.rotate(-ang, I.BICUBIC).resize((R, R), I.LANCZOS)
    o = I.new('RGBA', (W, H))
    o.paste(t, (round(J[0] - R / 2), round(J[1] - R / 2)))
    return o


HX, HY, RX, RY = 352, 318, 46, 13   # 砂の穴


def frame(J, ang, grains=(), la=120, lj=80, bury=False, bump=0, ta=(.32, -1)):
    cv = body(I.new('RGBA', (W, H)))
    sd = I.new('RGBA', (W, H))
    sand(sd, HX + 2, HY + 30 - bump, .88)
    cv.alpha_composite(sd)
    # 穴
    m = I.new('L', (W * 2, H * 2), 0)
    D.Draw(m).ellipse([2 * (HX - RX), 2 * (HY - RY), 2 * (HX + RX), 2 * (HY + RY)], fill=235)
    h = np.zeros((H, W, 4), 'uint8')
    g = np.clip((np.arange(H) - (HY - RY)) / (2 * RY), 0, 1)[:, None]
    for c, (a, b) in enumerate([(62, 150), (44, 112), (28, 66)]):
        h[..., c] = a + (b - a) * g
    h[..., 3] = np.asarray(m.resize((W, H), I.LANCZOS).filter(L.GaussianBlur(1.2)))
    cv.alpha_composite(I.fromarray(h, 'RGBA'))
    # 首と頭
    up = (math.sin(math.radians(ang)), -math.cos(math.radians(ang)))
    f = I.new('RGBA', (W, H))
    f.alpha_composite(neck((178, 300), ta, J, up, la, lj))
    if ang < 179 or not bury:
        f.alpha_composite(head(J, ang))
    if bury:   # 穴の手前のふちより下は砂の中
        a = np.asarray(f).copy()
        xx = np.arange(W)
        yy = np.arange(H)[:, None]
        solid = np.asarray(sd)[..., 3] > 128
        top = np.where(solid.any(0), solid.argmax(0) + 2, H)
        q = np.clip(1 - ((xx - HX) / RX) ** 2, 0, 1)
        rim = np.where(np.abs(xx - HX) < RX, HY + RY * np.sqrt(q), top)
        a[..., 3] = a[..., 3] * np.clip(rim[None] - yy, 0, 1)
        dark = np.clip((yy - (HY - 34)) / 46, 0, 1) * .45
        a[..., :3] = (a[..., :3] * (1 - dark[..., None])).astype('uint8')
        f = I.fromarray(a)
    sh = f.getchannel('A').filter(L.GaussianBlur(5)).point(lambda v: int(v * .35))
    s = I.new('RGBA', (W, H), (25, 15, 10, 255))
    s.putalpha(C.multiply(C.offset(sh, 3, 6), cv.getchannel('A')))
    cv.alpha_composite(s)
    cv.alpha_composite(f)
    ruff(cv)
    sand(cv, 96, H - 2, .62, True)
    for x, y, k in grains:
        stamp(cv, GRAIN, x, y, sc=k, sh=0)
    return cv


FRAMES = [
    dict(J=(HX, HY + 55), ang=180, la=130, lj=190, bury=True),
    dict(J=(HX + 2, HY + 62), ang=180, la=118, lj=168, bury=True, bump=2),
    dict(J=(HX - 4, HY + 34), ang=180, la=140, lj=190, bury=True, bump=4, grains=[(300, 296, .5), (404, 292, .55), (330, 280, .35)]),
    dict(J=(HX - 14, 232), ang=172, la=150, lj=150, bury=True, bump=1, grains=[(282, 262, .6), (426, 250, .6), (318, 244, .4), (392, 232, .45)]),
    dict(J=(HX - 62, 176), ang=140, la=140, lj=110, grains=[(268, 250, .6), (446, 236, .55), (392, 206, .4), (372, 280, .5)]),
    dict(J=(HX - 84, 168), ang=95, la=120, lj=80, grains=[(256, 276, .55), (456, 262, .5), (410, 240, .45)]),
    dict(J=(HX - 84, 200), ang=45, la=90, lj=60, grains=[(248, 330, .5), (462, 312, .5)], ta=(.12, -1)),
    dict(J=(HX - 70, 216), ang=10, la=70, lj=60, ta=(.12, -1)),
    dict(J=(HX - 58, 212), ang=-9, la=64, lj=60, ta=(.12, -1)),
    dict(J=(HX - 61, 217), ang=4, la=62, lj=60, ta=(.12, -1)),
    dict(J=(HX - 60, 215), ang=0, la=62, lj=60, ta=(.12, -1)),
]

frames = [frame(**f).crop((19, 0, 499, H)).transpose(I.FLIP_LEFT_RIGHT) for f in FRAMES]
n = len(frames)
sheet = I.new('RGBA', (480 * n, H))
for i, f in enumerate(frames):
    sheet.paste(f, (i * 480, 0))
sheet.resize((280 * n, 231), I.LANCZOS).save(ROOT / 'plugins' / 'atwig.ghost' / 'art' / 'ostrich.png', optimize=True)

motion = []
for i in [0] + list(range(n)) + list(range(n - 1, -1, -1)):
    p = I.new('RGB', (480, H + 24), (24, 30, 34))
    p.paste(frames[i], (0, 24), frames[i])
    motion.append(p.convert('P', palette=I.ADAPTIVE, colors=200))
times = [900] + [45] * 10 + [1500] + [40] * 11
motion[0].save(ROOT / 'docs' / 'ghost-motion.gif', save_all=True, append_images=motion[1:], duration=times + [40] * (len(motion) - len(times)), loop=0)
