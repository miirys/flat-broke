# draws everyone. python3 art/folk.py
# shapes on a pixel grid, lit from the top left, then a dark line round the lot
import numpy as np, os, math
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sprites")
os.makedirs(OUT, exist_ok=True)
def ramp(s): return [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in s.split()]
BONE = ramp("2a1f33 4d3d4f 86715f b8a583 e0d3ad f6efd2")
RAG = ramp("170f24 2b1a38 45284c 633a5c")
RUST = ramp("1c0f1a 3a1c22 6b3127 a3512f d08a4a")
IRON = ramp("0c0c1c 1d2036 343b57 58648a 8c9cc0 c9d6ea")
WOOD = ramp("180d16 33191f 552c27 7c4733 a36b45")
ROBE = ramp("0d1330 18235a 27398a 3f5fbd 6b92dd")
WAX = ramp("4c3a44 8d6f66 c9ad8d efe0b8 fff8dc")
SLIME = ramp("0d2c66 15519e 1f7fd0 36a9ee 7fd4ff d6f5ff")
PALE = ramp("241a33 493a58 7d6a80 b39ca0 dccbc0")
CAPE = ramp("1a0612 3c0c1c 6e1626 a52832")
GOLD = ramp("2c1714 63381d a86a28 e0a63f ffe08a")
LINE = (6, 4, 16)

