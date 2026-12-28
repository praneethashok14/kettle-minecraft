"""Builds the Kettle Skies resource pack. Usage: python3 build.py <raw dir from ./skies> <face size> <output zip>"""
import sys, zipfile, io, json
import numpy as np
from PIL import Image

raw, S, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
rng = np.random.default_rng(26)
SKY = 'assets/minecraft/optifine/sky/world%d/'
CEL = 'assets/minecraft/textures/environment/'

def png(a):
    b = io.BytesIO(); Image.fromarray(a).save(b, 'PNG'); return b.getvalue()

def sheet(name, size, ch):
    a = np.fromfile(f'{raw}/{name}', np.uint8).reshape(size*2, size*3, ch)
    if ch == 4:   # one flat colour where nothing shows, so the file stays small
        empty = a[..., 3] == 0
        a[empty, :3] = a[(a[..., 3] > 0) & (a[..., 3] < 24)][:, :3].mean(0).astype(np.uint8)
    return a

def to8(a):  # dithered, so soft glows don't show rings
    return np.clip(np.floor(a*255 + .5 + (rng.random(a.shape) - rng.random(a.shape))*.5*(a > .002)), 0, 255).astype(np.uint8)

MILKY = np.array([np.sin(np.radians(50))*.6, np.cos(np.radians(50)), np.sin(np.radians(50))*.8])   # its axis, same as in skies.cpp

