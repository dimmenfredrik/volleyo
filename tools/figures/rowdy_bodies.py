"""Rowdies: torsos, limbs, hands, feet and back parts."""
import math
from rowdy_kit import *

MINT = "#3fe0b0"
KIT = {
    "home": dict(shirt="#ffcb1f", hoop="#2a2f7d", trim="#2a2f7d", shorts="#333a96", sock="#ffcb1f", sock2="#2a2f7d", shade="#a8390a"),
    "away": dict(shirt="#f5333f", hoop="#ffffff", trim="#ffffff", shorts="#f6f3ff", sock="#ffffff", sock2="#f5333f", shade="#56085e"),
}
TEAM = dict(gull="home", troll="home", inky="home", king="home", bucket="home",
            skull="away", hound="away", moth="away", chilli="away", yeti="away")
INK = dict(gull="#1b1a40", troll="#2c1c30", inky="#4a0a2e", king="#0c3030", bucket="#1b1f3d",
           skull="#241a3c", hound="#371427", moth="#2b1152", chilli="#430a22", yeti="#1d2350")
SKIN = dict(gull="#f7f8ff", troll="#a99bd0", inky="#ff5f52", king="#45d04c", bucket="#b3c8ea",
            skull="#fff3d2", hound="#c27a3c", moth="#a468e8", chilli="#ee2a12", yeti="#f2f6ff")
MOSS = "#7cc22e"
ROOF = 19.3      # joints sit 24 from the canvas edge, so wide limbs get a flatter top

RIG = {
    "gull": dict(scale=1.0, neck=[126, 34], shoulder_near=[78, 78], shoulder_far=[164, 78], hip_near=[100, 178], hip_far=[140, 178],
                 elbow=[60, 84], knee=[60, 74], sole=112, back_flap=.35),
    "troll": dict(scale=1.08, neck=[136, 48], shoulder_near=[44, 84], shoulder_far=[194, 84], hip_near=[84, 178], hip_far=[152, 178],
                  elbow=[60, 84], knee=[60, 68], sole=104, back_flap=.3),
    "inky": dict(scale=.98, neck=[120, 44], shoulder_near=[80, 82], shoulder_far=[160, 82], hip_near=[100, 176], hip_far=[142, 176],
                 elbow=[60, 86], knee=[60, 76], sole=110, back_flap=.5),
    "king": dict(scale=.98, neck=[124, 42], shoulder_near=[66, 84], shoulder_far=[178, 84], hip_near=[92, 180], hip_far=[146, 180],
                 elbow=[60, 84], knee=[60, 80], sole=116, back_flap=.4),
    "bucket": dict(scale=1.0, neck=[120, 34], shoulder_near=[66, 76], shoulder_far=[174, 76], hip_near=[92, 178], hip_far=[148, 178],
                   elbow=[60, 80], knee=[60, 62], sole=104),
    "skull": dict(scale=1.02, neck=[122, 38], shoulder_near=[84, 72], shoulder_far=[158, 72], hip_near=[102, 178], hip_far=[138, 178],
                  elbow=[60, 92], knee=[60, 86], sole=122),
    "hound": dict(scale=1.03, neck=[124, 34], shoulder_near=[82, 72], shoulder_far=[160, 72], hip_near=[100, 178], hip_far=[140, 178],
                  elbow=[60, 90], knee=[60, 84], sole=120, back_flap=.4),
    "moth": dict(scale=.92, neck=[122, 50], shoulder_near=[86, 88], shoulder_far=[156, 88], hip_near=[104, 178], hip_far=[138, 178],
                 elbow=[60, 80], knee=[60, 80], sole=112, back_flap=1.0),
    "chilli": dict(scale=.95, neck=[120, 58], shoulder_near=[72, 96], shoulder_far=[168, 96], hip_near=[96, 178], hip_far=[144, 178],
                   elbow=[60, 78], knee=[60, 60], sole=100),
    "yeti": dict(scale=1.06, neck=[124, 46], shoulder_near=[46, 84], shoulder_far=[196, 84], hip_near=[84, 180], hip_far=[154, 180],
                 elbow=[60, 78], knee=[60, 64], sole=102),
}


def art(who, w, h, line=8.5):
    return Art(w, h, INK[who], line)


# ---------------------------------------------------------------- shared pieces
def stripes(a, who, cx=120, half=90, sag=12, top=70, size=24, keeper=False):
    """Hoops at home, a sash away, a mint band for keepers."""
    k = KIT[TEAM[who]]

    def paint(poly):
        c = bow(cx, half, sag)
        if keeper:
            a.fill(band(poly, top + 10, top + 38, c), MINT)
            a.fill(band(poly, top + 6, top + 11, c), k["trim"])
            a.fill(band(poly, top + 37, top + 42, c), k["trim"])
        elif TEAM[who] == "home":
            a.fill(band(poly, top + 22, top + 22 + size * 1.15, c), k["hoop"])
            a.fill(band(poly, top + 13, top + 17.5, c), "#ff8a12")
            a.fill(band(poly, top + 26.5 + size * 1.15, top + 31 + size * 1.15, c), "#ff8a12")
        else:
            a.fill(band(poly, top - 64, top - 64 + size * 1.45, lambda x: -.010 * (x - cx) ** 2, .72), "#ffffff")
    return paint


