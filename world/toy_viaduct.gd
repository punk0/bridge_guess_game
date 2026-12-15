## Block viaduct, the Toy room's third place and its first for trains: a
## railway on arcades of wooden blocks, two low block footings in the gap to
## build pillars on, a round rug under them. Behind, a wooden railway with its
## station, a town of blocks with a windmill, a blackboard and a counting frame;
## a xylophone and a spinning top in front.
## The windmill and the top turn while a card runs a test (LevelView "spin").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.4
## Old, sun-paled paint: the bright blocks are the bridges' pieces.
const PALE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB"]


func build() -> void:
	m.flat_shapes = false
	rng.seed = 1618
	near_z = 6.6
	sun_patch(Vector2(-5.2, 2.0), Vector2(2.3, 0.2), Vector2(-0.5, -2.0), 2, 2)
	sun_patch(Vector2(2.9, -0.9), Vector2(2.3, 0.2), Vector2(-0.5, -2.0), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "CBDCD6")
	_rug(Vector2(0.0, -0.75), 3.1)
	_arcade()
	toy_rails()
	_footings()
	_lineside()
	_railway()
	_town()
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A round plaited rug: rings of soft colour.
func _rug(c: Vector2, r: float) -> void:
	start()
	var rings := ["7E9FB0", "E9DFC8", "C98E7E", "E9DFC8", "7E9FB0", "A9C0C6", "E9DFC8", "DDBE7C", "E9DFC8", "8FA9B4", "B9CCD0"]
	var n := 48
	for k in rings.size():
		var rr := r * (1.0 - float(k) / rings.size())
		var pts := PackedVector2Array()
		for i in n:
			pts.append(c + Vector2.from_angle(TAU * i / n) * rr)
		sunlit(pts, bed_y + 0.006 + k * 0.0022, Color(rings[k]))
	# The plait: short dark strokes round each ring.
	for k in rings.size():
		var rr := r * (1.0 - (k + 0.5) / rings.size())
		var count := int(rr * 15.0)
		for i in count:
			var a := TAU * (i + 0.5 * (k % 2)) / count
			var p := c + Vector2.from_angle(a) * rr
			var d := Vector2.from_angle(a + PI / 2.0 + (0.6 if k % 2 else -0.6))
			var q := Vector2(-d.y, d.x) * 0.006
			flat(PackedVector2Array([p - d * 0.06 - q, p + d * 0.06 - q, p + d * 0.06 + q, p - d * 0.06 + q]), bed_y + 0.0075 + k * 0.0022, Color(rings[k]).darkened(0.13))
	done(true)


## The banks: piers of big blocks with planks across, like a viaduct's arches.
func _arcade() -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side) - 0.044
		var hh := top - bed_y
		var x := half
		for k in 7:
			# The first pier, at the gap, is wide; its face is flat.
			var w := 0.62 if k == 0 else 0.44
			var rows := 4
			var bh := (hh - 0.16) / rows
			for r in rows:
				var y := bed_y + r * bh
				var off := 0.0 if k == 0 else rng.randf_range(-0.012, 0.012)
				if (r + k) % 2:
					bb(Vector3(w - 0.004, bh - 0.004, 0.66), at(Vector3(side * (x + w / 2.0) + off, y + bh / 2.0, 0)), Color(PALE[(r * 2 + k * 3) % 5] if k % 2 == 0 else BEECH_WOOD[r % 3]), 0.016)
				else:
					for z in [-0.167, 0.167]:
						bb(Vector3(w - 0.004, bh - 0.004, 0.328), at(Vector3(side * (x + w / 2.0) + off, y + bh / 2.0, z)), Color(BEECH_WOOD[(r + k + int(z > 0.0)) % 3] if z > 0.0 or k % 2 else PALE[(r + k) % 5]), 0.016)
			# The plank to the next pier.
			var span := w + 0.62
			bb(Vector3(span - 0.005, 0.16, 0.66), at(Vector3(side * (x + span / 2.0), top - 0.08, 0)), Color(BEECH_WOOD[(k + 1) % 3]), 0.014)
			x += span
	solid()
	# Curved blocks in the corners of the openings, as arches.
	for side in [-1.0, 1.0]:
		var top := top_at(side) - 0.204
		var x := half
		for k in 6:
			var w := 0.62 if k == 0 else 0.44
			for e in [[x + w, 1.0], [x + w + 0.62, -1.0]]:
				var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, -0.3)])
				for i in range(1, 6):
					var a := PI / 2.0 * i / 6.0
					pts.append(Vector2(0.3 - cos(a) * 0.3, -0.3 + sin(a) * 0.3))
				pts.append(Vector2(0.3, 0))
				# In convex pieces: a fan from the corner.
				start()
				for zz in [0.3, -0.3]:
					for i in range(1, pts.size() - 1):
						var v := []
						for q in [pts[0], pts[i], pts[i + 1]]:
							v.append(Vector3(side * (e[0] + e[1] * q.x), top + q.y, zz))
						tri3(v[0], v[1], v[2], Vector3(0, 0, signf(zz)), Color(PALE[(k + 1) % 5]))
				for i in range(1, pts.size() - 1):
					var a: Vector2 = pts[i]
					var b: Vector2 = pts[i + 1]
					var n := Vector3(side * e[1] * (b.y - a.y), -(b.x - a.x), 0).normalized()
					_quad4(Vector3(side * (e[0] + e[1] * a.x), top + a.y, 0.3), Vector3(side * (e[0] + e[1] * b.x), top + b.y, 0.3),
						Vector3(side * (e[0] + e[1] * b.x), top + b.y, -0.3), Vector3(side * (e[0] + e[1] * a.x), top + a.y, -0.3), n, Color(PALE[(k + 1) % 5]).darkened(0.06))
				solid()
			x += w + 0.62


