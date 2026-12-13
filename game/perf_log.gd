extends Node
## Debug builds on a phone (or with the `plog` argument): a timing line in the
## log every 2 seconds, on every screen (adb logcat -s godot). Each frame only
## adds up its time; the renderer is asked once per report.
##
## Experiments without re-exporting: user://perf_flags.txt, read at each
## report, one flag a line:
##   hide:<text>   hide every CanvasItem whose script path contains <text>
##                 (hide:level_view hides the 3D cards)
##   hide_class:<Class>  hide every CanvasItem of that class
##   noclip        turn off clip_children everywhere
##   always        every SubViewport drawn every frame (no drawing on demand)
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


func _ready() -> void:
	_on = OS.is_debug_build() and (OS.has_feature("mobile") or "plog" in OS.get_cmdline_user_args())
	set_process(_on)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# The real time since the last frame: the engine's delta is smoothed, which
	# hides a single long frame.
	var now := Time.get_ticks_usec()
	var delta := (now - _last) / 1000000.0 if _last > 0 else 0.0
	_last = now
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
	_n = 0
	_dt = 0.0
	_worst = 0.0
	_drawn = drawn
	_apply_flags()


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
