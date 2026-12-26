"""バーのワードマークを、書体の輪郭からSVGにする：plugins/atwig.home/mark-light.svg と mark-dark.svg。"""
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

from paths import ROOT, round_font

COLORS = {
    'light': ['#5E9EA0', '#D2924F', '#3F658E', '#7DB4CC', '#C4705A'],
    'dark': ['#7FC0C1', '#E8AE6E', '#8DB0DB', '#9FD0E4', '#E09079'],
}

font = TTFont(round_font())
glyphs, cmap, upm = font.getGlyphSet(), font.getBestCmap(), font['head'].unitsPerEm
for name, colors in COLORS.items():
    x, paths, bounds = 0, [], []
    for ch, color in zip('@twig', colors):
        g = glyphs[cmap[ord(ch)]]
        move = (1, 0, 0, -1, x, 0)
        pen = SVGPathPen(glyphs, ntos=lambda v: f'{v:.1f}'.rstrip('0').rstrip('.'))
        g.draw(TransformPen(pen, move))
        box = BoundsPen(glyphs)
        g.draw(TransformPen(box, move))
        bounds.append(box.bounds)
        paths.append(f'<path fill="{color}" d="{pen.getCommands()}"/>')
        x += g.width - 0.02 * upm
    x0, y0 = min(b[0] for b in bounds), min(b[1] for b in bounds)
    x1, y1 = max(b[2] for b in bounds), max(b[3] for b in bounds)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0:.0f} {y0:.0f} {x1 - x0:.0f} {y1 - y0:.0f}">' + ''.join(paths) + '</svg>\n'
    (ROOT / 'plugins' / 'atwig.home' / f'mark-{name}.svg').write_text(svg)
