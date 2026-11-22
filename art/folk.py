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

class Pic:
    def __init__(s, w, h):
        s.w, s.h = w, h; s.c = np.zeros((h, w, 4), np.uint8)
        s.y, s.x = np.mgrid[0:h, 0:w] + .5
    def put(s, d, pal, lo=0, hi=None, rnd=3.0, flat=False, dith=.35):
        hi = len(pal) - 1 if hi is None else hi
        on = d < 0
        if not on.any(): return
        deep = np.clip(-d / rnd, 0, 1); z = np.sqrt(np.clip(1 - (1 - deep) ** 2, 0, 1))
        gy, gx = np.gradient(z * rnd)
        l = gx * .62 + gy * .78
        v = .52 + l * .5 + (0 if flat else (deep - .5) * .12)
        chk = ((s.x.astype(int) + s.y.astype(int)) % 2 - .5) * dith / max(1, hi - lo)
        i = np.clip(np.round(lo + (v + chk) * (hi - lo)), lo, hi).astype(int)
        s.c[on] = np.dstack([np.array(pal)[i], np.full(i.shape, 255)])[on]
    def ink(s, d, col): s.c[d < 0] = (*col, 255)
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
    leg(k["rl"], k["rk"], False)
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
    else: arm(k["ra"], k["rb"], False, weapon)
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
            m = (who == i) & (src[..., 3] > 0); yy, xx = np.nonzero(m)
            c, s = math.cos(an[i]), math.sin(an[i]); dx, dy = xx - cx[i], yy - cy[i]
            X = np.round(px[i] + dx * c - dy * s).astype(int); Y = np.round(py[i] + dx * s + dy * c).astype(int); ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H); o[Y[ok], X[ok]] = src[yy[ok], xx[ok]]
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
sheet("doorman", body("door", 110, 84, dict(bash=([P(la=16), P(la=-10, lb=60, sx=-4, lean=-12), P(la=78, lb=8, sx=8, lean=24, ll=-26, rl=30), P(la=60, sx=5, lean=14)], 7), plant=([P(), P(la=40, lb=20, sy=4, ll=30, lk=-50, rl=-20, rk=-40, lean=8)], 4)), 5), 110, 84)
sheet("intern", body("mage", 84, 72, dict(cast=([P(), P(ra=-120, rb=-20, wp=-170, lean=-8, la=-60, jaw=1), P(ra=-150, rb=-10, wp=-180, lean=-12, la=-90, jaw=2), P(ra=75, rb=10, wp=95, lean=14, sx=3)], 8)), 9), 84, 72)
kn = P(lean=20, ll=70, lk=-95, rl=-5, rk=-85, sy=11, la=20, ra=10, wp=170, head=25)
sheet("pike", body("pike", 210, 170, dict(rush=([P(lean=34, ll=40, lk=-20, rl=-40, rk=-30, ra=-100, wp=-120, la=40), P(lean=34, ll=-40, lk=-30, rl=40, rk=-20, ra=-104, wp=-124, la=48, sy=-2)], 6, True), spin=([P(lean=8, ra=95, rb=0, wp=95, la=-60), P(lean=8, ra=20, rb=0, wp=20, la=10), P(lean=8, ra=-95, rb=0, wp=-95, la=70), P(lean=8, ra=-180, rb=0, wp=-180, la=20)], 8, True), leap=([P(sy=6, ll=40, lk=-70, rl=-30, rk=-60, ra=-60), P(sy=-8, ll=30, lk=-50, rl=-10, rk=-60, ra=-170, wp=-190, lean=-8)], 4), kneel=([P(), kn, kn], 5), call=([P(), P(la=-165, lb=-10, jaw=3, lean=-10, ra=-30)], 4)), 3), 210, 170)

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
    p.ink(p.oval(w[0], w[1] + 3, 2.4, 1.4 + open_ * .9), (30, 8, 20)); p.ink(p.oval(w[0], w[1] + 3, 1.2, 1.2), (255, 90, 70)); return p.line()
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
        if face == "flat": p.ink(p.bone(x - 2, ey, x + 2, ey, .7), e)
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
            if mood == "blink": eye(p.bone(x - w, y + 1, x + w, y + 1, .7), EYE[0])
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
    p.put(p.poly([(cx - 20, cy + 14), (cx + 22, cy + 14), (cx + 18, H), (cx - 16, H)]), PALE, 0, 3, rnd=12)
    for yy in range(4): p.ink(p.bone(cx - 16, cy + 24 + yy * 9, cx + 17, cy + 22 + yy * 9, .6), PALE[0])
    base = [(-27, 8, -70), (-19, -20, -24), (-5, -26, -6), (10, -24, 10), (24, -14, 28)]
    for i, (dx, dy, a0) in enumerate(base):
        a = R(180 + a0 * spread); L = [17, 24, 27, 24, 18][i] * (1 - curl * .3); q = (cx + dx, cy + dy + b)
        k1 = (q[0] - math.sin(a) * -L * .5 * -1, q[1] + math.cos(a) * L * .5); cv = curl * 1.9 * (1 if i else -1) * (1 if a0 <= 0 else -1) + math.sin(t * 6.283 + i) * .08
        k2 = (k1[0] + math.sin(a + cv) * -1 * L * -.45, k1[1] + math.cos(a + cv) * L * .45); k3 = (k2[0] + math.sin(a + cv * 1.8) * L * .34, k2[1] + math.cos(a + cv * 1.8) * L * .34)
        w = [7, 6, 6.2, 5.8, 5][i]
        p.put(p.bone(*q, *k1, w), PALE, 0, 4, rnd=5); p.put(p.bone(*k1, *k2, w * .85), PALE, 0, 4, rnd=4); p.put(p.bone(*k2, *k3, w * .75, w * .35), PALE, 0, 4, rnd=3)
        p.put(p.oval(*k1, w * .95, w * .8), PALE, 1, 4, rnd=3); p.ink(p.oval(k3[0], k3[1], w * .34, w * .4), (44, 16, 34))
    p.put(p.oval(cx, cy + b, 30, 26), PALE, 0, 4, rnd=16)
    for x0, y0, x1, y1 in ((-20, -4, -4, 12), (4, -12, 20, 4), (-12, 14, 12, 18)): p.ink(p.bone(cx + x0, cy + y0 + b, cx + x1, cy + y1 + b, .6), PALE[1])
    p.ink(p.oval(cx, cy + b, 13, 9.5 * max(.08, eye)), (26, 6, 18)); 
    if eye > .2:
        p.put(p.oval(cx, cy + b, 11.5, 8.2 * eye), ramp("5a1420 a52832 e2555a f7d0b8"), 1, 3, rnd=6); p.ink(p.oval(cx + math.sin(t * 6.283) * 3, cy + b, 4, 6 * eye), (20, 4, 14)); p.ink(p.oval(cx + 2, cy - 3 + b, 1.6, 1.6), (255, 240, 220))
    return p.line()
