"""Draws the "Brawlers" look: all SVG parts and rig.json.   python tools/figures/brawl.py [name ...]"""
import json
import sys
from pathlib import Path

import brawl_body
import brawl_heads_away
import brawl_heads_home

OUT = Path(__file__).resolve().parents[2] / "eleven-godot" / "looks" / "brawl"
NAMES = ["gull", "troll", "inky", "king", "bucket", "skull", "hound", "moth", "chilli", "yeti"]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for who in sys.argv[1:] or NAMES:
        head = getattr(brawl_heads_home, who, None) or getattr(brawl_heads_away, who)
        for mood in ("", "blink", "yell", "hurt"):
            (OUT / f"{who}_{mood or 'head'}.svg").write_text(head(mood).shrink(brawl_body.HEAD[who], 180, 310).svg(), encoding="utf-8", newline="\n")
        for part, art in brawl_body.parts(who).items():
            (OUT / f"{who}_{part}.svg").write_text(art.svg(), encoding="utf-8", newline="\n")
    (OUT / "rig.json").write_text(json.dumps(brawl_body.RIG, indent="\t") + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
