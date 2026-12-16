## Up from the floor, the Toy room's eighth place: the road leaves a foam play
## mat on the floor and climbs to the top of the toy chest, the steepest of
## all. Behind stands a little town on its printed carpet, a garage with its
## own ramps, a teepee; a pinwheel turns while a card runs a test ("spin").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.0
const PALE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB", "E3BC9A"]


func build() -> void:
	m.flat_shapes = false
	rng.seed = 808
	near_z = 6.6
	sun_patch(Vector2(-3.9, 2.7), Vector2(2.4, -0.3), Vector2(1.2, -2.1), 2, 2)
	sun_patch(Vector2(0.9, 2.3), Vector2(2.4, -0.3), Vector2(1.2, -2.1), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "C5D2C0")
	_mat()
	_chest()
	toy_road()
	_footing()
	_road_toys()
	_town()
	_garage(Vector3(-2.75, bed_y, -4.3), 0.16)
	_teepee(Vector3(2.9, bed_y, -5.6))
	_pinwheel(Vector3(1.35, bed_y, -3.1))
	_far_side()
	_front()


func water_args() -> Array:
	return []


## The left side: foam squares locked together, the road laid over them.
func _mat() -> void:
	start()
	var w := 0.9
	var top := top_at(-1.0) - 0.034
	var t := top - bed_y
	var cols := ["A9C2A4", "D8C48F", "A2BDCC", "D3AC9F", "BDB0CC"]
	for i in 10:
		for j in 3:
			var c := Vector3(-half - (i + 0.5) * w, bed_y + t / 2.0, (j - 1) * w)
			var col := Color(cols[(i * 2 + j * 3) % 5])
			bb(Vector3(w - 0.01, t, w - 0.01), at(c), col, 0.008)
			for q in [-0.22, 0.22]:
				if i < 9:
					disc(Vector2(c.x - w / 2.0, c.z + q * w), Vector2(0.06, 0.06), top + 0.0008, col, 12)
				if j < 2:
					disc(Vector2(c.x + q * w, c.z + w / 2.0), Vector2(0.06, 0.06), top + 0.0008, col, 12)
			# A shape pressed into each square off the road.
			if j != 1:
				var p := Vector2(c.x, c.z)
				match (i + j) % 3:
					0: disc(p, Vector2(0.2, 0.2), top + 0.0008, col.darkened(0.1), 20)
					1: flat(PackedVector2Array([p + Vector2(0, -0.22), p + Vector2(0.21, 0.16), p + Vector2(-0.21, 0.16)]), top + 0.0008, col.darkened(0.1))
					2: flat(rect(Rect2(p - Vector2(0.17, 0.17), Vector2(0.34, 0.34))), top + 0.0008, col.darkened(0.1))
	solid()


## The right side: a painted toy chest with stars, then low drawers.
func _chest() -> void:
	var top := top_at(1.0) - 0.032
	var hh := top - bed_y
	var body := Color("9DB6CC")
	var signs := []
	start()
	var x := half
	for k in 4:
		var w: float = [2.2, 1.9, 1.9, 1.9][k]
		var c := Vector3(x + w / 2.0, bed_y, 0.0)
		var col: Color = body if k == 0 else Color(["E7DCC4", "C9D3C0", "E7DCC4"][k - 1])
		bb(Vector3(w - 0.01, hh - 0.1, 1.0), at(c + Vector3(0, (hh - 0.1) / 2.0, 0)), col, 0.02)
		bb(Vector3(w - 0.01, 0.1, 1.06), at(c + Vector3(0, hh - 0.05, 0)), col.darkened(0.1), 0.02)
		bb(Vector3(w - 0.01, 0.09, 1.05), at(c + Vector3(0, 0.045, 0)), col.darkened(0.12), 0.02)
		if k > 0:
			for r in 2:
				for d in 2:
					var q := c + Vector3((d - 0.5) * w * 0.48, 0.3 + r * 0.4, 0.507)
					bb(Vector3(w * 0.45, 0.35, 0.03), at(q), col.lightened(0.1), 0.012)
					bb(Vector3(0.16, 0.03, 0.05), at(q + Vector3(0, 0.05, 0.03)), Color("B99468"), 0.008)
		x += w
	# Stars on the chest's front, a clasp, a plate with its name.
	for q in [[0.35, 0.28, 0.12], [0.75, 0.66, 0.09], [1.95, 0.34, 0.1], [1.75, 0.72, 0.07], [0.3, 0.74, 0.06]]:
		_star(Vector3(half + q[0], bed_y + q[1], 0.503), q[2], Color("F1E0AE"))
	bb(Vector3(0.14, 0.2, 0.04), at(Vector3(half + 1.1, top - 0.14, 0.53)), Color("D9BE78"), 0.012)
	bb(Vector3(0.72, 0.26, 0.02), at(Vector3(half + 1.15, bed_y + 0.45, 0.508)), Color("F6EFDD"), 0.008)
	# A rope handle on the end, toward the gap.
	solid()
	label("TOYS", Vector3(half + 1.15, bed_y + 0.45, 0.521), Vector3.BACK, 170, Color("7F93A8"))
	for z in [-0.16, 0.16]:
		sph(Vector3(0.04, 0.07, 0.07), Vector3(half - 0.004, bed_y + 0.78, z), "B99468", 10)
	var last := Vector3(half - 0.012, bed_y + 0.78, -0.16)
	for k in 8:
		var t := (k + 1) / 8.0
		var next := Vector3(half - 0.014, bed_y + 0.78 - 0.1 * sin(PI * t), lerpf(-0.16, 0.16, t))
		beam(last, next, 0.014, "E2D3B0", 6)
		last = next


