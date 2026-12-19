"""Rowdies: the heads. Each function draws one character in the state head, blink, yell or hurt."""
import math
from rowdy_kit import *
from rowdy_bodies import INK, SKIN, MOSS


def face(who, line=9.5):
    return Art(360, 360, INK[who], line)


def brow(a, pts, widths, color):
    t, _ = tube(pts, widths, 10)
    a.solid(t, color, 4, 2, 0, a.lw * .7)


def sweat(a, x, y, k=1.0):
    p = spline([(x, y - 17 * k, 1), (x + 9 * k, y + 2 * k), (x, y + 11 * k), (x - 9 * k, y + 2 * k)])
    a.solid(p, "#8fe6ff", 4, 0, 0, a.lw * .6)
    a.shine(x + 3 * k, y + 1 * k, 2.4 * k, 4 * k, 0, .95)


def bump(a, x, y, rx, ry):
    """A pink lump with a highlight, for a sore head."""
    a.solid(oval(x, y, rx, ry), "#ff7d8e", 6, 4, 0, a.lw * .85)


# ---------------------------------------------------------------- gull
def gull(s):
    a = face("gull")
    c, lid = SKIN["gull"], "#b4c0ea"
    dark = "#39406e"
    up = s == "yell"
    droop = s == "hurt"
    for pts in ([(176, 76), (150, 48), (112, 42)], [(190, 74), (174, 40), (142, 22)], [(204, 76), (206, 44), (190, 20)]):
        if up:
            pts = turn(pts, 10, (190, 80))
        if droop:
            pts = turn(pts, -34, (180, 84))
        t, _ = tube(pts, [34, 26, 8])
        a.solid(t, c, 7, 3, 0, sh="#3a4aa8")
    head = spline([(188, 58), (240, 70), (272, 108), (280, 160), (268, 212), (256, 262), (268, 318), (216, 342), (150, 340), (94, 320), (106, 262), (96, 208), (88, 152), (98, 102), (136, 68)])
    a.solid(head, c, 34, 7, 4, sh="#3a4aa8", a=.28)
    for x, y in ((122, 268), (142, 288), (118, 296)):
        a.curve([(x, y), (x + 8, y + 10), (x + 19, y + 9)], 5, "#8e9acb")
    near, far = (162, 130, 52, 58), (240, 126, 42, 50)
    if s == "head":
        a.eye(*far, look=(.28, .16), pr=.42, lid=.36, lidcolor=lid, tilt=-.08, low=.12)
        a.eye(*near, look=(.36, .14), pr=.42, lid=.45, lidcolor=lid, tilt=.14, low=.14)
        brow(a, [(106, 80), (146, 74), (196, 88)], [12, 20, 9], dark)
        brow(a, [(214, 66), (244, 48), (282, 66)], [9, 18, 8], dark)
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
        brow(a, [(106, 84), (146, 80), (196, 92)], [12, 20, 9], dark)
        brow(a, [(214, 72), (244, 60), (282, 74)], [9, 18, 8], dark)
    elif up:
        a.eye(240, 118, 43, 54, look=(.3, .05), pr=.3)
        a.eye(162, 122, 54, 62, look=(.36, .05), pr=.3)
        brow(a, [(104, 60), (140, 40), (184, 50)], [10, 19, 9], dark)
        brow(a, [(216, 46), (244, 34), (284, 52)], [9, 17, 8], dark)
    else:
        a.spiral(*far)
        a.squeeze(*near, lid)
        brow(a, [(106, 92), (142, 72), (190, 64)], [10, 19, 9], dark)
        brow(a, [(216, 56), (250, 60), (286, 80)], [9, 17, 8], dark)
    Y, red = "#ffc414", "#f4333b"
    sh = "#b8320a"
    if up:
        a.mouth(spline([(188, 196), (250, 180), (330, 178), (322, 236), (292, 284), (236, 290), (196, 254)]), tongue=(250, bow(250, 60, -12)), inside="#6a1038")
        low = spline([(180, 226), (202, 250), (244, 272), (290, 264), (318, 240, 1), (316, 284), (282, 312), (232, 310), (194, 282), (176, 248)])
        a.solid(low, Y, 12, 4, 3, sh=sh)
        a.fill(oval(264, 290, 17, 12, -12), red)
        b = spline([(178, 176), (208, 150), (254, 136), (304, 136), (340, 154), (353, 186), (346, 214, 1), (326, 196), (296, 188), (246, 194), (204, 208), (178, 200)])
        a.solid(b, Y, 12, 6, 3, sh=sh)
        a.curve([(272, 156), (288, 154), (298, 160)], 6)
        a.curve([(176, 168), (166, 190), (172, 250)], 7)
    elif droop:
        low = spline([(188, 214), (240, 222), (284, 222), (296, 240), (264, 268), (218, 270), (186, 246)])
        a.solid(low, Y, 12, 0, 3, sh=sh)
        a.fill(oval(226, 252, 15, 10), red)
        t, _ = tube([(262, 226), (274, 262), (268, 298)], [26, 32, 26])
        a.solid(t, "#ff6f86", 7, 4, 0)
        a.curve([(266, 240), (273, 262), (270, 282)], 4.5, "#c73a62")
        b = spline([(180, 184), (212, 164), (258, 162), (304, 178), (336, 206), (343, 240), (330, 264, 1), (316, 244), (286, 232), (236, 228), (196, 224), (174, 204)])
        a.solid(b, Y, 14, 6, 3, sh=sh)
        a.curve([(276, 186), (292, 186), (300, 194)], 6)
        a.stars([(112, 34, 22), (286, 26, 17)])
    else:
        low = spline([(190, 214), (244, 224), (298, 226), (310, 240), (284, 262), (236, 266), (194, 246)])
        a.solid(low, Y, 12, 0, 3, sh=sh)
        a.fill(oval(274, 248, 16, 9, -8), red)
        b = spline([(178, 186), (210, 164), (258, 160), (306, 172), (340, 200), (349, 238), (336, 268, 1), (320, 242), (290, 230), (238, 226), (196, 224), (172, 206)])
        a.solid(b, Y, 14, 6, 3, sh=sh)
        a.curve([(278, 184), (294, 183), (303, 190)], 6)
        # the smirk runs back into the cheek
        a.curve([(196, 226), (168, 222), (150, 204), (148, 196)], 7)
        a.curve([(140, 200), (148, 194), (157, 196)], 6)
    return a


