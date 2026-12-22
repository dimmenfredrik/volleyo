"""Writes the Oddballs look: every SVG part and rig.json.
    python tools/figures/oddball.py [name,name]
Shared drawing helpers are in oddball_lib.py, the characters in oddball_home.py, oddball_away.py,
oddball_more.py, oddball_bosses.py and oddball_worlds.py. What a boss dresses the team in is in
oddball_gear.py, and comes out as gear_<boss>_hat.svg, _crest and _pack.
"""
import json
import os
import sys

import oddball_away
import oddball_bosses
import oddball_gear
import oddball_home
import oddball_more
import oddball_worlds
from oddball_lib import Art

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eleven-godot", "looks", "oddball")


def rig(scale, neck, sn, sf, hn, hf, elbow, knee, sole, flap=None, back_at=None):
    r = {"scale": scale, "neck": neck, "shoulder_near": sn, "shoulder_far": sf, "hip_near": hn, "hip_far": hf,
         "elbow": [60, elbow], "knee": [60, knee], "sole": sole}
    if flap is not None:
        r["back_flap"] = flap
    if back_at is not None:
        r["back_at"] = back_at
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
    "chameleon": rig(.93, [120, 74], [78, 82], [162, 82], [96, 180], [144, 180], 52, 46, 82, .5),
    "platypus": rig(.92, [120, 72], [74, 82], [166, 82], [96, 180], [144, 180], 52, 44, 82, .4),
    "docker": rig(1.02, [122, 88], [52, 100], [190, 100], [92, 180], [150, 180], 56, 50, 86, .3),
    "spike": rig(.95, [120, 100], [70, 100], [170, 100], [92, 178], [148, 178], 50, 49, 86),
    "rocket": rig(.92, [126, 92], [76, 98], [164, 98], [92, 178], [148, 178], 50, 49, 86, .1, [16, 110]),
    "cinder": rig(.95, [120, 98], [64, 100], [176, 100], [92, 178], [148, 178], 50, 49, 86),
    "wally": rig(.95, [120, 98], [58, 100], [182, 100], [90, 178], [150, 178], 50, 49, 86),
    "bandit": rig(.90, [122, 94], [78, 98], [162, 98], [94, 178], [146, 178], 50, 49, 86, .5),
    "zorb": rig(.93, [120, 96], [72, 100], [168, 100], [92, 178], [148, 178], 50, 49, 86, .05),
    "blorg": rig(1.0, [120, 96], [66, 100], [174, 100], [92, 178], [148, 178], 50, 49, 86, .05),
    "grim": rig(1.02, [120, 96], [58, 100], [182, 100], [90, 178], [150, 178], 50, 49, 86, .12),
}


def main():
    only = sys.argv[1].split(",") if len(sys.argv) > 1 else list(RIG)
    os.makedirs(OUT, exist_ok=True)
    for who in only:
        mod = next(x for x in (oddball_home, oddball_away, oddball_more, oddball_bosses, oddball_worlds) if hasattr(x, who + "_head"))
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
        for part in ("hat", "crest", "pack"):
            draw = getattr(oddball_gear, "%s_%s" % (who, part), None)
            if draw:
                a = Art(part)
                draw(a)
                a.save("%s/gear_%s_%s.svg" % (OUT, who, part))
    with open(OUT + "/rig.json", "w", encoding="utf-8", newline="\n") as f:
        f.write("{\n" + ",\n".join(' "%s": %s' % (k, json.dumps(v)) for k, v in RIG.items()) + "\n}\n")


main()
