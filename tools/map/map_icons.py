"""Season map icons: a few brush strokes in one flat colour, the paper shows between them.

    python tools/map/map_icons.py [id ...]

Writes eleven-godot/map/icons/<id>.png (360 px, shown at about 60) and tick.svg. The bosses on
the map are made from their head drawings by tools/map/boss_strokes.gd. New files need the
mipmaps switched on in their .import, or they shimmer when drawn small.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "relics"))
sys.path.insert(0, os.path.join(HERE, "..", "figures"))
from oddball_lib import ell, smooth, wobble  # noqa: E402
from icons import new, fit  # noqa: E402

OUT = os.path.normpath(os.path.join(HERE, "..", "..", "eleven-godot", "map", "icons"))
CREAM = ("#fff3d6", "#e3cb98", "#ffffff", "#c5aa76")
SIZE, FINE = 360, 4     # the picture, and how much finer it is drawn before it is scaled down
BROWN, RED, GREEN, OCHRE, TEAL, PLUM = "#4b3626", "#8f2a20", "#5c6a26", "#8d6512", "#28696a", "#6a4a86"


class Strokes:
    """A picture in one colour, drawn as strokes and spots on a 360 px sheet."""

    def __init__(self):
        self.im = Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
        self.d = ImageDraw.Draw(self.im)

    def spot(self, poly):
        self.d.polygon([(p[0] * FINE, p[1] * FINE) for p in poly], fill=255)

    def line(self, pts, w, ends=(.55, .55), seed=1, curve=True):
        """A brush stroke: its width breathes a little and tapers towards the ends."""
        if curve:
            path = smooth(pts, False, 1.5)
        else:
            path = []
            for a, b in zip(pts, pts[1:]):
                n = max(2, int(math.dist(a, b) / 1.5))
                path += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)]
        phase = random.Random(seed).random() * 6
        for i, (x, y, *_) in enumerate(path):
            t = i / max(1, len(path) - 1)
            r = w / 2 * min(1, ends[0] + t * 6, ends[1] + (1 - t) * 6) * (1 + .09 * math.sin(phase + t * 9))
            self.d.ellipse([(x - r) * FINE, (y - r) * FINE, (x + r) * FINE, (y + r) * FINE], fill=255)

    def save(self, name, colour, size):
        """Centred, its longest side `size` of the picture."""
        ink = self.im.crop(self.im.getbbox())
        k = SIZE * size / max(ink.size)
        ink = ink.resize((round(ink.width * k), round(ink.height * k)), Image.LANCZOS)
        alpha = Image.new("L", (SIZE, SIZE), 0)
        alpha.paste(ink, ((SIZE - ink.width) // 2, (SIZE - ink.height) // 2))
        out = Image.new("RGBA", (SIZE, SIZE), colour)
        out.putalpha(alpha)
        out.save(os.path.join(OUT, name + ".png"))


def match():
    s = Strokes()
    s.line([(180 + 146 * math.cos(math.radians(t)), 180 + 142 * math.sin(math.radians(t))) for t in range(-70, 281, 14)], 25, (.5, .3))
    s.spot(wobble([(180 + math.cos(math.radians(-90 + 72 * i)) * 52, 182 + math.sin(math.radians(-90 + 72 * i)) * 52) for i in range(5)], 1, 3))
    for i in range(5):      # a seam out from each corner, split in two at the rim
        a = math.radians(-90 + 72 * i)
        fork = (180 + math.cos(a) * 94, 182 + math.sin(a) * 92)
        s.line([(180 + math.cos(a) * 50, 182 + math.sin(a) * 50), fork], 17, (1, .9), i, False)
        for turn in (-24, 24):
            b = a + math.radians(turn)
            s.line([fork, (180 + math.cos(b) * 138, 180 + math.sin(b) * 134)], 17, (.9, .8), i, False)
    s.save("match", BROWN, .78)


def brute(s):
    """A ball with horns and a bad temper."""
    s.line([(86, 150), (64, 200), (84, 268), (140, 312), (180, 318), (222, 312), (276, 268), (296, 200), (274, 150)], 24)
    for d in (-1, 1):
        s.line([(180 + d * 92, 152), (180 + d * 136, 118), (180 + d * 138, 48)], 24, (.8, .2))
        s.line([(180 + d * 138, 48), (180 + d * 92, 88), (180 + d * 44, 116)], 20, (.2, .7))
        s.line([(180 + d * 82, 160), (180 + d * 24, 200)], 25, (.5, .8), curve=False)
        s.spot(ell(180 + d * 50, 212, 14, 14))
    s.line([(136, 120), (180, 112), (224, 120)], 20)
    s.line([(112, 250), (136, 270), (152, 248), (174, 274), (196, 248), (216, 270), (246, 248)], 17, curve=False)


def elite():
    s = Strokes()
    brute(s)
    s.save("elite", RED, .94)


def burning():
    s = Strokes()
    brute(s)
    s.line([(140, 84), (128, 44), (152, 8), (158, -34)], 20, (.6, .2))      # flames between the horns
    s.line([(158, -34), (184, 2), (188, 30)], 20, (.2, .5))
    s.line([(188, 30), (206, 14), (208, -10)], 18, (.5, .2))
    s.line([(208, -10), (238, 36), (222, 84)], 20, (.2, .6))
    for d in (-1, 1):       # and one licking up each side
        s.line([(180 + d * 136, 292), (180 + d * 172, 236), (180 + d * 160, 190), (180 + d * 178, 146)], 20, (.5, .2))
    s.save("burning", "#b8400f", 1.0)


def village():
    s = Strokes()
    s.line([(24, 190), (172, 46), (336, 190)], 27, (.4, .4), curve=False)
    s.line([(74, 172), (80, 322), (282, 322), (288, 172)], 22, curve=False)
    s.line([(156, 318), (158, 254), (182, 238), (208, 254), (210, 318)], 19)
    s.line([(250, 98), (250, 50), (284, 50), (284, 130)], 18, curve=False)
    s.save("village", GREEN, .82)


def tent():
    s = Strokes()
    s.line([(114, 111), (135, 57), (189, 39), (243, 69), (243, 126), (195, 168), (183, 225)], 48, (.7, .75))
    s.spot(ell(183, 288, 30, 30, 0, .8, 4))
    s.save("tent", OCHRE, .76)


def physio():
    s = Strokes()
    a, b = 140, 52
    corners = [(-b, -a), (b, -a), (b, -b), (a, -b), (a, b), (b, b), (b, a), (-b, a), (-b, b), (-a, b), (-a, -b), (-b, -b), (-b, -a)]
    s.line([(180 + x, 180 + y) for x, y in corners], 24, (1, 1), curve=False)
    s.line([(150, 180), (212, 180)], 20)
    s.line([(180, 150), (180, 212)], 20)
    s.save("physio", TEAL, .74)


def chest():
    s = Strokes()
    s.line([(40, 180), (48, 104), (100, 60), (260, 60), (312, 104), (320, 180)], 24)
    s.line([(40, 176), (46, 314), (314, 314), (320, 176)], 24, curve=False)
    s.line([(40, 180), (146, 182)], 20)
    s.line([(214, 182), (320, 180)], 20)
    s.line([(180 + 34 * math.cos(math.radians(t)), 188 + 36 * math.sin(math.radians(t))) for t in range(-90, 280, 20)], 18)
    s.spot(ell(180, 190, 10, 12))
    s.save("chest", PLUM, .82)


# ---------- the tick stamped on a node you have been to ----------
def tick():
    a = new()
    pts = [(70, 190), (130, 250), (160, 290), (220, 170), (300, 70)]
    a.brush(smooth(pts, False, 2), 70, CREAM[0], ends=(.7, .3), amp=.5)
    a.brush(smooth(pts, False, 2), 46, "#8e231e", ends=(.6, .2), amp=.8)
    a.brush(smooth(pts[:3], False, 2), 12, "#c8473a", ends=(.3, .3), amp=.3)
    fit(a)
    a.save(os.path.join(OUT, "tick.svg"))


ICONS = {f.__name__: f for f in (match, elite, burning, village, tent, physio, chest, tick)}

if __name__ == "__main__":
    for name in sys.argv[1:] or ICONS:
        ICONS[name]()
        print("drew", name)
