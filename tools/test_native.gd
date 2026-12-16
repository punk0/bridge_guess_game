extends SceneTree
## Checks that the C++ physics (BridgeCore, native/) gives exactly the numbers
## of the GDScript physics: every design runs both ways, and after every drawn
## frame (10 steps) every joint, wheel, piece and result must be identical, bit
## for bit. Covers every scenario's saved designs and loads, the heavier and
## lighter labelling reruns, waiting as long as any bridge, and the prototype's
## settled designs. Also times the two.
## Run: godot --headless --path . --script res://tools/test_native.gd -- [every] [scenario]
##   every: test every Nth design (default 10); scenario: only that index.
## Exits with code 0 if all agree, 1 otherwise.

const Sim := preload("res://sim/bridge_sim.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Designs := preload("res://sim/prototype_designs.gd")
const Gen := preload("res://tools/generate.gd")

const FIELDS := ["nx", "ny", "nvx", "nvy", "nm", "bk", "bstress", "bbroken", "wx", "wy", "wvx",
	"wvy", "t", "done", "result", "results", "breaks", "peak", "first_break_t", "fail_t",
	"on_span_t", "vi", "waiting", "lane_stop", "lane_stuck", "lane_res", "lane_to", "wlane"]

var runs := 0
var failures := 0
var frames := 0


func _init() -> void:
	if not ClassDB.class_exists(&"BridgeCore"):
		print("BridgeCore is not loaded (bin/ library missing?)")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var every := int(args[0]) if args.size() > 0 else 10
	var only := int(args[1]) if args.size() > 1 else -1
	var started := Time.get_ticks_msec()
	# The prototype's designs, settled first, lightly damped vehicles.
	var ref: Array = JSON.parse_string(FileAccess.get_file_as_string("res://sim/reference.json"))
	for e: Dictionary in ref:
		_compare("prototype %s %s" % [e.design, e.vehicle], func(): return Designs.build(e.design),
			func(s): s.prototype = true; s.start([e.vehicle]))
	# The game's scenarios: saved designs and their loads, with the labelling's options.
	for si in range(Scenarios.HILLS.size()) + range(100, 100 + Scenarios.of("industrial").size()) + [200, 201, 202, 203, 204]:    # Toy room: the places with bridges so far
		if only >= 0 and si != only:
			continue
		var sc: Dictionary = Scenarios.by_index(si)
		var slug: String = Scenarios.slug(sc)
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Scenarios.designs_path(sc)))
		for i in range(0, saved.designs.size(), every):
			var d: Dictionary = saved.designs[i]
			for slot in saved.load_steps.size():
				var steps: Array = saved.load_steps[slot]
				# Alternate the options so all of them get covered.
				var variant: int = (i / every + slot) % 4
				var scale: float = [1.0, 1.0 + Gen.MARGINS[0], 1.0 - Gen.MARGINS[2], 1.0][variant]
				var longest: bool = variant == 3
				_compare("%s %s %s x%.2f%s" % [slug, d.id, ",".join(steps), scale, " longest" if longest else ""],
					func(): return Builder.build(sc, d),
					func(s): s.mass_scale = scale; s.wait_longest = longest; s.start(steps, false, Gen.START_DELAY))
		# The level screen's way: synced, released, a frame at a time.
		var d0: Dictionary = saved.designs[0]
		_compare("%s %s synced" % [slug, d0.id], func(): return Builder.build(sc, d0),
			func(s): s.sync = true; s.start(saved.load_steps[saved.load_steps.size() - 1], false, 1.0))
	print("%d runs, %d frames compared, %d failed (%.0f s)" % [runs, frames, failures,
		(Time.get_ticks_msec() - started) / 1000.0])
	_time(every, only)
	quit(1 if failures > 0 else 0)


## Runs one design both ways, frame by frame, and reports the first difference.
func _compare(label: String, build: Callable, start: Callable) -> void:
	runs += 1
	Sim.use_native = false
	var g = build.call()
	start.call(g)
	Sim.use_native = true
	var c = build.call()
	start.call(c)
	if c._core == null or g._core != null:
		print("FAIL %s: not one of each" % label)
		failures += 1
		return
	for f in 200000:
		var bad := _differs(g, c)
		if bad != "":
			print("FAIL %s at frame %d (t %.3f): %s" % [label, f, g.t, bad])
			failures += 1
			return
		if g.done:
			return
		if g.waiting:
			g.release()
			c.release()
		g.frame()
		c.frame()
		frames += 1
	print("FAIL %s: never done" % label)
	failures += 1


func _differs(g, c) -> String:
	for key in FIELDS:
		var a = g.get(key)
		var b = c.get(key)
		# Exact, bit for bit (wreckage flung far off can reach NaN, which is
		# never equal to itself).
		if var_to_bytes(a) != var_to_bytes(b):
			if a is PackedFloat64Array and a.size() == b.size():
				for i in a.size():
					if var_to_bytes(a[i]) != var_to_bytes(b[i]):
						return "%s[%d]: %s vs %s" % [key, i, a[i], b[i]]
			return "%s: %s vs %s" % [key, str(a).left(120), str(b).left(120)]
	return ""


## The generator's work at full weight, each way: how much faster C++ is.
func _time(every: int, only: int) -> void:
	var si := maxi(only, 0)
	var sc: Dictionary = Scenarios.by_index(si)
	var slug: String = Scenarios.slug(sc)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Scenarios.designs_path(sc)))
	var out := []
	for native in [false, true]:
		Sim.use_native = native
		var t0 := Time.get_ticks_usec()
		var n := 0
		for i in range(0, saved.designs.size(), every):
			for slot in saved.load_steps.size():
				var s = Builder.build(sc, saved.designs[i])
				s.start(saved.load_steps[slot], false, Gen.START_DELAY)
				s.run(90000)
				n += 1
		out.append((Time.get_ticks_usec() - t0) / 1000.0 / n)
	print("%s, a run: GDScript %.1f ms, C++ %.2f ms (%.0fx)" % [slug, out[0], out[1], out[0] / out[1]])