def soft(a, n):
    for _ in range(n):
        a = (a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5
    return a

class Pic:
    def __init__(s, w, h):
        s.w, s.h = w, h; s.c = np.zeros((h, w, 4), np.uint8)
        s.y, s.x = np.mgrid[0:h, 0:w] + .5
    def put(s, d, pal, lo=0, hi=None, rnd=3.0, flat=False, dith=.35):
        hi = len(pal) - 1 if hi is None else hi
        on = d < 0
        if not on.any(): return
        deep = np.clip(-d / rnd, 0, 1); z = np.sqrt(np.clip(1 - (1 - deep) ** 2, 0, 1))
        if rnd > 4.5:
            z = soft(z, int(rnd * .55))
        gy, gx = np.gradient(z * rnd)
        l = gx * .62 + gy * .78
        v = .52 + l * .5 + (0 if flat else (deep - .5) * .12)
        chk = ((s.x.astype(int) + s.y.astype(int)) % 2 - .5) * dith / max(1, hi - lo)
        i = np.clip(np.round(lo + (v + chk) * (hi - lo)), lo, hi).astype(int)
        s.c[on] = np.dstack([np.array(pal)[i], np.full(i.shape, 255)])[on]
    def ink(s, d, col): s.c[d < 0] = (*col, 255)
    def lid(s, x, y, w, col, sag=1.2, r=.75, inside=None):
        # a shut eye: dips in the middle, thins out, a lash at the outside
        n = 8; pts = [(x - w + 2 * w * i / n, y - sag * .5 + math.sin(i / n * math.pi) * sag) for i in range(n + 1)]
        for i in range(n):
            d = s.bone(*pts[i], *pts[i + 1], max(.45, r * (.45 + .55 * math.sin((i + .5) / n * math.pi))))
            s.ink(d if inside is None else np.maximum(d, inside), col)
    def oval(s, x, y, rx, ry, a=0):
        dx, dy = s.x - x, s.y - y; c, n = math.cos(a), math.sin(a); u, v = dx * c + dy * n, -dx * n + dy * c
        k = np.hypot(u / rx, v / ry); return (k - 1) * min(rx, ry)
    def bone(s, x0, y0, x1, y1, r0, r1=None):
        r1 = r0 if r1 is None else r1; vx, vy = x1 - x0, y1 - y0; q = max(1e-6, vx * vx + vy * vy)
        t = np.clip(((s.x - x0) * vx + (s.y - y0) * vy) / q, 0, 1)
        return np.hypot(s.x - x0 - vx * t, s.y - y0 - vy * t) - (r0 + (r1 - r0) * t)
    def poly(s, pts):
        d = np.full((s.h, s.w), 1e9); ins = np.zeros((s.h, s.w), bool)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            d = np.minimum(d, s.bone(x0, y0, x1, y1, 0)); c = ((y0 > s.y) != (y1 > s.y))
            with np.errstate(divide='ignore', invalid='ignore'): ins ^= c & (s.x < (x1 - x0) * (s.y - y0) / (y1 - y0 + 1e-9) + x0)
        return np.where(ins, -d, d)
    def line(s, col=LINE):
        a = s.c[..., 3] > 0; b = np.zeros_like(a)
        b[1:] |= a[:-1]; b[:-1] |= a[1:]; b[:, 1:] |= a[:, :-1]; b[:, :-1] |= a[:, 1:]
        s.c[b & ~a] = (*col, 255); return s

def pt(p, a, l): return (p[0] + math.sin(a) * l, p[1] + math.cos(a) * l)
R = math.radians
def mixp(a, b, t): return {k: a[k] + (b.get(k, a[k]) - a[k]) * t for k in a}
def run(keys, n, loop=False):
    out = []
    for i in range(n):
        u = i / n * len(keys) if loop else i / max(1, n - 1) * (len(keys) - 1)
        j = int(u); f = u - j
        out.append(mixp(keys[j % len(keys)], keys[(j + 1) % len(keys)] if loop else keys[min(j + 1, len(keys) - 1)], f))
    return out
BASE = dict(x=0, y=0, lean=0, head=0, jaw=0, la=16, lb=38, ra=-14, rb=30, ll=8, lk=-8, rl=-8, rk=-4, wp=-140, sx=0, sy=0, fade=0)
def P(**k): return {**BASE, **k}

def skull(p, x, y, r, jaw, glow, a=0, hi=True):
    p.put(p.oval(x, y, r, r * .94, a), BONE, rnd=r * .75)
    p.put(p.poly([(x - r * .62, y + r * .55), (x + r * .72, y + r * .55), (x + r * .6, y + r * 1.22 + jaw), (x - r * .4, y + r * 1.18 + jaw)]), BONE, 0, 4, rnd=2.5)
    for dx, s in ((-.22, 1.0), (.5, .9)):
        p.ink(p.oval(x + r * dx, y + r * .16, r * .27 * s, r * .33), (14, 7, 22))
        if glow: p.ink(p.oval(x + r * (dx + .04), y + r * .18, max(.7, r * .12), max(.7, r * .13)), glow)
    p.ink(p.poly([(x + r * .12, y + r * .4), (x + r * .28, y + r * .4), (x + r * .2, y + r * .62)]), (30, 16, 34))
    for k in range(4):
        q = x - r * .3 + k * r * .27; p.ink(p.bone(q, y + r * .78, q, y + r * .98 + jaw, .3), (48, 30, 44))

def limb(p, a, b, c, r, pal=BONE, knob=True):
    for u, v in ((a, b), (b, c)): p.put(p.bone(*u, *v, r, r * .85), pal, 0, len(pal) - 2, rnd=r + .6)
    if knob:
        for q in (a, b, c): p.put(p.oval(*q, r + .7, r + .6), pal, 1, rnd=2)

def skel(k, kind="lil", W=72, H=64):
    p = Pic(W, H); big = kind in ("door", "pike"); s = {"lil": 1., "door": 1.3, "mage": 1., "pike": 2.05}[kind]; fat = 1.7 if big else 1
    gx, gy = W * .46 + k["x"], H - 3 + k["y"]
    hip = (gx + k["sx"], gy - 17 * s + k["sy"]); ln = R(k["lean"])
    neck = (hip[0] + math.sin(ln) * 13 * s, hip[1] - math.cos(ln) * 13 * s)
    sh = (neck[0], neck[1] + 1.5 * s); hd = (neck[0] + math.sin(ln + R(k["head"])) * 6 * s + 1.5 * s, neck[1] - 5.5 * s)
    def leg(a, b, back):
        n1 = pt(hip, R(a), 8.5 * s); n2 = pt(n1, R(a + b), 8 * s); n2 = (n2[0], min(n2[1], gy)); limb(p, (hip[0] + (-2.4 if back else 2.4) * s, hip[1]), n1, n2, 1.25 * s * (1.35 if big else 1), IRON if big else BONE)
        p.put(p.bone(n2[0] - .5, n2[1], n2[0] + 3.2 * s, n2[1] + .4, 1.2 * s), BONE if kind != "door" else IRON, 0, 3)
    def arm(a, b, back, hold):
        q0 = (sh[0] + (-5.5 if back else 5.5) * s * (.75 if big else .5), sh[1] + 1.5 * s); n1 = pt(q0, R(a), 6.6 * s); n2 = pt(n1, R(a + b), 6.4 * s)
        limb(p, q0, n1, n2, 1.15 * s * (1.3 if big else 1), IRON if big else BONE)
        if hold: hold(n2)
        p.put(p.oval(*n2, 1.9 * s, 1.8 * s), BONE, 1); return n2
    if kind == "pike":
        sway = k["la"] * .12
        p.put(p.poly([(sh[0] - 8 * s, sh[1] - 1), (sh[0] + 3 * s, sh[1] - 2), (hip[0] - 2 * s + sway, gy - 5), (hip[0] - 8 * s + sway, gy - 1), (hip[0] - 12 * s + sway * 1.6, gy - 6), (hip[0] - 16 * s + sway * 2, gy - 2)]), CAPE, rnd=7)
    def weapon(n):
        a = R(k["wp"]); d = (math.sin(a), math.cos(a)); e = (n[0] + d[0] * 17 * s, n[1] + d[1] * 17 * s); b = (n[0] - d[0] * 7 * s, n[1] - d[1] * 7 * s); q = (d[1], -d[0])
        if kind == "lil":
            e = (n[0] + d[0] * 13, n[1] + d[1] * 13); p.put(p.bone(n[0] + d[0] * 2, n[1] + d[1] * 2, *e, 1.9, .8), IRON, 1, 5, rnd=1.8); p.put(p.bone(n[0] + q[0] * 3, n[1] + q[1] * 3, n[0] - q[0] * 3, n[1] - q[1] * 3, 1), RUST, 1)
        elif kind == "mage":
            p.put(p.bone(*b, *e, 1.1), WOOD, 1); p.put(p.oval(*e, 3.4, 3.4), [(62, 20, 110), (112, 52, 190), (178, 110, 255), (240, 214, 255)], rnd=3)
        else:
            p.put(p.bone(*b, *e, 1.2 * s), WOOD, 1)
            c = (n[0] + d[0] * 13 * s, n[1] + d[1] * 13 * s); t = 1 if kind == "door" else 1
            for sg in ((1,) if kind == "door" else (1, -1)):
                w = 8 * s * sg; p.put(p.poly([(c[0] - d[0] * 2 * s, c[1] - d[1] * 2 * s), (c[0] + q[0] * w - d[0] * 5 * s, c[1] + q[1] * w - d[1] * 5 * s), (c[0] + q[0] * w * 1.25, c[1] + q[1] * w * 1.25), (c[0] + q[0] * w + d[0] * 6 * s, c[1] + q[1] * w + d[1] * 6 * s), (c[0] + d[0] * 3 * s, c[1] + d[1] * 3 * s)]), IRON, 0, 5, rnd=4)
    if big: arm(k["ra"], k["rb"], True, weapon)
    else: back = arm(k["la"], k["lb"], True, None)
    leg(k["ll"], k["lk"], True)
    if kind == "mage": leg(k["rl"], k["rk"], False)
    p.put(p.bone(hip[0], hip[1], neck[0], neck[1], 1.4 * s), BONE, 0, 3)
    if kind in ("lil",):
        for i in range(4):
            t = .3 + i * .2; cx, cy = hip[0] + (neck[0] - hip[0]) * t, hip[1] + (neck[1] - hip[1]) * t; w = (3.4 + i * .75)
            p.put(p.bone(cx - w, cy + 1.2, cx + w * .9, cy + .4, .95), BONE, 1, 5, rnd=1.5)
        p.put(p.oval(hip[0], hip[1], 4.4, 2.6), BONE, 0, 4)
        p.put(p.poly([(hip[0] - 5, hip[1]), (hip[0] + 5, hip[1]), (hip[0] + 3 - k["ll"] * .06, hip[1] + 8), (hip[0] + 1, hip[1] + 5.5), (hip[0] - 1.5, hip[1] + 9), (hip[0] - 4, hip[1] + 6)]), RAG, rnd=4)
        p.put(p.poly([(neck[0] - 6, neck[1] - .5), (neck[0] + 6, neck[1] - 1), (neck[0] + 3, neck[1] + 4), (neck[0] - 2, neck[1] + 2.6), (neck[0] - 8, neck[1] + 5)]), RAG, rnd=3)
    elif kind == "mage":
        p.put(p.poly([(sh[0] - 5, sh[1] - 1), (sh[0] + 5, sh[1] - 1), (hip[0] + 8 + k["rl"] * .1, gy - 1), (hip[0] + 3, gy - 3), (hip[0], gy), (hip[0] - 4, gy - 3), (hip[0] - 9 + k["ll"] * .1, gy)]), ROBE, 0, 4, rnd=6)
        p.ink(p.bone(sh[0] - 2, sh[1], sh[0] + 2.5, sh[1] + 9, .35), (224, 166, 63)); p.put(p.poly([(sh[0] + 1, sh[1] + 8), (sh[0] + 5, sh[1] + 8), (sh[0] + 5, sh[1] + 13), (sh[0] + 1, sh[1] + 13)]), WAX, 2, 4); p.ink(p.poly([(sh[0] + 2, sh[1] + 9), (sh[0] + 4, sh[1] + 9), (sh[0] + 4, sh[1] + 10.6), (sh[0] + 2, sh[1] + 10.6)]), (63, 95, 189))
    else:
        p.put(p.poly([(sh[0] - 8.5 * s, sh[1] - .5), (sh[0] - 3 * s, sh[1] - 2 * s), (sh[0] + 4 * s, sh[1] - 2 * s), (sh[0] + 8.5 * s, sh[1] - .5), (sh[0] + 7.4 * s, sh[1] + 7 * s), (hip[0] + 5 * s, hip[1] + 1), (hip[0] - 5 * s, hip[1] + 1), (sh[0] - 7.4 * s, sh[1] + 7 * s)]), IRON, 0, 4, rnd=7)
        p.ink(p.bone(sh[0], sh[1] + 1, (sh[0] + hip[0]) / 2, hip[1] - 2, .5), IRON[0]); p.put(p.oval(sh[0] - 4 * s, sh[1] + 4.5 * s, 3.4 * s, 2.6 * s), IRON, 1, 5, rnd=3); p.put(p.oval(sh[0] + 4 * s, sh[1] + 4.5 * s, 3.4 * s, 2.6 * s), IRON, 1, 5, rnd=3)
        p.put(p.bone(hip[0] - 5 * s, hip[1], hip[0] + 5 * s, hip[1], 1.6 * s), RUST, 0, 4)
        p.put(p.poly([(hip[0] - 5 * s, hip[1] + 1), (hip[0] + 5 * s, hip[1] + 1), (hip[0] + 3 * s, hip[1] + 8 * s), (hip[0], hip[1] + 6 * s), (hip[0] - 3 * s, hip[1] + 9 * s)]), CAPE if kind == "pike" else RAG, rnd=4)
    if kind != "mage": leg(k["rl"], k["rk"], False)
    raised = not big and (k["ra"] < -70 or k["ra"] > 120)
    if raised: arm(k["ra"], k["rb"], False, weapon)
    skull(p, hd[0], hd[1], 6.3 * (s if not big else s * .92), k["jaw"], (255, 196, 92) if kind != "mage" else (190, 130, 255))
    if kind == "mage":
        p.put(p.poly([(hd[0] - 12, hd[1] - 2), (hd[0] + 11, hd[1] - 3.5), (hd[0] + 8, hd[1] - 6), (hd[0] + 3, hd[1] - 11), (hd[0] - 4, hd[1] - 17), (hd[0] - 9, hd[1] - 17.5), (hd[0] - 5, hd[1] - 13), (hd[0] - 7, hd[1] - 6)]), ROBE, 0, 4, rnd=4); p.put(p.bone(hd[0] - 7, hd[1] - 5, hd[0] + 7, hd[1] - 6, .9), GOLD, 2)
    if big:
        r = 6.3 * s * .92
        p.put(p.poly([(hd[0] - r * 1.12, hd[1] + r * .1), (hd[0] - r * 1.05, hd[1] - r * .7), (hd[0] - r * .3, hd[1] - r * 1.25), (hd[0] + r * .6, hd[1] - r * 1.1), (hd[0] + r * 1.15, hd[1] - r * .25), (hd[0] + r * .4, hd[1] - r * .12), (hd[0] + r * .16, hd[1] + r * .5), (hd[0] - r * .02, hd[1] - r * .1)]), IRON, 0, 5, rnd=r * .8)
        if kind == "pike":
            for sg in (-1, 1): p.put(p.poly([(hd[0] + sg * r * .8, hd[1] - r * .9), (hd[0] + sg * r * 1.7, hd[1] - r * 1.2), (hd[0] + sg * r * 1.95, hd[1] - r * 2.3), (hd[0] + sg * r * 1.2, hd[1] - r * 1.75), (hd[0] + sg * r * .4, hd[1] - r * 1.2)]), BONE, 0, 4, rnd=4)
            pass
    if big:
        for sg in (-1, 1): p.put(p.oval(sh[0] + sg * 7.6 * s, sh[1] + 1, 4 * s, 3.4 * s), IRON, 0, 5, rnd=5); p.put(p.bone(sh[0] + sg * 9 * s, sh[1] - 2 * s, sh[0] + sg * 11.5 * s, sh[1] - 5 * s, 1.2 * s, .4), BONE, 1, 5)
        back = arm(k["la"], k["lb"], False, None)
    elif not raised: arm(k["ra"], k["rb"], False, weapon)
    if kind == "door":
        sx, sy = back[0] + 4 + k["wp"] * 0, back[1] - 1
        sx, sy = back[0] + 3, back[1] + 1
        p.put(p.poly([(sx - 6, sy - 13), (sx + 6, sy - 13), (sx + 7, sy + 4), (sx, sy + 14), (sx - 7, sy + 4)]), WOOD, 0, 4, rnd=5); p.put(p.bone(sx, sy - 12, sx, sy + 12, 1.2), IRON, 1); p.put(p.bone(sx - 6, sy - 4, sx + 6, sy - 4, 1.2), IRON, 1); p.put(p.oval(sx, sy - 4, 2.6, 2.6), GOLD, 1)
    return p.line()

def burst(frame, n, W, H, seed):
    # comes apart, each chunk keeps its pixels and gets thrown
    rng = np.random.default_rng(seed); src = frame.c; ys, xs = np.nonzero(src[..., 3]); k = 11
    cx = rng.uniform(xs.min(), xs.max(), k); cy = rng.uniform(ys.min(), ys.max(), k)
    who = ((src[..., 3] > 0)[..., None] * 0 + np.hypot(np.mgrid[0:H, 0:W][1][..., None] - cx, np.mgrid[0:H, 0:W][0][..., None] - cy)).argmin(2)
    vx = (cx - W * .46) * .25 + rng.uniform(-2, 2, k); vy = -rng.uniform(1.5, 5, k); out = []
    px, py, sp, an = cx.copy(), cy.copy(), rng.uniform(-.5, .5, k), np.zeros(k)
    for f in range(n):
        o = np.zeros_like(src)
        for i in range(k):
            c, n_ = math.cos(-an[i]), math.sin(-an[i]); X, Y = np.mgrid[0:H, 0:W][1], np.mgrid[0:H, 0:W][0]
            dx, dy = X - px[i], Y - py[i]; U = np.round(cx[i] + dx * c - dy * n_).astype(int); V = np.round(cy[i] + dx * n_ + dy * c).astype(int)
            ok = (U >= 0) & (U < W) & (V >= 0) & (V < H); ok[ok] &= (who[V[ok], U[ok]] == i) & (src[V[ok], U[ok], 3] > 0); o[Y[ok], X[ok]] = src[V[ok], U[ok]]
        out.append(o); px += vx; py += vy; vy += 1.15; an += sp
        hit = py > H - 5; py[hit] = H - 5; vy[hit] *= -.3; vx[hit] *= .6; sp[hit] *= .5
    return out

SIZES = {}
def sheet(name, anims, W, H):
    SIZES[name] = dict(w=W, h=H, rows={k: [i, len(v)] for i, (k, v) in enumerate(anims.items())})
    rows = list(anims.items()); cols = max(len(v) for _, v in rows); im = np.zeros((H * len(rows), W * cols, 4), np.uint8)
    for r, (_, fr) in enumerate(rows):
        for c, f in enumerate(fr): im[r * H:(r + 1) * H, c * W:(c + 1) * W] = f.c if isinstance(f, Pic) else f
    Image.fromarray(im).save(os.path.join(OUT, name + ".png")); print(name, W, H, cols, [(k, len(v)) for k, v in rows])

idle = [P(), P(sy=1, lean=2, la=14, ra=-12)]
walk = [P(ll=26, lk=-6, rl=-24, rk=-18, la=-18, ra=16, sy=0, lean=6), P(ll=8, lk=-4, rl=-4, rk=-34, sy=-1.2, lean=6), P(ll=-24, lk=-18, rl=26, rk=-6, la=20, ra=-22, lean=6), P(ll=-4, lk=-34, rl=8, rk=-4, sy=-1.2, lean=6)]
up = [P(), P(lean=-10, ra=-115, rb=-35, wp=-165, ll=14, rl=-18, jaw=1), P(lean=-16, ra=-128, rb=-42, wp=-188, sx=-3, jaw=1.5, ll=18, rl=-22)]
cut = [P(lean=-16, ra=-128, rb=-42, wp=-188, sx=-3), P(lean=10, ra=-185, rb=-10, wp=-215, sx=2, jaw=2), P(lean=24, ra=62, rb=20, wp=62, sx=5, ll=-26, rl=30, rk=-10, jaw=2), P(lean=26, ra=30, rb=10, wp=20, sx=6, ll=-28, rl=32, rk=-12, jaw=1), P(lean=14, ra=5, rb=20, wp=0, sx=3, ll=-14, rl=18)]
ouch = [P(lean=-24, head=-30, la=-40, ra=-50, sx=-3, jaw=2), P(lean=-12, head=-10, la=-10, ra=-20)]
def body(kind, W, H, extra=None, seed=1):
    mk = lambda ks, n, loop=False: [skel(k, kind, W, H) for k in run(ks, n, loop)]
    a = dict(idle=mk(idle, 6, True), walk=mk(walk, 8, True), up=mk(up, 5), cut=mk(cut, 5), ouch=mk(ouch, 3))
    if extra: a.update({n: mk(*v) for n, v in extra.items()})
    a["die"] = burst(skel(P(lean=-10), kind, W, H), 9, W, H, seed); return a
L = body("lil", 72, 60); L["wake"] = L["die"][::-1]; sheet("leftover", L, 72, 60)
sheet("intern", body("mage", 84, 72, dict(cast=([P(), P(ra=-120, rb=-20, wp=-170, lean=-8, la=-60, jaw=1), P(ra=-150, rb=-10, wp=-180, lean=-12, la=-90, jaw=2), P(ra=75, rb=10, wp=95, lean=14, sx=3)], 8)), 9), 84, 72)

def crease(p, pts, deep, lite, r=.75, inside=None):
    # a fold: dark on one side, a bit lighter on the other, thins out at the ends
    n = len(pts) - 1
    for off, col, k in ((.95, lite, .62), (0, deep, 1.)):
        for i in range(n):
            t = (i + .5) / n; w = r * k * math.sin(math.pi * min(.93, max(.1, t)))
            if off and (w < .52 or t > .8): continue
            d = p.bone(pts[i][0], pts[i][1] + off, pts[i + 1][0], pts[i + 1][1] + off, max(w, .5))
            p.ink(d if inside is None else np.maximum(d, inside + off), col)
# the two in armour. feet and hands are put where they should be and the joints get worked out from that
def bend(a, b, l1, l2, way):
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(1e-3, math.hypot(dx, dy))
    if d > l1 + l2 - .2: s = (l1 + l2 - .2) / d; b = (a[0] + dx * s, a[1] + dy * s); dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy)
    c = (d * d + l1 * l1 - l2 * l2) / (2 * d); h = math.sqrt(max(0, l1 * l1 - c * c)) * way
    return (a[0] + dx / d * c - dy / d * h, a[1] + dy / d * c + dx / d * h), b
