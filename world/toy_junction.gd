## Grand junction, the Toy room's last place: trains above, cars below, from a
## tall station of wooden blocks to the long toy shelf. All the toys of the
## room have come to watch, sitting in rows behind; over them turns a mobile of
## balloons while a card runs a test ("spin").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.6
## The lower deck's road, under the railway (the scenario's deck2.y).
const LOW := -0.6
const RUN := 7.6
const PALE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB", "E3BC9A"]
const PLAIN := ["E6CDA0", "DDC190", "EAD4AC"]
const BOARD := "DCC8A4"


func build() -> void:
	facets()
	rng.seed = 1010
	near_z = 6.8
	sun_patch(Vector2(-3.2, 2.9), Vector2(2.6, -0.2), Vector2(1.0, -2.3), 3, 2)
	sun_patch(Vector2(1.6, 1.9), Vector2(2.6, -0.2), Vector2(1.0, -2.3), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "D6D0BC")
	_rug()
	_station()
	_shelf()
	toy_rails()
	_low_road()
	_footing()
	_lineside()
	_crowd()
	_mobile(Vector3(1.0, 1.75, -4.6))
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A long rug printed with a winding road, the length of the gap and beyond.
func _rug() -> void:
	start()
	var r := Rect2(-1.75, -3.3, 3.5, 5.0)
	bb(Vector3(r.size.x, 0.014, r.size.y), at(Vector3(r.get_center().x, bed_y + 0.007, r.get_center().y)), Color("C9B7A4"), 0.005)
	sunlit(rect(r.grow(-0.07)), bed_y + 0.017, Color("E6DCC6"))
	sunlit(rect(r.grow(-0.16)), bed_y + 0.021, Color("A9BFC0"))
	# Diamonds down the middle, a chain of them at each side.
	for k in 4:
		var c := Vector2(0, -2.65 + k * 1.22)
		for q in [[0.62, "E6DCC6", 0.025], [0.5, "C7A99C", 0.029], [0.3, "E6DCC6", 0.033], [0.16, "8FA9B0", 0.037]]:
			sunlit(PackedVector2Array([c + Vector2(0, -q[0]), c + Vector2(q[0] * 1.3, 0), c + Vector2(0, q[0]), c + Vector2(-q[0] * 1.3, 0)]), bed_y + q[2], Color(q[1]))
	for k in 12:
		for s in [-1.0, 1.0]:
			var c := Vector2(s * 1.34, -2.98 + k * 0.4)
			flat(PackedVector2Array([c + Vector2(0, -0.13), c + Vector2(0.12, 0), c + Vector2(0, 0.13), c + Vector2(-0.12, 0)]), bed_y + 0.026, Color("E6DCC6" if k % 2 else "D3B48F"))
	for k in 50:
		flat(rect(Rect2(-1.73 + k * 0.07, 1.7, 0.03, 0.12 + 0.02 * (k % 3))), bed_y + 0.012, Color("E9DFC8"))
	done(true)


## The left bank: a station of big blocks, open for the road below the rails.
func _station() -> void:
	var top := top_at(-1.0) - 0.044
	var road := top_at(-1.0) + LOW - 0.034
	var x := half
	start()
	for k in 7:
		var w := 0.7 if k == 0 else 0.5
		# The ground floor: piers of three courses, planks over the openings.
		var hh := road - 0.16 - bed_y
		for r in 3:
			var bh := hh / 3.0
			var y := bed_y + r * bh
			if (r + k) % 2 == 0:
				bb(Vector3(w - 0.004, bh - 0.004, 0.98), at(Vector3(-x - w / 2.0, y + bh / 2.0, 0)), Color(PALE[(r * 2 + k) % 6]), 0.02)
			else:
				for z in [-0.246, 0.246]:
					bb(Vector3(w - 0.004, bh - 0.004, 0.488), at(Vector3(-x - w / 2.0, y + bh / 2.0, z)), Color(PLAIN[(r + k + int(z > 0.0)) % 3]), 0.02)
		bb(Vector3(w + 0.6 - 0.005, 0.16, 1.0), at(Vector3(-x - (w + 0.6) / 2.0, road - 0.08, 0)), Color(PLAIN[(k + 1) % 3]), 0.016)
		# The upper floor: posts front and back, a plank for the railway.
		for z in [-0.42, 0.42]:
			bb(Vector3(0.15, top - 0.1 - road, 0.15), at(Vector3(-x - 0.076, (top - 0.1 + road) / 2.0, z)), Color(PALE[(k * 2 + 1 + int(z > 0.0)) % 6]), 0.014)
		bb(Vector3(w + 0.6 - 0.005, 0.1, 1.0), at(Vector3(-x - (w + 0.6) / 2.0, top - 0.05, 0)), Color(PLAIN[k % 3]), 0.014)
		x += w + 0.6
	solid()


