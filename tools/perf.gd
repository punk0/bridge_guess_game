extends SceneTree
## Where a level's frame time goes: the simulation (GDScript) against the
## drawing, frame by frame through one test, without the frame-rate cap.
## Run: godot --path . --script res://tools/perf.gd -- level=1 seed=7 pick=2 auto
##   (the level screen's own arguments; add `2d` for the flat drawing)

var screen: Node
var rows := []          # [state, fast, sim us, frame us, gpu ms, cpu render ms]
var last := 0
var _pre := 0
var _post := 0
var _seg := [0.0, 0.0, 0.0]   # process -> pre draw, pre -> post draw, post draw -> next process
var _segn := 0


func _init() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	# Drawing options: q.scale=0.6 q.msaa=0 q.refl_scale=0.5 q.refl_msaa=0
	# q.shadows=0 q.atlas=2048 q.soft=0
	var View := load("res://world/level_view.gd")
	# native=0: the GDScript physics instead of the C++.
	if "native=0" in OS.get_cmdline_user_args():
		(load("res://sim/bridge_sim.gd") as GDScript).set("use_native", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("q."):
			var key := a.get_slice("=", 0).trim_prefix("q.")
			var val := a.get_slice("=", 1)
			if key == "atlas":
				RenderingServer.directional_shadow_atlas_set_size(int(val), true)
			elif key == "soft":
				RenderingServer.directional_soft_shadow_filter_set_quality(int(val))
			elif key in ["scale", "refl_scale", "shadow_distance"]:
				View.quality[key] = float(val)
			elif key == "shadows":
				View.quality[key] = val == "1"
			else:
				View.quality[key] = int(val)
	screen = load("res://game/level_screen.tscn").instantiate()
	root.add_child(screen)
	if "gpu" in OS.get_cmdline_user_args():
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	process_frame.connect(_tick)
	RenderingServer.frame_pre_draw.connect(func(): _pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): _post = Time.get_ticks_usec())
	last = Time.get_ticks_usec()


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var frame := now - last
	if _pre > last and _post > _pre and screen != null and screen.state != "choose":
		_seg[0] += _pre - last; _seg[1] += _post - _pre; _seg[2] += now - _post; _segn += 1
	last = now
	# `stop`: after 200 frames of test, the screen stops updating; how fast is
	# a frame then?
	if "stop" in OS.get_cmdline_user_args() and rows.size() == 200:
		screen.set_process(false)
		_stop_t = now
	if _stop_t > 0 and rows.size() == 500:
		print("with the screen stopped: %.2f ms a frame" % ((now - _stop_t) / 300.0 / 1000.0))
		quit()
	if rows.size() == 60 and "count" in OS.get_cmdline_user_args():
		_hook(root)
	if rows.is_empty() and "gpu" in OS.get_cmdline_user_args():
		# The SubViewports exist now: measure them too.
		for st in screen.strips:
			for c in st.card.get_children():
				if c is SubViewport:
					RenderingServer.viewport_set_measure_render_time(c.get_viewport_rid(), true)
	var gpu := 0.0
	var cpu := 0.0
	if "gpu" in OS.get_cmdline_user_args():
		_measure_gpu()
	var fast: bool = screen.state != "choose" and screen.picked >= 0 and not screen.running[screen.picked] and screen.running.has(true)
	rows.append([screen.state, fast, screen.perf_sim_usec, frame, _gpu, _cpu, screen.perf_refresh_usec, screen.perf_all_usec, screen.perf_grey_usec, screen.perf_chips_usec])
	if screen.state == "choose" and rows.size() >= 400:
		_report()
		quit()
	if screen.state == "result" and not screen.running.has(true) or rows.size() > 20000:
		_report()
		quit()


var _gpu := 0.0
var _cpu := 0.0
var _stop_t := 0


func _measure_gpu() -> void:
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
	for st in screen.strips:
		for c in st.card.get_children():
			if c is SubViewport:
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(c.get_viewport_rid())
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(c.get_viewport_rid())
	_gpu = gpu
	_cpu = cpu


var counts := {}
var counted_frames := 0


func _hook(n: Node) -> void:
	var tag := n.get_class()
	if n.get_script() != null:
		tag += ":" + String(n.get_script().resource_path).get_file()
	if n is CanvasItem:
		n.draw.connect(func(): counts[tag + " draw"] = counts.get(tag + " draw", 0) + 1)
	if n is Container:
		n.sort_children.connect(func(): counts[tag + " sort"] = counts.get(tag + " sort", 0) + 1)
	if n is Control:
		n.resized.connect(func(): counts[tag + " resized"] = counts.get(tag + " resized", 0) + 1)
		n.minimum_size_changed.connect(func(): counts[tag + " min size"] = counts.get(tag + " min size", 0) + 1)
	for c in n.get_children(true):
		_hook(c)


func _report() -> void:
	var frames := float(rows.size() - 60)
	var keys := counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	for k in keys.slice(0, 18):
		print("  %6.1f a frame  %s" % [counts[k] / frames, k])
	if _segn > 0:
		print("stages: process + layout + _draw %.2f ms, render %.2f ms, after render %.2f ms" % [_seg[0] / _segn / 1000.0, _seg[1] / _segn / 1000.0, _seg[2] / _segn / 1000.0])
	for phase in ["choose", "test", "fast"]:
		var r := rows.filter(func(x):
			return (phase == "choose" and x[0] == "choose") or (phase == "test" and x[0] != "choose" and not x[1] and x[2] > 0) \
				or (phase == "fast" and x[1]))
		# Choosing: after the opening camera move (about 3 s).
		r = r.slice(200 if phase == "choose" else 5)
		if r.is_empty():
			continue
		var n := float(r.size())
		var sim := 0.0
		var fr := 0.0
		var gpu := 0.0
		var cpu := 0.0
		var worst := 0
		var ref := 0.0
		var proc := 0.0
		var grey := 0.0
		var chips := 0.0
		for x in r:
			sim += x[2]; fr += x[3]; gpu += x[4]; cpu += x[5]; ref += x[6]; proc += x[7]; grey += x[8]; chips += x[9]
			worst = maxi(worst, x[3])
		print("%-6s %5d frames: frame %.2f ms (worst %.1f)  screen _process %.2f (sim %.2f, 3D update %.2f, grey %.2f, chips %.2f)  render cpu %.2f  gpu %.2f ms" % [phase, r.size(),
			fr / n / 1000.0, worst / 1000.0, proc / n / 1000.0, sim / n / 1000.0, ref / n / 1000.0, grey / n / 1000.0, chips / n / 1000.0, cpu / n, gpu / n])
