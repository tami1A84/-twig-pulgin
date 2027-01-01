"""隅の電脳ぺんぎんのコマを組んで書き出す：plugins/atwig.ghost/art/penguin.png。

1枚の横長の絵に、同じ大きさのコマを並べる。順番は下の SHEET。数や幅を変えたら Service.qml の「ぺんぎん」も直す。
  眠る(0) → 立つ(5) / 話す(6,7) / 聞く(8) / 横を向く途中(9) / 歩く(10〜21)。9から後ろは右向きで、左へは Service.qml が裏返す
歩くコマは、地に着いた足が画面の上で滑らないように、1コマに STEP（元の絵の画素）ずつ体が進む前提で描いてある。
"""
import math

import cv2
import numpy as np
from PIL import Image as I

import ghost_parts as P
import ghost_side as S
from paths import ROOT

# 1コマに写す範囲（元の絵の座標）と、書き出す大きさ
X0, X1, Y0, Y1 = 123, 903, 28, 968
W, H = 208, 251                # 780×940 を同じ比で縮めた大きさ
WALK = 12                      # 歩くコマの数（右足、左足で1回り）
STEP = 27                      # 1コマで進む長さ
PAD = 200                      # はみ出しても切れないように、まわりに付ける余白


def turn(deg, cx, cy, dx=0, dy=0, sx=1.0, sy=1.0):
    """(cx, cy) を中心に、伸び縮みさせて回し、ずらす。deg は時計回り。"""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    m = np.array([[c * sx, -s * sy, 0], [s * sx, c * sy, 0], [0, 0, 1]], float)
    return np.array([[1, 0, cx + dx], [0, 1, cy + dy], [0, 0, 1]]) @ m @ np.array([[1, 0, -cx], [0, 1, -cy], [0, 0, 1]])


def put(canvas, part, m):
    """部品を m で動かして重ねる（どちらも、色に不透明度を掛けた形）。"""
    a = part[..., 3:] / 255
    pre = np.dstack([part[..., :3] * a, a])
    m = np.array([[1, 0, PAD], [0, 1, PAD], [0, 0, 1]]) @ m
    w = cv2.warpAffine(pre, m[:2], (P.N + PAD * 2, P.N + PAD * 2), flags=cv2.INTER_LINEAR)
    canvas *= 1 - w[..., 3:]
    canvas += w


