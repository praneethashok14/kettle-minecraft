#!/usr/bin/env python3
"""Draws every texture of OneInventory from scratch (no Mojang pixels are copied).
Usage: generate.py <layout.json> <output assets/minecraft/textures/gui folder>
layout.json holds only the positions of panels and slots, in GUI pixels."""
import json, os, sys
from PIL import Image, ImageDraw

SHEET, SPRITE, SS = 6, 6, 4   # texture pixels per GUI pixel for whole screens and for sprites, supersampling on top
S, K = SHEET, SHEET * SS
def c(h, a=255): return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)
# OneClient's "PolyGlass Dark" palette
PAGE, CARD, COMP = c('#11171C', 244), c('#151C22'), c('#1A2229')
LINE, LINE2 = (255, 255, 255, 26), (255, 255, 255, 46)
TEXT, MUTED, ACCENT = c('#D5DBFF'), c('#757883'), c('#2B4BFF')
ACCENT_HI, RED, GREEN, AMBER = c('#5B75FF'), c('#FF4444'), c('#239A60'), c('#FFAB1D')

class Art:
    def __init__(s, w, h): s.w, s.h = w, h; s.im = Image.new('RGBA', (w * K, h * K))
    def layer(s, bbox, fn):
        x0, y0, x1, y1 = [int(v * K) for v in bbox]
        m = Image.new('L', (max(1, x1 - x0), max(1, y1 - y0)))
        fn(ImageDraw.Draw(m)); return m, (x0, y0)
    def paint(s, m, at, col, over=True):
        al = m.point(lambda v: v * col[3] // 255) if col[3] < 255 else m
        t = Image.new('RGBA', m.size, col[:3] + (0,)); t.putalpha(al)
        if over: s.im.alpha_composite(t, at)
        else: s.im.paste(t, at)
    def rr(s, x, y, w, h, r, fill=None, line=None, lw=1.0, corners=(1, 1, 1, 1)):
        W, H = w * K, h * K
        def outer(d): d.rounded_rectangle((0, 0, W - 1, H - 1), r * K, 255, corners=tuple(map(bool, corners)))
        if fill: s.paint(*s.layer((x, y, x + w, y + h), outer), fill)
        if line:
            def ring(d):
                outer(d); q = lw * K
                d.rounded_rectangle((q, q, W - 1 - q, H - 1 - q), max(0, r - lw) * K, 0, corners=tuple(map(bool, corners)))
            s.paint(*s.layer((x, y, x + w, y + h), ring), line)
    def poly(s, pts, col):
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]; x0, y0 = min(xs), min(ys)
        s.paint(*s.layer((x0, y0, max(xs), max(ys)), lambda d: d.polygon([((a - x0) * K, (b - y0) * K) for a, b in pts], 255)), col)
    def stroke(s, pts, w, col):
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]; h = w / 2; x0, y0 = min(xs) - h, min(ys) - h
        def fn(d):
            q = [((a - x0) * K, (b - y0) * K) for a, b in pts]
            d.line(q, 255, int(w * K), joint='curve')
            for a, b in q: d.ellipse((a - h * K, b - h * K, a + h * K, b + h * K), 255)
        s.paint(*s.layer((x0, y0, max(xs) + h, max(ys) + h), fn), col)
    def dot(s, x, y, r, col): s.paint(*s.layer((x - r, y - r, x + r, y + r), lambda d: d.ellipse((0, 0, 2 * r * K - 1, 2 * r * K - 1), 255)), col)
    def save(s, path, meta=None):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        s.im.convert('RGBa').resize((s.w * S, s.h * S), Image.BOX).convert('RGBA').save(path)
        if meta: json.dump(meta, open(path + '.mcmeta', 'w'))

def smooth(pts, n=12):
    "closed Catmull-Rom curve through pts"
    out = []; m = len(pts)
    for i in range(m):
        a, b, c_, d = (pts[(i + j) % m] for j in (-1, 0, 1, 2))
        for k in range(n):
            t = k / n; out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s_) * t * t + (3 * q - p - 3 * r + s_) * t ** 3) for p, q, r, s_ in zip(a, b, c_, d)))
    return out
