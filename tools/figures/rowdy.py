"""Draws the Rowdies look: python rowdy.py [name ...]
Writes the SVG parts and rig.json to eleven-godot/looks/rowdy. Shapes live in rowdy_bodies.py and rowdy_heads.py."""
import json
import os
import sys

from rowdy_bodies import BODIES, RIG
from rowdy_heads import HEADS

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eleven-godot", "looks", "rowdy")


def main():
    os.makedirs(OUT, exist_ok=True)
    for who in sys.argv[1:] or BODIES:
        parts = BODIES[who]()
        for state in ("head", "blink", "yell", "hurt"):
            parts[state] = HEADS[who](state)
        for part, a in parts.items():
            a.save(os.path.join(OUT, "%s_%s.svg" % (who, part)))
        print(who, len(parts))
    with open(os.path.join(OUT, "rig.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(RIG, f, indent=1)


if __name__ == "__main__":
    main()
