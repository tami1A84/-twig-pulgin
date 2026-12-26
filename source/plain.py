"""影なしの切り抜き。連絡先は、黒い上着が影と見分けにくいので、輪郭だけを影ありの版から取る。"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from paths import twig_icons

bi = twig_icons()


def plain(name):
    path = bi.SRC / f'{name}.jpg'
    if name != 'contact':
        return bi.cut_out(path, shadow=False)
    im = Image.open(path).convert('RGB')
    a = np.asarray(im).astype(np.float32)
    mn = a.min(2)
    sat = a.max(2) - mn
    core = Image.fromarray((((sat >= 12) | (mn < 90)) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    w, h = core.size
    for xy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        if core.getpixel(xy) == 0:
            ImageDraw.floodfill(core, xy, 128)
    obj = Image.fromarray(((np.asarray(core) != 128) * 255).astype(np.uint8))
    im.putalpha(obj.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.2)))
    return im
