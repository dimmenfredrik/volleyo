extends SceneTree
## Line up all ten figures for a close look: godot -s tests/cast_sheet.gd -- out.png
func _initialize():
	var out = OS.get_cmdline_user_args()[0]
	var team = int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	var w = Node3D.new()
	root.add_child(w)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8f98a3")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9dcf0")
	env.environment.ambient_light_energy = 0.75
	w.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.55, 0)
	sun.light_energy = 1.05
	w.add_child(sun)
	for i in range(team * 5, team * 5 + 5):
		var f = load("res://figure.gd").new()
		f.setup(i, team)
		w.add_child(f)
		f.position = Vector3((i % 5 - 2) * 4.2, 0, 0)
		f.rig.rotation.x = 0
		f.pose(Vector2.ZERO, 0, 0, 0, 0, i == 0, 0.3)
		f.body.rotation.y = 0.3
	var cam = Camera3D.new()
	w.add_child(cam)
	cam.fov = 40
	cam.position = Vector3(0, 4.5, 17)
	cam.look_at(Vector3(0, 2.3, 0))
	for k in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