def torso(who, shirt, pelvis, neck=(120, 46, 30, 12), keeper=False, top=72, size=22, sag=12, before=None, after=None, shade=24, crotch=(112, 128)):
    a = art(who, 240, 220)
    k = KIT[TEAM[who]]
    if pelvis:
        p = spline(pelvis)
        a.grad(p, lite(k["shorts"], .1), mix(k["shorts"], deep(k["shorts"]), .2))
        a.edge(p, DARK, 0, 14, "#3b0b63" if TEAM[who] == "home" else "#5a4fb0", .3)
        low = max(q[1] for q in p)
        sides = [q for q in p if q[1] < low - 22]
        for half in ([q for q in sides if q[0] < 120], [q for q in sides if q[0] >= 120]):
            half.sort(key=lambda q: q[1])
            if len(half) > 1:
                a.line(half)
        c = (crotch[0] + crotch[1]) / 2
        a.curve([(c - 1, low - 22), (c + 1, low - 8), (c + 2, low - 1)], 6)
        a.curve([(crotch[0] - 8, low - 1), (c, low), (crotch[1] + 8, low - 1)], 6)
    if before:
        before(a)
    s = spline(shirt)

    def paint(poly):
        stripes(a, who, top=top, size=size, sag=sag, keeper=keeper)(poly)
        lowest = max(q[1] for q in poly)
        a.fill(band(poly, lowest - 15, None, bow(120, 80, sag * .4)), k["trim"])
    a.solid(s, k["shirt"], shade, 6, 4, paint=paint, sh=k["shade"], a=.34)
    if neck:
        x, y, rx, ry = neck
        a.solid(oval(x, y, rx, ry), k["trim"], 5, 0, 0, 7)
    if after:
        after(a)
    return a


def arm(who, wide, low, sleeve=62, flare=8, skin=None, spine=None, fuzzy=0, cuff=True, after=None, long=False):
    """Upper arm: the bare end stays open so it melts into the forearm."""
    a = art(who, 120, 130)
    k = KIT[TEAM[who]]
    ex, ey = RIG[who]["elbow"]
    sp = spine or [(60, 24), (59, (24 + ey) / 2), (ex, ey)]
    skin = skin or SKIN[who]
    body, open_line = tube(sp, [wide, (wide + low) / 2, low], roof=ROOF)
    if long:
        skin = k["shirt"]
    a.solid(body, skin, 8, 3.5, outline=open_line, sh=k["shade"] if long else None, limb=True)
    if after:
        after(a, False)
    if sleeve and not long:
        s, _ = tube([(60, 24), (60, sleeve)], [wide + 6, wide + 6 + flare], cap1=False, roof=ROOF)

        def paint(poly):
            if cuff:
                a.fill(band(poly, sleeve - 12, None, bow(60, 30, 4)), k["trim"])
        if fuzzy:
            f = fur(band(body, sleeve - 4, sleeve + 16), fuzzy, 10, .2)
            a.solid(f, skin, 5, 0, 0)
        a.solid(s, k["shirt"], 11, 4, 3, paint=paint, sh=k["shade"], a=.34)
    if after:
        after(a, True)
    return a


def forearm(a, skin, w0, w1, end, long=None, spine=None, sh=None):
    sp = spine or [(60, 24), (60, (24 + end[1]) / 2), end]
    body, _ = tube(sp, [w0, (w0 + w1) / 2 + 1, w1], roof=ROOF)
    a.solid(body, skin, 8, 3.5, sh=sh, limb=True)
    return body


MITT = [(38, 92), (60, 82), (84, 88), (98, 92), (112, 92), (119, 103), (111, 115), (96, 118), (95, 130), (78, 142), (52, 142), (34, 128), (29, 108)]


def mitten(a, color, pts=MITT, lines=((56, 128, 54, 141), (76, 128, 78, 141)), thumb=((92, 102), (90, 110), (95, 118)), dx=0, dy=0, k=1.0):
    p = spline(move(pts, dx, dy, k, (62, 84)))
    a.solid(p, color, 12, 5, 3)
    for x0, y0, x1, y1 in lines:
        q = move([(x0, y0), ((x0 + x1) / 2 - 1, (y0 + y1) / 2), (x1, y1)], dx, dy, k, (62, 84))
        a.curve(q, 5.5)
    if thumb:
        a.curve(move(list(thumb), dx, dy, k, (62, 84)), 5.5)


def glove(a):
    """A keeper's fat mint glove."""
    p = spline([(30, 82), (62, 74), (94, 80), (112, 78), (130, 88), (130, 106), (114, 116), (110, 129), (90, 143), (52, 143), (22, 133), (13, 110), (18, 92)])

    def paint(poly):
        a.fill(oval(58, 112, 25, 18, 5), "#ffffff", .9)
        a.fill(oval(58, 112, 25, 18, 5), "#b9fff0", .5)
    a.solid(p, MINT, 14, 6, 3, paint=paint, sh="#0b3f8a", a=.36)
    for x in (44, 70):
        a.curve([(x, 130), (x - 1, 137), (x, 143)], 6)
    a.curve([(107, 94), (102, 106), (111, 116)], 6)
    c = spline([(34, 64), (62, 60), (90, 64), (95, 76), (90, 86), (62, 90), (33, 86), (28, 76)])
    a.solid(c, "#ffffff", 6, 0, 0, paint=lambda q: a.fill(band(q, 72, 80, bow(62, 34, 3)), "#18a98a"), sh="#0b3f8a")