# ---------------------------------------------------------------- troll
def spruce(a, x, y, h, lean=0):
    w = h * .44
    a.solid(spline([(x - 6, y + 6, 1), (x - 5, y - 12, 1), (x + 6, y - 12, 1), (x + 7, y + 6, 1)]), "#8a5230", 0, 0, 0, 5)
    for i, (f, g) in enumerate(((0.08, 1.0), (.34, .8), (.6, .56))):
        b = y - h * f
        t = y - h * (f + .42)
        ww = w * g
        o, tt = lean * f, lean * (f + .42)
        p = spline([(x + tt, t, 1), (x + o + ww * .55, (t + b) / 2 + 2), (x + o + ww, b, 1), (x + o + ww * .45, b + 5), (x + o, b + 1), (x + o - ww * .45, b + 5), (x + o - ww, b, 1), (x + o - ww * .55, (t + b) / 2 + 2)], True, 6)
        a.solid(p, "#1fa04f", 7, 3, 0, 6, sh="#0b2a50", a=.42)


def troll(s):
    a = face("troll")
    c = SKIN["troll"]
    nose = "#ff8d86"
    up, sore = s == "yell", s == "hurt"
    shake = 10 if sore else 0
    spruce(a, 112, 104, 78, -8 - shake)
    spruce(a, 254, 100, 70, 8 + shake)
    spruce(a, 184, 92, 84, -2 + shake * 2)
    drop = 10 if up else 0
    ear = spline([(84, 172), (52, 150), (20, 134, 1), (20, 178), (38, 214), (76, 226)])
    if sore:
        ear = turn(ear, -14, (80, 195))
    if up:
        ear = turn(ear, 10, (80, 195))
    a.solid(ear, c, 14, 4, 3)
    e2 = move(ear, 10, 2, .55, (70, 190))
    a.fill(move(ear, 0, 2, .56, (64, 186)), "#ff9a9a")
    head = spline([(182, 94), (240, 96), (288, 118), (308, 162), (314, 214), (326, 262), (304, 312 + drop), (240, 340 + drop), (168, 342 + drop), (96, 330 + drop), (48, 290), (48, 236), (62, 176), (80, 126), (124, 100)])
    a.solid(head, c, 34, 0, 4)
    for x, y, r in ((82, 238, 7), (96, 254, 5), (300, 214, 5)):
        a.fill(oval(x, y, r, r * .8), deep(c, .25), .7)
    near, far = (156, 184, 50, 49), (240, 180, 42, 45)
    lid = deep(c, .14)
    if s == "head":
        a.eye(*far, look=(.2, .12), pr=.38, lid=.26, lidcolor=lid, tilt=.05, low=.1, white="#fffbe0")
        a.eye(*near, look=(.34, .12), pr=.38, lid=.3, lidcolor=lid, tilt=-.05, low=.12, white="#fffbe0")
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
    elif up:
        a.eye(240, 174, 43, 48, look=(.2, 0), pr=.28, white="#fffbe0")
        a.eye(156, 178, 52, 52, look=(.3, 0), pr=.28, white="#fffbe0")
    else:
        a.spiral(*far, color="#fffbe0", way=-1)
        a.spiral(*near, color="#fffbe0")
    # mouth, then the nose hangs over it
    if up:
        m = spline([(82, 256), (140, 262), (210, 266), (280, 260), (310, 250), (314, 294), (276, 332), (190, 342), (106, 330), (74, 292)])
        a.mouth(m, tongue=(312, bow(190, 90, -16)), top=(272, bow(190, 110, 6)), gaps_top=(136, 180, 262))
        a.spike(116, 326, 26, 46, lean=-4)
        a.spike(276, 322, 25, 44, lean=5)
    elif sore:
        a.curve([(90, 300), (120, 280), (150, 300), (182, 284), (216, 304), (250, 286), (284, 302), (304, 288)], 10)
        a.spike(122, 290, 22, 30, lean=-9)
        a.spike(304, 292, 22, 34, lean=10)
    else:
        a.curve([(78, 254), (84, 268), (130, 294), (210, 302), (282, 290), (312, 264), (314, 250)], 10)
        a.curve([(150, 320), (206, 325), (250, 317)], 6, deep(c, .45))
        a.spike(112, 292, 27, 42, lean=-5)
        a.spike(146, 302, 17, 18)
        a.spike(304, 284, 25, 42, lean=6)
    n = [(206, 206), (226, 196), (250, 204), (278, 222), (300, 244), (296, 274), (262, 286), (222, 279), (200, 262), (197, 230)]
    if up:
        n = move(n, 4, -12, 1.0)
    if sore:
        n = move(n, 0, 0, 1.06, (240, 230))
    a.solid(spline(n), "#ff6a5a" if sore else nose, 20, 8, 4, sh="#8a0f4a")
    q = -12 if up else 0
    a.curve([(228, 262 + q), (238, 254 + q), (250, 262 + q)], 7)
    a.curve([(274, 264 + q), (284, 256 + q), (292, 262 + q)], 7)
    a.fill(oval(219, 238 + q, 6, 5), "#b8503e")
    a.curve([(217, 233 + q), (214, 224 + q)], 4)
    # mossy hair and one long eyebrow
    cap = fur(spline([(60, 158), (80, 120), (130, 95), (186, 88), (248, 92), (294, 116), (310, 152), (270, 116), (190, 103), (104, 120)]), 10, 17, .4, 4)
    a.solid(cap, MOSS, 10, 4, 0, sh="#0f3f3a", a=.4)
    if sore:
        b = [(108, 142), (150, 118), (196, 132), (240, 116), (284, 142)]
    elif up:
        b = [(102, 126), (152, 114), (200, 130), (246, 112), (286, 122)]
    else:
        b = [(98, 146), (146, 136), (200, 156), (248, 134), (290, 142)]
    a.solid(tube(b, [12, 24, 15, 23, 11])[0], "#3d8420", 6, 4, 0, 8, sh="#0f3f3a", a=.4)
    if sore:
        a.stars([(34, 70, 22), (322, 64, 20)])
    return a


