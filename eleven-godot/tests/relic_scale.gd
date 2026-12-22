# The relic scale: how much is each relic worth? Run from the project directory with
#   godot --headless --path . --script res://tests/relic_scale.gd -- MATCHES FIRST_SEED relic [relic ...]
# Plays the same matches (team, style, opponent, ground, weather) with only that relic, and
# prints goals for and against and wins. "none" is the bare team to compare with. tools/relics/scale.py
# runs it for every relic at once and says which ones are too weak or too strong for their tier.
extends "res://tests/bot_run.gd"
const Phil = preload("res://run/philosophies.gd")
const Draft = preload("res://run/draft.gd")

func go():
	var args := OS.get_cmdline_user_args()
	var games := int(args[0])
	var first := int(args[1])
	opts = {"gold": "0.4"}
	for id in args.slice(2):
		var won := 0
		var sum := [0, 0]
		var squares := 0
		for seed in range(first, first + games):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			seed(seed)
			var pool: Array = Draft.outfield().duplicate()
			var squad := []
			for k in 4:
				squad.append(pool.pop_at(rng.randi() % pool.size()))
			squad.append(&"bucket")
			var styles: Array = Phil.TABLE.keys()
			var run = Run.new(seed, squad, styles[rng.randi() % styles.size()], 1)
			run.match_no = rng.randi_range(2, Run.LENGTH - 1)
			for k in run.match_no: # about the upgrades a team has by then
				run.add(squad[rng.randi() % 4], [&"speed", &"shot_power"][rng.randi() % 2], &"common")
			run.relics = [] if id == "none" else [StringName(id)]
			var score := match_for(run, seed, rng)
			won += 1 if score[0] > score[1] else 0
			sum[0] += score[0]
			sum[1] += score[1]
			squares += (score[0] - score[1]) * (score[0] - score[1])
		print("SCALE %s %d %d %d %d %d" % [id, games, won, sum[0], sum[1], squares])
	print("Fired: ", relic_fires)
	quit()
