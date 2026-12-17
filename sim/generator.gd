extends RefCounted
## The design generator: every family with many settings, material mixes and
## deliberate flaws, checked against the scenario's rules. The simulation
## labels what survives (tools/generate.gd); a person approves the final set.
##
## Deterministic: the same scenario always gives the same candidates in the
## same order, with the same ids.

const F := preload("res://sim/families.gd")
const Builder := preload("res://sim/design_builder.gd")
const Scenarios := preload("res://world/scenarios.gd")

const RIGID := ["light", "strong"]
const ALL := ["light", "strong", "pull", "push"]
const MAX_RIGID := 125.0      # longest light, strong or stone piece
const MAX_CABLE := 320.0      # longest cable


## Every valid candidate for a scenario, each with an id, and the count of
## candidates dropped for each rule.
static func candidates(sc: Dictionary) -> Dictionary:
	if sc.has("deck2"):
		# Lopsided ones, one deck much the stronger (tools/fill_decks.gd).
		return _finish(sc, _two_decks(sc) + _added(sc))
	var raw := []
	var bays: int = sc.bays
	raw.append(F.deck_only(sc))
	# Trusses above and below, every pattern and material mix.
	# 48: a step between 44 and 60, for loads whose two heavier steps are close
	# (Crag and meadow's "car, van, car+car": a Howe truss at 48 holds the van
	# and drops the cars with room either way; 2026-12-15).
	for h in [30.0, 44.0, 48.0, 60.0, -30.0, -44.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for chord in RIGID:
				for web in ALL:
					raw.append(F.truss(sc, h, pattern, chord, web))
	# Trusses that stop short of the banks.
	for pattern in ["warren", "pratt", "howe"]:
		for role in RIGID:
			raw.append(F.truss(sc, 44.0, pattern, role, role, 1, bays - 1))
			raw.append(F.truss(sc, 44.0, pattern, role, role, 0, bays - 1))
	# King and queen posts.
	for h in [40.0, 60.0]:
		for queen in [false, true]:
			for top in ["light", "strong", "push"]:
				for strut in ["light", "strong", "pull"]:
					raw.append(F.kingpost(sc, h, queen, top, strut))
	# Arches.
	for shape in ["parabola", "loads"]:
		for rib in ["push", "light", "strong"]:
			for web in ["posts", "braced", "solid"]:
				for web_role in ALL:
					raw.append(F.arch(sc, shape, rib, web, web_role))
	# Knee braces.
	for reach in range(1, maxi(2, bays / 2) + 1):
		for role in ALL:
			for sides in ["both", "left"]:
				for centre in [false, true]:
					raw.append(F.struts(sc, reach, role, sides, centre))
	# Cable stays and suspension.
	var half := ceili(bays / 2.0)
	for h in [50.0, 70.0, 90.0]:
		for tower in ["light", "strong", "push"]:
			for cable in ["pull", "light"]:
				for reach in [half, half - 1]:
					for sides in ["both", "left"]:
						raw.append(F.cable_stay(sc, h, tower, cable, reach, sides))
	for h in [60.0, 80.0]:
		for sag in [30.0, 50.0]:
			for tower in RIGID:
				for cable in ["pull", "strong"]:
					raw.append(F.suspension(sc, h, sag, tower, cable))
	# Stays from hooks on a crag over the road (Crag and meadow), alone and
	# holding up a truss, a queen post or a deck on knee braces. Cables only:
	# a rigid stay from a hook is too long past the first deck joint.
	# Fanned or doubled; never two of them in one round (round_draw SAME_IDEA).
	for reach in [2, 3, 4, 5]:
		for pattern in ["fan", "double"]:
			var stays := F.crag_stays(sc, "pull", reach, pattern)
			raw.append(stays)
			if reach == 2:
				for i in 2:
					raw.append(F.swap(stays, i, "light"))
	for stay in ["pull"]:
		for reach in [3, 5]:
			for role in RIGID:
				raw.append(F.combine(sc, F.truss(sc, 44.0, "warren", role, role), F.crag_stays(sc, stay, reach),
					"Warren truss on crag stays"))
				raw.append(F.combine(sc, F.truss(sc, -30.0, "pratt", role, role), F.crag_stays(sc, stay, reach),
					"Pratt truss below, on crag stays"))
				raw.append(F.combine(sc, F.kingpost(sc, 50.0, true, role, role), F.crag_stays(sc, stay, reach),
					"Queen post on crag stays"))
			for role in ["light", "push"]:
				raw.append(F.combine(sc, F.struts(sc, 1, role), F.crag_stays(sc, stay, reach),
					"Crag stays on knee braces"))
	# Bowstrings, lens trusses and trusses in two halves that meet unjoined.
	for rise in [40.0, 60.0]:
		for rib in ["strong", "light", "push"]:
			for hangers in ["pull", "light"]:
				for braced in [false, true]:
					raw.append(F.bowstring(sc, rise, rib, hangers, braced))
	for shape in [[30.0, 20.0], [40.0, 28.0]]:
		for chord in RIGID:
			for post in ["pull", "light"]:
				raw.append(F.lens(sc, shape[0], shape[1], chord, post))
	var m := bays / 2
	for pattern in ["warren", "pratt", "howe"]:
		for role in RIGID:
			var halves := F.combine(sc, F.truss(sc, 44.0, pattern, role, role, 0, m),
				F.truss(sc, 44.0, pattern, role, role, m, bays), "%s truss in two halves" % pattern.capitalize())
			if not halves.is_empty():
				halves.family = "truss above"
				halves.variant = "split"
			raw.append(halves)
	# Hybrids: two systems at once. They look strong; some are, some are not.
	for role in ["light", "push"]:
		var braces := F.struts(sc, 1, role)
		raw.append(F.combine(sc, F.kingpost(sc, 50.0, false, "light", "light"), braces, "King post on knee braces"))
		raw.append(F.combine(sc, F.truss(sc, 44.0, "warren", "light", "light"), braces, "Warren truss on knee braces"))
		raw.append(F.combine(sc, F.cable_stay(sc, 70.0, "light", "pull"), braces, "Cable stays on knee braces"))
		raw.append(F.combine(sc, F.bowstring(sc, 50.0, "light", "pull"), braces, "Bowstring on knee braces"))
	for role in RIGID:
		raw.append(F.combine(sc, F.cable_stay(sc, 70.0, role, "pull", -1, "left"),
			F.struts(sc, 1, "push", "both"), "Cable stays from one bank, knee braces"))
		raw.append(F.combine(sc, F.truss(sc, 44.0, "warren", role, role, 0, m),
			F.cable_stay(sc, 70.0, role, "pull", -1, "left"), "Half truss, half cable stays"))
		raw.append(F.combine(sc, F.kingpost(sc, 50.0, true, role, role),
			F.truss(sc, -30.0, "warren", role, role), "Queen post over a truss below"))
	# Weak and strong links: a design with one piece in another material. They
	# look almost the same as the design they come from.
	var bases := [
		F.truss(sc, 44.0, "warren", "light", "light"), F.truss(sc, 44.0, "warren", "strong", "strong"),
		F.truss(sc, 44.0, "pratt", "strong", "strong"), F.truss(sc, 44.0, "howe", "light", "light"),
		F.truss(sc, -44.0, "warren", "light", "light"), F.truss(sc, -44.0, "pratt", "strong", "strong"),
		F.kingpost(sc, 60.0, false, "light", "light"), F.kingpost(sc, 60.0, true, "strong", "strong"),
		F.arch(sc, "parabola", "light", "solid", "light"), F.arch(sc, "loads", "push", "solid", "push"),
		F.bowstring(sc, 50.0, "strong", "pull"), F.bowstring(sc, 50.0, "light", "light"),
		F.cable_stay(sc, 70.0, "strong", "pull"), F.lens(sc, 40.0, 28.0, "light", "pull"),
		F.crag_stays(sc, "pull", 5), F.crag_stays(sc, "pull", 4, "double"),
	]
	var swaps := {light = ["pull", "strong"], strong = ["light", "pull"], pull = ["light"], push = ["light"]}
	for base in bases:
		if base.is_empty():
			continue
		var n: int = base.pieces.size()
		for i in [0, n / 2, n - 1]:
			for role in swaps[base.pieces[i][2]]:
				raw.append(F.swap(base, i, role))
	# Help from below on one bank only (Canal wharf): brackets and props there,
	# alone and under what works from above.
	var one_side := []
	for role in ALL:
		for reach in [1, 2]:
			one_side.append(F.one_side_props(sc, reach, role))
		for reach in [2, 3, 4]:
			for web in RIGID:
				for braced in [false, true]:
					one_side.append(F.bracket(sc, reach, role, web, braced))
	raw.append_array(one_side)
	for base in one_side:
		if base.is_empty() or not base.pieces[0][2] in ["light", "push"]:
			continue
		for role in RIGID:
			raw.append(F.combine(sc, F.truss(sc, 44.0, "warren", role, role, 0, m + 1), base, "Half truss and a bracket"))
			raw.append(F.combine(sc, F.cable_stay(sc, 70.0, role, "pull", m, "left"), base, "Cable stays and a bracket"))
			raw.append(F.combine(sc, F.kingpost(sc, 50.0, false, role, role), base, "King post and a bracket"))
	raw.append_array(_own(sc))
	if sc.get("more", false):
		raw.append_array(_between(sc))
	# Found by a search for this place's gaps (tools/fill_gaps.gd).
	raw.append_array(_added(sc))
	# Bridges that also stand on a rock in the river; on two of them (Old piers),
	# more kinds than one rock has use for.
	var on_piers := ["truss above", "deck only", "king post"]
	if sc.get("piers", []).size() > 1:
		on_piers += ["queen post", "knee braces", "bowstring"]
		for rib in RIGID:
			for web in RIGID:
				for braced in [false, true]:
					for gap in [12.0, 20.0, 32.0]:
						raw.append(F.arches(sc, rib, web, braced, gap))
	for base in raw.duplicate():
		if base.is_empty() or not base.family in on_piers:
			continue
		for role in ["strong", "push"]:
			raw.append(F.with_piers(sc, base, role))
			raw.append(F.with_piers(sc, base, role, true))
	# Flaws: one piece left out of otherwise sound trusses and arches.
	for base in raw.duplicate():
		if base.is_empty() or not base.family in ["truss above", "truss below", "arch"] \
				or base.get("variant", "") != "":
			continue
		var roles := {}
		for p in base.pieces:
			roles[p[2]] = true
		if roles.has("pull") or (roles.has("push") and base.family != "arch"):
			continue
		# Every other piece, not just two: each a little weaker in its own way,
		# so some land between two loads (2 stars were scarce where the third
		# step is not much heavier than the second).
		var n: int = base.pieces.size()
		var at := {n / 2: true}
		for i in range(1, n, 2):
			at[i] = true
		for i in at:
			var flawed: Dictionary = base.duplicate(true)
			flawed.pieces.remove_at(i)
			flawed.name += ", one piece missing"
			flawed.variant = "missing piece"
			raw.append(flawed)
	return _finish(sc, raw)


## The designs saved beside the place's own by a search for what its pool lacked.
static func _added(sc: Dictionary) -> Array:
	var path := Scenarios.designs_path(sc).replace(".json", "_added.json")
	if not FileAccess.file_exists(path):
		return []
	var out: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	for d: Dictionary in out:
		d.pieces = d.pieces.map(func(p): return [int(p[0]), int(p[1]), p[2]])
	return out


## What breaks no rule, once each, with ids.
static func _finish(sc: Dictionary, raw: Array) -> Dictionary:
	var out := []
	var dropped := {}
	var seen := {}
	for d: Dictionary in raw:
		if d.is_empty() or _in_a_tower(sc, d):
			continue
		_snap_joints(d)
		var why := check(sc, d)
		if why != "":
			dropped[why] = dropped.get(why, 0) + 1
			continue
		var key := _key(d)
		if seen.has(key):
			dropped["duplicate"] = dropped.get("duplicate", 0) + 1
			continue
		seen[key] = true
		# The id comes from the design itself, so it stays the same when other
		# designs are added and reviews keep pointing at the right one.
		d.id = "%s-%s" % [sc.name.to_lower().replace(" ", "_"), key.md5_text().substr(0, 8)]
		d.materials = _materials(d)
		d.variant = d.get("variant", "")
		d.looks = looks_strong(sc, d)
		out.append(d)
	return {designs = out, dropped = dropped}


## Bridges that only some places can have: stays from walls on both banks
## (Between the mills), low ones under a crane (Under the gantry), an arch to a
## stump beside a weak bank (Slag bank), chains from standing towers (Chain
## gorge).
static func _own(sc: Dictionary) -> Array:
	var out := []
	var bays: int = sc.bays
	if sc.has("crag_right"):
		for reach in [2, 3, 4]:
			for pattern in ["fan", "double"]:
				for sides in ["right", "both"]:
					var stays := F.crag_stays(sc, "pull", reach, pattern, sides)
					out.append(stays)
					if pattern == "fan":
						var n: int = stays.pieces.size()
						for i in [0, n / 2, n - 1]:
							out.append(F.swap(stays, i, "light"))
		for reach in [2, 3]:
			for role in RIGID:
				for sides in ["right", "both"]:
					var stays := F.crag_stays(sc, "pull", reach, "fan", sides)
					out.append(F.combine(sc, F.truss(sc, 44.0, "warren", role, role), stays, "Warren truss on wall stays"))
					out.append(F.combine(sc, F.truss(sc, -30.0, "pratt", role, role), stays, "Pratt truss below, on wall stays"))
					out.append(F.combine(sc, F.kingpost(sc, 50.0, true, role, role), stays, "Queen post on wall stays"))
					out.append(F.combine(sc, F.lens(sc, 30.0, 20.0, role, "light"), stays, "Lens truss on wall stays"))
				# Half the span on a truss, the other half on the far wall.
				for m in [3, 4]:
					out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", role, role, 0, m),
						F.crag_stays(sc, "pull", reach, "fan", "right"), "Half truss, half wall stays"))
	if sc.has("gantry") or sc.has("ceiling"):
		for h in [20.0, 26.0]:
			for pattern in ["warren", "pratt", "howe"]:
				for chord in RIGID:
					for web in ALL:
						out.append(F.truss(sc, h, pattern, chord, web))
			for rib in ["strong", "light", "push"]:
				for hangers in ["pull", "light"]:
					for braced in [false, true]:
						out.append(F.bowstring(sc, h, rib, hangers, braced))
			for top in ["light", "strong", "push"]:
				for strut in ["light", "strong", "pull"]:
					out.append(F.kingpost(sc, h, false, top, strut))
					out.append(F.kingpost(sc, h, true, top, strut))
			for down in [20.0, 34.0]:
				for chord in RIGID:
					for post in ["pull", "light"]:
						out.append(F.lens(sc, h, down, chord, post))
		for h in [40.0, 60.0]:
			for tower in ["light", "strong", "push"]:
				for reach in [1, 2, 3]:
					for sides in ["both", "left"]:
						var stays := F.cable_stay(sc, h, tower, "pull", reach, sides)
						out.append(stays)
						for role in RIGID:
							out.append(F.combine(sc, F.truss(sc, -30.0, "warren", role, role), stays, "Cable stays and a truss below"))
						out.append(F.combine(sc, F.struts(sc, 2, "light"), stays, "Cable stays on knee braces"))
	if sc.right.kind == "earth" and sc.left.kind == "rock" and sc.get("piers", []).size() == 1:
		for rib in ["light", "strong", "push"]:
			for web in ["light", "strong", "push"]:
				for gap in [12.0, 22.0, 34.0]:
					for reach in [1, 2]:
						for braced in [false, true]:
							var base := F.arch_to_pier(sc, rib, web, gap, reach, braced)
							if not base.is_empty() and base.pieces.size() > 0:
								out.append(base)
		for role in RIGID:
			for rib in RIGID:
				out.append(F.combine(sc, F.truss(sc, 44.0, "warren", role, role, 4, bays), F.arch_to_pier(sc, rib, rib, 22.0, 1),
					"Arch to the stump, half truss"))
				out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", role, role, 5, bays), F.arch_to_pier(sc, rib, rib, 22.0, 1),
					"Arch to the stump, half truss"))
	if sc.has("trees"):
		# Ropes from the tree hold its half of the road; the other bank, or a
		# light frame, helps with the rest.
		for reach in [2, 3, 4, 5]:
			for pattern in ["fan", "double"]:
				var stays := F.crag_stays(sc, "pull", reach, pattern)
				if stays.is_empty():
					continue
				for i in [0, stays.pieces.size() / 2, stays.pieces.size() - 1]:
					out.append(F.swap(stays, i, "light"))
				for role in RIGID:
					for near in [1, 2]:
						out.append(F.combine(sc, F.struts(sc, near, role, "right"), stays, "Rope stays and knee braces"))
					for m in [3, 4]:
						out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", role, role, m, bays), stays, "Rope stays and half a truss"))
						out.append(F.combine(sc, F.truss(sc, -25.0, "howe", role, role, m, bays), stays, "Rope stays and half a truss below"))
					out.append(F.combine(sc, F.lens(sc, 24.0, 18.0, role, "light"), stays, "Lens truss on rope stays"))
					for hanger in ["pull", "light"]:
						out.append(F.combine(sc, F.bowstring(sc, 50.0, role, hanger, false), stays, "Bowstring on rope stays"))
	if sc.has("falls"):
		# Nothing may hang in the waterfall: the left bank's deep pins reach far
		# out to it, and something else holds the road past it.
		for role in RIGID + ["push"]:
			var left := []
			for reach in [2, 3, 4]:
				for web in RIGID + ["push"]:
					for bow in [0.0, 12.0]:
						for braced in [false, true]:
							var base := F.left_bracket(sc, reach, role, web, bow, braced)
							out.append(base)
							if web == role and not braced:
								left.append(base)
							if web != "push" and not braced:
								out.append(F.combine(sc, base, F.struts(sc, 1, role, "right"), "Bracket and a knee brace"))
				for fork in [Vector2(75, 62), Vector2(100, 48)]:
					for both in [false, true]:
						for branch in RIGID + ["push"]:
							var tree := F.left_tree(sc, fork, reach, role, branch, both)
							out.append(tree)
							out.append(F.combine(sc, tree, F.struts(sc, 1, role, "right"), "Branching brace and a knee brace"))
							if branch == role and fork.x < 80.0:
								left.append(tree)
			for base in left:
				for t in RIGID:
					for from in [3, 4]:
						out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", t, t, from, bays), base, "Half truss, held from one bank"))
						out.append(F.combine(sc, F.truss(sc, 36.0, "warren", t, t, from, bays), base, "Half truss, held from one bank"))
					out.append(F.combine(sc, F.kingpost(sc, 50.0, true, t, t), base, "Queen post, held from one bank"))
					for reach in [3, 4]:
						out.append(F.combine(sc, F.cable_stay(sc, 70.0, t, "pull", reach, "right"), base, "Rope stays on one bank, braces on the other"))
				for rib in RIGID:
					out.append(F.combine(sc, F.bowstring(sc, 50.0, rib, "pull", false), base, "Bowstring, held from one bank"))
			# Over the falls only: nothing below the road there.
			for h in [36.0, 44.0, 60.0]:
				for pattern in ["warren", "howe", "pratt"]:
					for web in RIGID:
						for side in RIGID:
							out.append(F.combine(sc, F.truss(sc, h, pattern, role, web, 2, bays), F.left_tree(sc, Vector2(75, 62), 2, side, side, true), "Part truss over the falls"))
							out.append(F.combine(sc, F.truss(sc, h, pattern, role, web, 1, bays - 1), F.combine(sc, F.left_tree(sc, Vector2(75, 62), 1, side, side, true), F.struts(sc, 1, side, "right"), ""), "Part truss on knee braces"))
	if not sc.get("ledges", []).is_empty() and sc.ledges[0].look == "paddy":
		# Props and arches that stand on the terraces' edges.
		for role in ["light", "strong", "push"]:
			for which in [[0], [1], [0, 1]]:
				for braced in [0, 1, 2]:
					var props := F.ledge_props(sc, which, role, braced)
					out.append(props)
					for reach in [1, 2]:
						out.append(F.combine(sc, F.struts(sc, reach, role, "left"), props, "Props on the terraces and knee braces"))
					for t in RIGID:
						out.append(F.combine(sc, F.truss(sc, 36.0, "warren", t, t), props, "Warren truss on terrace props"))
						out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", t, t, 0, 5), props, "Part truss and terrace props"))
						out.append(F.combine(sc, F.truss(sc, -25.0, "howe", t, t, 0, 5), props, "Truss below and terrace props"))
			for web in ["light", "strong", "pull", "push"]:
				for gap in [12.0, 20.0, 32.0]:
					for foot in [0, 1]:
						for braced in [false, true]:
							var base := F.arch_between(sc, F._deepest_face(sc, 0.0), _ledge_pin(sc, foot), role, web, gap, braced)
							out.append(base)
							if foot == 1 and web != "pull":
								out.append(F.combine(sc, base, F.ledge_props(sc, [0], role, 0), "Arch and a prop on the terraces"))
	if sc.get("piers", []).size() > 1 and F._deepest_face(sc, 0.0) == Vector2.INF and sc.get("world", "") == "jungle":
		# Pillars on the rocks with braces or little arches between them, and
		# help over the one long span only.
		for role in ["light", "strong", "push"]:
			for reach in [0, 1, 2]:
				for only in [[], [0, 1], [1, 2], [0, 2], [1], [0]]:
					var pillars := F.pier_fans(sc, role, reach, only)
					out.append(pillars)
					for t in RIGID:
						for span in [[0, bays], [2, 5], [1, 6], [0, 5], [2, bays]]:
							out.append(F.combine(sc, F.truss(sc, 36.0, "warren", t, t, span[0], span[1]), pillars, "Warren truss on pillars"))
							out.append(F.combine(sc, F.truss(sc, -25.0, "pratt", t, t, span[0], span[1]), pillars, "Truss below on pillars"))
						out.append(F.combine(sc, F.kingpost(sc, 50.0, true, t, t), pillars, "Queen post on pillars"))
						out.append(F.combine(sc, F.bowstring(sc, 40.0, t, "pull"), pillars, "Bowstring on pillars"))
					out.append(F.combine(sc, F.cable_stay(sc, 70.0, role, "pull"), pillars, "Rope stays and pillars"))
			for web in ["light", "strong", "push"]:
				for gap in [14.0, 24.0, 36.0]:
					for braced in [false, true]:
						var long := F.arch_between(sc, Vector2(100, 98), Vector2(250, 98), role, web, gap, braced)
						for pr in ["light", "strong", "push"]:
							out.append(F.combine(sc, long, F.pier_fans(sc, pr, 0, []), "Arch over the long span, pillars"))
							out.append(F.combine(sc, long, F.pier_fans(sc, pr, 1, []), "Arch over the long span, braced pillars"))
	if sc.has("leaning"):
		_leaning(sc, out)
	if not sc.get("ledges", []).is_empty() and sc.ledges[0].look == "ruin":
		_steps(sc, out)
	if sc.get("world", "") == "jungle" and sc.rise >= 100.0:
		_downhill(sc, out)
	if sc.has("ruins"):
		_gorge(sc, out)
	if sc.has("towers") or sc.has("ruins"):
		for sag in [40.0, 60.0, 78.0]:
			for chain in ["pull", "light", "strong"]:
				for hanger in ["pull", "light", "strong"]:
					var base := F.tower_chain(sc, sag, chain, hanger)
					out.append(base)
					if chain == "pull" and hanger == "pull":
						var n: int = base.pieces.size()
						for i in [0, 1, n / 2, n - 1]:
							for role in ["light", "strong"]:
								out.append(F.swap(base, i, role))
			for span in ([[2, 7], [3, 6]] if bays < 10 else [[2, 8], [3, 7]]):
				out.append(F.tower_chain(sc, sag, "pull", "pull", span[0], span[1]))
		for reach in [2, 3, 4]:
			for sides in ["both", "left"]:
				for skip in [0, 1]:
					if skip < reach - 1 or skip == 0:
						var stays := F.tower_stays(sc, reach, "pull", sides, skip)
						out.append(stays)
						if skip == 0:
							out.append(F.swap(stays, 0, "light"))
							out.append(F.swap(stays, stays.pieces.size() - 1, "light"))
		for role in RIGID:
			for h in [30.0, 44.0, -30.0]:
				for reach in [2, 3, 4]:
					out.append(F.combine(sc, F.truss(sc, h, "warren", role, role), F.tower_stays(sc, reach, "pull"), "Warren truss on tower stays"))
				for sag in [40.0, 60.0]:
					out.append(F.combine(sc, F.truss(sc, h, "warren", role, role), F.tower_chain(sc, sag, "pull", "pull"), "Warren truss on chains"))
			for reach in [1, 2, 3]:
				out.append(F.combine(sc, F.struts(sc, reach, role), F.tower_stays(sc, 4, "pull", "both", reach), "Tower stays and knee braces"))
				out.append(F.combine(sc, F.struts(sc, reach, role), F.tower_chain(sc, 60.0, "pull", "pull"), "Chain bridge on knee braces"))
	return out