KBASE = dict(x=0, y=0, lean=4, fl=-13, fr=13, ly=0, ry=0, ax=22, ay=-46, aa=20, grip=14, sx=24, sy=-40, sa=0, head=0, jaw=0, cape=0)
def K(**k): return {**KBASE, **k}
def knight(k, kind="pike", W=240, H=180, t=0.):
    p = Pic(W, H); big = kind == "pike"; s = 1. if big else .62; gx, g = W * .46 + k["x"] * s, H - 4
    U = lambda x, y: (gx + x * s, g + y * s)
    ln = R(k["lean"]); hip = U(0, -48 + k["y"]); ch = (hip[0] + math.sin(ln) * 30 * s, hip[1] - math.cos(ln) * 30 * s); nk = (hip[0] + math.sin(ln) * 44 * s, hip[1] - math.cos(ln) * 44 * s)
    shB, shF = (nk[0] - 15 * s, nk[1] + 10 * s), (nk[0] + 15 * s, nk[1] + 11 * s)
    ST = IRON if big else ramp("120c1c 2c2032 54384a 8a5a5c bb8a70 ecc9a0")
    def limb_(a, b, l1, l2, way, r0, r1, pal=ST):
        m, b = bend(a, b, l1 * s, l2 * s, way); p.put(p.bone(*a, *m, r0 * s, r0 * .85 * s), pal, 0, 4, rnd=r0 * s); p.put(p.bone(*m, *b, r1 * s, r1 * .82 * s), pal, 0, 4, rnd=r1 * s); p.put(p.oval(*m, r0 * .92 * s, r0 * .88 * s), pal, 1, 5, rnd=r0 * s); return m, b
    def leg(fx, fy, back):
        a = (hip[0] + (-7 if back else 7) * s, hip[1] + 2 * s); f = U(fx, -6 - fy)
        m, b = limb_(a, f, 22, 22, -1, 6.6, 5.6)
        p.put(p.poly([(b[0] - 6 * s, b[1] - 1), (b[0] + 5 * s, b[1] - 3 * s), (b[0] + 12 * s, b[1] + 3 * s), (b[0] + 13 * s, b[1] + 6.5 * s), (b[0] - 6.5 * s, b[1] + 6.5 * s)]), ST, 0, 4, rnd=4 * s)
        p.put(p.bone(b[0] - 5 * s, b[1] - 1 * s, b[0] + 5 * s, b[1] - 2 * s, 1.5 * s), RUST, 1, 4)
    if big:
        c = k["cape"]; w = math.sin(t * 6.283) * 2; hm = [(shB[0] - 4, shB[1] - 4), (shF[0] - 4, shB[1] - 2), (hip[0] + 8 - c * .3, hip[1] + 12), (hip[0] - 2 - c, g - 8 + w), (hip[0] - 9 - c, g - 14), (hip[0] - 15 - c, g - 4 - w), (hip[0] - 22 - c, g - 12), (hip[0] - 29 - c * 1.2, g - 3 + w), (hip[0] - 33 - c * 1.2, g - 18), (shB[0] - 12 - c * .5, shB[1] + 28)]
        cp = p.poly(hm); p.put(cp, CAPE, 0, 3, rnd=12)
        for i in range(3):
            pts = [(shB[0] + i * 7 - z * (2.4 + c * .09 - i * .9), shB[1] + 14 + z * 9) for z in range(8)]
            for z in range(7): p.ink(np.maximum(p.bone(*pts[z], *pts[z + 1], .4 + z * .16), cp + 1), CAPE[0])
    ax, ay = U(k["ax"], k["ay"]); a = R(k["aa"]); dx, dy = math.sin(a), -math.cos(a)
    L = 46 if big else 34; gr = k["grip"]
    h1 = (ax, ay); h2 = (ax - dx * gr * s, ay - dy * gr * s)
    def axe():
        e = (ax + dx * L * s, ay + dy * L * s); b = (ax - dx * (gr + 12) * s, ay - dy * (gr + 12) * s)
        p.put(p.bone(*b, *e, 2.1 * s), WOOD, 0, 4, rnd=2 * s); p.put(p.oval(*b, 3 * s, 3 * s), GOLD, 1, 4)
        c_ = (ax + dx * (L - 9) * s, ay + dy * (L - 9) * s); nx, ny = -dy, dx
        for sg in ((1, -1) if big else (1,)):
            V = lambda u, v: (c_[0] + nx * sg * u * s + dx * v * s, c_[1] + ny * sg * u * s + dy * v * s)
            p.put(p.poly([V(1, 4), V(8, 5), V(15, 12), V(20, 10), V(22, 0), V(20, -11), V(15, -13), V(8, -5), V(1, -4)]), IRON, 0, 5, rnd=6 * s); p.put(p.poly([V(18, 11), V(21, 10), V(23, 0), V(21, -11), V(18, -12), V(19.6, 0)]), IRON, 3, 5, rnd=2 * s)
        p.put(p.bone(c_[0] - dx * 6 * s, c_[1] - dy * 6 * s, c_[0] + dx * 6 * s, c_[1] + dy * 6 * s, 3 * s), RUST, 0, 4, rnd=2.4 * s)
        if big: p.put(p.poly([(e[0] + nx * 3, e[1] + ny * 3), (e[0] - nx * 3, e[1] - ny * 3), (e[0] + dx * 10, e[1] + dy * 10)]), IRON, 2, 5)
    behind = (k["ay"] < -60 and k["aa"] < 48) or k["aa"] > 225
    if behind or not big: axe()
    limb_(shB, h2 if big else h1, 19, 19, 1, 5.4, 4.8)
    if not big: p.put(p.oval(*h1, 4.6 * s, 4.2 * s), ST, 1, 5)
    leg(k["fl"], k["ly"], True); leg(k["fr"], k["ry"], False)
    # tassets, belly, chest, all overlapping
    for i, ox in enumerate((-12, 12, 0)): p.put(p.poly([(hip[0] + (ox - 8) * s, hip[1] - 5 * s), (hip[0] + (ox + 8) * s, hip[1] - 5 * s), (hip[0] + (ox * 1.15 + 7) * s, hip[1] + 13 * s), (hip[0] + ox * 1.15 * s, hip[1] + 18 * s), (hip[0] + (ox * 1.15 - 7) * s, hip[1] + 13 * s)]), ST, 0, 4, rnd=5 * s)
    p.put(p.bone(*hip, *ch, 13 * s, 15 * s), ST, 0, 3, rnd=8 * s); p.put(p.bone(hip[0] - 13 * s, hip[1] - 5 * s, hip[0] + 13 * s, hip[1] - 5 * s, 3.4 * s), RUST, 0, 4, rnd=3 * s); p.put(p.oval(hip[0] + 2 * s, hip[1] - 5 * s, 4.4 * s, 4 * s), GOLD, 1, 4)
    p.put(p.poly([(nk[0] - 18 * s, nk[1] + 6 * s), (nk[0] - 8 * s, nk[1]), (nk[0] + 9 * s, nk[1]), (nk[0] + 19 * s, nk[1] + 7 * s), (ch[0] + 18 * s, ch[1] + 4 * s), (ch[0] + 12 * s, ch[1] + 16 * s), (ch[0], ch[1] + 20 * s), (ch[0] - 12 * s, ch[1] + 16 * s), (ch[0] - 18 * s, ch[1] + 3 * s)]), ST, 0, 5, rnd=13 * s)
    crease(p, [(nk[0] + 1 + (ch[0] - nk[0]) * z / 8, nk[1] + 5 * s + z * 4 * s) for z in range(9)], ST[0], ST[4], 1.3 * s)
    for sg in (-1, 1): crease(p, [(ch[0] + sg * (4 + z * 1.5) * s, ch[1] + (6 - math.sin(z / 8 * 3) * -5) * s) for z in range(9)], ST[1], ST[4], 1.1 * s)
    # neck and head
    hx, hy = nk[0] + 4 * s + math.sin(R(k["head"])) * 6, nk[1] - 12 * s
    if big: p.put(p.poly([(nk[0] - 16 * s, nk[1] + 8 * s), (nk[0] - 13 * s, nk[1] - 4 * s), (nk[0], nk[1] + 1 * s), (nk[0] + 15 * s, nk[1] - 3 * s), (nk[0] + 17 * s, nk[1] + 8 * s), (nk[0], nk[1] + 13 * s)]), CAPE, 0, 3, rnd=6 * s)
    r = 12.5 * s; skull(p, hx, hy, r, k["jaw"] * s, (255, 196, 92))
    p.put(p.poly([(hx - r * 1.16, hy + r * .5), (hx - r * 1.14, hy - r * .4), (hx - r * .7, hy - r * 1.05), (hx, hy - r * 1.28), (hx + r * .7, hy - r * 1.08), (hx + r * 1.16, hy - r * .3), (hx + r * .66, hy - r * .2), (hx + r * .24, hy - r * .06), (hx + r * .14, hy + r * .56), (hx - r * .02, hy - r * .06), (hx - r * .55, hy - r * .1), (hx - r * .78, hy + r * .5)]), ST, 0, 5, rnd=r * .75)
    if big:
        for sg in (-1, 1):
            q = [(hx + sg * r * .85, hy - r * .75), (hx + sg * r * 1.5, hy - r * .95), (hx + sg * r * 1.95, hy - r * 1.5), (hx + sg * r * 2.0, hy - r * 2.2), (hx + sg * r * 1.75, hy - r * 2.7)]
            for (m, n), w in zip(zip(q, q[1:]), (4.6, 3.9, 2.9, 1.7)): p.put(p.bone(*m, *n, w * s, w * .8 * s), BONE, 0, 5, rnd=3.4 * s)
        p.put(p.bone(hx, hy - r * 1.22, hx + r * .5, hy - r * .5, 1.6 * s), GOLD, 1, 4)
    else: p.put(p.bone(hx - r * .9, hy - r * 1.0, hx + r * .9, hy - r * 1.0, 1.7 * s), RUST, 1, 4)
    for q, sg in ((shB, -1), (shF, 1)):
        p.put(p.oval(q[0] + sg * 2 * s, q[1] + 3 * s, 11 * s, 9.5 * s, sg * .3), ST, 0, 4, rnd=8 * s); p.put(p.oval(q[0] + sg * 2 * s, q[1] - 2 * s, 11.6 * s, 8 * s, sg * .35), ST, 1, 5, rnd=7 * s)
        if big: p.put(p.bone(q[0] + sg * 7 * s, q[1] - 5 * s, q[0] + sg * 14 * s, q[1] - 13 * s, 2.8 * s, .6), BONE, 1, 5, rnd=2.4)
    if big and not behind: axe()
    if big:
        limb_(shF, h1, 19, 19, 1 if k["ay"] > -70 else -1, 5.6, 5); p.put(p.oval(shF[0] + 2 * s, shF[1] - 1 * s, 11 * s, 8 * s, .35), ST, 1, 5, rnd=7 * s)
        for q in (h2, h1): p.put(p.oval(*q, 4.8 * s, 4.4 * s), ST, 1, 5, rnd=4 * s)
    else:
        sx, sy = U(k["sx"], k["sy"]); limb_(shF, (sx - 2, sy), 19, 19, 1, 5.4, 4.8); z = R(k["sa"]); V = lambda u, v: (sx + (u * math.cos(z) - v * math.sin(z)) * s * .95, sy + (u * math.sin(z) + v * math.cos(z)) * s * .95)
        p.put(p.poly([V(-13, -22), V(0, -26), V(13, -22), V(14, 2), V(9, 18), V(0, 27), V(-9, 18), V(-14, 2)]), RUST, 0, 3, rnd=5); sh_ = p.poly([V(-10.5, -19), V(0, -22.5), V(10.5, -19), V(11.5, 1), V(7, 15), V(0, 22.5), V(-7, 15), V(-11.5, 1)]); p.put(sh_, WOOD, 0, 4, rnd=6)
        for u in (-5, 4): crease(p, [V(u + math.sin(i) * .4, -18 + i * 4.4) for i in range(9)], WOOD[0], WOOD[3], .8, sh_)
        p.put(p.oval(*V(0, -3), 6 * s, 6 * s), IRON, 1, 5, rnd=4); p.put(p.oval(*V(0, -3), 2.6 * s, 2.6 * s), GOLD, 1, 4)
        for q in ((-9, -17), (9, -17), (-9, 10), (9, 10)): p.ink(p.oval(*V(*q), .8, .8), IRON[5])
    return p.line()
def krun(kind, keys, n, loop=False, W=240, H=180):
    return [knight(k, kind, W, H, i / n) for i, k in enumerate(run(keys, n, loop))]