def thigh(who, wide, low, hem=58, flare=10, skin=None, shorts=True, after=None):
    a = art(who, 120, 130)
    k = KIT[TEAM[who]]
    kx, ky = RIG[who]["knee"]
    body, open_line = tube([(60, 24), (60, (24 + ky) / 2), (kx, ky)], [wide, (wide + low) / 2, low], roof=ROOF)
    a.solid(body, skin or SKIN[who], 8, 0, outline=open_line, limb=True)
    if after:
        after(a)
    if shorts:
        s, _ = tube([(60, 24), (60, hem)], [wide + 6, wide + 6 + flare], cap1=False, roof=ROOF)
        home = TEAM[who] == "home"
        a.solid(s, k["shorts"], 12, 4, 3, paint=lambda q: a.fill(band(q, hem - 9, None, bow(60, 30, 3)), "#ffcb1f" if home else "#f5333f"),
                sh="#2a0a5c" if home else "#5a4fb0", a=.34, white=.4 if home else .9)
    return a


def shin(a, who, skin, w0, w1, bottom, sock=None, colors=None):
    """Leg below the knee, with a hooped sock from y = sock."""
    k = KIT[TEAM[who]]
    c1, c2 = colors or (k["sock"], k["sock2"])
    leg, _ = tube([(60, 24), (60, (24 + bottom) / 2), (60, bottom)], [w0, (w0 + w1) / 2, w1], roof=ROOF)
    a.solid(leg, skin, 8, 3, limb=True)
    if sock:
        s, _ = tube([(60, sock), (60, bottom)], [w1 + 9, w1 + 5], cap0=False)

        def paint(q):
            a.fill(band(q, sock + 11, sock + 21, bow(60, 24, 3)), c2)
            a.fill(band(q, sock + 32, sock + 42, bow(60, 24, 3)), c2)
        a.solid(s, c1, 8, 3, 2.5, paint=paint, sh="#4a1a70", a=.3)


def boot(a, s, color, stripe="#ffffff", sole="#ffffff", k=1.0, lace="#ffffff", toe=0):
    """A fat round football boot with its sole at y = s."""
    P = [(36, -38), (41, -55), (60, -60), (80, -56), (90, -46), (106, -43), (130, -46), (149, -35), (155, -18), (146, -5), (110, -5), (60, -5), (38, -6), (29, -18)]
    p = spline([(60 + (x - 60) * k, s + y * k) for x, y in P])

    def paint(q):
        a.fill(band(q, s - 15 * k, None), sole)
        a.fill(band(q, s - 15 * k, s - 12 * k), a.ink)
        st = spline([(78, -15), (92, -36), (104, -36), (94, -15)])
        a.fill([(60 + (x - 60) * k, min(s + y * k, s - 15 * k)) for x, y in st], stripe)
        st = spline([(58, -15), (70, -38), (80, -38), (74, -15)])
        a.fill([(60 + (x - 60) * k, min(s + y * k, s - 15 * k)) for x, y in st], stripe)
    for x in (46, 70, 112, 134):
        a.fill(oval(60 + (x - 60) * k, s - 2, 8 * k, 5), a.ink)
    a.solid(p, color, 10, 0, 2.5, paint=paint)
    a.shine(60 + 76 * k, s - 33 * k, 11 * k, 5 * k, 18, .75)
    for i in range(2):
        x, y = 84 + i * 13, -53 + i * 5
        a.line([(60 + (x - 60) * k, s + (y + 1) * k), (60 + (x - 53) * k, s + (y + 12) * k)], 5, lace)
    c = spline([(38, -52), (60, -60), (83, -53), (84, -44), (60, -48), (38, -42)])
    a.solid([(60 + (x - 60) * k, s + y * k) for x, y in c], stripe, 3, 0, 0, 6)


def bigfoot(a, s, color, hair=None, nail="#fff0c8", k=1.0, shaggy=False):
    """A slab of a bare foot with three toes at the front."""
    P = [(32, -30), (38, -50), (60, -56), (84, -50), (112, -42), (138, -36), (153, -20), (150, -5), (139, -2), (129, -5), (118, -2), (107, -5), (96, -2), (64, -3), (36, -4), (26, -16)]
    f = lambda q: [(60 + (v[0] - 60) * k, s + v[1] * k) for v in q]
    a.solid(spline(f(P)), color, 11, 5, 3)
    for x, y, rx, ry, r in ((94, -13, 8, 7, 0), (116, -14, 9, 8, 0), (140, -16, 9, 10, 18)):
        a.solid(oval(60 + (x - 60) * k, s + y * k, rx * k, ry * k, r, 30), nail, 2, 0, 0, 4.5)
        a.shine(60 + (x - 58) * k, s + (y - 3) * k, 2.6 * k, 2 * k, 0, .9)
    a.curve(f([(104, -27), (107, -17), (106, -6)]), 5)
    a.curve(f([(127, -31), (130, -19), (129, -6)]), 5)


def suckers(a, spots, color="#ffd0b8"):
    for x, y, r in spots:
        a.fill(oval(x, y, r, r * .86), color)
        a.line(oval(x, y, r, r * .86, 0, 20), 3, None, True)
        a.fill(oval(x, y + .5, r * .38, r * .34), "#d8455a")


