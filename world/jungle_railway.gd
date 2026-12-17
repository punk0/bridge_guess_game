## Tunnel railway, the Mountain jungle's ninth place, a double decker in the
## tea hills: the road on top, and under it a narrow mountain railway that
## runs through the cliff behind stone arches, out over the river and into a
## timbered cutting and a tunnel on the other side. Tea grows in rows on the
## round hills; pickers with baskets, a water tower, a small yellow station, a
## great rain tree whose bough holds the ropes (the scenario's hook).
extends "res://world/jungle_life.gd"

## The railway's level under the road (the scenario's deck2.y).
const LOW := -0.6
## How far the open gallery goes before the tunnel.
const OPEN := 2.75
const WARM_STONE := ["B9AE98", "A89D88", "C7BDA7", "9A917F"]
const SLEEPER := ["8A6844", "7C5C3A", "96744C"]
const TEA := ["5E9E3C", "6CAB44", "518F38", "7AB54E"]
const RAIN_BARK := ["8F8068", "7F7159", "9E8F75"]


func build() -> void:
	facets()
	rng.seed = 308
	unseen_out()
	noise.seed = 101
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -11.5
	out_x = 9.2
	grass_a = Color("5B9444")
	grass_b = Color("4A823B")
	grass_c = Color("86B152")
	litter = Color("9A7F50")
	rock_a = Color("A39A86")
	rock_b = Color("8F8773")
	wet_stone = Color("6F7664")
	zones = [[-3.15, -1.45, 0.55], [-4.5, -1.6, 0.95], [2.36, -1.05, 0.5], [3.9, -1.5, 0.4]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_river()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0, 1.0], -9.0, 4.6, 0.2, 0.46)
	_gallery()
	_cutting()
	_track()
	_rain_tree()
	_station()
	_tea()
	_trees()
	_cover(95, -0.7, -3.6, 2.8)
	_cover(34, 1.0, 2.8, 2.3, 0.45, 0.7)
	_front()
	_far()
	_life()


func _stone() -> Color:
	return pick(["A69D88", "978E79", "B5AC96", "8A826E"])


func water_args() -> Array:
	return [Vector3(13.0, 0.02, 17.0), Vector3(0.6, water_y - 0.01, -3.9), Color("5FA08E")]


func centre(z: float) -> float:
	return 1.5 * smoothstep(-1.6, -8.5, z) + 0.12 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	return half + 0.08 * sin(z * 2.0) * smoothstep(0.6, 1.2, absf(z)) - 0.35 * smoothstep(1.2, 4.0, -z)


## In front the banks are a terrace below the railway, so the arches show.
func _floor_h(xs: float, z: float) -> float:
	if z > 0.48:
		return TOP + LOW - 0.17 + 0.05 * noise.get_noise_2d(xs, z) * smoothstep(0.6, 1.2, z) - 0.14 * smoothstep(0.9, 3.5, z)
	var y := super(xs, z)
	var off := absf(xs - centre(z)) - cw(z)
	# Behind, the hills roll: down toward the river, up to the sides.
	return y - 0.3 * smoothstep(-1.6, -5.0, z) * (1.0 - smoothstep(0.4, 2.4, off)) + 0.35 * smoothstep(-1.8, -5.0, z) * smoothstep(1.4, 4.0, off)


func bank_run(_side: float, z: float) -> float:
	return 0.75 + 0.6 * smoothstep(-1.4, -5.0, z)


func _wall_top(side: float) -> float:
	return top_at(side) + LOW - 0.045


## No ground where the railway runs through the banks.
func _ground_face(a: Vector3, b: Vector3, c: Vector3) -> void:
	var mid := (a + b + c) / 3.0
	if absf(mid.z) < 0.5 and absf(mid.x) > half - 0.02:
		return
	super(a, b, c)


# ---------------------------------------------------------------- water

func _river() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 18
	var still := []
	var bits := []
	glints(still, -10.0, 2.6, 130, ["A7D3C0", "C6E2CE", "8FC0AE", "DDEED8"], rw, 0.007)
	for k in 64:
		var z := rw.randf_range(-9.5, 1.4)
		var u := rw.randf_range(-0.85, 0.85)
		var z1 := z + rw.randf_range(0.9, 1.6)
		drift(bits, Vector3(centre(z) + u * cw(z), water_y + 0.008, z), Vector3(centre(z1) + u * cw(z1), water_y + 0.008, z1), rw.randf_range(3.0, 5.5), rw, "EDF7EC", 0.95)
	run_water(still, bits)
	start()
	for q in [[-1.1, 1.75, 0.46], [1.0, 2.0, 0.5], [0.55, -2.6, 0.34], [-0.5, -3.4, 0.4], [1.1, -4.6, 0.5], [0.15, -6.0, 0.5]]:
		mossy(Vector3(q[0] + centre(q[1]), water_y + 0.02, q[1]), Vector3(q[2] * 1.3, q[2] * 0.62, q[2]), 0.45, water_y + 0.06)
	done(true).cast_shadow = SHADOW