## Leaning giant: nothing tall on the left half. Low frames and struts there,
## towers, arches and tall trusses on the right.
static func _leaning(sc: Dictionary, out: Array) -> void:
	var bays: int = sc.bays
	var pin := Vector2(0, 60)
	var left := []
	for role in RIGID + ["push"]:
		left.append(F.struts(sc, 1, role, "left"))
		left.append(F.struts(sc, 2, role, "left"))
		left.append(F.pin_tree(sc, pin, Vector2(75, 30), [1, 2, 3], role, role))
		left.append(F.left_bracket(sc, 3, role, role if role != "push" else "light", 8.0))
	for web in RIGID:
		for role in RIGID:
			left.append(F.truss(sc, 30.0, "warren", role, web, 0, 4))
			left.append(F.truss(sc, 30.0, "pratt", role, web, 0, 4))
			left.append(F.truss(sc, -30.0, "warren", role, web, 0, 4))
			left.append(F.truss(sc, -30.0, "howe", role, web, 0, 4))
	out.append_array(left)
	var right := []
	for tower in RIGID + ["push"]:
		for h in [50.0, 70.0, 90.0]:
			for reach in [2, 3, 4]:
				right.append(F.cable_stay(sc, h, tower, "pull", reach, "right"))
	for role in RIGID:
		for from in [2, 3, 4]:
			for h in [44.0, 56.0]:
				for pattern in ["warren", "pratt", "howe"]:
					right.append(F.truss(sc, h, pattern, role, "light", from, bays))
		for rise in [44.0, 60.0]:
			for hangers in ["pull", "light"]:
				right.append(F.part_bow(sc, 3, bays, rise, role, hangers))
				right.append(F.part_bow(sc, 4, bays, rise, role, hangers, true))
				right.append(F.part_bow(sc, 2, bays, rise, role, hangers))
	out.append_array(right)
	for l in left:
		for r in right:
			if not l.is_empty() and not r.is_empty():
				out.append(F.combine(sc, r, l, "%s on the right, held from below on the left" % r.name))
	for role in RIGID:
		for h in [30.0, 35.0]:
			for pattern in ["warren", "pratt", "howe"]:
				for web in RIGID + ["pull"]:
					var low := F.truss(sc, h, pattern, role, web)
					out.append(low)
					for reach in [2, 3]:
						out.append(F.combine(sc, low, F.cable_stay(sc, 70.0, role, "pull", reach, "right"), "Low truss and rope stays on the right"))
					out.append(F.combine(sc, low, F.struts(sc, 1, role), "Low truss on knee braces"))
		for rib in RIGID + ["push"]:
			out.append(F.bowstring(sc, 34.0, rib, "pull"))
			out.append(F.bowstring(sc, 34.0, rib, "light", true))


