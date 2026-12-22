"""Oddballs, what a boss dresses the team in: one set of clothes for each boss.
    hat    on the head, in front. The middle of the brim is at (180, 250) and it is 200 wide.
    crest  behind the head, on the same canvas and spot: horns, stalks.
    pack   on the back, behind everything, on the canvas of a "back".
Where the hat sits on each head is in eleven-godot/looks/gear.gd. KEY becomes the team's colour.
"""
import oddball_bosses
import oddball_worlds
from oddball_lib import *

CACTUS = ("#63c456", "#2f7f3c")
ROCK = ("#c3a3b5", "#7f6284")
LAVA = ("#ffb52e", "#f2662a")
WOOL = ("#ffffff", "#c8d0e4")
BRAIN, FOLD, BRASS = oddball_worlds.BRAIN, oddball_worlds.FOLD, oddball_worlds.BRASS
SLIME, HORN, LICHEN = oddball_worlds.SLIME, oddball_worlds.HORN, oddball_worlds.LICHEN
SNAIL = oddball_bosses.SNAIL


# Spike: a cactus on the head, in bloom
def spike_hat(a):
    for p in ([(98, 214), (62, 206), (56, 170)], [(262, 206), (300, 196), (304, 156)]):
        a.shape(tube(p, (17, 17, 15)), CACTUS, (p[1][0] + 8, 180, 22, 40), 8.5)
    body = blob([(80, 254, 1), (84, 180), (116, 124), (180, 104), (244, 124), (276, 180), (280, 254, 1), (180, 268)], 1.4, 4)
    a.shape(body, CACTUS, (212, 180, 82, 100), 9)
    for x, top in ((122, 146), (180, 126), (238, 146)):
        a.brush([(x + (180 - x) * .2, top), (x, 200), (x, 246)], 6, "#256534", (.3, .5))
    for x, y in ((102, 190), (150, 160), (152, 214), (208, 172), (210, 228), (258, 196), (104, 236)):
        a.ink([(x - 7, y - 6), (x, y + 3), (x + 7, y - 6)], 4.5, "#fff6d8", closed=False, heavy=False)
    petals = [move(ell(180, 74, 15, 24), rot=t, about=(180, 98)) for t in (-100, -60, -20, 20, 60, 100)]
    a.union(petals, KEY, [(190, 84, 44, 34)] * 6, 14)
    a.shape(ell(180, 100, 15, 13), ("#ffe04a", "#d99a1c"), None, 6)


# Rocket: racing helmet, eyes on stalks and a shell with a rocket
def rocket_hat(a):
    dome = blob([(78, 256, 1), (82, 188), (122, 138), (180, 124), (238, 138), (278, 188), (282, 256, 1), (180, 266)], 1.2, 4)
    a.shape(dome, KEY, (212, 184, 84, 84), 9, [([(158, 100), (202, 100), (202, 280), (158, 280)], "#ffffff")])
    a.shape(ell(180, 204, 27, 26, 0, 1, 3), "#ffffff", None, 6.5)
    a.brush([(171, 196), (182, 188), (181, 220)], 7)
    a.shape(blob([(70, 246, 1), (180, 238), (290, 246, 1), (288, 266, 1), (180, 260), (72, 266, 1)], .6, 2), ("#4b4660", "#2d283a"), None, 7)


def rocket_crest(a):
    for x0, x, y, s, t in ((128, 98, 62, 2, 12), (232, 262, 54, 3, -12)):
        a.shape(tube([(x0, 210), ((x0 + x) / 2, 140), (x, y + 24)], (13, 11, 11)), SNAIL, (x0 + 4, 140, 26, 90), 8)
        eye(a, x, y, 37, 37, (10, 3), 8, .3, t, SNAIL[1], .06, 0, "#eafcff", seed=s)


def rocket_pack(a):
    oddball_bosses.rocket_back(a)


