extends RefCounted
## Bridge families: each makes a design (see design_builder.gd) that fits a
## scenario, from a few settings. The generator calls these with many settings,
## material mixes and flaws; the simulation decides what holds.
##
## Every function returns {} when the family does not fit the scenario (for
## example an arch where there are no cliff faces to spring from).
## Roles: "light", "strong", "pull", "push".

const Builder := preload("res://sim/design_builder.gd")
const Sim := preload("res://sim/bridge_sim.gd")


## The road alone, no structure.
static func deck_only(_sc: Dictionary) -> Dictionary:
	return _design("deck only", "The road alone", [], [])


## A truss above the road (height > 0) or hung below it (height < 0).
## pattern: "warren" (zigzag diagonals, top joints over the middle of each bay),
## "pratt" (posts, diagonals sloping down to the middle: pulled under load),
## "howe" (posts, diagonals sloping up to the middle: pushed under load).
## from_bay / to_bay limit it to part of the span (a truss that stops short).
static func truss(sc: Dictionary, height: float, pattern: String, chord: String, web: String,
		from_bay := 0, to_bay := -1) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	if to_bay < 0:
		to_bay = bays
	var joints := []
	var pieces := []
	var first := bays + 1
	if pattern == "warren":
		for k in range(from_bay, to_bay):
			var mid: Vector2 = (d[k] + d[k + 1]) / 2.0
			joints.append([mid.x, mid.y - height])
		for i in to_bay - from_bay:
			var k := from_bay + i
			var top := first + i
			pieces.append([k, top, web])
			pieces.append([top, k + 1, web])
			if i > 0:
				pieces.append([top - 1, top, chord])
	else:
		# Top joints over the inner deck joints; the end diagonals run from the
		# first and last deck joints up to them.
		var ids := {}
		for k in range(from_bay + 1, to_bay):
			joints.append([d[k].x, d[k].y - height])
			ids[k] = first + joints.size() - 1
		if ids.is_empty():
			return {}
		pieces.append([from_bay, ids[from_bay + 1], chord])
		pieces.append([to_bay, ids[to_bay - 1], chord])
		var mid := (from_bay + to_bay) / 2.0
		for k in range(from_bay + 1, to_bay):
			pieces.append([k, ids[k], web])            # post
			if k + 1 < to_bay:
				pieces.append([ids[k], ids[k + 1], chord])
				# The diagonal in the panel from k to k + 1.
				var toward_middle := k + 0.5 < mid
				var down_in := (pattern == "pratt") == toward_middle
				if down_in:
					pieces.append([ids[k], k + 1, web])
				else:
					pieces.append([k, ids[k + 1], web])
	var where := "above" if height > 0.0 else "below"
	var name := "%s truss %s" % [pattern.capitalize(), where]
	if from_bay > 0 or to_bay < bays:
		name += ", stopping short"
	return _design("truss " + where, name, joints, pieces)


## King post (one peak over the middle) or queen post (a flat top over the
## middle third), above the road.
static func kingpost(sc: Dictionary, height: float, queen: bool, top: String, struts: String) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := []
	var pieces := []
	var first := bays + 1
	if not queen:
		var m := bays / 2
		joints.append([d[m].x, d[m].y - height])
		pieces.append([0, first, top])
		pieces.append([bays, first, top])
		pieces.append([m, first, struts])
		if bays >= 4:
			pieces.append([m - 1, first, struts])
			pieces.append([m + 1, first, struts])
		return _design("king post", "King post", joints, pieces)
	var a := maxi(1, bays / 3)
	var b := bays - a
	joints.append([d[a].x, d[a].y - height])
	joints.append([d[b].x, d[b].y - height])
	pieces.append([0, first, top])
	pieces.append([first, first + 1, top])
	pieces.append([first + 1, bays, top])
	pieces.append([a, first, struts])
	pieces.append([b, first + 1, struts])
	pieces.append([a, first + 1, struts])
	return _design("queen post", "Queen post", joints, pieces)


## An arch under the road, springing from the deepest cliff face anchors.
## shape "parabola", or "loads": shaped by its own weight, the line a stone
## arch must follow. web: "posts" (a post to every deck joint), "braced" (one
## diagonal per panel as well), "solid" (both diagonals: a spandrel wall, which
## pieces that only push need, since one diagonal is always being pushed).
static func arch(sc: Dictionary, shape: String, rib: String, web: String, web_role: String,
		crown_gap := 12.0) -> Dictionary:
	var left := _deepest_face(sc, 0.0)
	var right := _deepest_face(sc, sc.bays * 50.0)
	if left == Vector2.INF or right == Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var ys := _arch_heights(sc, left, right, shape, rib, web, web_role, crown_gap)
	var joints := [[left.x, left.y], [right.x, right.y]]
	var spring_l: int = bays + 1
	var spring_r: int = bays + 2
	for k in range(1, bays):
		joints.append([d[k].x, ys[k]])
	var rib_id := func(k: int) -> int:
		if k <= 0:
			return spring_l
		if k >= bays:
			return spring_r
		return bays + 2 + k
	var pieces := []
	for k in bays:
		pieces.append([rib_id.call(k), rib_id.call(k + 1), rib])
	for k in range(1, bays):
		pieces.append([k, rib_id.call(k), web_role])
	if web == "braced" or web == "solid":
		for k in range(1, bays + 1):
			# Diagonal from the deck joint nearer the bank down to the rib.
			if k <= bays / 2:
				pieces.append([k - 1, rib_id.call(k), web_role])
			else:
				pieces.append([k, rib_id.call(k - 1), web_role])
			if web == "solid":
				if k <= bays / 2:
					pieces.append([k, rib_id.call(k - 1), web_role])
				else:
					pieces.append([k - 1, rib_id.call(k), web_role])
	var name := "%s arch" % ("Load-shaped" if shape == "loads" else "Curved")
	name += {posts = " on posts", braced = ", braced", solid = " with solid spandrels"}[web]
	return _design("arch", name, joints, pieces)