# ---------------------------------------------------------------- the railway

func _block(size: Vector3, p: Vector3, old := 0.12) -> void:
	var c := pick(WARM_STONE)
	if rng.randf() < old:
		c = c.lerp(Color(MOSS), 0.5)
	bb(size, at(p), tint(c, rng.randf_range(0.94, 1.05)), 0.01)


## The road's bed over the railway, and what closes the openings behind.
func _roof(side: float) -> void:
	bb(Vector3(7.75, 0.016, 1.12), at(Vector3(side * (half + 3.877), TOP - 0.016, -0.055)), Color("6B9648"), 0.0)
	bb(Vector3(7.75, 0.055, 1.1), at(Vector3(side * (half + 3.877), TOP - 0.051, -0.055)), Color("8A6A48"), 0.0)
	# The floor it runs on.
	bb(Vector3(OPEN + 0.5, 0.1, 1.0), at(Vector3(side * (half + OPEN / 2.0 + 0.25), TOP + LOW - 0.095, 0)), Color("8C826C"), 0.0)
	for k in 9:
		for r in 3:
			_block(Vector3(0.36, 0.15, 0.12), Vector3(side * (half + 0.2 + k * 0.366 + 0.02 * (r % 2)), TOP + LOW - 0.2 - r * 0.155, 0.46 - 0.01 * (r % 2)), 0.35)
	# The corner behind, beside the opening.
	for r in 5:
		_block(Vector3(0.2, 0.125, 0.28 - 0.02 * (r % 2)), Vector3(side * (half + 0.104), TOP + LOW + 0.022 + r * 0.129, -0.63), 0.35)


## Left: stone arches along the cliff, a tunnel at their end.
func _gallery() -> void:
	start()
	_roof(-1.0)
	var y0 := TOP + LOW - 0.2
	var y1 := TOP - 0.02
	var step := 0.68
	var n := 4
	# The piers and the arches between them, front; the mouth has one too.
	for k in n + 1:
		var x := -half - 0.07 - k * step
		for r in 5:
			_block(Vector3(0.135 - 0.01 * (r % 2), 0.088, 0.13), Vector3(x, y0 + 0.045 + r * 0.09, 0.45))
		_block(Vector3(0.18, 0.035, 0.16), Vector3(x, y0 + 0.462, 0.45), 0.0)
		# The buttress at its foot.
		_block(Vector3(0.17, 0.16, 0.17), Vector3(x, y0 + 0.02, 0.465))
	for k in n:
		var cx := -half - 0.07 - (k + 0.5) * step
		var r := (step - 0.135) / 2.0
		var cy := y0 + 0.47
		var rise := 0.15
		var m_ := 8
		for j in m_:
			var a0 := PI * j / m_
			var a1 := PI * (j + 1) / m_
			var p0 := Vector3(cx + cos(a0) * r, cy + sin(a0) * rise, 0.0)
			var p1 := Vector3(cx + cos(a1) * r, cy + sin(a1) * rise, 0.0)
			var q0 := Vector3(p0.x, y1, 0)
			var q1 := Vector3(p1.x, y1, 0)
			var f := Vector3(0, 0, 0.512)
			var b := Vector3(0, 0, 0.385)
			var col := tint(pick(WARM_STONE), rng.randf_range(0.95, 1.05))
			tri3(p0 + f, p1 + f, q1 + f, Vector3.BACK, col)
			tri3(p0 + f, q1 + f, q0 + f, Vector3.BACK, col)
			var nn := Vector3(-cos((a0 + a1) / 2.0), -sin((a0 + a1) / 2.0), 0)
			tri3(p0 + f, p1 + f, p1 + b, nn, tint(col, 0.9))
			tri3(p0 + f, p1 + b, p0 + b, nn, tint(col, 0.9))
			# The ring stones stand out a little.
			var o0 := Vector3(cx + cos(a0) * (r + 0.05), cy + sin(a0) * (rise + 0.05), 0.0)
			var o1 := Vector3(cx + cos(a1) * (r + 0.05), cy + sin(a1) * (rise + 0.05), 0.0)
			var g_ := Vector3(0, 0, 0.522)
			var rc := tint(Color("D2C8B0"), 1.04 if j % 2 else 0.94)
			tri3(p0 + g_, p1 + g_, o1 + g_, Vector3.BACK, rc)
			tri3(p0 + g_, o1 + g_, o0 + g_, Vector3.BACK, rc)
	for k in n + 1:
		# Over each pier, up to the road.
		_block(Vector3(0.135, y1 - y0 - 0.47, 0.125), Vector3(-half - 0.07 - k * step, (y1 + y0 + 0.47) / 2.0, 0.45), 0.0)
	# A string course under the road's edge.
	var x := -half - 0.01
	while x > -half - 7.4:
		var l := rng.randf_range(0.24, 0.36)
		_block(Vector3(l - 0.008, 0.05, 0.17), Vector3(x - l / 2.0, TOP - 0.02, 0.455), 0.3)
		x -= l
	# Behind the train: the cut rock, lighter than the tunnel's dark.
	var rows := 4
	for k in 12:
		for r in rows:
			var w := OPEN / 12.0
			_block(Vector3(w - 0.006, 0.135, 0.1), Vector3(-half - (k + 0.5) * w, TOP + LOW - 0.045 + 0.068 + r * 0.137, -0.44 - 0.012 * ((k + r) % 2)), 0.2)
	_mouth(-1.0, true)
	_courses(-1.0)
	solid()


