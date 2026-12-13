extends SceneTree
## A still of the level screen while choosing, with drawing options (as
## tools/perf.gd), to compare looks. Run: godot --path . --script
## res://tools/quality_shot.gd -- level=1 seed=7 out=/abs/x.png q.shadows=0
func _init():
	var View := load("res://world/level_view.gd")
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.trim_prefix("out=")
		elif a.begins_with("gl."):
			(load("res://world/scene_view.gd") as GDScript).get("gl")[a.get_slice("=", 0).trim_prefix("gl.")] = float(a.get_slice("=", 1))
		elif a.begins_with("q."):
			var key := a.get_slice("=", 0).trim_prefix("q.")
			var val := a.get_slice("=", 1)
			if key == "atlas": RenderingServer.directional_shadow_atlas_set_size(int(val), true)
			elif key == "soft": RenderingServer.directional_soft_shadow_filter_set_quality(int(val))
			elif key in ["scale", "refl_scale", "shadow_distance"]: View.quality[key] = float(val)
			elif key == "shadows": View.quality[key] = val == "1"
			else: View.quality[key] = int(val)
	var s = load("res://game/level_screen.tscn").instantiate()
	root.add_child(s)
	for i in 120: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()