## Knee braces: struts from the cliff faces up to the deck joints nearest each
## bank. reach: how many deck joints each side props. sides: "both", "left" or "right".
## centre: a braced point under the middle, joined to the inner struts.
static func struts(sc: Dictionary, reach: int, role: String, sides := "both", centre := false) -> Dictionary:
	var left := _deepest_face(sc, 0.0)
	var right := _deepest_face(sc, sc.bays * 50.0)
	var bays: int = sc.bays
	var joints := []
	var pieces := []
	var first := bays + 1
	if sides == "right":
		if right == Vector2.INF:
			return {}
		for k in range(1, reach + 1):
			pieces.append([first, bays - k, role])
		return _design("knee braces", "Knee braces on one bank", [[right.x, right.y]], pieces)
	if left == Vector2.INF:
		return {}
	joints.append([left.x, left.y])
	for k in range(1, reach + 1):
		pieces.append([first, k, role])
	if sides == "both":
		if right == Vector2.INF:
			return {}
		joints.append([right.x, right.y])
		for k in range(1, reach + 1):
			pieces.append([first + 1, bays - k, role])
	if centre and sides == "both":
		var d := Builder.deck(sc)
		var m := bays / 2
		joints.append([d[m].x, d[m].y + 34.0])
		var c := first + 2
		pieces.append([reach, c, role])
		pieces.append([bays - reach, c, role])
		pieces.append([m, c, role])
	var name := "Knee braces" if sides == "both" else "Knee braces on one bank"
	if centre:
		name += " with a braced middle"
	return _design("knee braces", name, joints, pieces)


## A bracket: a truss under the road standing out from one bank only (the right
## one, where only that side has faces to pin to), its lower chord rising from
## the deepest pin to meet the road `reach` bays out.
static func bracket(sc: Dictionary, reach: int, chord: String, web: String, braced := false) -> Dictionary:
	var length: float = sc.bays * 50.0
	var foot := _deepest_face(sc, length)
	if foot == Vector2.INF or _deepest_face(sc, 0.0) != Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := [[foot.x, foot.y]]
	var pieces := []
	var prev := bays + 1
	for i in range(1, reach + 1):
		var k := bays - i
		var id := k
		if i < reach:
			joints.append([d[k].x, lerpf(foot.y, d[bays - reach].y, float(i) / reach)])
			id = bays + joints.size()
			pieces.append([k, id, web])
			pieces.append([k + 1, id, web])
			if braced:
				pieces.append([k, prev, web])
		pieces.append([prev, id, chord])
		prev = id
	return _design("bracket", "Bracket from one bank" + (", braced" if braced else ""), joints, pieces)


## The same from the left bank, where both banks have faces (Waterfall): the
## lower chord rises from the left's deepest pin to the road `reach` bays out,
## straight, or curved up like half an arch (`bow`, in px, at its middle).
static func left_bracket(sc: Dictionary, reach: int, chord: String, web: String, bow := 0.0, braced := false) -> Dictionary:
	var foot := _deepest_face(sc, 0.0)
	if foot == Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := [[foot.x, foot.y]]
	var pieces := []
	var prev := bays + 1
	for k in range(1, reach + 1):
		var id := k
		if k < reach:
			var t := float(k) / reach
			joints.append([d[k].x, lerpf(foot.y, d[reach].y, t) - bow * 4.0 * t * (1.0 - t)])
			id = bays + joints.size()
			pieces.append([k, id, web])
			pieces.append([k - 1, id, web])
			if braced:
				pieces.append([k, prev, web])
		pieces.append([prev, id, chord])
		prev = id
	return _design("bracket", ("Half arch from one bank" if bow > 0.0 else "Bracket from one bank") + (", braced" if braced else ""), joints, pieces)


## A strut from the left bank that branches like a tree: one or two trunks from
## its pins to a fork, and from the fork a branch to each deck joint up to
## `reach`. Where the straight struts would be too long for one piece (Waterfall).
static func left_tree(sc: Dictionary, fork: Vector2, reach: int, role: String, branch: String, both := false) -> Dictionary:
	var pins := []
	for a in sc.anchors:
		if a[2] == "face" and absf(a[0]) < 0.5:
			pins.append(a)
	if pins.is_empty():
		return {}
	pins.sort_custom(func(a, b): return a[1] > b[1])
	var first: int = sc.bays + 1
	var joints := [[pins[0][0], pins[0][1]], [fork.x, fork.y]]
	var pieces := [[first, first + 1, role]]
	for k in range(1, reach + 1):
		pieces.append([first + 1, k, branch])
	if both and pins.size() > 1:
		joints.append([pins[1][0], pins[1][1]])
		pieces.append([first + 2, first + 1, role])
	return _design("knee braces", "Branching brace on one bank", joints, pieces)


