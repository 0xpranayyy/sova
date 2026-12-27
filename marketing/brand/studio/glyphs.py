"""Prints the wordmark "Sova" (and "Sova.") as outlines, so logos never need the font."""
import json, os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
font = TTFont(os.path.join(os.path.dirname(__file__), '../../../Shared/Fonts/Allo-ExtraBold.otf'))
glyphs, cmap, em = font.getGlyphSet(), font.getBestCmap(), font['head'].unitsPerEm
def outline(text, tracking=-.05):
    x, pen, box = 0, SVGPathPen(glyphs, ntos=lambda v: f'{v:.1f}'.rstrip('0').rstrip('.')), BoundsPen(glyphs)
    for c in text:
        g = glyphs[cmap[ord(c)]]; k = 1000 / em
        for p in (pen, box): g.draw(TransformPen(p, (k, 0, 0, -k, x, 0)))
        x += g.width * k + tracking * 1000
    return {'d': pen.getCommands(), 'box': box.bounds}
print(json.dumps({'Sova': outline('Sova'), 'Sova.': outline('Sova.')}))
