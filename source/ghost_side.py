"""横を向いた電脳ぺんぎんの部品。Nの絵（clay/penguin-side.jpg、右向き）を、頭、体、手前の羽、足、触角に切り分ける。

正面の絵（ghost_parts.py）と、背の高さも足もとの線も同じ。左へ歩くときは Service.qml が裏返す。
"""
import cv2
import numpy as np
from scipy import ndimage as nd

from ghost_parts import CLAY, X, Y, biggest, even, part, spread

SRC = cv2.cvtColor(cv2.imread(str(CLAY / 'penguin-side.jpg')), cv2.COLOR_BGR2RGB).astype(np.float32)
R, G, B = SRC[..., 0], SRC[..., 1], SRC[..., 2]
CHROMA, LIGHT = SRC.max(2) - SRC.min(2), SRC.max(2)


def shape(points, soft=4):
    """点をつないだ形。角は丸める。"""
    m = np.zeros(SRC.shape[:2], 'uint8')
    cv2.fillPoly(m, [np.array(points, np.int32)], 1)
    return even(m > 0, soft)


# 白い粘土（目とお腹）は地と色が近いので、輪郭を点でなぞる
WHITE = shape([(560, 292), (640, 292), (676, 302), (684, 304), (690, 307), (696, 313), (701, 320), (705, 328), (708, 336), (713, 340), (716, 348), (716, 356),
               (713, 363), (709, 368), (708, 375), (704, 382), (699, 388), (694, 392), (640, 412), (560, 412)], 1.5) \
    | shape([(588, 556), (684, 556), (690, 580), (692, 603), (696, 620), (700, 645), (703, 665), (704.5, 700), (704, 720), (701, 745), (696, 765), (691, 778), (686, 796), (672, 822), (588, 826)], 1.5)
STRAY = nd.binary_dilation((LIGHT > 165) & (CHROMA < 42) & ~WHITE, iterations=2)


def fill(mask, color=None):
    return part(mask, spread(nd.binary_erosion(mask, iterations=2), SRC, STRAY) if color is None else color)


seam = np.interp(X, [377, 430, 493, 577, 647], [518, 523, 525, 522, 510])
clay = (LIGHT < 165) | (CHROMA > 38)
orange = (R - B > 70) & (R > 60)
foot = biggest(nd.binary_opening(orange & (Y > 838) & (X > 380), iterations=2), 2)
solid = nd.binary_fill_holes(biggest(nd.binary_opening((clay | WHITE) & (Y > 234) & ~foot, iterations=1)))
solid = even(solid, 2)

HEAD = fill(biggest(solid & (Y < seam)))
trunk = biggest(solid & (Y >= seam) & (Y < 892))

WING_AT = (442, 556)
wing = shape([(350 + x / 4, 520 + y / 4) for x, y in [
    (390, 83), (440, 92), (490, 125), (525, 170), (548, 240), (558, 340), (550, 440), (540, 510), (518, 620), (470, 730), (400, 810), (340, 850),
    (270, 850), (210, 815), (160, 750), (125, 660), (110, 560), (112, 460), (130, 350), (165, 250), (210, 165), (270, 108), (330, 86)]], 2)
WING = fill(wing)


def trunk_plain():
    """羽とその影をどけた体。まわりの色でゆっくりつなぎ、粘土の手あとは下のほうから借りる。"""
    hole = nd.binary_dilation(wing | np.roll(wing, (14, 16), (0, 1)), iterations=9)
    known = nd.binary_erosion(trunk, iterations=6) & ~hole & (X < 590) & (Y > 534)
    w = known.astype(np.float32)
    smooth = cv2.GaussianBlur(SRC * w[..., None], (0, 0), 34) / np.maximum(cv2.GaussianBlur(w, (0, 0), 34), 1e-5)[..., None]
    grain = np.roll(SRC - cv2.GaussianBlur(SRC, (0, 0), 7), (-205, 0), (0, 1))
    there = np.roll(nd.binary_erosion(known, iterations=6).astype(np.float32), (-205, 0), (0, 1))
    grain *= cv2.GaussianBlur(there, (0, 0), 5)[..., None]
    k = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 6)[..., None]
    k[nd.binary_erosion(hole, iterations=3)] = 1
    base = spread(nd.binary_erosion(trunk, iterations=3) & (Y > seam + 4), SRC, STRAY)
    return base * (1 - k) + (smooth + grain * .9) * k


# 頭が傾いても地が見えないように、上のふちを頭の下へのばす
BODY = fill(trunk | ((Y < seam + 6) & (Y > seam - 20) & (abs(X - 511) < 140)), trunk_plain())

# 手前の足。奥の足との境は、つま先の輪郭
near = foot & ((X < 592) | (Y > np.interp(X, [590, 610, 625, 638, 648, 653, 656, 660], [874, 881, 886, 893, 904, 915, 925, 990])))
near = even(nd.binary_opening(near, iterations=3), 2)
top = ((X - 500) / 108) ** 2 + ((Y - 905) / 74) ** 2 < 1          # 体の下に入っている足の甲
rgb = spread(nd.binary_erosion(near & (Y > 896), iterations=3), SRC, STRAY)
k = np.clip((904 - Y) / 14, 0, 1)[..., None]
FOOT = part(even(near | (top & (Y < 910)), 4), rgb * (1 - k) + cv2.GaussianBlur(rgb, (0, 0), 9) * k)
# 奥の足は半分隠れているので、手前の足を写して、少し小さく、影に入った色にする
FAR = FOOT.copy()
FAR[..., :3] *= np.array([.80, .66, .58], np.float32)

green = (G - (R + B) / 2 > 9) & (Y < 245) & (LIGHT > 40) & ~((LIGHT > 200) & (CHROMA < 20))
green = nd.binary_dilation(nd.binary_opening(green, iterations=1)) & ~((LIGHT > 205) & (CHROMA < 18)) & (Y < 234)
def horn(m):
    p = part(m, spread(nd.binary_erosion(m, iterations=2) & (CHROMA > 24), SRC, np.zeros_like(m)))
    for y in range(226, 250):       # 根もとを頭の中へのばす
        p[y] = p[225]
    return p


green = biggest(green, 4)
HORNS = [horn(green & (X < 513)), horn(green & (X > 513))]      # 後ろ、前（2本は x=513 で接している）
ROOTS = [(499, 236), (531, 236)]