## Props from one bank's faces to the deck joints nearest it, the deepest pin
## to the nearest joint (the right bank, when the left has nothing to pin to).
static func one_side_props(sc: Dictionary, reach: int, role: String) -> Dictionary:
	var length: float = sc.bays * 50.0
	if _deepest_face(sc, 0.0) != Vector2.INF:
		return {}
	var pins := []
	for a in sc.anchors:
		if a[2] == "face" and absf(a[0] - length) < 0.5:
			pins.append(a)
	if pins.size() < reach:
		return {}
	pins.sort_custom(func(a, b): return a[1] > b[1])
	var joints := []
	var pieces := []
	for k in reach:
		joints.append([pins[k][0], pins[k][1]])
		pieces.append([int(sc.bays) + 1 + k, int(sc.bays) - 1 - k, role])
	return _design("knee braces", "Knee braces on one bank", joints, pieces)


## Towers on the road ends, tied back to the anchor a bay behind, with cables
## fanning from the top. reach: deck joints each tower holds up. sides: "both"
## or "left".
static func cable_stay(sc: Dictionary, height: float, tower: String, cable: String, reach := -1,
		sides := "both") -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var length := bays * 50.0
	if reach < 0:
		reach = ceili(bays / 2.0)
	var joints := []
	var pieces := []
	var next: int = bays + 1
	var built := 0
	for side in ([0, 1] if sides == "both" else [1] if sides == "right" else [0]):
		var end: int = 0 if side == 0 else bays
		var back := Vector2(-50.0, d[0].y) if side == 0 else Vector2(length + 50.0, d[bays].y)
		if not Builder.is_anchor(sc, back.x, back.y):
			continue
		var top: Vector2 = d[end] + Vector2(0, -height)
		joints.append([top.x, top.y])
		joints.append([back.x, back.y])
		var t_id := next
		next += 2
		pieces.append([end, t_id, tower])
		pieces.append([t_id, t_id + 1, cable])
		for k in range(1, reach + 1):
			pieces.append([t_id, k if side == 0 else bays - k, cable])
		built += 1
	if built == 0 or (sides == "both" and built < 2):
		return {}
	var name := "Cable stays" if sides == "both" else "Cable stays from one bank"
	return _design("cable stay", name, joints, pieces)


## Stays from hooks high on a crag over the road (the scenario's "hook"
## anchors) out to the deck joints. pattern "fan": the lower hook holds the
## nearer joints, the higher hook the further ones; "double": both hooks hold
## every joint out to `reach`. stay: the stays' material (cables, or rigid
## pieces that can also push). sides: "left", "right" or "both": which bank's
## hooks (Between the mills has them on both).
static func crag_stays(sc: Dictionary, stay: String, reach: int, pattern := "fan", sides := "left") -> Dictionary:
	var bays: int = sc.bays
	var mid := bays * 25.0
	reach = mini(reach, bays - 1)
	var joints := []
	var pieces := []
	var split := ceili(reach / 2.0)
	for side in (["left", "right"] if sides == "both" else [sides]):
		var hooks := []
		for a in sc.anchors:
			if a[2] == "hook" and (a[0] < mid) == (side == "left"):
				hooks.append(Vector2(a[0], a[1]))
		if hooks.size() < 2:
			return {}
		hooks.sort_custom(func(a, b): return a.y > b.y)    # the lower hook first
		var low := bays + 1 + joints.size()
		var high := low + 1
		joints.append([hooks[0].x, hooks[0].y])
		joints.append([hooks[1].x, hooks[1].y])
		for n in range(1, reach + 1):
			var k := n if side == "left" else bays - n
			if pattern == "double":
				pieces.append([low, k, stay])
				pieces.append([high, k, stay])
			else:
				pieces.append([low if n <= split else high, k, stay])
	var name := "Crag stays" if pattern == "fan" else "Crag stays, doubled"
	if sc.has("trees"):
		name = "Rope stays from the tree" if pattern == "fan" else "Rope stays from the tree, doubled"
	if sc.has("post"):
		name = "Cable stays from the post" if pattern == "fan" else "Cable stays from the post, doubled"
	if sc.has("crag_right"):
		name = "Cable stays from %s" % {left = "the left wall", right = "the right wall", both = "both walls"}[sides]
		if pattern != "fan":
			name += ", doubled"
	return _design("crag stays", name, joints, pieces)


## Chains hung between two towers that already stand on the banks (the
## scenario's `towers`, their tops its "hook" anchors): the main chain sagging
## `sag` between them, hangers down to every deck joint. from / to: only the
## hangers of those deck joints (a chain that holds part of the road).
static func tower_chain(sc: Dictionary, sag: float, chain: String, hanger: String, from := 1, to := -1) -> Dictionary:
	var tops := _tower_tops(sc)
	if tops.size() < 2:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	if to < 0:
		to = bays - 1
	var first := bays + 1
	var joints := [[tops[0].x, tops[0].y], [tops[1].x, tops[1].y]]
	var pieces := []
	var prev := first
	for k in range(1, bays):
		var u := float(k) / bays
		var y: float = lerpf(tops[0].y, tops[1].y, u) + sag * 4.0 * u * (1.0 - u)
		joints.append([d[k].x, minf(y, d[k].y - 8.0)])
		var id := bays + joints.size()
		pieces.append([prev, id, chain])
		if k >= from and k <= to:
			pieces.append([id, k, hanger])
		prev = id
	pieces.append([prev, first + 1, chain])
	var name := "Chain bridge"
	if from > 1 or to < bays - 1:
		name += ", hung in the middle"
	return _design("suspension", name, joints, pieces)