func _star(c: Vector3, r: float, col: Color) -> void:
	for k in 5:
		var a := PI / 2.0 + TAU * k / 5.0
		var tip := c + Vector3(cos(a), sin(a), 0) * r
		var l := c + Vector3(cos(a + PI / 5.0), sin(a + PI / 5.0), 0) * r * 0.45
		var q := c + Vector3(cos(a - PI / 5.0), sin(a - PI / 5.0), 0) * r * 0.45
		tri3(c, q, tip, Vector3.BACK, col)
		tri3(c, tip, l, Vector3.BACK, col)


## The footing in the gap: a wide block and a plate on it.
func _footing() -> void:
	start()
	for p in piers:
		var hh: float = p.top - bed_y
		bb(Vector3(p.hw * 2.0, hh - 0.045, 0.62), at(Vector3(p.x, bed_y + (hh - 0.045) / 2.0, 0)), Color("8FA9BC"), 0.018)
		bb(Vector3(p.hw * 1.6, 0.045, 0.54), at(Vector3(p.x, p.top - 0.0225, 0)), Color("E2BA85"), 0.012)
	solid()


func _road_toys() -> void:
	for side in [-1.0, 1.0]:
		var y := top_at(side) - 0.032
		for z in [-0.36, 0.36]:
			cyl(0.05, 0.02, Vector3(side * (half + 0.09), y + 0.01, z), "E2BA85", 12)
			for k in 3:
				cyl(0.03, 0.05, Vector3(side * (half + 0.09), y + 0.045 + k * 0.05, z), "E98B7A" if k % 2 == 0 else CREAM, 12)
			sph(Vector3.ONE * 0.07, Vector3(side * (half + 0.09), y + 0.2, z), "D9736A", 12)
	# A steep-hill sign by the foot of the ramp.
	var p := Vector3(-half - 0.42, top_at(-1.0) - 0.034, -0.42)
	cyl(0.012, 0.36, p + Vector3(0, 0.18, 0), CREAM, 8)
	prism([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, 0.2)], 0.018, at(p + Vector3(0, 0.34, 0.01)), "D9736A")
	prism([Vector2(-0.085, 0.018), Vector2(0.085, 0.018), Vector2(0, 0.16)], 0.022, at(p + Vector3(0, 0.34, 0.01)), "FBF6EA")
	prism([Vector2(-0.05, 0.03), Vector2(0.055, 0.03), Vector2(0.055, 0.095)], 0.026, at(p + Vector3(0, 0.34, 0.01)), "4A4F58")