KW = [K(fl=-20, fr=18, ly=0, ry=0, y=1, lean=8, cape=6), K(fl=-6, fr=6, ly=7, y=-2, lean=8, cape=8), K(fl=20, fr=-18, y=1, lean=8, cape=6), K(fl=4, fr=-6, ry=7, y=-2, lean=8, cape=8)]
KU = [K(), K(ax=8, ay=-74, aa=-20, lean=-6, fl=-16), K(ax=-4, ay=-90, aa=-38, lean=-14, fl=-20, fr=16, jaw=2)]
KC = [K(ax=-4, ay=-90, aa=-38, lean=-14, fl=-20, fr=16), K(ax=24, ay=-80, aa=60, lean=14, fl=-22, fr=22, jaw=4, cape=10), K(ax=38, ay=-44, aa=112, lean=28, fl=-24, fr=26, y=6, cape=16), K(ax=36, ay=-40, aa=116, lean=26, fl=-22, fr=25, y=6, cape=10)]
sheet("pike", dict(idle=krun("pike", [K(), K(y=1.6, ay=-44, jaw=.6)], 6, True), walk=krun("pike", KW, 8, True), up=krun("pike", KU, 5), cut=krun("pike", KC, 6), ouch=krun("pike", [K(lean=-20, head=-24, ax=10, ay=-40, aa=40, fl=-18, jaw=4), K(lean=-8)], 3), rush=krun("pike", [K(lean=34, fl=-26, fr=20, ax=28, ay=-40, aa=78, y=4, cape=22), K(lean=34, fl=12, fr=-20, ry=8, ax=28, ay=-42, aa=74, y=1, cape=24)], 6, True), spin=krun("pike", [K(ax=30, ay=-52, aa=92, lean=4, cape=14), K(ax=10, ay=-56, aa=140, lean=2, cape=6), K(ax=-20, ay=-52, aa=268, lean=-4, cape=-8), K(ax=8, ay=-60, aa=330, lean=2, cape=6)], 8, True), leap=krun("pike", [K(y=12, fl=-18, fr=18, lean=14, ay=-34), K(y=-14, fl=-14, fr=16, ly=18, ry=26, ax=-2, ay=-96, aa=-34, lean=-6, jaw=4, cape=-6)], 4), kneel=krun("pike", [K(), K(y=14, fl=-22, fr=14, lean=14, ax=26, ay=-30, aa=4), K(y=17, fl=-26, fr=14, lean=22, ax=27, ay=-26, aa=2, head=20)], 5), call=krun("pike", [K(), K(ax=30, ay=-66, aa=6, lean=-8, jaw=6, head=-10)], 4), die=burst(knight(K(lean=-10), "pike"), 9, 240, 180, 3)), 240, 180)
DW, DH = 130, 110
D = lambda **k: K(**{**dict(ax=-24, ay=-44, aa=-34, lean=2, sx=30), **k})
sheet("doorman", dict(idle=krun("door", [D(), D(y=1.4, sy=-38)], 6, True, DW, DH), walk=krun("door", [{**D(), **{q: v for q, v in w.items() if q in ("fl", "fr", "ly", "ry", "y")}} for w in KW], 8, True, DW, DH), up=krun("door", [D(), D(ax=-26, ay=-74, aa=-20, lean=-8), D(ax=-28, ay=-84, aa=-30, lean=-12, jaw=2)], 5, False, DW, DH), cut=krun("door", [D(ax=-28, ay=-84, aa=-30, lean=-12), D(ax=14, ay=-84, aa=50, lean=10, jaw=3), D(ax=34, ay=-46, aa=104, lean=24, fl=-22, fr=24, sx=10, sy=-38), D(ax=30, ay=-42, aa=108, lean=18, fl=-20, fr=22, sx=12)], 5, False, DW, DH), ouch=krun("door", [D(lean=-18, sx=20, sy=-50, sa=-20, head=-20), D(lean=-6)], 3, False, DW, DH), bash=krun("door", [D(sx=14, lean=-8), D(sx=10, lean=-14, fl=-18), D(sx=40, sy=-46, lean=24, fl=-24, fr=26, jaw=3), D(sx=34, lean=14)], 7, False, DW, DH), plant=krun("door", [D(), D(y=7, sx=24, sy=-28, lean=8, fl=-18, fr=14)], 4, False, DW, DH), die=burst(knight(D(lean=-10), "door", DW, DH), 9, DW, DH, 5)), DW, DH)


# candle guy
def wick(t, fuse=0, squash=0, W=40, H=44):
    p = Pic(W, H); g = H - 3; st = math.sin(t * 6.283); cx = W / 2 + st * 1.2
    for s_ in (-1, 1):
        l = st * s_ * 3; p.put(p.bone(cx + s_ * 3, g - 6, cx + s_ * 3 + l, g - max(0, l * s_) * .4, 1.3), WAX, 0, 2)
    top = g - 24 + squash
    p.put(p.poly([(cx - 7 - squash * .3, g - 5), (cx + 7 + squash * .3, g - 5), (cx + 6, top + 3), (cx + 3, top), (cx - 4, top + 1), (cx - 6, top + 4)]), WAX if not fuse else [tuple(min(255, int(v * (1 + .25 * fuse))) for v in c) for c in WAX], 0, 4, rnd=5)
    for dx, l in ((-5, 8), (-2, 4), (4, 10)): p.put(p.bone(cx + dx, top + 3, cx + dx, top + 3 + l, 1.2), WAX, 2, 4)
    p.ink(p.oval(cx - 1, top + 9, 1.5, 2.2), (34, 16, 30)); p.ink(p.oval(cx + 4, top + 9, 1.4, 2.1), (34, 16, 30)); p.ink(p.oval(cx + 1.8, top + 14, 1.6 + fuse, 1 + fuse * 1.6), (60, 20, 30))
    p.ink(p.bone(cx, top, cx + .6, top - 3, .5), (34, 16, 30)); f = 1 + fuse * .7; wv = math.sin(t * 12.6) * 1.2
    p.line()
    p.ink(p.oval(cx + wv * .4, top - 6 * f, 3.2 * f, 4.6 * f), (216, 100, 40)); p.ink(p.poly([(cx - 3 * f, top - 7 * f), (cx + 3 * f, top - 7 * f), (cx + wv, top - 14 * f)]), (216, 100, 40)); p.ink(p.oval(cx + wv * .3, top - 5.4 * f, 2 * f, 3 * f), (255, 190, 80)); p.ink(p.oval(cx, top - 4.6 * f, 1 * f, 1.6 * f), (255, 246, 210)); return p
sheet("wick", dict(idle=[wick(i / 6, 0, math.sin(i) * .6) for i in range(6)], walk=[wick(i / 8) for i in range(8)], fuse=[wick(i / 3, i % 2 * .6 + .4) for i in range(6)]), 40, 44)

# the thing on the ceiling, one long arm that ends in a hand
def grab(t, reach=0, open_=1, W=56, H=64):
    p = Pic(W, H); cx = W / 2; y0 = 1; sw = math.sin(t * 6.283) * 3 * (1 - reach); L = 18 + reach * 26
    e = (cx + sw * .5, y0 + L * .45); w = (cx + sw, y0 + L)
    for dx in (-9, -4, 3, 8): p.put(p.bone(cx + dx, 0, cx + dx * .3, 8, 1.7, 1), PALE, 0, 2)
    p.put(p.bone(cx, y0, *e, 3.4, 2.4), PALE, 0, 3); p.put(p.bone(*e, *w, 2.4, 2.8), PALE, 0, 4); p.put(p.oval(*e, 3.2, 2.8), PALE, 1, 4)
    p.put(p.oval(w[0], w[1] + 3, 5.4, 4.6), PALE, 0, 4)
    for i, a in enumerate((-58, -26, 4, 34, 62)):
        a2 = R(a * (.45 + .55 * open_) + sw); k = pt((w[0], w[1] + 5), a2, 5.4); q = pt(k, a2 * (.3 if open_ < .5 else .75), 5.2 - abs(i - 2) * .6)
        p.put(p.bone(w[0] + (i - 2) * 1.6, w[1] + 5, *k, 1.5), PALE, 0, 4); p.put(p.bone(*k, *q, 1.3, .7), PALE, 1, 4)
    p.ink(p.oval(w[0], w[1] + 3, 3.2, 1.2 + open_ * 1.5), (30, 8, 20)); p.ink(p.oval(w[0], w[1] + 3, 1.9, .6 + open_ * 1.1), (200, 50, 54)); p.ink(p.oval(w[0] + .3, w[1] + 2.6, .7, .8), (255, 190, 160)); return p.line()
sheet("ceiling", dict(idle=[grab(i / 8, 0, .5 + .3 * math.sin(i)) for i in range(8)], up=[grab(0, -.2 * (i % 2), .2) for i in range(4)], drop=[grab(0, i / 4, 1) for i in range(5)], shut=[grab(0, 1, .1) for i in range(2)]), 56, 64)

# slime
def slime(sq=0, look=0, face="ok", W=44, H=36, lean=0):
    p = Pic(W, H); g = H - 3; cx = W / 2; h = 19 * (1 - sq); w = 15 * (1 + sq * .7)
    top = g - h
    p.put(p.poly([(cx - w, g - h * .28), (cx - w * .93, g - h * .5), (cx - w * .68, g - h * .78), (cx - w * .3 + lean, top), (cx + w * .3 + lean, top), (cx + w * .68, g - h * .78), (cx + w * .93, g - h * .5), (cx + w, g - h * .28), (cx + w * .9, g - .5), (cx + w * .6, g), (cx - w * .6, g), (cx - w * .9, g - .5)]), SLIME, 1, 4, rnd=9, dith=.25)
    p.ink(p.oval(cx - w * .42 + lean, top + h * .2, 3.2, 1.7, -.4), SLIME[5]); p.ink(p.oval(cx - w * .62, top + h * .36, 1.1, .9), SLIME[5])
    p.ink(p.bone(cx - w * .7, g - 2, cx + w * .6, g - 1.6, .7), SLIME[1])
    e = (6, 18, 52); ex = cx + look * 4; ey = g - h * .47
    for s_ in (-1, 1):
        x = ex + s_ * 5
        if face == "ok": p.ink(p.bone(x - s_ * 2.2, ey + 1.2, x + s_ * 2.2, ey - .8, .75), e)
        if face == "scared": p.ink(p.bone(x + s_ * 2, ey - 2, x - s_ * 1.4, ey, .7), e); p.ink(p.bone(x - s_ * 1.4, ey, x + s_ * 2, ey + 2, .7), e)
        if face == "happy": p.ink(p.bone(x - 2, ey + 1, x, ey - 1.2, .7), e); p.ink(p.bone(x, ey - 1.2, x + 2, ey + 1, .7), e)
        if face == "flat": p.lid(x, ey, 2.3, e, -1.2, .8)
    if face == "scared": p.ink(p.oval(cx + w * .8, top + 3, 1.2, 2), SLIME[5])
    return p.line((8, 20, 60))
sheet("slime", dict(idle=[slime(.06 + .06 * math.sin(i / 6 * 6.283)) for i in range(6)], hop=[slime(q, .4, lean=l) for q, l in ((.22, 0), (.3, 0), (-.1, 2), (-.22, 2), (-.12, 1), (0, 0), (.2, 0), (.1, 0))], scared=[slime(.12 * (i % 2) - .03, 0, "scared") for i in range(4)], happy=[slime(.2 * abs(math.sin(i / 6 * 3.14)) - .1, 0, "happy") for i in range(6)], flat=[slime(.1, 0, "flat") for i in range(2)]), 44, 36)

