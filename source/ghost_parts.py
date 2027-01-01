"""電脳ぺんぎんの粘土の部品。Nの絵（clay/penguin.jpg、1024×1024の正面）を、頭、体、羽、足、触角、顔に切り分ける。

部品はどれも、元の絵と同じ 1024×1024 の上に置いた RGBA（0〜255、float32）。だから、そのまま重ねると元の絵に戻る。
重なって見えなかったところ（体の下の足、体の後ろの羽、目の下の頭）は、まわりの粘土で埋める。
"""
import cv2
import numpy as np
from scipy import ndimage as nd

from paths import CLAY

N = 1024
SRC = cv2.cvtColor(cv2.imread(str(CLAY / 'penguin.jpg')), cv2.COLOR_BGR2RGB).astype(np.float32)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)
R, G, B = SRC[..., 0], SRC[..., 1], SRC[..., 2]
CHROMA, LIGHT = SRC.max(2) - SRC.min(2), SRC.max(2)

SEAM = 520                                   # 頭と体の境目
GROUND = 963                                 # 足の裏
EYES = [(402.5, 351.7), (624.3, 351.7)]
PUPILS = [(399.7, 350.3), (626.7, 350.3)]
EYE_R, PUPIL_R = 53.5, 18
BEAK = (513, 415)


def biggest(m, n=1):
    lab, k = nd.label(m)
    size = nd.sum(m, lab, range(1, k + 1))
    return np.isin(lab, 1 + np.argsort(size)[::-1][:n])


def disc(c, r, soft=1.0):
    return np.clip((r - np.hypot(X - c[0], Y - c[1])) / soft + .5, 0, 1)


def spread(solid, src=None, stray=None):
    """solid の外を、いちばん近い solid の色で埋める。縁に地の灰色を残さないため。"""
    src, stray = (SRC, STRAY) if src is None else (src, stray)
    i = nd.distance_transform_edt(~(solid & ~stray), return_distances=False, return_indices=True)
    return src[i[0], i[1]]


def part(mask, color=None, inset=2):
    """二値の形から、縁のなめらかな部品を作る。縁の内側 inset px は、地と混ざっているので色を使わない。"""
    rgb = spread(nd.binary_erosion(mask, iterations=inset)) if color is None else color
    a = np.clip((cv2.GaussianBlur(mask.astype(np.float32), (0, 0), 1.4) - .42) / .5, 0, 1)
    return np.dstack([rgb, a * 255]).astype(np.float32)




def even(m, s=4):
    """縁のぎざぎざを、形をくずさずにならす。"""
    return cv2.GaussianBlur(m.astype(np.float32), (0, 0), s) > .5


# 明るい灰色の地から離れているところ
clay = (LIGHT < 165) | (CHROMA > 38)
PALE = (LIGHT > 165) & (CHROMA < 42)         # 地か、白い粘土（お腹と白目）
WHITE = (abs(X - 513) < 130) & (Y > 560) & (Y < 845) | (np.hypot(X - EYES[0][0], Y - EYES[0][1]) < 60) | (np.hypot(X - EYES[1][0], Y - EYES[1][1]) < 60)
STRAY = nd.binary_dilation(PALE & ~WHITE, iterations=2)   # 地の色が混ざるところ。どの部品の色にも使わない
# 足の色の影が地に落ちているので、下のほうは、はっきり橙のところだけ
foot = (R - B > 80) & (R > 60) & (Y > 866)
foot |= (Y > 905) & (R - B > 38) & (R - G > 22) & (LIGHT < 190)
feet = even(nd.binary_fill_holes(biggest(nd.binary_opening(foot, iterations=2), 2)), 3)

block = nd.binary_fill_holes(biggest(nd.binary_opening(clay & (Y > 233) & (Y < 886) & ~(feet & (Y > 884)), iterations=2)))
block = even(block)
head = block & (Y < SEAM)
trunk = block & (Y >= SEAM) & (Y < 886)
# 体のすその下に見えている足を、体から外す
trunk &= ~(feet & (R - B > 60))
trunk = even(nd.binary_fill_holes(nd.binary_opening(trunk, iterations=3)), 3) & (Y >= SEAM)

left = np.interp(Y, [532, 565, 600, 640, 650], [315, 306.5, 301, 296.5, 295])
right = np.interp(Y, [533, 557, 595, 641, 650], [709.5, 717, 723, 729, 730])
low = Y > 651
wing_l = biggest(trunk & (X < np.where(low, 292, left)) & (Y > 524) & (Y < 712))
wing_r = biggest(trunk & (X > np.where(low, 733, right)) & (Y > 524) & (Y < 712))
body = biggest(trunk & ~wing_l & ~wing_r & (X > 290) & (X < 735))
body = even(nd.binary_opening(body, iterations=4), 7) | (body & (Y < SEAM + 12))

# ── 顔 ──
beak = biggest((R - B > 90) & (Y > 365) & (Y < 465) & (X > 440) & (X < 590) & (R > 120))
beak = nd.binary_fill_holes(nd.binary_opening(beak, iterations=2))
eyes = [np.hypot(X - c[0], Y - c[1]) < EYE_R for c in EYES]