## Temple steps: struts, branching braces, strutted frames and arches standing
## on the two ruined stairs.
static func _steps(sc: Dictionary, out: Array) -> void:
	var bays: int = sc.bays
	var a := Vector2(sc.ledges[0].x1, sc.ledges[0].top)
	var b := Vector2(sc.ledges[1].x0, sc.ledges[1].top)
	var props := []
	for role in RIGID + ["push"]:
		for ks in [[1], [2], [1, 2], [1, 2, 3], [2, 3]]:
			var one := F.pin_props(sc, a, ks, role)
			out.append(one)
			props.append(F.combine(sc, one, F.mirror(sc, one), "Props on the ruined stairs"))
		for fork in [Vector2(100, 34), Vector2(125, 34), Vector2(100, 46)]:
			for branch in RIGID + ["push"]:
				for ks in [[1, 2, 3], [2, 3], [1, 3]]:
					var one := F.pin_tree(sc, a, fork, ks, role, branch)
					var two := F.combine(sc, one, F.mirror(sc, one), "Branching braces on the ruined stairs")
					out.append(one)
					if branch == role:
						props.append(two)
					else:
						out.append(two)
	out.append_array(props)
	for role in RIGID + ["push"]:
		for web in ALL:
			for braced in [false, true]:
				for gap in [12.0, 22.0, 34.0]:
					out.append(F.arch_between(sc, a, b, role, web, gap, braced))
				for ks in [[2, 6], [3, 5]]:
					for drop in [16.0, 28.0]:
						out.append(F.strut_frame(sc, a, b, ks[0], ks[1], drop, role, web, braced))
	for base in props:
		if base.is_empty():
			continue
		for t in RIGID:
			out.append(F.combine(sc, F.truss(sc, 36.0, "warren", t, t), base, "Warren truss on props"))
			out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", t, t, 1, bays - 1), base, "Short truss on props"))
			out.append(F.combine(sc, F.truss(sc, 44.0, "howe", t, t, 2, bays - 2), base, "Short truss on props"))
			out.append(F.combine(sc, F.kingpost(sc, 50.0, true, t, t), base, "Queen post on props"))
			out.append(F.combine(sc, F.part_bow(sc, 2, bays - 2, 46.0, t, "pull"), base, "Short bowstring on props"))
			for reach in [2, 3, 4]:
				out.append(F.combine(sc, F.cable_stay(sc, 70.0, t, "pull", reach), base, "Rope stays and props"))