## The right bank: the long toy shelf, its boxes and baskets below the road.
func _shelf() -> void:
	start()
	var wood := Color(BOARD)
	var top := top_at(1.0) - 0.04
	var mid := half + RUN / 2.0
	for q in [[top, 0.07], [top_at(1.0) + LOW - 0.034, 0.06], [top_at(1.0) - 1.2, 0.05], [bed_y + 0.14, 0.14]]:
		bb(Vector3(RUN, q[1], 1.02), at(Vector3(mid, q[0] - q[1] / 2.0, 0)), wood, 0.012)
	var x := half + 0.035
	while x < half + RUN:
		for z in [-0.475, 0.475]:
			bb(Vector3(0.07, top - bed_y, 0.07), at(Vector3(x, (top + bed_y) / 2.0, z)), wood, 0.012)
		x += 1.55
	# Boxes with labels, below and on the low shelf.
	for bay in 5:
		var x0 := half + 0.1 + bay * 1.55
		for k in 2:
			for r in 2:
				var y := (bed_y + 0.14) if r == 0 else top_at(1.0) - 1.2
				var hh := 0.44 if r == 0 else 0.36
				var c := Vector3(x0 + 0.37 + k * 0.7, y + hh / 2.0, 0.0)
				var col := Color(PALE[(bay * 2 + k * 3 + r) % 6])
				bb(Vector3(0.65, hh, 0.88), at(c), col, 0.02)
				bb(Vector3(0.67, 0.07, 0.9), at(c + Vector3(0, hh / 2.0 - 0.035, 0)), col.darkened(0.1), 0.012)
				bb(Vector3(0.24, 0.12, 0.014), at(c + Vector3(0, -0.05, 0.444)), Color("F8F1DF"), 0.004)
				quad(c + Vector3(-0.08, -0.055, 0.4522), Vector3(0.16, 0, 0), Vector3(0, 0.012, 0), Vector3.BACK, col.darkened(0.35))
	solid()


## The lower road: as toy_road, under the railway.
func _low_road() -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side) + LOW
		var x := half
		var k := 0
		while x < half + RUN - 0.1:
			var l := 0.62
			var c := Color("6E7681") if k % 2 else Color("676F7A")
			bb(Vector3(l - 0.006, 0.03, 0.5), at(Vector3(side * (x + l / 2.0), top - 0.015, 0)), c, 0.005)
			for z in [-0.236, 0.236]:
				bb(Vector3(l - 0.006, 0.042, 0.03), at(Vector3(side * (x + l / 2.0), top - 0.011, z)), Color(CREAM), 0.006)
			for d in 2:
				quad(Vector3(side * (x + l * (0.14 + 0.5 * d)) - (0.0 if side > 0.0 else l * 0.24), top + 0.001, -0.012), Vector3(l * 0.24, 0, 0), Vector3(0, 0, 0.024), Vector3.UP, Color("FFFDF4"))
			x += l
			k += 1
	done(true)


## The footing in the middle of the gap: a great block, a plate on it.
func _footing() -> void:
	start()
	for p in piers:
		var hh: float = p.top - bed_y
		bb(Vector3(p.hw * 2.0, hh - 0.05, 0.74), at(Vector3(p.x, bed_y + (hh - 0.05) / 2.0, 0)), Color("8FA9BC"), 0.02)
		bb(Vector3(p.hw * 1.6, 0.05, 0.62), at(Vector3(p.x, p.top - 0.025, 0)), Color("E2BA85"), 0.012)
	solid()


func _lineside() -> void:
	for side in [-1.0, 1.0]:
		var y := top_at(side) - 0.044
		for z in [-0.4, 0.4]:
			start()
			bb(Vector3(0.11, 0.11, 0.11), at(Vector3(side * (half + 0.08), y + 0.055, z)), Color("D9736A"), 0.012)
			bb(Vector3(0.11, 0.055, 0.11), at(Vector3(side * (half + 0.08), y + 0.1375, z)), Color(CREAM), 0.012)
			solid()
	# The station's name over the platform, its clock and a canopy.
	var y := top_at(-1.0) - 0.044
	start()
	for x in [-2.95, -2.35]:
		bb(Vector3(0.05, 0.62, 0.05), at(Vector3(x, y + 0.31, -0.47)), Color("F3EAD6"), 0.01)
	bb(Vector3(0.86, 0.2, 0.04), at(Vector3(-2.65, y + 0.56, -0.42)), Color("8FA9BC"), 0.012)
	solid()
	label("JUNCTION", Vector3(-2.65, y + 0.56, -0.398), Vector3.BACK, 100, Color("FBF6EA"))