PELVIS = [(76, 148), (120, 144), (166, 148), (170, 172), (166, 192), (146, 200), (120, 198), (94, 200), (74, 192), (70, 172)]


def pelvis(cx, half, y0, y1):
    h = half
    return [(cx - h, y0), (cx, y0 - 4), (cx + h, y0), (cx + h + 3, (y0 + y1) / 2), (cx + h - 4, y1 - 6), (cx + h * .55, y1), (cx, y1 - 2), (cx - h * .55, y1), (cx - h + 4, y1 - 6), (cx - h - 3, (y0 + y1) / 2)]


# ---------------------------------------------------------------- the ten
def gull():
    w = SKIN["gull"]
    out = {}
    out["torso"] = torso("gull", [(122, 38), (164, 50), (200, 88), (208, 126), (186, 160), (130, 172), (80, 162), (62, 128), (64, 84), (84, 50)],
                         pelvis(120, 46, 146, 200), (124, 46, 32, 13), top=78, size=20, sag=16)
    out["arm"] = arm("gull", 44, 46, 60)
    # the forearm is the wing tip
    a = art("gull", 140, 150)
    p = spline([(84, 62), (104, 68), (122, 86), (126, 104, 1), (104, 106), (84, 94)])
    a.solid(p, "#c3cdf0", 7, 3, 0)
    p = spline([(41, 11), (60, 5), (80, 12), (88, 34), (91, 66), (102, 96), (101, 122), (88, 144, 1), (78, 124, 1), (68, 130), (56, 145, 1), (50, 122, 1), (40, 124), (26, 134, 1), (24, 100), (27, 62), (32, 30)])

    def tips(q):
        a.fill(band(q, 84, None, lambda x: 7 * math.sin(x / 7)), "#b4c0ea")
        a.fill(band(q, 112, None, lambda x: 5 * math.sin(x / 8 + 1)), "#39406e")
    a.solid(p, w, 12, 5, 2.5, paint=tips, sh="#3a4aa8")
    for x0, x1 in ((54, 50), (76, 78)):
        a.curve([(x0, 92), ((x0 + x1) / 2, 108), (x1, 122)], 5)
    out["hand"] = a
    out["thigh"] = thigh("gull", 40, 18, 56, skin="#ff9a1f")
    a = art("gull", 170, 140)
    s = RIG["gull"]["sole"]
    leg, _ = tube([(60, 24), (60, 60), (58, s - 20)], [17, 15, 17])
    a.solid(leg, "#ff9a1f", 5, 0, 2)
    sock, _ = tube([(60, 44), (59, 74)], [27, 27], cap0=False, cap1=False)
    a.solid(sock, "#ffcb1f", 7, 3, 2, paint=lambda q: a.fill(band(q, 54, 64, bow(60, 20, 3)), "#2a2f7d"))
    web = spline([(44, s - 24), (60, s - 30), (84, s - 30), (124, s - 30), (152, s - 24), (158, s - 11), (146, s - 3), (126, s - 8), (108, s - 2), (90, s - 8), (70, s - 2), (44, s - 4), (28, s - 8), (30, s - 18)])
    a.solid(web, "#ff9a1f", 10, 4, 2)
    a.curve([(82, s - 24), (98, s - 17), (112, s - 12)], 5)
    a.curve([(102, s - 25), (122, s - 19), (138, s - 13)], 5)
    out["foot"] = a
    a = art("gull", 440, 360)
    for ang, c in ((-26, "#8e9acb"), (4, "#d4dcf7"), (34, "#ffffff")):
        f = turn([(190, 236), (150, 216), (104, 214), (78, 232), (104, 250), (150, 252)], ang - 14, (190, 236))
        p = spline(f)
        left = min(q[0] for q in p)
        a.solid(p, c, 9, 4, 2)
    out["back"] = a
    return out


def troll():
    c = SKIN["troll"]
    out = {}

    def belly(a):
        p = spline([(40, 110), (200, 110), (214, 146), (196, 178), (150, 192), (96, 192), (46, 176), (28, 146)])
        a.solid(p, c, 20, 0, 4)
        a.curve([(128, 172), (134, 178), (141, 173)], 6)
        for x, y in ((58, 166), (72, 174), (186, 168)):
            a.curve([(x, y), (x + 2, y + 8)], 4.5, MOSS)

    def moss(a):
        k = fur(oval(120, 54, 82, 22), 12, 18, .5, 8)
        a.solid(k, MOSS, 10, 4, 0, sh="#0f3f3a", a=.4)
    out["torso"] = torso("troll", [(120, 34), (176, 42), (216, 70), (222, 112), (210, 152), (162, 162), (120, 165), (74, 163), (30, 152), (18, 112), (24, 70), (64, 42)],
                         pelvis(118, 68, 152, 204), None, top=80, size=23, sag=14, before=belly, after=moss, shade=30)
    out["arm"] = arm("troll", 62, 52, 58, 6)
    a = art("troll", 140, 150)
    forearm(a, c, 56, 58, (62, 88))
    for x, y in ((40, 56), (46, 68), (39, 76)):
        a.curve([(x, y), (x + 3, y + 10)], 5, MOSS)
    mitten(a, c, [(30, 90), (62, 78), (96, 84), (116, 80), (130, 92), (126, 110), (112, 115), (112, 129), (92, 142), (52, 143), (20, 133), (11, 112), (16, 96)],
           ((42, 126, 40, 144), (64, 128, 64, 144), (86, 126, 88, 143)), ((108, 94), (102, 106), (112, 116)))
    for x in (30, 53, 76):
        a.solid(oval(x, 138, 8, 5.5), "#f2dfb0", 2, 0, 0, 4)
    out["hand"] = a
    out["thigh"] = thigh("troll", 58, 46, 56, 6)
    a = art("troll", 170, 140)
    shin(a, "troll", c, 50, 50, 68)
    a.solid(fur(oval(60, 46, 27, 12), 8, 13, .6, 4), MOSS, 5, 0, 0, 7, sh="#0f3f3a")
    bigfoot(a, RIG["troll"]["sole"], c, k=1.06)
    out["foot"] = a
    a = art("troll", 440, 360)
    t, _ = tube([(210, 250), (150, 280), (90, 262), (66, 214), (84, 176)], [26, 20, 16, 13, 12])
    a.solid(t, c, 7, 3, 2)
    a.solid(fur(spline([(80, 186), (58, 168), (62, 132), (88, 104), (108, 136), (106, 170)]), 10, 18, .1, 2), MOSS, 12, 5, 0, sh="#0f3f3a", a=.4)
    out["back"] = a
    return out