## A town on a printed carpet: lawns, streets, pale wooden houses, trees.
func _town() -> void:
	var y := bed_y
	start()
	var r := Rect2(-1.75, -5.6, 3.0, 3.5)
	bb(Vector3(r.size.x, 0.014, r.size.y), at(Vector3(r.get_center().x, y + 0.007, r.get_center().y)), Color("DED3B6"), 0.005)
	sunlit(rect(r.grow(-0.06)), y + 0.016, Color("B3C9A3"))
	for q in [Rect2(-1.69, -3.05, 2.88, 0.36), Rect2(-1.69, -4.6, 2.88, 0.36), Rect2(-0.55, -5.54, 0.36, 3.38)]:
		flat(rect(q), y + 0.02, Color("9AA3A8"))
	for k in 11:
		for z in [-2.88, -4.43]:
			flat(rect(Rect2(-1.6 + k * 0.26, z, 0.12, 0.016)), y + 0.024, Color("F2ECDC"))
	for k in 12:
		flat(rect(Rect2(-0.378, -5.45 + k * 0.28, 0.016, 0.12)), y + 0.024, Color("F2ECDC"))
	disc(Vector2(0.75, -3.85), Vector2(0.28, 0.2), y + 0.02, Color("A4C6D2"), 18)
	done(true)
	for q in [[-1.25, -3.75, 0.0, "F1E3C6", "C98F80", 0.52, 0.4], [-0.95, -5.1, 0.1, "D5DEE0", "8FA3B5", 0.5, 0.36], [0.3, -3.7, -0.05, "E9D2BE", "9FB08F", 0.48, 0.44],
			[0.35, -5.1, 0.0, "F1E3C6", "B79DB8", 0.56, 0.4], [-1.3, -2.45, 0.0, "E2DCC8", "C9A46E", 0.42, 0.3]]:
		toy_house(Vector3(q[0], y + 0.016, q[1]), q[2], q[3], q[4], q[5], 0.36, q[6])
	for q in [[0.92, -3.4, 1.1, true], [1.0, -5.0, 1.3, false], [-0.8, -3.45, 1.0, false], [-1.5, -4.95, 1.2, true], [0.1, -2.4, 1.0, true], [0.62, -2.42, 1.15, false]]:
		toy_tree(Vector3(q[0], y + 0.016, q[1]), q[2], "9DBB92" if q[3] else "8CAE86", q[3])


