extends Node
## Debug builds on a phone (or with the `plog` argument): a timing line in the
## log every 2 seconds, on every screen (adb logcat -s godot). Each frame only
## adds up its time; the renderer is asked once per report. The frame rate is
## also shown at the top of the screen, twice a second (there too on a phone,
## or with the `fps` argument).
##
## Experiments without re-exporting: user://perf_flags.txt, read at each
## report, one flag a line:
##   hide:<text>   hide every CanvasItem whose script path contains <text>
##                 (hide:level_view hides the 3D cards)
##   hide_class:<Class>  hide every CanvasItem of that class
##   noclip        turn off clip_children everywhere
##   always        every SubViewport drawn every frame (no drawing on demand)
##   scale:<k>     the 3D cards drawn at k times their resolution
##   msaa:<n>      the 3D cards' antialiasing: 0, 2 or 4 samples
##   shsize:<px>   the sun's shadow map size (project setting: 2048)
##   reflevery:<n> the water reflections redrawn every nth frame of a card (1)
##   reflscale:<k> the reflections' resolution, times the card's (0.5)
##   nograde       the cards' colour grade (saturation, contrast, colour curve) off
##   reflnograde   the reflections drawn without the colour grade
##   nospec        materials without the specular light term
##   noshadow      the sun casts no shadows in the 3D cards
##   norefl        the water reflections are no longer redrawn
##   detail        every frame over 30 ms: its script, drawing and waiting time
##   level:<args>  the game starts in a level, with the level screen's test
##                 arguments, also of a world not open yet; nothing is saved:
##                 level:world=1 level=1 seed=3 pick=2 auto
## Write it on the phone with
##   adb shell "run-as com.bridgeguess.game sh -c 'echo hide:level_view > files/perf_flags.txt'"

const FLAGS := "user://perf_flags.txt"

var _on := false
var _n := 0
var _dt := 0.0
var _worst := 0.0
var _drawn := 0
var _last := 0
var _flags := ""
# For the `detail` flag: when this frame's script began, its drawing, and after.
var _detail := false
var _t_draw := 0
var _t_drawn := 0


func _ready() -> void:
	_on = OS.is_debug_build() and (OS.has_feature("mobile") or "plog" in OS.get_cmdline_user_args())
	set_process(_on)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build() and (OS.has_feature("mobile") or "fps" in OS.get_cmdline_user_args()):
		_on = true
		set_process(true)
		_add_counter()
	_detail = _on and FileAccess.file_exists(FLAGS) and "detail" in FileAccess.get_file_as_string(FLAGS).split("\n")
	if _detail:
		RenderingServer.frame_pre_draw.connect(func(): _t_draw = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func(): _t_drawn = Time.get_ticks_usec())
	if _on and not level_args().is_empty():
		get_tree().change_scene_to_file.call_deferred("res://game/level_screen.tscn")


## The level: flag's arguments, for the level screen; none without the flag.
static func level_args() -> PackedStringArray:
	if not OS.is_debug_build() or not FileAccess.file_exists(FLAGS):
		return []
	for line in FileAccess.get_file_as_string(FLAGS).split("\n", false):
		if line.begins_with("level:"):
			var args := line.trim_prefix("level:").strip_edges().split(" ", false)
			# A level number is what keeps the player's run and save untouched.
			for a in args:
				if a.begins_with("level="):
					return args
	return []


const COUNTER_EVERY := 0.5
var _counter: Label
var _c_n := 0
var _c_dt := 0.0


func _add_counter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_counter = Label.new()
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter.add_theme_font_size_override("font_size", 11)
	_counter.add_theme_color_override("font_color", Color.WHITE)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.6)
	box.corner_radius_bottom_left = 6
	box.corner_radius_bottom_right = 6
	box.content_margin_left = 7
	box.content_margin_right = 7
	_counter.add_theme_stylebox_override("normal", box)
	# Right of the middle: between a level's title and its stars.
	_counter.anchor_left = 0.68
	_counter.anchor_right = 0.68
	_counter.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_counter.text = "– fps"
	layer.add_child(_counter)