# us. whats left in the helmet. fire for hair, one good horn
FIRE = ramp("0c2a6b 1557b8 2b93f0 7fd4ff e4fbff")
HELM = ramp("0b0a1c 1a1a38 2d3160 4c558f 7f8cc4 c4d0f2")
def hat(yaw, wave=0., sq=0., mood="ok", hot=0., W=64, H=64):
    p = Pic(W, H); cx, cy = 32., 37.; s, c = math.sin(yaw), math.cos(yaw); k = wave * 6.283
    r = 13.5; rx = r * (1 + sq * .45); ry = r * (1 - sq * .9); cy += r - ry
    def fire(n, big):
        # one layer of colour at a time so it reads as one fire
        T = []
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            bx = cx - s * rx * (.42 + .18 * (u + 1)) + u * rx * .6 * (1 - abs(s)); by = cy - ry * (.8 - abs(s) * (u + 1) * .42 - (1 - abs(s)) * abs(u) * .2)
            L = (17 - abs(u + .1) * 6 + math.sin(k + i * 2.1) * 2.6 + hot * 5) * big
            bend = math.sin(k + i * 1.7) * 2.4
            T.append((bx, by, bx - s * L * .62 + bend + u * 2.5 * (1 - abs(s)), by - L * (.95 - abs(s) * .3 - abs(s) * (u + 1) * .12), 5.4 - abs(u) * 1.3))
        for col, q in ((0, 1.), (1, .8), (2, .58), (3, .36), (4, .17)):
            for bx, by, tx, ty, w in T:
                mx, my = bx + (tx - bx) * .42 - s * 1.8, by + (ty - by) * .42
                ex, ey = bx + (tx - bx) * (.42 + q * .58), by + (ty - by) * (.42 + q * .58)
                p.ink(p.bone(bx, by, mx, my, w * q, w * q * .85), FIRE[col])
                for z in range(5):
                    v = z / 4; p.ink(p.bone(mx + (ex - mx) * v + math.sin(v * 3 + k) * s, my + (ey - my) * v, mx + (ex - mx) * v, my + (ey - my) * v, w * q * .8 * (1 - v) ** .8), FIRE[col])
    def scarf():
        x0, y0 = cx - s * rx * .7, cy + ry * .72
        for lag, ln in ((0, 17), (1.3, 12)):
            pts = [(x0, y0)]
            for i in range(1, 8):
                t = i / 7; pts.append((x0 - (s if abs(s) > .3 else .55) * t * (ln + hot * 5) + math.sin(k + t * 4 + lag) * t * 1.6, y0 + lag * 1.6 + t * 2 + math.cos(k + t * 5 + lag) * t * 2.6 - hot * t * 4))
            for (q0, q1), w in zip(zip(pts, pts[1:]), (3, 2.9, 2.7, 2.5, 2.2, 1.8, 1.1)): p.put(p.bone(*q0, *q1, w), CAPE + [(220, 78, 66)], 0, 4, rnd=2.6)
    def horn(side):
        z = math.sin(yaw + side * 1.45) ; d = math.cos(yaw + side * 1.45)
        x, y = cx + z * rx * .92, cy - ry * .5
        if side > 0:
            q = [(x, y), (x + z * 5.5, y - 2.5), (x + z * 8.5, y - 7), (x + z * 8.2, y - 12.5), (x + z * 6, y - 16)]
            for (m, n), w in zip(zip(q, q[1:]), (3.1, 2.7, 2.1, 1.3)): p.put(p.bone(*m, *n, w, w * .8), BONE, 1, 5, rnd=2.4)
        else:
            p.put(p.bone(x, y, x + z * 4, y - 2.4, 3, 2.6), BONE, 1, 5, rnd=2.4); p.ink(p.poly([(x + z * 3.4, y - 5.6), (x + z * 7, y - 5), (x + z * 4.6, y - 2.6), (x + z * 6.6, y - .6), (x + z * 4, y + .6)]), BONE[0])
        return d
    if c > -.25: scarf()
    if c > -.1: fire(5, 1.)
    for sd in (1, -1):
        if math.cos(yaw + sd * 1.45) <= 0: horn(sd)
    p.put(p.oval(cx, cy - .5, rx, ry), HELM, 0, 5, rnd=10, dith=.25)
    p.put(p.poly([(cx - rx * .98, cy - 1), (cx + rx * .98, cy - 1), (cx + rx * .9, cy + ry * .62), (cx + rx * .5, cy + ry * 1.04), (cx - rx * .5, cy + ry * 1.04), (cx - rx * .9, cy + ry * .62)]), HELM, 0, 4, rnd=7, dith=.25)
    if c > -.55:
        f = max(.28, .5 + .5 * c); fx = cx + s * rx * .52; fw = rx * .74 * f; fy = cy + ry * .16; fh = ry * .56
        clip = p.oval(cx, cy, rx - 1.2, ry + 3)
        p.ink(np.maximum(np.minimum(p.oval(fx, fy, fw + 1.3, fh + 1.2), p.poly([(fx - fw * .52, fy), (fx + fw * .52, fy), (fx + fw * .34, cy + ry * .95), (fx - fw * .34, cy + ry * .95)])), clip), GOLD[1])
        p.ink(np.maximum(np.maximum(p.oval(fx - .3, fy - .5, fw + 1.1, fh + 1.), p.y - fy - 1), clip), GOLD[3])
        dark = np.maximum(np.minimum(p.oval(fx, fy, fw, fh), p.poly([(fx - fw * .44, fy), (fx + fw * .44, fy), (fx + fw * .26, cy + ry * .98), (fx - fw * .26, cy + ry * .98)])), clip)
        p.ink(dark, (7, 5, 22)); p.ink(np.maximum(dark, p.oval(fx, fy + fh * .9, fw * .9, fh * .5)), (14, 14, 48))
        EYE = [(255, 206, 104), (255, 238, 178), (255, 255, 246)]; gap = fw * .47
        for sg in (-1, 1):
            x = fx + sg * gap + s * 1.2; y = fy - .4; w = max(1.2, 2.9 * f); h = 4.1
            def eye(d, col): p.ink(np.maximum(np.maximum(d, dark + .4), clip), col)
            if mood == "blink": p.lid(x, y + 1.2, w + .3, EYE[0], 2.2, .9, np.maximum(dark + .4, clip))
            elif mood == "ouch": eye(p.bone(x + sg * w, y - 2.4, x - sg * w * .7, y, .85), EYE[1]); eye(p.bone(x - sg * w * .7, y, x + sg * w, y + 2.4, .85), EYE[1])
            elif mood == "happy": eye(p.bone(x - w, y + 1.4, x, y - 1.6, .9), EYE[1]); eye(p.bone(x, y - 1.6, x + w, y + 1.4, .9), EYE[1])
            else:
                d = p.oval(x, y, w, h)
                if mood == "mad": d = np.maximum(d, -p.poly([(x - 8, y - 9), (x + 8, y - 9), (x + 8, y - 1.2 - sg * 2.2 * 1), (x - 8, y - 1.2 + sg * 2.2 * 1)]) if sg < 0 else -p.poly([(x - 8, y - 9), (x + 8, y - 9), (x + 8, y - 3.4), (x - 8, y + 1.0)]))
                if mood == "sad": d = np.maximum(d, -p.poly([(x - 8, y - 9), (x + 8, y - 9), (x + 8, y - 1.6 + sg * 2), (x - 8, y - 1.6 - sg * 2)]))
                eye(d, EYE[0]); eye(np.maximum(d, p.oval(x, y + .4, w * .72, h * .74)), EYE[1]); eye(np.maximum(d, p.oval(x + .5, y - 1.2, w * .42, h * .34)), EYE[2])
        if c > 0: p.put(np.maximum(p.bone(fx, fy - fh - 1, cx + s * rx * .25, cy - ry * .98, 1.1), clip), GOLD, 2, 4, rnd=1.2)
        # the crack
        gx = cx + s * rx * .1 - rx * .45 * c
        q = [(gx, cy - ry * .95), (gx + 1.6, cy - ry * .72), (gx - .8, cy - ry * .58), (gx + 1.2, cy - ry * .4)]
        for m, n in zip(q, q[1:]): p.ink(np.maximum(p.bone(*m, *n, .55), clip), (5, 4, 14))
        p.ink(np.maximum(p.bone(*q[1], *q[2], .4), clip), FIRE[2])
    else:
        p.put(p.bone(cx - s * 3, cy - ry * .9, cx - s * 5, cy + ry * .5, 1.1), GOLD, 1, 4, rnd=1.2)
    for sd in (1, -1):
        if math.cos(yaw + sd * 1.45) > 0: horn(sd)
    if c <= -.1: fire(6, 1.05)
    p.put(p.poly([(cx - rx * .74, cy + ry * .84), (cx + rx * .74, cy + ry * .84), (cx + rx * .66, cy + ry * 1.04), (cx + rx * .2, cy + ry * 1.12), (cx - rx * .3, cy + ry * 1.1), (cx - rx * .66, cy + ry * 1.04)]), CAPE + [(220, 78, 66)], 0, 4, rnd=3)
    if c <= -.25: scarf()
    return p.line((4, 3, 14))
Y = [i / 8 * 6.283 for i in range(8)]
sheet("hat", dict(a=[hat(y, 0) for y in Y], b=[hat(y, .33) for y in Y], c=[hat(y, .66) for y in Y], blink=[hat(y, 0, 0, "blink") for y in Y], squash=[hat(y, .2, .3, "ouch") for y in Y], hot=[hat(y, .5, -.06, "mad", 1) for y in Y], ouch=[hat(y, .4, .05, "ouch") for y in Y]), 64, 64)

# the hand that owns the tower
def palm(t, curl=0., spread=1., eye=1., W=150, H=150):
    p = Pic(W, H); cx, cy = 75, 92; b = math.sin(t * 6.283) * 2
    p.put(p.bone(cx + 1, cy + 10, cx - 1, H + 16, 21, 17), PALE, 0, 3, rnd=15)
    for yy in range(3):
        y = cy + 28 + yy * 9; crease(p, [(cx - 12 + yy * 3 + i * 2.6, y + math.sin(i * .36) * 3.4) for i in range(10 - yy)], PALE[0], PALE[2], 1.)
    base = [(-25, 10, -62), (-19, -20, -24), (-5, -26, -6), (10, -24, 10), (24, -14, 28)]
    for i, (dx, dy, a0) in enumerate(base):
        a = R(180 + a0 * spread); L = [27, 25, 28, 25, 20][i] * (1 - curl * .3); q = (cx + dx, cy + dy + b)
        k1 = (q[0] - math.sin(a) * -L * .5 * -1, q[1] + math.cos(a) * L * .5); cv = curl * 1.9 * (1 if i else -1) * (1 if a0 <= 0 else -1) + math.sin(t * 6.283 + i) * .08
        k2 = (k1[0] + math.sin(a + cv) * -1 * L * -.45, k1[1] + math.cos(a + cv) * L * .45); k3 = (k2[0] + math.sin(a + cv * 1.8) * L * .34, k2[1] + math.cos(a + cv * 1.8) * L * .34)
        w = [7, 6, 6.2, 5.8, 5][i]
        p.put(p.bone(*q, *k1, w), PALE, 0, 4, rnd=5); p.put(p.bone(*k1, *k2, w * .85), PALE, 0, 4, rnd=4); p.put(p.bone(*k2, *k3, w * .75, w * .35), PALE, 0, 4, rnd=3)
        p.put(p.oval(*k1, w * .95, w * .8), PALE, 1, 4, rnd=3); p.ink(p.oval(k3[0], k3[1], w * .34, w * .4), (44, 16, 34))
    p.put(p.oval(cx, cy + b, 30, 26), PALE, 0, 4, rnd=16)
    for x0, y0, x1, y1, w in ((-24, -8, -15, 14, 4), (14, -16, 25, 4, -4), (-14, 17, 14, 18, 4)): crease(p, [(cx + x0 + (x1 - x0) * z / 8, cy + y0 + (y1 - y0) * z / 8 + math.sin(z / 8 * 3.14) * w + b) for z in range(9)], PALE[1], PALE[3], 1.1)
    if eye <= .2:
        p.lid(cx, cy + b, 13, (26, 6, 18), 7, 1.8)
        for i in range(-2, 3): p.ink(p.bone(cx + i * 4.6, cy + 2.6 + b - abs(i), cx + i * 6, cy + 6.4 + b - abs(i), .5), PALE[0])
    else: p.ink(p.oval(cx, cy + b, 13, 9.5 * eye), (26, 6, 18))
    if eye > .2:
        p.put(p.oval(cx, cy + b, 11.5, 8.2 * eye), ramp("5a1420 a52832 e2555a f7d0b8"), 1, 3, rnd=6); p.ink(p.oval(cx + math.sin(t * 6.283) * 3, cy + b, 4, 6 * eye), (20, 4, 14)); p.ink(p.oval(cx + 2, cy - 3 + b, 1.6, 1.6), (255, 240, 220))
    return p.line()
sheet("bighand", dict(idle=[palm(i / 8) for i in range(8)], fist=[palm(0, c, .6, 1 - c) for c in (0, .3, .6, .85, .85)], slap=[palm(0, c, q, .7) for c, q in ((.15, .7), (0, 1.2), (-.12, 1.5), (-.05, 1.3))], hurt=[palm(0, .35, .8, .06 + .1 * (i % 2)) for i in range(4)], point=[palm(0, .75 if i > 1 else .4 * i, .7, 1) for i in range(4)]), 150, 150)