def inky():
    c = SKIN["inky"]
    out = {}
    out["torso"] = torso("inky", [(120, 44), (156, 52), (176, 84), (178, 124), (164, 156), (120, 166), (78, 156), (64, 124), (66, 84), (86, 52)],
                         pelvis(121, 44, 146, 198), None, top=84, size=19, sag=14)

    def cups(a, over):
        if over:
            suckers(a, [(72, 76, 5.5)])
    out["arm"] = arm("inky", 42, 36, 58, after=cups)
    a = art("inky", 140, 150)
    t, _ = tube([(60, 24), (54, 60), (60, 96), (84, 124), (112, 118), (116, 94), (98, 84), (88, 98)], [38, 36, 33, 30, 25, 20, 16, 13], 12)
    a.solid(t, c, 9, 4, 2.5)
    suckers(a, [(64, 46, 6.5), (63, 66, 6.5), (68, 86, 6.5), (80, 103, 6), (97, 108, 5)])
    out["hand"] = a
    out["thigh"] = thigh("inky", 42, 34, 56)
    a = art("inky", 170, 140)
    s = RIG["inky"]["sole"]
    t, _ = tube([(60, 24), (54, 60), (64, s - 18), (104, s - 15), (140, s - 22), (148, s - 48), (126, s - 54), (120, s - 42)], [36, 34, 36, 32, 25, 19, 15, 12], 12)
    a.solid(t, c, 9, 4, 2.5)
    suckers(a, [(82, s - 7, 6), (101, s - 6, 6), (119, s - 8, 5.5)])
    sock, _ = tube([(57, 40), (56, 66)], [47, 46], cap0=False, cap1=False)
    a.solid(sock, "#ffcb1f", 8, 3, 2, paint=lambda q: a.fill(band(q, 48, 58, bow(60, 24, 3)), "#2a2f7d"))
    out["foot"] = a
    a = art("inky", 440, 360)
    for sp, w in (([(214, 220), (150, 250), (104, 300), (60, 300), (46, 262), (72, 244), (84, 262)], [40, 36, 30, 25, 20, 15, 11]),
                  ([(226, 220), (292, 246), (334, 298), (380, 304), (400, 268), (378, 246), (364, 262)], [40, 36, 30, 25, 20, 15, 11]),
                  ([(206, 226), (172, 280), (164, 320), (130, 340), (104, 330)], [36, 33, 27, 20, 13]),
                  ([(236, 226), (272, 284), (276, 322), (306, 342), (334, 332)], [36, 33, 27, 20, 13])):
        t, _ = tube(sp, w, 12)
        a.solid(t, mix(c, "#8a1a58", .3), 10, 4, 2.5)
    suckers(a, [(128, 290, 6), (106, 311, 5.5), (80, 311, 5), (312, 289, 6), (336, 312, 5.5), (362, 315, 5)])
    out["back"] = a
    return out


