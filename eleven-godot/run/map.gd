extends RefCounted
## The season map of a solo run, like the map in Slay the Spire: floors from the warm-up at
## the bottom to the boss of act 3 at the top, with paths that split and merge. Three acts, each with
## its boss at the top; map_screen.gd shows one act at a time. Worked out from the
## seed alone (same seed, same map). Heat only turns some matches into tough ones.
##
## An act is always match and stop three times, chest, boss, with a physio instead of the chest
## before the boss of act 3. A stop is a village, a mystery tent or a physio. Every path meets at the
## boss and starts afresh from there, so every route plays the same number of matches.
##
## The final is one more floor above the last boss. The screen never shows it: you walk there by
## winning, and then the gulls come (invasion.gd).
##
## Paths are drawn as in Slay the Spire: seven columns, six walks from the bottom up, each
## step one column left, straight or right, never crossing a line already drawn.
const Draft = preload("res://run/draft.gd")

const COLS := 7
const PATHS := 6
const STOPS := {&"village": .42, &"tent": .4, &"physio": .18}
const ELITE := .16 # chance a match node away from the warm-up is a tough match
const ELITE_HEAT := .07 # more for every level of Heat
const BURN_HEAT := 3 # from this Heat one tough match is burning

## What each floor holds, bottom first, for a season of `length` matches with
## a boss every `act` matches.
static func plan(length: int, act: int) -> Array:
	var out := []
	for n in range(1, length + 1):
		if n == length:
			out.append(&"final")
		elif n == length - 1:
			out += [&"physio", &"boss"]
		elif n % act == 0:
			out += [&"chest", &"boss"]
		else:
			out += [&"match", &"stop"]
	return out

## The match number each floor plays (0 for a floor without a match).
static func match_rows(rows: Array) -> Array:
	var out := []
	var n := 0
	for kind in rows:
		if kind in [&"match", &"boss", &"final"]:
			n += 1
			out.append(n)
		else:
			out.append(0)
	return out

static func is_match(kind: StringName) -> bool:
	return kind in [&"match", &"elite", &"boss", &"final"]

## Two lines between the same two floors cross when they swap sides.
static func crosses(a: Array, b: Array) -> bool:
	return (a[0] < b[0] and a[1] > b[1]) or (a[0] > b[0] and a[1] < b[1])