# ---------------------------------------------------------------- inky
def inky(s):
    a = face("inky")
    c = SKIN["inky"]
    up, sore = s == "yell", s == "hurt"
    for pts, w in (([(120, 262), (88, 300), (62, 318), (44, 300), (58, 284)], [38, 32, 24, 16, 11]),
                   ([(240, 262), (270, 298), (298, 316), (318, 298), (304, 282)], [38, 32, 24, 16, 11]),
                   ([(152, 270), (136, 316), (112, 340), (92, 334)], [38, 32, 22, 12]),
                   ([(212, 270), (226, 316), (250, 340), (270, 332)], [38, 32, 22, 12]),
                   ([(182, 270), (180, 318), (186, 346)], [36, 30, 14])):
        if sore:
            pts = [(x, y + (12 if i == len(pts) - 1 and len(pts) > 3 else 0)) for i, (x, y) in enumerate(pts)]
        a.solid(tube(pts, w, 12)[0], mix(c, "#8a1a58", .1), 8, 4, 2.5)
    dome = [(150, 14), (214, 18), (262, 56), (280, 112), (276, 168), (288, 220), (268, 272), (214, 294), (148, 294), (90, 272), (72, 220), (80, 170), (56, 118), (62, 60), (98, 26)]
    if sore:
        dome = [(150, 40), (190, 26), (236, 52), (280, 100), (280, 168), (292, 222), (268, 272), (214, 294), (148, 294), (86, 272), (68, 220), (78, 170), (40, 128), (44, 80), (92, 70)]
    head = spline(dome)

    def spots(q):
        for x, y, rx, ry in ((98, 96 if sore else 78, 17, 22), (150, 52, 13, 8), (84, 134, 10, 13), (252, 84, 10, 15), (104, 236, 11, 9)):
            a.fill(oval(x, y, rx, ry, 20), "#d92a52", .75)
    a.solid(head, c, 34, 9, 4, paint=spots)
    a.shine(206, 48, 22, 10, 22, .75)
    near, far = (160, 166, 52, 50), (240, 161, 43, 45)
    lid = "#d93a50"
    gold = "#ffd21f"
    if s == "head":
        a.eye(*far, look=(.34, .16), pr=.4, lid=.44, lidcolor=lid, tilt=-.12, low=.2, iris=gold)
        a.eye(*near, look=(.42, .16), pr=.4, lid=.48, lidcolor=lid, tilt=.16, low=.2, iris=gold)
        m = spline([(152, 232, 1), (194, 246), (240, 238), (276, 210, 1), (272, 246), (236, 274), (190, 272)])
        a.grit(m, lambda x: 256 - .002 * (x - 200) ** 2 - .12 * (x - 200), (178, 202, 226, 250))
        a.curve([(144, 238), (151, 231), (154, 222)], 7)
        a.curve([(268, 204), (278, 209), (286, 206)], 7)
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
        m = spline([(152, 232, 1), (194, 246), (240, 238), (276, 210, 1), (272, 246), (236, 274), (190, 272)])
        a.grit(m, lambda x: 256 - .002 * (x - 200) ** 2 - .12 * (x - 200), (178, 202, 226, 250))
        a.curve([(268, 204), (278, 209), (286, 206)], 7)
    elif up:
        a.eye(240, 152, 44, 49, look=(.3, .02), pr=.32, lid=.14, lidcolor=lid, tilt=-.3, iris=gold)
        a.eye(160, 156, 54, 54, look=(.36, .02), pr=.32, lid=.16, lidcolor=lid, tilt=.3, iris=gold)
        m = spline([(150, 222), (200, 218), (256, 212), (282, 228), (274, 268), (236, 298), (186, 296), (152, 264)])
        a.mouth(m, top=(232, bow(210, 70, 2)), tongue=(266, bow(214, 60, -14)), gaps_top=(178, 202, 226, 250))
    else:
        a.spiral(*far, way=-1)
        a.spiral(*near)
        m = spline([(168, 240), (206, 228), (244, 240), (240, 268), (206, 276), (172, 266)])
        a.mouth(m, inside="#1d0f2e")
        # ink leaks out
        a.fill(spline([(180, 262), (206, 256), (236, 262), (238, 300), (230, 326), (221, 304), (212, 296), (206, 338), (194, 340), (192, 300), (182, 290)]), "#1d0f2e")
        a.shine(230, 306, 2.6, 8, 0, .7)
        a.shine(199, 320, 2.8, 8, 0, .7)
        a.stars([(318, 60, 22), (28, 46, 17)])
    return a


# ---------------------------------------------------------------- king
def crown(a, x, y, rot, k=1.0):
    g = "#ffc81f"
    P = [(-56, 30, 1), (-66, -26, 1), (-36, -2, 1), (-22, -40, 1), (2, -6, 1), (24, -42, 1), (38, -4, 1), (66, -28, 1), (56, 30, 1), (0, 38)]
    at = lambda q: turn([(x + v[0] * k, y + v[1] * k) + tuple(v[2:]) for v in q], rot, (x, y))
    a.solid(spline(at(P), True, 7), g, 12, 5, 3, sh="#a8390a", a=.4)
    for px, py in ((-66, -28), (-22, -42), (24, -44), (66, -30)):
        (ox, oy), = at([(px, py)])
        a.solid(oval(ox, oy, 9 * k, 9 * k), "#ff4a6a", 3, 0, 0, 6.5)
        a.shine(ox + 2, oy - 3, 2.6, 2)
    for px, col in ((-30, "#3fb8ff"), (4, "#ff4a6a"), (36, "#3fb8ff")):
        (ox, oy), = at([(px, 18)])
        a.solid(oval(ox, oy, 8 * k, 7 * k), col, 2, 0, 0, 5)


