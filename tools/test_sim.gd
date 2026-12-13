extends SceneTree
## Checks the GDScript physics against the JS prototype, run for run.
## sim/reference.json comes from `node tools/sim_reference.js`.
## Run: godot --headless --path . --script res://tools/test_sim.gd
## Exits with code 0 if every run matches, 1 otherwise.

const Designs := preload("res://sim/prototype_designs.gd")
const Sim := preload("res://sim/bridge_sim.gd")
const REL_TOL := 1e-9


func _init() -> void:
	# The GDScript physics; tools/test_native.gd checks the C++ against it.
	Sim.use_native = false
	var ref: Array = JSON.parse_string(FileAccess.get_file_as_string("res://sim/reference.json"))
	var failures := 0
	var worst := 0.0
	var started := Time.get_ticks_msec()
	for e: Dictionary in ref:
		var s = Designs.build(e.design)
		# The prototype's lightly damped vehicles.
		s.prototype = true
		s.start([e.vehicle])
		var steps := 0
		while not s.done:
			s.step()
			steps += 1
		var sum_x := 0.0
		var sum_y := 0.0
		for i in s.nx.size():
			sum_x += s.nx[i]
			sum_y += s.ny[i]
		var problems := []
		if s.result != e.result:
			problems.append("result %s, JS %s" % [s.result, e.result])
		if s.breaks != int(e.breaks):
			problems.append("breaks %d, JS %d" % [s.breaks, e.breaks])
		if steps != int(e.steps):
			problems.append("steps %d, JS %d" % [steps, e.steps])
		if s.nx.size() != int(e.nodes):
			problems.append("joints %d, JS %d" % [s.nx.size(), e.nodes])
		for pair in [["peak", s.peak, e.peak], ["sum_x", sum_x, e.sum_x], ["sum_y", sum_y, e.sum_y],
				["wheel_x", s.wx[0], e.wheel_x], ["first_break", s.first_break_t, e.first_break]]:
			# JSON has no NaN: the JS writes null where a run flung joints to NaN.
			if pair[2] == null or is_nan(pair[1]):
				if not (pair[2] == null and is_nan(pair[1])):
					problems.append("%s %s, JS %s" % pair)
				continue
			var diff := absf(pair[1] - pair[2]) / maxf(1.0, absf(pair[2]))
			worst = maxf(worst, diff)
			if diff > REL_TOL:
				problems.append("%s %.12f, JS %.12f" % pair)
		var line := "%-12s %-6s %-7s peak %.3f" % [e.design, e.vehicle, s.result, s.peak]
		if problems.is_empty():
			print("ok    ", line)
		else:
			failures += 1
			print("FAIL  ", line, "  ", "; ".join(problems))
	print("%d runs, %d failed, worst relative difference %s, %.1f s" % [ref.size(), failures, str(worst),
		(Time.get_ticks_msec() - started) / 1000.0])
	quit(1 if failures > 0 else 0)