## Stays from the tops of the standing towers straight down to the deck joints,
## out to `reach` from each. skip: leave out the nearest joints. sides: "both"
## or "left".
static func tower_stays(sc: Dictionary, reach: int, stay: String, sides := "both", skip := 0) -> Dictionary:
	var tops := _tower_tops(sc)
	if tops.size() < 2:
		return {}
	var bays: int = sc.bays
	var joints := []
	var pieces := []
	for side in ([0, 1] if sides == "both" else [0]):
		joints.append([tops[side].x, tops[side].y])
		for n in range(1 + skip, mini(reach, bays - 1) + 1):
			pieces.append([bays + joints.size(), n if side == 0 else bays - n, stay])
	var name := "Cable stays from the towers" if sides == "both" else "Cable stays from one tower"
	return _design("cable stay", name, joints, pieces)


static func _tower_tops(sc: Dictionary) -> Array:
	if not sc.has("towers") and not sc.has("ruins"):
		return []
	var tops := []
	for a in sc.anchors:
		if a[2] == "hook":
			tops.append(Vector2(a[0], a[1]))
	tops.sort_custom(func(a, b): return a.x < b.x)
	return tops


## An arch from the left bank's face to a stump in the river, then struts from
## the stump to the next `reach` deck joints (a weak far bank that cannot take
## an arch).
static func arch_to_pier(sc: Dictionary, rib: String, web_role: String, crown_gap: float, reach: int, braced := false) -> Dictionary:
	var left := _deepest_face(sc, 0.0)
	var stump := Vector2.INF
	for a in sc.anchors:
		if a[2] == "pier":
			stump = Vector2(a[0], a[1])
	if left == Vector2.INF or stump == Vector2.INF or _deepest_face(sc, sc.bays * 50.0) != Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var k1 := roundi(stump.x / 50.0)
	var joints := [[left.x, left.y], [stump.x, stump.y]]
	var pieces := []
	var prev := bays + 1
	for k in range(1, k1):
		var t: float = (d[k].x - left.x) / (stump.x - left.x)
		var y := lerpf(lerpf(left.y, stump.y, t), d[k].y + crown_gap, 4.0 * t * (1.0 - t))
		joints.append([d[k].x, y])
		var id := bays + joints.size()
		pieces.append([prev, id, rib])
		pieces.append([k, id, web_role])
		if braced:
			if k < k1 - 1:
				pieces.append([k + 1, id, web_role])
			else:
				pieces.append([k1, id, web_role])
		prev = id
	pieces.append([prev, bays + 2, rib])
	pieces.append([k1, bays + 2, web_role])
	for n in range(1, reach + 1):
		pieces.append([k1 + n, bays + 2, web_role])
	return _design("arch", "Arch to the stump" + (", braced" if braced else ""), joints, pieces)


## Props standing on the edges of the bank's terraces (`ledges`; which of them):
## straight up to the road, or (braced 1) also one joint further out, or (2)
## leaning out only.
static func ledge_props(sc: Dictionary, which: Array, role: String, braced := 0) -> Dictionary:
	var joints := []
	var pieces := []
	for w: int in which:
		var l: Dictionary = sc.ledges[w]
		var k := roundi(l.x0 / 50.0)
		joints.append([l.x0, l.top])
		var id: int = sc.bays + joints.size()
		if braced < 2:
			pieces.append([k, id, role])
		if braced > 0:
			pieces.append([k - 1, id, role])
	return _design("knee braces", "Props on the terraces" + ["", ", braced", ", leaning out"][braced], joints, pieces)


## A pillar on each rock in the river (or only those in `only`), with struts to
## the next `reach` deck joints either side.
static func pier_fans(sc: Dictionary, role: String, reach := 0, only := []) -> Dictionary:
	var joints := []
	var pieces := []
	for i in sc.piers.size():
		if not only.is_empty() and not i in only:
			continue
		var k := roundi(sc.piers[i].x / 50.0)
		joints.append([sc.piers[i].x, sc.piers[i].top])
		var id: int = sc.bays + joints.size()
		pieces.append([k, id, role])
		for n in range(1, reach + 1):
			for to in [k - n, k + n]:
				# Not past the middle of the span: the next rock's do that.
				if to > 0 and to < sc.bays and not pieces.any(func(p): return p[0] == to) \
						and not sc.piers.any(func(q): return roundi(q.x / 50.0) == to):
					pieces.append([to, id, role])
	return _design("pillars", "Pillars on the rocks" + ["", ", braced", ", widely braced"][reach], joints, pieces)


## The design as seen in a mirror, for a place that is the same on both sides
## (level road): what stands on the left bank then stands on the right.
static func mirror(sc: Dictionary, design: Dictionary) -> Dictionary:
	if design.is_empty():
		return {}
	var bays: int = sc.bays
	var out := design.duplicate(true)
	for j in out.joints:
		j[0] = bays * 50.0 - j[0]
	for p in out.pieces:
		for i in 2:
			if p[i] <= bays:
				p[i] = bays - p[i]
	return out