# Cinder: a small volcano that never stops
def cinder_hat(a):
    for x, y, r in ((146, 62, 20), (214, 60, 19), (180, 44, 26)):
        a.shape(ell(x, y, r, r * .9, 0, 1.2, int(r)), ("#eeeaf6", "#b7aecb"), (x + 5, y - 5, r * .9, r * .8), 7.5)
    cone = blob([(66, 258, 1), (98, 214), (124, 150), (138, 112, 1), (180, 104), (222, 112, 1), (238, 156), (262, 210), (294, 258, 1), (180, 270)], 1.6, 5)
    a.shape(cone, ROCK, (214, 190, 74, 94), 9)
    for p in ([(112, 218), (128, 232), (122, 250)], [(250, 214), (238, 230), (246, 246)]):
        a.brush(p, 5, "#5a4460", (.3, .2))
    lava = blob([(134, 108), (180, 96), (226, 108), (234, 144), (228, 172), (216, 156), (206, 158), (200, 206), (186, 210), (178, 160), (164, 156), (156, 184), (142, 184), (132, 148)], 1, 4)
    a.shape(lava, LAVA, (196, 120, 48, 46), 8)
    a.brush([(154, 118), (182, 110), (208, 118)], 6, "#fff0a8", (.2, .2))


# Wally: a wool hat with a bobble, knitted by the same aunt
def wally_hat(a):
    dome = blob([(86, 236), (94, 172), (132, 126), (180, 112), (230, 126), (266, 172), (274, 236), (180, 250)], 1.4, 4)
    a.shape(dome, KEY, (212, 168, 82, 78), 9, [([(60, 176), (300, 176), (300, 198), (60, 198)], "#ffffff")])
    a.shape(blob([(68, 236), (120, 222), (180, 216), (240, 222), (292, 236), (294, 264), (240, 254), (180, 248), (120, 254), (66, 264)], 1.2, 4), WOOL, (224, 226, 90, 30), 8.5)
    for x in range(92, 282, 24):
        a.brush([(x, 230 - (90 - abs(x - 180)) * .1), (x, 250 - (90 - abs(x - 180)) * .1)], 4, "#9fabc8", (.4, .4))
    a.shape(shag([(146, 92), (180, 68), (214, 90), (218, 118), (182, 134), (146, 118)], 8, 17, 3), WOOL, (194, 90, 32, 28), 8)


# Grim: moss on top, horns behind it, and stone wings
def grim_hat(a):
    a.shape(shag([(104, 246), (138, 222), (184, 214), (230, 222), (262, 244), (238, 264), (182, 256), (128, 266)], 9, 20, 4), LICHEN, (196, 230, 74, 22), 8)


def grim_crest(a):
    for pts, lit in (([(108, 238), (66, 200), (44, 142), (66, 92)], (76, 150, 28, 76)), ([(252, 238), (296, 200), (318, 142), (296, 90)], (308, 150, 28, 76))):
        a.shape(tube(pts, (25, 21, 15, 4)), HORN, lit, 9)
        for x, y in pts[1:3]:
            a.brush([(x - 14, y + 4), (x + 14, y - 6)], 5, "#80705a", (.3, .3))


def grim_pack(a):
    oddball_worlds.grim_back(a)


# Blorg: a second brain, and somewhere to look from
def blorg_hat(a):
    brain = blob([(80, 244), (62, 206), (78, 164), (114, 146), (142, 118), (182, 126), (222, 112), (254, 138), (284, 160), (298, 204), (280, 244), (180, 254)], 1.6, 6)
    a.shape(brain, BRAIN, (212, 172, 98, 66), 9)
    for p in ([(180, 130), (170, 158), (186, 184), (178, 222)], [(100, 170), (122, 178), (116, 206), (96, 212)], [(136, 142), (146, 168), (132, 188), (142, 214)],
              [(228, 138), (218, 164), (236, 182), (226, 214)], [(270, 178), (252, 188), (258, 212), (278, 216)]):
        a.brush(smooth(p, False), 7, FOLD, (.3, .3))
    a.shape(blob([(70, 236), (120, 224), (180, 220), (240, 224), (290, 236), (292, 264), (240, 254), (180, 250), (120, 254), (68, 264)], .8, 4), BRASS, (222, 232, 88, 20), 8.5)
    a.shape(ell(180, 236, 17, 16, 0, .6, 2), ("#7dffb0", "#2fae6c"), (184, 230, 12, 10), 6.5)


