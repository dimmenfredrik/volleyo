extends RefCounted
## Every run you have finished, newest first, kept on this PC: the squad, the style, each
## result, how it ended, the lives left, the route on the map and the biggest upgrades. The seed is there too, so a run can be
## played again or shared. The run bot can write the same lines.
const Upgrades = preload("res://run/upgrades.gd")
const Stats = preload("res://run/stats.gd")
const Roster = preload("res://characters/roster.gd")

const KEEP := 60
static var path := "user://history.json"

## One run as a line in the history.
static func entry(run, end: String) -> Dictionary:
	var best := []
	for key in run.raw:
		var parts: PackedStringArray = String(key).split("|")
		best.append({"id": parts[0], "stat": parts[1], "raw": float(run.raw[key])})
	best.sort_custom(func(a, b): return a.raw > b.raw)
	return {
		"when": Time.get_datetime_string_from_system(false, true),
		"seed": run.seed,
		"style": String(run.style),
		"mode": run.mode,
		"format": run.format,
		"heat": run.heat,
		"solo": run.solo,
		"squad": run.squad.map(func(id): return String(id)),
		"results": run.results.duplicate(true),
		"foes": run.foes.duplicate(),
		"end": end,
		"relics": run.relics.map(func(id): return String(id)),
		"lives": run.lives() if run.solo else -1, # left at the end, see Run.lives()
		"lives_max": run.lives_max() if run.solo else -1,
		"route": run.route_kinds(), # the kind of every map node walked through, see run/map.gd
		"upgrades": best.slice(0, 4),
	}

static func all() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Array else []

static func record(run, end: String) -> Dictionary:
	var line := entry(run, end)
	var list := all()
	list.push_front(line)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(list.slice(0, KEEP), "\t"))
	return line

## True before the very first run has been played to the end.
static func empty() -> bool:
	return all().is_empty()

## "Gull +12 % movement speed" for one of the upgrades in a line.
static func upgrade_text(u: Dictionary) -> String:
	var name: String = Roster.find(StringName(u.id)).display_name
	return "%s %s%d %% %s" % [name, "+" if u.raw >= 0 else "", roundi(u.raw * 100), String(Stats.STATS[StringName(u.stat)].name).to_lower()]