def king(s):
    a = face("king", 10)
    c = SKIN["king"]
    up, sore = s == "yell", s == "hurt"
    drop = 14 if up else 0
    near, far = (130, 132, 63, 62), (242, 126, 55, 57)
    for x, y, rx, ry in (far, near):
        a.solid(oval(x, y, rx, ry), c, 12, 6, 4)
    head = spline([(186, 138), (240, 138), (296, 146), (336, 178), (348, 222), (326, 276 + drop), (262, 314 + drop), (180, 326 + drop), (94, 314 + drop), (32, 276 + drop), (11, 222), (24, 178), (70, 150), (126, 142)])
    smile = lambda x: 262 - .0026 * (x - 178) ** 2

    def chin(q):
        a.fill(band(q, 2, None, smile), "#e9f77e")
    a.solid(head, c, 34, 0, 4, paint=chin, sh="#0a4a6a")
    # cover the seam between eye bumps and face
    a.fill(spline([(84, 148), (130, 138), (186, 142), (240, 134), (266, 146), (262, 162), (186, 170), (100, 166)]), lite(c, .12))
    for x, y in ((56, 186), (44, 204), (70, 202), (312, 176)):
        a.fill(oval(x, y, 7, 5.5), "#1f9a3c", .8)
    lid = "#2fb44a"
    n, f = (132, 128, 50, 50), (240, 123, 43, 46)
    if s in ("head", "blink"):
        if s == "head":
            a.eye(*f, look=(.3, .16), pr=.42, lid=.38, lidcolor=lid, tilt=.02, low=.1)
            a.eye(*n, look=(.36, .16), pr=.42, lid=.4, lidcolor=lid, tilt=.02, low=.1)
        else:
            a.shut(*f, lid)
            a.shut(*n, lid)
        a.line([(x, smile(x)) for x in range(36, 327, 6)], 10.5)
        a.curve([(26, 206), (35, 210), (44, 206), (48, 198)], 8)
        a.curve([(314, 192), (324, 206), (336, 206)], 8)
        a.curve([(138, 288), (184, 296), (226, 288)], 6, "#8fae2a")
        for x in (204, 226):
            a.fill(oval(x, 194, 4.5, 6.5, 15), a.ink)
        a.fill(oval(66, 238, 19, 11, 20), "#ff8a6a", .45)
        a.fill(oval(300, 226, 17, 11, -20), "#ff8a6a", .45)
    elif up:
        a.eye(*f, look=(.25, -.05), pr=.3)
        a.eye(*n, look=(.3, -.05), pr=.3)
        m = spline([(30, 196), (90, 204), (180, 210), (268, 202), (332, 188), (334, 246), (284, 306), (182, 330), (84, 308), (30, 252)])
        a.mouth(m, tongue=(284, bow(184, 120, -20)), inside="#6a1038")
        a.curve([(184, 284), (190, 300), (188, 316)], 5, "#c73a62")
        a.fill(spline([(176, 206), (192, 206), (194, 226), (184, 238), (174, 226)]), "#b02a56")
        for x in (204, 226):
            a.fill(oval(x, 187, 4.5, 6, 15), a.ink)
    else:
        a.spiral(*f, way=-1)
        a.squeeze(*n, lid)
        a.curve([(38, 250), (70, 232), (104, 256), (140, 236), (178, 260), (214, 238), (252, 258), (288, 234), (322, 246)], 10.5)
        t, _ = tube([(238, 254), (246, 284), (240, 312)], [34, 40, 32])
        a.solid(t, "#ff6f86", 8, 4, 0)
        a.curve([(242, 264), (245, 284), (242, 300)], 5, "#c73a62")
        crown(a, 92, 78, -38, .9)
        a.stars([(190, 44, 20), (318, 56, 22)])
    if not sore:
        crown(a, 118, 58, -13 if not up else -18, .9)
    return a