def blorg_crest(a):
    for p, s in (([(92, 246), (44, 214), (32, 158)], 3), ([(268, 246), (316, 214), (328, 158)], 4)):
        a.shape(tube(p, (13, 11, 10)), SLIME, (p[1][0] + 6, 200, 20, 50), 8)
        eye(a, p[2][0], p[2][1] - 8, 25, 25, (6, 3), 7, .25, 0, SLIME[1], 0, 0, "#fff7c4", 7, s)


def blorg_pack(a):
    oddball_worlds.blorg_back(a)


# Docker: off the boat, not off the site. Only the boss gets a hard hat
def docker_hat(a):
    top = blob([(56, 184), (82, 140), (134, 120), (190, 122), (250, 116), (296, 146), (304, 186), (262, 212), (180, 218), (98, 214)], 1.6, 5)
    a.shape(top, WOOL, (212, 146, 104, 50), 9)
    for p in ([(110, 196), (126, 172)], [(180, 200), (182, 172)], [(250, 194), (238, 170)]):
        a.brush(p, 5, "#9fabc8", (.5, .2))
    a.shape(blob([(82, 204), (130, 196), (180, 194), (230, 196), (278, 204), (282, 258, 1), (230, 252), (180, 250), (130, 252), (78, 258, 1)], .9, 4), NAVY, (222, 216, 80, 34), 8.5)
    x, y = 180, 222                                                        # an anchor on the band
    a.ink([(x, y - 14), (x, y + 15)], 6, "#ffd54a", closed=False, heavy=False)
    a.ink([(x - 9, y - 7), (x + 9, y - 7)], 5, "#ffd54a", closed=False, heavy=False)
    a.ink(smooth([(x - 16, y + 4), (x - 10, y + 13), (x, y + 16), (x + 10, y + 13), (x + 16, y + 4)], False), 6, "#ffd54a", closed=False, heavy=False)


# ---------- the people at the stops of the season map (eleven-godot/places.gd) ----------
# The physio: a cap with a cross, and a mirror to look important
def physio_hat(a):
    cap = blob([(84, 232, 1), (74, 150), (104, 116), (180, 104), (256, 116), (286, 150), (276, 232, 1), (180, 216)], 1.4, 4)
    a.shape(cap, WOOL, (212, 160, 92, 68), 9)
    a.fill(blob([(168, 128, 1), (192, 128, 1), (192, 186, 1), (168, 186, 1)], .4, 2), "#f0444c")
    a.fill(blob([(151, 145, 1), (209, 145, 1), (209, 169, 1), (151, 169, 1)], .4, 2), "#f0444c")
    a.shape(blob([(76, 228, 1), (180, 212), (284, 228, 1), (284, 256, 1), (180, 242), (76, 256, 1)], .8, 3), WOOL, (220, 224, 84, 18), 8)


# The seer: a turban, a jewel and a feather
def seer_hat(a):
    a.shape(blob([(196, 130), (206, 74), (244, 36), (262, 60), (250, 100), (214, 142)], 1.4, 4), ("#54c9b4", "#2f8f86"), (240, 70, 24, 50), 7.5)
    a.brush([(206, 128), (222, 88), (246, 54)], 5, "#1f6a66", (.3, .3))
    wrap = blob([(74, 236), (66, 180), (112, 132), (180, 116), (250, 132), (296, 180), (286, 236), (180, 256)], 1.8, 5)
    a.shape(wrap, ("#ffcf45", "#d9951f"), (214, 170, 94, 66), 9)
    for p in ([(84, 172), (150, 176), (204, 238)], [(116, 134), (190, 164), (252, 226)], [(276, 162), (216, 172), (150, 236)]):
        a.brush(smooth(p, False), 6, "#a86a12", (.3, .3))
    a.shape(ell(182, 190, 21, 25, 0, .8, 2), ("#f0574f", "#b8333d"), (188, 184, 14, 16), 7)
    a.dot(176, 180, 5, "#ffffff")


