extends SceneTree
## Re-runs a scenario's saved labels at full weight (no margins) and reports any
## that the simulation now gives differently: a check that a simulation change
## left results alone. Run: godot --headless --path . --script res://tools/check_labels.gd -- <scenario index> [every]
##   every: test every Nth design (default 1, all)
const Scenarios := preload("res://world/scenarios.gd")
const Gen := preload("res://tools/generate.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0]) if args.size() > 0 else 0
	var every := int(args[1]) if args.size() > 1 else 1
	var sc: Dictionary = Scenarios.HILLS[si]
	var slug: String = sc.name.to_lower().replace(" ", "_")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://designs/hills/%s.json" % slug))
	var runs := 0
	var diff := 0
	for i in range(0, saved.designs.size(), every):
		var d: Dictionary = saved.designs[i]
		for slot in saved.load_steps.size():
			var lab: Dictionary = d.labels[slot]
			var now: Dictionary = Gen._run(sc, d, saved.load_steps[slot], 1.0)
			runs += 1
			if now.stars != lab.stars or now.fell != lab.fell or not is_equal_approx(now.fail_t, lab.fail_t) \
					or not is_equal_approx(now.first_break, lab.first_break):
				diff += 1
				print("%s %s: was %s now %s" % [d.id, ",".join(saved.load_steps[slot]),
					[lab.stars, lab.fail_t, lab.first_break], [now.stars, now.fail_t, now.first_break]])
	print("%d runs, %d different" % [runs, diff])
	quit()