## The whole map: {"rows": [[node ids per floor]], "nodes": [node], "plan": [floor kinds]}.
## A node: id, row, col, kind, next and prev (ids), match (number, 0 for none), burning,
## and a small seeded nudge so the map looks drawn by hand.
static func make(seed: int, heat: int, length: int, act: int) -> Dictionary:
	var rows := plan(length, act)
	var numbers := match_rows(rows)
	var dice := Draft.dice(seed, "map")
	var nodes := []
	var at := {} # Vector2i(row, col) -> id
	var row_ids := []
	for r in rows.size():
		row_ids.append([])
	var add := func(r: int, c: int) -> int:
		var key := Vector2i(r, c)
		if not at.has(key):
			at[key] = nodes.size()
			nodes.append({"id": nodes.size(), "row": r, "col": c, "kind": rows[r], "next": [], "prev": [],
				"match": numbers[r], "burning": false})
			row_ids[r].append(at[key])
		return at[key]
	var link := func(a: int, b: int):
		if not b in nodes[a].next:
			nodes[a].next.append(b)
			nodes[b].prev.append(a)
	# Cut the floors into stretches between the floors every path meets at (the bosses, the final).
	var single := []
	for r in rows.size():
		if rows[r] in [&"boss", &"final"]:
			single.append(r)
	var from := 0
	for meet in single:
		var hub: int = -1 if from == 0 else at[Vector2i(from - 1, COLS / 2)]
		if meet == from: # the final, straight after the last boss
			link.call(hub, add.call(meet, COLS / 2))
			from = meet + 1
			continue
		var lines := {} # row -> [[col, col]] drawn from that row up
		var first := -1
		for p in PATHS:
			var c := dice.randi_range(0, COLS - 1)
			if p == 1:
				while c == first:
					c = dice.randi_range(0, COLS - 1)
			first = c if p == 0 else first
			var id: int = add.call(from, c)
			if hub >= 0:
				link.call(hub, id)
			for r in range(from, meet - 1):
				var options := []
				for d in [-1, 0, 1]:
					var to: int = c + d
					if to < 0 or to >= COLS:
						continue
					if lines.get(r, []).any(func(l): return crosses(l, [c, to])):
						continue
					options.append(to)
				var to: int = options[dice.randi() % options.size()]
				lines[r] = lines.get(r, []) + [[c, to]]
				var next: int = add.call(r + 1, to)
				link.call(at[Vector2i(r, c)], next)
				c = to
		var top: int = add.call(meet, COLS / 2)
		for id in row_ids[meet - 1]:
			link.call(id, top)
		from = meet + 1
	for r in rows.size():
		row_ids[r].sort_custom(func(a, b): return nodes[a].col < nodes[b].col)
	# What stands on each node. The rolls do not depend on Heat, so Heat only adds tough matches.
	var kinds := Draft.dice(seed, "map_kinds")
	var tough := Draft.dice(seed, "map_elites")
	var chance := ELITE + ELITE_HEAT * clampi(heat, 0, 5)
	for r in rows.size():
		for id in row_ids[r]:
			var n: Dictionary = nodes[id]
			n.nudge = Vector2(kinds.randf_range(-16, 16), kinds.randf_range(-11, 11))
			var roll := kinds.randf()
			var hard := tough.randf()
			if rows[r] == &"stop":
				var parents_have := []
				for p in n.prev:
					for sib in nodes[p].next:
						if nodes[sib].kind != &"stop":
							parents_have.append(nodes[sib].kind)
				n.kind = pick_stop(roll, parents_have)
			elif rows[r] == &"match" and r > 0 and hard < chance:
				n.kind = &"elite"
	# Every match floor keeps at least one plain match, so there is always a gentler way.
	for r in rows.size():
		if rows[r] == &"match" and row_ids[r].all(func(id): return nodes[id].kind == &"elite"):
			nodes[row_ids[r][0]].kind = &"match"
	var elites := nodes.filter(func(n): return n.kind == &"elite")
	if elites.is_empty(): # one tough match on every map, in the second half of the season
		for r in range(rows.size() - 1, 0, -1):
			if rows[r] == &"match" and row_ids[r].size() > 1:
				nodes[row_ids[r][-1]].kind = &"elite"
				elites = [nodes[row_ids[r][-1]]]
				break
	if heat >= BURN_HEAT and not elites.is_empty():
		var fire := Draft.dice(seed, "map_fire")
		var late := elites.filter(func(n): return n.match > act)
		var pool: Array = late if not late.is_empty() else elites
		pool[fire.randi() % pool.size()].burning = true
	return {"rows": row_ids, "nodes": nodes, "plan": rows}

## A stop that is not the same as a sibling's when that can be helped.
static func pick_stop(roll: float, avoid: Array) -> StringName:
	var order := STOPS.keys()
	var sum := 0.0
	var first := &""
	for k in order:
		sum += STOPS[k]
		if roll <= sum or k == order[-1]:
			first = k
			break
	if not first in avoid:
		return first
	for k in order:
		if not k in avoid:
			return k
	return first

## Every node you can still reach from this one, itself included.
static func ahead(map: Dictionary, id: int) -> Dictionary:
	var seen := {id: true}
	var todo := [id]
	while not todo.is_empty():
		var n: int = todo.pop_back()
		for k in map.nodes[n].next:
			if not seen.has(k):
				seen[k] = true
				todo.append(k)
	return seen

## Every route from the bottom to the final, as lists of node ids. For tests.
static func routes(map: Dictionary) -> Array:
	var out := []
	var walk := func(self_ref: Callable, id: int, so_far: Array):
		var here := so_far + [id]
		if map.nodes[id].next.is_empty():
			out.append(here)
			return
		for k in map.nodes[id].next:
			self_ref.call(self_ref, k, here)
	for id in map.rows[0]:
		walk.call(walk, id, [])
	return out