def king():
    c = SKIN["king"]
    out = {}
    out["torso"] = torso("king", [(120, 42), (170, 50), (210, 86), (222, 130), (200, 168), (124, 180), (50, 168), (26, 130), (34, 86), (72, 50)],
                         pelvis(119, 58, 160, 204), None, top=78, size=22, sag=20, shade=30)
    out["arm"] = arm("king", 38, 26, 56)
    a = art("king", 140, 150)
    forearm(a, c, 26, 24, (62, 92))
    # three long fingers with round pads, inked as one piece
    tips = ((34, 120), (69, 127), (106, 107))
    shapes = [(oval(63, 98, 19, 15), c)]
    for (x1, y1), (x0, y0) in zip(tips, ((54, 102), (66, 104), (74, 98))):
        shapes += [(tube([(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1)], [20, 16, 17])[0], c), (oval(x1, y1, 14, 13), "#b8f26a")]
    a.merge(shapes)
    for x1, y1 in tips:
        a.shine(x1 + 4, y1 - 5, 4.5, 3)
    a.solid(spline([(42, 70), (62, 66), (82, 70), (83, 82), (62, 85), (41, 82)]), "#ffffff", 5, 0, 0, 7, sh="#6a3ad0")
    for x in (52, 70):
        a.fill(oval(x, 77, 3, 4), a.ink)
    out["hand"] = a
    out["thigh"] = thigh("king", 46, 26, 54, 8)
    a = art("king", 170, 140)
    s = RIG["king"]["sole"]
    shin(a, "king", c, 26, 24, s - 22, 46, ("#ffffff", "#8a4df0"))
    p = spline([(34, s - 22), (38, s - 42), (60, s - 47), (84, s - 42), (108, s - 34), (134, s - 36), (148, s - 52), (160, s - 50), (160, s - 28), (146, s - 8), (112, s - 5), (60, s - 5), (34, s - 6)])
    a.solid(p, "#8a4df0", 10, 5, 3, paint=lambda q: a.fill(band(q, s - 14, None), "#ffcb1f"))
    a.solid(oval(155, s - 54, 9, 9), "#ffcb1f", 4, 0, 0, 6)
    a.shine(158, s - 57, 3, 2.4)
    a.solid(spline([(36, s - 44), (60, s - 54), (84, s - 46), (86, s - 35), (60, s - 40), (36, s - 33)]), "#ffcb1f", 4, 0, 0, 6)
    out["foot"] = a
    a = art("king", 440, 360)
    p = spline([(170, 106), (220, 98), (276, 106), (318, 180), (340, 262), (348, 322, 1), (300, 338), (250, 326), (200, 344), (150, 330), (96, 342), (74, 318, 1), (104, 252), (136, 180)])
    a.solid(p, "#8a4df0", 26, 6, 4, sh="#1a0a5c", a=.4)
    for x0, x1 in ((168, 132), (200, 186), (262, 290)):
        a.curve([(x0, 200), ((x0 + x1) / 2, 260), (x1, 306)], 6, mix("#8a4df0", INK["king"], .55))
    hem = band(p, 306, None, bow(212, 140, 10))
    a.solid(hem, "#ffffff", 9, 0, 0, sh="#6a3ad0")
    for x, y in ((100, 324), (136, 320), (176, 329), (214, 329), (256, 322), (296, 326), (330, 316)):
        a.fill(oval(x, y, 4, 6.5, 15), a.ink)
    out["back"] = a
    return out


def bucket():
    m = SKIN["bucket"]
    out = {}
    out["torso"] = torso("bucket", [(120, 40), (168, 44), (188, 60), (190, 110), (184, 156), (166, 166), (120, 169), (74, 166), (56, 156), (50, 110), (52, 60), (72, 44)],
                         pelvis(120, 54, 150, 202), None, keeper=True, top=80, sag=10, shade=26)
    out["arm"] = arm("bucket", 46, 42, 0, long=True)
    a = art("bucket", 140, 150)
    forearm(a, KIT["home"]["shirt"], 44, 40, (62, 78), sh=KIT["home"]["shade"])
    glove(a)
    out["hand"] = a
    out["thigh"] = thigh("bucket", 50, 34, 54, 6)
    a = art("bucket", 170, 140)
    s = RIG["bucket"]["sole"]
    shin(a, "bucket", m, 34, 30, s - 26, 42)
    boot(a, s, "#ff7a1c", "#ffffff", "#2a2f7d", .98)
    out["foot"] = a
    return out


def skull():
    c = SKIN["skull"]
    out = {}

    def spine(a):
        for y in (138, 154):
            a.solid(oval(120, y, 17, 9), c, 5, 0, 0, 7)
    a = torso("skull", [(120, 36), (154, 44), (176, 72), (172, 108), (166, 140), (150, 134), (136, 144), (118, 136), (102, 145), (88, 135), (74, 140), (68, 108), (64, 72), (86, 44)],
              pelvis(120, 36, 158, 200), None, top=70, size=20, before=spine, shade=20)
    out["torso"] = a
    out["arm"] = arm("skull", 20, 17, 54, 24, spine=[(60, 24), (60, 60), tuple(RIG["skull"]["elbow"])])
    a = art("skull", 140, 150)
    t, _ = tube([(60, 24), (60, 54), (61, 86)], [17, 14, 16])
    a.solid(t, c, 5, 2, 0)
    a.solid(spline([(46, 20), (56, 12), (66, 13), (75, 22), (72, 34), (60, 37), (48, 33)]), c, 6, 3, 0)
    c2 = mix(c, "#6a3a7a", .12)
    shapes = [(spline([(38, 88), (62, 78), (86, 88), (88, 104), (64, 114), (39, 106)]), c)]
    for pts in ([(48, 104), (40, 118), (36, 133)], [(66, 106), (67, 119), (67, 132)], [(80, 96), (96, 104), (108, 118)]):
        shapes += [(tube(pts, [15, 13, 14])[0], c2), (oval(*pts[1], 9.5, 7.5), c), (oval(*pts[2], 10, 9), c)]
    a.merge(shapes, 7.5)
    for pts in ([46, 102, 44, 110], [66, 104, 66, 112], [80, 97, 87, 101]):
        a.line([(pts[0], pts[1]), (pts[2], pts[3])], 4.5)
    a.shine(70, 90, 7, 4, 0, .9)
    out["hand"] = a
    out["thigh"] = thigh("skull", 24, 17, 62, 24)
    a = art("skull", 170, 140)
    s = RIG["skull"]["sole"]
    t, _ = tube([(60, 24), (60, 56), (60, s - 30)], [17, 14, 16])
    a.solid(t, c, 5, 2, 0)
    a.solid(spline([(45, 18), (56, 11), (68, 12), (77, 22), (73, 35), (60, 38), (47, 34)]), c, 6, 3, 0)
    sock, _ = tube([(60, 62), (60, s - 40)], [30, 27], cap0=False)
    a.solid(sock, "#ffffff", 7, 0, 0, paint=lambda q: a.fill(band(q, 68, 76, bow(60, 18, 2)), "#f5333f"))
    boot(a, s, "#4a3f78", "#f5333f", "#ffffff", .94)
    out["foot"] = a
    return out


