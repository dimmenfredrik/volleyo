extends SceneTree
## Render a gameplay frame to PNG: godot -s tests/shot.gd -- out.png [frames] [state]
func _initialize():
	var args = OS.get_cmdline_user_args()
	var out = args[0] if args.size() > 0 else "user://shot.png"
	var frames = int(args[1]) if args.size() > 1 else 90
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if args.size() > 2:
		main.state = args[2]
	for f in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
