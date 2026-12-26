"""アプリのアイコンを書き出す：apps/icons（256px）と plugins/atwig.home/icons（144px）。

影は落とす（明るい地でも暗い地でも、小さく出したときに濁らないように）。余白だけをそろえる。絵には触れない。
"""
from PIL import Image

from paths import ROOT
from plain import bi, plain

for n in bi.APPS + ['ghost']:
    im = plain(n)
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox())
    s = max(im.size)
    pad = round(s * .03)
    o = Image.new('RGBA', (s + 2 * pad,) * 2, (0, 0, 0, 0))
    o.paste(im, ((o.width - im.width) // 2, (o.height - im.height) // 2))
    o = o.resize((256, 256), Image.LANCZOS)
    o.save(ROOT / 'apps' / 'icons' / f'twig-{n}.png', optimize=True)
    o.resize((144, 144), Image.LANCZOS).save(ROOT / 'plugins' / 'atwig.home' / 'icons' / f'{n}.png', optimize=True)