## Struts from one firm point (`pin`) to the deck joints `ks`.
static func pin_props(sc: Dictionary, pin: Vector2, ks: Array, role: String) -> Dictionary:
	return _design("knee braces", "Props from the bank", [[pin.x, pin.y]], ks.map(func(k): return [int(sc.bays) + 1, k, role]))


## A strut from `pin` up to `fork`, branching there to the deck joints `ks`;
## second: another trunk, from a higher pin.
static func pin_tree(sc: Dictionary, pin: Vector2, fork: Vector2, ks: Array, role: String, branch: String, second := Vector2.INF) -> Dictionary:
	var first: int = sc.bays + 1
	var joints := [[pin.x, pin.y], [fork.x, fork.y]]
	var pieces := [[first, first + 1, role]]
	for k in ks:
		pieces.append([first + 1, k, branch])
	if second != Vector2.INF:
		joints.append([second.x, second.y])
		pieces.append([first + 2, first + 1, role])
	return _design("knee braces", "Branching brace on one bank", joints, pieces)


## A frame of two struts and a beam between them, under the road: from `a` up
## to under deck joint k0, along to under k1, down to `b`; a post to every deck
## joint over the beam, and to the struts' feet where they stand under one.
static func strut_frame(sc: Dictionary, a: Vector2, b: Vector2, k0: int, k1: int, drop: float, role: String, post: String, braced := false) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var first := bays + 1
	var joints := [[a.x, a.y], [b.x, b.y]]
	var pieces := []
	var prev := first
	for k in range(k0, k1 + 1):
		joints.append([d[k].x, d[k].y + drop])
		var id := bays + joints.size()
		pieces.append([prev, id, role])
		pieces.append([k, id, post])
		if braced and k > k0:
			pieces.append([k - 1 if 2 * k <= k0 + k1 + 1 else k, id if 2 * k <= k0 + k1 + 1 else prev, post])
		prev = id
	pieces.append([prev, first + 1, role])
	for q in [[a, first], [b, first + 1]]:
		var k := roundi(q[0].x / 50.0)
		if k > 0 and k < bays:
			pieces.append([k, q[1], post])
	return _design("arch", "Strutted frame under the road" + (", braced" if braced else ""), joints, pieces)


## A bowstring over part of the road only, from deck joint k0 to k1.
static func part_bow(sc: Dictionary, k0: int, k1: int, rise: float, rib: String, hangers: String, braced := false) -> Dictionary:
	var d := Builder.deck(sc)
	var first: int = sc.bays + 1
	var joints := []
	var pieces := []
	var n := k1 - k0
	var top := func(k: int) -> int:
		return k if k == k0 or k == k1 else first + k - k0 - 1
	for k in range(k0 + 1, k1):
		var u := float(k - k0) / n
		joints.append([d[k].x, d[k].y - rise * 4.0 * u * (1.0 - u)])
	for k in range(k0, k1):
		pieces.append([top.call(k), top.call(k + 1), rib])
	for k in range(k0 + 1, k1):
		pieces.append([top.call(k), k, hangers])
		if braced:
			if k + 1 < k1:
				pieces.append([top.call(k), k + 1, hangers])
			if k - 1 > k0:
				pieces.append([top.call(k), k - 1, hangers])
	return _design("bowstring", "Bowstring arch over part of the road" + (", braced" if braced else ""), joints, pieces)


## Ropes from one hook beside a road end (a tree's, a ruin's) to the deck
## joints `from` to `to`, counted from that end.
static func hook_ropes(sc: Dictionary, side: String, from: int, to: int, role := "pull") -> Dictionary:
	var bays: int = sc.bays
	for a in sc.anchors:
		if a[2] == "hook" and (a[0] < bays * 25.0) == (side == "left"):
			var pieces := []
			for n in range(from, mini(to, bays - 1) + 1):
				pieces.append([bays + 1, n if side == "left" else bays - n, role])
			return _design("rope stays", "Rope stays from one side", [[a[0], a[1]]], pieces)
	return {}


## An arch under the road between any two anchors, posts from the rib up to the
## deck joints; braced: a diagonal in each bay too.
static func arch_between(sc: Dictionary, a: Vector2, b: Vector2, rib: String, web_role: String, crown_gap: float, braced := false) -> Dictionary:
	if a == Vector2.INF or b == Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var k0 := roundi(a.x / 50.0)
	var k1 := roundi(b.x / 50.0)
	var joints := [[a.x, a.y], [b.x, b.y]]
	var pieces := []
	var prev := bays + 1
	for k in range(k0 + 1, k1):
		var t: float = (d[k].x - a.x) / (b.x - a.x)
		joints.append([d[k].x, lerpf(lerpf(a.y, b.y, t), d[k].y + crown_gap, 4.0 * t * (1.0 - t))])
		var id := bays + joints.size()
		pieces.append([prev, id, rib])
		pieces.append([k, id, web_role])
		if braced:
			pieces.append([k - 1 if 2 * k <= k0 + k1 else k + 1, id, web_role])
		prev = id
	pieces.append([prev, bays + 2, rib])
	if k1 < bays:
		pieces.append([k1, bays + 2, web_role])
	if k0 > 0:
		pieces.append([k0, bays + 1, web_role])
	return _design("arch", "Arch under the road" + (", braced" if braced else ""), joints, pieces)