# the auditor
PAP = ramp("2c2030 54414a 86705f b7a080 dcc9a2 f5ebcf")
COAT = ramp("04030c 0c0920 18143a 2a2459 453d85 6f66b5")
RED = ramp("24060f 58101f 9c2532 d8484a")
def paperhead(p, x, y, k, eye=0., op=0., tilt=0., look=0.):
    # k is size. crumpled, no face, one side in shadow
    R_ = lambda u, v: (x + (u * math.cos(tilt) - v * math.sin(tilt)) * k, y + (u * math.sin(tilt) + v * math.cos(tilt)) * k)
    L = [R_(*q) for q in ((-9, -10), (-10.5, -2), (-8.6, 5), (-6, 10), (-2.6, 14.5), (.5, 16), (.5, -11))]
    RR = [R_(*q) for q in ((.5, -11), (9, -9.5), (9.6, -1), (8, 6), (5.4, 11), (3, 14.8), (.5, 16))]
    p.put(p.poly(L), PAP, 1, 5, rnd=5 * k, dith=.2); p.put(p.poly(RR), PAP, 0, 4, rnd=6 * k, dith=.2)
    face_ = p.poly(L[:-1] + RR[-1:] + RR[1:-1][::-1] + [RR[0]]) + .6
    for pts, w in ((((-8, -7), (-4.5, -4.6), (-3.6, -1), (-1, 1.2)), .8), (((8, -6), (5, -2.4), (5.8, 1.6), (3.2, 4.4)), .8), (((-8.6, 3.4), (-5.4, 5), (-3.4, 8.6)), .7), (((-1, 1.2), (1.6, 5), (.4, 9.5), (1.4, 13.5)), .7), (((3.2, 4.4), (5.6, 7.6)), .6), (((-4.5, -4.6), (-.4, -7.4), (4.4, -7)), .6)):
        q = [R_(*z) for z in pts]; fine = []
        for a, b in zip(q, q[1:]):
            for z in range(4): fine.append((a[0] + (b[0] - a[0]) * z / 4, a[1] + (b[1] - a[1]) * z / 4))
        crease(p, fine + [q[-1]], PAP[1], PAP[4], w * max(.7, k * .62), face_)
    # shadow off the brim
    p.ink(np.maximum(p.poly([R_(*q) for q in ((-11, -12), (11, -12), (10.5, -6.6), (3, -8), (-5, -6.2), (-11, -7))]), face_), PAP[0])
    for sx, ln in ((-3.6, 9), (4.2, 6)):
        a, b = R_(sx, -1.4), R_(sx + .5, -1.4 + ln)
        p.ink(np.maximum(p.oval(*a, 2.1 * k, 1.35 * k, tilt), face_), PAP[0]); p.ink(np.maximum(p.bone(*a, *b, .75 * k, .3 * k), face_), (20, 12, 26))
    if eye > .05:
        a = R_(.4, -.6); p.ink(np.maximum(p.oval(*a, 7.2 * k, 5 * k * eye, tilt), face_), (20, 4, 14)); p.put(np.maximum(p.oval(*a, 6.2 * k, 4.1 * k * eye, tilt), face_), RED, 0, 3, rnd=3 * k); c_ = R_(.4 + look * 2, -.6); p.ink(np.maximum(p.oval(*c_, 1.4 * k, 3.2 * k * eye, tilt), face_), (10, 2, 8)); c_ = R_(1.6 + look, -2); p.ink(np.maximum(p.oval(*c_, .8 * k, .7 * k), face_), (255, 220, 210))
    if op:
        m = [R_(*q) for q in ((-4.5, 8.6), (-2, 7.6), (.6, 8.8), (3, 7.6), (5, 8.4), (3.6, 10.2 + op * 1.6), (.8, 9.8 + op * 2.4), (-2.4, 10.4 + op * 1.8))]
        p.ink(np.maximum(p.poly(m), face_), (16, 6, 18))
def tophat(p, x, y, k, tilt=0.):
    R_ = lambda u, v: (x + (u * math.cos(tilt) - v * math.sin(tilt)) * k, y + (u * math.sin(tilt) + v * math.cos(tilt)) * k)
    p.put(p.poly([R_(*q) for q in ((-8.6, -10), (-9.8, -19), (-8.4, -30), (-3, -33), (2, -31.6), (8.6, -34), (9.6, -24), (8.4, -10))]), COAT, 0, 4, rnd=6 * k, dith=.25)
    p.put(p.poly([R_(*q) for q in ((-8.9, -11), (-9.4, -15.8), (-5, -14.2), (0, -13.6), (5, -14.2), (9.1, -16), (8.7, -11), (5, -9.5), (0, -8.8), (-5, -9.4))]), RED, 0, 3, rnd=2.4 * k)
    p.put(p.poly([R_(*q) for q in ((-17, -11.6), (-14.4, -13.2), (-10, -12), (-5, -10.2), (0, -9.5), (5, -10.2), (10, -12), (14.6, -13.8), (17.4, -12), (14, -9.4), (8, -6.8), (0, -5.6), (-8, -6.6), (-13.6, -8.8))]), COAT, 1, 5, rnd=2.6 * k)
    p.ink(p.poly([R_(*q) for q in ((4, -26), (6.6, -25), (5.6, -21.6), (3.4, -22.6))]), COAT[1])
def glove(p, x, y, a, k=1., curl=0., flipx=1, stamp=False):
    # a loose hand, wrist just ends
    d = R(a)
    if stamp:
        q = (x + math.sin(d) * 16 * k, y + math.cos(d) * 16 * k); nx, ny = math.cos(d), -math.sin(d)
        p.put(p.bone(x, y, *q, 2 * k), WOOD, 1, 4); p.put(p.bone(q[0] - nx * 6 * k, q[1] - ny * 6 * k, q[0] + nx * 6 * k, q[1] + ny * 6 * k, 3.6 * k), RUST, 0, 4, rnd=3); p.put(p.bone(q[0] - nx * 5 * k + math.sin(d) * 4, q[1] - ny * 5 * k + math.cos(d) * 4, q[0] + nx * 5 * k + math.sin(d) * 4, q[1] + ny * 5 * k + math.cos(d) * 4, 1.5 * k), RED, 0, 3)
    for i in range(3): p.put(p.oval(x - math.sin(d) * (7 + i * 3.4) * k + (i % 2) * 1.4, y - math.cos(d) * (7 + i * 3.4) * k, (2.4 - i * .6) * k, (2 - i * .5) * k), COAT, 1, 4)
    p.put(p.oval(x - math.sin(d) * 4 * k, y - math.cos(d) * 4 * k, 4.2 * k, 2.6 * k, -d), RED, 0, 3, rnd=2)
    for f in range(5):
        u = f - 2; fa = d + u * .34 * (1 - curl * .6) ; j = pt((x + math.cos(d) * u * 1.5 * k, y - math.sin(d) * u * 1.5 * k), fa, (6.4 - abs(u) * .5) * k); q = pt(j, fa + curl * 1.5 * flipx, (6.4 - abs(u) * 1.1) * k * (1 - curl * .3)); e = pt(q, fa + curl * 2.6 * flipx, (4 - abs(u) * .5) * k * (1 - curl * .3))
        p.put(p.bone(x, y, *j, 2.1 * k, 1.7 * k), PALE, 0, 4, rnd=2); p.put(p.bone(*j, *q, 1.6 * k, 1.3 * k), PALE, 1, 4, rnd=1.6); p.put(p.bone(*q, *e, 1.2 * k, .5), PALE, 1, 4, rnd=1.4)
    p.put(p.oval(x, y, 4.4 * k, 3.9 * k, -d), PALE, 1, 4, rnd=3.4)
def suit(t, l=(-38, 8, -20), r=(40, 6, 20), head=0, eye=0., op=0., curl=(.1, .1), stamp=True, sq=0., W=200, H=160, spread=1.):
    p = Pic(W, H); k = t * 6.283; b = math.sin(k) * 2.2; cx = 100; top = 62 + b + sq * 8; hem = 150
    edge = []; n = 11
    for i in range(n):
        u = i / (n - 1) * 2 - 1; x = cx + u * 33 * spread + math.sin(k + i * 1.4) * 1.6; edge.append((x - 2.6, hem - 7 - (1 - u * u) * 5 + math.sin(k + i) * 1.5)); edge.append((x + 2.4, hem - 18 - (i * 7 % 6)))
    # pages slipping out from under it
    for i in range(5):
        u = (i - 2) / 2; x = cx + u * 24; y = hem - 12; s_ = math.sin(k + i * 1.9) * 3
        p.put(p.poly([(x - 4, y - 12), (x + 4, y - 11), (x + 5 + s_, y + 8 + (i % 2) * 4), (x - 1 + s_, y + 5 + (i % 2) * 3), (x - 5 + s_, y + 9)]), PAP, 0, 3, rnd=4, dith=.15)
    shape = [(cx - 5, top - 2), (cx - 15, top + 4), (cx - 21, top + 14), (cx - 24, top + 34), (cx - 28 * spread, hem - 26)] + edge + [(cx + 28 * spread, hem - 26), (cx + 24, top + 34), (cx + 21, top + 14), (cx + 15, top + 4), (cx + 5, top - 2)]
    body = p.poly(shape); p.put(body, COAT, 0, 4, rnd=17, dith=.25)
    # long soft folds, they widen towards the hem
    for x0, x1, w in ((-9, -17, 2.2), (8, 15, 2.4), (-1, -4, 1.7), (15, 25, 1.6), (-16, -25, 1.4)):
        pts = [(cx + x0 + (x1 - x0) * (z / 8) ** 1.4 + math.sin(k + z * .5) * .5, top + 24 + z * 8) for z in range(9)]
        for i in range(8):
            v = i / 8; p.ink(np.maximum(p.bone(*pts[i], *pts[i + 1], .4 + w * v), body + 1.5), COAT[0 if x0 > -5 else 1]); 
        for i in range(2, 8): p.ink(np.maximum(p.bone(pts[i][0] - .8 - w * i / 8, pts[i][1], pts[i + 1][0] - .8 - w * (i + 1) / 8, pts[i + 1][1], .45 + i * .04), body + 1.5), COAT[3])
    # ledger on a chain
    bx, by = cx - 11 + math.sin(k) * 1.2, top + 47
    for i in range(6): p.put(p.oval(cx - 2 - i * 1.6, top + 22 + i * 3.6 + math.sin(i) * .6, 1.4, 1.1), GOLD, 1, 4)
    p.put(p.poly([(bx - 8, by - 8), (bx + 7, by - 9.4), (bx + 8.4, by + 8), (bx - 7, by + 9.6)]), RED, 0, 3, rnd=3); p.put(p.poly([(bx + 6.4, by - 8), (bx + 9, by - 7), (bx + 10, by + 7), (bx + 7.8, by + 8)]), PAP, 1, 4); p.put(p.oval(bx - .5, by, 2.6, 2.6), GOLD, 1, 4)
    # collar stands up behind the face
    hx, hy = cx + math.sin(R(head)) * 6, top - 13 + sq * 4
    p.put(p.poly([(cx - 20, top + 15), (cx - 19, top - 4), (cx - 21, top - 20), (cx - 12, top - 10), (cx - 4, top + 8), (cx, top + 16)]), COAT, 0, 4, rnd=6); p.put(p.poly([(cx + 20, top + 15), (cx + 19, top - 4), (cx + 21, top - 20), (cx + 12, top - 10), (cx + 4, top + 8), (cx, top + 16)]), COAT, 1, 5, rnd=6)
    paperhead(p, hx, hy, 1.35, eye, op, R(head) * .5); tophat(p, hx, hy, 1.35, R(head) * .5 - .04)
    p.put(p.poly([(cx - 5, top + 9), (cx, top + 12), (cx + 5, top + 9), (cx + 2.4, top + 14), (cx + 4, top + 27), (cx, top + 33), (cx - 4, top + 27), (cx - 2.4, top + 14)]), RED, 0, 3, rnd=3)
    glove(p, cx + l[0], top + 34 + l[1] + math.sin(k + 1) * 2.4, l[2], 1.15, curl[0], -1); glove(p, cx + r[0], top + 34 + r[1] + math.sin(k + 2.4) * 2.4, r[2], 1.15, .95 if stamp else curl[1], 1, stamp)
    return p.line()
sheet("auditor", dict(idle=[suit(i / 6, (-42, 14, -16), (44, 12, 16)) for i in range(6)], up=[suit(.1, (-44, 14, -20), (46 + i * 2, 4 - i * 18, 20 + i * 48), head=-i * 3, curl=(.1, .3)) for i in range(4)], stamp=[suit(.2, (-46, 10, -30), q, head=h, curl=(.2, .3), sq=z) for q, h, z in (((50, -46, 150), -8, 0), ((56, -6, 60), 10, .3), ((52, 22, 6), 14, .8), ((50, 20, 8), 8, .4))], call=[suit(.3, (-46 - i * 5, 6 - i * 17, -60 - i * 34), (46 + i * 5, 6 - i * 17, 60 + i * 34), eye=i / 3, op=i / 3, curl=(0, 0), stamp=False, spread=1 + i * .06) for i in range(4)], hurt=[suit(i / 4, (-58, -18, -110), (60, -10, 100), head=-16 + i * 3, eye=.5 + .3 * (i % 2), op=1, stamp=False, sq=.3) for i in range(4)], point=[suit(.4, (-42, 16, -14), (40 + i * 11, 6 - i * 4, 30 + i * 20), head=i * 2, curl=(.1, .2 * i), stamp=False) for i in range(4)], clap=[suit(.5, (-58 + i * 18, 4, 60), (58 - i * 18, 4, -60), eye=.2 * i, curl=(0, 0), stamp=False) for i in range(4)]), 200, 160)