sheet("bighand", dict(idle=[palm(i / 8) for i in range(8)], fist=[palm(0, c, .6, 1 - c) for c in (0, .3, .6, .85, .85)], slap=[palm(0, c, 1.25, .6) for c in (.1, -.1, -.15, 0)], hurt=[palm(0, .35, .8, .06 + .1 * (i % 2)) for i in range(4)], point=[palm(0, .75 if i > 1 else .4 * i, .7, 1) for i in range(4)]), 150, 150)

# the auditor. too tall, no face under the hat
def suit(t, la=20, ra=-20, lb=30, rb=-30, lean=0, head=0, stamp=True, W=150, H=150, eye=0):
    p = Pic(W, H); cx, g = 70, 146; BLK = ramp("05030f 0d0a1e 191536 2d2856 4a4580"); PAP = ramp("6d5a58 a58f7c d8c6a4 f6ead0"); b = math.sin(t * 6.283) * 1.5
    ln = R(lean); hp = (cx, g - 56); nk = (cx + math.sin(ln) * 46, g - 102 + b)
    p.put(p.poly([(hp[0] - 8, hp[1]), (hp[0] + 9, hp[1]), (hp[0] + 12, g - 4), (hp[0] + 4, g), (hp[0] + 2, g - 30), (hp[0] - 2, g), (hp[0] - 11, g - 2)]), BLK, 0, 3, rnd=6)
    def arm(a, e, back):
        s0 = (nk[0] + (-9 if back else 9), nk[1] + 6); k1 = pt(s0, R(a), 30); k2 = pt(k1, R(a + e), 30)
        p.put(p.bone(*s0, *k1, 4.2, 3.4), BLK, 0, 4, rnd=3); p.put(p.bone(*k1, *k2, 3.4, 2.6), BLK, 0, 4, rnd=3); p.put(p.bone(k2[0], k2[1], *pt(k2, R(a + e), 4), 2.8), PAP, 1)
        h = pt(k2, R(a + e), 8)
        for f in range(4): p.put(p.bone(*h, *pt(h, R(a + e + (f - 1.5) * 22), 9), 1.1, .6), PALE, 0, 4)
        p.put(p.oval(*h, 3.4, 3.2), PALE, 0, 4); return h
    lh = arm(la, lb, True)
    p.put(p.poly([(nk[0] - 13, nk[1] + 2), (nk[0] + 13, nk[1] + 2), (hp[0] + 12, hp[1] + 6), (hp[0] + 18, hp[1] + 26), (hp[0] + 3, hp[1] + 12), (hp[0] - 4, hp[1] + 30), (hp[0] - 14, hp[1] + 8)]), BLK, 0, 4, rnd=9)
    p.put(p.poly([(nk[0] - 4, nk[1] + 2), (nk[0] + 5, nk[1] + 2), (nk[0] + 1, nk[1] + 22)]), PAP, 1, 3); p.put(p.poly([(nk[0] - 1, nk[1] + 3), (nk[0] + 2, nk[1] + 3), (nk[0] + 3, nk[1] + 18), (nk[0], nk[1] + 23), (nk[0] - 2, nk[1] + 18)]), CAPE, 1, 3)
    hx, hy = nk[0] + math.sin(R(head)) * 14, nk[1] - 14
    p.put(p.bone(nk[0], nk[1] + 2, hx, hy + 8, 3), PALE, 0, 2)
    p.put(p.poly([(hx - 8, hy - 8), (hx + 8, hy - 8), (hx + 7, hy + 9), (hx + 1, hy + 14), (hx - 5, hy + 10)]), PAP, 0, 3, rnd=5)
    for i in range(6): p.ink(p.bone(hx - 5, hy - 4 + i * 2.6, hx + 3 + (i * 7 % 4), hy - 4 + i * 2.6, .4), (90, 70, 74))
    if eye: p.ink(p.oval(hx + 1, hy, 5, 3.6), (30, 6, 18)); p.ink(p.oval(hx + 1, hy, 2.4, 2.6), (226, 60, 60)); p.ink(p.oval(hx + 1, hy, .9, 1.4), (30, 4, 10))
    p.put(p.bone(hx - 13, hy - 8, hx + 13, hy - 9, 1.8), BLK, 1, 4); p.put(p.poly([(hx - 8, hy - 9), (hx + 8, hy - 10), (hx + 7, hy - 30), (hx - 6, hy - 30)]), BLK, 0, 4, rnd=6); p.put(p.bone(hx - 8, hy - 12, hx + 8, hy - 13, 1.2), CAPE, 1, 3)
    rh = arm(ra, rb, False)
    if stamp: d = R(ra + rb); e = pt(rh, d, 5); p.put(p.bone(*rh, *pt(rh, d, 12), 2.2), WOOD, 1); q = pt(rh, d, 15); p.put(p.bone(q[0] - 7 * math.cos(d), q[1] + 7 * math.sin(d), q[0] + 7 * math.cos(d), q[1] - 7 * math.sin(d), 3.4), RUST, 1)
    return p.line()