def horn(part, root, bend, stretch=1.0):
    """触角を、根もとから先へ少しずつ曲げる。bend は先の傾き（度、時計回り）。"""
    bx, by, L = *root, 146
    k = math.radians(bend if abs(bend) > .01 else .01) / L
    # まっすぐな触角を、半径 1/k の円に巻きつける。行き先の画素ごとに、元の画素を引く
    u, v = (P.X - bx) / stretch, (by - P.Y) / stretch
    s = math.copysign(1, k)
    t = np.arctan2(v * s, (1 / k - u) * s)
    h = np.where(v < 0, v, t / k)
    w = np.where(v < 0, u, 1 / k - s * np.hypot(1 / k - u, v))
    a = part[..., 3:] / 255
    got = cv2.remap(np.dstack([part[..., :3] * a, a]), (bx + w).astype(np.float32), (by - h).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
    return np.dstack([got[..., :3] / np.maximum(got[..., 3:], 1e-4), got[..., 3:] * 255])


def frame(x=0, y=0, lean=0, sx=1.0, sy=1.0, head=0, hx=0, hy=0, face=0, look=0, lid=0.0, beak=1.0,
          wings=(0, 0), horns=(0, 0), spring=1.0, left=(0, 0, 0), right=(0, 0, 0)):
    """1コマ。x, y, lean, sx, sy は体、head, hx, hy は頭（体に対して）。
    face は顔の向き（右が正）、look は黒目、lid は 0 で目を開け 1 で閉じる。left, right は足の (横, 高さ, 傾き)。"""
    c = np.zeros((P.N + PAD * 2, P.N + PAD * 2, 4), np.float32)
    b = turn(lean, 513, 900, x, y, sx, sy)
    for foot, cx, (fx, up, deg) in ((P.FOOT_L, 385, left), (P.FOOT_R, 642, right)):
        put(c, foot, turn(deg, cx, 950, fx, -up))
    put(c, P.WING_L, b @ turn(wings[0], 312, 552))
    put(c, P.WING_R, b @ turn(-wings[1], 714, 552))
    put(c, P.BODY, b)
    h = b @ turn(head, 513, 515, hx, hy)
    # 曲がりの半分は根もとの傾き、半分はバネのしなり（しなりだけで垂らすと、先の玉がつぶれる）
    for part, bx, bend in ((P.HORN_L, 466, horns[0]), (P.HORN_R, 560, horns[1])):
        put(c, horn(part, (bx, 236), bend * .5, spring), h @ turn(bend * .5, bx, 240))
    put(c, P.HEAD, h @ turn(0, 0, 0, 0, 3))
    for i in (0, 1):
        # 向いたほうの目は少し細く見える
        e = h @ turn(0, *P.EYES[i], face, 0, 1 - .004 * max(0, face if i else -face))
        put(c, P.EYEBALLS[i], e)
        put(c, P.PUPIL_PARTS[i], e @ turn(0, 0, 0, look))
        if lid > 0:
            put(c, P.eyelid(i, lid), e)
    put(c, P.BEAK_PART, h @ turn(0, P.BEAK[0], P.BEAK[1] - 40, face * 1.7, 0, 1, beak))
    return shrink(c)


def side(x=0, y=0, lean=0, sx=1.0, sy=1.0, head=0, hx=0, hy=0, wing=0, bend=(0, 0), spring=1.0, near=(0, 0, 0), far=(0, 0, 0)):
    """右を向いた1コマ。wing は手前の羽の振り、near と far は手前と奥の足の (横, 高さ, 傾き)。"""
    c = np.zeros((P.N + PAD * 2, P.N + PAD * 2, 4), np.float32)
    b = turn(lean, 511, 900, x, y, sx, sy)
    for part, cx, dx, dy, size, (fx, up, deg) in ((S.FAR, 520, 52, -30, .94, far), (S.FOOT, 520, -6, 0, 1, near)):
        put(c, part, turn(deg, cx + dx, 950 + dy, fx, -up) @ turn(0, cx, 950, dx, dy, size, size))
    put(c, S.BODY, b)
    # 羽の影は体の上にだけ落とす。同じ青でも形が分かるように
    w = b @ turn(wing, *S.WING_AT)
    dark = np.dstack([np.zeros_like(S.WING[..., :3]), cv2.GaussianBlur(S.WING[..., 3], (0, 0), 9) * .38])
    under = np.zeros_like(c)
    put(under, dark, turn(0, 0, 0, 10, 12) @ w)
    c[..., :3] *= 1 - under[..., 3:]
    put(c, S.WING, w)
    h = b @ turn(head, 511, 518, hx, hy)
    for i in (1, 0):
        put(c, horn(S.HORNS[i], S.ROOTS[i], bend[i] * .5, spring), h @ turn(bend[i] * .5, *S.ROOTS[i]))
    put(c, S.HEAD, h @ turn(0, 0, 0, 0, 3))
    return shrink(c)


def shrink(c):
    """まわりの余白を切り、書き出す大きさへ縮める。"""
    rgb = c[PAD + Y0:PAD + Y1, PAD + X0:PAD + X1]
    small = cv2.resize(rgb, (W, H), interpolation=cv2.INTER_AREA)
    a = small[..., 3:]
    out = np.dstack([small[..., :3] / np.maximum(a, 1e-4), a * 255])
    return I.fromarray(out.round().clip(0, 255).astype('uint8'), 'RGBA')


def mix(a, b, t):
    """2つの姿の間。"""
    def f(p, q):
        return tuple(f(i, j) for i, j in zip(p, q)) if isinstance(p, tuple) else p + (q - p) * t
    base = dict(x=0, y=0, lean=0, sx=1.0, sy=1.0, head=0, hx=0, hy=0, face=0, look=0, lid=0.0, beak=1.0,
                wings=(0, 0), horns=(0, 0), spring=1.0, left=(0, 0, 0), right=(0, 0, 0))
    a, b = {**base, **a}, {**base, **b}
    return {k: f(a[k], b[k]) for k in base}


# 眠る：足を前に出してぺたんと座り、目を閉じて、触角を垂らす
SLEEP = dict(y=52, sx=1.03, sy=.965, head=5, hy=10, lid=1.0, wings=(-4, -4), horns=(-74, 66), left=(-22, -2, -7), right=(22, -2, 7))
STAND = dict()

# 起きる途中。触角が先に跳ね上がり、行きすぎて戻る
RISE = [
    SLEEP,
    {**mix(SLEEP, STAND, .12), 'lid': .78, 'horns': (-52, 46)},
    {**mix(SLEEP, STAND, .50), 'lid': .40, 'horns': (-22, 18), 'sy': .97},
    {**mix(SLEEP, STAND, .92), 'lid': 0, 'horns': (16, -18), 'sy': 1.02, 'spring': 1.07, 'wings': (16, 16)},
    {**STAND, 'y': -9, 'sy': 1.012, 'horns': (12, -12), 'spring': 1.05, 'wings': (10, 10)},
    STAND,
]
TALK = [
    dict(head=-3, hy=-5, beak=1.16, horns=(7, 7), wings=(7, 3)),
    dict(head=3, hy=-3, beak=1.10, horns=(-7, -7), wings=(3, 7)),
]
LISTEN = [dict(head=9, hx=4, look=5, horns=(14, -2), spring=1.10, wings=(3, 3))]


# 正面から横へ向く途中。歩き出しと立ち止まりに、1コマだけはさむ
TURN = [dict(y=-4, sx=.95, lean=1, face=36, look=15, head=1, wings=(-6, 14), horns=(-8, -12), left=(26, 0, 0), right=(-16, 12, 4))]


def springs():
    """歩くときの触角のしなり。1歩ごとの頭の上下に引かれるバネを、同じ動きをくり返すようになるまで回して決める。"""
    n = 240
    nod = [5.0 * math.sin(4 * math.pi * k / n) + 2.0 * math.sin(2 * math.pi * k / n) for k in range(n)]
    pos = vel = 0.0
    out = []
    w, damp = 2 * math.pi * 3.1, .28      # 1回りのあいだに3.1回揺れる固さ
    for k in range(n * 12):
        acc = -(nod[(k + 1) % n] - 2 * nod[k % n] + nod[k % n - 1]) * n * n
        vel += (acc * .5 - w * w * pos - 2 * damp * w * vel) / n
        pos += vel / n
        if k >= n * 11:
            out.append(pos)
    return out


SWING = springs()


def walk(k):
    """右へ歩く。前半は手前の足、後半は奥の足が地に着いている。"""
    t = k / WALK
    half = WALK / 2 * STEP / 2             # 足が体の下で前後する幅

    def foot(s):
        s %= 1
        if s < .5:                         # 着いている：体が進む分だけ後ろへ
            return half - 2 * half * s * 2, 0, 0
        u = (s - .5) * 2                   # 浮いている：かかとから上げ、つま先を上げて下ろす
        return -half + 2 * half * (u * u * (3 - 2 * u)), 36 * math.sin(math.pi * u), 13 * math.sin(2 * math.pi * u)
    roll, bob = math.sin(2 * math.pi * t), abs(math.sin(2 * math.pi * t))
    bend = SWING[int(t * len(SWING))]
    return dict(x=3 * roll, y=5 - 14 * bob, lean=3 + 2.4 * roll, sx=1.012 - .018 * bob, sy=.985 + .022 * bob,
                head=-1.5 + 2.2 * math.sin(4 * math.pi * (t - .06)), hx=4, wing=-15 * math.cos(2 * math.pi * t),
                bend=(-7 + bend, -5 + bend), spring=1 + .05 * math.cos(4 * math.pi * t), near=foot(t), far=foot(t + .5))


SHEET = [(frame, f) for f in RISE + TALK + LISTEN + TURN] + [(side, walk(k)) for k in range(WALK)]


def main():
    frames = [draw(**f) for draw, f in SHEET]
    sheet = I.new('RGBA', (W * len(frames), H))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * W, 0))
    sheet.save(ROOT / 'plugins' / 'atwig.ghost' / 'art' / 'penguin.png', optimize=True)


if __name__ == '__main__':
    main()
