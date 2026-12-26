"""隅のゴーストの粘土の部品。顔、羽はゴーストのアイコンの絵から、首と砂は「ダチョウのリレー」の部品（clay/）から切り出す。"""
import numpy as np
from PIL import Image as I, ImageDraw as D, ImageFilter as L
from scipy import ndimage as nd

from paths import CLAY, ghost_icon

SRC = I.open(ghost_icon()).convert('RGB')
SAND = I.open(CLAY / 'sand.png').convert('RGBA')
GRAIN = I.open(CLAY / 'grain.png').convert('RGBA')


def cut_head():
    """水色の地から、顔と首だけを抜く。縁に地の色を残さない。"""
    C = np.asarray(SRC).astype(float)
    t = (C[..., 2] - C[..., 0]) / (C.max(-1) + 1)
    bgc = nd.binary_erosion(t > 0.13, iterations=3)
    w = nd.gaussian_filter(bgc.astype(float), 7)
    tb = nd.gaussian_filter(t * bgc, 7) / np.maximum(w, 1e-3)
    a = 1 - np.clip(t / np.maximum(tb * 0.80, .05), 0, 1)
    a[w < 1e-3] = 1
    # いちばん大きいかたまりだけを残し、穴を埋める
    m = a > 0.35
    m[658:] = 0
    m[:, :340] = 0
    m[:, 690:] = 0
    m[:250] = 0
    lab, _ = nd.label(m)
    m = nd.binary_fill_holes(lab == lab[430, 500])
    inner = nd.binary_erosion(m, iterations=4)
    near = nd.binary_dilation(m, iterations=2)
    a = np.clip((np.where(inner, 1, np.where(near, a, 0)) - .12) / .8, 0, 1)
    # 縁の色は、近くの粘土の色で埋める
    solid = nd.binary_erosion(m, iterations=2) & (t < 0.02)
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    F = C.copy()
    e = ~solid & ~inner
    F[e] = C[idx[0], idx[1]][e]
    out = np.dstack([F, a * 255])[258:656, 344:684].round().clip(0, 255).astype('uint8')
    return I.fromarray(out, 'RGBA')


def petal(points):
    P = [(330 + x / 4, 640 + y / 4) for x, y in points]
    xs, ys = zip(*P)
    x0, y0, x1, y1 = int(min(xs)) - 4, int(min(ys)) - 4, int(max(xs)) + 5, int(max(ys)) + 5
    k = 4
    m = I.new('L', ((x1 - x0) * k, (y1 - y0) * k), 0)
    D.Draw(m).polygon([((x - x0) * k, (y - y0) * k) for x, y in P], fill=255)
    m = m.filter(L.GaussianBlur(5)).point(lambda v: 255 if v > 127 else 0).resize((x1 - x0, y1 - y0), I.LANCZOS)
    c = SRC.crop((x0, y0, x1, y1)).convert('RGBA')
    c.putalpha(m)
    return c


def neck_strip():
    """まっすぐな首の帯（横＝太さ、縦＝長さ）"""
    n = np.asarray(I.open(CLAY / 'neck.png').convert('RGBA')).astype(float)
    out = []
    for y in range(62, 186):
        xs = np.where(n[y, :, 3] > 200)[0]
        out.append([[np.interp(x, range(111), n[y, :, c]) for c in range(3)] for x in np.linspace(xs[0] + 2, xs[-1] - 2, 64)])
    return np.array(out)


HEAD = cut_head()
NECK = neck_strip()
PET = [
    petal([(476, 612), (486, 575), (515, 538), (560, 505), (602, 512), (596, 560), (566, 606), (528, 638), (495, 640)]),
    petal([(573, 660), (578, 625), (598, 582), (636, 545), (668, 556), (658, 606), (632, 648), (602, 680), (580, 677)]),
    petal([(644, 690), (648, 640), (668, 592), (700, 575), (740, 590), (738, 640), (716, 690), (690, 712), (658, 708)]),
]