## The toys that have come to watch, the tall ones behind.
func _crowd() -> void:
	var y := bed_y
	bear(Vector3(-0.72, y, -3.9), 1.06, 0.12, "C7A586", "A9BCC6")
	bear(Vector3(-1.5, y, -3.6), 0.72, 0.3, "DCCBB4", "D9A79A")
	_elephant(Vector3(0.16, y, -4.1), 1.02)
	_carousel(Vector3(1.2, y, -4.0))
	dinosaur(Vector3(2.5, y, -5.2), -0.5 + PI, 1.3, "A9C4A2")
	robot(Vector3(2.9, y, -4.4), -0.15, 1.1)


## A little carousel: horses on poles under a striped roof, turning.
func _carousel(p: Vector3) -> void:
	cyl(0.5, 0.1, p + Vector3(0, 0.05, 0), "C9B7A4", 28)
	var before: int = m.get_child_count()
	cyl(0.46, 0.05, p + Vector3(0, 0.125, 0), "EFE4CC", 28)
	cyl(0.09, 0.8, p + Vector3(0, 0.55, 0), "D3B48F", 14)
	start()
	var n := 12
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var col := Color("D9A79A" if k % 2 else "F4ECDA")
		var u := Vector3(cos(a), 0, sin(a)) * 0.56
		var v := Vector3(cos(b), 0, sin(b)) * 0.56
		var up := Vector3(0, 0.95, 0)
		var out := ((u + v).normalized() + Vector3.UP * 1.2).normalized()
		tri3(p + up + u, p + up + v, p + Vector3(0, 1.3, 0), out, col)
		_quad4(p + up + u, p + up + v, p + up + v - Vector3(0, 0.09, 0), p + up + u - Vector3(0, 0.09, 0), (u + v).normalized(), col.darkened(0.08))
	# Five horses, nose to tail.
	for k in 5:
		var a := TAU * k / 5.0
		var xf := at(p + Vector3(cos(a) * 0.35, 0.42 + 0.06 * (k % 2), sin(a) * 0.35), -a - PI / 2.0)
		var col := Color(PALE[[2, 1, 3, 4, 5][k]])
		for q in [[0.26, 0.11, 0.09, 0.0, 0.0], [0.07, 0.17, 0.07, 0.12, 0.1], [0.13, 0.07, 0.065, 0.16, 0.18], [0.035, 0.16, 0.035, -0.1, -0.11], [0.035, 0.16, 0.035, 0.1, -0.11]]:
			bb(Vector3(q[0], q[1], q[2]), xf * Transform3D(Basis(), Vector3(q[3], q[4], 0)), col, 0.015)
		bb(Vector3(0.1, 0.03, 0.1), xf * Transform3D(Basis(), Vector3(-0.01, 0.065, 0)), Color("D9736A"), 0.008)
		bb(Vector3(0.015, 0.8, 0.015), at(Vector3(xf.origin.x, p.y + 0.55, xf.origin.z)), Color("E6CF9A"), 0.002)
	done(true)
	sph(Vector3.ONE * 0.1, p + Vector3(0, 1.33, 0), "E6CF9A", 12)
	turning(before, p, 0.6)