# whats under the hat. all of him doesnt fit on screen
def giant(t, mouth=.2, eye=1., look=0., W=300, H=230):
    p = Pic(W, H); cx = 150; k = t * 6.283; b = math.sin(k) * 2
    # shoulders are a pile of coat, loose pages sticking out
    for i in range(7):
        u = i / 6; x = 14 + u * 272; y = 226 - math.sin(u * 3.14) * 34 + math.sin(k + i * 2) * 1.5
        p.put(p.poly([(x - 10, y + 20), (x - 6, y - 14 - (i * 13 % 9)), (x + 6, y - 10 - (i * 7 % 8)), (x + 11, y + 18)]), PAP, 0, 3, rnd=6)
    for x, y, rx, ry in ((40, 232, 56, 34), (260, 232, 56, 36), (96, 222, 52, 32), (204, 222, 54, 32), (150, 226, 60, 30)): p.put(p.oval(x, y + b * .5, rx, ry), COAT, 0, 4, rnd=20, dith=.25)
    p.put(p.poly([(74, 230), (84, 170 + b), (97, 138 + b), (116, 178 + b), (122, 230)]), COAT, 0, 4, rnd=12); p.put(p.poly([(226, 230), (218, 168 + b), (203, 136 + b), (184, 178 + b), (178, 230)]), COAT, 1, 5, rnd=12)
    q = 5.6; y0 = 106 + b
    paperhead(p, cx, y0, q, 0, 0, .02, 0)
    ey = y0 - 2
    if eye <= .2:
        lid = [(cx - 37 + i * 7.4, ey + 2 + math.sin(i / 10 * 3.14) * 11) for i in range(11)]; crease(p, lid, (22, 5, 16), PAP[4], 2.6)
        for i in range(2, 9): p.ink(p.bone(lid[i][0], lid[i][1], lid[i][0] + (i - 5) * 1.4, lid[i][1] + 6, .6), PAP[0])
    else: p.ink(p.oval(cx, ey, 38, 27 * eye), (22, 5, 16))
    if eye > .2:
        p.put(p.oval(cx, ey, 34, 23 * eye), ramp("5a2430 a8605c d8a894 f2d8c4 fff4e8"), 0, 4, rnd=16)
        for i in range(11):
            a = i * .571 + .2; pts = [(cx + math.cos(a + z * .07 * (1 if i % 2 else -1)) * (33 - z * 3.1), ey + math.sin(a + z * .07 * (1 if i % 2 else -1)) * (22 - z * 2.1) * eye) for z in range(5)]
            for m, n in zip(pts, pts[1:]): p.ink(p.bone(*m, *n, .5), RED[2])
        p.put(p.oval(cx + look * 12, ey, 15, 16 * eye), RED, 0, 3, rnd=8); p.ink(p.oval(cx + look * 13, ey, 4.6, 12 * eye), (10, 2, 8)); p.ink(p.oval(cx + look * 12 + 6, ey - 7, 2.8, 2.8), (255, 255, 255))
    m = 7 + mouth * 30; my = y0 + 49
    gum = p.poly([(cx - 36, my - 2), (cx - 20, my - m * .46), (cx, my - m * .4), (cx + 20, my - m * .48), (cx + 37, my - 1), (cx + 22, my + m * .5), (cx, my + m * .6), (cx - 22, my + m * .48)])
    p.ink(gum - 2, PAP[0]); p.ink(gum, (14, 4, 12))
    for i in range(10):
        u = i / 9 * 2 - 1; x = cx + u * 30; L = (5 + (i * 5 % 4)) * (.45 + mouth * .7); arch = (1 - u * u)
        p.put(np.maximum(p.poly([(x - 3.4, my - m * .46 * arch - 2), (x + 3.4, my - m * .46 * arch - 2), (x + .8, my - m * .46 * arch + L), (x - .8, my - m * .46 * arch + L)]), gum - 1), BONE, 1, 5, rnd=2); p.put(np.maximum(p.poly([(x - 3.2, my + m * .56 * arch + 2), (x + 3.2, my + m * .56 * arch + 2), (x + .8, my + m * .56 * arch - L * .85), (x - .8, my + m * .56 * arch - L * .85)]), gum - 1), BONE, 0, 4, rnd=2)
    p.put(p.poly([(138, 196 + b), (162, 196 + b), (156, 208 + b), (166, 240), (134, 240), (144, 208 + b)]), RED, 0, 3, rnd=7)
    tophat(p, cx, y0, q, -.03); return p.line()
sheet("giant", dict(idle=[giant(i / 6, .15 + .06 * math.sin(i), 1, math.sin(i / 6 * 6.283)) for i in range(6)], roar=[giant(0, m, 1.1) for m in (.4, .8, 1.1, 1.0)], shut=[giant(0, .05, e) for e in (.5, .08, .08, .08)], hurt=[giant(0, .8, .3 + .3 * (i % 2), (i % 2) * 2 - 1) for i in range(4)]), 300, 230)

# faces for the talking box. rows are moods, 3 across: shut, open, blink
F = 72
def face(name, moods, draw):
    sheet("face_" + name, {m: [draw(m, 0, 0), draw(m, 1, 0), draw(m, 0, 1)] for m in moods}, F, F)
def rimmy(m, op, bl):
    p = Pic(F, F); sq = {"shock": -.16, "flat": .2, "happy": .03, "scared": .1}.get(m, 0) + op * .04
    g = 68; h = 50 * (1 - sq); w = 33 * (1 + sq * .4); cx = 36; t = g - h
    p.put(p.poly([(cx - w, g - h * .26), (cx - w * .96, g - h * .45), (cx - w * .8, g - h * .68), (cx - w * .5, g - h * .9), (cx - w * .18, t), (cx + w * .18, t), (cx + w * .5, g - h * .9), (cx + w * .8, g - h * .68), (cx + w * .96, g - h * .45), (cx + w, g - h * .26), (cx + w * .9, g), (cx - w * .9, g)]), SLIME, 1, 4, rnd=22, dith=.3)
    p.ink(p.oval(cx - w * .42, t + h * .22, 8, 3.6, -.5), SLIME[5]); p.ink(p.oval(cx - w * .68, t + h * .42, 2.2, 1.8), SLIME[5])
    for a, b, r in ((.4, .3, 2), (.55, .5, 1.2), (-.2, .82, 1.5)): p.put(p.oval(cx + w * a, t + h * b, r, r), [SLIME[3], SLIME[4], SLIME[5]])
    e = (5, 14, 44); y = g - h * .42
    for s in (-1, 1):
        x = cx + s * 13
        if bl and m in ("ok", "smug", "shock"): p.lid(x, y + 1, 5.4, e, 4, 1.4); continue
        if m == "ok": p.ink(p.bone(x - s * 5.5, y + 2.6, x + s * 5, y - 1.6, 1.7), e); p.ink(p.oval(x + s * 1, y + 1.2, 2.6, 2.4), e); p.ink(p.oval(x + s * 1 - 1, y + .4, .9, .9), SLIME[5])
        if m == "smug": p.ink(p.poly([(x - 6, y + (1 if s < 0 else -1.6)), (x, y - 2), (x + 6, y + (-1.6 if s < 0 else 1)), (x + 4, y + 1.2), (x - 4, y + 1.2)]), e); p.ink(p.oval(x + 2, y + 1.6, 2.5, 2.1), e); p.ink(p.oval(x + 1.4, y + .9, .7, .7), SLIME[5])
        if m == "scared": p.ink(p.bone(x + s * 5, y - 5, x - s * 4, y, 1.5), e); p.ink(p.bone(x - s * 4, y, x + s * 5, y + 5, 1.5), e)
        if m == "happy": p.ink(p.bone(x - 5, y + 2, x, y - 3, 1.5), e); p.ink(p.bone(x, y - 3, x + 5, y + 2, 1.5), e)
        if m == "flat": p.ink(p.poly([(x - 6, y - 1.4), (x, y - 2.4), (x + 6, y - 1.4), (x + 4, y + .6), (x - 4, y + .6)]), e); p.ink(p.oval(x + 1.4, y + .8, 2.5, 1.9), e); p.ink(p.oval(x + .7, y + .3, .7, .6), SLIME[5])
        if m == "shock": p.ink(p.oval(x, y, 5.5, 6.2), (240, 250, 255)); p.ink(p.oval(x, y, 1.8, 2), e)
    my = y + 11
    if op or m == "shock": p.ink(p.oval(cx, my, 5 if op else 3, 3.6 if op else 3), (70, 14, 50)); p.ink(p.oval(cx, my + 1.6, 2.8, 1.3), (226, 110, 140))
    elif m in ("happy", "smug"): p.ink(p.bone(cx - 4, my - 1, cx, my + 1.4, .9), e); p.ink(p.bone(cx, my + 1.4, cx + 5, my - 1.6, .9), e)
    elif m == "scared":
        for i in range(4): p.ink(p.bone(cx - 6 + i * 3, my + (i % 2) * 2, cx - 3 + i * 3, my + ((i + 1) % 2) * 2, .8), e)
    elif m == "flat": p.lid(cx, my + 1, 3.6, e, -1.6, .8)
    if m in ("scared", "flat"): p.ink(p.oval(cx + w * .84, t + 12, 2.4, 4.4), SLIME[5])
    if m == "happy":
        for s in (-1, 1): p.ink(p.oval(cx + s * 22, y + 7, 4, 1.8), (120, 150, 240))
    return p.line((8, 20, 60))
