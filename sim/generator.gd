extends RefCounted
## The design generator: every family with many settings, material mixes and
## deliberate flaws, checked against the scenario's rules. The simulation
## labels what survives (tools/generate.gd); a person approves the final set.
##
## Deterministic: the same scenario always gives the same candidates in the
## same order, with the same ids.

const F := preload("res://sim/families.gd")
const Builder := preload("res://sim/design_builder.gd")

const RIGID := ["light", "strong"]
const ALL := ["light", "strong", "pull", "push"]
const MAX_RIGID := 125.0      # longest light, strong or stone piece
const MAX_CABLE := 320.0      # longest cable


## Every valid candidate for a scenario, each with an id, and the count of
## candidates dropped for each rule.
static func candidates(sc: Dictionary) -> Dictionary:
	var raw := []
	var bays: int = sc.bays
	raw.append(F.deck_only(sc))
	# Trusses above and below, every pattern and material mix.
	for h in [30.0, 44.0, 60.0, -30.0, -44.0]:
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
	# Bridges that also stand on a rock in the river.
	for base in raw.duplicate():
		if base.is_empty() or not base.family in ["truss above", "deck only", "king post"]:
			continue
		for role in ["strong", "push"]:
			raw.append(F.with_piers(sc, base, role))
	# Flaws: one piece left out of otherwise sound trusses and arches.
	for base in raw.duplicate():
		if base.is_empty() or not base.family in ["truss above", "truss below", "arch"]:
			continue
		var roles := {}
		for p in base.pieces:
			roles[p[2]] = true
		if roles.has("pull") or (roles.has("push") and base.family != "arch"):
			continue
		var n: int = base.pieces.size()
		for i in [n / 2, 1]:
			var flawed: Dictionary = base.duplicate(true)
			flawed.pieces.remove_at(i)
			flawed.name += ", one piece missing"
			flawed.flaw = "missing piece"
			raw.append(flawed)

	var out := []
	var dropped := {}
	var seen := {}
	for d: Dictionary in raw:
		if d.is_empty():
			continue
		var why := check(sc, d)
		if why != "":
			dropped[why] = dropped.get(why, 0) + 1
			continue
		var key := _key(d)
		if seen.has(key):
			dropped["duplicate"] = dropped.get("duplicate", 0) + 1
			continue
		seen[key] = true
		d.id = "%s-%03d" % [sc.name.to_lower().replace(" ", "_"), out.size()]
		d.materials = _materials(d)
		out.append(d)
	return {designs = out, dropped = dropped}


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
			for c in sc.get("keep_clear", []):
				if c.rect.grow(-0.5).has_point(q):
					return "piece in a keep-clear area"
	return ""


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
	if sc.has("crag"):
		if p.x < sc.crag.face - margin and p.y > sc.crag.top + margin and p.y < 0.0:
			return true
	return false


static func _key(d: Dictionary) -> String:
	var parts := []
	for j in d.joints:
		parts.append("%.1f,%.1f" % [j[0], j[1]])
	var ps := []
	for p in d.pieces:
		ps.append("%d-%d-%s" % [mini(p[0], p[1]), maxi(p[0], p[1]), p[2]])
	ps.sort()
	return ";".join(parts) + "|" + ";".join(ps)


## Pieces per role, for filtering and for the review sheet.
static func _materials(d: Dictionary) -> Dictionary:
	var m := {}
	for p in d.pieces:
		m[p[2]] = m.get(p[2], 0) + 1
	return m