## A suspension bridge: towers on the road ends, a main cable sagging between
## their tops, hangers down to every deck joint, backstays to the anchors.
static func suspension(sc: Dictionary, height: float, sag: float, tower: String, cable: String) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var length := bays * 50.0
	var backs := [Vector2(-50.0, d[0].y), Vector2(length + 50.0, d[bays].y)]
	for b: Vector2 in backs:
		if not Builder.is_anchor(sc, b.x, b.y):
			return {}
	var first := bays + 1
	var joints := [[d[0].x, d[0].y - height], [d[bays].x, d[bays].y - height],
		[backs[0].x, backs[0].y], [backs[1].x, backs[1].y]]
	var tl := first
	var tr := first + 1
	var pieces := [[0, tl, tower], [bays, tr, tower], [tl, first + 2, cable], [tr, first + 3, cable]]
	var prev := tl
	for k in range(1, bays):
		var u := float(k) / bays
		var top_y: float = lerpf(d[0].y - height, d[bays].y - height, u) + sag * 4.0 * u * (1.0 - u)
		joints.append([d[k].x, minf(top_y, d[k].y - 8.0)])
		var id := first + joints.size() - 1
		pieces.append([prev, id, cable])
		pieces.append([id, k, cable])
		prev = id
	pieces.append([prev, tr, cable])
	return _design("suspension", "Suspension", joints, pieces)


## A bowstring: an arch above the road from one road end to the other, the
## road hung from it. The road ties the arch's ends, so it needs no cliff
## faces. braced: diagonal hangers as well (a network arch).
static func bowstring(sc: Dictionary, rise: float, rib: String, hangers: String, braced := false) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := []
	var first := bays + 1
	for k in range(1, bays):
		var u := float(k) / bays
		joints.append([d[k].x, d[k].y - rise * 4.0 * u * (1.0 - u)])
	var top := func(k: int) -> int:
		if k <= 0:
			return 0
		if k >= bays:
			return bays
		return first + k - 1
	var pieces := []
	for k in bays:
		pieces.append([top.call(k), top.call(k + 1), rib])
	for k in range(1, bays):
		pieces.append([top.call(k), k, hangers])
		if braced:
			if k + 1 < bays:
				pieces.append([top.call(k), k + 1, hangers])
			if k - 1 > 0:
				pieces.append([top.call(k), k - 1, hangers])
	return _design("bowstring", "Bowstring arch" + (", braced" if braced else ""), joints, pieces)


## A lens truss: one chord curving up over the road, one curving down under it,
## both meeting the road at its ends, with posts through every deck joint.
static func lens(sc: Dictionary, up: float, down: float, chord: String, post: String) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := []
	var first := bays + 1
	for k in range(1, bays):
		var u := float(k) / bays
		joints.append([d[k].x, d[k].y - up * 4.0 * u * (1.0 - u)])
	for k in range(1, bays):
		var u := float(k) / bays
		joints.append([d[k].x, d[k].y + down * 4.0 * u * (1.0 - u)])
	var top := func(k: int) -> int:
		return 0 if k <= 0 else (bays if k >= bays else first + k - 1)
	var bottom := func(k: int) -> int:
		return 0 if k <= 0 else (bays if k >= bays else first + bays - 1 + k - 1)
	var pieces := []
	for k in bays:
		pieces.append([top.call(k), top.call(k + 1), chord])
		pieces.append([bottom.call(k), bottom.call(k + 1), chord])
	for k in range(1, bays):
		pieces.append([top.call(k), k, post])
		pieces.append([bottom.call(k), k, post])
	return _design("lens truss", "Lens truss", joints, pieces)


## Two designs on the same scenario as one. Joints in the same place are shared.
static func combine(sc: Dictionary, a: Dictionary, b: Dictionary, name: String) -> Dictionary:
	if a.is_empty() or b.is_empty():
		return {}
	var bays: int = sc.bays
	var out := a.duplicate(true)
	var map := {}
	for i in b.joints.size():
		var j: Array = b.joints[i]
		var found := -1
		for n in out.joints.size():
			if absf(out.joints[n][0] - j[0]) < 0.5 and absf(out.joints[n][1] - j[1]) < 0.5:
				found = n
		if found < 0:
			out.joints.append([j[0], j[1]])
			found = out.joints.size() - 1
		map[bays + 1 + i] = bays + 1 + found
	for p in b.pieces:
		out.pieces.append([map.get(p[0], p[0]), map.get(p[1], p[1]), p[2]])
	out.family = "hybrid"
	out.name = name
	out.variant = "hybrid"
	return out


## The same design with piece i in another material.
static func swap(design: Dictionary, i: int, role: String) -> Dictionary:
	if design.is_empty() or i >= design.pieces.size() or design.pieces[i][2] == role:
		return {}
	var out := design.duplicate(true)
	var was: String = out.pieces[i][2]
	out.pieces[i][2] = role
	var weaker := {strong = 3, light = 2, push = 2, pull = 1}
	var weak: bool = weaker.get(role, 0) < weaker.get(was, 0) or (role == "pull")
	out.variant = "weak link" if weak else "strong link"
	out.name += ", one %s piece in %s" % [was, role]
	return out