face("rimmy", ["ok", "smug", "scared", "happy", "flat", "shock"], rimmy)
def bust(m, op, bl, who):
    p = Pic(F, F); cx, cy = 37, 31; r = 20; j = op * 3
    if who == "ida":
        p.put(p.poly([(6, 72), (14, 54), (30, 50), (46, 50), (62, 55), (70, 72)]), RAG, rnd=10)
        p.put(p.poly([(18, 52), (58, 52), (50, 64), (36, 60), (22, 66)]), [(40, 20, 30), (92, 40, 44), (150, 72, 60), (200, 120, 90)], rnd=6)
    else:
        p.put(p.poly([(0, 72), (4, 54), (24, 48), (50, 48), (70, 54), (72, 72)]), IRON, 0, 4, rnd=10); p.put(p.oval(7, 60, 13, 11), IRON, 0, 5, rnd=8); p.put(p.oval(66, 60, 13, 11), IRON, 0, 5, rnd=8)
        p.put(p.poly([(24, 50), (52, 50), (46, 64), (38, 58), (28, 66)]), CAPE, rnd=5)
    p.put(p.oval(cx, cy, r, r * .95), BONE, rnd=15)
    p.put(p.poly([(cx - 13, cy + 11), (cx + 16, cy + 11), (cx + 13, cy + 25 + j), (cx - 8, cy + 24 + j)]), BONE, 0, 4, rnd=6)
    for dx, rx in ((-6, 5.6), (10, 5.2)):
        p.ink(p.oval(cx + dx, cy + 4, rx, 6.4), (14, 7, 22))
        ry = {"flat": 1.6, "sad": 1.7, "mad": 2.}.get(m, 2.6)
        gl = (255, 196, 92) if who == "pike" else (150, 235, 190)
        if bl: p.lid(cx + dx + .6, cy + 5, 3, gl, 2.4, .9)
        else: p.ink(p.oval(cx + dx + 1, cy + 4.8, 2.5, ry), gl); p.ink(p.oval(cx + dx + 1, cy + 4.6, 1, min(1, ry)), (255, 250, 220))
        if m == "flat" and not bl: p.put(p.poly([(cx + dx - 6, cy - 2), (cx + dx + 6, cy - 2), (cx + dx + 4.6, cy + 3.2), (cx + dx, cy + 4), (cx + dx - 4.6, cy + 3.2)]), BONE, 0, 3, rnd=2.5)
        if m in ("mad", "taunt"): p.put(p.poly([(cx + dx - 6.5, cy - 4 + (dx < 0) * -1), (cx + dx + 6.5, cy - 3 + (dx < 0) * 3), (cx + dx + 5, cy + .5 + (dx < 0) * 2), (cx + dx - 6, cy - 1)]), BONE, 1, 3)
        if m == "sad": p.put(p.poly([(cx + dx - 6.5, cy - 2 + (dx > 0) * -3), (cx + dx + 6.5, cy - 5 + (dx > 0) * 5), (cx + dx + 6, cy - 1 + (dx > 0) * 2), (cx + dx - 6, cy + 1 - (dx > 0) * 2)]), BONE, 1, 3)
    p.ink(p.poly([(cx + 1, cy + 9), (cx + 4, cy + 9), (cx + 3, cy + 13)]), (30, 16, 34))
    if op: p.ink(p.poly([(cx - 7, cy + 18), (cx + 11, cy + 18), (cx + 10, cy + 18 + j), (cx - 6, cy + 18 + j)]), (24, 10, 24))
    for k in range(6): p.ink(p.bone(cx - 7 + k * 3.4, cy + 15, cx - 7 + k * 3.4, cy + 19, .4), (60, 40, 54)); p.ink(p.bone(cx - 6 + k * 3.2, cy + 18.5 + j, cx - 6 + k * 3.2, cy + 21.5 + j, .4), (60, 40, 54))
    p.ink(p.bone(cx - 10, cy - 16, cx - 5, cy - 9, .4), (110, 84, 92)); p.ink(p.bone(cx - 5, cy - 9, cx - 8, cy - 5, .4), (110, 84, 92))
    if who == "ida":
        p.put(p.poly([(cx - 20, cy - 4), (cx - 18, cy - 15), (cx - 8, cy - 22), (cx + 6, cy - 23), (cx + 17, cy - 16), (cx + 20, cy - 5), (cx + 14, cy - 11), (cx, cy - 13.5), (cx - 14, cy - 10)]), [(30, 34, 62), (48, 60, 100), (80, 98, 146), (126, 146, 190)], rnd=5); p.put(p.oval(cx + 3, cy - 17, 3.4, 3.4), GOLD, 1)
    else:
        p.put(p.poly([(cx - 22, cy + 6), (cx - 21, cy - 12), (cx - 8, cy - 24), (cx + 8, cy - 24), (cx + 22, cy - 11), (cx + 23, cy + 6), (cx + 17, cy - 3), (cx + 6, cy - 5), (cx + 3, cy + 6), (cx, cy - 4), (cx - 12, cy - 4), (cx - 17, cy + 6)]), IRON, 0, 5, rnd=9)
        for s in (-1, 1): p.put(p.poly([(cx + s * 17, cy - 15), (cx + s * 28, cy - 20), (cx + s * 33, cy - 30), (cx + s * 26, cy - 27), (cx + s * 12, cy - 22)]), BONE, 0, 4, rnd=5)
    return p.line()
face("ida", ["ok", "sad", "flat", "happy"], lambda m, o, b: bust(m, o, b, "ida"))
face("pike", ["ok", "taunt", "sad", "flat"], lambda m, o, b: bust(m, o, b, "pike"))
def me(m, op, bl):
    b = hat(.55, .2 + op * .4, 0, "blink" if bl else {"hot": "mad"}.get(m, m), .5 if m == "hot" else 0); p = Pic(F, F)
    z = np.repeat(np.repeat(b.c[12:48, 12:48], 2, 0), 2, 1); p.c[:] = z; return p
face("helmet", ["ok", "hot", "ouch", "sad", "happy"], me)

# more faces
# hanne, one pixel at a time. (row, where it starts, pixels). shown doubled
HANNE = [(1, 15, "rrrrr"), (2, 13, "rrbYyybrr"), (3, 11, "rbYYyyyyyybr"), (4, 10, "rbYYyyyyyyyybr"), (5, 9, "rbYYyyyybyyyyybr"), (6, 9, "bYYyyyyyybyyyyybr"),
(7, 8, "rbYYyyWWyybyyWyybbr"), (8, 8, "rYYyWWWyyybyWWyyybr"), (9, 8, "rYYyyyyyyyrbyyyybYbr"), (10, 8, "rYyyyyyyyyrbyybyybYr"), (11, 7, "rbYyybyyyyyrbybyybYyr"),
(12, 7, "rbYybryyyyrsrbyrrbYyr"), (13, 7, "rbYyrsryybrSsrrSsbYyr"), (14, 7, "rbYyrSSryrSSSSSSsbYyr"), (15, 7, "rbYyrSSSrSSSDDDDrbYyr"), (16, 7, "rbYyrDDDSSSSoDeSrbYyr"),
(17, 7, "rbYyroDeSSSSSssSrbYyr"), (18, 7, "rbYyrcsSLSSSSSccrbYyr"), (19, 7, "rbYyrSSSSSSSSSSsrbYyr"), (20, 7, "rbYyrrSSSmSSSSSsrbYyr"), (21, 7, "rbYyyrrSSSSSSSsrrbYyr"),
(22, 7, "rbYyyPrrsSSSSsrPrbYyr"), (23, 6, "rbYYyyPPPPksskPPPrbYyyr"), (24, 6, "rbYyyrPrPPPkssPPPrrbYyr"), (25, 5, "rbYYyrPPzzsssSzzPPrrbYYr"), (26, 5, "rbYyrPgGzzssszzGGgPrbYyr"),
(27, 4, "rbYyrPgGHGzzszzGGGGgPrbYyr"), (28, 4, "rbYyrPgGHHGzzzGGGGGgPrbYyr"), (29, 3, "rbYYyrPgGHHGGzGGGgGGGgPrbYYyr"), (30, 3, "rbYyrPgGHHGGeHeGGgGGGGgPrbYyr"), (31, 3, "rbYyrPgGHGGGGeGGGGgGGGgPrbYyr"),
(32, 4, "rbYyrPgGHGGgGgGGGgGGGgPrbYr"), (33, 4, "rrYyrPgGGGGgGGgGGGgGGgPrbYr"), (34, 5, "rbYrPggGGGgGGgGGGggGgPrYr"), (35, 5, "rryrPggGGggGGgGGgGGgPPrr"),
# hair that wont sit flat, all of it grows out of something
(0, 18, "bb"), (1, 20, "b"), (18, 6, "b"), (19, 5, "rb"), (20, 4, "r"), (19, 28, "b"), (20, 28, "bb"), (21, 29, "r"), (25, 30, "b"), (26, 30, "bb"), (27, 31, "br"), (28, 32, "b"), (27, 3, "b"), (28, 2, "rb"), (29, 2, "r"), (10, 7, "b"), (9, 6, "r"),
# leaf
(4, 25, "HG"), (5, 24, "HGg"), (6, 24, "GGg"), (7, 24, "Gg"), (7, 27, "G"), (6, 27, "g")]
def hanne(m, op, bl):
    COL = dict(P=(62, 22, 44), r=(140, 70, 64), b=(198, 138, 88), y=(240, 196, 132), Y=(252, 218, 164), W=(255, 242, 206), S=(252, 218, 206), s=(240, 178, 176), L=(255, 244, 236), k=(196, 92, 108), c=(248, 176, 172), m=(206, 122, 122), D=(34, 16, 32), e=(64, 150, 112), o=(240, 222, 232), G=(34, 138, 100), g=(16, 84, 76), H=(96, 196, 138), z=(246, 206, 124))
    g = np.zeros((36, 36, 4), np.uint8)
    def lay(y, x, t):
        for i, ch in enumerate(t):
            if ch in COL and 0 <= x + i < 36: g[y, x + i] = (*COL[ch], 255)
    for q in HANNE: lay(*q)
    # wipe the eyes and mouth, then put the mood in
    NEAR = {"ok": ["SSSS", "DDDD", "oDeS", "SssS"], "smug": ["SSSS", "SSSS", "DDDD", "SDeS"], "happy": ["SSSS", "SDDS", "DSSD", "SSSS"], "sad": ["SDSS", "SDDS", "oDeD", "SssS"], "mad": ["SSSD", "SDDD", "DDeS", "SssS"], "huh": ["DDDS", "oooS", "oDoS", "oooS"], "shock": ["SDDD", "DoDo", "SoDe", "SooS"], "tsun": ["SSSS", "SDDD", "SSDe", "SccS"], "shy": ["SSSS", "DDDS", "DeoS", "cccc"]}
    FAR = {"ok": ["SSS", "DDD", "oDe", "SsS"], "smug": ["SSS", "SSS", "DDD", "SDe"], "happy": ["SSS", "SDS", "DSD", "SSS"], "sad": ["SSD", "SDD", "DeD", "SsS"], "mad": ["DSS", "DDS", "oDD", "SsS"], "huh": ["DDD", "ooo", "oDo", "ooo"], "shock": ["DDS", "oDo", "oDe", "SoS"], "tsun": ["SSS", "DDD", "SDe", "ccS"], "shy": ["SSS", "DDD", "Deo", "ccc"]}
    SHUT = (["SSSS", "SSSS", "DSSD", "SDDS"], ["SSS", "SSS", "DSD", "SDS"])
    n, f = (SHUT if bl and m != "happy" else (NEAR[m], FAR[m]))
    for j in range(4): lay(14 + j, 19, n[j]); lay(15 + j, 12, f[j])
    lay(20, 14, "SSSSSS"); lay(19, 14, "SSSSSS"); lay(21, 14, "SSSSS")
    if op: lay(20, 16, "kk"); lay(21, 16, "cc") if m in ("mad", "happy") else None
    elif m == "happy": lay(19, 15, "m"); lay(20, 16, "mm"); lay(19, 18, "m")
    elif m == "smug": lay(20, 16, "mm"); lay(19, 18, "m")
    elif m in ("sad", "mad"): lay(20, 16, "mm"); lay(21, 15, "m"); lay(21, 18, "m")
    elif m == "huh": lay(20, 16, "kk"); lay(21, 16, "kk")
    elif m == "shock": lay(20, 16, "k"); lay(21, 16, "k")
    elif m == "tsun": lay(20, 17, "mm"); lay(21, 16, "m")
    elif m == "shy": lay(20, 15, "m"); lay(21, 16, "m"); lay(20, 17, "m")
    else: lay(20, 16, "mm")
    if m in ("happy", "mad", "smug"): lay(18, 21, "cc"); lay(19, 12, "c")
    if m == "sad": g[19, 12] = g[20, 13] = (160, 214, 250, 255)
    if m in ("tsun", "shy"): lay(18, 20, "ccc"); lay(19, 20, "cc"); lay(19, 12, "cc")
    if m == "shy": lay(18, 15, "ccc"); lay(18, 12, "ccc")
    # ears. they give her away every time
    EAR = {"up": [(12, 30, "kk"), (13, 28, "sSSk"), (14, 27, "sSSk"), (15, 26, "kSsk"), (16, 27, "k")], "mid": [(13, 30, "kk"), (14, 27, "sSSSk"), (15, 26, "kSssk"), (16, 27, "kk")], "down": [(14, 27, "sSSk"), (15, 26, "kSSSsk"), (16, 28, "kssk"), (17, 31, "k")]}
    for e in EAR[{"mad": "up", "shock": "up", "huh": "up", "sad": "down", "shy": "down"}.get(m, "mid")]: lay(*e)
    lay(15, 5, "ks") if m not in ("sad", "shy") else lay(16, 5, "ks"); lay(16, 5, "ks") if m not in ("sad", "shy") else lay(17, 5, "kk")
    q = Pic(F, F); q.c[:] = np.repeat(np.repeat(g, 2, 0), 2, 1); return q
face("hanne", ["ok", "smug", "happy", "sad", "mad", "shock", "huh", "tsun", "shy"], hanne)
def aud(m, op, bl):
    p = Pic(F, F); t = -.14 if m == "flat" else .04
    p.put(p.poly([(0, 72), (6, 58), (22, 50), (52, 50), (66, 57), (72, 72)]), COAT, 0, 4, rnd=10, dith=.2)
    p.put(p.poly([(6, 72), (10, 52), (17, 36), (27, 54), (29, 72)]), COAT, 0, 4, rnd=6)
    paperhead(p, 36, 37, 1.62, {"mad": .9}.get(m, 0) * (.1 if bl else 1), op, t)
    p.put(p.poly([(66, 72), (63, 52), (57, 37), (48, 56), (45, 72)]), COAT, 1, 5, rnd=6); p.put(p.poly([(32, 63), (41, 63), (40, 68), (43, 72), (30, 72), (34, 68)]), RED, 0, 3, rnd=3)
    tophat(p, 36, 37, 1.62, t - .04); return p.line()
face("auditor", ["ok", "flat", "mad"], aud)
import json
json.dump(SIZES, open(os.path.join(OUT, "sizes.json"), "w"))
