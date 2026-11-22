# paints the stone. python3 art/stone.py
import numpy as np, os
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tex")
os.makedirs(OUT, exist_ok=True)
PX = 24

def hexes(s): return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float)
STONE = hexes("05030f 0a0820 100c2b 191536 242046 302d58 3f4167 525679 70769c")
WARM = hexes("0a0616 1a0f22 2b1728 45232e 5d3237")
MOSS = hexes("0b1a1c 14302a 1f4a30 33683a 4f8a45")
WOOD = hexes("07050f 120c1b 1d1322 2c1b29 3d2630 52343a")
IRON = hexes("04040c 0b0b1a 161829 262b40 3d455e 606b86")

def blur(a, r):
    k = int(r * 3) + 1; x = np.arange(-k, k + 1); g = np.exp(-x * x / (2 * r * r)); g /= g.sum()
    for ax in (0, 1):
        p = [(k, k) if i == ax else (0, 0) for i in range(2)]
        a = np.apply_along_axis(lambda v: np.convolve(v, g, "valid"), ax, np.pad(a, p, mode="wrap"))
    return a
def fuzz(rng, h, w, r):
    a = blur(rng.standard_normal((h, w)), r); return a / a.std()

def blocks(rng, w, h, rows, wide, gap=1, round_=2.2, drift=True):
    owner = np.zeros((h, w), int); edge = np.zeros((h, w)); n = 0
    y = 0; hs = []
    while y < h:
        r = int(rows * rng.uniform(.82, 1.2)); r = min(r, h - y)
        if h - y - r < rows * .5: r = h - y
        hs.append((y, r)); y += r
    for i, (y0, r) in enumerate(hs):
        x = int(rng.integers(0, wide)) if drift else 0; start = x; cuts = []
        while x < start + w:
            s = int(wide * rng.uniform(.62, 1.5)); cuts.append((x, s)); x += s
        for j, (x0, s) in enumerate(cuts):
            if j == len(cuts) - 1: s = start + w - x0
            if s < wide * .35 and j: 
                continue
            if j == len(cuts) - 2 and start + w - cuts[-1][0] < wide * .35: s += start + w - cuts[-1][0]
            n += 1
            yy, xx = np.mgrid[0:r, 0:s]
            wob = rng.integers(-1, 2, 4)
            dx = np.minimum(xx, s - 1 - xx).astype(float); dy = np.minimum(yy, r - 1 - yy).astype(float)
            cr = rng.uniform(1.0, round_ * 1.6)
            d = np.minimum(dx, dy)
            corner = np.hypot(np.maximum(cr - dx, 0), np.maximum(cr - dy, 0))
            d = np.where((dx < cr) & (dy < cr), cr - corner, d)
            owner[y0:y0 + r, (np.arange(x0, x0 + s)) % w] = n
            edge[y0:y0 + r, (np.arange(x0, x0 + s)) % w] = d
    return owner, edge, n

def ramp(v, pal): return pal[np.clip(np.round(v), 0, len(pal) - 1).astype(int)]

def stone(name, seed, w, h, rows, wide, light=3.6, moss=0., gap=1.0, wet=0.):
    rng = np.random.default_rng(seed)
    own, edge, n = blocks(rng, w, h, rows, wide)
    tone = rng.uniform(-.9, .8, n + 1)[own]; warm = (rng.random(n + 1) < .05)[own]
    grain = fuzz(rng, h, w, .7) * .34 + fuzz(rng, h, w, 2.2) * .42 + fuzz(rng, h, w, 6) * .25
    hgt = np.clip(edge - gap + .4, 0, 3.2) / 3.2
    hgt = np.sqrt(hgt) + grain * .1
    # cracks wander across some blocks
    for _ in range(int(w * h / 1500)):
        x, y = rng.integers(0, w), rng.integers(0, h); me = own[y, x]; a = rng.uniform(0, 6.28)
        for _ in range(rng.integers(6, 20)):
            a += rng.normal(0, .5); x2, y2 = int(round(x + np.cos(a))) % w, int(round(y + np.sin(a))) % h
            x, y = x2, y2
            if own[y, x] != me: break
            hgt[y, x] -= .55; grain[y, x] -= 1.6
    # bites out of the corners
    for _ in range(int(w * h / 420)):
        x, y = rng.integers(0, w), rng.integers(0, h)
        if edge[y, x] < 2.2 and edge[y, x] > .5:
            hgt[y, x] -= .4; grain[y, x] -= 1.1; hgt[y, (x + 1) % w] -= .3
    gy = np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0); gx = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)
    v = light + tone + grain * .95 + np.clip(gy, -1, 1) * 1.15 + np.clip(gx, -1, 1) * .5
    v += (rng.random((h, w)) < .035) * rng.choice([-1.3, 1.5], (h, w))
    joint = edge < gap
    v = np.where(joint, .1 + (rng.random((h, w)) < .14) * .8, v)
    img = ramp(v, STONE); img = np.where(warm[..., None] & ~joint[..., None], ramp(v * .55 + .4, WARM) * .6 + img * .4, img)
    if moss:
        m = fuzz(rng, h, w, 4) + fuzz(rng, h, w, 1) * .5 + np.linspace(-1.2, 1.4, h)[:, None] * 1.2 + joint * .5
        on = m > 2.2 - moss
        img = np.where(on[..., None], ramp(1.6 + grain * 1.2 + (m - 2) * .5, MOSS), img); hgt = np.where(on, hgt + .25, hgt)
    put(name, img, hgt, 2.1)