## A wooden garage of three floors, ramps from one to the next.
func _garage(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	start()
	var put := func(size: Vector3, c: Vector3, col: String, tilt := 0.0) -> void:
		bb(size, xf * Transform3D(Basis(Vector3.BACK, tilt), c), Color(col), 0.014)
	for f in 3:
		var y := 0.04 + f * 0.56
		put.call(Vector3(1.9, 0.06, 1.1), Vector3(0, y, 0), ["C9D3C0", "E6D3A8", "C4CFDA"][f])
		for k in 6:
			quad(xf * Vector3(-0.85 + k * 0.3, y + 0.0312, -0.48), xf.basis * Vector3(0.02, 0, 0), xf.basis * Vector3(0, 0, 0.4), Vector3.UP, Color("FBF6EA"))
		if f < 2:
			for x in [-0.9, -0.3, 0.9]:
				for z in [-0.5, 0.5]:
					put.call(Vector3(0.08, 0.52, 0.08), Vector3(x, y + 0.28, z), "F3EAD6")
			put.call(Vector3(1.28, 0.035, 0.36), Vector3(0.3, y + 0.29, 0.28), "D3AC9F", 0.45 if f == 0 else -0.45)
	for z in [-0.53, 0.53]:
		put.call(Vector3(1.9, 0.09, 0.03), Vector3(0, 1.24, z), "F3EAD6")
	put.call(Vector3(0.8, 0.3, 0.05), Vector3(-0.3, 1.5, 0.5), "8FA9BC")
	solid()
	label("GARAGE", xf * Vector3(-0.3, 1.5, 0.528), xf.basis * Vector3.BACK, 150, Color("FBF6EA"))


## A teepee of striped cloth, its flap drawn open.
func _teepee(p: Vector3) -> void:
	start()
	var n := 8
	var r := 1.25
	var hh := 2.9
	for k in n:
		var a := TAU * (k + 0.5) / n + PI / 2.0
		var b := TAU * (k + 1.5) / n + PI / 2.0
		var rows := 7
		for j in rows:
			var u := float(j) / rows
			var v := float(j + 1) / rows
			var q := []
			for e in [[a, u], [b, u], [b, v], [a, v]]:
				var f := 1.0 - 0.88 * float(e[1])
				q.append(p + Vector3(cos(e[0]) * r * f, hh * float(e[1]), sin(e[0]) * r * f))
			var mid := (a + b) / 2.0
			# The near side is the door, open below.
			if k == n - 1 and j < 4:
				continue
			_quad4(q[0], q[1], q[2], q[3], Vector3(cos(mid), 0.38, sin(mid)).normalized(), Color("EFE6D2" if j % 2 else "C9D0BD"))
	done(true)
	for k in n:
		var a := TAU * (k + 0.5) / n + PI / 2.0
		beam(p + Vector3(cos(a) * r, 0, sin(a) * r), p - Vector3(cos(a), 0, sin(a)) * 0.2 + Vector3(0, hh * 1.14, 0), 0.028, "C9A672", 6)
	cushion(p + Vector3(0, 0, 0.1), Vector3(1.1, 0.24, 0.8), "D3AC9F", "B98F82", 1)


## A big paper pinwheel in a pot of sand.
func _pinwheel(p: Vector3) -> void:
	cyl(0.17, 0.26, p + Vector3(0, 0.13, 0), "C9D3DA", 18, 0.21)
	cyl(0.018, 1.1, p + Vector3(0, 0.7, 0), "E2CBA0", 8)
	var c := p + Vector3(0, 1.22, 0.07)
	var before: int = m.get_child_count()
	start()
	for k in 6:
		var a := TAU * k / 6.0
		var u := Vector3(cos(a), sin(a), 0)
		var v := Vector3(-sin(a), cos(a), 0)
		var col := Color(PALE[k])
		tri3(c, c + u * 0.48, c + u * 0.36 + v * 0.26 + Vector3(0, 0, 0.05), Vector3(0, 0, 1), col)
		tri3(c, c + u * 0.36 + v * 0.26 + Vector3(0, 0, 0.05), c + v * 0.12 + u * 0.08 + Vector3(0, 0, 0.07), Vector3(0, 0, 1), col.darkened(0.12))
	done(true)
	sph(Vector3.ONE * 0.08, c + Vector3(0, 0, 0.07), "F6EBCB", 12)
	turning(before, c, 0.9, Vector3.BACK)


func _far_side() -> void:
	bookcase(Vector3(-5.6, bed_y, WALL_Z + 0.55), 2.8, 3.2, 4)
	room_window(Vector3(0.1, 2.0, WALL_Z + 0.06), Vector2(2.4, 2.0), "CFE3EA", "D3DAC4")
	framed(Vector3(-2.6, 2.2, WALL_Z + 0.06), Vector2(0.9, 0.7), 1)
	beanbag(Vector3(5.0, bed_y, -5.0), Vector3(1.6, 1.3, 1.6), "BDAECB")
	bear(Vector3(-0.2, bed_y, -6.9), 1.5, 0.1, "C9A88A", "A9BCC6")


func _front() -> void:
	var y := bed_y
	for q in [[0.2, 1.75, 0.5, "D9736A"], [0.65, 2.1, 1.2, "5F95B8"], [-0.25, 2.15, 0.15, "6FA77A"]]:
		crayon(Vector3(q[0], y, q[1]), q[2], q[3], 1.2)
	# A drawing of the very bridge.
	start()
	var xf := at(Vector3(-0.75, y + 0.004, 1.7), 0.2)
	bb(Vector3(0.86, 0.006, 0.62), xf, Color("FBF7EC"), 0.002)
	var line := func(a: Vector2, b: Vector2, w: float, col: String) -> void:
		var d := (b - a).normalized() * w
		var q := []
		for e in [a + Vector2(-d.y, d.x), b + Vector2(-d.y, d.x), b - Vector2(-d.y, d.x), a - Vector2(-d.y, d.x)]:
			q.append(xf * Vector3(e.x, 0.005, e.y))
		_quad4(q[0], q[1], q[2], q[3], Vector3.UP, Color(col))
	line.call(Vector2(-0.36, 0.2), Vector2(0.3, -0.1), 0.012, "5F95B8")
	for k in 4:
		var a := Vector2(-0.26 + k * 0.14, 0.155 - k * 0.064)
		line.call(a, a + Vector2(0.05, -0.12), 0.007, "D9736A")
		line.call(a + Vector2(0.05, -0.12), a + Vector2(0.14, -0.064), 0.007, "D9736A")
	line.call(Vector2(-0.4, 0.21), Vector2(0.4, 0.21), 0.006, "6FA77A")
	solid()
	stacking_rings(Vector3(1.9, y, 1.9), 1.1)
	start()
	for q in [[2.5, 1.6, 0.3, 0.26, "D9A79A"], [-2.2, 1.9, 0.5, 0.26, "9DB9CC"], [-2.5, 2.1, 0.1, 0.26, "E6CF9A"]]:
		wood_block(Vector3(q[0], y, q[1]), Vector3.ONE * q[3], q[2], q[4])
	solid()