## Right: the cutting held up by timber, and the tunnel's mouth beyond it.
func _cutting() -> void:
	start()
	_roof(1.0)
	var y0 := TOP + LOW - 0.06
	var y1 := TOP - 0.08
	for k in 6:
		var x := half + 0.06 + k * 0.52
		for z in [-0.41, 0.45]:
			tube([Vector3(x, y0 - 0.12, z), Vector3(x, y1, z)], [0.042, 0.038], Transform3D.IDENTITY, [Color(SLEEPER[k % 3])], 8)
			tube([Vector3(x, y0 + 0.05, z), Vector3(x, y0 + 0.075, z)], [0.046, 0.046], Transform3D.IDENTITY, [Color("D3B67C")], 8)
		tube([Vector3(x, y1 + 0.0, -0.5), Vector3(x, y1 + 0.0, 0.53)], [0.036, 0.036], Transform3D.IDENTITY, [Color(SLEEPER[(k + 1) % 3])], 8)
		if k < 5:
			# A brace in each corner.
			for sg: float in [0.0, 1.0]:
				var xa := x + sg * 0.52
				var d := 0.15 * (1.0 - 2.0 * sg)
				tube([Vector3(xa, y1 - 0.15, 0.45), Vector3(xa + d, y1, 0.45)], [0.02, 0.02], Transform3D.IDENTITY, [Color(SLEEPER[2])], 6)
			# Ferny rock behind, in blocks.
			for r in 4:
				for j in 2:
					_block(Vector3(0.255, 0.135, 0.1), Vector3(x + 0.13 + j * 0.26, TOP + LOW + 0.023 + r * 0.137, -0.48 - 0.015 * ((k + r + j) % 2)), 0.45)
	tube([Vector3(half + 0.02, y1 + 0.035, 0.45), Vector3(half + OPEN + 0.1, y1 + 0.035, 0.45)], [0.036, 0.036], Transform3D.IDENTITY, [Color(SLEEPER[0]), Color(SLEEPER[2])], 8)
	# Planks along the road's edge over it.
	var x := half + 0.02
	while x < half + 7.4:
		var l := rng.randf_range(0.5, 0.8)
		bb(Vector3(l - 0.008, 0.055, 0.05), at(Vector3(x + l / 2.0, TOP - 0.012, 0.495)), Color(SLEEPER[rng.randi() % 3]), 0.006)
		x += l
	_mouth(1.0, false)
	_courses(1.0)
	solid()