LAY, OUT = json.load(open(sys.argv[1])), sys.argv[2]
SP = OUT + '/sprites/'
BLUR = {'texture': {'blur': True}}
def nine(w, h, b, stretch=False): return {'gui': {'scaling': {'type': 'nine_slice', 'width': w, 'height': h, 'border': b, 'stretch_inner': stretch}}}

def slot(a, x, y, s=18, fill=COMP, line=LINE): a.rr(x + .5, y + .5, s - 1, s - 1, 3 if s < 20 else 4.5, fill, line)
def arrow(a, x, y, col, w=22, h=15):
    m = y + h / 2; a.stroke([(x + 2, m), (x + w - 3, m)], 2.2, col)
    a.stroke([(x + w - 8, m - 5), (x + w - 3, m), (x + w - 8, m + 5)], 2.2, col)
def plus(a, x, y, col, s=13):
    m = s / 2; a.stroke([(x + m, y + 2), (x + m, y + s - 2)], 2, col); a.stroke([(x + 2, y + m), (x + s - 2, y + m)], 2, col)
def cross(a, x, y, s, col, w=2): a.stroke([(x, y), (x + s, y + s)], w, col); a.stroke([(x + s, y), (x, y + s)], w, col)
def check(a, x, y, s, col, w=2): a.stroke([(x, y + s * .55), (x + s * .36, y + s * .9), (x + s, y + s * .12)], w, col)
def flame(a, x, y, col):
    a.poly([(x + u, y + v) for u, v in smooth([(7.2, .7), (9.2, 3.6), (11.3, 6.6), (11.9, 9.4), (10.3, 12.4), (7, 13.5),
            (3.7, 12.4), (2.1, 9.5), (2.7, 6.6), (3.9, 5), (5.1, 6.5), (6.5, 4.4)])], col)
def well(a, x, y, w, h, r=4, fill=CARD): a.rr(x, y, w, h, r, fill, LINE)
def anvil(a, x, y, col):
    a.poly([(x + 3, y + 7), (x + 27, y + 7), (x + 27, y + 11), (x + 19, y + 15), (x + 19, y + 19), (x + 24, y + 23), (x + 24, y + 25),
            (x + 6, y + 25), (x + 6, y + 23), (x + 11, y + 19), (x + 11, y + 15), (x + 3, y + 11)], col)
    a.stroke([(x + u, y + v) for u, v in ((3, 7), (27, 7), (27, 11), (19, 15), (19, 19), (24, 23), (24, 25), (6, 25), (6, 23), (11, 19), (11, 15), (3, 11), (3, 7))], 1.4, col)

def furnace(a): flame(a, 56, 36, c('#2A343C')); arrow(a, 79, 34, MUTED, 24, 16)
def brewing(a):
    p = c('#2F3A43')
    for q in ([(34, 25), (44, 25), (44, 44), (60, 44)], [(87, 34), (87, 57)], [(82, 34), (82, 44), (64, 44), (64, 50)], [(92, 34), (92, 44), (110, 44), (110, 50)]): a.stroke(q, 2, p)
    a.rr(59, 43, 20, 6, 2.5, CARD, LINE); brew(a, 97, 16, p); bubbles(a, 63, 14, p)
def brew(a, x, y, col): a.stroke([(x + 4.5, y + 1.5), (x + 4.5, y + 25)], 1.8, col); a.stroke([(x + 1.5, y + 22), (x + 4.5, y + 25.5), (x + 7.5, y + 22)], 1.8, col)
def bubbles(a, x, y, col):
    for u, v, r in ((4, 26, 2), (8.5, 21, 1.8), (3.6, 16, 1.7), (8, 11, 1.5), (4.5, 6.5, 1.3), (8, 2.5, 1.1)): a.dot(x + u, y + v, r, col)