## A cloth elephant, sitting.
func _elephant(p: Vector3, s: float) -> void:
	var key := Color("AEBAC6")
	var pale := Color("D8C3C3")
	var xf := Transform3D(Basis.from_scale(Vector3.ONE * s), p)
	start()
	var put := func(size: Vector3, c: Vector3, col: Color, rot := Basis(), sides := 8, rows := 5) -> void:
		lump(size, xf * Transform3D(rot, c), col, sides, rows)
	put.call(Vector3(0.76, 0.78, 0.68), Vector3(0, 0.37, 0), key, Basis(), 9, 6)
	put.call(Vector3(0.62, 0.58, 0.56), Vector3(0, 0.93, 0.06), key, Basis(), 9, 6)
	for x in [-1.0, 1.0]:
		# Ears: flat discs, their poles forward.
		var face := Basis(Vector3.UP, -x * 0.35) * Basis(Vector3.RIGHT, PI / 2.0)
		put.call(Vector3(0.48, 0.1, 0.52), Vector3(x * 0.43, 0.97, 0.0), key, face, 8, 3)
		put.call(Vector3(0.35, 0.08, 0.39), Vector3(x * 0.435, 0.96, 0.034), pale, face, 8, 3)
		put.call(Vector3(0.3, 0.28, 0.5), Vector3(x * 0.27, 0.13, 0.33), key)
		put.call(Vector3(0.2, 0.06, 0.2), Vector3(x * 0.27, 0.14, 0.565), pale, Basis(Vector3.RIGHT, PI / 2.0), 7, 3)
		put.call(Vector3(0.21, 0.44, 0.21), Vector3(x * 0.36, 0.46, 0.16), key, Basis(Vector3.BACK, x * 0.5), 7, 5)
		put.call(Vector3(0.06, 0.07, 0.04), Vector3(x * 0.13, 0.99, 0.32), Color("3A3E46"), Basis(), 6, 4)
	var pts := []
	var radii := []
	for k in 6:
		var t := k / 5.0
		pts.append(Vector3(0.05 * sin(t * 3.0), 0.9 - 0.42 * t + 0.14 * t * t, 0.28 + 0.2 * sin(t * 2.2)))
		radii.append(0.115 - 0.05 * t)
	tube(pts, radii, xf, [key, key.darkened(0.05)])
	solid()


## A mobile: hot-air balloons of cloth on a ring, hung from the ceiling.
func _mobile(c: Vector3) -> void:
	beam(c + Vector3(0, 0.3, 0), c + Vector3(0, 3.0, 0), 0.008, "EFE7D6", 4)
	var before: int = m.get_child_count()
	ring(c + Vector3(0, 0.1, 0), 0.8, 0.02, "D3BC93")
	for k in 5:
		var a := TAU * k / 5.0
		var p := c + Vector3(cos(a) * 0.8, 0.1, sin(a) * 0.8)
		beam(c + Vector3(0, 0.3, 0), p, 0.006, "EFE7D6", 4)
		var b := p + Vector3(0, -0.42 - 0.12 * (k % 2), 0)
		beam(p, b, 0.005, "EFE7D6", 4)
		sph(Vector3(0.36, 0.4, 0.36), b, PALE[k], 14)
		sph(Vector3(0.365, 0.12, 0.365), b, "F6EFDD", 14)
		start()
		bb(Vector3(0.1, 0.08, 0.1), at(b + Vector3(0, -0.34, 0)), Color("C9A672"), 0.012)
		solid()
		for x in [-1.0, 1.0]:
			beam(b + Vector3(x * 0.1, -0.16, 0), b + Vector3(x * 0.04, -0.31, 0), 0.005, "C9A672", 4)
	turning(before, c, 0.25)


func _far_side() -> void:
	var y := bed_y
	room_window(Vector3(-2.4, 1.2, WALL_Z + 0.06), Vector2(2.6, 2.2), "CFE3EA", "D9CFE0")
	bookcase(Vector3(3.9, y, WALL_Z + 0.55), 3.0, 3.6, 4)
	framed(Vector3(0.6, 1.3, WALL_Z + 0.06), Vector2(1.1, 0.85), 1)
	toy_house(Vector3(-3.6, y, -5.4), 0.25, "F1E3C6", "B98F82", 1.5, 1.0, 1.1)
	drum(Vector3(3.1, y, -3.8), 1.2)


func _front() -> void:
	var y := bed_y
	# A flag, as at the start of something grand, a drum and a few blocks.
	start()
	for q in [[-1.95, 2.3, 0.3, "9DB9CC"], [-1.6, 2.45, 0.8, "E6CF9A"], [1.9, 2.2, 0.2, "D9A79A"], [2.2, 2.4, 0.6, "A9C4A2"]]:
		wood_block(Vector3(q[0], y, q[1]), Vector3.ONE * 0.26, q[2], q[3])
	solid()
	for q in [[0.3, 2.3, 0.4, "D9736A"], [0.75, 2.6, 1.0, "5F95B8"]]:
		crayon(Vector3(q[0], y, q[1]), q[2], q[3], 1.2)
	xylophone(Vector3(-0.6, y, 2.45), 0.2, 1.0)