## The tunnel's mouth at the gallery's end: dark, with a ring of stones.
func _mouth(side: float, _arched: bool) -> void:
	var x := side * (half + OPEN + 0.05)
	var y0 := TOP + LOW - 0.05
	bb(Vector3(0.06, 0.6, 0.94), at(Vector3(x + side * 0.03, y0 + 0.29, 0)), Color("8C826C"), 0.0)
	var d := Vector3(-side, 0, 0)
	var n := 10
	var pts := []
	for k in n + 1:
		var a := PI * k / n
		pts.append(Vector3(x - side * 0.004, y0 + 0.24 + sin(a) * 0.25, cos(a) * 0.3))
	var dark := Color("2F2E2C")
	for k in n:
		tri3(pts[k], pts[k + 1], Vector3(x - side * 0.004, y0 + 0.24, 0), d, dark)
		var mid: Vector3 = (pts[k] + pts[k + 1]) / 2.0
		var out := (mid - Vector3(mid.x, y0 + 0.24, 0)).normalized()
		bb(Vector3(0.07, 0.1, 0.085), Transform3D(Basis(Vector3.RIGHT, -atan2(out.z, out.y)), mid + out * 0.035), tint(Color("CFC5AE"), 1.04 if k % 2 else 0.92), 0.008)
	tri3(Vector3(x - side * 0.004, y0, -0.3), Vector3(x - side * 0.004, y0, 0.3), Vector3(x - side * 0.004, y0 + 0.24, 0.3), d, dark)
	tri3(Vector3(x - side * 0.004, y0, -0.3), Vector3(x - side * 0.004, y0 + 0.24, 0.3), Vector3(x - side * 0.004, y0 + 0.24, -0.3), d, dark)


## Past the openings the front is a wall of rough stone, ferns in its joints.
func _courses(side: float) -> void:
	var y := TOP - 0.045
	var row := 0
	while y > TOP + LOW - 0.32:
		var x := half + OPEN + 0.06 * (row % 2)
		while x < half + 7.4:
			var l := rng.randf_range(0.2, 0.36)
			_block(Vector3(l - 0.008, 0.128, 0.16), Vector3(side * (x + l / 2.0), y - 0.065, 0.45 + 0.012 * (row % 2)), 0.35)
			x += l
		y -= 0.134
		row += 1


## Rails on sleepers in gravel, as the deck's between the banks.
func _track() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var top := TOP + LOW
		var len_ := OPEN + 0.03
		bb(Vector3(len_, 0.03, 0.56), at(Vector3(side * (half + len_ / 2.0), top - 0.045, 0)), Color("A79D88"), 0.004)
		var x := half + 0.042
		var k := 0
		while x < half + len_:
			bb(Vector3(0.042, 0.02, 0.44), at(Vector3(side * x, top - 0.024, 0)), Color(SLEEPER[k % 3]), 0.003)
			x += 0.084
			k += 1
		for z in [-0.135, 0.135]:
			bb(Vector3(len_, 0.014, 0.02), at(Vector3(side * (half + len_ / 2.0), top - 0.007, z)), Color("8E969C"), 0.002)
	done(true)
	start()
	for k in 90:
		var side := -1.0 if k % 2 else 1.0
		lump(Vector3(0.03, 0.02, 0.026), at(Vector3(side * rng.randf_range(half + 0.05, half + OPEN), TOP + LOW - 0.028, (0.25 + 0.06 * rng.randf()) * (1.0 if rng.randf() < 0.6 else -1.0)), rng.randf() * 3.0), pick(["B5AB95", "958B77", "C4BAA4"]), 5, 3)
	solid()


# ---------------------------------------------------------------- the rain tree