## Adds a post from every pier anchor up to the deck joint above it.
## The design standing on the rock in the river too: a pillar from the rock up
## to the deck joint above it; braced, also a strut to each deck joint either
## side.
static func with_piers(sc: Dictionary, design: Dictionary, role: String, braced := false) -> Dictionary:
	if design.is_empty():
		return design
	var out := design.duplicate(true)
	var added := false
	for a in sc.anchors:
		if a[2] != "pier":
			continue
		var k := roundi(a[0] / 50.0)
		out.joints.append([a[0], a[1]])
		var j: int = sc.bays + out.joints.size()
		out.pieces.append([k, j, role])
		if braced:
			out.pieces.append([k - 1, j, role])
			out.pieces.append([k + 1, j, role])
		added = true
	if not added:
		return {}
	out.name += " on a braced pillar" if braced else " on a pillar"
	return out


## Arches stepping across on two or more piers: one from the bank's face to the
## first pier, one from pier to pier, one to the far face. Crowns `crown_gap`
## under the road; posts from the ribs up to the deck joints, and a pillar on
## each pier. braced: a diagonal either side of each pillar, down to the rib.
static func arches(sc: Dictionary, rib: String, web_role: String, braced := false, crown_gap := 14.0) -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var springs := [_deepest_face(sc, 0.0)]
	for a in sc.anchors:
		if a[2] == "pier":
			springs.append(Vector2(a[0], a[1]))
	springs.append(_deepest_face(sc, bays * 50.0))
	if springs.size() < 3 or springs[0] == Vector2.INF or springs[-1] == Vector2.INF:
		return {}
	springs.sort_custom(func(a, b): return a.x < b.x)
	var joints := []
	var pieces := []
	for s: Vector2 in springs:
		joints.append([s.x, s.y])
	for i in springs.size() - 1:
		var a: Vector2 = springs[i]
		var b: Vector2 = springs[i + 1]
		var k0 := roundi(a.x / 50.0)
		var k1 := roundi(b.x / 50.0)
		var prev := bays + 1 + i
		for k in range(k0 + 1, k1):
			var t: float = (d[k].x - a.x) / (b.x - a.x)
			var crown: float = d[k].y + crown_gap
			# A parabola through both springings, its top at the crown.
			var y := lerpf(a.y, b.y, t)
			y = lerpf(y, crown, 4.0 * t * (1.0 - t))
			joints.append([d[k].x, y])
			var id := bays + joints.size()
			pieces.append([prev, id, rib])
			pieces.append([k, id, web_role])
			if braced:
				if k == k0 + 1 and k0 > 0:
					pieces.append([k0, id, web_role])
				if k == k1 - 1 and k1 < bays:
					pieces.append([k1, id, web_role])
			prev = id
		pieces.append([prev, bays + 2 + i, rib])
		if i > 0:
			pieces.append([k0, bays + 1 + i, web_role])
	return _design("arch", "Arches from pier to pier" + (", braced" if braced else ""), joints, pieces)


# ---------------------------------------------------------------- double deckers

## A double decker (the scenario's `deck2`): the lower deck's road and, around
## it, three parts, each of them optional: a design on the road above (`above`,
## made for `sc`), pieces between the decks (`between`, from decks_web) and a
## design on the lower deck (`below`, made for lower_scenario). The lower deck's
## joints come first, ids bays + 1 + k for deck joint k, its ends on the banks.
static func double(sc: Dictionary, family: String, name: String, above: Dictionary, between: Array,
		below: Dictionary) -> Dictionary:
	var bays: int = sc.bays
	var low: float = sc.deck2.y
	var joints := []
	var pieces := []
	for k in bays + 1:
		joints.append([k * 50.0, low])
	for k in bays:
		pieces.append([bays + 1 + k, bays + 2 + k, "deck"])
	for p in between:
		pieces.append(p.duplicate())
	if not above.is_empty():
		var by := joints.size()
		joints.append_array(above.joints.duplicate(true))
		for p in above.pieces:
			pieces.append([p[0] + by if p[0] > bays else p[0], p[1] + by if p[1] > bays else p[1], p[2]])
	if not below.is_empty():
		var by := joints.size()
		for j in below.joints:
			joints.append([j[0], j[1] + low])
		for p in below.pieces:
			pieces.append([p[0] + by if p[0] > bays else bays + 1 + p[0], p[1] + by if p[1] > bays else bays + 1 + p[1], p[2]])
	return _design(family, name, joints, pieces)


## The place as the lower deck sees it: everything measured from that deck.
static func lower_scenario(sc: Dictionary) -> Dictionary:
	var out := sc.duplicate(true)
	var low: float = sc.deck2.y
	out.erase("deck2")
	out.water -= low
	out.left.bottom -= low
	out.right.bottom -= low
	for a in out.anchors:
		a[1] -= low
	return out


