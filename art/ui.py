from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parents[1] / "ui"
out.mkdir(exist_ok=True)
ink, abyss, navy, mortar, slate, iron, edge, stone, pale = (
    "#" + c for c in "05030f 0a0820 100c2b 191536 242046 302d58 3f4167 525679 70769c".split()
)
rust, amber, light = "#d98558", "#f2a63b", "#fff2b8"
blue, wet, ice = "#1f7fd0", "#36a9ee", "#7fd4ff"


def canvas(w, h):
    image = Image.new("RGBA", (w, h))
    return image, ImageDraw.Draw(image)


def save(image, name):
    image.save(out / f"{name}.png")


def frame(name, w, h, shades, bolts=False, crack=False):
    image, d = canvas(w, h)
    fill, dark, mid, bright = shades
    d.polygon([(4, 0), (w-5, 0), (w-1, 4), (w-1, h-5),
               (w-5, h-1), (4, h-1), (0, h-5), (0, 4)], fill=ink)
    d.polygon([(4, 2), (w-5, 2), (w-3, 4), (w-3, h-5),
               (w-5, h-3), (4, h-3), (2, h-5), (2, 4)], fill=dark)
    d.line([(2, h-6), (2, 5), (5, 2), (w-6, 2)], fill=bright)
    d.line([(4, 6), (6, 4), (w-6, 4), (w-5, 5), (w-5, h-6)], fill=mid)
    d.rectangle((5, 6, w-6, h-7), fill)
    d.line([(5, h-6), (w-6, h-6)], fill=mid)
    d.line([(6, h-7), (w-7, h-7)], fill=ink)
    for x, y in [(4, 2), (w-6, h-3)]:
        d.point((x, y), fill=dark)
        d.point((x+1, y+1), fill=mid)
    if bolts:
        for x in (8, w-9):
            d.rectangle((x-1, 4, x+1, 6), ink)
            d.point((x-1, 4), fill=stone)
            d.point((x, 5), fill=pale)
    if crack:
        d.line([(w-9, 1), (w-11, 4), (w-8, 6), (w-10, 8), (w-10, 10)], fill=ink)
        d.line([(w-7, 6), (w-9, 8), (w-9, 9)], fill=blue)
    save(image, name)


frame("frame", 40, 30, (navy, slate, edge, pale), bolts=True)
frame("tab", 32, 16, (mortar, iron, edge, stone))
frame("portrait", 32, 32, (abyss, slate, iron, stone))
frame("choice", 34, 18, (navy, mortar, iron, stone))
frame("picked", 34, 18, (slate, iron, stone, pale))
frame("system", 34, 28, (abyss, navy, blue, wet), crack=True)
frame("key", 22, 18, (slate, iron, edge, pale))

image, d = canvas(48, 8)
d.rectangle((0, 1, 47, 6), ink)
d.rectangle((1, 2, 46, 6), iron)
d.rectangle((2, 2, 45, 4), abyss)
save(image, "track")

image, d = canvas(9, 12)
d.polygon([(2, 0), (6, 0), (8, 2), (8, 9), (6, 11), (2, 11), (0, 9), (0, 2)], ink)
d.rectangle((2, 2, 6, 9), edge)
d.line((2, 2, 6, 2), fill=light)
d.line((3, 5, 5, 5), fill=amber)
save(image, "knob")

for on in (False, True):
    image, d = canvas(14, 14)
    d.rectangle((0, 0, 13, 13), ink)
    d.rectangle((1, 1, 12, 12), iron)
    d.line([(1, 11), (1, 1), (11, 1)], fill=pale)
    d.rectangle((3, 3, 10, 10), abyss)
    if on:
        d.line([(3, 6), (6, 9), (10, 4)], fill=amber, width=2)
        d.point((10, 4), fill=light)
    save(image, "ticked" if on else "tick")