def put(name, img, hgt, k=2.0, alpha=None):
    a = np.clip(img, 0, 255).astype(np.uint8)
    if alpha is not None: a = np.dstack([a, (alpha * 255).astype(np.uint8)])
    Image.fromarray(a).save(os.path.join(OUT, name + ".png"))
    gx = (np.roll(hgt, 1, 1) - np.roll(hgt, -1, 1)) * k; gy = (np.roll(hgt, 1, 0) - np.roll(hgt, -1, 0)) * k
    nn = np.dstack([gx, -gy, np.ones_like(gx)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    Image.fromarray(((nn * .5 + .5) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_n.png"))

stone("wall", 3, 192, 144, 24, 30)
stone("wall_low", 9, 192, 96, 24, 30, moss=.9)
stone("big", 12, 144, 144, 36, 52, light=4.0)
stone("floor", 5, 192, 192, 24, 40, light=4.4, gap=.9)
stone("trim", 21, 192, 24, 24, 44, light=4.9)
stone("pillar", 8, 48, 144, 24, 48, light=4.3)
stone("cobble", 17, 144, 144, 15, 17, light=3.7, moss=.35)

# single things
def plank(name, seed, w, h, n, iron=True):
    rng = np.random.default_rng(seed); g = fuzz(rng, h, w, 1) * .3
    st = fuzz(rng, h, w, .6); k = np.ones(9) / 9
    st = np.apply_along_axis(lambda v: np.convolve(np.r_[v[-4:], v, v[:4]], k, "valid"), 0, st) * 1.6
    pw = w / n; x = np.arange(w); d = np.minimum(x % pw, pw - 1 - x % pw); hgt = np.tile(np.clip(d, 0, 2) / 2, (h, 1)) + st * .12
    tone = rng.uniform(-.5, .5, n)[(x // pw).astype(int).clip(0, n - 1)]
    v = 2.2 + g + st * .8 + tone + np.where(d < 1, -2, 0) + np.where(d == 1, .7, 0)
    img = ramp(v, WOOD)
    if iron:
        for y0 in (int(h * .16), int(h * .78)):
            for yy in range(y0, y0 + 7):
                e = 1.4 if yy == y0 else (-.8 if yy == y0 + 6 else 0); img[yy] = ramp(2.3 + e + g[yy], IRON); hgt[yy] = 1.5
            for xx in range(6, w, 14): img[y0 + 2:y0 + 5, xx:xx + 3] = IRON[5]; img[y0 + 4, xx:xx + 3] = IRON[1]
    put(name, img, hgt, 1.6)
plank("door", 4, 72, 96, 6); plank("plank", 6, 96, 96, 5, False)
def metal(name, seed, w, h):
    rng = np.random.default_rng(seed); g = fuzz(rng, h, w, 1) * .4 + fuzz(rng, h, w, 4) * .5
    img = ramp(2.2 + g, IRON); rust = fuzz(rng, h, w, 3) > 1.1; img = np.where(rust[..., None], ramp(3 + g, WARM), img); put(name, img, g * .2, 1.2)
metal("iron", 2, 48, 48)
def moss(name, seed, w, h):
    rng = np.random.default_rng(seed); top = fuzz(rng, 1, w, 3)[0] * 3 + fuzz(rng, 1, w, 1)[0] * 1.6 + h * .5
    y = np.arange(h)[:, None]; on = (h - y) < top; g = fuzz(rng, h, w, 1.1)
    v = 1.8 + g * 1.1 + np.where((h - y) > top - 2, 1.2, -.2); put(name, ramp(v, MOSS), g * .3, 1, (on & (fuzz(rng, h, w, .8) > -1.5)).astype(float))
moss("moss", 3, 96, 16)