def scroll(a, x, y, w, h): a.rr(x, y, w, h, 3, CARD, LINE)
def beacon(a):
    well(a, 7, 5, 107, 96, 5); well(a, 116, 5, 107, 96, 5)
    for x, y, n in ((18, 22, 1), (18, 47, 2), (18, 72, 3), (160, 22, 4)):
        for i in range(n if n < 4 else 4):
            w = 5 + 4 * i; a.rr(x + 11 - w / 2, y + 6 + 4 * i - (n if n < 4 else 4), w, 3, 1, ACCENT_HI if i == 0 else c('#33424E'))
    for i in range(4): a.dot(38.5 + 22 * i, 117, 1.6, c('#33424E'))
def loom(a):
    well(a, 6, 14, 50, 55); well(a, 59, 12, 58, 58, 3); scroll(a, 118, 12, 14, 58); well(a, 141, 8, 20, 40, 3)
EXTRA = {
    'anvil': lambda a: (anvil(a, 17, 7, c('#33424E')), plus(a, 53, 49, MUTED), arrow(a, 102, 47, MUTED)),
    'smithing': lambda a: (anvil(a, 7, 7, c('#33424E')), arrow(a, 68, 49, MUTED)),
    'furnace': furnace, 'blast_furnace': furnace, 'smoker': furnace, 'brewing_stand': brewing, 'beacon': beacon, 'loom': loom,
    'cartography_table': lambda a: (plus(a, 16, 35, MUTED), arrow(a, 38, 34, MUTED), well(a, 66, 12, 68, 68)),
    'crafting_table': lambda a: arrow(a, 90, 35, MUTED),
    'enchanting_table': lambda a: well(a, 59, 13, 110, 59, 4),
    'grindstone': lambda a: (well(a, 34, 14, 46, 47), arrow(a, 95, 34, MUTED)),
    'stonecutter': lambda a: (well(a, 51, 14, 66, 56, 3), scroll(a, 118, 14, 14, 56)),
    'villager': lambda a: (well(a, 4, 17, 90, 142, 3), scroll(a, 93.5, 17, 7.5, 142), arrow(a, 186, 38, MUTED)),
    'horse': lambda a: well(a, 25, 17, 54, 54), 'nautilus': lambda a: well(a, 25, 17, 54, 54),
    'inventory': lambda a: (well(a, 25.5, 7.5, 50, 71), arrow(a, 135, 29, MUTED, 16, 13)),
    'creative_inventory/tab_inventory': lambda a: (well(a, 72, 5.5, 34, 44), slot(a, 172, 111, 18, c('#3A1E26'), (255, 68, 68, 90)), cross(a, 177.5, 116.5, 7, RED, 1.8)),
    'creative_inventory/tab_items': lambda a: scroll(a, 174, 17, 14, 112),
    'creative_inventory/tab_item_search': lambda a: (scroll(a, 174, 17, 14, 112), a.rr(80, 4, 90, 12, 3, COMP, LINE)),
    'crafter': lambda a: ([slot(a, 25 + 18 * i, 16 + 18 * j) for i in range(3) for j in range(3)], slot(a, 129, 30, 26)),
}
LAY['brewing_stand']['slots'] += [s for s in ([78, 57, 18], [101, 50, 18]) if s not in LAY['brewing_stand']['slots']]
for name, l in LAY.items():
    a = Art(*l['size']); x0, y0, x1, y1 = l['panel']
    a.rr(x0, y0, x1 - x0, y1 - y0, 7, PAGE, LINE2)
    fn = EXTRA.get(name); wells_first = name in ('loom', 'grindstone', 'villager')
    if fn and wells_first: fn(a)
    for x, y, s in l['slots']: slot(a, x, y, s)
    if fn and not wells_first: fn(a)
    a.save(f'{OUT}/container/{name}.png', BLUR)

# recipe book
a = Art(256, 256); a.rr(1, 1, 147, 166, 7, PAGE, LINE2);
a.stroke([(20.6, 20.6), (22.8, 22.8)], 1.3, MUTED); a.rr(14.5, 14.5, 7, 7, 3.5, None, MUTED, 1.2); a.save(OUT + '/recipe_book.png', BLUR)

