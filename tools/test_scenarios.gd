extends SceneTree
## Runs a first set of family designs on every green hills scenario and prints
## the stars for each of its three runs. A sanity check of the simulation on
## the scenarios and of the material values, not a pass/fail test.
## Run: godot --headless --path . --script res://tools/test_scenarios.gd

const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const F := preload("res://sim/families.gd")


func _init() -> void:
	var started := Time.get_ticks_msec()
	var count := 0
	for sc: Dictionary in Scenarios.HILLS:
		print("\n== %s" % sc.name)
		var designs := [
			["deck only", F.deck_only(sc)],
			["truss, light", F.truss_above(sc, 44.0, "light", "light")],
			["truss, strong", F.truss_above(sc, 44.0, "strong", "strong")],
			["truss, pull diagonals", F.truss_above(sc, 44.0, "strong", "pull")],
			["truss below, strong", F.truss_below(sc, 40.0, "strong", "strong")],
			["arch, push", F.arch(sc, "push", "push")],
			["arch, push, braced", F.arch(sc, "push", "push", true)],
			["arch, light", F.arch(sc, "light", "light")],
			["arch, stone spandrel", F.arch(sc, "push", "push", false, "push", true)],
			["arch, light spandrel", F.arch(sc, "light", "light", false, "light", true)],
			["cable stay", F.cable_stay(sc)],
			["cable stay, light towers", F.cable_stay(sc, 70.0, "light")],
		]
		if sc.anchors.any(func(a): return a[2] == "pier"):
			designs.append(["truss on pier", F.on_piers(sc)])
		for entry in designs:
			if entry[1].is_empty():
				continue
			var line := "  %-26s" % entry[0]
			for run: Array in sc.runs:
				var s = Builder.build(sc, entry[1])
				s.start(run, false, 1.0)
				var guard := 0
				while not s.done and guard < 40000:
					s.step()
					guard += 1
				count += 1
				var mark := "%d/%d" % [s.survived(), run.size()]
				if s.fell_on_its_own():
					mark += " self"
				line += "  %-9s pk %4.2f" % [mark, s.peak]
			print(line)
	print("\n%d runs, %.1f s" % [count, (Time.get_ticks_msec() - started) / 1000.0])
	quit()
