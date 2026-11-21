# sounds like the old handheld: two pulses, a 4 bit wave and a noise channel
import numpy as np, subprocess, os
R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sound")
A4 = 440
def hz(n):
    names = {"c": 0, "c#": 1, "d": 2, "d#": 3, "e": 4, "f": 5, "f#": 6, "g": 7, "g#": 8, "a": 9, "a#": 10, "b": 11}
    return A4 * 2 ** ((names[n[:-1]] + (int(n[-1]) - 4) * 12 - 9) / 12)
def steps(x, n=15): return np.round(np.clip(x, 0, 1) * n) / n
def env(n, vol, fall): # drops a step every few 64ths, like the real thing
    t = np.arange(n) / R
    v = vol - np.floor(t * 64 / fall) if fall else np.full(n, vol)
    return np.clip(v, 0, 15) / 15
def pulse(f, s, duty=.5, vol=12, fall=3, slide=0, vib=0):
    n = int(R * s); t = np.arange(n) / R
    q = np.broadcast_to(f, n) * 2 ** (slide * np.floor(t * 128) / 128)
    if vib: q = q * 2 ** (vib * np.sign(np.sin(2 * np.pi * 8 * t)) / 12)
    ph = np.cumsum(q) / R % 1
    return np.where(ph < duty, 1., -1.) * env(n, vol, fall)
TRI = np.array([0, 2, 4, 6, 8, 10, 12, 14, 15, 14, 12, 10, 8, 6, 4, 2]) / 7.5 - 1
def wave(f, s, vol=1, slide=0):
    n = int(R * s); t = np.arange(n) / R
    ph = np.cumsum(f * 2 ** (slide * np.floor(t * 128) / 128) * np.ones(n)) / R % 1
    return TRI[(ph * 16).astype(int)] * vol
def noise(s, rate, vol=12, fall=2, short=False, drop=0):
    n = int(R * s); out = np.zeros(n); reg = 0x7fff; acc = 0; b = 1
    for i in range(n):
        acc += rate * 2 ** (drop * i / R) / R
        while acc >= 1:
            acc -= 1; x = (reg ^ (reg >> 1)) & 1; reg = (reg >> 1) | (x << 14)
            if short: reg = (reg & ~0x40) | (x << 6)
            b = 1 if reg & 1 else -1
        out[i] = b
    return out * env(n, vol, fall)
def seq(*a): return np.concatenate(a)
def mix(*a):
    n = max(len(x) for x in a); o = np.zeros(n)
    for x in a: o[:len(x)] += x
    return o
def gap(s): return np.zeros(int(R * s))
def save(name, x, peak=.55):
    k = np.ones(5) / 5; x = np.convolve(x, k, "same")
    x = x / np.abs(x).max() * peak; x[-120:] *= np.linspace(1, 0, 120)
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], stdin=subprocess.PIPE)
    p.communicate(x.astype(np.float32).tobytes())
def run(notes, each, **k): return seq(*[pulse(hz(n), each, **k) for n in notes])