def hound():
    c = SKIN["hound"]
    out = {}
    out["torso"] = torso("hound", [(122, 34), (158, 44), (174, 76), (176, 116), (180, 148), (156, 164), (120, 168), (84, 164), (64, 148), (66, 112), (66, 76), (86, 44)],
                         pelvis(120, 44, 150, 202), (122, 42, 28, 12), top=74, size=22)
    out["arm"] = arm("hound", 36, 30, 58)
    a = art("hound", 140, 150)
    forearm(a, c, 30, 30, (62, 92))
    cream = "#ffe0b0"
    mitten(a, cream, [(36, 94), (60, 84), (86, 90), (100, 94), (112, 98), (115, 110), (104, 118), (94, 120), (94, 132), (78, 143), (50, 143), (33, 130), (28, 110)])
    out["hand"] = a
    out["thigh"] = thigh("hound", 42, 30, 60)
    a = art("hound", 170, 140)
    s = RIG["hound"]["sole"]
    shin(a, "hound", c, 30, 26, s - 28, 50)
    boot(a, s, "#2f7df6", "#ffffff", "#ffffff", 1.0, "#ffe23d")
    out["foot"] = a
    a = art("hound", 440, 360)
    t, _ = tube([(206, 246), (152, 250), (106, 222), (88, 170), (106, 122)], [26, 25, 25, 24, 10])

    def tip(q):
        a.fill(band(q, None, 160, lambda x: 8 * math.sin(x / 5)), cream)
    a.solid(t, c, 9, 4, 3, paint=tip)
    out["back"] = a
    return out


def moth():
    c = SKIN["moth"]
    out = {}

    def tummy(a):
        p = fur(spline([(84, 120), (156, 120), (162, 156), (146, 184), (120, 192), (96, 184), (80, 156)]), 6, 13, .5, 6)
        a.solid(p, "#ffd98a", 14, 0, 0, sh="#6a1a90")

    def ruff(a):
        a.solid(fur(oval(120, 66, 58, 25), 13, 17, .45, 9), "#fff0d8", 11, 4, 0, sh="#8a3ac0")
    out["torso"] = torso("moth", [(120, 52), (152, 58), (170, 88), (168, 122), (158, 148), (120, 156), (82, 148), (72, 122), (72, 88), (90, 58)],
                         pelvis(121, 38, 152, 198), None, top=88, size=18, before=tummy, after=ruff, shade=18)
    out["arm"] = arm("moth", 30, 20, 54, 10)
    a = art("moth", 140, 150)
    forearm(a, c, 20, 18, (62, 96))
    mitten(a, "#ffd98a", [(44, 94), (62, 86), (80, 92), (94, 96), (102, 104), (98, 113), (87, 115), (86, 126), (74, 135), (54, 134), (41, 124), (38, 106)],
           ((56, 122, 55, 133), (72, 122, 73, 133)), ((84, 101), (82, 108), (87, 115)))
    out["hand"] = a
    out["thigh"] = thigh("moth", 34, 20, 52, 12)
    a = art("moth", 170, 140)
    s = RIG["moth"]["sole"]
    shin(a, "moth", c, 21, 18, s - 26, 46)
    boot(a, s, "#ffb01f", "#ffffff", "#ff5fa8", .84, "#ff5fa8")
    out["foot"] = a
    a = art("moth", 440, 360)

    def wing(up, low, eye1, eye2, r):
        for pts, e, rr, base in ((low, eye2, r * .72, "#ff9ac0"), (up, eye1, r, "#b77cf5")):
            p = spline(pts)

            def paint(q, e=e, rr=rr, pts=pts):
                cx = sum(v[0] for v in pts) / len(pts)
                cy = sum(v[1] for v in pts) / len(pts)
                a.fill(move(q, cx * .0, 0), "#7a35c9", .9)
                a.fill([(cx + (v[0] - cx) * .83, cy + (v[1] - cy) * .83) for v in q], base)
                a.fill(oval(e[0], e[1], rr * 1.22, rr * 1.22), "#fff0c0")
                a.fill(oval(e[0], e[1], rr, rr), "#ffc21f")
                a.fill(oval(e[0], e[1], rr * .62, rr * .62), "#f5335f")
                a.fill(oval(e[0] + rr * .2, e[1] - rr * .2, rr * .2, rr * .2), "#ffffff")
            a.solid(p, base, 16, 6, 3, paint=paint)
    wing([(236, 160), (286, 92), (350, 52), (404, 60), (418, 110), (392, 172), (330, 204), (264, 200)],
         [(236, 190), (300, 196), (360, 224), (374, 268), (340, 300), (290, 286), (250, 240)], (356, 124), (324, 250), 33)
    wing([(206, 160), (158, 88), (92, 40), (36, 44), (18, 98), (44, 170), (110, 208), (180, 202)],
         [(206, 190), (140, 198), (76, 226), (56, 276), (92, 314), (150, 298), (194, 246)], (84, 118), (112, 258), 37)
    out["back"] = a
    return out