def scale(n): global S, K; S, K = n, n * SS
def sprite(path, w, h, fn, meta=None): scale(SPRITE); a = Art(w, h); fn(a); a.save(SP + path + '.png', meta); scale(SHEET)
def box(w, h, r, fill, line=None, inset=0, lw=1): return lambda a: a.rr(inset, inset, w - 2 * inset, h - 2 * inset, r, fill, line, lw)
def seq(*f): return lambda a: [g(a) for g in f]
HOV = c('#24304A'); SEL = ACCENT; OFF = c('#141A20')

C = 'container/'
sprite(C + 'slot', 18, 18, lambda a: slot(a, 0, 0))
# Highlights keep the vanilla nine-slice size: 24x24 around an 18x18 slot
sprite(C + 'slot_highlight_back', 24, 24, lambda a: a.rr(3.5, 3.5, 17, 17, 3, ACCENT[:3] + (90,)), nine(24, 24, 4))
sprite(C + 'slot_highlight_front', 24, 24, lambda a: a.rr(3.5, 3.5, 17, 17, 3, None, ACCENT_HI), nine(24, 24, 4))
sprite(C + 'bundle/slot_background', 24, 24, box(24, 24, 3, COMP, LINE, 1), nine(24, 24, 4))
sprite(C + 'bundle/slot_highlight_back', 24, 24, box(24, 24, 3, ACCENT[:3] + (110,), None, 1), nine(24, 24, 4))
sprite(C + 'bundle/slot_highlight_front', 24, 24, box(24, 24, 3, None, ACCENT_HI, 1), nine(24, 24, 4))

for i in range(1, 8):
    for sel in (True, False):
        n = 'selected' if sel else 'unselected'
        f, ln = (ACCENT, (255, 255, 255, 50)) if sel else (PAGE, LINE2)
        sprite(f'{C}creative_inventory/tab_top_{n}_{i}', 26, 32, lambda a: a.rr(1, 3, 24, 24, 5, f, ln))
        sprite(f'{C}creative_inventory/tab_bottom_{n}_{i}', 26, 32, lambda a: a.rr(1, 5, 24, 24, 5, f, ln))
for t in ('creative_inventory', 'loom', 'stonecutter'):
    sprite(f'{C}{t}/scroller', 12, 15, box(12, 15, 3, ACCENT, None, .5))
    sprite(f'{C}{t}/scroller_disabled', 12, 15, box(12, 15, 3, c('#2A343C'), None, .5))
sprite(C + 'villager/scroller', 6, 27, box(6, 27, 2, ACCENT, None, .5))
sprite(C + 'villager/scroller_disabled', 6, 27, box(6, 27, 2, c('#2A343C'), None, .5))

for t in ('furnace', 'blast_furnace', 'smoker'):
    sprite(f'{C}{t}/burn_progress', 24, 16, lambda a: arrow(a, 0, 0, ACCENT_HI, 24, 16))
    sprite(f'{C}{t}/lit_progress', 14, 14, lambda a: flame(a, 0, 0, AMBER))
sprite(C + 'brewing_stand/brew_progress', 9, 28, lambda a: brew(a, 0, 0, ACCENT_HI))
sprite(C + 'brewing_stand/bubbles', 12, 29, lambda a: bubbles(a, 0, 0, TEXT))
sprite(C + 'brewing_stand/fuel_length', 18, 4, box(18, 4, 1.5, AMBER))
for t in ('anvil', 'cartography_table', 'grindstone', 'smithing', 'villager'):
    sprite(f"{C}{t}/{'out_of_stock' if t == 'villager' else 'error'}", 28, 21, lambda a: (a.rr(3, 0, 23, 21, 4, c('#151C22')), cross(a, 9.5, 5.5, 10, RED, 2.4)))
sprite(C + 'loom/error', 26, 26, lambda a: cross(a, 7, 7, 12, RED, 2.4))
sprite(C + 'anvil/text_field', 110, 16, box(110, 16, 4, COMP, ACCENT))
sprite(C + 'anvil/text_field_disabled', 110, 16, box(110, 16, 4, OFF, LINE))
for n, f, l in (('button', COMP, LINE), ('button_disabled', OFF, LINE), ('button_highlighted', HOV, ACCENT_HI), ('button_selected', SEL, ACCENT_HI)):
    sprite(C + 'beacon/' + n, 22, 22, box(22, 22, 5, f, l))