def stars(size, n, tints, band=None, groups=6, backdrop=None, steady=.3):
    """A dust of faint stars and a few bright ones with a glow. Returns the steady picture and one picture per twinkle group.
    Every star keeps a little steady light and sits in two groups, so its brightness follows two unrelated rhythms."""
    imgs = [np.zeros((size*2, size*3, 3), np.float32) for _ in range(groups+1)]
    if backdrop is not None: imgs[0] += backdrop
    d = rng.normal(size=(n, 3))
    if band is not None:
        b = rng.random(n) < .5
        d[b] -= np.outer(d[b] @ band, band)*rng.uniform(.75, 1, b.sum())[:, None]
    mag = .07 + .93*rng.random(n)**14
    tint = np.array(tints)[rng.integers(0, len(tints), n)]
    for v, m, t in zip(d, mag, tint):
        x, y, z = v/np.abs(v).max(); i = np.argmax(np.abs(v)); neg = v[i] < 0
        f, a, b = {(1, True): (0, x, z), (1, False): (1, x, -z), (2, False): (2, -x, -y),
                   (0, True): (3, -z, -y), (2, True): (4, x, -y), (0, False): (5, z, -y)}[(int(i), bool(neg))]
        px, py = (a+1)/2*size, (b+1)/2*size; r = .62 + .75*m
        x0, x1, y0, y1 = int(max(px-9, 0)), int(min(px+10, size)), int(max(py-9, 0)), int(min(py+10, size))
        if x0 >= x1 or y0 >= y1: continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        g = np.exp(-((xx+.5-px)**2 + (yy+.5-py)**2)/(2*r*r))[..., None]*t*m
        if m > .55: g += np.exp(-np.hypot(xx+.5-px, yy+.5-py)/(2.2*m))[..., None]*t*(m-.55)*.55   # glow
        at = np.s_[f//3*size+y0:f//3*size+y1, f % 3*size+x0:f % 3*size+x1]
        if groups:
            imgs[0][at] += g*steady
            for k in rng.choice(groups, 2, replace=False): imgs[k+1][at] += g*(1.15-steady)*.6
        else: imgs[0][at] += g
    return [np.clip(i*255 + .5, 0, 255).astype(np.uint8) for i in imgs]

def twinkles(start, minutes, gap):
    """Fade times for one group of stars. A sky pack has no animation, but a layer can fade at set times of day,
    so the same picture is listed once per blink. One minute on this clock lasts 0.83 seconds."""
    t, out = start + rng.integers(0, 4), []
    while True:
        up, hold, down = rng.integers(1, 3), 1, rng.integers(1, 3)
        times = np.cumsum([t, up, hold, down])
        if times[-1] >= start + minutes: return out
        out.append(tuple('%d:%02d' % (m//60 % 24, m % 60) for m in times))
        t = times[-1] + rng.integers(*gap)

def noise(p, seed):
    g = np.random.default_rng(seed).random((32, 32, 32)); i = np.floor(p).astype(int); f = p - i; f = f*f*f*(f*(f*6-15)+10); r = 0
    for c in np.ndindex(2, 2, 2):
        w = np.prod(np.where(np.array(c), f, 1-f), axis=-1); j = (i+c) % 32; r = r + w*g[j[..., 0], j[..., 1], j[..., 2]]
    return r

def fbm(p, seed, octaves=6): return sum(noise(p*2.03**o + 7.7*o, seed+o)*.5**(o+1) for o in range(octaves))/(1-.5**octaves)

def directions(size):
    """Which way each pixel of a cube sheet looks."""
    c = (np.arange(size)+.5)/size*2-1; a, b = np.meshgrid(c, c); o = np.ones_like(a)
    faces = [np.stack(f, -1) for f in ((a, -o, b), (a, o, -b), (-a, -b, o), (-o, -b, -a), (a, -b, -o), (o, -b, a))]
    d = np.concatenate([np.concatenate(faces[:3], 1), np.concatenate(faces[3:], 1)], 0)
    return d/np.linalg.norm(d, axis=-1, keepdims=True)

def end_sky(size):
    """A dim violet nebula with a hint of teal, fading to the End's own fog colour at the horizon."""
    d = directions(size)
    warp = np.stack([fbm(d*1.7+20, s, 4) for s in (1, 11, 21)], -1)
    n = fbm(d*2.1 + warp*2.2 + 9, 31); m = fbm(d*3.4 + warp*1.6 + 15, 51); dust = fbm(d*4.5 + warp*3 + 12, 71)
    glow = np.clip((n-.44)*3.2, 0, 1)**1.6; teal = np.clip((m-.52)*3.4, 0, 1)**1.8; dark = 1 - .75*np.clip((dust-.5)*4, 0, 1)
    col = np.array([.022, .016, .034]) + (glow*dark)[..., None]*np.array([.30, .13, .42]) + (teal*dark*(.3+glow))[..., None]*np.array([.04, .22, .25])
    h = np.exp(-(d[..., 1]/.16)**2)[..., None]*.75
    return to8(col*(1-h) + h*np.array([.094, .075, .094])).astype(np.float32)/255

def disc(size, radius, colour, glow, glow_colour):
    c = np.linspace(-1, 1, size); r = np.hypot(*np.meshgrid(c, c))
    body = np.clip((radius - r)*size/2/1.6 + .5, 0, 1)[..., None]
    fall = np.clip(1 - r, 0, 1)
    halo = (glow*fall**2*np.exp(-np.maximum(r-radius, 0)*4.2))[..., None]
    return np.maximum(body*colour, 0) + (1-body)*halo*glow_colour

def moon(phase):
    n = 256; c = (np.arange(n)+.5)/n*2-1; x, y = np.meshgrid(c, c); R = .30; r = np.hypot(x, y)
    z = np.sqrt(np.clip(1 - (r/R)**2, 0, 1)); nx, ny = x/R, y/R
    base = np.full((n, n), .90); g = np.random.default_rng(7)
    for mx, my, mr, k in [(-.35, -.3, .34, .2), (.18, -.42, .26, .17), (.32, -.02, .3, .16), (-.45, .15, .36, .17), (-.1, .42, .24, .11), (.6, -.3, .14, .16)]:
        base -= k*np.exp(-(((nx-mx)**2+(ny-my)**2)/(mr*mr))**1.4)
    for _ in range(60):
        a, q, s = g.uniform(0, 6.28), g.uniform(0, .95), g.uniform(.02, .07); t = np.hypot(nx-q*np.cos(a), ny-q*np.sin(a))/s
        base += .05*np.exp(-(t-1)**2*4) - .04*np.exp(-t*t*2)
    ang = 2*np.pi*phase/8                    # 0 = full
    lit = np.clip((nx*np.sin(ang) + z*np.cos(ang))*3.2 + .1, 0, 1)
    body = np.clip((R-r)*n/2/1.5+.5, 0, 1)
    full = (1+np.cos(ang))/2
    halo = (.05+.22*full)*np.clip(1-r, 0, 1)**2*np.exp(-np.maximum(r-R, 0)*5)
    a = body*(base*(.03+.97*lit)) + (1-body)*halo
    return a[..., None]*np.array([.97, .98, 1.0])

files = {}
times = {  # startFadeIn, endFadeIn, startFadeOut, endFadeOut
    'day': ('5:00', '5:30', '18:15', '18:30'), 'sunset': ('17:00', '18:10', '19:40', '19:50'),
    'night': ('18:50', '19:40', '5:00', '5:10'), 'sunrise': ('4:10', '5:00', '5:50', '7:00')}
layers = []
for n in ('day', 'sunset', 'night', 'sunrise'): layers.append((n+'_sky', sheet(n+'_sky', S//2, 3), 'alpha', times[n], 'rotate=false'))
def twinkling(name, pics, start, minutes, gap, extra):
    """The blinking groups as layers; repeats share one picture, so img is None from the second one on."""
    for k, pic in enumerate(pics):
        for j, t in enumerate(twinkles(start, minutes, gap)): yield (f'{name}_{k}', None if j else pic, 'add', t, extra)

turn = 'rotate=true\nspeed=0.25\naxis=0.0 1.0 0.0\nweather=clear rain thunder'
base, *blink = stars(S, 11000, [[1, .86, .74], [1, .96, .9], [.8, .88, 1], [.92, .95, 1]], MILKY, backdrop=sheet('milkyway', S, 3).astype(np.float32)/255)
layers.append(('stars', base, 'add', ('19:00', '20:10', '4:00', '4:50'), turn))
layers += twinkling('twinkle', blink, 19*60+30, 550, (1, 4), turn)
# aurora: fixed curtains in the north, and loose ones that turn slowly so the rays shimmer as they slide past each other
for n, turn in (('aurora_north', 'rotate=false'), ('aurora_drift', 'rotate=true\nspeed=0.5\naxis=0.0 1.0 0.0')):
    layers.append((n, sheet(n, S*3//4, 3), 'add', ('19:00', '20:00', '4:10', '5:00'), turn + '\nweather=clear rain thunder'))
# two cloud layers that turn at different speeds, so the near clouds slide past the high ones
for n in ('day', 'sunset', 'night', 'sunrise'): layers.append((n+'_high', sheet(n+'_high', S*3//4, 4), 'alpha', times[n], 'rotate=true\nspeed=0.5\naxis=0.0 1.0 0.0'))
for n in ('day', 'sunset', 'night', 'sunrise'): layers.append((n+'_clouds', sheet(n+'_clouds', S, 4), 'alpha', times[n], 'rotate=true\nspeed=1\naxis=0.0 1.0 0.0'))
layers.append(('rain', sheet('rain', S//2, 3), 'multiply', None, 'rotate=true\nspeed=1\naxis=0.0 1.0 0.0\nweather=rain thunder'))
# the galaxy again, in front of clouds and rain, so it always shows
for n, t in (('night', ('19:00', '20:00', '4:10', '5:00')), ('day', ('4:10', '5:00', '19:00', '20:00'))):
    layers.append(('galaxy_'+n, sheet('galaxy_'+n, S*3//4, 4), 'alpha', t, 'rotate=true\nspeed=0.25\naxis=0.0 1.0 0.0\nweather=clear rain thunder'))
# the End: its clock runs too, so its stars twinkle all day long
still = 'rotate=false\nweather=clear rain thunder'
base, *blink = stars(S*3//4, 6500, [[1, .9, 1], [.86, .8, 1], [.78, .95, 1], [1, 1, 1]], groups=5)
end = [('sky', to8(end_sky(S//2)), 'alpha', None, still), ('stars', base, 'add', None, still)]
end += twinkling('twinkle', blink, 0, 1440, (1, 5), still)
# the Nether has no clock at all, so a sky pack can only put steady stars there. Skyboxify leaves the Nether sky black
# overhead, so the smoke colour of each biome goes behind the stars (dimmed a little, as the game does)
up = directions(128)[..., 1]; veil = np.clip((up-.15)/.45, 0, 1); veil = to8(veil*veil*(3-2*veil))
def smoke(colour): return np.dstack([np.full(veil.shape, int(int(colour[i:i+2], 16)*.85), np.uint8) for i in (0, 2, 4)] + [veil])
nether = [(n, smoke(c), 'alpha', None, f'rotate=false\nbiomes=minecraft:{n}\nweather=clear rain thunder') for n, c in (
    ('nether_wastes', '330808'), ('crimson_forest', '330303'), ('warped_forest', '1a051a'), ('soul_sand_valley', '1b4745'), ('basalt_deltas', '685f70'))]
nether.append(('stars', stars(S*3//4, 3000, [[1, .72, .5], [1, .55, .4], [1, .86, .7]], groups=0)[0], 'add', None, still))
for world, group in ((0, layers), (1, end), (-1, nether)):
    for i, (name, img, blend, t, extra) in enumerate(group, 1):
        if img is not None: files[f'{SKY % world}{name}.png'] = png(img)
        p = f'source=./{name}.png\nblend={blend}\n'
        if t: p += 'startFadeIn=%s\nendFadeIn=%s\nstartFadeOut=%s\nendFadeOut=%s\n' % t
        files[f'{SKY % world}sky{i}.properties'] = p + extra + '\n' + ('' if 'weather' in extra else 'weather=clear\n')

sun = to8(disc(512, .20, np.array([1, .985, .93]), .62, np.array([1, .86, .62])))
files[CEL+'celestial/sun.png'] = png(sun)
for i, n in enumerate(['full_moon', 'waning_gibbous', 'third_quarter', 'waning_crescent', 'new_moon', 'waxing_crescent', 'first_quarter', 'waxing_gibbous']):
    files[f'{CEL}celestial/moon/{n}.png'] = png(to8(moon(i)))
files[CEL+'clouds.png'] = png(np.zeros((256, 256, 4), np.uint8))   # hides the blocky clouds
files['pack.mcmeta'] = json.dumps({'pack': {'description': 'Kettle Skies: soft, realistic skies (v1.1)', 'pack_format': 104, 'min_format': 75, 'max_format': 1000}}, indent=2)
s, c = sheet('sunset_sky', S//2, 3), sheet('sunset_clouds', S, 4)
face = Image.fromarray(s[S//2:, :S//2]).resize((S, S), Image.BICUBIC)
# the clouds sit a quarter turn away from the sky at sunset, so the north cloud face goes over the west sky face
over = Image.fromarray(c[S:, S:S*2]); face.paste(over, (0, 0), over)
files['pack.png'] = png(np.asarray(face.crop((S//8, 0, S*5//8, S//2)).resize((256, 256), Image.LANCZOS)))
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for k in sorted(files): z.writestr(k, files[k])
print({'/'.join(k.split('/')[-2:]): len(v)//1024 for k, v in files.items() if k.endswith('.png')}, 'KB')
