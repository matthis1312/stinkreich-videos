#!/usr/bin/env python3
"""Reference sheets for the flagged models, drawn from the briefs in tests/render/review.json.

  references.py <out dir> [id,id]     writes <id>.svg for every model

These sheets are drawn by hand with tools/sketch.py. They are NOT pictures from ChatGPT: the
key for that service was not accepted. `tools/model_review.py draw` makes the ChatGPT
versions as soon as a working key is stored; pictures named reference_<id>.png replace these.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sketch import Sketch, tone  # noqa: E402

STONE, SLATE, LIME, MARBLE = (128, 126, 142), (84, 82, 100), (176, 170, 164), (226, 226, 236)
MOSS, BRONZE, GOLD, IRON = (88, 120, 84), (150, 110, 66), (222, 178, 92), (62, 58, 68)
WOOD, DARKWOOD, STRAW, ROPE = (136, 98, 66), (82, 60, 48), (206, 172, 98), (176, 148, 108)
DEEP, COLD, MINT, WARM = (74, 84, 110), (110, 190, 255), (136, 240, 208), (255, 184, 104)
VIOLET, MAGENTA, BARK, CREAM = (74, 52, 104), (236, 92, 226), (176, 170, 204), (232, 222, 198)
BLACK = (20, 15, 26)
SHEETS = {}


def sheet(name, title, swatches):
    def wrap(draw):
        def run():
            s = Sketch(title, swatches)
            draw(s)
            return s.svg()
        SHEETS[name] = run
        return run
    return wrap


def cloud(s, x, y, w, h, color, seed, count=9, light=1.22, dark=0.7):
    """Leaf or blossom mass: dark pads below, light ones on top."""
    rnd = random.Random(seed)
    pads = []
    for i in range(count):
        a = i / count * math.tau + rnd.uniform(-0.25, 0.25)
        d = rnd.uniform(0.45, 0.72)
        pads.append((x + math.cos(a) * w * d * 0.62, y + math.sin(a) * h * d * 0.6, rnd.uniform(0.2, 0.3)))
    pads.append((x, y, 0.36))
    for px, py, r in sorted(pads, key=lambda p: p[1]):
        k = dark + (light - dark) * min(1, max(0, (py - y) / h + 0.55))
        s.ell(px, py, w * r, w * r * 0.66, color, k)


def figure(s, x, y, u, skin, hair, coat, trim, legs=None, back=None):
    """Chunky townsfolk figure, u = studs per head height unit."""
    legs = legs or tone(coat, 0.6)
    if back:
        back()
    for side in (-1, 1):
        s.poly([(x + side * 0.08 * u, y), (x + side * 0.92 * u, y), (x + side * 0.86 * u, y + 1.5 * u), (x + side * 0.06 * u, y + 1.5 * u)], legs, 1 if side < 0 else 0.8)
        s.poly([(x + side * 0.02 * u, y), (x + side * 1.02 * u, y), (x + side * 0.96 * u, y + 0.34 * u), (x + side * 0.06 * u, y + 0.34 * u)], DARKWOOD, 0.9)
    s.poly([(x - 1.18 * u, y + 0.9 * u), (x + 1.18 * u, y + 0.9 * u), (x + 0.96 * u, y + 2.1 * u), (x + 1.02 * u, y + 3.1 * u), (x - 1.02 * u, y + 3.1 * u), (x - 0.96 * u, y + 2.1 * u)], coat, 1)
    s.poly([(x + 0.3 * u, y + 0.9 * u), (x + 1.18 * u, y + 0.9 * u), (x + 0.96 * u, y + 2.1 * u), (x + 1.02 * u, y + 3.1 * u), (x + 0.5 * u, y + 3.1 * u)], coat, 0.76, edge=False)
    for side in (-1, 1):
        s.poly([(x + side * 1.0 * u, y + 3.1 * u), (x + side * 1.5 * u, y + 2.9 * u), (x + side * 1.84 * u, y + 1.5 * u), (x + side * 1.3 * u, y + 1.4 * u), (x + side * 0.98 * u, y + 2.3 * u)], coat, 1.08 if side < 0 else 0.7)
        s.ell(x + side * 1.56 * u, y + 1.28 * u, 0.24 * u, 0.26 * u, skin, 1 if side < 0 else 0.84)
        s.ell(x + side * 1.36 * u, y + 1.34 * u, 0.1 * u, 0.15 * u, skin, 0.9)
    # collar crossing in a V, belt
    s.poly([(x - 0.56 * u, y + 3.14 * u), (x - 0.24 * u, y + 3.14 * u), (x + 0.34 * u, y + 2.06 * u), (x + 0.06 * u, y + 2.02 * u)], trim, 1.1)
    s.poly([(x + 0.56 * u, y + 3.14 * u), (x + 0.24 * u, y + 3.14 * u), (x + 0.08 * u, y + 2.7 * u), (x + 0.24 * u, y + 2.44 * u)], trim, 0.9)
    s.poly([(x - 1.0 * u, y + 1.84 * u), (x + 1.0 * u, y + 1.84 * u), (x + 0.97 * u, y + 2.12 * u), (x - 0.97 * u, y + 2.12 * u)], trim, 0.72)
    head = y + 3.9 * u
    s.ell(x, head, 0.86 * u, 0.84 * u, hair, 0.66)
    s.ell(x, head - 0.06 * u, 0.74 * u, 0.74 * u, skin, 1)
    for side in (-1, 1):
        s.ell(x + side * 0.3 * u, head - 0.06 * u, 0.12 * u, 0.18 * u, (44, 34, 52), 1, flat=True)
        s.ell(x + side * 0.27 * u, head + 0.02 * u, 0.04 * u, 0.05 * u, (255, 255, 255), 1, flat=True)
        s.line([(x + side * 0.42 * u, head + 0.2 * u), (x + side * 0.18 * u, head + 0.22 * u)], 0.06 * u, hair, 0.8)
        s.ell(x + side * 0.46 * u, head - 0.28 * u, 0.1 * u, 0.06 * u, (232, 130, 120), 1, flat=True, alpha=0.6)
    s.line([(x - 0.1 * u, head - 0.4 * u), (x, head - 0.43 * u), (x + 0.1 * u, head - 0.4 * u)], 0.05 * u, (120, 62, 60))
    return head


# ---------------------------------------------------------------------------- NATURE
@sheet("rock", "Boulder", [SLATE, tone(SLATE, 1.3), MOSS])
def _(s):
    s.view(0, 1, 10, 6, player=True)
    s.poly([(-4, 0), (-3.7, 1.5), (-2.5, 3.1), (-0.7, 3.9), (1.1, 3.2), (2.7, 1.6), (3.4, 0)], SLATE)
    s.poly([(-3.7, 1.5), (-2.5, 3.1), (-0.7, 3.9), (-1.1, 2.2), (-2.5, 1.2)], SLATE, 1.34)
    s.poly([(-4, 0), (-3.7, 1.5), (-2.5, 1.2), (-1.5, 0)], SLATE, 0.96)
    s.poly([(-2.5, 1.2), (-1.1, 2.2), (0.5, 1.5), (0.1, 0), (-1.5, 0)], SLATE, 1.14)
    s.poly([(-1.1, 2.2), (-0.7, 3.9), (1.1, 3.2), (0.5, 1.5)], SLATE, 0.9)
    s.poly([(0.5, 1.5), (1.1, 3.2), (2.7, 1.6), (3.4, 0), (0.1, 0)], SLATE, 0.66)
    s.poly([(-2.9, 2.6), (-2.5, 3.1), (-0.7, 3.9), (1.1, 3.2), (1.3, 2.9), (0.6, 2.9), (0.2, 2.5), (-0.4, 3), (-1, 2.5), (-1.6, 2.9), (-2.2, 2.3)], MOSS, 1.1)
    s.poly([(2.9, 0), (3.5, 2.1), (4.4, 0)], SLATE, 1.16)
    s.poly([(3.5, 2.1), (4.4, 0), (4.9, 0.1)], SLATE, 0.62)
    for x, r in ((-4.5, 0.34), (-3.1, 0.2), (1.7, 0.3), (5.2, 0.22)):
        s.poly([(x - r, 0), (x - r * 0.6, r), (x + r * 0.4, r * 1.2), (x + r, 0)], SLATE, 1.1)


@sheet("crystals", "Crystal cluster", [(86, 200, 190), (190, 255, 244)])
def _(s):
    teal = (78, 186, 180)
    s.view(0, 1, 18, 21.5, player=True)
    s.glow(0, 7, 13, teal, 0.5)
    for x, turn, w, h, k in ((-2.3, -34, 2.3, 10, 0.9), (2.4, 30, 2.5, 12.5, 0.9), (-1.3, -14, 2.6, 15.5, 1), (1.6, 13, 2.4, 9, 1.06), (0, 3, 3.3, 20.5, 1.06)):
        s.crystal(x, -0.2, turn, w, h, teal, (206, 255, 246), k)
    for x, turn, h in ((-5.2, -24, 2.6), (-3.6, 12, 1.8), (4, -8, 2), (5.6, 26, 2.8), (0.9, 6, 2.2)):
        s.crystal(x, -0.1, turn, h * 0.42, h, teal, None, 1.1)


def strand(s, x, top, length, color):
    s.line([(x, top), (x + 0.2, top - length * 0.5), (x, top - length)], 0.12, BARK, 0.8)
    s.glow(x, top - length, 2.3, color, 0.8)
    s.ell(x, top - length, 0.55, 0.7, color, 1.3, flat=True)


@sheet("glowtree", "Glow tree", [BARK, (132, 92, 196), (62, 164, 156), MINT])
def _(s):
    leaf = (126, 88, 192)
    s.view(0, 1, 46, 52, player=True)
    for side in (-1, 1):
        s.limb([(side * 0.6, 3), (side * 2.4, 1), (side * 4.6, 0)], [1.1, 0.7, 0.1], BARK, 0.9)
    s.limb([(0, 0), (-1.4, 12), (0.6, 24), (2, 33)], [2, 1.4, 1.1, 0.9], BARK)
    s.limb([(0.8, 26), (-5, 32), (-9, 38)], [0.9, 0.6, 0.3], BARK)
    s.limb([(1.6, 30), (8, 33), (13, 36)], [0.8, 0.5, 0.3], BARK, 0.9)
    s.limb([(2, 33), (2.4, 38), (1.6, 42)], [0.9, 0.6, 0.3], BARK)
    cloud(s, -10, 37.5, 19, 8, leaf, 3)
    cloud(s, 13, 35, 17, 8, leaf, 5)
    cloud(s, 1.5, 43, 25, 12, leaf, 8, 11)
    for x, top, length in ((-15, 34, 6), (-9, 33, 9), (-4, 36, 5), (7, 33, 8), (12, 31, 6), (18, 33, 7)):
        strand(s, x, top, length, MINT)


@sheet("elderlight", "The Elderlight", [BARK, (118, 84, 184), (62, 164, 156), MINT, (206, 160, 255)])
def _(s):
    s.view(0, 1, 236, 232, player=False)
    s.player(-96)
    for side in (-1, 1):
        for far, lift in ((62, 20), (40, 34), (22, 46)):
            s.limb([(side * 8, lift), (side * far * 0.55, lift * 0.34), (side * far, 0)], [8, 5, 1], BARK, 0.94 if side < 0 else 0.76)
    s.limb([(0, 0), (-7, 42), (6, 88), (0, 128)], [24, 15, 12, 11], BARK)
    s.limb([(-12, 2), (6, 46), (-4, 92), (8, 126)], [6, 4.4, 3.6, 3], BARK, 1.16)
    s.glow(0, 26, 34, MINT, 0.9)
    s.ell(0, 24, 9.5, 15, MINT, 1, flat=True)
    s.ell(0, 23.4, 7.8, 13, BLACK, 1, flat=True)
    for side in (-1, 1):
        s.limb([(side * 2, 112), (side * 30, 138), (side * 62, 152)], [8, 5, 2], BARK, 0.9)
        s.limb([(0, 122), (side * 16, 158), (side * 30, 184)], [7, 4, 2], BARK, 0.9)
    rnd = random.Random(4)
    for i in range(26):
        x = -92 + i * 7.4
        top = 128 + 12 * math.cos(x / 62)
        length = rnd.uniform(10, 34)
        s.line([(x, top), (x, top - length)], 0.5, BARK, 0.9)
        s.glow(x, top - length, 6, MINT if i % 3 else (206, 160, 255), 0.8)
        s.ell(x, top - length, 1.3, 1.7, MINT if i % 3 else (206, 160, 255), 1.3, flat=True)
    for x, y, w, h, color, seed in ((-72, 146, 84, 34, (100, 74, 166), 2), (72, 146, 84, 34, (100, 74, 166), 3), (-42, 166, 96, 44, (62, 150, 150), 5), (44, 166, 96, 44, (112, 80, 180), 6), (0, 190, 120, 62, (126, 90, 196), 7), (0, 210, 72, 34, (74, 172, 164), 9)):
        cloud(s, x, y, w, h, color, seed, 11)


@sheet("blossom", "Blossom tree", [(70, 54, 60), (222, 130, 164), (244, 178, 200), (255, 226, 234)])
def _(s):
    bark, rose = (78, 60, 66), (226, 142, 172)
    s.view(0, 1, 23, 20.5, player=True)
    for side in (-1, 1):
        s.limb([(side * 0.2, 1.1), (side * 1.3, 0.3), (side * 2.1, 0)], [0.6, 0.4, 0.1], bark)
    s.limb([(0, 0), (-0.9, 3.4), (0.7, 6.6), (0.2, 8.4)], [1, 0.72, 0.6, 0.5], bark)
    for points in ([(0.5, 6.2), (-2.6, 8.6), (-5.4, 11)], [(0.5, 7), (3.4, 9), (6.4, 10.6)], [(0.2, 8.4), (-0.6, 11), (-1, 14)], [(0.3, 8), (2, 11.4), (3.2, 13.6)]):
        s.limb(points, [0.46, 0.3, 0.14], bark, 0.94)
    for x, y, w, h, seed, k in ((-6.2, 11.6, 7.4, 4, 2, 0.94), (6.6, 11.3, 7.2, 4, 3, 0.94), (-2.4, 13.6, 7.6, 4.6, 4, 1), (3.4, 14, 8, 4.8, 5, 1), (0.4, 16.4, 7.4, 4, 6, 1.08)):
        cloud(s, x, y, w, h, tone(rose, k), seed, 8, 1.4, 0.72)
    for x, y in ((-7, 0.1), (-4.4, 0.2), (4.2, 0.1), (6.8, 0.2), (2.4, 0.1), (-5.6, 5.2), (5.4, 6.6), (8.3, 4)):
        s.ell(x, y, 0.28, 0.14, rose, 1.3, turn=20, flat=True)


@sheet("deadtree", "Dead tree", [(74, 58, 72), (44, 34, 50)])
def _(s):
    wood = (88, 70, 86)
    s.view(0, 1, 15, 18.5, player=True)
    for far in (-2.3, -1.2, 1.5, 2.5):
        s.limb([(far * 0.2, 1.4), (far * 0.66, 0.5), (far, 0)], [0.6, 0.36, 0.06], wood, 0.94)
    s.limb([(0, 0), (-0.8, 3.6), (0.7, 7), (0, 10), (-1.2, 13.4), (-0.6, 17.2)], [1, 0.76, 0.6, 0.42, 0.24, 0.02], wood)
    for points, r in (([(-0.5, 4.6), (-2.6, 6), (-4.2, 8.8), (-4, 11)], 0.36), ([(0.6, 6.8), (3, 8), (4.3, 10.6), (6.4, 12.4)], 0.42), ([(0.1, 9.6), (2, 11.4), (2.4, 14.6)], 0.3), ([(-0.9, 12.4), (-3, 13.6), (-4, 15.8)], 0.22),
                      ([(-3.4, 7.4), (-5.4, 8.4), (-6.6, 10)], 0.2), ([(4, 9.8), (5.8, 9.6), (7, 8.8)], 0.2), ([(3.7, 9.2), (3.5, 11.4), (4.4, 13)], 0.18)):
        s.limb(points, [r] + [r * (1 - (i + 1) / (len(points) - 1)) + 0.01 for i in range(len(points) - 1)], wood, 0.94)
    s.limb([(0.4, 5), (1.9, 5.5)], [0.4, 0.34], wood, 0.9)
    s.ell(1.95, 5.52, 0.18, 0.34, (150, 124, 120), 1, turn=-20)
    s.ell(-0.5, 3.3, 0.36, 0.56, BLACK, 1, flat=True)
    s.ell(-0.56, 3.36, 0.5, 0.72, wood, 1.2, flat=True, alpha=0.3)


@sheet("pine", "Pine", [(44, 78, 78), (70, 54, 56)])
def _(s):
    needle, bark = (48, 88, 86), (84, 66, 66)
    s.view(0, 1, 25, 46, player=True)
    for side in (-1, 1):
        s.limb([(0, 2), (side * 1.7, 0.6), (side * 2.8, 0)], [0.9, 0.6, 0.1], bark)
    s.limb([(0, 0), (0.2, 20), (0, 42)], [1.2, 0.8, 0.2], bark)
    rnd = random.Random(3)
    for tier in range(5):
        y, half, tall = 8 + tier * 6.9, 10.8 - tier * 1.8, 11.4 - tier * 0.5
        count = 9 - tier
        lower = []
        for i in range(count * 2 + 1):
            t = i / (count * 2) * 2 - 1
            lower.append((t * half * (1 if i % 2 == 0 else 0.96), y + (0 if i % 2 == 0 else 1.5) + (1 - abs(t)) * -1.1 + rnd.uniform(-0.4, 0.3)))
        s.poly([(0, y + tall)] + [(half * 0.34, y + tall * 0.5)] + lower[::-1] + [(-half * 0.34, y + tall * 0.5)], needle, 0.94 + tier * 0.05)
        s.poly([(0, y + tall), (-half * 0.34, y + tall * 0.5)] + lower[:count - 1] + [(-half * 0.1, y + tall * 0.3)], needle, 1.2 + tier * 0.03, edge=False)
        s.poly([(0, y + tall), (half * 0.34, y + tall * 0.5)] + lower[::-1][:count // 2 + 1] + [(half * 0.4, y + tall * 0.3)], needle, 0.64, edge=False)


@sheet("mushroom", "Giant mushroom", [(150, 214, 222), BARK, MINT])
def _(s):
    cap = (132, 204, 214)
    s.view(0, 1, 15, 12.4, player=True)
    s.limb([(0, 0), (-0.3, 3), (0.3, 7.4)], [1.15, 0.62, 0.7], BARK)
    s.poly([(-1.3, 5.3), (-1.7, 4.5), (-1.1, 4.8), (-0.6, 4.2), (-0.1, 4.7), (0.5, 4.2), (0.9, 4.8), (1.6, 4.4), (1.3, 5.4)], BARK, 1.18)
    s.glow(0.2, 6.8, 6, MINT, 0.8)
    s.ell(0.2, 7.1, 4.7, 0.8, MINT, 0.9, flat=True)
    for i in range(-7, 8):
        s.line([(0.2 + i * 0.24, 7.3), (0.2 + i * 0.62, 7)], 0.1, MINT, 1.7)
    s.poly([(-5.2, 7.2), (-5, 7.9), (-3.8, 9.6), (-1.6, 10.9), (0.6, 11.1), (2.9, 10.2), (4.7, 8.5), (5.5, 7.3), (4.6, 7.0), (2.6, 7.4), (0.2, 7.5), (-2.4, 7.4), (-4.4, 6.9)], cap)
    s.poly([(-5, 7.9), (-3.8, 9.6), (-1.6, 10.9), (0.6, 11.1), (-0.6, 9.9), (-2.8, 8.6)], cap, 1.24, edge=False)
    s.poly([(2.9, 10.2), (4.7, 8.5), (5.5, 7.3), (4.6, 7), (2.6, 7.4), (2.4, 8.8)], cap, 0.74, edge=False)
    for x, y, r, t in ((-2.6, 9.5, 0.6, 32), (-0.4, 10.2, 0.72, 8), (1.9, 9.6, 0.52, -24), (-3.9, 8.2, 0.42, 44), (0.6, 8.6, 0.44, 0), (3.6, 8.3, 0.4, -40)):
        s.ell(x, y, r, r * 0.66, cap, 1.56, turn=t, flat=True)
    for x, h, r in ((-3.4, 2.2, 1.1), (3, 3, 1.4)):
        s.limb([(x * 0.86, 0), (x, h)], [0.26, 0.18], BARK)
        s.glow(x, h, 1.6, MINT, 0.6)
        s.poly([(x - r, h - 0.1), (x - r * 0.7, h + r * 0.5), (x, h + r * 0.8), (x + r * 0.7, h + r * 0.45), (x + r, h - 0.1), (x, h + 0.08)], cap, 1.05)


@sheet("root", "Root and tendril", [BARK, (82, 42, 96), MAGENTA])
def _(s):
    s.view(0, 0.6, 48, 30, player=True)
    s.limb([(-21, 0), (-15, 9), (-3, 17), (10, 18.6), (18, 15), (20, 10.5), (16.4, 9), (14.6, 11.4)], [3.4, 3, 2.6, 2.1, 1.5, 1, 0.5, 0.05], BARK)
    s.limb([(-11, 12), (-7, 5), (-6, 0)], [1.3, 0.8, 0.1], BARK, 0.9)
    s.limb([(-1, 17), (4, 9), (3, 2.4), (5, 0)], [1.1, 0.7, 0.4, 0.05], BARK, 0.9)
    s.limb([(8, 18.6), (12, 23), (16, 24)], [0.9, 0.5, 0.03], BARK, 0.9)
    s.view(0.6, 1, 14, 17)
    flesh = (88, 46, 104)
    s.limb([(3, 0), (4.6, 4), (2.6, 8), (-1.6, 9.8), (-5, 8.2), (-4.8, 5.6), (-3, 5.8)], [1.9, 1.7, 1.4, 1, 0.7, 0.4, 0.03], flesh)
    for x, y, t in ((6.4, 4.6, 76), (5, 7.8, 50), (1.6, 10.3, 14), (-2, 10.9, -8)):
        s.poly([(x - 0.4, y - 0.2), (x + math.sin(math.radians(t)) * 1.7, y + math.cos(math.radians(t)) * 1.7), (x + 0.4, y - 0.3)], flesh, 0.6)
    for x, y, r in ((2.7, 2, 0.5), (2.9, 4.2, 0.46), (1.6, 6.4, 0.4), (-0.6, 8.1, 0.34), (-2.8, 7.9, 0.28)):
        s.glow(x, y, r * 2.6, MAGENTA)
        s.ell(x, y, r, r * 0.8, MAGENTA, 1.2, flat=True)


@sheet("waterfall", "Waterfall", [(150, 190, 220), (236, 246, 255), SLATE])
def _(s):
    water = (132, 176, 214)
    s.view(0, 1, 66, 124, player=True)
    for x, top, low, w, k in ((-13, 116, 20, 3, 0.9), (12.6, 115, 30, 2.6, 0.9), (-7, 118, 0, 9, 0.96), (6, 118, 0, 10, 1.02), (0, 119, 0, 11, 1.16), (-16.6, 112, 58, 1.2, 1.1), (16.6, 111, 66, 1, 1.1)):
        s.poly([(x - w / 2, top), (x + w / 2, top), (x + w * 0.56, low), (x + w * 0.2, low - 2), (x - w * 0.56, low)], water, k, edge=False, alpha=0.86)
    for x, a, b in ((-8, 112, 50), (-3, 104, 20), (1, 116, 64), (3, 70, 12), (6, 110, 40), (8.6, 84, 18), (-10, 60, 10)):
        s.line([(x, a), (x + 0.3, b)], 0.7, (240, 250, 255), 1, 0.8)
    for x, w, h in ((-18, 12, 6), (-7, 9, 4), (4, 8, 4.6), (15, 13, 7)):
        s.poly([(x - w / 2, 114), (x - w * 0.36, 114 + h), (x + w * 0.1, 116 + h), (x + w / 2, 115), (x + w * 0.3, 111), (x - w * 0.24, 110)], SLATE, 1.05)
        s.poly([(x + w * 0.1, 116 + h), (x + w / 2, 115), (x + w * 0.3, 111), (x + w * 0.02, 113)], SLATE, 0.66, edge=False)
    for x, y, rx, ry, a in ((0, 2, 24, 4, 0.8), (-12, 4, 11, 6, 0.6), (12, 4, 12, 6, 0.6), (0, 7, 15, 9, 0.5), (-20, 2, 7, 3, 0.5), (21, 2, 7, 3, 0.5)):
        s.ell(x, y, rx, ry, (238, 246, 255), 1, flat=True, alpha=a)


@sheet("monolith", "Rune stone", [(116, 128, 120), MINT, MOSS])
def _(s):
    rock = (112, 124, 120)
    s.view(0, 1, 7, 15.4, player=True)
    s.poly([(-2.1, 0), (-1.5, 11.4), (0.5, 14), (1.5, 12), (2.1, 0)], rock)
    s.poly([(1, 0), (0.9, 12.8), (1.5, 12), (2.1, 0)], rock, 0.64)
    s.poly([(-1.5, 11.4), (0.5, 14), (0.9, 12.8), (-0.2, 11.6)], rock, 1.3)
    s.poly([(-1.5, 0.7), (-1.1, 10.8), (0.6, 11.2), (0.7, 0.7)], rock, 0.86)
    s.sun(-0.2, 8.9, 0.66, MINT, 0, lit=True)
    for i, (a, b) in enumerate((((-0.7, 7.3), (0.2, 7)), ((-0.1, 6.5), (0.3, 5.9)), ((-0.8, 5.5), (0.1, 5.5)), ((-0.6, 4.7), (-0.2, 4)), ((-0.8, 3.3), (0.3, 3.6)))):
        s.glow((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.9, MINT, 0.5)
        s.line([a, b], 0.17, MINT, 1.25)
    for x, w, h in ((-2.6, 1.6, 1.1), (1.9, 1.9, 1.3), (-0.6, 1.3, 0.7)):
        s.poly([(x - w / 2, 0), (x - w * 0.3, h * 0.8), (x + w * 0.16, h), (x + w / 2, 0)], rock, 0.94)
    for x, r in ((-2.2, 0.8), (-1, 0.5), (1.2, 0.6), (2.5, 0.6)):
        s.ell(x, 0.16, r, 0.34, MOSS, 1.05)


# ---------------------------------------------------------------------------- STATUES
@sheet("knight", "Knight statue", [LIME, SLATE, (150, 210, 255)])
def _(s):
    s.view(0, 1, 18, 35, player=True)
    s.box(0, 0, 13, 2, SLATE, 2.6)
    s.box(0, 2, 11, 2, SLATE, 2.2, 1.1)
    s.box(0, 4, 9.4, 3, LIME, 2, 0.86)
    s.sun(0, 5.5, 0.9, tone(LIME, 1.2), 8, tone(SLATE, 0.5))
    s.poly([(-5, 7.4), (-4.6, 18), (-3.4, 25.6), (3.4, 25.6), (4.9, 18), (5.6, 7.2), (3, 8), (-2.6, 8)], LIME, 0.6)
    for x in (-4, -2.9, 3.2, 4.3):
        s.line([(x, 8), (x * 0.8, 24)], 0.16, LIME, 0.42)
    for side in (-1, 1):
        k = 1.06 if side < 0 else 0.8
        s.poly([(side * 0.3, 7), (side * 2.7, 7), (side * 2.5, 8.2), (side * 2.2, 12.4), (side * 2.6, 13), (side * 2.5, 17.6), (side * 0.2, 17.6)], LIME, k)
        s.poly([(side * 0.4, 12), (side * 2.5, 12), (side * 2.7, 13.4), (side * 1.5, 14), (side * 0.3, 13.2)], LIME, k * 1.16)
        s.poly([(side * 0.2, 7), (side * 3, 7), (side * 2.6, 8.4), (side * 0.3, 8.4)], LIME, k * 0.9)
    for i, x in enumerate((-2.2, -0.75, 0.75, 2.2)):
        s.poly([(x - 0.8, 18.4), (x + 0.8, 18.4), (x + 0.9, 15.6), (x, 14.9), (x - 0.9, 15.6)], LIME, 1.12 - i * 0.12)
    s.poly([(-2.3, 18), (2.3, 18), (3.5, 24.6), (2, 26), (-2, 26), (-3.5, 24.6)], LIME, 1.04)
    s.poly([(0.4, 18), (2.3, 18), (3.5, 24.6), (2, 26), (0.6, 26)], LIME, 0.8, edge=False)
    s.poly([(-2.6, 18), (2.6, 18), (2.5, 18.9), (-2.5, 18.9)], SLATE, 1.1)
    for side in (-1, 1):
        k = 1.1 if side < 0 else 0.76
        s.limb([(side * 4.2, 24.4), (side * 4.9, 20.6), (side * 1, 19.2)], [1.05, 0.95, 0.75], LIME, k)
        for j, r in enumerate((2.1, 1.75, 1.35)):
            s.ell(side * (3.9 + j * 0.16), 24.3 + j * 0.62, r, r * 0.62, LIME, k * (0.92 + j * 0.12), turn=side * -24)
    s.poly([(-0.52, 18.6), (0.52, 18.6), (0.44, 8.4), (0, 7.2), (-0.44, 8.4)], LIME, 1.24)
    s.line([(0, 18.4), (0, 8.4)], 0.1, LIME, 0.7)
    s.poly([(-2.2, 18.5), (2.2, 18.5), (2.3, 19.2), (-2.3, 19.2)], SLATE, 1.24)
    s.ell(-0.5, 20, 0.8, 0.6, LIME, 1.14)
    s.ell(0.5, 20.4, 0.8, 0.6, LIME, 1)
    s.ell(0, 21.5, 0.46, 0.46, SLATE, 1.3)
    s.poly([(-1.45, 26), (1.45, 26), (1.6, 28.6), (1, 30.4), (-1, 30.4), (-1.6, 28.6)], LIME, 1.1)
    s.poly([(0.3, 26), (1.45, 26), (1.6, 28.6), (1, 30.4), (0.3, 30.4)], LIME, 0.8, edge=False)
    s.glow(0, 28.5, 2, (150, 210, 255), 0.7)
    s.poly([(-1.3, 28.8), (1.3, 28.8), (1.2, 28.3), (-1.2, 28.3)], BLACK)
    s.line([(0, 28.2), (0, 26.4)], 0.14, BLACK)
    s.poly([(-0.3, 30.2), (0.3, 30.2), (0.5, 32.4), (0, 33.6), (-0.5, 32.4)], LIME, 1.2)


@sheet("mourner", "Mourner statue", [LIME, WARM])
def _(s):
    s.view(0, 1, 11, 14.4, player=True)
    s.box(0, 0, 8.6, 1.8, SLATE, 2, 1.1)
    s.box(0, 1.8, 7.4, 0.7, LIME, 1.8, 0.8)
    s.poly([(-4, 2.5), (-3.7, 4.4), (-2.9, 6.8), (-2.5, 9.6), (-1.6, 11.4), (1.3, 11.6), (2.6, 9.6), (3.2, 6.6), (4.2, 4.2), (4.5, 2.5)], LIME)
    s.poly([(1.2, 2.5), (1.5, 6), (0.8, 9), (1.3, 11.6), (2.6, 9.6), (3.2, 6.6), (4.2, 4.2), (4.5, 2.5)], LIME, 0.7, edge=False)
    for a, b, c in (((-3.1, 2.6), (-2.3, 5.2), (-1.9, 8.2)), ((-1.9, 2.6), (-1.2, 4.6), (-1, 6.4)), ((1.9, 2.6), (1.9, 4.6), (1.4, 6.6)), ((3.1, 2.6), (2.8, 5), (2.2, 8))):
        s.line([a, b, c], 0.14, LIME, 0.5)
    s.glow(-0.2, 6.7, 3.4, WARM, 0.9)
    s.limb([(-2.3, 8.7), (-2.6, 6.8), (-0.9, 6.2)], [0.95, 0.9, 0.8], LIME, 1.14)
    s.limb([(2.3, 8.7), (2.4, 6.8), (0.6, 6.2)], [0.95, 0.9, 0.8], LIME, 0.86)
    s.ell(-0.6, 6.1, 0.56, 0.34, LIME, 1.2, turn=-14)
    s.ell(0.4, 6.1, 0.56, 0.34, LIME, 1.05, turn=14)
    s.ell(-0.1, 6.6, 0.34, 0.4, (255, 232, 170), 1, flat=True)
    s.poly([(-2.1, 9.4), (-2.2, 11.6), (-1.2, 13.4), (0.6, 13.8), (2, 12.2), (2.1, 9.6), (0.9, 8.9), (-0.9, 8.9)], LIME, 1.08)
    s.poly([(0.6, 13.8), (2, 12.2), (2.1, 9.6), (0.9, 8.9), (1.1, 11.4)], LIME, 0.72, edge=False)
    s.poly([(-1.5, 9.3), (-1.4, 11.2), (-0.4, 12.2), (0.7, 11.4), (0.9, 9.5), (-0.2, 9)], BLACK)


@sheet("winged", "Winged statue", [MARBLE, (168, 190, 226), GOLD])
def _(s):
    s.view(0, 1, 27, 31.5, player=True)
    s.box(0, 0, 8, 1.6, MARBLE, 2.2, 0.74)
    s.drum(0.3, 1.8, 3.4, 2.4, MARBLE, 3)

    def wing(side, full):
        k = 1.04 if side < 0 else 0.84
        for row, (count, long, color) in enumerate(((7, 11.5, (160, 184, 224)), (6, 8, (196, 210, 236)), (5, 5, MARBLE))):
            for i in range(count):
                t = i / (count - 1)
                if not full and t > 0.5:
                    continue
                root = (side * (1.6 + t * 6.2), 19 + t * 6 - row * 0.1)
                turn = math.radians(8 + t * 44)
                size = long * (0.66 + t * 0.44)
                tip = (root[0] + side * math.sin(turn) * size, root[1] - math.cos(turn) * size)
                a = (-(tip[1] - root[1]) / size * 0.62, (tip[0] - root[0]) / size * 0.62)
                s.poly([(root[0] + a[0], root[1] + a[1]), (tip[0] + a[0] * 0.7, tip[1] + a[1] * 0.7), (tip[0] - side * 0.1, tip[1] - 0.7), (tip[0] - a[0] * 0.7, tip[1] - a[1] * 0.7), (root[0] - a[0], root[1] - a[1])], color, k)
        s.limb([(side * 1, 18), (side * (4.6 if full else 3.4), 24), (side * (8.2 if full else 5), 25.8 if full else 24.6)], [0.9, 0.8, 0.5], MARBLE, k * 1.1)
    wing(-1, True)
    wing(1, False)
    s.poly([(-2.4, 4.2), (-1.5, 12), (-1.3, 16), (-1.7, 20.6), (1.7, 20.6), (1.4, 16), (1.7, 12), (2.7, 4.2)], MARBLE)
    s.poly([(0.6, 4.2), (0.5, 12), (0.5, 20.6), (1.7, 20.6), (1.4, 16), (1.7, 12), (2.7, 4.2)], MARBLE, 0.76, edge=False)
    for x in (-1.5, -0.7, 0.3, 1.5):
        s.line([(x, 4.4), (x * 0.62, 11.6)], 0.14, (150, 160, 190))
    s.poly([(-1.46, 15.6), (1.5, 15.6), (1.42, 16.4), (-1.4, 16.4)], GOLD)
    s.limb([(1.7, 19.8), (3, 17), (3.5, 19.8)], [0.62, 0.5, 0.4], MARBLE, 0.86)
    s.limb([(-1.7, 19.8), (-2.4, 16.8), (-0.9, 14.9)], [0.62, 0.5, 0.4], MARBLE, 1.1)
    s.line([(3.7, 3), (3.7, 27.6)], 0.3, GOLD, 0.94)
    s.poly([(3.1, 27.4), (3.7, 30.6), (4.3, 27.4), (3.7, 26.6)], GOLD, 1.2)
    s.ell(0, 22.5, 1.14, 1.34, MARBLE, 1.05)
    s.poly([(-1.3, 22.4), (-1, 24), (0, 24.5), (1, 24), (1.3, 22.4), (1.1, 20.8), (0.9, 23), (0, 23.5), (-0.9, 23), (-1.1, 20.8)], MARBLE, 0.8)
    s.glow(0, 24.6, 3.4, GOLD, 0.5)
    for rx in (2.3,):
        s.out.append(f'<ellipse cx="{s.at((0, 24.9))[0]:.1f}" cy="{s.at((0, 24.9))[1]:.1f}" rx="{rx * s.scale:.1f}" ry="{0.6 * s.scale:.1f}" fill="none" stroke="#f0cc78" stroke-width="{0.24 * s.scale:.1f}"/>')


@sheet("colossus", "Seated colossus", [DEEP, BRONZE, COLD])
def _(s):
    s.view(0, 1, 34, 42, player=True)
    s.box(0, 0, 25, 3, DEEP, 3, 0.66)
    s.box(0, 3, 21, 27, DEEP, 3, 0.56)
    for x in (-9.4, 9.4):
        s.box(x, 3, 3.6, 13, DEEP, 1, 0.8)
        s.poly([(x - 1.8, 30), (x + 1.8, 30), (x, 35)], DEEP, 0.72)
    for side in (-1, 1):
        k = 1.04 if side < 0 else 0.74
        s.limb([(side * 4.3, 16.4), (side * 4.9, 12)], [3, 2.7], DEEP, k)
        s.poly([(side * 2.5, 13.4), (side * 7.2, 13.4), (side * 6.6, 5), (side * 2.9, 5)], DEEP, k)
        s.ell(side * 4.9, 13.6, 2.5, 1.6, DEEP, k * 1.12)
        s.poly([(side * 2.2, 3), (side * 7.6, 3), (side * 7.1, 5.4), (side * 2.7, 5.4)], DEEP, k * 1.05)
        for t in range(4):
            s.ell(side * (2.9 + t * 1.3), 3.4, 0.66, 0.5, DEEP, k * 1.2)
        s.line([(side * 2.6, 5.2), (side * 7.1, 4.4)], 0.5, BRONZE, 0.9)
    s.poly([(-5, 14.6), (5, 14.6), (6.6, 25.6), (3.6, 28.4), (-3.6, 28.4), (-6.6, 25.6)], DEEP, 1)
    s.poly([(1.2, 14.6), (5, 14.6), (6.6, 25.6), (3.6, 28.4), (1.2, 28.4)], DEEP, 0.74, edge=False)
    s.poly([(-4.4, 20), (0, 18), (4.4, 20), (5.4, 26), (0, 27.6), (-5.4, 26)], BRONZE, 0.94)
    s.glow(0, 23, 5, COLD, 0.8)
    s.poly([(0, 24.9), (1.3, 23), (0, 21), (-1.3, 23)], COLD, 1.2)
    s.poly([(-3.4, 14.6), (3.4, 14.6), (2.7, 6), (0, 5), (-2.7, 6)], DEEP, 0.88)
    s.sun(0, 11, 1.2, BRONZE, 8, tone(DEEP, 0.4))
    for side in (-1, 1):
        k = 1.12 if side < 0 else 0.78
        s.limb([(side * 7.4, 25), (side * 9.4, 19), (side * 5.6, 14.6)], [2.5, 2, 1.5], DEEP, k)
        s.ell(side * 7.2, 26, 2.9, 2.3, DEEP, k * 1.05)
        s.poly([(side * 8.9, 20.4), (side * 10.8, 19.2), (side * 9.6, 16.8), (side * 7.8, 18)], BRONZE, k)
        for f in range(4):
            if side > 0 and f == 3:
                continue
            s.line([(side * (4.2 + f * 0.8), 14.9), (side * (3.9 + f * 0.8), 12.7)], 0.66, DEEP, k * 1.16)
    s.poly([(-2.6, 28), (-2.9, 32.6), (-2.2, 35), (2.2, 35), (2.9, 32.6), (2.6, 28)], DEEP, 1.1)
    s.poly([(0.8, 28), (0.8, 35), (2.2, 35), (2.9, 32.6), (2.6, 28)], DEEP, 0.8, edge=False)
    s.poly([(-2.8, 32.8), (2.8, 32.8), (2.5, 33.8), (-2.5, 33.8)], DEEP, 1.3)
    for side in (-1, 1):
        s.glow(side * 1.1, 32.2, 1.1, COLD, 0.7)
        s.ell(side * 1.1, 32.2, 0.42, 0.2, COLD, 1.2, flat=True)
    s.poly([(-0.5, 32.6), (0.5, 32.6), (0.7, 30.6), (-0.7, 30.6)], DEEP, 1.24)
    for i, (w, y) in enumerate(((2.9, 29.8), (2.4, 28), (1.8, 26.2), (1.2, 24.4))):
        s.poly([(-w, y), (w, y), (w * 0.84, y - 1.9), (0, y - 2.3), (-w * 0.84, y - 1.9)], DEEP, 1.2 - i * 0.06)
    for i in range(-2, 3):
        s.poly([(i * 1.2 - 0.6, 35), (i * 1.2 + 0.6, 35), (i * 1.25, 38.6 - abs(i) * 0.8)], BRONZE, 1.1 - abs(i) * 0.08)
    s.poly([(-3, 34.6), (3, 34.6), (2.9, 35.6), (-2.9, 35.6)], BRONZE, 0.9)
    for path in ([(-5, 24), (-3.6, 22.4), (-4, 21)], [(5.4, 10), (4.6, 8.4), (5.3, 7)], [(-8.4, 27), (-7, 25.4), (-7.4, 24)]):
        s.line(path, 0.18, BLACK)


@sheet("gravestone", "Gravestones", [LIME, MOSS, WARM])
def _(s):
    s.view(0, 1, 11, 7.4, player=True)
    s.box(-2.4, 0, 3.6, 0.6, LIME, 1, 0.74)
    s.poly([(-3.9, 0.6), (-3.8, 4.2), (-3.3, 5.3), (-2.4, 5.8), (-1.5, 5.3), (-1, 4.2), (-0.9, 0.6)], LIME)
    s.poly([(-1.5, 5.3), (-1, 4.2), (-0.9, 0.6), (-0.4, 0.8), (-0.5, 4.3), (-1.1, 5.5), (-2, 6), (-2.4, 5.8)], LIME, 0.66)
    s.sun(-2.4, 4, 0.72, tone(LIME, 1.3), 8, tone(LIME, 0.42))
    for y, w in ((2.6, 1), (2.1, 0.8), (1.6, 0.9)):
        s.line([(-2.4 - w, y), (-2.4 + w, y)], 0.12, LIME, 0.52)
    s.line([(-3.7, 3.4), (-3.1, 2.9), (-3.2, 2.2), (-2.7, 1.5)], 0.09, BLACK)
    s.poly([(-3.3, 5.3), (-3.8, 4.2), (-3.5, 4.5), (-3.1, 5)], SLATE, 0.6)
    s.poly([(0.2, 0), (4.9, 0), (4.4, 0.8), (0.5, 0.8)], LIME, 0.9)
    s.poly([(0.5, 0.8), (4.4, 0.8), (4.9, 1.1), (1.1, 1.1)], LIME, 1.2)
    s.box(3.6, 0.9, 1.5, 0.5, LIME, 0.6, 0.8)
    s.poly([(3, 1.4), (4.2, 1.4), (4, 4), (3.6, 4.9), (3.2, 4)], LIME, 1.04)
    s.poly([(3.7, 1.4), (4.2, 1.4), (4, 4), (3.6, 4.9)], LIME, 0.7, edge=False)
    s.glow(1.6, 1.9, 1.8, WARM, 0.9)
    s.poly([(1.35, 1), (1.85, 1), (1.8, 1.5), (1.4, 1.56)], CREAM)
    s.flame(1.6, 1.5, 0.3, 0.5)
    for x, r in ((-4.1, 0.5), (-3.1, 0.4), (-0.7, 0.44), (0.5, 0.4), (4.6, 0.44)):
        s.ell(x, 0.16, r, 0.26, MOSS, 1.05)
    s.poly([(-3.9, 0.6), (-3.86, 2), (-3.5, 1.4), (-3.2, 0.9), (-2.9, 0.6)], MOSS, 0.95)


# ---------------------------------------------------------------------------- PLACES
@sheet("pylon", "Ancient pylon", [DEEP, BRONZE, COLD])
def _(s):
    s.view(0, 1, 13, 37, player=True)
    s.box(0, 0, 9.6, 1.4, DEEP, 2, 0.74)
    s.box(0, 1.4, 7.8, 1.4, DEEP, 1.6, 0.9)
    y = 2.8
    for i, (low, high, tall) in enumerate(((3.1, 2.8, 8.4), (2.6, 2.3, 7.6), (2.1, 1.8, 6.8))):
        s.poly([(-low, y), (low, y), (high, y + tall), (-high, y + tall)], DEEP, 1)
        s.poly([(-low, y), (-low * 0.66, y), (-high * 0.66, y + tall), (-high, y + tall)], DEEP, 1.26, edge=False)
        s.poly([(low * 0.66, y), (low, y), (high, y + tall), (high * 0.66, y + tall)], DEEP, 0.62, edge=False)
        for x in (-0.36, 0, 0.36):
            s.line([(low * x, y + 0.6), (high * x, y + tall - 0.6)], 0.22, DEEP, 0.56)
        y += tall
        w = high + 0.5
        s.poly([(-w, y - 0.2), (w, y - 0.2), (w * 0.94, y + 1.3), (-w * 0.94, y + 1.3)], BRONZE)
        s.poly([(w * 0.5, y - 0.2), (w, y - 0.2), (w * 0.94, y + 1.3), (w * 0.5, y + 1.3)], BRONZE, 0.66, edge=False)
        for x in (-0.5, 0, 0.5):
            s.glow(x * w, y + 0.55, 1.3, COLD, 0.6)
            s.line([(x * w - 0.3, y + 0.55), (x * w + 0.3, y + 0.55)], 0.34, COLD, 1.2)
        y += 1.3
    for x in (-1.5, -0.5, 0.5, 1.5):
        s.limb([(x, y), (x * 1.3, y + 2), (x * 0.5, y + 4.4)], [0.28, 0.24, 0.1], BRONZE, 1.1 - x * 0.14)
    s.glow(0, y + 2, 5, COLD, 1)
    s.poly([(0, y + 3.4), (0.9, y + 2), (0, y + 0.5), (-0.9, y + 2)], COLD, 1.3)


@sheet("deephouse", "House of the Depths", [DEEP, BRONZE, WARM])
def _(s):
    s.view(0, 1, 27, 37, player=True)
    s.box(0, 0, 22, 1.4, DEEP, 4, 0.7)
    s.box(0, 1.4, 18, 16, DEEP, 4)
    s.box(0, 17.4, 19, 1, BRONZE, 4.2, 0.9)
    s.box(0, 18.4, 14, 11, DEEP, 3.4, 1.06)
    for x in (-8.6, 8.6):
        s.poly([(x - 1.3, 1.4), (x + 1.3, 1.4), (x + 0.8, 17.4), (x - 0.8, 17.4)], DEEP, 1.2 if x < 0 else 0.8)
    for x in (-6.7, 6.7):
        s.poly([(x - 0.9, 18.4), (x + 0.9, 18.4), (x + 0.6, 29.4), (x - 0.6, 29.4)], DEEP, 1.2 if x < 0 else 0.84)
    s.box(0, 29.4, 15, 1, DEEP, 3.6, 0.8)
    for x in range(-3, 4):
        s.box(x * 2.2, 30.4, 1.3, 1.9, DEEP, 0.7, 1.1)
    s.poly([(-2.6, 1.4), (-2.6, 7), (0, 10.6), (2.6, 7), (2.6, 1.4)], DEEP, 1.3)
    s.glow(0, 5, 5, WARM, 0.5)
    s.poly([(-1.9, 1.4), (-1.9, 6.7), (0, 9.4), (1.9, 6.7), (1.9, 1.4)], BLACK)
    s.poly([(-3.1, 7.2), (0, 11.6), (3.1, 7.2), (3.5, 7.8), (0, 12.8), (-3.5, 7.8)], BRONZE)

    def window(x, y, w=1.1, h=3.4):
        s.glow(x, y + h / 2, 2.6, WARM, 0.8)
        s.poly([(x - w, y - 0.3), (x + w, y - 0.3), (x + w, y + h), (x, y + h + 1.2), (x - w, y + h)], DEEP, 1.3)
        s.poly([(x - w * 0.56, y), (x + w * 0.56, y), (x + w * 0.56, y + h - 0.2), (x, y + h + 0.5), (x - w * 0.56, y + h - 0.2)], WARM, 1.1)
        s.line([(x, y), (x, y + h)], 0.16, DEEP, 0.5)
    window(-5.6, 9.4)
    window(5.6, 9.4)
    window(-3.6, 21.4)
    window(3.6, 21.4)
    s.box(0, 19.6, 5, 0.5, BRONZE, 2, 0.9)
    for x in (-2.2, -1.1, 0, 1.1, 2.2):
        s.line([(x + 0.3, 20.1), (x + 0.3, 21.8)], 0.16, BRONZE)
    s.line([(-2.1, 21.8), (2.7, 21.8)], 0.24, BRONZE, 1.2)
    s.limb([(9.6, 3), (9.8, 12), (9.6, 15), (7.8, 16.4)], [0.5, 0.5, 0.5, 0.5], BRONZE, 0.9)
    s.drum(5, 30.6, 1, 4.2, BRONZE)


@sheet("floatingrock", "Floating rock", [(66, 48, 92), MAGENTA])
def _(s):
    rock = (82, 62, 110)
    s.view(0, 1, 16, 19, player=True)
    s.ox += 0
    up = 1.6
    pts = lambda *p: [(x, y + up) for x, y in p]
    s.poly(pts((-5.2, 12.4), (-3, 14.6), (1.4, 15.4), (5, 13.4), (6, 11), (4.2, 8), (1.8, 3.4), (0.7, 0), (-0.8, 3.8), (-2.8, 7.6), (-5.4, 10)), rock)
    s.poly(pts((-5.2, 12.4), (-3, 14.6), (1.4, 15.4), (5, 13.4), (1.6, 12.6), (-2, 11.8)), rock, 1.34)
    s.poly(pts((-5.2, 12.4), (-2, 11.8), (-1.6, 7), (-2.8, 7.6), (-5.4, 10)), rock, 1.14)
    s.poly(pts((-2, 11.8), (1.6, 12.6), (1.5, 6.4), (0.7, 0), (-0.8, 3.8), (-1.6, 7)), rock, 0.94)
    s.poly(pts((1.6, 12.6), (5, 13.4), (6, 11), (4.2, 8), (1.8, 3.4), (1.5, 6.4)), rock, 0.62)
    for step in (((-2.6, 7.4), (-1.1, 9), (0.2, 7.8), (-0.8, 3.8)), ((1.5, 6.4), (2.9, 8), (4.2, 8), (1.8, 3.4))):
        s.poly(pts(*step), rock, 0.78)
    for path in (((-2, 11.8), (-1.2, 9.6), (-1.5, 7.6), (-0.3, 5.2)), ((-1.2, 9.6), (0.6, 8.9), (1.3, 10.2))):
        s.line(pts(*path), 0.62, MAGENTA, 0.8, 0.35)
        s.line(pts(*path), 0.24, MAGENTA, 1.35)
    s.glow(-0.9, 10.4, 4.4, MAGENTA, 0.6)
    for x, y, r, t in ((-6.8, 6, 0.9, 20), (5.6, 4.6, 0.8, 50), (7, 13, 0.7, 10), (-4, 2.4, 0.5, 70), (3.2, 1.6, 0.4, 33)):
        a = math.radians(t)
        s.poly([(x + math.cos(a + q) * r * m, y + up + math.sin(a + q) * r * m) for q, m in ((0, 1), (1.4, 0.8), (2.6, 1.1), (4, 0.7), (5.2, 0.9))], rock, 1.05)


@sheet("rift", "Rift", [BLACK, MAGENTA])
def _(s):
    s.view(0, 1, 16, 29, player=True)
    s.glow(0, 14, 15, MAGENTA, 0.75)
    for a0, a1 in ((0.2, 1.1), (1.35, 2.5), (2.8, 3.9), (4.15, 5.2), (5.45, 6.1)):
        s.line([(math.cos(a0 + (a1 - a0) * i / 10) * 6.8, 14 + math.sin(a0 + (a1 - a0) * i / 10) * 8.6) for i in range(11)], 0.3, MAGENTA, 1.3, 0.8)
    left = [(0.5, 27.6), (-0.5, 23.4), (-0.1, 21), (-1.8, 17.4), (-1, 15.6), (-2.3, 12.4), (-0.9, 9.4), (-1.2, 6.6), (-0.2, 4), (-0.5, 0.4)]
    right = [(0.3, 4.4), (0.9, 7.4), (0.6, 9.8), (2.1, 12.6), (1.2, 15.2), (1.7, 18.4), (0.5, 21.2), (0.7, 24)]
    grow = lambda p, k: [(x * k, 14 + (y - 14) * (1 + (k - 1) * 0.16)) for x, y in p]
    s.poly(grow(left + right, 1.34), MAGENTA, 1.2, edge=False)
    s.poly(grow(left + right, 1.12), (255, 214, 252), edge=False)
    s.poly(left + right, (8, 4, 14), edge=False)
    for x, y, h, t in ((-4, 19, 2.6, -30), (-5, 12, 3.2, 12), (-3.6, 6, 2, 40), (4, 8.6, 2.8, -24), (5, 16, 2.4, 20), (3.2, 22.6, 1.8, -14)):
        a = math.radians(t)
        c, n = math.cos(a), math.sin(a)
        shape = [(0, h / 2), (h * 0.17, 0), (0, -h / 2), (-h * 0.17, 0)]
        s.poly([(x + px * c - py * n, y + px * n + py * c) for px, py in shape], (52, 26, 70))
        s.line([(x + 0 * c - h / 2 * n, y + h / 2 * c), (x - h * 0.17 * c, y - h * 0.17 * n), (x + h / 2 * n, y - h / 2 * c)], 0.12, MAGENTA, 1.3)


@sheet("column", "Columns", [MARBLE, GOLD, LIME])
def _(s):
    s.view(0, 0.44, 9, 31.5)
    s.box(0, 0, 6.4, 1.2, MARBLE, 1.4, 0.84)
    s.drum(0, 1.3, 2.7, 0.9, MARBLE)
    s.drum(0, 2.2, 2.3, 0.7, GOLD)
    s.drum(0, 2.9, 2, 23.4, MARBLE, 1.66, lid=False)
    for i in range(-3, 4):
        t = math.sin(i / 3.6 * math.pi / 2)
        s.line([(t * 1.9, 3.3), (t * 1.58, 26)], 0.17, (140, 148, 178), 1, 0.85)
    s.drum(0, 26.3, 1.9, 0.6, GOLD)
    s.poly([(-2, 26.9), (2, 26.9), (2.7, 28.4), (-2.7, 28.4)], MARBLE, 0.94)
    for side in (-1, 1):
        s.ell(side * 2.5, 27.5, 0.95, 0.95, MARBLE, 1.1 if side < 0 else 0.84)
        s.ell(side * 2.5, 27.5, 0.56, 0.56, MARBLE, 0.64, flat=True)
        s.ell(side * 2.5, 27.5, 0.24, 0.24, MARBLE, 1.1, flat=True)
    s.box(0, 28.4, 6.2, 1.2, MARBLE, 1.3, 1.02)
    s.view(0.44, 1, 10, 12.6, player=True)
    s.box(-0.6, 0, 4.8, 1.2, SLATE, 1.2)
    s.drum(-0.6, 1.3, 2, 0.7, LIME)
    for x, top, k in ((-1.9, 6.4, 1.1), (0.8, 7.4, 0.74), (-0.6, 9.2, 1)):
        s.drum(x, 2, 0.9 if x == -0.6 else 0.62, top - 2, LIME, k=k, lid=False)
    s.poly([(-2.5, 6.1), (-2, 7.3), (-1.4, 6.6), (-1, 9), (-0.5, 10.2), (0, 8.6), (0.5, 9.1), (0.9, 7.2), (1.5, 7.5), (1.3, 6.4), (-2, 5.7)], LIME, 1.16)
    s.drum(-0.6, 5, 2, 0.5, SLATE)
    s.poly([(2.4, 0), (2.1, 1.1), (2.9, 2), (4.6, 1.9), (5.3, 0.9), (5, 0)], LIME, 0.92)
    s.ell(4.5, 0.98, 0.6, 0.92, LIME, 1.14, turn=10, flat=True)
    for x, r in ((1.9, 0.3), (-3.6, 0.4), (-4.2, 0.24)):
        s.poly([(x - r, 0), (x - r * 0.4, r), (x + r * 0.6, r * 1.1), (x + r, 0)], LIME)


# ---------------------------------------------------------------------------- VILLAGE
@sheet("stall", "Market stall", [(92, 112, 150), CREAM, WOOD, (196, 72, 62)])
def _(s):
    blue = (92, 114, 156)
    s.view(0, 1, 12, 11.4, player=True)
    for x in (-3.9, 4.5):
        s.box(x + 0.6, 0, 0.4, 9.9, DARKWOOD, 0.3)
    for x in (-4.5, 4.5):
        s.box(x, 0, 0.5, 8, WOOD, 0.3)
    s.box(0, 0.3, 9, 3.2, WOOD, 1.2)
    for x in (-3, -1.5, 0, 1.5, 3):
        s.line([(x, 0.3), (x, 3.5)], 0.06, WOOD, 0.5)
    for x in (-2.3, 2.3):
        s.line([(x - 1.9, 0.5), (x + 1.9, 3.3)], 0.3, DARKWOOD)
        s.line([(x - 1.9, 3.3), (x + 1.9, 0.5)], 0.3, DARKWOOD)
    s.box(0, 3.5, 10, 0.4, WOOD, 1.6, 1.16)
    for i in range(5):
        x = -4.2 + i * 2.1
        color = blue if i % 2 == 0 else CREAM
        sag = [(x - 1.05, 8), (x - 0.5, 7.88), (x + 0.5, 7.88), (x + 1.05, 8)]
        s.poly(sag + [(x + 1.55, 10.2), (x + 0.5, 10.02), (x - 0.5, 10.02), (x - 0.55, 10.2)], color, 1.06)
        s.poly([(x - 1.05, 8), (x + 1.05, 8), (x + 1.05, 7.3), (x + 0.6, 6.8), (x, 6.62), (x - 0.6, 6.8), (x - 1.05, 7.3)], color, 0.9)
    s.poly([(-3.9, 3.9), (-2.3, 3.9), (-2, 4.8), (-4.2, 4.8)], STRAW, 0.84)
    for y in (4.1, 4.4, 4.7):
        s.line([(-4, y), (-2.2, y)], 0.07, STRAW, 0.5)
    for x, y in ((-3.7, 4.9), (-3.1, 5), (-2.5, 4.9), (-3.4, 5.4), (-2.8, 5.4)):
        s.ell(x, y, 0.36, 0.36, (198, 70, 62), 1.05)
    for x in (-1.2, -0.5, 0.2):
        s.ell(x, 4.2, 0.5, 0.28, (200, 142, 84), 1.05, turn=12)
    for x, h in ((1.3, 1.2), (2, 1.5)):
        s.ell(x, 3.9 + h * 0.45, 0.36, h * 0.45, blue, 0.94)
        s.drum(x, 3.9 + h * 0.86, 0.15, 0.24, CREAM)
    s.ell(3.5, 4.4, 0.8, 0.58, (214, 126, 54), 1)
    for x in (3.2, 3.5, 3.8):
        s.line([(x, 3.95), (x, 4.9)], 0.05, (214, 126, 54), 0.6)
    for x, kind in ((-3.4, "pot"), (-1.2, "garlic"), (3.2, "lamp")):
        s.line([(x, 7.6), (x, 6.3)], 0.07, ROPE)
        if kind == "pot":
            s.ell(x, 5.9, 0.5, 0.46, (180, 96, 70))
        elif kind == "garlic":
            for j in range(4):
                s.ell(x + (j % 2 - 0.5) * 0.24, 6.3 - j * 0.24, 0.2, 0.2, CREAM, 1)
        else:
            s.glow(x, 5.8, 1.7, WARM, 0.9)
            s.box(x, 5.4, 0.6, 0.84, WARM, 0, 1.2)
            s.poly([(x - 0.46, 6.24), (x + 0.46, 6.24), (x, 6.66)], IRON)


@sheet("cargo", "Crate and barrel", [WOOD, IRON])
def _(s):
    s.view(0, 1, 9, 5.9, player=True)
    x, w, h = -2.1, 3.2, 3
    s.box(x, 0, w, h, WOOD, 1.6, 0.94)
    for i in range(1, 5):
        s.line([(x - w / 2 + i * w / 5, 0.1), (x - w / 2 + i * w / 5, h - 0.1)], 0.05, WOOD, 0.4)
    for y in (0, h - 0.44):
        s.poly([(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + 0.44), (x - w / 2, y + 0.44)], DARKWOOD, 1.3)
    for side in (-1, 1):
        a = x + side * (w / 2 - 0.22)
        s.poly([(a - 0.22, 0), (a + 0.22, 0), (a + 0.22, h), (a - 0.22, h)], DARKWOOD, 1.2)
        for y in (0.22, h - 0.22):
            s.ell(a, y, 0.08, 0.08, IRON, 1.4)
    s.sun(x, h / 2, 0.66, tone(DARKWOOD, 0.5), 8, tone(WOOD, 0.9))
    s.line([(x + w / 2 + 0.1, 0.5), (x + w / 2 + 0.7, h + 0.1)], 0.3, DARKWOOD, 0.9)
    b = 2.6
    s.poly([(b - 1.02, 0), (b - 1.3, 0.9), (b - 1.36, 1.7), (b - 1.3, 2.5), (b - 1.02, 3.4), (b + 1.02, 3.4), (b + 1.3, 2.5), (b + 1.36, 1.7), (b + 1.3, 0.9), (b + 1.02, 0)], WOOD)
    s.poly([(b + 0.4, 0), (b + 0.56, 1.7), (b + 0.4, 3.4), (b + 1.02, 3.4), (b + 1.3, 2.5), (b + 1.36, 1.7), (b + 1.3, 0.9), (b + 1.02, 0)], WOOD, 0.66, edge=False)
    for t in (-0.66, -0.3, 0.06, 0.4, 0.74):
        s.line([(b + t * 1, 0.1), (b + t * 1.34, 1.7), (b + t * 1, 3.3)], 0.05, WOOD, 0.44)
    for y, r in ((0.5, 1.2), (1.24, 1.35), (2.2, 1.34), (2.9, 1.18)):
        s.poly([(b - r, y), (b + r, y), (b + r, y + 0.26), (b - r, y + 0.26)], IRON, 1.1)
    s.ell(b, 3.4, 1.02, 0.24, WOOD, 0.9, flat=True)
    s.ell(b, 3.33, 0.84, 0.17, WOOD, 0.55, flat=True)


@sheet("cart", "Hand cart", [WOOD, STRAW, IRON])
def _(s):
    s.view(0, 1, 19, 11, player=True)
    s.line([(3.6, 3.4), (9, 0.3)], 0.44, WOOD, 0.8)
    s.line([(3, 3), (8.4, 0.1)], 0.44, WOOD, 1.1)
    rnd = random.Random(2)
    for x, y, r in ((-4, 5.8, 2.1), (-1.6, 6.5, 2.5), (1.2, 6.1, 2.2), (-2.6, 7.5, 1.6), (0, 7.7, 1.5)):
        s.ell(x, y, r, r * 0.66, STRAW, 1)
    for _i in range(30):
        x, y = rnd.uniform(-5.6, 2.8), rnd.uniform(5, 8.2)
        s.line([(x, y), (x + rnd.uniform(-0.8, 0.8), y + rnd.uniform(-0.3, 0.5))], 0.08, STRAW, rnd.choice((0.66, 1.3)))
    s.line([(0.8, 7.2), (3.6, 10.2)], 0.2, DARKWOOD, 1.2)
    s.box(-1.4, 3, 9.4, 0.5, WOOD, 1.6, 0.9)
    for y in (4, 5):
        s.poly([(-6.1, y), (3.3, y), (3.3, y + 0.5), (-6.1, y + 0.5)], WOOD, 1.1)
    for x in (-5.9, -2.8, 0.3, 3.2):
        s.poly([(x - 0.22, 3.2), (x + 0.22, 3.2), (x + 0.22, 6), (x - 0.22, 6)], DARKWOOD, 1.3)
    c = (-2.2, 2.3)
    for r, color, k in ((2.3, IRON, 1.1), (2.05, WOOD, 1), (1.62, (52, 48, 58), 1)):
        s.ell(c[0], c[1], r, r, color, k, flat=True)
    for i in range(8):
        a = i * math.pi / 4 + 0.2
        s.line([c, (c[0] + math.cos(a) * 1.8, c[1] + math.sin(a) * 1.8)], 0.26, WOOD, 1.14)
    s.ell(c[0], c[1], 0.54, 0.54, DARKWOOD, 1.2)
    s.ell(c[0], c[1], 0.24, 0.24, IRON, 1.6)


@sheet("lamp", "Street lamp", [IRON, WARM])
def _(s):
    s.view(0, 1, 8, 15.4, player=True)
    s.ox -= 10
    s.box(0, 0, 2, 0.8, SLATE, 0.8, 0.9)
    s.box(0, 0.8, 1.3, 0.6, SLATE, 0.5, 1.1)
    s.drum(0, 1.4, 0.26, 10.4, IRON, 0.2, 1.1)
    for y in (3.4, 7.4):
        s.drum(0, y, 0.44, 0.34, IRON, k=1.4)
    s.limb([(0, 10.6), (0.3, 12.6), (1.6, 13.5), (2.9, 13), (3, 12)], [0.2, 0.18, 0.16, 0.14, 0.1], IRON, 1.2)
    s.limb([(0.1, 9.4), (1.1, 10.2), (1.3, 11.4), (0.6, 11.9)], [0.14, 0.12, 0.1, 0.06], IRON, 1.2)
    s.line([(3, 12), (3, 11.4)], 0.1, IRON, 1.3)
    s.glow(3, 9.9, 4.4, WARM, 1)
    s.poly([(2.2, 9), (3.8, 9), (4, 10.7), (2, 10.7)], WARM, 1.24)
    for x0, x1 in ((2.2, 2), (3, 3), (3.8, 4)):
        s.line([(x0, 8.9), (x1, 10.8)], 0.15, IRON)
    s.poly([(1.8, 10.7), (4.2, 10.7), (3.3, 11.6), (2.7, 11.6)], IRON, 1.2)
    s.poly([(2, 8.7), (4, 8.7), (3.8, 9.05), (2.2, 9.05)], IRON, 1)
    s.poly([(2.8, 8.7), (3.2, 8.7), (3, 8.2)], IRON, 1)
    s.sun(0.9, 14.4, 0.5, WARM, 8)
    s.line([(0.9, 13.2), (0.9, 13.9)], 0.12, IRON, 1.3)


@sheet("deeplamp", "Lamp of the Depths", [BRONZE, COLD])
def _(s):
    s.view(0, 1, 5, 9.4, player=True)
    for x in (-1, 0, 1):
        s.limb([(x * 0.3, 1.1), (x * 1.1, 0.8), (x * 1.5, 0)], [0.3, 0.26, 0.06], BRONZE, 1.05 - x * 0.16)
    s.drum(0, 0.9, 0.56, 0.5, BRONZE)
    s.drum(0, 1.4, 0.34, 4.6, BRONZE, 0.28, lid=False)
    for x in (-0.16, 0.04, 0.2):
        s.line([(x, 1.5), (x * 0.9, 5.9)], 0.06, BRONZE, 0.5)
    s.drum(0, 6, 0.66, 0.34, BRONZE, 0.8)
    s.glow(0, 7.4, 3.2, COLD, 1)
    s.crystal(0, 6.3, 4, 0.9, 2, COLD, None, 1.1)
    for x in (-1, -0.34, 0.34, 1):
        s.limb([(x * 0.6, 6.2), (x * 1.15, 7.3), (x * 0.66, 8.7)], [0.16, 0.13, 0.02], BRONZE, 1.06 - x * 0.16)


@sheet("board", "Notice board", [WOOD, CREAM, (176, 52, 52)])
def _(s):
    s.view(0, 1, 11, 10.4, player=True)
    for x in (-3.6, 3.6):
        s.box(x, 0, 1.3, 0.8, SLATE, 0.5)
        s.box(x, 0.8, 0.6, 7.3, WOOD, 0.3, 0.9)
    s.box(0, 2.6, 6.7, 4.8, WOOD, 0.3, 0.86)
    for y in (3.5, 4.5, 5.5, 6.5):
        s.line([(-3.3, y), (3.3, y)], 0.05, WOOD, 0.42)
    for y in (2.5, 7.3):
        s.poly([(-3.7, y), (3.7, y), (3.7, y + 0.4), (-3.7, y + 0.4)], DARKWOOD, 1.2)
    s.poly([(-5, 7.9), (5, 7.9), (4.4, 9.6), (-4.4, 9.6)], (86, 84, 110), 1)
    for i in range(7):
        s.line([(-4.6 + i * 1.5, 8), (-4.2 + i * 1.4, 9.5)], 0.07, (86, 84, 110), 0.6)
    s.poly([(-4.7, 9.5), (4.7, 9.5), (4.7, 9.9), (-4.7, 9.9)], DARKWOOD, 1.1)

    def note(x, y, w, h, turn, kind=""):
        a = math.radians(turn)
        p = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
        s.poly([p(-w / 2, h / 2), p(w / 2, h / 2), p(w / 2, -h / 2 + 0.12), p(w * 0.2, -h / 2), p(-w * 0.1, -h / 2 + (0.34 if kind == "torn" else 0.05)), p(-w / 2, -h / 2 + 0.06)], CREAM, 0.96)
        s.poly([p(w / 2, -h / 2 + 0.12), p(w * 0.2, -h / 2), p(w * 0.42, -h / 2 + 0.34)], CREAM, 0.66)
        if kind == "sun":
            s.sun(*p(0, h * 0.16), 0.46, (70, 50, 52), 8, (40, 30, 40))
            s.ell(*p(w * 0.28, -h * 0.34), 0.24, 0.24, (182, 50, 50), 1)
        lines = (-0.24,) if kind == "sun" else (0.26, 0.06, -0.14)
        for v in lines:
            s.line([p(-w * 0.34, v * h), p(w * 0.28, v * h)], 0.07, (84, 66, 60))
        s.ell(*p(0, h / 2 - 0.14), 0.09, 0.09, IRON, 1.5)
    note(-2.3, 6, 1.5, 1.9, 5)
    note(-0.3, 5.5, 2, 2.6, -3, "sun")
    note(2.1, 6.3, 1.6, 1.3, 7)
    note(-2.4, 3.8, 1.7, 1.3, -8, "torn")
    note(1.5, 4.3, 1.3, 1.7, -6)
    note(2.8, 3.9, 0.9, 1.3, 10)
    s.line([(3, 7.9), (3, 7.5)], 0.06, IRON)
    s.glow(3, 7.1, 1.7, WARM, 0.9)
    s.box(3, 6.8, 0.44, 0.6, WARM, 0, 1.2)
    s.poly([(2.68, 7.4), (3.32, 7.4), (3, 7.66)], IRON)


@sheet("smithy", "Anvil and weapon rack", [IRON, (150, 152, 166), WOOD])
def _(s):
    s.view(0, 1, 15, 8.2, player=True)
    x = -3.6
    s.drum(x, 0, 1.3, 2.2, WOOD, 1.16)
    s.drum(x, 1.5, 1.26, 0.24, IRON, k=1.2, lid=False)
    for r in (0.8, 0.46):
        s.ell(x, 2.2, r, r * 0.2, WOOD, 0.7, flat=True, alpha=0.6)
    s.poly([(x - 1.2, 2.3), (x + 1.2, 2.3), (x + 0.8, 2.8), (x + 0.46, 3.2), (x + 0.5, 3.5), (x + 1.5, 3.7), (x + 1.5, 4.4), (x - 1.1, 4.4), (x - 1.2, 4), (x - 0.6, 3.5), (x - 0.46, 3.2), (x - 0.8, 2.8)], IRON, 1.5)
    s.poly([(x - 1.1, 4.4), (x - 2.9, 4.36), (x - 1.2, 3.7)], IRON, 1.7)
    s.poly([(x - 1.1, 4.4), (x + 1.5, 4.4), (x + 1.7, 4.54), (x - 0.9, 4.54)], (150, 152, 166), 1.2)
    s.line([(x - 0.9, 4.7), (x + 1.2, 4.9)], 0.16, WOOD, 1.1)
    s.box(x + 1.2, 4.6, 0.8, 0.56, (150, 152, 166), 0.3)
    r = 3.8
    for side in (-1, 1):
        s.line([(r + side * 2.6, 0), (r + side * 2.3, 4.7)], 0.36, WOOD)
        s.line([(r + side * 2.9, 0), (r + side * 2.4, 2.6)], 0.26, WOOD, 0.8)
    for y in (1, 4.1):
        s.poly([(r - 3, y), (r + 3, y), (r + 3, y + 0.36), (r - 3, y + 0.36)], WOOD, 1.1)
    steel = (166, 170, 186)
    s.poly([(r - 1.9, 4.5), (r - 1.4, 4.5), (r - 1.42, 1.2), (r - 1.65, 0.5), (r - 1.88, 1.2)], steel, 1.1)
    s.line([(r - 1.65, 4.3), (r - 1.65, 1.2)], 0.07, steel, 0.6)
    s.poly([(r - 2.5, 4.5), (r - 0.8, 4.5), (r - 0.8, 4.8), (r - 2.5, 4.8)], GOLD)
    s.line([(r - 1.65, 4.8), (r - 1.65, 5.9)], 0.26, (140, 46, 50))
    s.ell(r - 1.65, 6, 0.24, 0.24, GOLD)
    s.line([(r, 0.5), (r, 6.4)], 0.24, WOOD)
    s.poly([(r + 0.1, 6.2), (r + 1.3, 6.9), (r + 1.5, 5.8), (r + 1.2, 4.7), (r + 0.1, 5.3)], steel)
    s.poly([(r - 0.1, 6), (r - 0.7, 5.8), (r - 0.1, 5.5)], steel, 0.8)
    s.line([(r + 1.9, 0.4), (r + 1.9, 6.2)], 0.2, WOOD, 1.1)
    s.poly([(r + 1.9, 7.8), (r + 2.24, 6.7), (r + 1.9, 6.1), (r + 1.56, 6.7)], steel, 1.2)
    s.poly([(r + 1.7, 5.8), (r + 2.1, 5.8), (r + 2.1, 6.2), (r + 1.7, 6.2)], (140, 46, 50))


@sheet("dummy", "Practice dummy and scarecrow", [STRAW, (150, 62, 60), (84, 100, 140), WOOD])
def _(s):
    s.view(0, 1, 15, 10.4, player=True)
    x = -3.2
    s.line([(x - 1.5, 0.1), (x + 1.5, 0.1)], 0.4, WOOD)
    s.line([(x, 0), (x, 5)], 0.5, WOOD, 0.8)
    s.line([(x - 2.2, 3.9), (x + 2.2, 3.9)], 0.36, WOOD)
    s.poly([(x - 0.9, 1.7), (x + 0.9, 1.7), (x + 1.2, 3.6), (x + 0.8, 4.4), (x - 0.8, 4.4), (x - 1.2, 3.6)], STRAW)
    s.poly([(x + 0.3, 1.7), (x + 0.9, 1.7), (x + 1.2, 3.6), (x + 0.8, 4.4), (x + 0.3, 4.4)], STRAW, 0.74, edge=False)
    for i in range(-3, 4):
        s.line([(x + i * 0.28, 1.8), (x + i * 0.34, 1.2)], 0.09, STRAW, 1.1)
    for y in (2.1, 3.9):
        s.line([(x - 1.06, y), (x + 1.06, y)], 0.16, ROPE, 0.7)
    for r, c in ((0.74, CREAM), (0.5, (180, 56, 52)), (0.22, CREAM)):
        s.ell(x, 3, r, r, c, 1, flat=True)
    s.ell(x - 2, 3.7, 1, 1.05, WOOD, 1)
    s.ell(x - 2, 3.7, 0.36, 0.38, IRON, 1.6)
    s.ell(x + 2, 3.9, 0.44, 0.36, STRAW)
    s.ell(x, 5.1, 0.62, 0.68, STRAW, 1.05)
    s.poly([(x - 0.84, 5.1), (x - 0.76, 5.9), (x - 0.1, 6.34), (x + 0.6, 6), (x + 0.86, 5.3), (x + 0.3, 5.36)], (140, 142, 156))
    s.line([(x + 0.1, 5.9), (x + 0.4, 5.7)], 0.14, (140, 142, 156), 0.5)
    x = 3.6
    coat, blue = (150, 62, 60), (84, 100, 140)
    s.line([(x, 0), (x, 7)], 0.44, WOOD, 0.8)
    s.line([(x - 3, 5.9), (x + 3, 6.1)], 0.3, WOOD)
    for side in (-1, 1):
        for f in (-0.3, 0, 0.3):
            s.line([(x + side * 2.6, 5.9), (x + side * 3.4, 5.8 + f)], 0.1, STRAW, 1.1)
        s.poly([(x + side * 0.6, 6.5), (x + side * 2.8, 6.3), (x + side * 2.7, 5.2), (x + side * 2.3, 5.5), (x + side * 2, 5.1), (x + side * 0.8, 5.3)], coat, 1.06 if side < 0 else 0.78)
    s.poly([(x - 1, 6.5), (x + 1, 6.5), (x + 1.1, 4.6), (x + 1.5, 2.8), (x + 1, 3.1), (x + 0.6, 2.5), (x, 3), (x - 0.5, 2.5), (x - 1, 3.1), (x - 1.5, 2.8), (x - 1.1, 4.6)], coat)
    s.poly([(x + 0.3, 6.5), (x + 1, 6.5), (x + 1.1, 4.6), (x + 1.5, 2.8), (x + 1, 3.1), (x + 0.6, 2.5), (x + 0.3, 2.8)], coat, 0.74, edge=False)
    s.poly([(x - 0.2, 5.6), (x + 0.6, 5.7), (x + 0.5, 4.9), (x - 0.3, 4.8)], blue, 1.1)
    s.poly([(x - 0.9, 4.2), (x - 0.3, 4.3), (x - 0.4, 3.6), (x - 1, 3.6)], STRAW, 0.9)
    s.line([(x - 1.1, 4.5), (x + 1.1, 4.5)], 0.18, ROPE)
    s.ell(x, 7.3, 0.86, 0.9, ROPE, 1.14)
    for side in (-1, 1):
        s.ell(x + side * 0.34, 7.4, 0.18, 0.18, BLACK, 1, flat=True)
        s.ell(x + side * 0.34, 7.4, 0.05, 0.05, CREAM, 1, flat=True)
    smile = [(x - 0.46, 7), (x - 0.2, 6.82), (x + 0.14, 6.8), (x + 0.5, 7.06)]
    s.line(smile, 0.06, BLACK)
    for a, b in smile:
        s.line([(a, b - 0.09), (a, b + 0.09)], 0.05, BLACK)
    s.poly([(x - 1.6, 7.7), (x + 1.5, 8.1), (x + 1.5, 8.35), (x - 1.6, 7.95)], DARKWOOD, 1.3)
    s.poly([(x - 0.9, 7.95), (x + 0.9, 8.2), (x + 0.6, 9), (x + 1.3, 9.8), (x + 0.1, 9.5), (x - 0.5, 8.8)], DARKWOOD, 1.2)
    s.line([(x - 0.84, 8.1), (x + 0.84, 8.34)], 0.24, blue)


@sheet("tent", "Ridge tent", [(158, 78, 70), WOOD, (96, 104, 134)])
def _(s):
    cloth = (164, 84, 76)
    s.view(0, 1, 19, 9.4, player=True)
    for side in (-1, 1):
        s.line([(-2 + side * 5.4, 0), (-2 - side * 0.5, 8.6)], 0.34, WOOD, 1)
    s.poly([(-2, 7.9), (4.2, 7.3), (6.8, 7.7), (9, 0.2), (3, 0)], cloth, 0.7)
    for a, b in (((1.4, 7.5), (4.6, 0.1)), ((4.3, 7.3), (6.6, 0.1))):
        s.line([a, b], 0.1, cloth, 0.5)
    s.poly([(5, 4.6), (6.6, 4.4), (7, 3), (5.3, 3.1)], cloth, 0.98)
    for a, b in (((5, 4.6), (6.6, 4.4)), ((7, 3), (5.3, 3.1))):
        s.line([a, b], 0.07, CREAM, 0.8)
    s.poly([(-2, 7.9), (3, 0), (-7, 0)], (48, 34, 44))
    s.poly([(-2, 7.9), (-7, 0), (-5, 0.1), (-4.4, 2.4), (-3.2, 4.8)], cloth, 1.16)
    s.poly([(-2, 7.9), (3, 0), (1.5, 0.1), (1, 2), (-0.6, 4.4)], cloth, 1)
    s.poly([(1.5, 0.1), (1, 2), (-0.6, 4.4), (0.5, 2.2), (0.9, 0.8)], cloth, 1.3)
    s.ell(-2, 0.72, 1.7, 0.66, (96, 104, 134), 1)
    for x in (-2.9, -1.1):
        s.line([(x, 0.1), (x, 1.36)], 0.15, ROPE)
    for a, b in (((-2, 7.9), (-9.3, 0)), ((6.8, 7.7), (9.9, 0))):
        s.line([a, b], 0.08, ROPE, 1.1)
        s.line([(b[0] - 0.14, 0.6), (b[0] + 0.14, -0.1)], 0.2, WOOD)


@sheet("fire", "Fire bowls and torch", [IRON, MARBLE, GOLD, (255, 146, 60)])
def _(s):
    s.view(0, 0.3, 6, 9.6)
    for x in (-1, 0, 1):
        s.limb([(x * 0.5, 2.3), (x * 1.5, 1.2), (x * 1.9, 0)], [0.17, 0.17, 0.12], IRON, 1.2)
        s.limb([(x * 0.5, 2.2), (x * 1.3, 3.6)], [0.16, 0.16], IRON, 1.2)
        s.ell(x * 2, 0.24, 0.26, 0.26, IRON, 1.3)
    s.poly([(-1.8, 4.5), (-1.5, 3.6), (-0.7, 3), (0.7, 3), (1.5, 3.6), (1.8, 4.5)], IRON, 1.25)
    for x in (-1.2, -0.4, 0.5, 1.2):
        s.ell(x, 4.7, 0.5, 0.34, (110, 52, 40), 1.1)
    s.line([(-1.3, 4.8), (0.5, 5.2)], 0.34, DARKWOOD)
    s.line([(1.3, 4.8), (-0.3, 5.3)], 0.34, DARKWOOD, 0.8)
    s.flame(0, 4.9, 2, 3.4)
    for x in (-1.8, -1, 0, 1, 1.8):
        s.poly([(x - 0.3, 4.3), (x + 0.3, 4.3), (x * 1.12, 5.4)], IRON, 1.5)
    s.poly([(-2, 4.2), (2, 4.2), (1.9, 4.6), (-1.9, 4.6)], IRON, 1.5)
    s.view(0.28, 0.48, 3, 8.4)
    s.line([(-0.1, 0), (0.1, 4.9)], 0.38, DARKWOOD, 1.1)
    for x, w in ((-0.7, 1), (0.6, 1.1)):
        s.poly([(x - w / 2, 0), (x - w * 0.2, 0.9), (x + w * 0.3, 0.7), (x + w / 2, 0)], SLATE)
    s.drum(0.05, 3.3, 0.28, 0.6, ROPE)
    s.poly([(-0.34, 4.6), (0.44, 4.6), (0.6, 5.6), (-0.5, 5.6)], ROPE, 0.8)
    s.flame(0.06, 5.4, 0.9, 2)
    for x in (-0.5, 0, 0.6):
        s.line([(x * 0.6 + 0.04, 4.6), (x + 0.04, 6)], 0.12, IRON, 1.4)
    s.view(0.48, 0.75, 6.4, 10.4)
    s.box(0, 0, 4.8, 0.9, MARBLE, 1.2, 0.84)
    s.drum(0, 1, 1.7, 0.6, MARBLE)
    s.drum(0, 1.6, 1.1, 2.9, MARBLE, 0.96, lid=False)
    for x in (-0.6, -0.1, 0.4):
        s.line([(x, 1.8), (x * 0.9, 4.4)], 0.12, (150, 160, 190))
    s.drum(0, 2.9, 1.2, 0.3, GOLD)
    s.poly([(-2.2, 6.1), (-1.7, 4.9), (-0.8, 4.4), (0.8, 4.4), (1.7, 4.9), (2.2, 6.1)], MARBLE)
    s.flame(0, 6, 2.2, 3.4, (255, 226, 150))
    for x in (-2.2, -1.1, 0, 1.1, 2.2):
        s.poly([(x - 0.4, 5.9), (x + 0.4, 5.9), (x * 1.1, 7.3)], GOLD, 1.14)
    s.poly([(-2.4, 5.8), (2.4, 5.8), (2.3, 6.2), (-2.3, 6.2)], GOLD)
    s.view(0.74, 1, 5.6, 9)
    s.box(0, 0, 4.2, 1, STONE, 1)
    s.sun(-0.1, 0.5, 0.32, GOLD, 0)
    s.box(0, 1, 2.8, 0.5, STONE, 0.8, 1.1)
    s.drum(0, 1.6, 0.9, 1.9, STONE, 0.8, lid=False)
    for side in (-1, 1):
        s.limb([(side * 1.2, 1.5), (side * 0.9, 2.6), (side * 1.4, 3.6)], [0.24, 0.2, 0.2], STONE, 1.1)
    s.poly([(-2, 4.6), (-1.6, 3.8), (-0.7, 3.4), (0.7, 3.4), (1.6, 3.8), (2, 4.6)], STONE, 1.06)
    for x in (-0.9, -0.2, 0.6):
        s.ell(x, 4.7, 0.44, 0.28, (70, 60, 74), 1)
    for x in (-2, -1, 0, 1, 2):
        s.poly([(x - 0.34, 4.5), (x + 0.34, 4.5), (x * 1.1, 5.6)], GOLD, 1)
    s.poly([(-2.1, 4.4), (2.1, 4.4), (2, 4.74), (-2, 4.74)], GOLD, 0.8)


@sheet("altar", "Altar", [STONE, MOSS, (206, 190, 255), (132, 46, 62)])
def _(s):
    light = (214, 200, 255)
    s.view(0, 1, 11, 10.6, player=True)
    s.glow(0, 6.6, 5, light, 0.9)
    for a0, a1 in ((-0.5, 0.96), (1.16, 2.5), (2.72, 3.64)):
        outer = [(math.cos(a0 + (a1 - a0) * i / 12) * 3.1, 6.4 + math.sin(a0 + (a1 - a0) * i / 12) * 3.1) for i in range(13)]
        inner = [(math.cos(a0 + (a1 - a0) * i / 12) * 2.3, 6.4 + math.sin(a0 + (a1 - a0) * i / 12) * 2.3) for i in range(13)]
        s.poly(outer + inner[::-1], STONE, 1.1 if a0 > 1 else 0.86)
    s.sun(0, 6.5, 1.1, light, 8, lit=True)
    s.box(0, 0, 7.8, 0.8, STONE, 1.6, 0.8)
    s.poly([(-3, 0.8), (3, 0.8), (2.6, 2.5), (-2.6, 2.5)], STONE, 0.94)
    s.box(0, 2.5, 7.2, 0.8, STONE, 1.6, 1.1)
    for x in (-1.9, 1.9):
        s.poly([(x - 0.7, 1), (x + 0.7, 1), (x + 0.6, 2.3), (x - 0.6, 2.3)], STONE, 0.66)
    cloth = (136, 48, 66)
    s.poly([(-1.1, 3.62), (1.3, 3.62), (1.1, 3.3), (1.1, 0.9), (0.55, 0.5), (0, 0.9), (-0.55, 0.5), (-1.1, 0.9), (-1.1, 3.3)], cloth, 1.05)
    s.sun(0, 2.1, 0.5, GOLD, 8)
    for x, h in ((-3.2, 1.1), (-2.7, 0.6), (-2.3, 1.5), (2.7, 1.3), (3.2, 0.7)):
        s.drum(x, 3.4, 0.17, h, CREAM)
        s.flame(x, 3.4 + h, 0.2, 0.44, WARM)
    s.poly([(1.2, 3.5), (2.3, 3.5), (2.5, 4.1), (1, 4.1)], GOLD, 0.9)
    for x, y, r in ((-3.6, 0.8, 0.6), (3.5, 0.84, 0.5), (-2.4, 0.84, 0.4), (-2.8, 7.6, 0.5), (-2.2, 8.6, 0.4)):
        s.ell(x, y, r, 0.24, MOSS, 1)


@sheet("deepstall", "Abandoned night market stall", [(70, 72, 138), BRONZE, COLD])
def _(s):
    cloth = (78, 80, 150)
    s.view(0, 1, 11, 9.8, player=True)
    for x in (-3.3, 4.6):
        s.line([(x, 0), (x, 8.4)], 0.26, BRONZE, 0.8)
    for x in (-4, 3.9):
        s.line([(x, 0), (x, 7.1)], 0.3, BRONZE, 1.1)
        s.ell(x, 7.3, 0.28, 0.28, BRONZE, 1.2)
    for i, x in enumerate((-3.2, -1.5, 0.2, 1.9, 3.3)):
        if i == 3:
            continue
        s.poly([(x - 0.84, 7), (x + 0.84, 7), (x + 1.5, 8.5), (x - 0.2, 8.5)], cloth, 1.14 if i % 2 == 0 else 0.86)
        long = (1.2, 0.5, 1.7, 0, 0.8)[i]
        s.poly([(x - 0.84, 7), (x + 0.84, 7), (x + 0.7, 7 - long * 0.5), (x + 0.3, 7 - long * 0.9), (x + 0.05, 7 - long * 0.4), (x - 0.4, 7 - long), (x - 0.8, 7 - long * 0.5)], cloth, 0.96)
    s.box(0, 0, 6.9, 0.7, DEEP, 1.6, 0.7)
    s.box(0, 0.7, 6.3, 2.4, DEEP, 1.4)
    for x in (-2, 0, 2):
        s.poly([(x - 0.8, 1), (x + 0.8, 1), (x + 0.8, 2.7), (x - 0.8, 2.7)], DEEP, 0.68)
    s.box(0, 3.1, 7.2, 0.5, DEEP, 1.8, 1.24)
    s.drum(-2.4, 3.6, 0.5, 0.2, BRONZE)
    s.line([(-2.4, 3.7), (-2.4, 5.2)], 0.14, BRONZE)
    s.line([(-3.4, 5.3), (-1.4, 4.9)], 0.12, BRONZE, 1.2)
    for x, y in ((-3.4, 5.3), (-1.4, 4.9)):
        s.line([(x - 0.4, y - 0.8), (x, y), (x + 0.4, y - 0.8)], 0.05, BRONZE)
        s.poly([(x - 0.46, y - 0.8), (x + 0.46, y - 0.8), (x + 0.24, y - 1.04), (x - 0.24, y - 1.04)], BRONZE, 1.2)
    s.box(0.2, 3.6, 1.5, 0.7, WOOD, 0.6, 0.8)
    s.poly([(-0.5, 4.5), (1, 4.5), (1.2, 5.5), (-0.2, 5.6)], WOOD, 0.66)
    for x in (-0.1, 0.3, 0.6):
        s.ell(x, 4.44, 0.16, 0.16, COLD, 1.1)
    s.ell(2.1, 4.3, 0.56, 0.7, (134, 116, 106))
    s.drum(2.1, 4.8, 0.28, 0.3, (134, 116, 106))
    s.line([(2.3, 4.9), (2.1, 4.4), (2.34, 4.1), (2.2, 3.7)], 0.07, BLACK)
    s.glow(3.2, 4.5, 2, COLD, 0.9)
    s.drum(3.2, 3.6, 0.3, 0.2, BRONZE)
    s.crystal(3.2, 3.8, 0, 0.4, 1.1, COLD)


@sheet("foundry", "Cold foundry", [DEEP, IRON, BRONZE, (255, 150, 70)])
def _(s):
    hot = (255, 150, 72)
    s.view(0, 0.3, 17, 29)
    s.player(-9.6)
    s.box(0, 0, 14, 2, DEEP, 1.6, 0.7)
    s.box(0, 2, 12, 17, DEEP, 1.6, 0.94)
    s.poly([(-6, 19), (6, 19), (3.6, 23), (-3.6, 23)], DEEP, 1.1)
    s.drum(0, 23, 1.9, 4.6, BRONZE)
    s.poly([(-4, 2), (-4, 8), (-2.6, 10.6), (0, 11.6), (2.6, 10.6), (4, 8), (4, 2)], BRONZE)
    s.poly([(-3, 2), (-3, 7.7), (-1.9, 9.7), (0, 10.4), (1.9, 9.7), (3, 7.7), (3, 2)], BLACK)
    for x in (-2, -1, 0, 1, 2):
        s.line([(x, 2), (x, 5)], 0.24, IRON, 1.3)
    s.line([(-3, 5), (3, 5)], 0.3, IRON, 1.3)
    s.sun(0, 15, 1.7, BRONZE, 8)
    for x in (-5, 5):
        for y in (4, 8, 12, 16):
            s.ell(x, y, 0.36, 0.36, BRONZE, 1.2)
    s.limb([(6.4, 4), (8, 8), (7.4, 14), (6, 18)], [0.7, 0.7, 0.7, 0.7], BRONZE, 0.9)
    s.view(0.3, 1, 36, 13.6, floor=300)
    s.player(-17)
    s.limb([(-10, 2.4), (-3, 2.6)], [1.7, 2], DEEP)
    s.ell(-11.4, 2.6, 1.9, 1.7, DEEP, 1.1)
    for side in (0, 1):
        s.limb([(2 + side, 2.4 - side * 0.8), (8, 3.6 - side * 1.2), (13, 1.8 - side * 0.6)], [1.7, 1.5, 1.3], DEEP, 1.1 - side * 0.3)
        s.poly([(12.4, 0.2), (14.8, 0.2), (15, 3.6), (13.6, 4)], DEEP, 1.1)
    s.poly([(-9, 0.4), (-8.4, 4.8), (-5, 6.4), (0.4, 5.6), (3, 4), (3, 0.4)], DEEP, 1.02)
    s.poly([(-8.4, 4.8), (-5, 6.4), (0.4, 5.6), (3, 4), (-2, 4)], DEEP, 1.3)
    s.ell(-4, 5.5, 1.6, 0.7, BRONZE, 1)
    s.ell(-4, 5.5, 1.1, 0.44, BLACK, 1, flat=True)
    s.limb([(-7, 4), (-5.6, 1.6), (-1.6, 0.9)], [1.5, 1.3, 1.1], DEEP, 1.14)
    for i in range(4):
        s.line([(-0.8, 1.5 - i * 0.34), (0.6, 1.4 - i * 0.36)], 0.36, DEEP, 1.2)
    s.poly([(-13.2, 3), (-12, 4.1), (-10.4, 3.7), (-10.8, 3.2)], DEEP, 1.3)
    s.glow(-12.3, 2.9, 0.9, COLD, 0.6)
    s.view(0.3, 0.52, 27, 40)
    s.player(-10)
    s.line([(0, 17), (0, 36)], 3.4, WOOD, 0.8)
    for y in (20, 23, 26, 29, 32):
        s.line([(-1.8, y), (1.8, y + 1)], 0.8, BRONZE)
    s.box(0, 5, 22, 12, IRON, 3, 1.25)
    for x in (-8, 8):
        s.poly([(x - 1, 4.6), (x + 1, 4.6), (x + 1, 17.4), (x - 1, 17.4)], BRONZE)
    s.sun(0, 11, 3.2, BRONZE, 12)
    s.poly([(-10, 3.4), (10, 3.4), (11, 5), (-11, 5)], IRON, 0.9)
    s.view(0.52, 1, 62, 30)
    s.player(-27)
    s.poly([(-15, 0), (15, 0), (11, 4), (7, 8), (7.6, 12), (20, 15), (20, 23.6), (-14, 23.6), (-15, 17), (-7, 12), (-7, 8), (-11, 4)], IRON, 1.3)
    s.poly([(-14, 23.6), (-29, 22.8), (-15, 16.4)], IRON, 1.5)
    s.poly([(-14, 23.6), (20, 23.6), (21.4, 24.8), (-12.6, 24.8)], IRON, 1.9)
    crack = [(5, 24), (3.4, 20), (5.6, 17), (3, 13.4), (4.2, 10.4), (2.2, 7)]
    s.glow(4, 16, 11, hot, 0.9)
    s.line(crack, 1, hot, 0.9)
    s.line(crack, 0.4, (255, 226, 150))


@sheet("gold", "Treasure heap", [GOLD, (150, 104, 46), (204, 60, 76), (86, 150, 230)])
def _(s):
    s.view(0, 1, 15, 6.4, player=True)
    rnd = random.Random(6)
    for x, w, h in ((-3.4, 7, 2.2), (3.6, 7, 2), (0, 9, 3.6)):
        dome = [(x + w / 2 * math.cos(math.pi * i / 16), h * math.sin(math.pi * i / 16) ** 0.9) for i in range(17)]
        s.poly(dome, GOLD, 0.84)
        for _i in range(int(w * 9)):
            a = rnd.uniform(0.05, 0.95) * math.pi
            d = rnd.uniform(0.1, 0.97)
            px, py = x + w / 2 * math.cos(a) * d, h * math.sin(a) ** 0.9 * d
            s.ell(px, py, 0.24, 0.12, GOLD, rnd.choice((0.72, 1, 1.2, 1.36)), turn=rnd.uniform(-24, 24), flat=True)
    for x, y, t in ((-5.4, 0.6, 62), (-1.6, 2.9, 70), (5.2, 0.7, 50), (2.4, 2.2, 74)):
        s.ell(x, y, 0.36, 0.34, GOLD, 1.3, flat=True)
        s.ell(x, y, 0.22, 0.2, GOLD, 0.8, flat=True)
    x, y = -2.9, 2
    s.poly([(x - 0.5, y + 1.5), (x + 0.5, y + 1.5), (x + 0.34, y + 0.8), (x + 0.1, y + 0.6), (x + 0.1, y), (x - 0.1, y), (x - 0.1, y + 0.6), (x - 0.34, y + 0.8)], GOLD, 1.24)
    s.ell(x, y + 1.5, 0.5, 0.12, (150, 104, 46), 1, flat=True)
    x, y = 0.2, 3.4
    s.poly([(x - 0.9, y), (x + 0.9, y), (x + 1, y + 1.2), (x + 0.5, y + 0.66), (x, y + 1.4), (x - 0.5, y + 0.66), (x - 1, y + 1.2)], GOLD, 1.2)
    for dx, c in ((-0.5, (204, 60, 76)), (0, (86, 150, 230)), (0.5, (204, 60, 76))):
        s.ell(x + dx, y + 0.34, 0.14, 0.14, c, 1.2)
    s.box(3.4, 1.4, 2, 1, WOOD, 0.8, 0.9)
    s.poly([(2.4, 2.6), (4.4, 2.6), (4.9, 3.7), (2.9, 3.8)], WOOD, 0.7)
    for dx in (-0.6, -0.1, 0.4):
        s.ell(3.5 + dx, 2.56, 0.3, 0.18, GOLD, 1.3)
    s.line([(1.5, 2.6), (2, 4.3)], 0.2, (140, 46, 50))
    s.line([(1.2, 3.1), (2.1, 2.84)], 0.18, GOLD, 1.2)
    s.ell(2.04, 4.44, 0.2, 0.2, GOLD, 1.3)


@sheet("garden", "Hedge and basin", [MARBLE, (62, 136, 128), (240, 216, 150)])
def _(s):
    leaf, bloom = (62, 138, 128), (244, 222, 160)
    s.view(0, 0.6, 13.4, 8.4, player=True)
    s.box(0, 0, 13, 1, MARBLE, 1.6, 0.84)
    s.box(0, 1, 12, 0.9, MARBLE, 1.4, 1)
    rnd = random.Random(5)
    s.poly([(-5.4, 1.9), (-5.3, 3.5), (-4.6, 4.2), (4.6, 4.2), (5.4, 3.5), (5.5, 1.9)], leaf)
    for i in range(44):
        x, y = rnd.uniform(-5.1, 5.1), rnd.uniform(2.1, 4.1)
        s.ell(x, y, 0.42, 0.28, leaf, 0.76 + (y - 2) * 0.24, flat=True)
    for x in (-4.6, 4.6):
        s.ell(x, 5.2, 1.15, 1.1, leaf, 1.1)
    for x, y in ((-3, 4.1), (-1.2, 3.2), (0.8, 4.2), (2.6, 3.1), (3.4, 4), (-4.4, 5.7), (4.9, 5.4), (-2.2, 2.5)):
        for a in range(5):
            s.ell(x + math.cos(a * 1.257) * 0.17, y + math.sin(a * 1.257) * 0.17, 0.15, 0.13, bloom, 1.1, flat=True)
    s.view(0.61, 1, 9, 9)
    s.drum(0, 0, 3.7, 0.5, MARBLE, k=0.84)
    s.drum(0, 0.5, 3.1, 1.3, MARBLE, 3.3)
    s.drum(0, 1.8, 3.6, 0.5, MARBLE)
    s.ell(0, 2.26, 3.1, 0.56, (86, 150, 190), 1, flat=True)
    s.drum(0, 2.2, 0.4, 1.4, MARBLE)
    s.poly([(-1.5, 4.2), (-0.9, 3.5), (0.9, 3.5), (1.5, 4.2)], MARBLE)
    s.drum(0, 4.2, 0.24, 0.9, MARBLE)
    s.poly([(-0.7, 5.5), (-0.4, 5.1), (0.4, 5.1), (0.7, 5.5)], GOLD)
    for side in (-1, 1):
        s.line([(0, 5.9), (side * 0.6, 5.7), (side * 0.9, 4.3)], 0.12, (206, 232, 250))
        s.line([(side * 1.4, 4.2), (side * 2, 3.5), (side * 2.1, 2.4)], 0.14, (206, 232, 250))
    for x in (-2, 1.3):
        s.ell(x, 2.2, 0.6, 0.16, leaf, 1.1, flat=True)
        for a in (-0.3, 0, 0.3):
            s.poly([(x + a - 0.14, 2.26), (x + a * 1.5, 2.8), (x + a + 0.14, 2.26)], bloom, 1.1)


@sheet("library", "Bookshelf and floating book", [WOOD, (140, 46, 62), (72, 76, 146), GOLD, CREAM])
def _(s):
    s.view(0, 0.62, 9.8, 12.6, player=True)
    s.box(0, 0, 9, 0.9, WOOD, 1.4, 0.74)
    s.box(0, 0.9, 8.4, 9.6, WOOD, 1.2, 0.5)
    for x in (-4, 4):
        s.box(x, 0.9, 0.5, 9.6, WOOD, 0, 1.06)
    s.poly([(-4.9, 10.5), (4.9, 10.5), (4.5, 11.3), (-4.5, 11.3)], WOOD, 1.1)
    s.sun(0, 11.3, 0.56, GOLD, 8)
    rnd = random.Random(7)
    colors = [(140, 46, 62), (72, 76, 146), (206, 164, 84), (62, 116, 104), (118, 82, 60)]
    for row in range(4):
        y = 1.1 + row * 2.4
        x = -3.7
        while x < 3.5:
            if (row == 1 and 0.4 < x < 1.5) or (row == 3 and -1.6 < x < -0.6):
                x += 0.4
                continue
            w, h, c = rnd.uniform(0.26, 0.5), rnd.uniform(1.3, 1.9), rnd.choice(colors)
            lean = 0.3 if rnd.random() < 0.12 else 0
            s.poly([(x, y), (x + w, y), (x + w + lean, y + h), (x + lean, y + h)], c, rnd.uniform(0.9, 1.16))
            s.line([(x + lean * 0.7 + 0.03, y + h * 0.7), (x + w + lean * 0.7 - 0.03, y + h * 0.7)], 0.07, GOLD, 1.1)
            x += w + lean + 0.03
        s.poly([(-3.75, y - 0.24), (3.75, y - 0.24), (3.75, y), (-3.75, y)], WOOD, 1.2)
    for dx, dy in ((0.5, 3.66), (0.95, 3.66), (0.72, 4.02)):
        s.ell(dx, dy, 0.2, 0.2, CREAM, 1)
        s.ell(dx, dy, 0.08, 0.08, WOOD, 0.6, flat=True)
    s.view(0.62, 1, 5.4, 6.4, ground=True)
    y = 2.6
    s.glow(0, y + 0.6, 3, (255, 226, 160), 0.6)
    s.poly([(-2, y + 0.34), (0, y - 0.26), (2, y + 0.34), (2, y + 0.16), (0, y - 0.46), (-2, y + 0.16)], (140, 46, 62))
    for side in (-1, 1):
        s.poly([(0, y - 0.16), (side * 0.6, y + 0.44), (side * 1.3, y + 0.56), (side * 1.86, y + 0.4), (side * 1.86, y + 0.26), (side * 1, y + 0.2)], CREAM, 1.06 if side < 0 else 0.9)
        for i in range(3):
            s.line([(side * (0.5 + i * 0.4), y + 0.3), (side * (0.74 + i * 0.36), y + 0.42)], 0.05, (120, 96, 84))
    s.poly([(0.1, y - 0.3), (0.3, y - 0.3), (0.5, y - 1.2), (0.3, y - 1.05), (0.16, y - 1.24)], (190, 50, 60))
    for x, dy, t in ((-1.5, 1.7, 24), (0.7, 2, -18), (1.9, 1.4, 34), (-0.3, 2.9, 8)):
        a = math.radians(t)
        s.poly([(x + u * math.cos(a) - v * math.sin(a), y + dy + u * math.sin(a) + v * math.cos(a)) for u, v in ((-0.4, 0.2), (0, 0.3), (0.4, 0.2), (0.4, -0.2), (0, -0.1), (-0.4, -0.2))], CREAM, 1)


# ---------------------------------------------------------------------------- FIGURES
@sheet("people", "Townsfolk", [(72, 80, 116), (150, 62, 60), (118, 104, 82), CREAM])
def _(s):
    skin = (236, 196, 168)
    s.view(0, 0.34, 4.6, 6.6)
    figure(s, 0, 0, 1.06, skin, (44, 40, 62), (66, 76, 116), CREAM)
    for side in (-1, 1):
        s.poly([(side * 0.5, 4.9), (side * 0.9, 4.7), (side * 0.92, 3.6), (side * 0.72, 3.3), (side * 0.66, 4.2)], (44, 40, 62), 1)
    s.poly([(-0.86, 4.5), (-0.7, 5), (0, 5.14), (0.7, 5), (0.86, 4.5), (0.5, 4.56), (0.16, 4.3), (-0.1, 4.6), (-0.5, 4.36)], (44, 40, 62), 1.2)
    s.limb([(0.2, 5), (0.9, 5.4), (1.3, 4.6)], [0.2, 0.2, 0.04], (44, 40, 62))
    s.line([(1.3, 1.9), (2.3, 0.7)], 0.16, BLACK, 1.3)
    s.line([(1.1, 2.1), (1.4, 1.76)], 0.2, (190, 50, 60))
    s.view(0.33, 0.67, 4.6, 6.6)
    figure(s, 0, 0, 1.02, skin, (168, 92, 62), (150, 66, 62), CREAM, legs=(120, 86, 74))
    s.poly([(-0.62, 0.84), (0.62, 0.84), (0.54, 2), (-0.54, 2)], CREAM, 0.98)
    for side in (-1, 1):
        s.ell(side * 0.8, 3.6, 0.24, 0.5, (168, 92, 62), 1)
        s.ell(side * 0.82, 3.1, 0.2, 0.26, (168, 92, 62), 0.9)
    s.poly([(-0.84, 4.3), (-0.66, 4.8), (0, 4.94), (0.66, 4.8), (0.84, 4.3), (0.4, 4.4), (0, 4.24), (-0.4, 4.4)], (168, 92, 62), 1.2)
    s.poly([(-0.84, 4.5), (-0.5, 4.96), (0.5, 4.96), (0.84, 4.5), (0.6, 4.56), (-0.6, 4.56)], CREAM, 1.05)
    s.view(0.66, 1, 4.6, 6.6)

    def pack():
        s.poly([(-1.4, 2), (1.4, 2), (1.5, 4), (1, 4.5), (-1, 4.5), (-1.5, 4)], WOOD, 0.9)
        s.ell(0, 4.6, 1.5, 0.36, (96, 104, 134))
    figure(s, 0, 0, 1, skin, (206, 196, 190), (112, 100, 80), (196, 170, 120), back=pack)
    s.poly([(-0.8, 4.3), (-0.6, 4.7), (0, 4.86), (0.6, 4.7), (0.8, 4.3), (0.3, 4.46), (-0.3, 4.46)], (206, 196, 190), 1.1)
    s.poly([(-0.62, 3.6), (-0.36, 3.1), (0, 2.9), (0.36, 3.1), (0.62, 3.6), (0.26, 3.5), (-0.26, 3.5)], (206, 196, 190), 1.1)
    for x in (-0.6, 0.6):
        s.line([(x, 3.1), (x * 1.1, 1.9)], 0.18, WOOD, 1.1)


def suit(s, main, trim, dark, chest):
    for side in (-1, 1):
        k = 1.06 if side < 0 else 0.8
        s.poly([(side * 0.06, 0), (side * 1, 0), (side * 0.96, 2), (side * 0.04, 2)], dark, k)
        s.poly([(side * 0.04, 0), (side * 1.1, 0), (side * 1.02, 1.1), (side * 0.1, 1.1)], main, k)
        s.poly([(side * 0.2, 1), (side * 1.06, 1), (side * 0.9, 1.44), (side * 0.56, 1.56), (side * 0.3, 1.44)], trim, k)
        s.poly([(side * 1.06, 2), (side * 1.94, 2), (side * 1.94, 4), (side * 1.06, 4)], dark, k)
        s.poly([(side * 1, 2), (side * 2, 2), (side * 2.06, 2.9), (side * 1, 2.9)], main, k)
        s.poly([(side * 1, 2.8), (side * 2.08, 2.8), (side * 2.08, 3), (side * 1, 3)], trim, k)
        s.ell(side * 1.5, 1.94, 0.34, 0.28, (236, 196, 168), k)
    s.poly([(-1, 2), (1, 2), (1, 4), (-1, 4)], dark, 1)
    chest()
    for side in (-1, 1):
        k = 1.1 if side < 0 else 0.8
        for j, (w, y) in enumerate(((1.24, 3.5), (1.12, 3.76), (0.94, 4.02))):
            s.poly([(side * 0.86, y), (side * (0.9 + w), y - 0.16), (side * (0.86 + w * 0.9), y + 0.26), (side * 0.92, y + 0.4)], main, k * (0.9 + j * 0.1))
            s.line([(side * 0.9, y), (side * (0.9 + w), y - 0.16)], 0.06, trim, k)
    s.ell(0, 4.7, 0.62, 0.62, (236, 196, 168))


@sheet("armour", "Player armour", [(78, 84, 150), (150, 156, 176), (44, 32, 58), GOLD, MAGENTA])
def _(s):
    s.view(0, 0.34, 4.8, 6.4)
    blue, trim, dark = (86, 94, 164), (214, 220, 250), (48, 46, 84)

    def chest():
        s.poly([(-1.2, 0.5), (1.2, 0.5), (1, 2.3), (-1, 2.3)], blue, 0.9)
        for x in (-0.6, 0, 0.6):
            s.line([(x * 1.2, 0.56), (x, 2.2)], 0.06, blue, 0.6)
        s.poly([(-1.06, 2.2), (1.06, 2.2), (1.04, 4.06), (-1.04, 4.06)], blue, 1.05)
        s.poly([(-0.6, 4.1), (-0.24, 4.1), (0.4, 2.7), (0.1, 2.6)], trim)
        s.poly([(0.6, 4.1), (0.24, 4.1), (0.06, 3.6), (0.24, 3.3)], trim, 0.86)
        s.poly([(-1.06, 2.1), (1.06, 2.1), (1.06, 2.44), (-1.06, 2.44)], trim, 0.76)
    suit(s, blue, trim, dark, chest)
    s.poly([(-0.96, 4), (-1, 5), (-0.4, 5.6), (0.4, 5.6), (1, 5), (0.96, 4), (0.6, 4.1), (0.66, 4.9), (0, 5.2), (-0.66, 4.9), (-0.6, 4.1)], blue, 1.1)
    s.view(0.33, 0.67, 4.8, 6.4)
    steel, gold, mail = (150, 156, 178), (196, 160, 96), (70, 70, 86)

    def plate():
        s.poly([(-1, 1.3), (1, 1.3), (1.02, 2.2), (-1.02, 2.2)], steel, 0.8)
        for x in (-0.5, 0.5):
            s.poly([(x - 0.46, 1.2), (x + 0.46, 1.2), (x + 0.5, 2.1), (x - 0.5, 2.1)], steel, 1.05 if x < 0 else 0.8)
        s.poly([(-0.94, 2.3), (0, 2.14), (0.94, 2.3), (1.12, 3.4), (0.9, 4.1), (-0.9, 4.1), (-1.12, 3.4)], steel, 1.1)
        s.poly([(0, 2.14), (0.94, 2.3), (1.12, 3.4), (0.9, 4.1), (0, 4.1)], steel, 0.84, edge=False)
        s.line([(-1.1, 3.4), (0, 3), (1.1, 3.4)], 0.09, gold)
        s.poly([(-1.06, 2.06), (1.06, 2.06), (1.06, 2.34), (-1.06, 2.34)], gold, 0.86)
        s.poly([(-0.6, 4), (0.6, 4), (0.7, 4.34), (-0.7, 4.34)], gold)
    suit(s, steel, gold, mail, plate)
    s.view(0.66, 1, 4.8, 6.4)
    night, line, under = (58, 44, 76), GOLD, (34, 26, 46)

    def regal():
        s.poly([(-1.1, 0.7), (-0.4, 0.5), (0, 0.8), (0.4, 0.5), (1.1, 0.7), (1, 2.2), (-1, 2.2)], night, 0.9)
        s.line([(-1.08, 0.72), (-0.4, 0.52), (0, 0.82), (0.4, 0.52), (1.08, 0.72)], 0.07, line)
        s.poly([(-0.94, 2.2), (0.94, 2.2), (1.14, 3.4), (0.9, 4.1), (-0.9, 4.1), (-1.14, 3.4)], night, 1.14)
        s.sun(0, 3.2, 0.46, line, 8, lit=True)
        s.poly([(-1.04, 2.06), (1.04, 2.06), (1.04, 2.34), (-1.04, 2.34)], line, 0.9)
    suit(s, night, line, under, regal)
    for side in (-1, 1):
        s.poly([(side * 1.3, 4.1), (side * 2.1, 4), (side * 1.96, 5)], night, 1.2 if side < 0 else 0.9)
    s.poly([(-0.9, 4.1), (-1, 4.8), (-0.64, 4.4), (0.64, 4.4), (1, 4.8), (0.9, 4.1)], night, 1.1)


@sheet("stag", "Cernwyn, the stag", [(228, 232, 240), (160, 184, 214), MINT, GOLD])
def _(s):
    fur, shade = (226, 230, 240), (150, 172, 208)
    s.view(0, 1, 21, 27, player=True)
    s.ox += 8

    def leg(x, y, knee, foot, r, k):
        s.limb([(x, y), (x + knee, y * 0.5), (foot, 1.6)], [r, r * 0.44, r * 0.34], fur, k)
        s.ell(x + knee, y * 0.5, r * 0.56, r * 0.6, fur, k * 1.04)
        s.ell(foot, 1.7, r * 0.5, r * 0.44, fur, k)
        s.poly([(foot - 0.5, 0), (foot + 0.56, 0), (foot + 0.34, 1.3), (foot - 0.34, 1.3)], GOLD, k)
    leg(4.6, 8.6, 0.9, 4.7, 1.3, 0.66)
    leg(-3.6, 8.8, -0.2, -3.5, 1.2, 0.66)
    s.poly([(7.1, 11.4), (8.6, 12.6), (8.2, 10.4), (7, 9.8)], fur, 1.1)
    s.poly([(-5.4, 9.4), (-4.8, 13.4), (-2, 14), (2, 13), (5.6, 13.6), (7.4, 11.8), (7, 9), (5, 8), (2, 9), (-1.6, 7.9), (-4, 7.6)], fur, 1)
    s.poly([(-5.4, 9.4), (-4, 7.6), (-1.6, 7.9), (2, 9), (5, 8), (7, 9), (6.4, 9.9), (2, 10.2), (-2, 9.4)], shade, 0.94, edge=False)
    s.ell(5.4, 10.6, 2.5, 2.9, fur, 1.05, turn=-12)
    leg(6, 9, 1.2, 6.4, 1.5, 1)
    leg(-4.2, 9, -0.1, -4.7, 1.4, 1)
    s.limb([(-3.6, 11.6), (-5.4, 15), (-6.6, 17.6)], [2.4, 1.6, 1.1], fur, 1.04)
    for i, (x, y) in enumerate(((-6.6, 14.6), (-6.2, 12.6), (-5.4, 10.6), (-5, 13.6), (-4.4, 11.8), (-3.6, 9.9), (-4, 14.8), (-3.2, 12.8))):
        s.poly([(x - 0.8, y + 1.2), (x + 0.9, y + 1.3), (x - 0.1, y - 1.9)], fur, 1.14 - i * 0.04)
    s.poly([(-5.6, 19), (-6.4, 19.5), (-8, 18.6), (-10, 16.9), (-10.3, 16.2), (-9.6, 15.9), (-7.6, 16.4), (-6, 16.8), (-5.2, 17.6)], fur, 1.1)
    s.poly([(-7.6, 16.4), (-6, 16.8), (-5.2, 17.6), (-7.4, 17.3), (-9.6, 15.9)], shade, 0.9, edge=False)
    s.ell(-10.1, 16.3, 0.42, 0.36, (40, 36, 52), 1)
    s.ell(-7.1, 18, 0.26, 0.2, (40, 60, 70), 1, flat=True)
    s.glow(-7.1, 18, 0.8, MINT, 0.8)
    s.poly([(-5.8, 18.9), (-4.2, 20.2), (-3.9, 19.5), (-5.2, 18.1)], fur, 0.9)
    for path in (((-6.3, 19.4), (-5.6, 21.6), (-3.4, 23.2), (-1.8, 25.8)), ((-5.6, 21.6), (-7.4, 23.4), (-7.6, 25.6)), ((-3.4, 23.2), (-1, 23), (0.6, 24)), ((-6.9, 19.3), (-8.4, 21.4), (-9.6, 21.9), (-10.8, 24.4)), ((-8.4, 21.4), (-8.6, 23.8))):
        s.line(path, 0.46, shade, 1.1)
        s.line(path, 0.14, MINT, 1.3)
        for x, y in path[1:]:
            s.glow(x, y, 1.2, MINT, 0.9)
            s.ell(x, y, 0.28, 0.28, MINT, 1.5, flat=True)


@sheet("guardian", "Ancient guardian", [SLATE, MOSS, COLD])
def _(s):
    rock = (122, 124, 138)
    s.view(0, 1, 11, 10.2, player=True)

    def stone(points, k=1.0):
        cx, cy = sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points)
        s.poly(points, rock, k)
        inner = [(cx + (x - cx) * 0.7 - 0.07, cy + (y - cy) * 0.7 + 0.07) for x, y in points]
        s.poly(inner, rock, k * 1.16, edge=False)
    for side in (-1, 1):
        k = 1 if side < 0 else 0.76
        stone([(side * 0.5, 0), (side * 2.4, 0), (side * 2.5, 1), (side * 1.9, 1.6), (side * 0.7, 1.5)], k)
        stone([(side * 0.5, 1.5), (side * 2, 1.5), (side * 2.1, 2.9), (side * 1.2, 3.3), (side * 0.4, 2.8)], k * 1.05)
    stone([(-1.7, 2.9), (1.7, 2.9), (2, 3.8), (1.2, 4.4), (-1.2, 4.4), (-2, 3.8)], 0.86)
    stone([(-2.3, 4.3), (2.3, 4.3), (3, 6), (2.4, 7.4), (0.8, 7.9), (-0.8, 7.9), (-2.4, 7.4), (-3, 6)])
    s.glow(0, 6, 2.6, COLD, 0.9)
    s.sun(0, 6, 0.72, COLD, 6)
    for path in ([(0.8, 6.3), (1.5, 6.9), (2.1, 6.6)], [(-0.7, 5.5), (-1.3, 4.9), (-1.9, 5.1)]):
        s.line(path, 0.1, COLD, 1.1)
    for side in (-1, 1):
        k = 1.04 if side < 0 else 0.74
        stone([(side * 2.7, 5), (side * 4, 4.8), (side * 4.3, 6.2), (side * 3, 6.6)], k * 0.94)
        stone([(side * 2.7, 2.6), (side * 4.5, 2.5), (side * 4.7, 4.6), (side * 3.9, 5.2), (side * 2.9, 4.8)], k * 1.05)
        for f in range(3):
            stone([(side * (2.7 + f * 0.62), 1.4), (side * (3.24 + f * 0.62), 1.4), (side * (3.3 + f * 0.62), 2.6), (side * (2.7 + f * 0.62), 2.6)], k)
        stone([(side * 2.1, 6.2), (side * 4.5, 5.9), (side * 4.9, 7.1), (side * 4, 8.3), (side * 2.6, 8.4), (side * 1.9, 7.4)], k * 1.1)
        s.poly([(side * 2, 7.6), (side * 2.6, 8.5), (side * 4, 8.4), (side * 4.8, 7.3), (side * 4.5, 6.6), (side * 4.2, 7.3), (side * 3.9, 6.1), (side * 3.5, 7.4), (side * 3, 6.5), (side * 2.7, 7.6)], MOSS, 1.1 if side < 0 else 0.84)
        for a in (-0.5, 0, 0.5):
            s.limb([(side * 3.3, 8.3), (side * 3.3 + a * 0.9, 9)], [0.1, 0.02], MOSS, 1.3)
    stone([(-1, 7.7), (1, 7.7), (1.2, 8.7), (0.7, 9.4), (-0.7, 9.4), (-1.2, 8.7)], 1.05)
    s.poly([(-1.2, 8.8), (1.2, 8.8), (1, 9.2), (-1, 9.2)], rock, 0.7)
    for side in (-1, 1):
        s.glow(side * 0.46, 8.56, 0.5, COLD, 0.9)
        s.poly([(side * 0.24, 8.5), (side * 0.72, 8.62), (side * 0.7, 8.74), (side * 0.26, 8.66)], COLD, 1.3)


@sheet("wolf", "Corrupted wolf", [(74, 62, 92), (46, 36, 60), MAGENTA])
def _(s):
    fur, dark = (88, 76, 108), (54, 44, 70)
    s.view(0, 1, 11, 7, player=True)

    def leg(points, r, k):
        s.limb(points, r, fur, k)
        x, y = points[-1]
        s.poly([(x - 0.56, 0), (x + 0.3, 0), (x + 0.26, 0.42), (x - 0.3, 0.46)], dark, k)
        for c in (-0.5, -0.24, 0.02):
            s.poly([(x + c - 0.08, 0.16), (x + c + 0.08, 0.16), (x + c - 0.12, -0.06)], (230, 220, 240), 0.9)
    leg([(-1.7, 3.2), (-1.5, 1.7), (-1.9, 0.3)], [0.5, 0.3, 0.2], 0.6)
    leg([(2.6, 3.1), (2.2, 2), (3, 1.2), (2.7, 0.3)], [0.6, 0.36, 0.2, 0.17], 0.6)
    s.limb([(3.1, 3.4), (4.4, 3.3), (5.4, 2.4)], [0.34, 0.46, 0.04], dark)
    for x, y in ((4, 3.7), (4.6, 3.4), (5, 2.9)):
        s.poly([(x - 0.2, y - 0.2), (x + 0.6, y + 0.3), (x + 0.16, y - 0.4)], dark, 1.2)
    s.poly([(-2.7, 2.4), (-2.9, 3.6), (-2, 4.5), (0.4, 4.1), (2.6, 4.1), (3.5, 3.5), (3.3, 2.6), (1.8, 2.8), (0.4, 2.2), (-1.4, 1.8)], fur)
    s.poly([(-2.7, 2.4), (-1.4, 1.8), (0.4, 2.2), (1.8, 2.8), (3.3, 2.6), (2, 3.1), (0, 2.8), (-1.8, 2.5)], dark, 1, edge=False)
    leg([(-2.1, 3.2), (-2, 1.7), (-2.5, 0.3)], [0.62, 0.34, 0.22], 1)
    leg([(2.9, 3.2), (2.5, 2), (3.4, 1.2), (3.1, 0.3)], [0.74, 0.42, 0.22, 0.18], 1)
    s.limb([(-2, 3.8), (-3.1, 4.3), (-3.7, 4.5)], [0.95, 0.7, 0.56], fur, 1.04)
    for i, (x, y, t, h) in enumerate(((-2.9, 4.9, -14, 1), (-2.4, 4.8, 6, 1.1), (-1.8, 4.5, 20, 1.1), (-1.1, 4.3, 32, 1), (-0.3, 4.1, 40, 0.8), (0.6, 4, 46, 0.6), (-2.7, 3.9, 24, 0.9), (-2.1, 3.6, 36, 0.9))):
        a = math.radians(t)
        s.poly([(x - 0.3, y - 0.3), (x + math.sin(a) * h, y + math.cos(a) * h), (x + 0.34, y - 0.3)], dark, 1.3 - i * 0.05)
    s.poly([(-3.3, 5.1), (-3.9, 5.2), (-4.7, 4.7), (-5.9, 4.3), (-6, 3.95), (-4.9, 3.8), (-3.9, 3.7), (-3.2, 4)], fur, 1.16)
    s.poly([(-5.7, 3.85), (-4.9, 3.8), (-3.9, 3.7), (-3.4, 3.7), (-4, 3.2), (-5.3, 3.2)], dark, 0.9)
    for x in (-5.6, -5.2, -4.8, -4.5):
        s.poly([(x - 0.1, 3.9), (x + 0.1, 3.9), (x, 3.58)], (240, 232, 246))
        s.poly([(x + 0.06, 3.2), (x + 0.24, 3.2), (x + 0.15, 3.5)], (240, 232, 246), 0.86)
    s.ell(-5.96, 4.16, 0.14, 0.13, BLACK)
    for dx, k in ((0, 0.8), (-0.4, 1.1)):
        s.poly([(-3.3 + dx, 5), (-3.1 + dx, 6), (-2.7 + dx, 4.9)], fur, k)
    s.glow(-4.3, 4.62, 0.7, MAGENTA, 0.9)
    s.poly([(-4.6, 4.56), (-4, 4.72), (-4.1, 4.5)], MAGENTA, 1.4)
    for path in (((-1.6, 3.9), (-1, 3.4), (-1.1, 2.9), (-0.5, 2.5)), ((1.2, 3.7), (1.7, 3.3), (1.5, 2.9)), ((-2.5, 2.9), (-2.2, 2.4))):
        s.line(path, 0.2, MAGENTA, 0.9, 0.3)
        s.line(path, 0.08, MAGENTA, 1.4)


# ---------------------------------------------------------------------------- THINGS
@sheet("echo", "Echo fragment", [(255, 226, 160), BLACK])
def _(s):
    light = (255, 226, 158)
    s.view(0, 1, 5, 4.6, player=True)
    s.ox += 20
    y = 1.9
    s.glow(0, y, 2.6, light, 1)
    s.sun(0, y, 0.66, light, 8)
    for x, dy, t, h in ((-1.5, 0.2, 12, 0.9), (1.5, -0.1, -14, 0.9), (-0.7, 1.2, 50, 0.7), (0.8, -1.05, 46, 0.7)):
        a = math.radians(t)
        s.poly([(x + u * math.cos(a) - v * math.sin(a), y + dy + u * math.sin(a) + v * math.cos(a)) for u, v in ((0, h / 2), (0.13, 0), (0, -h / 2), (-0.13, 0))], light, 1.2)
        s.glow(x, y + dy, 0.6, light, 0.5)


def chest(s, x, body, metal, glow=None):
    w = 4.2
    for side in (-1, 1):
        s.box(x + side * (w / 2 - 0.34), 0, 0.6, 0.36, metal, 0.3, 0.9)
    s.box(x, 0.3, w, 1.6, body, 1.6)
    top = [(x - w / 2, 2), (x - w / 2, 2.7), (x - w / 2 + 0.16, 3.1), (x - w / 2 + 0.5, 3.4), (x + w / 2 + 0.3, 3.4), (x + w / 2 - 0.04, 3.1), (x + w / 2, 2.7), (x + w / 2, 2)]
    s.poly(top, body, 1.1)
    s.poly([(x + w / 2, 2), (x + w / 2, 2.7), (x + w / 2 + 0.3, 3.4), (x + w / 2 + 0.8, 3.1), (x + w / 2 + 0.8, 2.5)], body, 0.66)
    for i in range(1, 4):
        s.line([(x - w / 2 + 0.1, 2 + i * 0.3), (x + w / 2 - 0.1, 2 + i * 0.3)], 0.05, body, 0.6)
    for dx in (-w / 2 + 0.26, w / 2 - 0.26):
        s.poly([(x + dx - 0.24, 0.3), (x + dx + 0.24, 0.3), (x + dx + 0.24, 1.9), (x + dx - 0.24, 1.9)], metal, 1)
        s.poly([(x + dx - 0.24, 2), (x + dx + 0.24, 2), (x + dx + 0.24, 2.8), (x + dx + 0.5, 3.42), (x + dx + 0.1, 3.42), (x + dx - 0.24, 2.9)], metal, 1.14)
        for y in (0.6, 1.1, 1.6, 2.3):
            s.ell(x + dx, y, 0.08, 0.08, metal, 1.6)
    s.poly([(x - w / 2, 1.84), (x + w / 2, 1.84), (x + w / 2, 2.06), (x - w / 2, 2.06)], metal, 0.9)
    if glow:
        s.glow(x, 1.9, 1.9, glow, 0.7)
        s.sun(x, 1.9, 0.5, glow, 8)
        for y in (0.9, 2.6):
            s.line([(x - 1.5, y), (x - 0.8, y)], 0.06, glow, 1.2)
            s.line([(x + 0.8, y), (x + 1.5, y)], 0.06, glow, 1.2)
    else:
        s.poly([(x - 0.4, 2.3), (x + 0.4, 2.3), (x + 0.34, 1.4), (x, 1.16), (x - 0.34, 1.4)], metal, 1.3)
        s.ell(x, 1.86, 0.1, 0.1, BLACK, 1, flat=True)
        s.line([(x, 1.86), (x, 1.56)], 0.09, BLACK)


@sheet("chest", "Treasure chests", [(58, 48, 70), MAGENTA, WOOD, (132, 84, 62)])
def _(s):
    s.view(0, 1, 11.4, 5.9, player=True)
    chest(s, -3.1, (70, 58, 86), (176, 150, 96), MAGENTA)
    chest(s, 2.9, WOOD, (128, 84, 64))


@sheet("branch", "Gnarled branch", [WOOD, (206, 190, 255)])
def _(s):
    s.view(0, 1, 4, 8.3, player=True)
    wood = (126, 92, 64)
    s.limb([(0.2, 0), (-0.2, 1.2), (0.3, 2.3), (-0.1, 3.5), (0.28, 4.7), (-0.06, 5.7), (-0.5, 6.5), (-0.1, 7.5), (0.6, 7.6), (0.9, 7), (0.62, 6.5)], [0.1, 0.17, 0.18, 0.19, 0.19, 0.18, 0.15, 0.13, 0.1, 0.08, 0.02], wood)
    s.limb([(0.2, 4.4), (0.8, 4.9), (1, 5.3)], [0.13, 0.08, 0.02], wood, 1.1)
    s.limb([(-0.1, 2.9), (-0.5, 3.1)], [0.12, 0.05], wood)
    for x, y in ((0.25, 2.3), (-0.05, 3.6), (0.22, 4.7)):
        s.ell(x, y, 0.25, 0.2, wood, 1.14)
        s.ell(x, y, 0.08, 0.07, wood, 0.5, flat=True)
    s.glow(0.24, 6.84, 1.2, (206, 190, 255), 1)
    s.ell(0.24, 6.84, 0.3, 0.3, (226, 214, 255), 1.3)


@sheet("waystone", "Waystone", [(66, 58, 86), (160, 196, 255), LIME])
def _(s):
    dark, moon = (82, 74, 108), (168, 202, 255)
    s.view(0, 1, 13, 16.4, player=True)
    s.drum(0, 0, 4.4, 0.6, LIME, k=0.84)
    s.drum(0, 0.6, 3.3, 0.6, LIME)
    for x in (-5, -3.4, 3.4, 5):
        s.poly([(x - 0.5, 0), (x - 0.42, 2), (x, 2.6), (x + 0.42, 1.9), (x + 0.5, 0)], LIME, 1 if x < 0 else 0.76)
        s.line([(x - 0.12, 1.6), (x + 0.12, 1.1)], 0.1, moon, 1.1)
    s.glow(0, 8, 6.6, moon, 0.8)
    s.poly([(-0.16, 1.2), (0.16, 1.2), (0.2, 12), (0, 13.6), (-0.2, 12)], moon, 1.5)
    s.poly([(-1.5, 1.2), (-0.26, 1.2), (-0.3, 10), (-0.2, 14.4), (-1, 11), (-1.4, 6)], dark, 1.14)
    s.poly([(0.26, 1.2), (1.5, 1.2), (1.4, 5.4), (0.94, 10), (0.24, 12.8), (0.3, 8)], dark, 0.76)
    cx, cy = s.at((0, 10))
    s.out.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{3.1 * s.scale:.1f}" ry="{3.1 * s.scale:.1f}" fill="none" stroke="#dce8ff" stroke-width="{0.26 * s.scale:.1f}"/>')
    for i in range(12):
        a = i * math.pi / 6
        s.poly([(math.cos(a - 0.05) * 3.2, 10 + math.sin(a - 0.05) * 3.2), (math.cos(a) * (3.9 if i % 3 == 0 else 3.6), 10 + math.sin(a) * (3.9 if i % 3 == 0 else 3.6)), (math.cos(a + 0.05) * 3.2, 10 + math.sin(a + 0.05) * 3.2)], moon, 1.3, edge=False)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    out, only = sys.argv[1], set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None
    os.makedirs(out, exist_ok=True)
    done = 0
    for name, run in SHEETS.items():
        if only is None or name in only:
            with open(os.path.join(out, name + ".svg"), "w") as file:
                file.write(run())
            done += 1
    print(done, "reference sheets")