# Training ground: a sweatband
def training_hat(a):
    a.shape(blob([(74, 222), (120, 206), (180, 200), (240, 206), (288, 222), (290, 262), (240, 248), (180, 242), (120, 248), (72, 262)], 1.2, 4), WOOL, (220, 212, 90, 28), 8.5,
            [([(60, 219), (300, 219), (300, 231), (60, 231)], "#f0574f")])


# The coach: a flat cap that has seen every cup since the war
def coach_hat(a):
    a.shape(blob([(82, 236), (66, 188), (112, 148), (190, 134), (262, 152), (296, 196), (290, 238), (190, 246)], 1.8, 4), ("#a97f56", "#76543a"), (216, 176, 94, 50), 9)
    for p in ([(120, 154), (128, 196), (122, 236)], [(180, 138), (186, 190), (182, 238)], [(240, 148), (244, 192), (238, 238)], [(76, 190), (180, 182), (286, 192)]):
        a.brush(smooth(p, False), 4, "#5e402b", (.4, .4))
    a.shape(blob([(196, 234), (268, 226), (330, 246), (322, 266), (256, 262), (196, 262)], 1, 2), ("#8d6644", "#5e402b"), (270, 238, 60, 14), 8)
    a.shape(ell(186, 138, 11, 8), ("#8d6644", "#5e402b"), None, 6)


# The laboratory: hair that met the experiment, and goggles
def lab_hat(a):
    hair = shag([(84, 250), (58, 190), (90, 120), (146, 84), (214, 80), (272, 118), (304, 186), (278, 250), (180, 214)], 24, 44, 5)
    a.shape(hair, WOOL, (216, 150, 100, 80), 9)
    a.shape(blob([(74, 214, 1), (288, 214, 1), (288, 236, 1), (74, 236, 1)], .8, 2), ("#4b4660", "#2d283a"), None, 7)
    for x in (138, 222):
        a.shape(ell(x, 222, 34, 31, 0, 1, x), ("#dfe6f2", "#a3b0c8"), None, 8)
        a.shape(ell(x, 222, 21, 19), ("#7dffb0", "#2fae6c"), (x + 4, 217, 15, 12), 6)
        a.dot(x - 7, 214, 5, "#ffffff")


# The transfer market: a hat with a commission in it
def market_hat(a):
    a.shape(blob([(98, 236, 1), (92, 172), (108, 126), (150, 116), (180, 130), (214, 116), (254, 128), (270, 174), (264, 236, 1)], 1.6, 4), ("#5a6b8c", "#39465f"), (208, 166, 74, 62), 9)
    a.shape(blob([(96, 206, 1), (180, 214), (266, 206, 1), (266, 234, 1), (180, 242), (96, 234, 1)], .8, 2), ("#f0574f", "#b8333d"), None, 7)
    a.shape(blob([(38, 236), (110, 228), (180, 234), (250, 228), (324, 236), (306, 260), (180, 262), (56, 260)], 1.4, 3), ("#5a6b8c", "#39465f"), (214, 236, 120, 16), 9)
    a.shape(blob([(226, 158, 1), (258, 146, 1), (272, 196, 1), (240, 206, 1)], .8, 2), ("#a8e07e", "#6cae50"), None, 6)
    a.brush([(240, 172), (260, 166)], 5, "#2f6a34", (.6, .6))
    a.brush([(244, 186), (264, 180)], 5, "#2f6a34", (.6, .6))