def skin():
    """目とくちばしをどけた頭。色はまわりからゆっくりつなぎ、粘土の手あとは頭の下のほうから借りる。"""
    hole = nd.binary_dilation(eyes[0] | eyes[1] | beak, iterations=9)
    known = nd.binary_erosion(head, iterations=3) & ~hole
    w = known.astype(np.float32)
    smooth = cv2.GaussianBlur(SRC * w[..., None], (0, 0), 26) / np.maximum(cv2.GaussianBlur(w, (0, 0), 26), 1e-4)[..., None]
    own = cv2.GaussianBlur(SRC, (0, 0), 7)
    grain = SRC - own
    # 手あとは、頭の左下と中央上の、何も付いていないところをずらして使う
    patch = np.roll(grain, (-95, 0), (0, 1))
    patch[np.roll(~known, (-95, 0), (0, 1))] = 0
    fill = smooth + patch
    k = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 3)[..., None]
    k[hole] = 1
    return spread(nd.binary_erosion(head, iterations=3)) * (1 - k) + fill * k


SKIN = skin()
HEAD = part(head, SKIN)
BEAK_PART = part(beak)


def eyeball(i):
    """黒目を抜いた白目。"""
    c, p = EYES[i], PUPILS[i]
    img = SRC.copy().astype('uint8')
    hole = (np.hypot(X - p[0], Y - p[1]) < PUPIL_R + 6).astype('uint8')
    rgb = cv2.inpaint(img, hole, 5, cv2.INPAINT_TELEA).astype(np.float32)
    inner = np.hypot(X - c[0], Y - c[1]) < EYE_R - 3
    j = nd.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    return np.dstack([rgb[j[0], j[1]], disc(c, EYE_R - .5, 2) * 255]).astype(np.float32)


def pupil(i):
    c = PUPILS[i]
    solid = np.hypot(X - c[0], Y - c[1]) < PUPIL_R - 3
    return np.dstack([spread(solid), disc(c, PUPIL_R - 1, 2) * 255]).astype(np.float32)


def eyelid(i, shut=1.0):
    """頭と同じ粘土のまぶた。shut が 1 で閉じる。下のふちに、まつ毛の代わりの暗い線。"""
    c = EYES[i]
    nx, ny = (X - c[0]) / EYE_R, (Y - c[1]) / EYE_R
    edge = c[1] + EYE_R * (-1 + 1.72 * shut) + 15 * (1 - nx ** 2) * (shut - .45)   # まぶたの下のふち
    tone = np.clip(1.25 - .30 * (ny + .3 * nx), .85, 1.6)[..., None]               # まるみ
    line = np.exp(-((Y - edge + 3) / 4.5) ** 2)[..., None]
    rough = np.pad((SRC - cv2.GaussianBlur(SRC, (0, 0), 5))[442:502, 345:445], ((0, 60), (0, 20), (0, 0)), 'reflect')
    rgb = np.array([56, 60, 80], np.float32) * tone
    y0, x0 = int(c[1]) - 60, int(c[0]) - 60
    rgb[y0:y0 + 120, x0:x0 + 120] += rough * .8
    rgb = rgb * (1 - .9 * line)
    a = disc(c, EYE_R + 2, 2) * np.clip((edge - Y) / 2 + .5, 0, 1)
    return np.dstack([rgb, a * 255]).astype(np.float32)


EYEBALLS = [eyeball(0), eyeball(1)]
PUPIL_PARTS = [pupil(0), pupil(1)]

# ── 体、羽、足 ──

def shoulders():
    """頭が傾いても地が見えないように、体の上のふちを、頭の下へ丸くのばす。"""
    under = (Y < SEAM + 6) & (Y > SEAM - 22) & (abs(X - 513) < 178 - np.clip(SEAM - Y, 0, 22) * .8)
    return part(body | under, spread(nd.binary_erosion(body, iterations=3) & (Y > SEAM + 3)))


BODY = shoulders()


def tuck(mask, where):
    """見えていなかったところまで、形をのばす。色は近くから。"""
    rgb = spread(nd.binary_erosion(mask, iterations=3))
    return part(mask | where, rgb)


near = lambda m, n: nd.distance_transform_edt(~m) < n
WING_L = tuck(wing_l, near(wing_l, 26) & body & (Y > 538) & (Y < 625))
WING_R = tuck(wing_r, near(wing_r, 26) & body & (Y > 538) & (Y < 625))
lab, _ = nd.label(feet)
foot_l, foot_r = lab == lab[930, 380], lab == lab[930, 640]


def leg(foot, cx):
    """体の下に入っていた足の甲を、丸くのばす。"""
    dome = ((X - cx) / 84) ** 2 + ((Y - 918) / 84) ** 2 < 1
    shape = even(foot | (dome & (Y < 918)), 4)
    rgb = spread(nd.binary_erosion(foot & (Y > 890), iterations=3))
    soft = cv2.GaussianBlur(rgb, (0, 0), 9)
    k = np.clip((900 - Y) / 12, 0, 1)[..., None]
    return part(shape, rgb * (1 - k) + soft * k)


FOOT_L, FOOT_R = leg(foot_l, 400), leg(foot_r, 626)

# ── 触角 ──
green = (G - (R + B) / 2 > 9) & (Y < 245) & (LIGHT > 40) & ~((LIGHT > 196) & (CHROMA < 34))
green = nd.binary_dilation(biggest(nd.binary_opening(green, iterations=1), 12)) & ~((LIGHT > 205) & (CHROMA < 26))


def horn(side):
    m = green & ((X < 512) if side == 0 else (X >= 512)) & (Y < 236)
    p = part(m, inset=2)
    # 根もとを頭の中へのばす
    for y in range(228, 250):
        p[y] = p[227]
    return p


HORN_L, HORN_R = horn(0), horn(1)
