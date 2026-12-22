extends RefCounted
## Relics you unlock by playing: beat the boss of act 1 with a style and its first relic is
## yours to find in every run from then on, beat the boss of act 2 and the second one is too.
## Kept in the same file as the heat (run/heat.gd). Only main.gd loads it.
const Heat = preload("res://run/heat.gd")
const Relics = preload("res://run/relics.gd")
const Philosophies = preload("res://run/philosophies.gd")

static func _file() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(Heat.path)
	return cfg

static func _keep():
	var cfg := _file()
	cfg.set_value("relics", "opened", Relics.opened.map(func(id): return String(id)))
	cfg.save(Heat.path)

## What you have opened so far. seasons: the history. A season won before there were relics to
## unlock opens both of its style's.
static func load_relics(seasons := []):
	Relics.opened = []
	for id in _file().get_value("relics", "opened", []):
		if Relics.TABLE.has(StringName(id)):
			Relics.opened.append(StringName(id))
	var before := Relics.opened.size()
	for r in seasons:
		if r.end == "champions":
			for id in Relics.of_style(StringName(r.style)):
				if not id in Relics.opened:
					Relics.opened.append(id)
	if Relics.opened.size() > before:
		_keep()

## You beat the boss of an act (1 is the first) with this style. The relic that opened, or &"".
static func beat(style: StringName, act: int) -> StringName:
	for id in Relics.of_style(style):
		if Relics.locked(id) and Relics.find(id).boss <= act:
			Relics.opened.append(id)
			_keep()
			return id
	return &""

## The short lesson in the first match (lesson.gd): shown until it has been played or skipped.
static func taught() -> bool:
	return bool(_file().get_value("lesson", "done", false))

static func teach():
	var cfg := _file()
	cfg.set_value("lesson", "done", true)
	cfg.save(Heat.path)