save("blip_marl", pulse(740, .045, .25, 11, 1, slide=3))
save("blip_ida", pulse(392, .05, .125, 12, 1))
save("blip_pike", mix(pulse(147, .06, .5, 12, 1), noise(.03, 9000, 5, 1)))
save("blip_you", pulse(294, .045, .125, 10, 1, slide=-2))
save("blip_sys", pulse(1175, .03, .5, 8, 1))
save("window", seq(pulse(hz("e5"), .05, .5, 10, 2), pulse(hz("b5"), .16, .5, 10, 2)))
save("next", pulse(hz("a5"), .06, .25, 9, 1))
save("pick", seq(pulse(hz("a5"), .05, .25, 10, 0), pulse(hz("e6"), .16, .25, 11, 2)))
save("move", pulse(hz("e5"), .04, .25, 8, 1))
save("jump", pulse(230, .16, .25, 10, 2, slide=5))
save("bounce", mix(pulse(160, .1, .5, 9, 1, slide=-6), noise(.04, 4000, 5, 1)))
save("kick", mix(pulse(330, .24, .125, 12, 2, slide=6), noise(.06, 14000, 7, 1)))
save("lunge", mix(noise(.2, 5000, 11, 2, drop=9), pulse(500, .16, .125, 8, 2, slide=-4)))
save("hit", mix(noise(.18, 16000, 14, 2, drop=-8), pulse(180, .12, .5, 13, 1, slide=-9)))
save("hard", mix(noise(.36, 22000, 15, 3, drop=-7), pulse(140, .25, .5, 14, 2, slide=-7), seq(gap(.03), pulse(hz("c6"), .12, .125, 10, 1))))
save("parry", seq(pulse(hz("b5"), .035, .25, 14, 0), pulse(hz("f#6"), .035, .25, 14, 0), mix(pulse(hz("b6"), .4, .25, 14, 3, vib=.15), noise(.1, 30000, 8, 1, True))))
save("hurt", mix(pulse(420, .3, .5, 13, 2, slide=-5), noise(.2, 3000, 10, 2)))
save("bones", seq(*[noise(.05, 2600 - 380 * i, 11 - i, 1, True) for i in range(6)]))
save("bolt", pulse(900, .22, .5, 10, 2, slide=-6, vib=.6))
save("clang", mix(pulse(523, .5, .125, 12, 4), pulse(739, .4, .125, 9, 3), noise(.06, 24000, 12, 1)))
save("crystal", seq(*[pulse(hz(n), .05, .125, 12, 3) for n in ["e6", "g#6", "b6"]], pulse(hz("e7"), .45, .125, 12, 4)))
save("flat", seq(*[pulse(f, .035, .5, 12, 0) for f in [1400, 1180, 930, 700, 500, 340, 220]], mix(noise(.12, 5000, 12, 1), pulse(110, .14, .5, 13, 1))))
save("deep", seq(*[pulse(f, .04, .25, 10, 0) for f in [165, 220, 330, 440, 660, 880, 1320]], wave(1760, .25, .5, slide=1)))
save("click", noise(.05, 30000, 13, 1, True))
save("gate", seq(*[noise(.07, 900 + 90 * i, 9, 1) for i in range(6)], mix(noise(.2, 1500, 15, 2), pulse(70, .2, .5, 13, 2))))
save("dead", seq(run(["b4", "a#4", "a4", "g#4"], .09, duty=.5, vol=12, fall=2), pulse(hz("e4"), .5, .5, 12, 5, slide=-1.5)))
save("back", seq(run(["e4", "b4", "e5", "g#5", "b5"], .06, duty=.25, vol=11, fall=3), pulse(hz("e6"), .3, .25, 12, 4)))
save("alert", seq(pulse(hz("g6"), .05, .5, 14, 0), pulse(hz("g6"), .14, .5, 14, 2)))
save("slop", mix(pulse(170, .14, .5, 8, 2, slide=4), noise(.1, 1200, 6, 1)))
save("rumble", noise(1.3, 260, 14, 9))
save("win", seq(run(["g4", "c5", "e5", "g5"], .1, duty=.25, vol=12, fall=3), run(["f5", "g5"], .1, duty=.25, vol=12, fall=3), pulse(hz("c6"), .7, .25, 12, 6)))
# the meeting sting: flashes first, then a climbing run over a falling bass
a = seq(*[pulse(hz(n), .052, .25, 13, 0) for n in ["d#5", "a5", "d#6", "a5"] * 3])
up = seq(*[pulse(hz(n), .06, .125, 13, 0) for n in ["e5", "g5", "a#5", "c#6", "f5", "g#5", "b5", "d6", "f#5", "a5", "c6", "d#6", "g6", "d#6", "g6", "a#6"]])
lo = seq(*[wave(hz(n), .12, .9) for n in ["e3", "d#3", "d3", "c#3", "c3", "b2", "a#2", "a2"]])
end = mix(pulse(hz("e6"), .34, .25, 14, 3, vib=.3), wave(hz("e2"), .34, 1), noise(.16, 20000, 12, 2))
save("meet", seq(mix(a, noise(.6, 1400, 9, 5)), mix(up, lo), end), .7)

# dying. heart, squeeze, everything goes backwards, awake
def low(x, f):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (q / f) ** 4), len(x))
def thud(s=.3, f=52):
    t = np.arange(int(R * s)) / R
    return np.sin(2 * np.pi * np.cumsum(f + 40 * np.exp(-t * 30)) / R) * np.exp(-t * 11)
def put(buf, x, at, v=1):
    i = int(at * R); buf[i:i + len(x)] += x[:len(buf) - i] * v
d = np.zeros(int(R * 3.6))
for at, v in [(.15, .8), (.42, .55), (1.0, 1), (1.24, .7)]: put(d, thud(), at, v)
t = np.arange(int(R * 1.1)) / R
put(d, np.sin(2 * np.pi * np.cumsum(70 * np.exp(-t * 1.1) + 24) / R) * np.minimum(1, t * 6) * np.exp(-t * 1.2), 1.35, .9)
t = np.arange(int(R * 1.5)) / R; g = np.random.default_rng(7)
suck = low(g.standard_normal(len(t)), 2600) * (t / 1.5) ** 3 * 2.2
for f in (311, 466, 622, 933): suck = suck + np.sin(2 * np.pi * f * 2 ** (t / 1.5 - 1) * t) * (t / 1.5) ** 4 * .35
put(d, suck, 1.75)
put(d, thud(.4, 60), 3.22, 1.2)
save("death", d, .8)