## The two footings in the gap: one block high, a smaller plate on top.
func _footings() -> void:
	start()
	for p in piers:
		var hh: float = p.top - bed_y
		bb(Vector3(p.hw * 2.0, hh - 0.05, 0.6), at(Vector3(p.x, bed_y + (hh - 0.05) / 2.0, 0)), Color("8FA9BC"), 0.018)
		bb(Vector3(p.hw * 1.6, 0.05, 0.52), at(Vector3(p.x, p.top - 0.025, 0)), Color("E2BA85"), 0.012)
	solid()
	for p in piers:
		label("8" if p.x < 0.0 else "5", Vector3(p.x, bed_y + 0.085, 0.302), Vector3.BACK, 90, Color("F4EBD6"))


## On the banks beside the line: a signal, buffers of blocks, little trees.
func _lineside() -> void:
	var y := top_at(1.0) - 0.044
	for q in [[-2.3, "E0483A"], [2.42, "55B266"]]:
		var p := Vector3(q[0], y, -0.29)
		cyl(0.04, 0.02, p + Vector3(0, 0.01, 0), "3B4048", 10)
		cyl(0.011, 0.46, p + Vector3(0, 0.23, 0), CREAM, 8)
		box(Vector3(0.17, 0.045, 0.012), p + Vector3(0.075, 0.42, 0.012), q[1])
		box(Vector3(0.02, 0.046, 0.014), p + Vector3(0.12, 0.42, 0.012), CREAM)
		sph(Vector3.ONE * 0.035, p + Vector3(0, 0.475, 0), "E3B23C", 8)
	start()
	for side in [-1.0, 1.0]:
		for z in [-0.285, 0.285]:
			bb(Vector3(0.1, 0.1, 0.09), at(Vector3(side * (half + 0.07), y + 0.05, z)), Color("E0483A"), 0.012)
			bb(Vector3(0.1, 0.06, 0.09), at(Vector3(side * (half + 0.07), y + 0.13, z)), Color(CREAM), 0.012)
	solid()
	for q in [[-3.0, 0.27, 0.62, true], [3.1, 0.27, 0.6, false], [3.5, -0.28, 0.66, true], [-3.6, -0.28, 0.6, false]]:
		toy_tree(Vector3(q[0], y, q[1]), q[2], "6DB567" if q[3] else "55A35C", q[3])