## Pieces between the two decks. pattern: "posts" (one at every deck joint in
## `at`), "braces" (from the lower deck's ends up to the first joints of the
## road, `reach` a side), or a truss with the decks as its chords: "pratt",
## "howe", "cross" (both diagonals) and "warren" (a zigzag over two bays, no posts).
static func decks_web(sc: Dictionary, pattern: String, web: String, post: String, at := [], reach := 1) -> Array:
	var bays: int = sc.bays
	var low := bays + 1
	var out := []
	if pattern == "braces":
		for k in range(1, reach + 1):
			out.append([low, k, web])
			out.append([low + bays, bays - k, web])
		return out
	if pattern == "warren":
		for k in bays:
			if k % 2 == 0:
				out.append([low + k, k + 1, web])
			else:
				out.append([k, low + k + 1, web])
	elif pattern != "posts":
		for k in bays:
			var inward := k + 0.5 < bays / 2.0       # the left half: towards the middle is right
			if pattern == "cross" or (pattern == "pratt") == inward:
				out.append([k, low + k + 1, web])
			if pattern == "cross" or (pattern == "howe") == inward:
				out.append([low + k, k + 1, web])
	if post != "":
		for k in (at if not at.is_empty() else range(1, bays)):
			out.append([k, low + k, post])
	return out


## One arch for both decks, from the lower deck's ends: `rise` over them, so it
## passes up through the road (or stays between the decks, when low). The road
## stands on it or hangs from it, the lower deck hangs.
static func through_arch(sc: Dictionary, rise: float, rib: String, web: String, braced := false) -> Dictionary:
	var bays: int = sc.bays
	var low: float = sc.deck2.y
	var out := double(sc, "through arch", "One arch for both decks" + (", braced" if braced else ""), {}, [], {})
	var first: int = bays + 1 + out.joints.size()
	var ys := []
	for k in range(1, bays):
		var u := float(k) / bays
		var y := low - rise * 4.0 * u * (1.0 - u)
		if absf(y) < 3.0:
			y = -3.0       # not on the road's own joint
		out.joints.append([k * 50.0, y])
		ys.append(y)
	var rib_id := func(k: int) -> int:
		return bays + 1 if k <= 0 else (2 * bays + 1 if k >= bays else first + k - 1)
	for k in bays:
		out.pieces.append([rib_id.call(k), rib_id.call(k + 1), rib])
	for k in range(1, bays):
		out.pieces.append([rib_id.call(k), k, web])
		# Under the road the lower deck hangs from the arch, over it from the road.
		out.pieces.append([k if ys[k - 1] < 0.0 else rib_id.call(k), bays + 1 + k, web])
		if braced:
			if k < bays - 1:
				out.pieces.append([rib_id.call(k), bays + 2 + k, web])
			if k > 1:
				out.pieces.append([rib_id.call(k), bays + k, web])
	return out


# ---------------------------------------------------------------- helpers

static func _design(family: String, name: String, joints: Array, pieces: Array) -> Dictionary:
	return {family = family, name = name, joints = joints, pieces = pieces}


static func _deepest_face(sc: Dictionary, x: float) -> Vector2:
	var best := Vector2.INF
	for a in sc.anchors:
		if a[2] == "face" and absf(a[0] - x) < 0.5 and (best == Vector2.INF or a[1] > best.y):
			best = Vector2(a[0], a[1])
	return best


## Rib heights under each inner deck joint. "loads": the shape a hanging chain
## takes under the weight above each joint, turned upside down: the bending
## moment of a simple beam under those loads, scaled to the arch's rise. The
## weight depends on the shape (longer posts weigh more), so it is worked out a
## few times over.
static func _arch_heights(sc: Dictionary, left: Vector2, right: Vector2, shape: String, rib: String,
		web: String, web_role: String, crown_gap: float) -> Array:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var span := right.x - left.x
	var base := func(x: float) -> float: return left.y + (right.y - left.y) * ((x - left.x) / span)
	var mid := bays / 2
	var rise: float = base.call(d[mid].x) - (d[mid].y + crown_gap)
	var ys := []
	for k in bays + 1:
		var u: float = (d[k].x - left.x) / span
		ys.append(base.call(d[k].x) - rise * 4.0 * u * (1.0 - u))
	ys[0] = left.y
	ys[bays] = right.y
	if shape != "loads":
		for k in range(1, bays):
			ys[k] = maxf(ys[k], d[k].y + crown_gap)
		return ys
	var rib_dens: float = Sim.DENS[Builder.ROLES[rib]]
	var web_dens: float = Sim.DENS[Builder.ROLES[web_role]]
	var deck_dens: float = Sim.DENS[Sim.DECK]
	for pass_n in 6:
		var loads := []
		for k in bays + 1:
			loads.append(0.0)
		for k in range(1, bays):
			var post: float = ys[k] - d[k].y
			var p := 0.3 + deck_dens * 50.0 + web_dens * post
			p += rib_dens * (Vector2(d[k].x, ys[k]).distance_to(Vector2(d[k - 1].x, ys[k - 1]))
				+ Vector2(d[k].x, ys[k]).distance_to(Vector2(d[k + 1].x, ys[k + 1]))) / 2.0
			if web != "posts":
				var diag := Vector2(50.0, post).length()
				p += web_dens * diag * (1.0 if web == "solid" else 0.5)
			loads[k] = p
		var total := 0.0
		var moment_l := 0.0
		for k in range(1, bays):
			total += loads[k]
			moment_l += loads[k] * (right.x - d[k].x)
		var ra := moment_l / span
		var m := []
		var m_mid := 0.0
		for k in bays + 1:
			var mk: float = ra * (d[k].x - left.x)
			for j in range(1, k):
				mk -= loads[j] * (d[k].x - d[j].x)
			m.append(mk)
		m_mid = m[mid]
		var h := m_mid / rise
		for k in range(1, bays):
			ys[k] = base.call(d[k].x) - m[k] / h
	return ys