sheet("auditor", dict(idle=[suit(i / 6) for i in range(6)], up=[suit(0, 20, a, 30, -20, -6) for a in (-30, -90, -140, -160)], stamp=[suit(0, 20, a, 30, b, l) for a, b, l in ((-150, -20, -8), (40, 10, 24), (30, 0, 26), (10, -10, 14))], call=[suit(0, a, -a, 20, -20, 0, 0, True, eye=1) for a in (-60, -110, -140, -150)], hurt=[suit(0, 60, -70, 40, -40, -18, -20, True, eye=i % 2) for i in range(4)], point=[suit(0, 20, a, 30, 0, 6) for a in (-20, 60, 88, 90)]), 150, 150)

# whats under the hat. all of him doesnt fit on screen
def giant(t, mouth=.2, eye=1., look=0., W=300, H=230):
    p = Pic(W, H); cx = 150; b = math.sin(t * 6.283) * 2; BLK = ramp("05030f 0d0a1e 191536 2d2856 4a4580"); PAP = ramp("3a2a38 6d5a58 a58f7c d8c6a4 f6ead0"); RD = ramp("2a0612 5a1420 a52832 e2555a")
    p.put(p.poly([(10, H), (24, 196 + b), (80, 176 + b), (220, 176 + b), (276, 196 + b), (290, H)]), BLK, 0, 4, rnd=26)
    p.put(p.poly([(118, 178), (182, 178), (166, 206), (150, 196), (134, 206)]), PAP, 1, 4, rnd=6); p.put(p.poly([(143, 190), (157, 190), (162, H), (138, H)]), RD, 0, 3, rnd=6)
    p.put(p.poly([(92, 70 + b), (208, 70 + b), (212, 130 + b), (196, 170 + b), (168, 192 + b + mouth * 10), (132, 192 + b + mouth * 10), (104, 170 + b), (88, 130 + b)]), PAP, 0, 4, rnd=26)
    for i in range(13):
        y = 78 + i * 8 + b; x0 = 100 + (i * 37 % 13); p.ink(p.bone(x0, y, x0 + 60 + (i * 53 % 38), y, .5), PAP[1])
    for x0, y0, x1, y1 in ((98, 96, 122, 112), (122, 112, 112, 132), (200, 84, 184, 100), (184, 100, 190, 118)): p.ink(p.bone(x0, y0 + b, x1, y1 + b, .8), PAP[0])
    m = 10 + mouth * 26; my = 158 + b
    p.ink(p.oval(cx, my, 40, m * .5), (18, 4, 14))
    for i in range(9):
        x = 116 + i * 8.6; h = m * .3 + (i * 5 % 4)
        p.put(p.poly([(x - 3.6, my - m * .48), (x + 3.6, my - m * .48), (x + 2, my - m * .48 + h), (x - 2, my - m * .48 + h)]), BONE, 1, 5); p.put(p.poly([(x - 3.6, my + m * .46), (x + 3.6, my + m * .46), (x + 2, my + m * .46 - h), (x - 2, my + m * .46 - h)]), BONE, 0, 4)
    p.ink(p.oval(cx, 112 + b, 34, 24 * max(.1, eye)), (26, 6, 18))
    if eye > .2:
        p.put(p.oval(cx, 112 + b, 31, 21 * eye), ramp("7a3a44 c98a7c f0d8c0 fff6e6"), 0, 3, rnd=16)
        for i in range(8): a = i * .785 + .3; p.ink(p.bone(cx + math.cos(a) * 29, 112 + b + math.sin(a) * 19 * eye, cx + math.cos(a + .2) * 17, 112 + b + math.sin(a + .2) * 11 * eye, .5), RD[2])
        p.put(p.oval(cx + look * 12, 112 + b, 14, 15 * eye), RD, 0, 3, rnd=8); p.ink(p.oval(cx + look * 13, 112 + b, 5, 11 * eye), (12, 2, 10)); p.ink(p.oval(cx + look * 12 + 6, 105 + b, 2.6, 2.6), (255, 255, 255))
    p.put(p.poly([(56, 78 + b), (60, 68 + b), (240, 64 + b), (246, 74 + b), (200, 82 + b), (104, 84 + b)]), BLK, 0, 4, rnd=7)
    p.put(p.poly([(96, 68 + b), (90, -10), (212, -10), (204, 66 + b)]), BLK, 0, 4, rnd=24); p.put(p.poly([(96, 68 + b), (95, 54 + b), (205, 51 + b), (204, 65 + b)]), RD, 0, 3, rnd=6)
    return p.line()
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
        if bl and m in ("ok", "smug", "shock"): p.ink(p.bone(x - 5, y, x + 5, y, 1), e); continue
        if m == "ok": p.ink(p.bone(x - s * 5.5, y + 2.6, x + s * 5, y - 1.6, 1.7), e); p.ink(p.oval(x + s * 1, y + 1.2, 2.6, 2.4), e); p.ink(p.oval(x + s * 1 - 1, y + .4, .9, .9), SLIME[5])
        if m == "smug": p.ink(p.bone(x - 5, y, x + 5, y, 1.4), e); p.ink(p.oval(x + 2, y + 1.8, 2.4, 2), e)
        if m == "scared": p.ink(p.bone(x + s * 5, y - 5, x - s * 4, y, 1.5), e); p.ink(p.bone(x - s * 4, y, x + s * 5, y + 5, 1.5), e)
        if m == "happy": p.ink(p.bone(x - 5, y + 2, x, y - 3, 1.5), e); p.ink(p.bone(x, y - 3, x + 5, y + 2, 1.5), e)
        if m == "flat": p.ink(p.bone(x - 5, y, x + 5, y, 1.5), e)
        if m == "shock": p.ink(p.oval(x, y, 5.5, 6.2), (240, 250, 255)); p.ink(p.oval(x, y, 1.8, 2), e)
    my = y + 11
    if op or m == "shock": p.ink(p.oval(cx, my, 5 if op else 3, 3.6 if op else 3), (70, 14, 50)); p.ink(p.oval(cx, my + 1.6, 2.8, 1.3), (226, 110, 140))
    elif m in ("happy", "smug"): p.ink(p.bone(cx - 4, my - 1, cx, my + 1.4, .9), e); p.ink(p.bone(cx, my + 1.4, cx + 5, my - 1.6, .9), e)
    elif m == "scared":
        for i in range(4): p.ink(p.bone(cx - 6 + i * 3, my + (i % 2) * 2, cx - 3 + i * 3, my + ((i + 1) % 2) * 2, .8), e)
    elif m == "flat": p.ink(p.bone(cx - 4, my, cx + 4, my, .8), e)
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
        ry = .6 if bl else {"flat": 1., "sad": 1.4, "mad": 2.}.get(m, 2.6)
        gl = (255, 196, 92) if who == "pike" else (150, 235, 190)
        p.ink(p.oval(cx + dx + 1, cy + 4.5, 2.5, ry), gl); p.ink(p.oval(cx + dx + 1, cy + 4.5, 1, min(1, ry)), (255, 250, 220))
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
def hanne(m, op, bl):
    p = Pic(F, F); SK = ramp("6a3b3a a8654e d8966c f0c090 ffe0b8"); HR = ramp("2a1420 4d2230 7c3a3a b0604a"); CL = ramp("141c33 243358 3b5388 6a88bc"); cx, cy = 37, 34
    p.put(p.oval(cx, cy + 2, 25, 25), HR, 0, 3, rnd=12); p.put(p.poly([(cx - 24, cy), (cx - 26, cy + 26), (cx - 14, cy + 22), (cx + 14, cy + 22), (cx + 25, cy + 24), (cx + 24, cy)]), HR, 0, 3, rnd=9)
    p.put(p.poly([(6, 72), (13, 58), (28, 53), (46, 53), (61, 58), (68, 72)]), CL, 0, 3, rnd=9); p.put(p.poly([(26, 52), (48, 52), (44, 60), (37, 64), (30, 60)]), CAPE, 1, 3)
    p.put(p.oval(cx, cy + 4, 18, 18.5), SK, 1, 4, rnd=14, dith=.2)
    p.put(p.poly([(cx - 20, cy - 2), (cx - 16, cy - 17), (cx, cy - 22), (cx + 16, cy - 17), (cx + 20, cy - 1), (cx + 13, cy - 7), (cx + 8, cy - 2), (cx + 3, cy - 8), (cx - 5, cy - 1), (cx - 9, cy - 8), (cx - 15, cy + 2)]), HR, 1, 3, rnd=5)
    e = (32, 14, 30)
    for sg in (-1, 1):
        x, y = cx + sg * 8, cy + 6
        if bl or m == "happy": p.ink(p.bone(x - 4, y + 1, x, y - 1.5 if m == "happy" else y + 1, .9), e); p.ink(p.bone(x, y - 1.5 if m == "happy" else y + 1, x + 4, y + 1, .9), e)
        else: p.ink(p.oval(x, y, 3.2, 4.2 if m != "sad" else 3.4), e); p.ink(p.oval(x, y + 1.2, 2.1, 2.2), (150, 92, 50)); p.ink(p.oval(x + 1, y - 1.6, 1.1, 1.2), (255, 255, 255))
        d = -2 if m == "sad" else 0; p.ink(p.bone(x - 4, y - 7 + (d if sg > 0 else -d * .0), x + 4, y - 7 + (0 if sg > 0 else d), .8), HR[0])
    my = cy + 15
    if op: p.ink(p.oval(cx, my, 3.4, 2.4), (90, 24, 40))
    else: p.ink(p.bone(cx - 3, my, cx + 3, my - (1.2 if m == "happy" else 0) + (1 if m == "sad" else 0), .7), (130, 60, 60))
    p.ink(p.bone(cx + 11, cy + 10, cx + 15, cy + 13, .5), (190, 100, 90)); return p.line()
face("hanne", ["ok", "sad", "happy"], hanne)
def aud(m, op, bl):
    b = suit(0, eye=1 if m == "mad" else 0, head=0 if m != "flat" else -10); p = Pic(F, F); z = np.repeat(np.repeat(b.c[0:48, 46:100], 2, 0), 2, 1); p.c[:] = z[8:8 + F, 8:8 + F] if z.shape[0] >= 80 else 0
    if op: p.ink(p.bone(28, 54, 46, 55, 1.2), (60, 20, 30))
    return p
face("auditor", ["ok", "flat", "mad"], aud)
import json
json.dump(SIZES, open(os.path.join(OUT, "sizes.json"), "w"))