## The wooden railway on the floor: a main line with a siding, the station,
## a train waiting, a tunnel through a block.
func _railway() -> void:
	var y := bed_y
	floor_track(Vector2(-7.5, -4.35), Vector2(7.5, -4.35), y + 0.03)
	floor_track(Vector2(-3.2, -4.36), Vector2(-1.9, -3.75), y + 0.026)
	floor_track(Vector2(-1.95, -3.75), Vector2(3.3, -3.75), y + 0.028)
	var rail := y + 0.056
	toy_engine(Vector3(0.75, rail, -3.75), 0.0, "55A35C", 1.35)
	toy_wagon(Vector3(0.27, rail, -3.75), 0.0, "F5B82E", "logs", 1.35)
	toy_wagon(Vector3(-0.13, rail, -3.75), 0.0, "D8443C", "blocks", 1.35)
	toy_wagon(Vector3(-0.53, rail, -3.75), 0.0, "3B82CC", "", 1.35)
	# The buffer stop, and the station behind the main line.
	start()
	wood_block(Vector3(3.3, y, -3.75), Vector3(0.12, 0.2, 0.3), 0.0, "D9736A")
	bb(Vector3(2.5, 0.1, 0.6), at(Vector3(0.55, y + 0.05, -4.95)), Color("DAB07A"), 0.015)
	bb(Vector3(2.5, 0.012, 0.05), at(Vector3(0.55, y + 0.106, -4.69)), Color(CREAM), 0.003)
	solid()
	toy_house(Vector3(0.5, y + 0.1, -5.05), 0.0, "F3E2C4", "B9655A", 1.0, 0.42, 0.5)
	label("STATION", Vector3(0.5, y + 0.54, -4.835), Vector3.BACK, 95, Color("7A4A3C"))
	toy_house(Vector3(1.42, y + 0.1, -5.05), 0.0, "F3E2C4", "B9655A", 0.4, 0.34, 0.3, false)
	# The signal box beside the points.
	start()
	wood_block(Vector3(-3.0, y, -5.0), Vector3(0.36, 0.4, 0.34), 0.0, "C98E7E")
	wood_block(Vector3(-3.0, y + 0.4, -5.0), Vector3(0.42, 0.22, 0.4), 0.0, "CFE4EA")
	solid()
	prism([Vector2(-0.26, 0), Vector2(0.26, 0), Vector2(0, 0.2)], 0.5, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.0, y + 0.62, -5.0)), "6E8FA3")
	# People of the station: skittles with round heads.
	for q in [[-0.25, -4.85, "6FA5C4"], [-0.42, -4.95, "D9736A"], [1.05, -4.82, "86B585"]]:
		var p := Vector3(q[0], y + 0.1, q[1])
		cyl(0.045, 0.15, p + Vector3(0, 0.075, 0), q[2], 12, 0.03)
		sph(Vector3.ONE * 0.075, p + Vector3(0, 0.18, 0), "F0CBA4", 10)
	for q in [[-1.5, -5.1, 1.2, false], [-2.0, -5.5, 1.4, true], [2.3, -5.2, 1.3, true], [2.9, -5.0, 1.1, false], [-0.2, -3.2, 0.9, true], [2.2, -3.2, 1.0, false]]:
		toy_tree(Vector3(q[0], y, q[1]), q[2], "7CAF78" if q[3] else "6A9E72", q[3])