sprite(C + 'beacon/confirm', 18, 18, lambda a: check(a, 4, 4, 10, GREEN[:3] + (255,), 2.4))
sprite(C + 'beacon/cancel', 18, 18, lambda a: cross(a, 4.5, 4.5, 9, RED, 2.4))
for n, f, l in (('', COMP, LINE), ('_highlighted', HOV, ACCENT_HI), ('_disabled', OFF, LINE)):
    sprite(C + 'enchanting_table/enchantment_slot' + n, 108, 19, box(108, 19, 4, f, l, .25))
for n, f, l in (('', COMP, LINE), ('_highlighted', HOV, ACCENT_HI), ('_selected', SEL, ACCENT_HI)):
    sprite(C + 'stonecutter/recipe' + n, 16, 18, box(16, 18, 3, f, l, .25))
    sprite(C + 'loom/pattern' + n, 14, 14, box(14, 14, 2.5, f, l, .25))
sprite(C + 'crafter/disabled_slot', 18, 18, lambda a: (slot(a, 0, 0, 18, OFF, LINE), cross(a, 6, 6, 6, MUTED, 1.4)))
sprite(C + 'horse/chest_slots', 90, 54, lambda a: [slot(a, 18 * i, 18 * j) for i in range(5) for j in range(3)])
sprite(C + 'villager/trade_arrow', 10, 9, lambda a: arrow(a, -1.5, -.5, TEXT, 12, 10) if 0 else (a.stroke([(1, 4.5), (8, 4.5)], 1.4, TEXT), a.stroke([(5.5, 2), (8.2, 4.5), (5.5, 7)], 1.4, TEXT)))
sprite(C + 'villager/trade_arrow_out_of_stock', 10, 9, lambda a: cross(a, 2, 1.5, 6, RED, 1.5))
sprite(C + 'villager/experience_bar_background', 102, 5, box(102, 5, 2.4, c('#2A343C')))
sprite(C + 'villager/experience_bar_current', 102, 5, box(102, 5, 2.4, ACCENT))
sprite(C + 'villager/experience_bar_result', 102, 5, box(102, 5, 2.4, TEXT))
for n in ('', '_ambient'):
    sprite(C + 'inventory/effect_background' + n, 32, 32, box(32, 32, 6, PAGE, ACCENT_HI if n else LINE2), nine(32, 32, 7))

R = 'recipe_book/'
def book(col):
    def f(a):
        a.rr(4.5, 3.5, 11, 11, 2, None, col, 1.4); a.stroke([(8, 4), (8, 14)], 1.2, col); a.stroke([(10.6, 7), (12.8, 7)], 1.2, col)
    return f
sprite(R + 'button', 20, 18, seq(box(20, 18, 4, COMP, LINE), book(TEXT)))
sprite(R + 'button_highlighted', 20, 18, seq(box(20, 18, 4, ACCENT, ACCENT_HI), book(c('#FFFFFF'))))
def grid(n, col):
    def f(a):
        if n == 3: [a.rr(4.5 + 5.2 * i, 4.5 + 5.2 * j, 4.6, 4.6, 1, col) for i in range(3) for j in range(3)]
        else: a.rr(7.5, 7.5, 9, 9, 2, col)
    return f
for t, n in (('crafting', 3), ('furnace', 1)):
    for s, f, l, g in (('', COMP, LINE, c('#2F3A43')), ('_highlighted', HOV, ACCENT_HI, c('#3A4C7A')), ('_disabled', c('#2A1A20'), (255, 68, 68, 90), c('#4A2A32')), ('_disabled_highlighted', c('#3A2028'), RED, c('#5E343E'))):
        sprite(f'{R}{t}_overlay{s}', 24, 24, seq(box(24, 24, 4, f, l), grid(n, g)))
