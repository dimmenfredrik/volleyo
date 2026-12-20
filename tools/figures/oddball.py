"""Writes the Oddballs look: every SVG part and rig.json.
    python tools/figures/oddball.py [name,name]
Shared drawing helpers are in oddball_lib.py, the characters in oddball_home.py and oddball_away.py.
"""
import json
import os
import sys

import oddball_away
import oddball_home
from oddball_lib import Art, blob, ell

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eleven-godot", "looks", "oddball")


def rig(scale, neck, sn, sf, hn, hf, elbow, knee, sole, flap=None):
    r = {"scale": scale, "neck": neck, "shoulder_near": sn, "shoulder_far": sf, "hip_near": hn, "hip_far": hf,
         "elbow": [60, elbow], "knee": [60, knee], "sole": sole}
    if flap is not None:
        r["back_flap"] = flap
    return r


RIG = {
    "gull": rig(.95, [122, 90], [82, 102], [160, 102], [100, 178], [142, 178], 52, 50, 86, .3),
    "troll": rig(1.0, [124, 78], [44, 82], [200, 82], [78, 180], [162, 180], 66, 47, 84, .3),
    "inky": rig(.95, [120, 90], [86, 102], [154, 102], [102, 178], [138, 178], 46, 48, 84, .5),
    "king": rig(.94, [120, 102], [68, 122], [172, 122], [90, 180], [152, 180], 46, 46, 84, .35),
    "bucket": rig(.98, [120, 84], [70, 98], [170, 98], [94, 178], [146, 178], 50, 49, 86),
    "skull": rig(.95, [120, 66], [76, 74], [166, 74], [102, 180], [140, 180], 62, 58, 96),
    "hound": rig(1.0, [120, 74], [78, 82], [162, 82], [96, 180], [144, 180], 58, 44, 78, .6),
    "moth": rig(.91, [120, 92], [88, 104], [154, 104], [104, 176], [138, 176], 50, 54, 86, 1.0),
    "chilli": rig(.91, [120, 92], [84, 102], [158, 102], [100, 176], [142, 176], 46, 50, 84),
    "yeti": rig(1.0, [124, 70], [44, 84], [196, 84], [82, 180], [158, 180], 62, 46, 86),
}


# The blue team hat: where the middle of its cuff sits on the head, size, tilt, and 1 if it goes behind the head.
HATS = {"gull": [166, 74, .95, .06, 0], "troll": [180, 92, 1.45, 0, 1], "inky": [152, 76, 1.2, .05, 0],
        "king": [176, 98, 1.35, 0, 1], "bucket": [182, 84, 1.12, -.04, 0]}
for name, at in HATS.items():
    RIG[name]["hat"] = at


def hat(a):
    blue = ("#2f8fff", "#1a5fd6")
    a.shape(ell(120, 30, 23, 22, 0, 1.6, 3), ("#ffffff", "#c3d6f2"), (126, 24, 20, 18))
    a.shape(blob([(44, 140), (50, 92), (80, 58), (120, 47), (162, 58), (190, 92), (197, 140), (120, 152)], 1.2, 5), blue, (138, 100, 66, 70))
    a.shape(blob([(32, 134), (76, 128), (120, 127), (166, 128), (208, 134), (211, 152), (206, 169), (120, 176), (34, 169), (29, 152)], 1.2, 8),
            ("#d6ecff", "#93c3f5"), (136, 146, 84, 40))
    for x in (64, 92, 120, 148, 176):
        a.ink([(x, 139), (x - 1, 164)], 4.5, closed=False, heavy=False)


def main():
    only = sys.argv[1].split(",") if len(sys.argv) > 1 else list(RIG)
    os.makedirs(OUT, exist_ok=True)
    for who in only:
        mod = oddball_home if hasattr(oddball_home, who + "_head") else oddball_away
        for mood in ("head", "blink", "yell", "hurt"):
            a = Art("head")
            getattr(mod, who + "_head")(a, mood)
            a.save("%s/%s_%s.svg" % (OUT, who, mood))
        for part in ("torso", "arm", "hand", "thigh", "foot", "back"):
            draw = getattr(mod, "%s_%s" % (who, part), None)
            if draw:
                a = Art(part)
                draw(a)
                a.save("%s/%s_%s.svg" % (OUT, who, part))
    a = Art("hat")
    hat(a)
    a.save(OUT + "/hat.svg")
    with open(OUT + "/rig.json", "w", encoding="utf-8", newline="\n") as f:
        f.write("{\n" + ",\n".join(' "%s": %s' % (k, json.dumps(v)) for k, v in RIG.items()) + "\n}\n")


main()
