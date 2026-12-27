#!/usr/bin/env python3
"""build.py <26.4.1 client.jar> : draws OneBar's hotbar textures from scratch and builds ../OneBar-1.0.zip (needs Pillow).
Same palette and shapes as OneInventory (../../oneinventory/source). Sizes are GUI pixels; edges sit on
whole pixels so they stay sharp at every GUI scale."""
import io, json, os, sys, zipfile
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import sharp
jar = zipfile.ZipFile(sys.argv[1])
os.chdir(os.path.dirname(os.path.abspath(__file__)))
S, SS = 6, 5            # texture pixels per GUI pixel, supersampling on top
K = S * SS
def c(h, a=255): return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)
PAGE, COMP, TEXT, MUTED = c('#11171C', 244), c('#1A2229'), c('#D5DBFF'), c('#757883')
ACCENT, ACCENT_HI = c('#2B4BFF'), c('#5B75FF')
LINE, LINE2 = (255, 255, 255, 26), (255, 255, 255, 46)

class Art:
    def __init__(s, w, h): s.w, s.h = w, h; s.im = Image.new('RGBA', (w * K, h * K))
    def paint(s, fn, col):
        m = Image.new('L', s.im.size); fn(ImageDraw.Draw(m))
        t = Image.new('RGBA', s.im.size, col[:3] + (0,)); t.putalpha(m.point(lambda v: v * col[3] // 255)); s.im.alpha_composite(t)
    def box(s, x, y, w, h, r, fill=None, line=None, lw=1):
        def rr(d, i, v): d.rounded_rectangle(((x + i) * K, (y + i) * K, (x + w - i) * K - 1, (y + h - i) * K - 1), (r - i) * K, v)
        if fill: s.paint(lambda d: rr(d, 0, 255), fill)
        if line: s.paint(lambda d: (rr(d, 0, 255), rr(d, lw, 0)), line)
    def stroke(s, pts, w, col):
        q = [(a * K, b * K) for a, b in pts]; h = w * K / 2
        s.paint(lambda d: (d.line(q, 255, int(w * K), joint='curve'), [d.ellipse((a - h, b - h, a + h, b + h), 255) for a, b in q]), col)
    def png(s, sx=S, sy=S):
        im = s.im.convert('RGBa').resize((s.w * sx, s.h * sy), Image.BOX).convert('RGBA')
        b = io.BytesIO(); im.save(b, 'PNG'); return b.getvalue()

files = {}
def sprite(name, w, h, fn, **size): a = Art(w, h); fn(a); files[f'assets/minecraft/textures/gui/sprites/hud/{name}.png'] = a.png(**size)
def slot(a, x, y): a.box(x, y, 18, 18, 4, COMP, LINE)
def bar(a): a.box(0, 0, 182, 22, 6, PAGE, LINE2); [slot(a, 2 + 20 * i, 2) for i in range(9)]
def offhand(x): return lambda a: (a.box(x, 1, 22, 22, 6, PAGE, LINE2), slot(a, x + 2, 3))
def sword(a, col): a.stroke([(6.5, 11.5), (12.5, 5.5)], 1.8, col); a.stroke([(5.6, 9.2), (8.8, 12.4)], 1.5, col); a.stroke([(5, 13), (6, 12)], 1.5, col)

# 26.4.1 places GUI sprites tallest first and silently drops one that is wider than the free strip (pink/black bar).
# So the bar is stored 910x330 (5 px per GUI pixel across, 15 down): tall enough to be placed early and narrower than a
# 1024 strip. The game squashes it back to 182x22. Keep it taller than 256 px and under 1022 px wide.
sprite('hotbar', 182, 22, bar, sx=5, sy=15)
sprite('hotbar_selection', 24, 23, lambda a: a.box(3, 3, 18, 18, 4, ACCENT[:3] + (150,), ACCENT_HI))
sprite('hotbar_offhand_left', 29, 24, offhand(0))
sprite('hotbar_offhand_right', 29, 24, offhand(7))
# The attack indicator fills from the bottom up
sprite('hotbar_attack_indicator_background', 18, 18, lambda a: (a.box(0, 0, 18, 18, 4, PAGE, LINE2), sword(a, MUTED)))
sprite('hotbar_attack_indicator_progress', 18, 18, lambda a: (a.box(0, 0, 18, 18, 4, ACCENT, ACCENT_HI), sword(a, c('#FFFFFF'))))

a = Art(32, 32); a.box(0, 0, 32, 32, 7, PAGE[:3] + (255,), LINE2)
for i in range(3): a.box(4 + 8 * i, 12, 8, 8, 2, ACCENT if i == 1 else c('#24303A'))
files['pack.png'] = a.png()
files.update({k: v.encode() for k, v in sharp.gui(jar).items()})
files['pack.mcmeta'] = json.dumps({'pack': {'description': 'OneClient-style hotbar (v1.0)', 'min_format': 104, 'max_format': 104}}, indent=1).encode()
with zipfile.ZipFile('../OneBar-1.0.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for n in sorted(files): z.writestr(n, files[n])
