extends SceneTree
## Runs a first set of family designs on every green hills scenario and prints
## the stars for each of its three runs. A sanity check of the simulation on
## the scenarios and of the material values, not a pass/fail test.
## Run: godot --headless --path . --script res://tools/test_scenarios.gd

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Builder := preload("res://sim/design_builder.gd")
const F := preload("res://sim/families.gd")


func _init() -> void:
	var started := Time.get_ticks_msec()
	var count := 0
	for sc: Dictionary in Scenarios.HILLS:
		print("\n== %s" % sc.name)
		var designs := [
			["deck only", F.deck_only(sc)],
			["truss, light", F.truss(sc, 44.0, "warren", "light", "light")],
			["truss, strong", F.truss(sc, 44.0, "warren", "strong", "strong")],
			["pratt, pull diagonals", F.truss(sc, 44.0, "pratt", "strong", "pull")],
			["truss below, strong", F.truss(sc, -40.0, "warren", "strong", "strong")],
			["king post, light", F.kingpost(sc, 50.0, false, "light", "light")],
			["arch, stone, posts", F.arch(sc, "loads", "push", "posts", "push")],
			["arch, stone, solid", F.arch(sc, "loads", "push", "solid", "push")],
			["arch, light, braced", F.arch(sc, "parabola", "light", "braced", "light")],
			["knee braces, stone", F.struts(sc, 1, "push")],
			["cable stay", F.cable_stay(sc, 70.0, "strong", "pull")],
			["suspension", F.suspension(sc, 70.0, 40.0, "strong", "pull")],
		]
		if sc.anchors.any(func(a): return a[2] == "pier"):
			designs.append(["truss on pier", F.with_piers(sc, F.truss(sc, 44.0, "warren", "light", "light"), "push")])
		for entry in designs:
			if entry[1].is_empty():
				continue
			var line := "  %-26s" % entry[0]
			for li in [0, 5, 10]:
				var run: Array = Loads.HILLS[li].steps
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
