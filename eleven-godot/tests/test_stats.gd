# Run from the project directory with godot --headless -s tests/test_stats.gd
# The softcap: full value early, less and less after, never nothing, never broken numbers.
extends SceneTree
const Stats = preload("res://run/stats.gd")
const Roster = preload("res://characters/roster.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL  ", description)
	else:
		print("PASS  ", description)

func _initialize() -> void:
	var full := true
	var shrinking := true
	var worth := true
	var sane := true
	for stat in Stats.STATS:
		var s: Dictionary = Stats.STATS[stat]
		var knee_steps := int(round(s.knee / s.step))
		full = full and is_equal_approx(Stats.effective(stat, s.step * knee_steps), s.step * knee_steps)
		var last := INF
		for n in range(knee_steps + 1, 40):
			var gain := Stats.effective(stat, s.step * n) - Stats.effective(stat, s.step * (n - 1))
			shrinking = shrinking and gain < last + 1e-6
			worth = worth and (n > 20 or gain > s.step * .2)
			last = gain
		for n in 200:
			var v := Stats.value(stat, 5.0, s.step * n * 4)
			sane = sane and is_finite(v) and v > 0
	check(full, "The first three Commons count in full")
	check(shrinking, "Every further upgrade is worth less than the one before")
	check(worth, "Up to 20 upgrades, each still gives at least a fifth of a fresh one")
	check(sane, "Even 800 upgrades give a finite, positive number")
	var cd := Stats.value(&"cooldown", 5.0, 100.0)
	check(cd >= 1.5 and cd < 5.0, "Cooldowns never go below 1.5 s (%.2f s)" % cd)
	check(Stats.value(&"speed", 9.0, 100.0) <= 9.0 * 1.6, "Running speed stops at 1.6 times base")
	var p := Stats.preview(&"speed", 9.0, .10, &"rare")
	check(is_equal_approx(p.x, 9.9) and p.y > p.x and p.y < 9.0 * 1.2, "The card shows the real number before and after (%.2f -> %.2f m/s)" % [p.x, p.y])
	check(Stats.eligible(&"keeping", Roster.find(&"yeti")) and not Stats.eligible(&"keeping", Roster.find(&"gull"))
		and not Stats.eligible(&"cooldown", Roster.find(&"bucket")) and Stats.eligible(&"strength", Roster.find(&"bucket")),
		"Keeper upgrades go to keepers, special upgrades to those with a special")
	print("")
	print("Commons in a row on one stat (Gull: speed 9.0 m/s, cooldown 5.0 s; shot 43 m/s at full charge):")
	print("   n | speed raw -> real |   m/s | cooldown s | shot m/s")
	for n in [1, 3, 5, 10, 20]:
		var raw: float = Stats.STATS[&"speed"].step * n
		print("  %2d |   +%3d%% -> +%4.1f%% | %5.2f | %10.2f | %8.1f" % [n, round(raw * 100), Stats.effective(&"speed", raw) * 100,
			Stats.value(&"speed", 9.0, raw), Stats.value(&"cooldown", 5.0, Stats.STATS[&"cooldown"].step * n),
			Stats.value(&"shot_power", 43.0, Stats.STATS[&"shot_power"].step * n)])
	if failed == 0:
		print("ALL PASSED")
	quit(failed)