# ---------------------------------------------------------------- bucket
def bucket(s):
    a = face("bucket")
    m = SKIN["bucket"]
    up, sore = s == "yell", s == "hurt"
    rim = oval(180, 96, 136, 26)

    def handle():
        if sore:
            pts = [(48, 108), (22, 66), (50, 32), (122, 32), (206, 52), (312, 108)]
        elif up:
            pts = [(48, 108), (42, 50), (118, 26), (230, 24), (304, 58), (312, 108)]
        else:
            pts = [(48, 108), (62, 52), (126, 28), (200, 25), (284, 50), (312, 108)]
        a.curve(pts, 21)
        a.curve(pts, 9, "#dbe4f2")
        mid = spline(pts, False, 10)
        i, j = int(len(mid) * .4), int(len(mid) * .66)
        g, _ = tube([mid[i], mid[(i + j) // 2], mid[j]], [26, 28, 26])
        a.solid(g, "#ff7a1c", 8, 4, 0)
    handle()
    if up:
        # whatever was in the bucket goes flying
        for x, y, k in ((120, 66, 1.0), (248, 62, .9), (190, 54, 1.2)):
            sweat(a, x, y, k)
    body = [(44, 98, 1), (316, 98, 1), (306, 170), (292, 250), (282, 322), (262, 338), (180, 346), (98, 338), (78, 322), (66, 250), (54, 170)]
    if sore:
        body = [(44, 98, 1), (316, 98, 1), (290, 160), (300, 250), (282, 322), (262, 338), (180, 346), (98, 338), (78, 322), (58, 262), (84, 206), (54, 160)]
    b = spline(body)

    def paint(q):
        for y in (118, 298):
            a.fill(band(q, y, y + 11, bow(180, 136, 20)), "#7384a8")
            a.fill(band(q, y + 11, y + 16, bow(180, 136, 20)), "#e8eefa")
        for x0, x1 in ((246, 278), (287, 297)):
            a.fill([(x0, 100), (x1, 100), (x1 - 26, 330), (x0 - 22, 334)], "#ffffff", .4)
        a.fill(oval(106, 304, 20, 12, 20), "#e8803a", .65)
        a.fill(oval(88, 292, 9, 12, 20), "#e8803a", .5)
    a.solid(b, m, 36, 0, 4, paint=paint, sh="#1a1f6a", a=.34)
    a.solid(rim, "#dbe4f2", 6, 0, 0)
    inner = oval(180, 97, 118, 16)
    a.fill(inner, "#2a2f55")
    a.edge(inner, (0, 1), 0, 7, "#5a6a9a", .9)
    a.line(inner, 6, None, True)
    for x in (48, 312):
        a.solid(oval(x, 104, 13, 13), "#ffcb1f", 5, 0, 0, 7)
    # the dent
    a.fill(spline([(74, 240), (90, 230), (104, 248), (99, 272), (82, 270)]), "#6a7aa4", .85)
    a.curve([(80, 234), (96, 248), (88, 270)], 5.5)
    a.curve([(106, 240), (112, 252), (108, 266)], 4.5, "#f4f8ff")
    slot = oval(194, 186, 106, 55, -2, 64, .72)
    a.fill(slot, "#191534")
    a.edge(slot, (0, 1), 0, 8, "#4a5a94", .9)
    a.line(slot, None, None, True)
    near, far = (156, 182, 50, 52), (238, 178, 42, 47)
    lid = "#8fa0c0"
    if s == "head":
        a.eye(*far, look=(.26, .06), pr=.36, lid=.3, lidcolor=lid, tilt=0, low=.0)
        a.eye(*near, look=(.34, .06), pr=.36, lid=.34, lidcolor=lid, tilt=0, low=.0)
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
    elif up:
        a.eye(238, 174, 43, 51, look=(.26, 0), pr=.26)
        a.eye(156, 178, 52, 56, look=(.32, 0), pr=.26)
    else:
        a.spiral(*far)
        a.spiral(*near, way=-1)
    if up:
        q = spline([(120, 252), (196, 258), (276, 246), (282, 284), (256, 320), (196, 330), (138, 318), (116, 286)])
        a.mouth(q, top=(274, bow(196, 80, 2)), low=(312, bow(196, 70, 2)), gaps_top=(146, 172, 198, 224, 250), gaps_low=(172, 198, 224), inside="#191534")
    elif sore:
        q = spline([(128, 276), (160, 256), (196, 272), (232, 252), (270, 266), (266, 290), (232, 280), (198, 300), (162, 284), (132, 302)])
        a.fill(q, "#191534")
        a.line(q, 8, None, True)
        a.spike(180, 290, 17, 17)
        a.stars([(316, 40, 22), (182, 62, 20)])
    else:
        q = spline([(118, 258, 1), (196, 264), (278, 252, 1), (276, 284), (196, 300), (122, 290)])
        a.grit(q, lambda x: 278 - .05 * (x - 196) + 3, (146, 172, 198, 224, 250))
    return a


# ---------------------------------------------------------------- skull
def skull(s):
    a = face("skull")
    c = SKIN["skull"]
    up, sore = s == "yell", s == "hurt"
    red = "#ff2f45"
    flap = -16 if up else (20 if sore else 0)
    for pts in ([(76, 122), (42, 130), (16, 166, 1), (38, 174), (66, 154)], [(78, 118), (48, 100), (14, 106, 1), (24, 130), (58, 140)]):
        a.solid(spline(turn(pts, flap, (78, 124))), red, 8, 3, 0, sh="#56085e", a=.4)
    side = -12 if sore else 0

    def jaw():
        j = spline([(114 + side, 232), (130 + side, 300), (158 + side, 326), (230 + side, 328), (264 + side, 302), (282 + side, 230)])
        a.solid(j, c, 16, 0, 3, sh="#6a3a7a")
    if up:
        gap = spline([(116, 222), (282, 216), (278, 318), (128, 322)])
        a.fill(gap, "#5a0f3a")
        a.line(gap, None, None, True)
        j = spline([(108, 268), (124, 318), (156, 346), (236, 347), (272, 320), (290, 262), (266, 286), (232, 296), (166, 298), (130, 290)])
        a.solid(j, c, 12, 0, 3, sh="#6a3a7a")
        a.fill(spline([(156, 290), (200, 264), (244, 286)]), "#ff6f86")
        for x in (146, 176, 206, 236, 260):
            a.solid(oval(x, 292 - abs(x - 204) * .12, 14, 16, 0, 30, .6), "#fffdf0", 4, 0, 0, 6.5)
    else:
        jaw()
    head = spline([(184, 36), (250, 48), (294, 96), (300, 152), (286, 202), (266, 232), (236, 246), (160, 250), (122, 238), (84, 214), (62, 160), (68, 98), (116, 50)])
    a.solid(head, c, 32, 0, 4, sh="#6a3a7a")
    # crack in the cheekbone
    a.curve([(96, 196, 1), (110, 206, 1), (106, 218, 1), (120, 228, 1)], 5.5)
    for x, y, rx, ry in ((246, 160, 47, 52), (164, 164, 57, 58)):
        a.fill(oval(x, y, rx, ry), "#3a1440")
        a.edge(oval(x, y, rx, ry), (0, 1), 0, 8, "#8a4a9a", .8)
        a.line(oval(x, y, rx, ry), None, None, True)
    near, far = (168, 164, 43, 45), (246, 160, 35, 40)
    if s == "head":
        a.eye(*far, look=(.2, .02), pr=.34, white="#fffef0")
        a.eye(*near, look=(.26, .04), pr=.34, lid=.24, lidcolor="#7a4a8a", tilt=.06, white="#fffef0")
    elif s == "blink":
        for x, y, rx, ry in (far, near):
            a.curve([(x - rx * .8, y + 2), (x, y + ry * .42), (x + rx * .8, y)], 13, "#fffbe0")
    elif up:
        a.eye(*far, look=(.15, -.05), pr=.26, white="#fffef0")
        a.eye(*near, look=(.2, -.05), pr=.26, white="#fffef0")
    else:
        # the eyes roll loose
        a.eye(248, 178, 30, 32, look=(.3, .45), pr=.36, white="#fffef0")
        a.eye(160, 148, 37, 38, look=(-.4, -.35), pr=.36, white="#fffef0")
    a.fill(spline([(210, 206, 1), (222, 226), (216, 234), (209, 228), (201, 235), (196, 226)]), "#3a1440")
    if up:
        for x in (140, 170, 200, 230, 258):
            a.solid(oval(x, 247, 15, 18, 0, 30, .6), "#ffc81f" if x == 230 else "#fffdf0", 4, 0, 0, 6)
    else:
        u = side
        m = spline([(126 + u, 244, 1), (196 + u, 256), (270 + u, 238, 1), (262 + u, 280), (236 + u, 296), (160 + u, 298), (136 + u, 284)])
        a.grit(m, lambda x: 274 - .04 * (x - 196), (150 + u, 174 + u, 198 + u, 222 + u, 246 + u))
        a.fill([(225 + u, 256), (243 + u, 252), (244 + u, 270), (225 + u, 270.5)], "#ffc81f")
        a.fill([(152 + u, 276), (172 + u, 276), (173 + u, 293), (156 + u, 293)], "#3a1440")
    band_ = spline([(184, 24), (256, 38), (302, 90), (308, 126, 1), (250, 108), (170, 106), (100, 122), (58, 146, 1), (56, 96), (106, 38)])

    def dots(q):
        for x, y in ((102, 84), (148, 54), (196, 78), (238, 56), (276, 94), (146, 96), (200, 38)):
            a.fill(oval(x, y, 9, 8), "#ffffff")
    a.solid(band_, red, 22, 6, 3, paint=dots, sh="#56085e", a=.36)
    a.solid(oval(72, 128, 17, 16), red, 6, 3, 0, 8, sh="#56085e", a=.4)
    if sore:
        a.stars([(318, 46, 22), (34, 50, 19)])
    return a


# ---------------------------------------------------------------- hound
def hound(s):
    a = face("hound")
    c, cream, dark = SKIN["hound"], "#ffe3b8", "#7a3f1f"
    up, sore = s == "yell", s == "hurt"
    k = -26 if up else 0
    ear2 = [(196, 78), (226, 44), (268, 52), (294, 92), (278, 116), (236, 104)]
    a.solid(spline(turn(ear2, -20 if up else (18 if sore else 0), (206, 84))), dark, 12, 4, 0)
    skull_ = spline([(152, 54), (208, 64), (242, 100), (262, 160), (268, 230), (248, 300), (188, 336), (124, 326), (84, 284), (72, 214), (76, 138), (102, 78)])
    a.solid(skull_, c, 26, 6, 3)
    # lower jaw and tongue
    if up:
        j = spline([(150, 240), (196, 262), (246, 276), (286, 270), (304, 290), (284, 324), (226, 336), (168, 316), (138, 278)])
        a.solid(j, c, 14, 0, 3)
        m = spline([(160, 214), (230, 204), (318, 196), (312, 240), (292, 286), (236, 294), (184, 272)])
        a.mouth(m, tongue=(250, bow(240, 60, -10)), inside="#6a1038")
    elif not sore:
        j = spline([(152, 236), (214, 250), (284, 246), (296, 262), (270, 284), (206, 288), (156, 270)])
        a.solid(j, c, 10, 0, 3)
        t, _ = tube([(258, 244), (270, 286), (262, 328)], [34, 42, 36])
        a.solid(t, "#ff6f8e", 9, 5, 0)
        a.curve([(262, 258), (268, 286), (264, 312)], 5, "#c73a62")
    else:
        j = spline([(146, 240), (206, 256), (270, 256), (282, 274), (250, 296), (190, 296), (146, 274)])
        a.solid(j, c, 10, 0, 3)
        t, _ = tube([(214, 250), (206, 290), (226, 332)], [34, 42, 36])
        a.solid(t, "#ff6f8e", 9, 5, 0)
        a.curve([(212, 262), (208, 288), (220, 316)], 5, "#c73a62")
    sn = [(150, 188), (190, 162), (244, 158), (300, 158), (340, 170), (351, 196), (340, 228), (300, 246), (240, 252), (186, 256), (150, 234)]
    noseat = (326, 168)
    if up:
        sn = turn(sn, -13, (170, 210))
        (noseat,) = turn([noseat], -13, (170, 210))
    if sore:
        sn = turn(sn, 4, (170, 210))
        (noseat,) = turn([noseat], 4, (170, 210))
    p = spline(sn)
    lo = -13 if up else (4 if sore else 0)

    def muzzle(q):
        z = turn(spline([(140, 224), (196, 204), (262, 196), (352, 190), (356, 260), (150, 268)]), lo, (170, 210))
        w = band(q, 200 if not up else 196, None, lambda x: 0 - .12 * (x - 200) * 1, math.tan(math.radians(lo)))
        a.fill(w, cream)
    a.solid(p, c, 18, 0, 3, paint=muzzle)
    for x, y in ((226, 226), (246, 232), (250, 216)):
        (q,) = turn([(x, y)], lo, (170, 210))
        a.fill(oval(q[0], q[1], 4, 3.6), dark)
    if not up:
        a.curve(turn([(150, 234), (140, 224), (138, 212)], lo, (170, 210)), 7)
    x, y = noseat
    a.solid(oval(x, y, 27, 21, lo), "#33203f", 6, 0, 0)
    a.shine(x + 5, y - 8, 10, 5, lo + 8, .9)
    near, far = (162, 126, 47, 50), (232, 120, 38, 44)
    lid = "#dc9a56"
    if s == "head":
        a.eye(*far, look=(.3, .1), pr=.42, lid=.27, lidcolor=lid, tilt=.2, low=.1)
        a.eye(*near, look=(.36, .1), pr=.42, lid=.29, lidcolor=lid, tilt=-.2, low=.12)
        brow(a, [(116, 78), (150, 58), (188, 62)], [10, 17, 10], dark)
        brow(a, [(214, 60), (240, 58), (268, 76)], [9, 16, 8], dark)
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
        brow(a, [(116, 82), (150, 64), (188, 68)], [10, 17, 10], dark)
        brow(a, [(214, 66), (240, 64), (268, 82)], [9, 16, 8], dark)
    elif up:
        a.eye(232, 112, 39, 47, look=(.28, 0), pr=.34, lid=.1, lidcolor=lid, tilt=.2)
        a.eye(162, 118, 49, 54, look=(.34, 0), pr=.34, lid=.12, lidcolor=lid, tilt=-.2)
        brow(a, [(112, 62), (148, 42), (188, 50)], [10, 17, 10], dark)
        brow(a, [(212, 46), (240, 42), (270, 60)], [9, 16, 8], dark)
    else:
        a.squeeze(*far, lid, way=-1)
        a.spiral(*near)
        brow(a, [(112, 76), (146, 54), (186, 46)], [10, 17, 10], dark)
        brow(a, [(212, 50), (244, 60), (272, 84)], [9, 16, 8], dark)
    ear = [(126, 74), (92, 74), (52, 124), (24, 200), (24, 262), (56, 290), (92, 264), (106, 200), (122, 136)]
    if up:
        ear = [(130, 76), (98, 60), (56, 66), (18, 92), (10, 122), (34, 148), (74, 146), (104, 128), (124, 108)]
    if sore:
        ear = turn(ear, -5, (116, 92))
    a.solid(spline(ear), dark, 18, 6, 4)
    if sore:
        a.stars([(60, 46, 20), (316, 58, 22)])
    return a


# ---------------------------------------------------------------- moth
def antenna(a, pts, n=8, size=26):
    mid = spline(pts, False, 12)
    for i in range(n):
        j = int((i + 2) / (n + 2) * (len(mid) - 1))
        p, q = mid[j], mid[min(j + 1, len(mid) - 1)]
        ang = math.atan2(q[1] - p[1], q[0] - p[0])
        k = size * math.sin(math.pi * (i + 1.6) / (n + 2.2)) ** .7
        for side in (-1, 1):
            b = ang + side * 1.05
            a.line([p, (p[0] + math.cos(b) * k, p[1] + math.sin(b) * k)], 13)
    for i in range(n):
        j = int((i + 2) / (n + 2) * (len(mid) - 1))
        p, q = mid[j], mid[min(j + 1, len(mid) - 1)]
        ang = math.atan2(q[1] - p[1], q[0] - p[0])
        k = size * math.sin(math.pi * (i + 1.6) / (n + 2.2)) ** .7
        for side in (-1, 1):
            b = ang + side * 1.05
            a.line([p, (p[0] + math.cos(b) * k, p[1] + math.sin(b) * k)], 5.5, "#ffc65a")
    a.line(mid, 15)
    a.line(mid, 6, "#ffd98a")


def moth(s):
    a = face("moth")
    c = SKIN["moth"]
    up, sore = s == "yell", s == "hurt"
    if sore:
        antenna(a, [(146, 124), (112, 72), (60, 70), (30, 120)])
        antenna(a, [(226, 118), (250, 60), (304, 60), (330, 108)])
    elif up:
        antenna(a, [(150, 124), (130, 76), (96, 44), (74, 34)])
        antenna(a, [(224, 118), (240, 72), (272, 42), (296, 34)])
    else:
        antenna(a, [(150, 124), (134, 70), (90, 38), (44, 44)])
        antenna(a, [(224, 118), (236, 66), (276, 34), (318, 44)])
    stretch = 10 if up else 0
    head = fur(spline([(186, 92), (246, 102), (288, 144), (300, 204), (290, 262), (250, 308 + stretch), (186, 324 + stretch), (120, 310 + stretch), (78, 266), (64, 206), (76, 146), (122, 104)]), 12, 19, .5, 4)
    a.solid(head, c, 28, 0, 0, sh="#3a0f8a")
    ch = fur(spline([(126, 268), (190, 250), (254, 262), (268, 296), (232, 324 + stretch), (186, 334 + stretch), (140, 324 + stretch), (112, 298)]), 8, 15, .5, 9)
    a.solid(ch, "#ffeed2", 10, 0, 0, 7, sh="#8a3ac0")
    tuft = [(tube(p, [26, 24, 9])[0], "#ffd98a") for p in ([(176, 122), (160, 98), (150, 80)], [(206, 122), (222, 98), (232, 82)], [(190, 124), (190, 96), (190, 68)])]
    a.merge(tuft, 7)
    a.curve([(178, 112), (172, 102)], 4.5, "#d98a5a")
    a.curve([(204, 112), (209, 102)], 4.5, "#d98a5a")
    near, far = (138, 190, 69, 70), (249, 185, 57, 64)
    Y = "#ffe02e"
    lid = "#8a4fd0"
    if s == "head":
        a.eye(*far, look=(.1, .04), pr=.3, white=Y, low=.0)
        a.eye(*near, look=(.2, .06), pr=.3, white=Y, low=.0)
        a.curve([(160, 284), (172, 276), (184, 286), (197, 276), (210, 286), (222, 276), (232, 283)], 8)
        a.solid(oval(196, 292, 9, 10, 0, 30, .7), "#ffffff", 2, 0, 0, 5)
        sweat(a, 320, 168, 1.2)
    elif s == "blink":
        a.shut(*far, lid, lash=True)
        a.shut(*near, lid, lash=True)
        a.curve([(160, 284), (172, 276), (184, 286), (197, 276), (210, 286), (222, 276), (232, 283)], 8)
        a.solid(oval(196, 292, 9, 10, 0, 30, .7), "#ffffff", 2, 0, 0, 5)
        sweat(a, 322, 190, 1.2)
    elif up:
        a.eye(249, 178, 58, 68, look=(.08, 0), pr=.17, white=Y)
        a.eye(138, 183, 70, 75, look=(.12, 0), pr=.17, white=Y)
        m = spline([(196, 254), (230, 262), (240, 294), (226, 330), (194, 338), (162, 330), (150, 294), (162, 262)])
        a.mouth(m, top=(272, None), tongue=(310, bow(196, 34, -9)), gaps_top=(196,))
        sweat(a, 326, 140, 1.2)
        sweat(a, 40, 128, 1.1)
    else:
        a.spiral(*far, color=Y, way=-1)
        a.spiral(*near, color=Y)
        a.mouth(spline([(168, 284), (196, 272), (226, 280), (222, 302), (196, 308), (172, 302)]), tongue=(294, bow(196, 30, -5)))
        a.stars([(186, 44, 22), (332, 234, 17)])
    return a


# ---------------------------------------------------------------- chilli
def puff(a, x, y, k):
    """A cloud of steam."""
    p = [(-22, 14), (-28, 2), (-18, -8), (-10, -20), (6, -20), (14, -9), (26, -4), (26, 10), (14, 16), (0, 13)]
    a.solid(spline([(x + u * k, y + v * k) for u, v in p]), "#ffffff", 8, 0, 0, 7, sh="#6a5ad0")


def chilli(s):
    a = face("chilli")
    c = SKIN["chilli"]
    up, sore = s == "yell", s == "hurt"
    g = "#35b83f"
    st = [(186, 78), (176, 46), (148, 24), (112, 22)]
    if up:
        st = [(186, 78), (182, 50), (194, 28), (222, 22)]
    if sore:
        st = [(186, 78), (170, 60), (134, 64), (112, 92)]
    a.solid(tube(st, [34, 24, 22, 26])[0], g, 8, 4, 2.5, sh="#0b2a50", a=.4)
    if not up and not sore:
        puff(a, 38, 76, 1.0)
        puff(a, 322, 62, .95)
    d1 = 10 if up else 0
    head = spline([(180, 66), (238, 68), (290, 96), (314, 146), (312, 200), (300, 244), (308, 268 + d1), (330, 264 + d1), (350, 258 + d1), (346, 292 + d1), (314, 326 + d1), (254, 345), (186, 348), (118, 326), (72, 272), (54, 204), (62, 136), (106, 86)])
    a.solid(head, c, 36, 10, 5, sh="#6a0060", a=.32, low="#c8102a", top="#ff5a1f")
    a.shine(318, 286 + d1, 11, 5, -48, .6)
    cap = [(186, 58), (222, 64), (262, 70), (296, 104, 1), (256, 100), (236, 124, 1), (208, 100), (180, 132, 1), (156, 100), (118, 122, 1), (120, 98), (76, 112, 1), (110, 74), (150, 62)]
    a.solid(spline(cap), g, 9, 5, 3, sh="#0b2a50", a=.4)
    near, far = (158, 170, 50, 48), (242, 165, 42, 45)
    lid = "#b8102a"
    dark = "#5a0a26"
    if s in ("head", "blink"):
        if s == "head":
            a.eye(*far, look=(.06, .16), pr=.32, lid=.34, lidcolor=lid, tilt=-.42, low=.16)
            a.eye(*near, look=(.28, .16), pr=.32, lid=.36, lidcolor=lid, tilt=.42, low=.16)
        else:
            a.shut(*far, lid)
            a.shut(*near, lid)
        brow(a, [(100, 118), (146, 130), (196, 160)], [16, 28, 16], dark)
        brow(a, [(292, 112), (254, 126), (212, 158)], [14, 26, 16], dark)
        m = spline([(96, 248), (136, 240), (200, 244), (262, 230), (290, 236), (288, 272), (256, 296), (190, 306), (124, 300), (98, 280)])
        a.grit(m, lambda x: 272 - .05 * (x - 190), (126, 156, 186, 216, 246, 270))
        a.curve([(84, 238), (92, 252), (88, 280)], 7)
        a.curve([(84, 168), (74, 182), (88, 192), (78, 206)], 6, "#a80a2e")
    elif up:
        a.eye(242, 160, 43, 47, look=(.05, .1), pr=.22, lid=.2, lidcolor=lid, tilt=-.5)
        a.eye(158, 164, 52, 51, look=(.2, .1), pr=.22, lid=.2, lidcolor=lid, tilt=.5)
        brow(a, [(94, 106), (144, 116), (198, 152)], [16, 28, 16], dark)
        brow(a, [(298, 100), (256, 112), (214, 150)], [14, 26, 16], dark)
        m = spline([(92, 236), (150, 228), (220, 230), (288, 222), (298, 262), (276, 310), (204, 330), (128, 318), (90, 280)])
        a.mouth(m, top=(250, bow(196, 100, 3)), low=(308, bow(196, 90, 2)), gaps_top=(120, 148, 176, 204, 232, 262), gaps_low=(150, 178, 206, 234), inside="#6a0a1c")
        fl = spline([(150, 286), (172, 262), (196, 282), (214, 256), (236, 278), (256, 264), (262, 296), (234, 308), (170, 310)])
        a.fill(band(fl, None, 305, None), "#ff8a14")
        a.fill(band(move(fl, 0, 12, .6, (206, 296)), None, 305, None), "#ffe23d")
        puff(a, 36, 70, 1.12)
        puff(a, 320, 52, 1.12)
    else:
        a.squeeze(*far, lid, way=-1)
        a.squeeze(*near, lid)
        brow(a, [(98, 132), (140, 114), (184, 120)], [12, 24, 14], dark)
        brow(a, [(292, 128), (262, 110), (222, 116)], [12, 22, 14], dark)
        m = spline([(112, 276), (148, 248), (200, 240), (250, 244), (280, 266), (262, 286), (200, 276), (140, 296)])
        a.grit(m, lambda x: 268 - .06 * (x - 196) - .0 * x, (148, 174, 200, 226, 250))
        sweat(a, 84, 190, 1.2)
        a.stars([(42, 60, 22), (318, 50, 20)])
    return a


# ---------------------------------------------------------------- yeti
def yeti(s):
    a = face("yeti")
    c, blue = SKIN["yeti"], "#4fb0ff"
    up, sore = s == "yell", s == "hurt"
    for pts in ([(96, 96), (62, 74), (46, 38), (60, 12)], [(262, 90), (298, 70), (316, 38), (304, 10)]):
        h = tube(pts, [46, 38, 24, 8])[0]

        def rings(q):
            for y in (30, 52, 74):
                a.fill(band(q, y, y + 8, None), "#d99a52")
        a.solid(h, "#ffe0a0", 9, 4, 2, paint=rings, sh="#8a2a5a")
    d1 = 0 if up else 0
    head = fur(spline([(180, 46), (250, 58), (304, 108), (322, 180), (326, 250), (296, 312 + d1), (226, 336 + d1), (140, 336 + d1), (66, 312 + d1), (32, 250), (38, 180), (56, 108), (110, 58)]), 14, 22, .7, 21)
    a.solid(head, c, 34, 0, 0, sh="#4a5fd0", a=.34)
    f = spline([(184, 112), (246, 108), (290, 140), (302, 200), (290, 264), (238, 302 + d1), (164, 304 + d1), (100, 276), (78, 210), (90, 144), (132, 114)])
    a.solid(f, blue, 22, 5, 4, sh="#1a1f8a", a=.3)
    near, far = (154, 170, 49, 50), (236, 166, 41, 46)
    lid = "#2f86dd"
    if s == "head":
        a.eye(*far, look=(.16, -.06), pr=.4, lid=.14, lidcolor=lid, tilt=.14)
        a.eye(*near, look=(.34, .12), pr=.4, lid=.2, lidcolor=lid, tilt=-.14)
    elif s == "blink":
        a.shut(*far, lid)
        a.shut(*near, lid)
    elif up:
        a.eye(*far, look=(.14, 0), pr=.28)
        a.eye(*near, look=(.24, 0), pr=.28)
    else:
        a.eye(*far, look=(-.45, .3), pr=.26, lid=.22, lidcolor=lid, tilt=.3)
        a.eye(*near, look=(.5, .34), pr=.26, lid=.22, lidcolor=lid, tilt=-.3)
    if up:
        m = spline([(100, 238), (160, 232), (230, 230), (284, 226), (286, 270), (250, 306), (184, 314), (122, 300), (98, 268)])
        a.mouth(m, tongue=(278, bow(190, 60, -14)), low=None, top=(246, bow(190, 90, 2)), gaps_top=(138, 166, 194, 222, 250), inside="#3a0f4a")
        a.spike(134, 298, 22, 34)
        a.spike(250, 296, 21, 32)
    elif sore:
        m = spline([(120, 264), (156, 246), (200, 244), (246, 244), (272, 258), (262, 282), (196, 290), (132, 288)])
        a.mouth(m, tongue=(268, bow(196, 60, -8)), inside="#3a0f4a")
        a.spike(146, 284, 18, 24, lean=-6)
        a.stars([(180, 28, 20), (334, 92, 20)])
    else:
        m = spline([(98, 236, 1), (150, 250), (220, 250), (288, 228, 1), (278, 266), (232, 288), (166, 290), (116, 272)])
        a.mouth(m, low=(268, bow(190, 80, 0)), inside="#3a0f4a", gaps_low=(166, 192, 218))
        a.spike(134, 276, 23, 38, lean=-2)
        a.spike(252, 274, 22, 36, lean=3)
        a.curve([(90, 244), (97, 235), (98, 226)], 7)
        a.curve([(280, 222), (290, 227), (297, 224)], 7)
    n = spline([(178, 214), (204, 204), (232, 212), (230, 228), (206, 236), (180, 228)])
    a.solid(n, "#2a3a9a", 6, 0, 0, 7)
    a.shine(214, 212, 9, 4, 4, .8)
    # the fringe falls over the brow
    h = -12 if up else (4 if sore else 0)
    fr = fur(spline([(74, 128 + h), (110, 92 + h), (180, 76 + h), (250, 84 + h), (298, 122 + h), (262, 126 + h), (222, 116 + h), (186, 130 + h), (140, 120 + h), (104, 140 + h)]), 13, 17, .6, 33)
    a.solid(fr, c, 10, 4, 0, sh="#4a5fd0")
    if sore:
        bump(a, 120, 60, 24, 22)
    return a


HEADS = dict(gull=gull, troll=troll, inky=inky, king=king, bucket=bucket, skull=skull, hound=hound, moth=moth, chilli=chilli, yeti=yeti)