## "idle" while the level screen rests: nothing moves, so it is not drawn and
## there is no rate to show (and the counter must not keep it awake).
func _count(delta: float) -> void:
	if OS.low_processor_usage_mode:
		_c_n = 0
		_c_dt = 0.0
		if _counter.text != "idle":
			_counter.text = "idle"
		return
	_c_n += 1
	_c_dt += delta
	if _c_dt >= COUNTER_EVERY:
		_counter.text = "%d fps" % roundi(_c_n / _c_dt)
		_c_n = 0
		_c_dt = 0.0


func _process(_delta: float) -> void:
	# The real time since the last frame: the engine's delta is smoothed, which
	# hides a single long frame.
	var now := Time.get_ticks_usec()
	var delta := (now - _last) / 1000000.0 if _last > 0 else 0.0
	if _detail and delta > 0.03 and _t_draw > _last:
		var at := get_tree().current_scene
		print("perf frame %.0f ms at %.2f s: script %.0f, draw %.0f, wait %.0f; %d shaders, %d draws (%s)" % [delta * 1000.0, now / 1e6,
			(_t_draw - _last) / 1000.0, (_t_drawn - _t_draw) / 1000.0, (now - _t_drawn) / 1000.0,
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), at.get("state") if at else "-"])
	_last = now
	if _counter != null:
		_count(delta)
	# A stall: what the screen was doing, to find first-time costs (shaders
	# compiled on first use). Not while resting, where frames are long anyway.
	if delta > 0.05 and not OS.low_processor_usage_mode:
		var sc := get_tree().current_scene
		print("perf stall %.0f ms at %.2f s (%s)" % [delta * 1000.0, Time.get_ticks_msec() / 1000.0,
			sc.perf_text(0).strip_edges() if sc and sc.has_method("perf_text") else (sc.name if sc else "-")])
	_n += 1
	_dt += delta
	_worst = maxf(_worst, delta)
	if _dt < 2.0:
		return
	var scene := get_tree().current_scene
	var extra := ""
	if scene and scene.has_method("perf_text"):
		extra = scene.perf_text(_n)
	var drawn := Engine.get_frames_drawn()
	print("perf %s: %.0f fps (%.0f drawn), frame %.1f ms (worst %.1f), %d draws %dk triangles%s%s" % [
		scene.name if scene else "-", _n / _dt, (drawn - _drawn) / _dt, _dt / _n * 1000.0, _worst * 1000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		extra, (" [" + _flags.strip_edges().replace("\n", ", ") + "]") if _flags.strip_edges() != "" else ""])
	print("perf   where: %s" % _where())
	_n = 0
	_dt = 0.0
	_worst = 0.0
	_drawn = drawn
	_apply_flags()


## Where the last frame went: script, the renderer's frame setup, and each
## viewport's last drawing (CPU and GPU; 3D cards and reflections summed).
func _where() -> String:
	var cards_cpu := 0.0
	var cards_gpu := 0.0
	var refl_cpu := 0.0
	var refl_gpu := 0.0
	var n := 0
	for vp: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		var rid := vp.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		# The reflections belong to a model (its _refl_vp).
		var owner_model := vp.get_parent()
		if owner_model == null or owner_model.get("_refl_vp") != vp:
			cards_cpu += cpu
			cards_gpu += gpu
			n += 1
		else:
			refl_cpu += cpu
			refl_gpu += gpu
	var root_rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root_rid, true)
	var scene := get_tree().current_scene
	var script_ms: float = scene.get("perf_all_usec") / 1000.0 if scene and scene.get("perf_all_usec") != null else -1.0
	return "screen script %.1f ms, render setup %.1f; cards (%d) cpu %.1f gpu %.1f; reflections cpu %.1f gpu %.1f; screen cpu %.1f gpu %.1f" % [
		script_ms, RenderingServer.get_frame_setup_time_cpu(),
		n, cards_cpu, cards_gpu, refl_cpu, refl_gpu,
		RenderingServer.viewport_get_measured_render_time_cpu(root_rid), RenderingServer.viewport_get_measured_render_time_gpu(root_rid)]