def chilli():
    c = SKIN["chilli"]
    out = {}
    out["torso"] = torso("chilli", [(120, 62), (166, 66), (186, 90), (178, 126), (162, 158), (120, 168), (78, 158), (62, 126), (54, 90), (74, 66)],
                         pelvis(120, 46, 148, 200), None, top=96, size=22, shade=20)
    out["arm"] = arm("chilli", 44, 42, 52, 6)
    a = art("chilli", 140, 150)
    forearm(a, c, 44, 32, (62, 84))
    a.solid(spline([(42, 70), (62, 67), (83, 70), (84, 84), (62, 87), (41, 84)]), "#ffffff", 5, 0, 0, 7, sh="#6a3ad0")
    # a proper fist
    f = spline([(32, 92), (60, 82), (92, 86), (106, 100), (106, 124), (90, 140), (56, 142), (30, 130), (24, 110)])
    a.solid(f, c, 13, 5, 3)
    for x in (48, 66, 84):
        a.curve([(x, 122), (x - 2, 131), (x, 140)], 5.5)
    t, _ = tube([(98, 100), (84, 112), (60, 114)], [23, 21, 21])
    a.solid(t, c, 6, 3, 0, 7)
    out["hand"] = a
    out["thigh"] = thigh("chilli", 46, 36, 50, 6)
    a = art("chilli", 170, 140)
    s = RIG["chilli"]["sole"]
    shin(a, "chilli", c, 36, 30, s - 26, 40)
    boot(a, s, "#2fae3c", "#ffe23d", "#ffffff", .96)
    out["foot"] = a
    return out


def yeti():
    c = SKIN["yeti"]
    blue = "#5fb8ff"
    out = {}

    def coat(a):
        p = fur(spline([(34, 100), (206, 100), (222, 140), (214, 176), (170, 192), (120, 196), (70, 192), (26, 176), (18, 140)]), 10, 17, .6, 11)
        a.solid(p, c, 22, 0, 0, sh="#4a5fd0")

    def ruff(a):
        a.solid(fur(oval(120, 56, 90, 24), 13, 19, .5, 12), c, 12, 4, 0, sh="#4a5fd0")
    out["torso"] = torso("yeti", [(120, 36), (176, 42), (214, 68), (220, 112), (212, 146), (166, 160), (120, 163), (74, 160), (28, 146), (20, 112), (26, 68), (64, 42)],
                         None, None, keeper=True, top=86, sag=12, before=coat, after=ruff, shade=28)
    a = art("yeti", 120, 130)
    p = fur(tube([(60, 40), (60, 58), (60, 76)], [56, 58, 56])[0], 8, 13, .6, 4, lambda x, y: y < 52)
    a.solid(p, c, 12, 0, 0, sh="#4a5fd0")
    a.fill(oval(60, 78, 24, 24), lite(c, .1))
    s, _ = tube([(60, 24), (60, 52)], [60, 72], cap1=False, roof=ROOF)
    a.solid(s, KIT["away"]["shirt"], 13, 4, 3, paint=lambda q: a.fill(band(q, 39, None, bow(60, 36, 4)), "#ffffff"), sh=KIT["away"]["shade"], a=.34)
    out["arm"] = a
    a = art("yeti", 140, 150)
    p = fur(tube([(60, 24), (60, 50), (62, 72)], [50, 58, 64], roof=ROOF)[0], 8, 13, .5, 14, lambda x, y: y < 34)
    a.solid(p, c, 12, 4, 0, sh="#4a5fd0")
    glove(a)
    out["hand"] = a
    a = art("yeti", 120, 130)
    p = fur(tube([(60, 24), (60, 42), (60, 64)], [60, 62, 54], roof=ROOF)[0], 8, 12, .6, 3, lambda x, y: y < 40)
    a.solid(p, c, 10, 0, 0, sh="#4a5fd0")
    out["thigh"] = a
    a = art("yeti", 170, 140)
    s = RIG["yeti"]["sole"]
    p = fur(tube([(60, 24), (60, 46), (60, 68)], [50, 56, 58], roof=ROOF)[0], 8, 13, .6, 15, lambda x, y: y < 34)
    a.solid(p, c, 11, 3, 0, sh="#4a5fd0")
    bigfoot(a, s, blue, k=1.04, nail="#e8f6ff")
    p = fur(spline([(28, s - 48), (60, s - 58), (90, s - 48), (94, s - 34), (60, s - 30), (28, s - 34)]), 9, 14, .7, 16)
    a.solid(p, c, 8, 0, 0, sh="#4a5fd0")
    out["foot"] = a
    return out


BODIES = dict(gull=gull, troll=troll, inky=inky, king=king, bucket=bucket, skull=skull, hound=hound, moth=moth, chilli=chilli, yeti=yeti)
