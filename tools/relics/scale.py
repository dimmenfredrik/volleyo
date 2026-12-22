"""Weighs every relic: plays the same matches with and without it, many at a time.

    python tools/relics/scale.py GODOT [matches=400] [relic ...]      (from the repo root)

Worth is goals a match better than the bare team. A relic outside the range of its tier is marked.
"""
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eleven-godot")
RANGE = {"common": (.1, .9), "rare": (.5, 1.6), "boss": (.7, 2.2)}
OUTSIDE = {"rabbit_foot", "spare_kit", "rusty_trophy", "first_aid"}  # work between matches: the season bot tests them
CHUNK = 50

godot = sys.argv[1]
rest = sys.argv[2:]
games = int(rest.pop(0)) if rest and rest[0].isdigit() else 400
src = open(os.path.join(GAME, "run", "relics.gd"), encoding="utf-8").read().split("static var opened")[0]
tier = {}
for part in re.split(r"\n\t&\"", src)[1:]:
    m = re.search(r'"rarity": &"(\w+)"', part)
    tier[part.split('"')[0]] = m.group(1) if m else "common"
ids = ["none"] + (rest or [i for i in tier if i not in OUTSIDE])


def weigh(job):
    out = subprocess.run([godot, "--headless", "--path", GAME, "--script", "res://tests/relic_scale.gd", "--",
                          str(CHUNK), str(job[1]), job[0]], capture_output=True, text=True, encoding="utf-8", errors="replace").stdout
    if "SCRIPT ERROR" in out:
        print(out[:1500])
    return [int(x) for x in re.search(r"SCALE \S+ (.*)", out).group(1).split()], job[0]


total = {i: [0] * 5 for i in ids}
with ThreadPoolExecutor(max(2, (os.cpu_count() or 8) - 8)) as pool:
    for row, who in pool.map(weigh, [(i, 5000 + k) for i in ids for k in range(0, games * (3 if i == "none" else 1), CHUNK)]):
        total[who] = [a + b for a, b in zip(total[who], row)]
mean = {i: (t[2] - t[3]) / t[0] for i, t in total.items()}
error = {i: (max(0, t[4] / t[0] - mean[i] ** 2) / t[0]) ** .5 for i, t in total.items()}
n = total["none"]
print("bare team: %d matches, won %.0f %%, %.1f-%.1f" % (n[0], 100 * n[1] / n[0], n[2] / n[0], n[3] / n[0]))
for i in sorted(ids[1:], key=lambda i: -mean[i]):
    t, worth = total[i], mean[i] - mean["none"]
    gain = 100 * (t[1] / t[0] - n[1] / n[0])  # the clock wins matches without goals
    lo, hi = RANGE[tier[i]]
    print("%-16s %-6s %+.2f goals (+-%.2f)  won %.0f %%  %s" % (i, tier[i], worth, (error[i] ** 2 + error["none"] ** 2) ** .5, 100 * t[1] / t[0],
          "WEAK" if worth < lo and gain < 4 else ("STRONG" if worth > hi else "")))