func _rain_tree() -> void:
	var c := g(half + 0.36, -1.05)
	start()
	tube([c - Vector3(0, 0.1, 0), c + Vector3(0, 0.12, 0), c + Vector3(-0.02, 0.45, 0.02), c + Vector3(-0.03, 0.8, 0.04), c + Vector3(0.05, 1.3, 0.0), c + Vector3(0.18, 1.9, -0.1)],
		[0.34, 0.25, 0.2, 0.2, 0.17, 0.13], Transform3D.IDENTITY, [Color(RAIN_BARK[0]), Color(RAIN_BARK[2]), Color(RAIN_BARK[1])], 11)
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var d := dir_of(a)
		var l := 0.42 + 0.12 * sin(k * 2.7)
		var foot := c + d * l
		if foot.z > -0.36:
			foot.z = -0.36
		foot.y = h(foot.x, foot.z) - 0.02
		var col := Color(RAIN_BARK[k % 3])
		tube([c + d * 0.12 + Vector3(0, 0.4, 0), c + d * 0.22 + Vector3(0, 0.12, 0), foot], [0.07, 0.08, 0.03], Transform3D.IDENTITY, [col, tint(col, 0.92)], 6)
	solid()
	hook_bough(1.0, 0.85, c + Vector3(-0.03, 0.62, 0.06), RAIN_BARK)
	plants()
	for q in [[0.9, 2.1, 0.3, 0.12], [-0.9, 2.2, -0.5, 0.12], [0.2, 2.5, -0.9, 0.12], [1.3, 1.8, -0.8, 0.1], [-0.3, 2.45, 0.6, 0.1]]:
		var tip := c + Vector3(q[0], q[1], q[2])
		var from := c + Vector3(0.02, 1.15, 0.0)
		tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.06, 0), tip], [q[3], q[3] * 0.65, q[3] * 0.35], Transform3D.IDENTITY, [Color(RAIN_BARK[0]), Color(RAIN_BARK[1])], 7)
		crown(tip + Vector3(0, 0.08, 0), Vector3(1.3, 0.42, 1.05), ["4F9040", "5F9F48", "427F3A"], 4, 8)
	crown(Vector3(half + 1.05, TOP + 1.75, 0.7), Vector3(0.9, 0.32, 0.6), ["5F9F48", "6DAD50", "4F9040"], 3, 8)
	# Ferns and orchids sit along the bough and in the fork.
	for q in [[0.34, 0.72, -0.72], [0.12, 0.97, -0.12], [0.13, 0.99, 0.12]]:
		var p := Vector3(half + q[0], TOP + q[1], q[2])
		for j in 6:
			frond(p, dir_of(j * 1.05), 0.17, 0.036, 0.6, 1.1, pick(LEAF_LIGHT), 4)
	for j in 6:
		var e := Vector3(half + 0.1 + 0.02 * j, TOP + 1.02 + 0.02 * sin(j * 2.0), 0.3 + 0.015 * j)
		for i in 4:
			two(e, e + dir_of(i * 1.6) * 0.026 + Vector3(0, 0.012, 0.006), e + dir_of(i * 1.6 + 0.9) * 0.026 + Vector3(0, 0.012, 0.006), Color("F4D24C"))
	plants_done(true)


# ---------------------------------------------------------------- the station