## Down to the river: only the high left bank is firm, and deep: brackets,
## branching braces and rope stays from there, light frames to the low shore.
static func _downhill(sc: Dictionary, out: Array) -> void:
	var bays: int = sc.bays
	var low := Vector2(0, 120)
	var high := Vector2(0, 60)
	var left := []
	for role in RIGID + ["push"]:
		for reach in [2, 3, 4, 5]:
			for web in RIGID + ["push"]:
				for bow in [0.0, 10.0]:
					for braced in [false, true]:
						var base := F.left_bracket(sc, reach, role, web, bow, braced)
						out.append(base)
						if web == role and not braced:
							left.append(base)
		for fork in [Vector2(75, 72), Vector2(100, 70), Vector2(100, 82)]:
			for ks in [[1, 2], [1, 2, 3], [2, 3], [2, 3, 4]]:
				for second in [high, Vector2.INF]:
					var tree := F.pin_tree(sc, low, fork, ks, role, role, second)
					out.append(tree)
					if second == high:
						left.append(tree)
		for ks in [[1], [1, 2], [2]]:
			left.append(F.pin_props(sc, high, ks, role))
	out.append_array(left)
	var rest := []
	for t in RIGID:
		for from in [2, 3, 4]:
			for pattern in ["warren", "pratt", "howe"]:
				rest.append(F.truss(sc, 44.0, pattern, t, t, from, bays))
		rest.append(F.truss(sc, -22.0, "warren", t, t, 2, bays - 1))
		rest.append(F.truss(sc, 34.0, "warren", t, t))
		rest.append(F.part_bow(sc, 2, bays, 50.0, t, "pull"))
		rest.append(F.part_bow(sc, 3, bays, 44.0, t, "light"))
		rest.append(F.kingpost(sc, 50.0, true, t, t))
		for reach in [3, 4, 5, 6]:
			rest.append(F.cable_stay(sc, 70.0, t, "pull", reach, "left"))
	for base in left:
		for r in rest:
			if not base.is_empty() and not r.is_empty():
				out.append(F.combine(sc, r, base, "%s, held from the high bank" % r.name))