## The town of blocks on both sides: towers, gates, gables.
func _town() -> void:
	var y := bed_y
	var tower := func(p: Vector3, w: float, rows: int, seed_n: int, cap: String) -> float:
		start()
		for k in rows:
			wood_block(p + Vector3(0, k * w * 0.86, 0), Vector3(w, w * 0.85, w), (k % 2) * 0.05 - 0.02, PALE[(k + seed_n) % 5] if (k + seed_n) % 3 else BEECH_WOOD[k % 3])
		solid()
		var top := p.y + rows * w * 0.86
		match cap:
			"cone":
				cyl(w * 0.58, w * 1.0, Vector3(p.x, top + w * 0.5, p.z), "B9655A", 16, 0.01)
			"roof":
				prism([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(0, w * 0.5)], w, Transform3D(Basis(), Vector3(p.x, top, p.z)), "6E8FA3")
			"ball":
				cyl(w * 0.3, w * 0.4, Vector3(p.x, top + w * 0.2, p.z), "E2BA85", 14)
				sph(Vector3.ONE * w * 0.56, Vector3(p.x, top + w * 0.6, p.z), "E6CF9A", 14)
		return top
	# Left: a gate between two towers, a long hall.
	tower.call(Vector3(-4.9, y, -2.2), 0.46, 4, 1, "cone")
	tower.call(Vector3(-3.5, y, -2.2), 0.46, 4, 3, "cone")
	start()
	bb(Vector3(1.9, 0.2, 0.44), at(Vector3(-4.2, y + 1.68 - 0.1, -2.2)), Color("DAB07A"), 0.015)
	for x in [-4.5, -4.2, -3.9]:
		wood_block(Vector3(x, y + 1.68, -2.2), Vector3(0.18, 0.18, 0.18), 0.2, "9DB9CC")
	solid()
	tower.call(Vector3(-5.6, y, -3.4), 0.5, 3, 2, "roof")
	tower.call(Vector3(-6.4, y, -2.6), 0.5, 2, 0, "ball")
	# Right: the windmill, houses round it.
	var w := Vector3(3.5, y, -2.5)
	cyl(0.52, 0.12, w + Vector3(0, 0.06, 0), "C99A60", 8)
	cyl(0.46, 1.15, w + Vector3(0, 0.69, 0), "EFE2C6", 8, 0.3)
	cyl(0.34, 0.06, w + Vector3(0, 1.28, 0), "C99A60", 8)
	cyl(0.31, 0.34, w + Vector3(0, 1.47, 0), "B9655A", 8, 0.03)
	start()
	bb(Vector3(0.2, 0.34, 0.03), at(w + Vector3(0, 0.3, 0.42)), Color("8B5E45"), 0.008)
	bb(Vector3(0.14, 0.14, 0.03), at(w + Vector3(0, 0.8, 0.355)), Color("A9D2E0"), 0.008)
	solid()
	var hub := w + Vector3(0, 1.18, 0.42)
	cyl(0.03, 0.2, hub - Vector3(0, 0, 0.08), "8B5E45", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	var before: int = m.get_child_count()
	start()
	for k in 4:
		var t := Transform3D(Basis(Vector3.BACK, PI / 2.0 * k + 0.35), hub + Vector3(0, 0, 0.03))
		bb(Vector3(0.035, 0.78, 0.025), t * Transform3D(Basis(), Vector3(0, 0.4, 0)), Color("B98650"), 0.005)
		bb(Vector3(0.17, 0.56, 0.012), t * Transform3D(Basis(), Vector3(0.09, 0.48, 0)), Color("F7F0DF") if k % 2 else Color("D9A79A"), 0.004)
	solid()
	sph(Vector3.ONE * 0.1, hub + Vector3(0, 0, 0.05), "B9655A", 10)
	turning(before, hub, 0.9, Vector3.BACK)
	tower.call(Vector3(4.6, y, -3.4), 0.5, 3, 4, "roof")
	tower.call(Vector3(5.5, y, -2.3), 0.46, 4, 0, "cone")
	tower.call(Vector3(4.5, y, -1.7), 0.4, 2, 1, "roof")


func _far_side() -> void:
	blackboard(Vector3(-0.9, bed_y, -7.3), 0.12, 1.15)
	abacus(Vector3(2.5, bed_y, -7.0), -0.2, 1.4)
	bookcase(Vector3(-5.4, bed_y, WALL_Z + 0.55), 3.4, 4.2, 3)
	# A low cupboard with a rocket and a robot on it.
	start()
	bb(Vector3(3.4, 1.5, 0.9), at(Vector3(5.8, bed_y + 0.8, WALL_Z + 0.5)), Color("F4EDDC"), 0.04)
	for x in [-0.82, 0.82]:
		bb(Vector3(1.5, 1.2, 0.03), at(Vector3(5.8 + x, bed_y + 0.8, WALL_Z + 0.96)), Color("DCE7E6"), 0.02)
	solid()
	rocket(Vector3(5.0, bed_y + 1.55, WALL_Z + 0.5), 1.1)
	robot(Vector3(6.4, bed_y + 1.55, WALL_Z + 0.5), -0.2, 1.1)
	bear(Vector3(-2.9, bed_y, -6.8), 1.3, 0.35, "B9A48C", "6FA5C4")
	framed(Vector3(2.6, bed_y + 4.0, WALL_Z + 0.03), Vector2(1.4, 1.0), 1)


func _front() -> void:
	xylophone(Vector3(-3.0, bed_y, 1.7), 0.3, 0.95)
	spinning_top(Vector3(2.75, bed_y, 1.5), 0.95)
	start()
	for q in [[3.6, 1.6, 0.4, "9DB9CC"], [3.75, 2.1, -0.2, "E2BA85"], [-1.95, 2.3, 0.7, "D9A79A"], [-4.1, 1.5, 0.2, "A9C4A2"], [2.1, 2.3, 1.0, "E6CF9A"]]:
		wood_block(Vector3(q[0], bed_y, q[1]), Vector3(0.28, 0.24, 0.28), q[2], q[3], 0.02)
	solid()
	cyl(0.13, 0.3, Vector3(2.35, bed_y + 0.13, 2.0), "BDAECB", 18, -1.0, Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2.0))
	prism([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, 0.2)], 0.2, Transform3D(Basis(Vector3.UP, 0.6), Vector3(-2.3, bed_y, 1.35)), "D9736A")
