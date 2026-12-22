extends RefCounted
## Your club: what a won season leaves behind for good. Every cup counts, and each time you win
## you sign one of the leaders you beat on the way. They are in every draft from then on.
## Kept on this PC in the same file as the heat you have opened. Only main.gd loads it, so tests
## and the run bot always play with the plain cast.
const Heat = preload("res://run/heat.gd")
const Roster = preload("res://characters/roster.gd")
const Opponents = preload("res://run/opponents.gd")
const History = preload("res://run/history.gd")
const Venues = preload("res://run/venues.gd")

## Who lives on the ground of the last act, signed like a boss.
const LOCALS := {&"city": &"bandit", &"moon": &"zorb"}

static func _open() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(Heat.path)
	return cfg

static func load_members():
	Roster.signed = []
	for id in _open().get_value("club", "members", []):
		if Roster.BOSSES.has(StringName(id)):
			Roster.signed.append(StringName(id))

## Cups won. Seasons won before the club existed count too.
static func cups() -> int:
	return maxi(int(_open().get_value("club", "cups", 0)), History.all().filter(func(r): return r.end == "champions").size())

## Another cup. Call after the season is in the history. Returns how many you have now.
static func lift() -> int:
	var cfg := _open()
	var n := maxi(int(cfg.get_value("club", "cups", 0)) + 1, cups())
	cfg.set_value("club", "cups", n)
	cfg.save(Heat.path)
	return n

static func sign_up(id: StringName, keep := true):
	if id in Roster.signed:
		return
	Roster.signed.append(id)
	if keep:
		var cfg := _open()
		cfg.set_value("club", "members", Roster.signed.map(func(k): return String(k)))
		cfg.save(Heat.path)

## The leaders this season led you past that are not in the club yet: [id, match number].
static func beaten(run) -> Array:
	var out := []
	for n in range(1, run.LENGTH + 1):
		var who: StringName = Opponents.pick(run.seed, n).get("leader", &"")
		if n == run.LENGTH - 1:
			who = LOCALS.get(Venues.act_ground(run.seed, 2), &"")
		if who != &"" and not who in Roster.signed:
			out.append([who, n])
	return out