## Lost city gorge: walls deep enough for brackets and branching braces on both
## sides, and ropes from the temple tower and the great tree over them.
static func _gorge(sc: Dictionary, out: Array) -> void:
	var bays: int = sc.bays
	var high := Vector2(0, 70)
	var deep := Vector2(0, 150)
	var bases := []
	for role in RIGID + ["push"]:
		var ones := [F.pin_props(sc, high, [1], role), F.pin_props(sc, high, [1, 2], role)]
		for web in RIGID + ["push"]:
			for reach in [3, 4]:
				for bow in [0.0, 14.0]:
					var br := F.left_bracket(sc, reach, role, web, bow)
					out.append(br)
					if web == role:
						ones.append(br)
			for fork in [Vector2(75, 62), Vector2(100, 70), Vector2(75, 80)]:
				for ks in [[1, 2, 3], [2, 3], [1, 2]]:
					var tree := F.pin_tree(sc, high if fork.y < 75.0 else deep, fork, ks, role, web, deep if fork.y < 75.0 and fork.x < 80.0 else Vector2.INF)
					out.append(tree)
					if web == role:
						ones.append(tree)
		for one in ones:
			out.append(one)
			var both := F.combine(sc, one, F.mirror(sc, one), "Braces from both walls")
			out.append(both)
			bases.append(both)
		# Arches from the upper ledges too, flatter than from the deep ones.
		for web in RIGID + ["push"]:
			for gap in [12.0, 24.0]:
				for braced in [false, true]:
					out.append(F.arch_between(sc, high, Vector2(500, 70), role, web, gap, braced))
					out.append(F.arch_between(sc, deep, Vector2(500, 150), role, web, gap, braced))
	var ropes := []
	for q in [[1, 4], [2, 4], [3, 5], [2, 5], [4, 5]]:
		var one := F.hook_ropes(sc, "left", q[0], q[1])
		ropes.append(F.combine(sc, one, F.hook_ropes(sc, "right", q[0], q[1] if q[1] < 5 else 4), "Rope stays from the ruin and the tree"))
	out.append_array(ropes)
	for base in bases:
		for r in ropes:
			out.append(F.combine(sc, r, base, "Rope stays, and braces from both walls"))
		for t in RIGID:
			for span in [[2, 8], [3, 7]]:
				out.append(F.combine(sc, F.truss(sc, 44.0, "pratt", t, t, span[0], span[1]), base, "Short truss on braces"))
				out.append(F.combine(sc, F.part_bow(sc, span[0], span[1], 50.0, t, "pull"), base, "Short bowstring on braces"))
	for r in ropes:
		for t in RIGID:
			for pattern in ["warren", "pratt"]:
				for h in [36.0, -30.0]:
					out.append(F.combine(sc, F.truss(sc, h, pattern, t, "light"), r, "Truss on rope stays"))
			out.append(F.combine(sc, F.bowstring(sc, 50.0, t, "pull"), r, "Bowstring on rope stays"))
			out.append(F.combine(sc, F.lens(sc, 30.0, 22.0, t, "light"), r, "Lens truss on rope stays"))