func _station() -> void:
	# The water tower: a tank of staves with iron hoops on four braced legs.
	var p := g(-3.15, -1.45)
	start()
	for x in [-0.17, 0.17]:
		for z in [-0.17, 0.17]:
			tube([p + Vector3(x * 1.15, -0.05, z * 1.15), p + Vector3(x, 0.62, z)], [0.026, 0.022], Transform3D.IDENTITY, [Color(SLEEPER[1])], 6)
	for sg in [-1.0, 1.0]:
		tube([p + Vector3(-0.19, 0.1, 0.19 * sg), p + Vector3(0.18, 0.5, 0.17 * sg)], [0.011, 0.011], Transform3D.IDENTITY, [Color(SLEEPER[2])], 5)
		tube([p + Vector3(0.19, 0.1, 0.19 * sg), p + Vector3(-0.18, 0.5, 0.17 * sg)], [0.011, 0.011], Transform3D.IDENTITY, [Color(SLEEPER[0])], 5)
	bb(Vector3(0.54, 0.035, 0.54), at(p + Vector3(0, 0.63, 0)), Color(SLEEPER[2]), 0.006)
	for k in 14:
		var a := TAU * k / 14.0
		var d := dir_of(a)
		bb(Vector3(0.04, 0.4, 0.112), at(p + d * 0.235 + Vector3(0, 0.85, 0), -a), tint(Color("B5895A"), 1.05 if k % 2 else 0.92), 0.005)
	for y in [0.72, 0.97]:
		tube([p + Vector3(0, y, 0), p + Vector3(0, y + 0.028, 0)], [0.266, 0.266], Transform3D.IDENTITY, [Color("6B7076")], 14)
	tube([p + Vector3(0, 1.05, 0), p + Vector3(0, 1.07, 0), p + Vector3(0, 1.24, 0)], [0.3, 0.29, 0.02], Transform3D.IDENTITY, [Color("B4553A"), Color("A34A32")], 12)
	tube([p + Vector3(0.2, 0.74, 0.12), p + Vector3(0.36, 0.72, 0.22), p + Vector3(0.4, 0.5, 0.25)], [0.028, 0.028, 0.02], Transform3D.IDENTITY, [Color("5F666C")], 7)
	solid()
	# The station: yellow walls, green shutters, a tiled roof, a bench, a clock.
	var c := g(-4.5, -1.6)
	var xf := at(c, 0.3)
	var put := func(size: Vector3, q: Vector3, key: String, r := 0.006) -> void:
		bb(size, Transform3D(xf.basis, xf * q), Color(key), r)
	start()
	put.call(Vector3(1.5, 0.08, 0.85), Vector3(0, 0.02, 0.06), "C9BFA8", 0.01)
	put.call(Vector3(1.22, 0.52, 0.5), Vector3(0, 0.32, -0.06), "EBC867", 0.01)
	put.call(Vector3(1.24, 0.09, 0.52), Vector3(0, 0.1, -0.06), "D8D0BC", 0.008)
	for x in [-0.42, 0.42]:
		put.call(Vector3(0.15, 0.2, 0.02), Vector3(x, 0.36, 0.195), "F8F2E2")
		for sg in [-1.0, 1.0]:
			put.call(Vector3(0.075, 0.21, 0.016), Vector3(x + sg * 0.115, 0.36, 0.204), "3F7F62")
	put.call(Vector3(0.19, 0.36, 0.02), Vector3(0, 0.24, 0.195), "3F7F62")
	put.call(Vector3(0.46, 0.09, 0.02), Vector3(0, 0.505, 0.2), "F8F2E2")
	for k in 5:
		put.call(Vector3(0.04, 0.045, 0.008), Vector3(-0.15 + k * 0.075, 0.505, 0.213), "2F5F8A", 0.0)
	for x in [-0.62, -0.2, 0.2, 0.62]:
		put.call(Vector3(0.03, 0.5, 0.03), Vector3(x, 0.3, 0.42), "8A6844")
	for sg in [-1.0, 1.0]:
		for k in 7:
			for r in 3:
				var t0 := r / 3.0
				var t1 := (r + 1) / 3.0
				var ez := 0.56 if sg > 0.0 else -0.42
				var x0 := -0.74 + k * 0.2114
				var a := Vector3(x0, lerpf(0.555, 0.84, t0) + 0.012, lerpf(ez, 0.02, t0))
				var b := Vector3(x0, lerpf(0.555, 0.84, t1) + 0.002, lerpf(ez, 0.02, t1))
				var w := Vector3(0.206, 0, 0)
				var nn := (xf.basis * Vector3(0, 0.9, sg * 0.5)).normalized()
				var col := tint(Color(["C2603E", "B45538", "CE6C48"][(k + r) % 3]), 1.0)
				tri3(xf * a, xf * (a + w), xf * (b + w), nn, col)
				tri3(xf * a, xf * (b + w), xf * b, nn, tint(col, 0.96))
	for x in [-0.61, 0.61]:
		tri3(xf * Vector3(x, 0.57, -0.31), xf * Vector3(x, 0.57, 0.19), xf * Vector3(x, 0.81, 0.02), xf.basis.x * signf(x), Color("EBC867"))
	put.call(Vector3(0.36, 0.02, 0.1), Vector3(0.42, 0.17, 0.3), "96744C")
	put.call(Vector3(0.02, 0.1, 0.08), Vector3(0.29, 0.11, 0.3), "7C5C3A")
	put.call(Vector3(0.02, 0.1, 0.08), Vector3(0.55, 0.11, 0.3), "7C5C3A")
	solid()
	# Sacks and chests of tea by the road, a signal with its arm down.
	start()
	for q in [[-2.55, -0.8, 0.2], [-2.75, -0.86, -0.3], [-2.64, -0.82, 0.9]]:
		var k: float = q[2]
		var s := g(q[0], q[1]) + Vector3(0, 0.075 + (0.15 if k > 0.5 else 0.0), 0)
		bb(Vector3(0.17, 0.15, 0.15), at(s, k * 0.5), Color("C79A5E"), 0.008)
		bb(Vector3(0.175, 0.02, 0.155), at(s + Vector3(0, 0.03, 0), k * 0.5), Color("8A6844"), 0.003)
		bb(Vector3(0.07, 0.06, 0.004), at(s + Vector3(0, -0.02, 0.0) + at(Vector3.ZERO, k * 0.5).basis.z * 0.077, k * 0.5), Color("3F7F62"), 0.0)
	var sp := g(half + 1.95, -0.75)
	tube([sp, sp + Vector3(0, 0.95, 0)], [0.02, 0.014], Transform3D.IDENTITY, [Color("F2EEE2")], 7)
	bb(Vector3(0.26, 0.055, 0.012), Transform3D(Basis(Vector3.BACK, -0.6), sp + Vector3(0.11, 0.8, 0.02)), Color("D8443C"), 0.003)
	bb(Vector3(0.035, 0.056, 0.013), Transform3D(Basis(Vector3.BACK, -0.6), sp + Vector3(0.15, 0.772, 0.021)), Color("F8F4E6"), 0.0)
	lump(Vector3(0.04, 0.05, 0.04), at(sp + Vector3(0, 0.97, 0)), Color("D8443C"), 6, 4)
	solid()


