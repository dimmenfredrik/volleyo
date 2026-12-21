extends SceneTree
var game
var frame := 0
var stats := {"fps": [], "proc": [], "draws": [], "objs": [], "prims": []}
func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
func _process(dt):
	frame += 1
	if frame == 5:
		game.title.visible = false
		game.select.visible = false
		game.begin()
	if frame > 120 and frame < 720:
		stats.fps.append(Performance.get_monitor(Performance.TIME_FPS))
		stats.proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
		stats.draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		stats.objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		stats.prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if frame == 720:
		for k in stats:
			var a: Array = stats[k]
			var total := 0.0
			for v in a: total += v
			print(k, ": avg %.1f  max %.1f" % [total / a.size(), a.max()])
		print("state ", game.state, " video ", RenderingServer.get_video_adapter_name())
		quit()
	return false