## A double decker's candidates: trusses with the decks as chords; the road's
## bridge above with the lower deck hung from it; the lower deck's bridge below
## with the road on posts; each deck on its own; one arch for both; and the same
## with one piece weaker, stronger or missing.
static func _two_decks(sc: Dictionary) -> Array:
	var out := []
	var low := F.lower_scenario(sc)
	var bays: int = sc.bays
	var inner := range(1, bays)
	var odd := inner.filter(func(k): return k % 2 == 1)
	var even := inner.filter(func(k): return k % 2 == 0)
	var none := {}
	out.append(F.double(sc, "deck only", "The two roads alone", none, [], none))
	# Both decks joined: posts alone, or a truss between them.
	var webs := []       # [pieces, family, name]
	for role in ALL:
		for at in [inner, odd, even, [bays / 2]]:
			webs.append([F.decks_web(sc, "posts", role, role, at), "posts between", "Posts between the decks"])
		for reach in [1, 2]:
			webs.append([F.decks_web(sc, "braces", role, "", [], reach), "knee braces", "Knee braces between the decks"])
			webs.append([F.decks_web(sc, "braces", role, "", [], reach) + F.decks_web(sc, "posts", role, "light"), "knee braces",
				"Knee braces and posts between the decks"])
	var trusses := []
	for web in ALL:
		for pattern in ["pratt", "howe", "cross", "warren"]:
			for post in (["light", "strong", "pull"] if pattern != "warren" else ["light", "strong", "pull", ""]):
				var t := [F.decks_web(sc, pattern, web, post), "truss between", "%s truss between the decks" % pattern.capitalize()]
				trusses.append(t)
				for at in [odd, even]:
					if post != "":
						webs.append([F.decks_web(sc, pattern, web, post, at), "truss between", "%s truss between the decks, few posts" % pattern.capitalize()])
	webs.append_array(trusses)
	for w in webs:
		out.append(F.double(sc, w[1], w[2], none, w[0], none))
	# The road's own bridge above it, the lower deck hung from the road.
	var above := []
	# No taller than 46: the cards have to show both decks and what is under them.
	for h in [24.0, 34.0, 44.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for chord in RIGID:
				for web in ["light", "strong", "pull"]:
					above.append(F.truss(sc, h, pattern, chord, web))
	for rise in [30.0, 42.0]:
		for rib in RIGID + ["push"]:
			for hangers in ["pull", "light"]:
				for braced in [false, true]:
					above.append(F.bowstring(sc, rise, rib, hangers, braced))
	for h in [34.0, 44.0]:
		for queen in [false, true]:
			for top in ["light", "strong", "push"]:
				above.append(F.kingpost(sc, h, queen, top, "light"))
				above.append(F.kingpost(sc, h, queen, top, "pull"))
	for h in [38.0, 46.0]:
		for tower in ["light", "strong", "push"]:
			for reach in [2, 3]:
				above.append(F.cable_stay(sc, h, tower, "pull", reach))
		for tower in RIGID:
			above.append(F.suspension(sc, h, 26.0, tower, "pull"))
	if sc.has("trees"):
		# Tunnel railway: ropes from the tree on the right, with something else
		# for the left half of the road.
		for q in [[1, 4], [2, 5], [1, 5], [3, 5]]:
			var ropes := F.hook_ropes(sc, "right", q[0], q[1])
			above.append(ropes)
			for t in RIGID:
				above.append(F.combine(sc, F.cable_stay(sc, 46.0, t, "pull", 3, "left"), ropes, "Rope stays from both sides"))
				above.append(F.combine(sc, F.truss(sc, 34.0, "warren", t, t), ropes, "Warren truss on rope stays"))
				above.append(F.combine(sc, F.truss(sc, 40.0, "pratt", t, t, 0, 5), ropes, "Part truss and rope stays"))
				above.append(F.combine(sc, F.part_bow(sc, 0, 5, 40.0, t, "pull"), ropes, "Part bowstring and rope stays"))
				above.append(F.combine(sc, F.bowstring(sc, 40.0, t, "pull"), ropes, "Bowstring on rope stays"))
	above = above.filter(func(d): return not d.is_empty())
	for d in above:
		for hang in [F.decks_web(sc, "posts", "", "pull"), F.decks_web(sc, "posts", "", "light"), F.decks_web(sc, "posts", "", "strong", odd)]:
			out.append(F.double(sc, d.family, d.name + ", the lower deck hung from it", d, hang, none))
	# The lower deck's bridge under it, the road standing on posts.
	var below := []
	for shape in ["parabola", "loads"]:
		for rib in ["push", "light", "strong"]:
			for web in ["posts", "braced", "solid"]:
				for role in ["push", "light", "strong"]:
					below.append(F.arch(low, shape, rib, web, role))
	for reach in [1, 2, 3]:
		for role in ["light", "strong", "push"]:
			below.append(F.struts(low, reach, role))
	for h in [-25.0, -40.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for role in RIGID:
				for web in RIGID:
					below.append(F.truss(low, h, pattern, role, web))
	# On a footing in the middle (Grand junction): pillars, and arches to it.
	if not sc.get("piers", []).is_empty():
		for role in ["light", "strong", "push"]:
			for braced in [false, true]:
				below.append(F.with_piers(low, F.deck_only(low), role, braced))
				for reach in [1, 2]:
					for brace in ["light", "push"]:
						below.append(F.with_piers(low, F.struts(low, reach, brace), role, braced))
		for rib in ["light", "strong", "push"]:
			for web in RIGID + ["push"]:
				for braced in [false, true]:
					for gap in [12.0, 26.0]:
						below.append(F.arches(low, rib, web, braced, gap))
		for role in RIGID:
			for pattern in ["warren", "pratt", "howe"]:
				below.append(F.with_piers(low, F.truss(low, -25.0, pattern, role, role), role))
	below = below.filter(func(d): return not d.is_empty())
	for d in below:
		for stand in [F.decks_web(sc, "posts", "", "light"), F.decks_web(sc, "posts", "", "strong"), F.decks_web(sc, "posts", "", "push", odd)]:
			out.append(F.double(sc, d.family, d.name + ", the road on posts", none, stand, d))
	# Each deck on its own, nothing between them.
	var top_own := [none] + _some(above, 14) + [F.truss(sc, -24.0, "warren", "light", "light"), F.truss(sc, -24.0, "pratt", "strong", "strong"),
		F.truss(sc, -30.0, "howe", "light", "light")]
	var low_own := [none] + _some(below, 12)
	for a in top_own:
		for b in low_own:
			if a.is_empty() and b.is_empty():
				continue
			out.append(F.double(sc, "each on its own", "Each deck on its own bridge", a, [], b))
		# The lower deck on a low truss of its own, standing up between the decks.
		if not a.is_empty() and a.family != "truss below":
			for role in RIGID:
				out.append(F.double(sc, "each on its own", "Each deck on its own bridge", a, [], F.truss(low, 26.0, "warren", role, role)))
	# One arch for both.
	for rise in [46.0, 52.0, 82.0, 94.0, 104.0]:
		for rib in ["light", "strong", "push"]:
			for web in ["light", "strong", "pull"]:
				for braced in [false, true]:
					out.append(F.through_arch(sc, rise, rib, web, braced))
	# Hybrids: a truss between the decks and something above or below as well.
	var light := F.decks_web(sc, "warren", "light", "light")
	var pulled := F.decks_web(sc, "pratt", "pull", "light")
	for web in [light, pulled]:
		for role in RIGID:
			out.append(F.double(sc, "hybrid", "Truss between the decks and a king post", F.kingpost(sc, 42.0, false, role, role), web, none))
			out.append(F.double(sc, "hybrid", "Truss between the decks and cable stays", F.cable_stay(sc, 44.0, role, "pull", 2), web, none))
		for role in ["light", "push"]:
			out.append(F.double(sc, "hybrid", "Truss between the decks on knee braces", none, web, F.struts(low, 1, role)))
			out.append(F.double(sc, "hybrid", "Truss between the decks on an arch", none, web, F.arch(low, "parabola", role, "posts", "light")))
	for d in _some(below, 8):
		for a in _some(above, 8):
			out.append(F.double(sc, "hybrid", "Both decks held from above and below", a, F.decks_web(sc, "posts", "", "light"), d))
	# One piece weaker or stronger, or left out: the trusses between the decks,
	# and a few of each other kind.
	var bases := []
	for t in trusses:
		bases.append(F.double(sc, t[1], t[2], none, t[0], none))
	for d in _some(above, 8):
		bases.append(F.double(sc, d.family, d.name + ", the lower deck hung from it", d, F.decks_web(sc, "posts", "", "light"), none))
	for d in _some(below, 8):
		bases.append(F.double(sc, d.family, d.name + ", the road on posts", none, F.decks_web(sc, "posts", "", "light"), d))
	for rib in RIGID:
		bases.append(F.through_arch(sc, 100.0, rib, "light"))
		bases.append(F.through_arch(sc, 46.0, rib, "light"))
	for base in bases:
		for i in range(bays, base.pieces.size()):
			if (i - bays) % 3 == 0:
				out.append(F.swap(base, i, {light = "pull", strong = "light", pull = "light", push = "light"}[base.pieces[i][2]]))
			elif (i - bays) % 3 == 1:
				out.append(F.swap(base, i, {light = "strong", strong = "pull", pull = "strong", push = "strong"}[base.pieces[i][2]]))
			else:
				var flawed: Dictionary = base.duplicate(true)
				flawed.pieces.remove_at(i)
				flawed.name += ", one piece missing"
				flawed.variant = "missing piece"
				out.append(flawed)
	return out


## `n` of a list, evenly spread.
static func _some(list: Array, n: int) -> Array:
	var out := []
	for i in mini(n, list.size()):
		out.append(list[i * list.size() / n if list.size() > n else i])
	return out


## More designs, for a place whose pool lacked something (its `more`): sizes
## between those every place tries, and trusses with one piece stronger or
## weaker. They land between two loads of nearly the same weight, where a star
## count had one design or none (asked 2026-12-15: fill gaps with new designs).
static func _between(sc: Dictionary) -> Array:
	var out := []
	var bays: int = sc.bays
	var m := bays / 2
	for h in [36.0, 40.0, 52.0, 56.0, 68.0, -20.0, -25.0, -36.0, -50.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for chord in RIGID:
				for web in RIGID:
					out.append(F.truss(sc, h, pattern, chord, web))
	for h in [50.0, 70.0]:
		for queen in [false, true]:
			for top in ["light", "strong", "push"]:
				for strut in ["light", "strong", "pull"]:
					out.append(F.kingpost(sc, h, queen, top, strut))
	for rise in [32.0, 50.0, 70.0]:
		for rib in ["light", "strong", "push"]:
			for hangers in ["pull", "light", "strong"]:
				for braced in [false, true]:
					out.append(F.bowstring(sc, rise, rib, hangers, braced))
	for shape in [[25.0, 15.0], [35.0, 24.0], [48.0, 30.0]]:
		for chord in RIGID:
			for post in ["pull", "light", "strong"]:
				out.append(F.lens(sc, shape[0], shape[1], chord, post))
	# One piece, every one in turn, in the other material.
	for h in [44.0, 52.0, 60.0, -30.0, -44.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for role in RIGID:
				var base := F.truss(sc, h, pattern, role, role)
				if base.is_empty():
					continue
				for i in base.pieces.size():
					out.append(F.swap(base, i, "strong" if role == "light" else "light"))
	# Trusses under part of the road, alone and on knee braces: modest bridges,
	# most of which fail.
	for h in [-25.0, -36.0]:
		for pattern in ["warren", "pratt"]:
			for role in RIGID:
				for span in [[0, bays - 1], [1, bays - 1], [1, bays], [0, m + 1], [m, bays]]:
					var part := F.truss(sc, h, pattern, role, role, span[0], span[1])
					out.append(part)
					for sides in ["both", "left"]:
						out.append(F.combine(sc, part, F.struts(sc, 1, "light", sides), "Part truss on knee braces"))
	return out


## The scenario's rules. Returns why a design breaks them, or "" if it fits.
static func check(sc: Dictionary, d: Dictionary) -> String:
	var bays: int = sc.bays
	var pts := Builder.deck(sc)
	for j in d.joints:
		pts.append(Vector2(j[0], j[1]))
	var degree := {}
	for p in d.pieces:
		degree[p[0]] = degree.get(p[0], 0) + 1
		degree[p[1]] = degree.get(p[1], 0) + 1
	for i in range(bays + 1, pts.size()):
		var p: Vector2 = pts[i]
		var pinned := Builder.is_anchor(sc, p.x, p.y)
		if not pinned and _in_ground(sc, p, -1.0):
			return "joint in the ground"
		if not pinned and degree.get(i, 0) < 2:
			return "loose joint"
		if p.y > sc.water + 1.0 and not pinned:
			return "joint under water"
		if sc.has("clear_floor") and not pinned and p.y > sc.water - sc.clear_floor:
			return "touches the floor"
	for p in d.pieces:
		var a: Vector2 = pts[p[0]]
		var b: Vector2 = pts[p[1]]
		var length := a.distance_to(b)
		if length < 1.0:
			return "zero-length piece"
		if length > (MAX_CABLE if p[2] == "pull" else MAX_RIGID):
			return "piece too long"
		for k in range(1, 10):
			var q := a.lerp(b, k / 10.0)
			if _in_ground(sc, q, 1.0):
				return "piece through the ground"
			if q.y > sc.water + 1.0:
				return "piece under water"
			# Near an anchor low down, a piece may reach it.
			if sc.has("clear_floor") and q.y > sc.water - sc.clear_floor \
					and not (_pinned_end(sc, a, q) or _pinned_end(sc, b, q)):
				return "touches the floor"
			for c in sc.get("keep_clear", []):
				if c.rect.grow(-0.5).has_point(q):
					return "piece in a keep-clear area"
	return ""


## Whether q is on the last stretch of a piece down to its anchor at `end`.
static func _pinned_end(sc: Dictionary, end: Vector2, q: Vector2) -> bool:
	return end.y > sc.water - sc.clear_floor - 8.0 and Builder.is_anchor(sc, end.x, end.y) and q.distance_to(end) < 20.0


## True if p is inside the ground by more than `margin` (a negative margin
## also catches points on the surface).
static func _in_ground(sc: Dictionary, p: Vector2, margin: float) -> bool:
	var length: float = sc.bays * 50.0
	var bottom: float = maxf(sc.left.bottom, sc.right.bottom)
	if p.y > bottom - margin:
		return true
	for side in [0, 1]:
		var bank: Dictionary = sc.left if side == 0 else sc.right
		var x0 := 0.0 if side == 0 else length
		var y0: float = 0.0 if side == 0 else sc.rise
		var out := -1.0 if side == 0 else 1.0     # direction away from the gap
		var toe := 48.0 if bank.kind == "earth" else 0.0
		# Depth into the bank: past the face (or slope) and below the road.
		var below := p.y - y0
		if below <= margin:
			continue
		var face_x := x0 - out * toe * clampf(below / (bank.bottom - y0), 0.0, 1.0)
		if (p.x - face_x) * out > margin:
			return true
	for pier in sc.get("piers", []):
		var hw: float = pier.w / 2.0
		if p.y > pier.top + margin and absf(p.x - pier.x) < hw * 0.8 - margin:
			return true
	for l in sc.get("ledges", []):
		if p.y > l.top + margin and p.x > l.x0 + margin and p.x < l.x1 - margin:
			return true
	if sc.has("crag"):
		if p.x < sc.crag.face - margin and p.y > sc.crag.top + margin and p.y < 0.0:
			return true
	if sc.has("crag_right"):
		if p.x > sc.crag_right.face + margin and p.y > sc.crag_right.top + margin and p.y < sc.rise:
			return true
	return false


## The edge of the `which`-th terrace, the highest first.
static func _ledge_pin(sc: Dictionary, which: int) -> Vector2:
	return Vector2(sc.ledges[which].x0, sc.ledges[which].top)


## A bridge with towers of its own where stone ones already stand.
static func _in_a_tower(sc: Dictionary, d: Dictionary) -> bool:
	for t in sc.get("towers", []) + sc.get("ruins", []):
		for j in d.joints:
			if absf(j[0] - t.x) < 1.0 and j[1] < 0.0 and not Builder.is_anchor(sc, j[0], j[1]):
				return true
	# Or where the bed's post stands (Bunk bed): its hooks are there instead.
	if sc.has("post"):
		for j in d.joints:
			if absf(j[0] - sc.post.x) < 1.0 and j[1] < 0.0 and not Builder.is_anchor(sc, j[0], j[1]):
				return true
	# Or where a great tree stands on the bank.
	for t in sc.get("trees", []):
		for j in d.joints:
			if absf(j[0] - t.x) < 1.0 and j[1] < (0.0 if t.x < 1.0 else float(sc.rise)) and not Builder.is_anchor(sc, j[0], j[1]):
				return true
	# The same stays and chains, but with a tower piece up the stone one.
	if sc.has("towers") or sc.has("ruins"):
		for p in d.pieces:
			if p[0] in [0, int(sc.bays)] and p[1] > int(sc.bays):
				var j: Array = d.joints[p[1] - int(sc.bays) - 1]
				if j[1] < 0.0 and Builder.is_anchor(sc, j[0], j[1]):
					return true
	return false


## Joints on a 1/1024 grid: such a number has at most 10 decimals, so the saved
## JSON (14 decimals) holds it exactly and the game runs the very design that
## was labelled. Unsnapped, a joint was rounded on saving (by up to 1e-14),
## which moved a few failure times.
const GRID := 1024.0


static func _snap_joints(d: Dictionary) -> void:
	for j in d.joints:
		# + 0.0: no -0.0, which JSON saves as 0.
		j[0] = roundf(j[0] * GRID) / GRID + 0.0
		j[1] = roundf(j[1] * GRID) / GRID + 0.0


static func _key(d: Dictionary) -> String:
	var parts := []
	for j in d.joints:
		parts.append("%.1f,%.1f" % [j[0], j[1]])
	var ps := []
	for p in d.pieces:
		ps.append("%d-%d-%s" % [mini(p[0], p[1]), maxi(p[0], p[1]), p[2]])
	ps.sort()
	return ";".join(parts) + "|" + ";".join(ps)


## How strong a design looks, before anyone sees it tested: how much material
## it has, with steel and stone counting for more than timber and cable, per
## bay of span. Hard levels pick designs whose results go against this.
static func looks_strong(sc: Dictionary, d: Dictionary) -> float:
	var weight := {light = 1.0, strong = 1.6, pull = 0.35, push = 1.8, deck = 0.0}
	var pts := Builder.deck(sc)
	for j in d.joints:
		pts.append(Vector2(j[0], j[1]))
	var total := 0.0
	for p in d.pieces:
		total += pts[p[0]].distance_to(pts[p[1]]) * weight[p[2]]
	return snappedf(total / (sc.bays * 50.0), 0.01)


## Pieces per role, for filtering and for the review sheet.
static func _materials(d: Dictionary) -> Dictionary:
	var m := {}
	for p in d.pieces:
		if p[2] == "deck":
			continue
		m[p[2]] = m.get(p[2], 0) + 1
	return m