# ---------------------------------------------------------------- tea

## Rows of clipped tea bushes along the hillside, following the ground.
func _tea() -> void:
	plants()
	for side: float in [-1.0, 1.0]:
		for r in 11:
			var z := -2.75 - r * 0.42
			var v := 1.3 + (0.2 if r % 2 else 0.0)
			while v < 6.6:
				var zz := z + 0.22 * sin(v * 0.9 + side) + 0.05 * sin(v * 5.0)
				var x := centre(zz) + side * (cw(zz) + v)
				if absf(x) > 0.5 + 2.6 - zz * 0.72:
					break
				var skip := rng.randf() < 0.05
				for q in zones:
					if Vector2(x, zz).distance_to(Vector2(q[0], q[1])) < q[2] + 0.2:
						skip = true
				if not skip:
					var p := g(x, zz)
					var pale := clampf((-zz - 2.0) * 0.06, 0.0, 0.4)
					lump(Vector3(0.36, 0.2, 0.25), at(p + Vector3(0, 0.06, 0), 0.2 * cos(v * 0.9 + side) * side), tint(Color(TEA[rng.randi() % 4]), rng.randf_range(0.94, 1.06)).lerp(Color("B5D3B4"), pale), 7, 4)
				v += 0.3
	plants_done()


## A round tea hill a way off: a pale dome ringed with rows of bushes.
func _tea_hill(c: Vector3, r: float, hh: float, pale: float, rings: int) -> void:
	var mist := Color("C3DCD3")
	start()
	lump(Vector3(r * 2.0, hh * 2.0, r * 1.7), at(c), Color("86B45A").lerp(mist, pale), 14, 8)
	done(true, 2)
	plants(true)
	for k in rings:
		var el := lerpf(0.12, 1.3, float(k) / rings)
		var rr := r * cos(el)
		var y := hh * sin(el) * 0.97
		var n := maxi(5, int(rr * 5.2))
		for j in n:
			var a := PI * (j + 0.5 * (k % 2)) / n
			if rng.randf() < 0.06:
				continue
			lump(Vector3(1.4 * rr * PI / n, 0.19, 0.21), at(c + Vector3(cos(a) * rr, y, sin(a) * rr * 0.85), PI / 2.0 - a), tint(Color(TEA[rng.randi() % 4]), rng.randf_range(0.95, 1.05)).lerp(Color("86B45A"), 0.25).lerp(mist, pale), 7, 3)
	plants_done()


# ---------------------------------------------------------------- plants, hills

