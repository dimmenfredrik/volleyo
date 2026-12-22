extends RefCounted
## The season you are in the middle of, kept on this PC so you can close the game and go on
## later. Written between matches and at every stop on the map. A match itself is never saved:
## leave in the middle of one and you play it again from kick-off.
const Run = preload("res://run/run.gd")

const VERSION := 3 # raise it when an old save would no longer fit the rules
const SKIP := ["_map", "_map_key"] # worked out from the seed again
static var path := "user://season.sav"
static var testing := false # a test may switch saving on, with a path of its own

## stage: what comes next. "next": whatever after_upgrade() in main.gd finds, "upgrade": the
## upgrade after a match, "life": on after a loss, "room": the stop on the map you stand on.
static func write(run, stage: String) -> void:
	var vars := {}
	for prop in run.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not prop.name in SKIP:
			vars[prop.name] = run.get(prop.name)
	# Beside it first, then in its place, so a crash halfway never costs you the season.
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not f:
		return
	f.store_var({"version": VERSION, "stage": stage, "run": vars})
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".new"), ProjectSettings.globalize_path(path))

## {"run": the run, "stage": ...}, or {} when there is nothing (that fits) to go on with.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 8:
		return {}
	var data = f.get_var()
	if not data is Dictionary or data.get("version") != VERSION or not data.get("run") is Dictionary:
		return {}
	var run = Run.new()
	for key in data.run:
		if key in run:
			run.set(key, data.run[key])
	return {"run": run, "stage": String(data.get("stage", "next"))}

static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## "Match 3 of 12. 2 lives left."
static func line(run) -> String:
	var out := "Match %d of %d." % [run.match_no, Run.LENGTH]
	if run.solo:
		out += " %d %s left." % [run.lives(), "life" if run.lives() == 1 else "lives"]
	return out