def helmet(n, broken=False):
    image, d = canvas(16, 16)
    d.polygon([(2, 12), (2, 6), (5, 3), (8, 2), (11, 3), (13, 6),
               (14, 11), (13, 13), (4, 14)], ink)
    d.polygon([(3, 11), (3, 6), (6, 4), (9, 3), (11, 5), (12, 7),
               (13, 11), (11, 12), (5, 13)], iron)
    d.polygon([(3, 8), (4, 6), (7, 4), (9, 4), (10, 5), (6, 6), (5, 8)], stone)
    d.line([(6, 5), (8, 4), (9, 4)], fill=pale)
    d.polygon([(5, 8), (11, 7), (13, 8), (12, 10), (6, 11)], abyss)
    d.line((7, 8, 11, 8), fill=[rust, amber, light][n] if not broken else iron)
    d.point((4, 10), fill=pale)
    if broken:
        d.line([(9, 3), (8, 6), (10, 8), (8, 10), (9, 12), (8, 13)], fill=ink)
        d.point((14, 14), fill=stone)
        d.point((12, 15), fill=iron)
    return image


helmet_sheet, _ = canvas(48, 16)
next_sheet, _ = canvas(48, 12)
for i in range(4):
    if i < 3:
        helmet_sheet.paste(helmet(i), (16*i, 0 if i == 1 else 1))
    image, d = canvas(12, 12)
    y = [1, 2, 4, 2][i]
    d.polygon([(6, y), (9, y+4), (9, y+6), (7, y+7), (4, y+7),
               (2, y+5), (3, y+3)], ink)
    d.polygon([(6, y+1), (8, y+4), (8, y+6), (5, y+6), (3, y+5),
               (4, y+3)], blue)
    d.line([(4, y+5), (4, y+4), (6, y+2)], fill=wet)
    d.point((5, y+3), fill=ice)
    next_sheet.paste(image, (12*i, 0))
save(helmet_sheet, "helmet")
save(next_sheet, "next")
save(helmet(0, True), "cracked")

# cut the letters out of one slab
letters = {
    "l": ["##.....", "##.....", "##.....", "##.....", "##.....", "#######", "#######"],
    "o": [".#####.", "#######", "##...##", "##...##", "##...##", "#######", ".#####."],
    "w": ["##.......##", "##.......##", "##...#...##", "##..###..##", "##..###..##",
          ".#########.", "..##...##.."],
    "m": ["##.....##", "###...###", "####.####", "##.###.##", "##..#..##", "##.....##", "##.....##"],
    "a": ["..#####..", ".#######.", "###...###", "##.....##", "#########", "##.....##", "##.....##"],
    "n": ["##....##", "###...##", "####..##", "##.##.##", "##..####", "##...###", "##....##"],
}
rng = np.random.default_rng(26)
base, _ = canvas(230, 34)
loose, _ = canvas(230, 34)
x = 4
for i, c in enumerate("low mana"):
    if c == " ":
        x += 10
        continue
    shape = np.array([[p == "#" for p in row] for row in letters[c]])
    mask = np.pad(np.repeat(np.repeat(shape, 3, axis=0), 3, axis=1), 2)
    h, w = mask.shape
    tile, d = canvas(w+4, h+5)
    d0 = mask.copy()
    for y, xx in np.argwhere(mask):
        if rng.random() < .15 and (not mask[y-1, xx] or not mask[y, xx-1]):
            d0[y, xx] = False
    for y, xx in np.argwhere(d0):
        d.rectangle((xx-1, y-1, xx+3, y+5), ink)
    for y, xx in np.argwhere(d0):
        d.line((xx+1, y+1, xx+2, y+3), fill=mortar)
    for y, xx in np.argwhere(d0):
        colour = [iron, edge, stone][rng.choice(3, p=[.2, .65, .15])]
        if not d0[y-1, xx]:
            colour = rust if x + xx < 130 else pale
        if not d0[y, xx-1] and x + xx < 130:
            colour = amber
        if y > 16 and rng.random() < .3:
            colour = iron
        d.point((xx, y), fill=colour)
    (loose if i in (1, 6) else base).alpha_composite(tile, (x, 2 + i % 3))
    x += shape.shape[1]*3+4
save(base.crop((0, 0, x+2, 34)), "logo")
save(loose.crop((0, 0, x+2, 34)), "logo_lit")