# The recipe filter is a OneClient style switch
for t in ('', 'furnace_'):
    for on in (True, False):
        for hov in (True, False):
            def f(a):
                a.rr(1, 1.5, 24, 13, 6.5, ACCENT if on else c('#2A343C'), ACCENT_HI if hov else LINE)
                a.dot(18.5 if on else 7.5, 8, 4.4, c('#FFFFFF') if on else c('#9AA0B5'))
            sprite(f"{R}{t}filter_{'enabled' if on else 'disabled'}{'_highlighted' if hov else ''}", 26, 16, f)
sprite(R + 'overlay_recipe', 32, 32, box(32, 32, 6, c('#11171C', 250), LINE2), nine(32, 32, 7))
for d, x in (('backward', (8.5, 3.5)), ('forward', (3.5, 8.5))):
    for s, col in (('', TEXT), ('_highlighted', ACCENT_HI)):
        sprite(f'{R}page_{d}{s}', 12, 17, lambda a: a.stroke([(x[0], 3.5), (x[1], 8.5), (x[0], 13.5)], 2, col))
for s, f, l in (('craftable', COMP, LINE2), ('uncraftable', c('#2A1A20'), (255, 68, 68, 110))):
    sprite(R + 'slot_' + s, 25, 25, box(25, 25, 4.5, f, l, .5))
    sprite(R + 'slot_many_' + s, 25, 25, seq(box(25, 25, 4.5, f, l, .5), lambda a: [a.dot(17 + 2.4 * i, 21, .8, TEXT) for i in range(3)]))
sprite(R + 'slot_highlight_back', 25, 25, box(25, 25, 4.5, ACCENT[:3] + (90,), None, .5))
sprite(R + 'slot_highlight_front', 25, 25, box(25, 25, 4.5, None, ACCENT_HI, .5))
sprite(R + 'tab', 35, 27, lambda a: a.rr(3, 1.5, 26, 24, 5, PAGE, LINE2))
sprite(R + 'tab_selected', 35, 27, lambda a: a.rr(3, 1.5, 26, 24, 5, ACCENT, (255, 255, 255, 50)))

# tooltips: nine-slice with a 9-10px transparent margin around the visible box; the flat middle is stretched
sprite('tooltip/background', 40, 40, lambda a: a.rr(8, 8, 24, 24, 4, c('#11171C', 244)), nine(40, 40, 13, True))
sprite('tooltip/frame', 40, 40, lambda a: a.rr(8, 8, 24, 24, 4, None, LINE2), nine(40, 40, 13, True))

# The advancements title shares its colour with container titles, so its window has to be dark too
a = Art(256, 256); a.rr(0, 0, 252, 140, 7, PAGE[:3] + (255,), LINE2)
a.im.paste((0, 0, 0, 0), (9 * K, 18 * K, 243 * K, 131 * K)); a.save(OUT + '/advancements/window.png', BLUR)
for side, names, w, h, r in (('above', ('left', 'middle', 'right'), 28, 32, (2, 4, 24, 23.5)), ('below', ('left', 'middle', 'right'), 28, 32, (2, 4.5, 24, 23.5)),
                             ('left', ('top', 'middle', 'bottom'), 32, 28, (4, 2, 23.5, 24)), ('right', ('top', 'middle', 'bottom'), 32, 28, (4.5, 2, 23.5, 24))):
    for n in names:
        for sel in (True, False):
            sprite(f"advancements/tab_{side}_{n}{'_selected' if sel else ''}", w, h, lambda a: a.rr(*r, 5, ACCENT if sel else PAGE, (255, 255, 255, 50) if sel else LINE2))
scale(SPRITE); a = Art(32, 32); a.rr(0, 0, 32, 32, 7, PAGE[:3] + (255,), LINE2)
for i in range(3):
    for j in range(3): a.rr(5 + 7.6 * i, 5 + 7.6 * j, 6.8, 6.8, 1.8, ACCENT if (i, j) == (1, 1) else c('#24303A'))
a.save(OUT.split('/assets/')[0] + '/pack.png')