func _trees() -> void:
	plants()
	for t in [[-5.8, -2.6, 1.15, 3.3], [5.6, -2.4, 1.15, 3.3], [-6.2, -0.9, 1.0, 3.2]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 3)
	for t in [[-2.45, -1.6, 0.85], [3.0, -1.85, 0.95], [4.8, -1.2, 0.95], [-3.8, -2.35, 0.9]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[3.5, -1.05, 0.85], [-3.7, -0.95, 0.85], [4.4, -2.1, 0.95]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-2.3, -0.85, 0.7, "E8443C"], [2.95, -0.8, 0.75, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	# Shade trees stand here and there in the tea.
	for t in [[-3.4, -4.3, 1.15], [-5.4, -5.0, 1.3], [4.6, -4.6, 1.3], [-2.5, -6.2, 1.2], [5.9, -6.0, 1.3], [3.6, -7.0, 1.2]]:
		jungle_tree(g(t[0], t[1]) - Vector3(0, 0.03, 0), t[2], ["5F9B49", "72AC52", "4E8A42"])
	plants_done(true)


func _front() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for q in [[0.08, 1.0, -0.98, 0.44], [0.02, 1.2, -1.25, 0.5], [0.2, 1.35, -0.98, 0.42], [-0.02, 0.84, -1.3, 0.4]]:
			mossy(Vector3(side * (half + q[0] + 0.12), TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.5, water_y + 0.06)
	done(true).cast_shadow = SHADOW
	plants(true)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var x := side * (half + 0.3 + k * 0.55)
			fern_at(g(x, 0.72 + 0.06 * (k % 2)), 0.42)
		for k in 9:
			tuft(g(side * rng.randf_range(half + 0.1, half + 2.6), rng.randf_range(0.6, 1.2)), rng.randf_range(0.7, 1.1))
		creepers(Vector3(side * (half + 0.02), TOP + LOW - 0.1, 0.56), Vector3(side * (half + 0.12), TOP + LOW - 0.16, 0.9), 6, 0.2, 0.5)
	plants_done()


func _far() -> void:
	var w := water_y
	_tea_hill(Vector3(-3.6, w + 0.1, -11.6), 2.7, 1.9, 0.12, 9)
	_tea_hill(Vector3(4.7, w + 0.1, -11.4), 2.9, 2.0, 0.12, 9)
	_tea_hill(Vector3(0.4, w + 0.2, -14.6), 2.8, 1.8, 0.32, 8)
	_tea_hill(Vector3(-8.2, w, -13.0), 3.0, 2.3, 0.28, 8)
	_tea_hill(Vector3(9.4, w, -13.2), 3.0, 2.2, 0.28, 8)
	plants(true)
	for q in [[-5.5, 4.2, 8.0, "A9CFC6"], [2.8, 4.8, 9.0, "B4D6CE"], [10.0, 4.2, 8.0, "A9CFC6"], [-12.0, 4.6, 8.0, "B4D6CE"]]:
		lump(Vector3(q[2], q[1], 3.0), at(Vector3(q[0], w + 0.4, -19.5), 0.2), Color(q[3]), 12, 7)
	for k in 20:
		var x := rng.randf_range(-9.0, 9.0)
		var s := rng.randf_range(0.5, 0.9)
		crown(Vector3(x, w + 0.25 + s * 0.2, rng.randf_range(-10.2, -9.3)), Vector3(1.2, 0.9, 1.0) * s, ["6FA85C", "80B768", "62994F"], 4, 8)
	plants_done()


# ---------------------------------------------------------------- life

func _life() -> void:
	# Pickers among the rows, baskets on their backs.
	for q in [[-3.1, -2.98, 0.4, "E65C93"], [-3.75, -3.4, -0.5, "F2B630"], [3.95, -3.0, -0.3, "3F8FB0"], [4.5, -3.42, 0.7, "E8443C"], [-2.9, -3.85, 0.1, "7C5BB0"]]:
		folk(g(q[0], q[1]), q[2], q[3], "4A5470", {hat = "cone", skin = "B07A50", bare = true, pose = "carry", pack = "C79A5A"})
	# At the station, waiting; the keeper with a green flag by the road.
	var c := g(-4.5, -1.6)
	folk(c + Vector3(0.1, 0.06, 0.42), 0.2, "3F6FB0", "3A4458", {hat = "cap", hat_col = "C8302A", skin = "B07A50", pose = "stand"})
	folk(c + Vector3(-0.35, 0.06, 0.5), 0.5, "F4EEDF", "7C4E3A", {hat = "cone", skin = "B07A50", pose = "carry", bare = true})
	folk(g(2.75, -0.62), -0.6, "3A7CA5", "4A5470", {hat = "hair", hat_col = "2E2622", skin = "B07A50", bare = true, pose = "pick"})
	macaque(g(half + 1.4, -0.6), PI - 0.4, 1.0, false)
	hornbill(Vector3(half + 0.16, TOP + 1.0, -0.42), PI - 0.3, 0.95)
	kingfisher(Vector3(-half - 0.55, TOP + 0.128, 0.315), 0.3, 1.15)
	egret(Vector3(-1.1, water_y + 0.15, 1.75), 0.4, 1.05)
	egret(Vector3(0.55 + centre(-2.6), water_y + 0.12, -2.6), 2.7, 1.1)
	var before: int = m.get_child_count()
	for q in [[-1.5, 1.0, -5.6], [-1.85, 1.12, -5.9], [-1.35, 1.2, -6.0]]:
		egret_flying(Vector3(q[0], q[1], q[2]), 0.12, 1.0)
	group(before, Vector3(-1.5, 1.0, -5.6), "glide", Vector4(0.42, 0.02, -0.02, 14.0))
	for q in [[-2.35, 0.34, -0.78, "F2A531", 1.4], [2.3, -0.35, 0.95, "3FA3E8", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])
