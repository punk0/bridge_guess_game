extends RefCounted
## Bridge families: each makes a design (see design_builder.gd) that fits a
## scenario, from a few settings. The generator will call these with many
## settings, flaws and material choices; for now they are a first set, used to
## check the simulation on the scenarios.

const Builder := preload("res://sim/design_builder.gd")


## The road alone, no structure.
static func deck_only(_sc: Dictionary) -> Dictionary:
	return {family = "deck only", joints = [], pieces = []}


## A Warren truss above the road: a top chord at `height`, diagonals down to
## every deck joint.
static func truss_above(sc: Dictionary, height := 44.0, chord := "strong", diag := "strong") -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := []
	var pieces := []
	var first := bays + 1
	for k in bays:
		var mid: Vector2 = (d[k] + d[k + 1]) / 2.0
		joints.append([mid.x, mid.y - height])
	for k in bays:
		var top := first + k
		pieces.append([k, top, diag])
		pieces.append([top, k + 1, diag])
		if k > 0:
			pieces.append([top - 1, top, chord])
	return {family = "truss above", joints = joints, pieces = pieces}


## The same truss hung under the road.
static func truss_below(sc: Dictionary, depth := 40.0, chord := "strong", diag := "strong") -> Dictionary:
	var out := truss_above(sc, -depth, chord, diag)
	out.family = "truss below"
	return out


## An arch under the road, springing from the deepest face anchors on each
## side, with a post up to every deck joint. `braced` adds one diagonal per
## panel; `solid` adds both, as a stone spandrel wall: pieces that only push
## need that, since in each panel one diagonal is always being pushed.
static func arch(sc: Dictionary, rib := "push", posts := "push", braced := false, brace := "light", solid := false) -> Dictionary:
	var left := _deepest_face(sc, 0.0)
	var right := _deepest_face(sc, sc.bays * 50.0)
	if left == Vector2.INF or right == Vector2.INF:
		return {}
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var joints := [[left.x, left.y], [right.x, right.y]]
	var spring_l: int = bays + 1
	var spring_r: int = bays + 2
	var rib_ids := [spring_l]
	var span := right.x - left.x
	# A parabola from spring to spring, its crown 12 below the middle of the road.
	var mid_base := (left.y + right.y) / 2.0
	var lift: float = mid_base - ((d[0].y + d[bays].y) / 2.0 + 12.0)
	for k in range(1, bays):
		var x: float = d[k].x
		var u := (x - left.x) / span
		var base := left.y + (right.y - left.y) * u
		var y: float = base - lift * 4.0 * u * (1.0 - u)
		joints.append([x, maxf(y, d[k].y + 12.0)])
		rib_ids.append(bays + 2 + k)
	rib_ids.append(spring_r)
	var pieces := []
	for i in rib_ids.size() - 1:
		pieces.append([rib_ids[i], rib_ids[i + 1], rib])
	for k in range(1, bays):
		pieces.append([k, bays + 2 + k, posts])
		if braced:
			pieces.append([k - 1, bays + 2 + k, brace])
	if braced:
		pieces.append([bays, bays + 2 + bays - 1, brace])
	if solid:
		# Both diagonals in every panel, from the springs to the middle.
		for k in range(1, bays + 1):
			var r_prev: int = spring_l if k == 1 else bays + 2 + k - 1
			var r_here: int = spring_r if k == bays else bays + 2 + k
			if not braced or k == bays:
				pass
			pieces.append([k - 1, r_here, brace])
			pieces.append([k, r_prev, brace])
	return {family = "arch", joints = joints, pieces = pieces}


## Towers on the road ends with a backstay to the anchor a bay behind, and
## cables fanning from the top to the deck joints on that half.
static func cable_stay(sc: Dictionary, height := 70.0, tower := "strong", cable := "pull") -> Dictionary:
	var d := Builder.deck(sc)
	var bays: int = sc.bays
	var length := bays * 50.0
	var joints := []
	var pieces := []
	var next: int = bays + 1
	for side in [0, 1]:
		var end: int = 0 if side == 0 else bays
		var back := Vector2(-50.0, d[0].y) if side == 0 else Vector2(length + 50.0, d[bays].y)
		if not Builder.is_anchor(sc, back.x, back.y):
			continue
		var top: Vector2 = d[end] + Vector2(0, -height)
		joints.append([top.x, top.y])
		joints.append([back.x, back.y])
		var t_id := next
		var b_id := next + 1
		next += 2
		pieces.append([end, t_id, tower])
		pieces.append([t_id, b_id, cable])
		var reach := ceili(bays / 2.0)
		for k in range(1, reach + 1):
			var j: int = k if side == 0 else bays - k
			pieces.append([t_id, j, cable])
	return {family = "cable stay", joints = joints, pieces = pieces}


## A post from each pier anchor up to the deck joint above it, plus a truss.
static func on_piers(sc: Dictionary, post := "strong", height := 30.0, role := "light") -> Dictionary:
	var out := truss_above(sc, height, role, role)
	out.family = "truss on pier"
	for a in sc.anchors:
		if a[2] != "pier":
			continue
		var k := roundi(a[0] / 50.0)
		out.joints.append([a[0], a[1]])
		out.pieces.append([k, sc.bays + out.joints.size(), post])
	return out


static func _deepest_face(sc: Dictionary, x: float) -> Vector2:
	var best := Vector2.INF
	for a in sc.anchors:
		if a[2] == "face" and absf(a[0] - x) < 0.5 and (best == Vector2.INF or a[1] > best.y):
			best = Vector2(a[0], a[1])
	return best