func _apply_flags() -> void:
	var text := FileAccess.get_file_as_string(FLAGS) if FileAccess.file_exists(FLAGS) else ""
	var scene := get_tree().current_scene
	if scene == null:
		return
	var hide_scripts := []
	var hide_classes := []
	var noclip := false
	var always := false
	for line in text.split("\n", false):
		line = line.strip_edges()
		if line.begins_with("hide:"):
			hide_scripts.append(line.trim_prefix("hide:"))
		elif line == "always":
			always = true
		elif line.begins_with("scale:"):
			var View := load("res://world/level_view.gd")
			View.quality.scale = float(line.trim_prefix("scale:"))
			for v in scene.find_children("*", "", true, false):
				if v.get_script() == View:
					v._fit()
		elif line.begins_with("msaa:"):
			var m: int = {"0": Viewport.MSAA_DISABLED, "2": Viewport.MSAA_2X, "4": Viewport.MSAA_4X}[line.trim_prefix("msaa:")]
			for v in scene.find_children("*", "SubViewport", true, false):
				if v.get_parent() == null or v.get_parent().get("_refl_vp") != v:
					(v as SubViewport).msaa_3d = m
		elif line.begins_with("shsize:"):
			RenderingServer.directional_shadow_atlas_set_size(int(line.trim_prefix("shsize:")), true)
		elif line.begins_with("reflevery:"):
			for m in scene.find_children("*", "", true, false):
				if m.get("_refl_vp") != null:
					m._style.refl_every = int(line.trim_prefix("reflevery:"))
		elif line.begins_with("reflscale:"):
			for m in scene.find_children("*", "", true, false):
				if m.get("_refl_vp") != null:
					m._style.refl_scale = float(line.trim_prefix("reflscale:"))
		elif line == "nograde":
			for we: WorldEnvironment in scene.find_children("*", "WorldEnvironment", true, false):
				we.environment.adjustment_enabled = false
		elif line == "reflnograde":
			for m in scene.find_children("*", "", true, false):
				if m.get("_refl_cam") != null and m._refl_cam.environment == null:
					var we: Array = m.get_viewport().find_children("*", "WorldEnvironment", true, false)
					if not we.is_empty():
						var env: Environment = we[0].environment.duplicate()
						env.adjustment_enabled = false
						m._refl_cam.environment = env
		elif line == "nospec":
			for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				if mi.material_override is StandardMaterial3D:
					(mi.material_override as StandardMaterial3D).specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		elif line == "noshadow":
			for l in scene.find_children("*", "DirectionalLight3D", true, false):
				(l as DirectionalLight3D).shadow_enabled = false
		elif line == "norefl":
			for v in scene.find_children("*", "SubViewport", true, false):
				if v.get_parent() != null and v.get_parent().get("_refl_vp") == v:
					v.get_parent().set("_refl_vp", null)
					(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif line == "noclip":
			noclip = true
		elif line.begins_with("hide_class:"):
			hide_classes.append(line.trim_prefix("hide_class:"))
	if text == _flags and hide_scripts.is_empty() and hide_classes.is_empty() and not noclip and not always:
		return
	_flags = text
	if always:
		for v in scene.find_children("*", "SubViewport", true, false):
			(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for n in scene.find_children("*", "CanvasItem", true, false):
		var ci := n as CanvasItem
		var path: String = ci.get_script().resource_path if ci.get_script() else ""
		var hide := false
		for h in hide_scripts:
			hide = hide or (path != "" and path.contains(h))
		for c in hide_classes:
			hide = hide or ci.is_class(c)
		if hide:
			ci.visible = false
		if noclip and ci.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED:
			ci.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
