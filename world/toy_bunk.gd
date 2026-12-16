## Bunk bed, the Toy room's ninth place, early in the evening: the railway
## comes along the edge of the lower bunk, through the frame of the bed's end
## (yarn can be tied to the hooks on its posts) and crosses to a pile of soft
## pillows. Behind are a desk with its lamp and a globe, which turns while a
## card runs a test ("spin"), a wardrobe and the window at dusk.
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -8.8
const WOOD := "B9C7D4"
const CLOTH := ["C9D3E0", "E9DCC6", "D8BFB8", "BFD0C0", "CFC5DC"]
## The post's top over the track (the scenario's post.top).
const POST := 1.35


func build() -> void:
	facets()
	rng.seed = 909
	near_z = 6.6
	sun_patch(Vector2(-1.9, 1.5), Vector2(2.4, 0.2), Vector2(0.9, -2.4), 2, 2)
	sun_patch(Vector2(2.2, 2.2), Vector2(2.4, 0.2), Vector2(0.9, -2.4), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "BCC4D6")
	_rug()
	_bed()
	_pillows()
	toy_rails()
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A rug like a night sky: a moon and stars on soft blue.
func _rug() -> void:
	start()
	var c := Vector2(0.1, -0.7)
	for q in [[2.05, 0.0, "E6DCC4"], [1.95, 0.004, "8FA3BD"], [1.6, 0.008, "9CB0C8"]]:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(c + Vector2.from_angle(TAU * i / 48.0) * float(q[0]))
		sunlit(pts, bed_y + 0.01 + q[1], Color(q[2]))
	disc(c + Vector2(-0.4, -0.1), Vector2(0.55, 0.55), bed_y + 0.026, Color("F1E4B8"), 28)
	disc(c + Vector2(-0.16, -0.2), Vector2(0.46, 0.46), bed_y + 0.03, Color("9CB0C8"), 28)
	for q in [[0.7, -0.6, 0.16], [0.95, 0.35, 0.12], [0.35, 0.85, 0.14], [-0.6, -1.1, 0.12], [1.2, -0.35, 0.08], [-1.15, 0.55, 0.1], [0.4, -1.2, 0.09]]:
		var p := c + Vector2(q[0], q[1])
		for k in 5:
			var a := -PI / 2.0 + TAU * k / 5.0
			var l := Vector2.from_angle(a + PI / 5.0) * float(q[2]) * 0.45
			var r := Vector2.from_angle(a - PI / 5.0) * float(q[2]) * 0.45
			flat(PackedVector2Array([p, p + r, p + Vector2.from_angle(a) * float(q[2]), p + l]), bed_y + 0.028, Color("F1E4B8"))
	done(true)


## The bunk bed on the left: drawers below, the lower mattress with the track
## along its edge, the end frame with its hooks, the upper bunk.
func _bed() -> void:
	var wood := Color(WOOD)
	var top := top_at(-1.0) - 0.044
	var len := 7.8
	var mid := -half - len / 2.0
	var z0 := -2.6
	var z1 := 0.52
	var zm := (z0 + z1) / 2.0
	start()
	# The base: a chest of drawers the length of the bed, a board on top.
	bb(Vector3(len, top - bed_y - 0.1, z1 - z0 - 0.06), at(Vector3(mid, (top - 0.1 + bed_y) / 2.0, zm)), wood, 0.02)
	bb(Vector3(len, 0.1, z1 - z0), at(Vector3(mid, top - 0.05, zm)), wood.lightened(0.12), 0.02)
	for k in 5:
		for r in 2:
			var c := Vector3(-half - 0.8 - k * 1.5, bed_y + 0.34 + r * 0.56, z1 - 0.024)
			bb(Vector3(1.4, 0.5, 0.03), at(c), Color("E4E9EC"), 0.014)
			for x in [-0.3, 0.3]:
				sph(Vector3.ONE * 0.085, c + Vector3(x, 0.03, 0.045), "B99468", 12)
	# The panel at the end, toward the gap.
	bb(Vector3(0.02, 0.9, 2.5), at(Vector3(-half + 0.008, bed_y + 0.62, zm - 0.05)), Color("E4E9EC"), 0.008)
	# The lower mattress and blanket, behind the track.
	bb(Vector3(len - 0.3, 0.24, 2.0), at(Vector3(mid - 0.15, top + 0.12, -1.46)), Color("F4F0E6"), 0.07)
	bb(Vector3(len - 2.2, 0.06, 2.04), at(Vector3(mid - 1.1, top + 0.25, -1.46)), Color("B5C6D6"), 0.025)
	for k in 9:
		bb(Vector3(0.12, 0.004, 2.0), at(Vector3(-half - 2.5 - k * 0.62, top + 0.283, -1.46)), Color("E9E2CF"), 0.001)
	# The end frame: two posts the track runs between, bars above the train.
	for z in [-0.4, 0.4]:
		bb(Vector3(0.14, POST + 0.5, 0.14), at(Vector3(-half - 0.08, top + (POST + 0.5) / 2.0, z)), wood, 0.025)
	for yy in [0.78, 1.12, 1.46]:
		bb(Vector3(0.07, 0.09, 0.72), at(Vector3(-half - 0.08, top + yy, 0)), wood.darkened(0.05), 0.02)
	bb(Vector3(0.14, POST + 0.5, 0.14), at(Vector3(-half - 0.08, top + (POST + 0.5) / 2.0, z0 + 0.1)), wood, 0.025)
	# The upper bunk.
	var up := top + POST + 0.2
	bb(Vector3(len, 0.3, 0.09), at(Vector3(mid, up + 0.15, z1 - 0.06)), wood, 0.025)
	bb(Vector3(0.09, 0.3, z1 - z0), at(Vector3(-half - 0.08, up + 0.15, zm)), wood.darkened(0.04), 0.025)
	bb(Vector3(len - 0.2, 0.3, z1 - z0 - 0.2), at(Vector3(mid - 0.05, up + 0.3, zm)), Color("F4F0E6"), 0.08)
	done(true)
	# The hooks for yarn: brass, on the posts at the heights of the pins.
	for z in [-0.29, 0.29]:
		for yy in [0.6, 1.2]:
			beam(Vector3(-half - 0.06, yy, signf(z) * 0.36), Vector3(-half, yy, z), 0.02, "C9A14F", 8)
			ring(Vector3(-half + 0.012, yy, z), 0.032, 0.011, "D9BE78", Basis(Vector3.RIGHT, PI / 2.0))
	# Pillow and sleepy rabbit at the far end, a blanket over the rail above.
	cushion(Vector3(-half - 1.0, top + 0.22, -1.5), Vector3(1.0, 0.34, 1.5), "F7F3EA", "D8DEE6", 2)
	_rabbit(Vector3(-half - 1.5, top + 0.27, -0.78), 0.62, 0.35)
	start()
	for k in 8:
		bb(Vector3(0.24, 0.52, 0.03), at(Vector3(-half - 1.4 - k * 0.24, up + 0.2, z1 + 0.012)), Color(CLOTH[k % 5]), 0.012)
	done(true)


func _rabbit(p: Vector3, s: float, yaw: float) -> void:
	var xf := at(p, yaw)
	var key := "D9CDC2"
	start()
	var put := func(size: Vector3, c: Vector3, k: String, tilt := 0.0) -> void:
		lump(size * s, xf * Transform3D(Basis(Vector3.BACK, tilt), c * s), Color(k), 8 if size.x > 0.3 else 6, 5 if size.y > 0.3 else 4)
	put.call(Vector3(0.52, 0.58, 0.46), Vector3(0, 0.28, 0), key)
	put.call(Vector3(0.46, 0.44, 0.42), Vector3(0, 0.72, 0.03), key)
	for x in [-1.0, 1.0]:
		put.call(Vector3(0.14, 0.54, 0.09), Vector3(x * 0.13, 1.1, -0.02), key, -x * 0.22)
		put.call(Vector3(0.08, 0.42, 0.06), Vector3(x * 0.13, 1.1, 0.025), "E3B9B4", -x * 0.22)
		put.call(Vector3(0.18, 0.15, 0.36), Vector3(x * 0.16, 0.07, 0.26), key)
		put.call(Vector3(0.15, 0.35, 0.15), Vector3(x * 0.26, 0.36, 0.1), key, x * 0.4)
		put.call(Vector3(0.05, 0.06, 0.035), Vector3(x * 0.09, 0.76, 0.225), "3A3230")
	put.call(Vector3(0.065, 0.05, 0.045), Vector3(0, 0.69, 0.235), "D98C92")
	solid()


## The soft side: pillows piled up, the track on the topmost.
func _pillows() -> void:
	var top := top_at(1.0) - 0.04
	var hh := top - bed_y
	var x := half
	for k in 5:
		var w := [1.5, 1.45, 1.5, 1.4, 1.5][k] as float
		var parts := [0.27, 0.25, 0.25, 0.23] if k % 2 == 0 else [0.25, 0.27, 0.23, 0.25]
		var y := bed_y
		for j in 4:
			var c: float = parts[j] * hh
			var off := [0.05, 0.015, 0.04, 0.0][j] as float
			cushion(Vector3(x + w / 2.0 + off, y, 0.02 * (j % 2)), Vector3(w, c, 1.16 + 0.04 * (3 - j)), CLOTH[(k * 2 + [0, 2, 4, 1][j]) % 5],
				"#" + Color(CLOTH[(k * 2 + [0, 2, 4, 1][j]) % 5]).darkened(0.16).to_html(false), j + k)
			y += c
		x += w + 0.04


func _far_side() -> void:
	var y := bed_y
	room_window(Vector3(0.1, 1.35, WALL_Z + 0.06), Vector2(2.3, 1.9), "E6CFCF", "C5CADC")
	_desk(Vector3(0.15, y, -6.6))
	# A wardrobe, a robe on its door.
	start()
	var c := Vector3(3.5, y, -7.6)
	bb(Vector3(2.0, 3.9, 1.3), at(c + Vector3(0, 1.95, 0)), Color("DCD3C0"), 0.04)
	for s in [-1.0, 1.0]:
		bb(Vector3(0.92, 3.4, 0.05), at(c + Vector3(s * 0.48, 2.0, 0.66)), Color("EDE6D6"), 0.02)
		bb(Vector3(0.62, 1.3, 0.02), at(c + Vector3(s * 0.48, 2.75, 0.692)), Color("DCD3C0"), 0.01)
		bb(Vector3(0.62, 1.4, 0.02), at(c + Vector3(s * 0.48, 1.15, 0.692)), Color("DCD3C0"), 0.01)
	solid()
	for s in [-1.0, 1.0]:
		sph(Vector3.ONE * 0.1, c + Vector3(s * 0.08, 1.95, 0.73), "B99468", 12)
	framed(Vector3(1.9, 1.7, WALL_Z + 0.06), Vector2(0.6, 0.8), 2)


## A desk with a lamp, pencils, books and the globe.
func _desk(p: Vector3) -> void:
	var t := 1.24
	start()
	bb(Vector3(3.1, 0.09, 1.2), at(p + Vector3(0, t, 0)), Color("E4E6E4"), 0.02)
	for x in [-1.42, 1.42]:
		for z in [-0.5, 0.5]:
			bb(Vector3(0.11, t, 0.11), at(p + Vector3(x, t / 2.0, z)), Color("C3CBD2"), 0.015)
	bb(Vector3(0.95, 0.5, 1.0), at(p + Vector3(0.9, t - 0.28, 0)), Color("CDD4D9"), 0.015)
	for k in 2:
		bb(Vector3(0.85, 0.2, 0.03), at(p + Vector3(0.9, t - 0.17 - k * 0.23, 0.51)), Color("ECEEEC"), 0.01)
	# A chair pushed in.
	var c := p + Vector3(-0.55, 0, 0.95)
	bb(Vector3(0.75, 0.08, 0.7), at(c + Vector3(0, 0.72, 0)), Color("CFA79D"), 0.02)
	for x in [-0.32, 0.32]:
		for z in [-0.28, 0.28]:
			bb(Vector3(0.07, 0.7, 0.07), at(c + Vector3(x, 0.35, z)), Color("D8B9B0"), 0.01)
		bb(Vector3(0.07, 0.85, 0.07), at(c + Vector3(x, 1.12, 0.3)), Color("D8B9B0"), 0.01)
	bb(Vector3(0.75, 0.24, 0.06), at(c + Vector3(0, 1.42, 0.3)), Color("CFA79D"), 0.02)
	for k in 4:
		book(p + Vector3(0.95, t + 0.045 + k * 0.1, -0.1), Vector3(0.62, 0.095, 0.44), 0.1 * (k - 1), Color(["9DB9CC", "D9A79A", "E6CF9A", "A9C4A2"][k]))
	solid()
	# The lamp, on.
	var l := p + Vector3(-1.15, t + 0.045, -0.15)
	cyl(0.2, 0.05, l + Vector3(0, 0.025, 0), "C98F86", 18)
	beam(l + Vector3(0, 0.05, 0), l + Vector3(-0.16, 0.5, 0), 0.022, "C98F86", 8)
	beam(l + Vector3(-0.16, 0.5, 0), l + Vector3(0.18, 0.86, 0.04), 0.022, "C98F86", 8)
	var tilt := Basis(Vector3.BACK, 0.5)
	m._cyl(0.24, 0.26, Transform3D(tilt, l + Vector3(0.26, 0.8, 0.04)), "D9A399", 18, 0.09)
	sph(Vector3.ONE * 0.2, l + Vector3(0.3, 0.7, 0.04), "FFF1C0", 14)
	_globe(p + Vector3(0.12, t + 0.045, 0.05))


func _globe(p: Vector3) -> void:
	cyl(0.2, 0.05, p + Vector3(0, 0.025, 0), "B99468", 18)
	cyl(0.025, 0.14, p + Vector3(0, 0.1, 0), "B99468", 8)
	var c := p + Vector3(0, 0.5, 0)
	var axis := Vector3(-0.38, 1.0, 0).normalized()
	var r := 0.33
	ring(c, r + 0.04, 0.018, "D9BE78", Basis(Vector3.RIGHT, PI / 2.0))
	var before: int = m.get_child_count()
	sph(Vector3.ONE * r * 2.0, c, "8FB6CC", 24)
	# The lands: flat lumps just proud of the sea.
	for q in [[0.2, 0.5, 0.3, 0.22], [0.5, 0.1, 0.22, 0.26], [0.9, -0.5, 0.16, 0.24], [2.1, 0.45, 0.34, 0.24], [2.6, 0.2, 0.3, 0.2], [2.3, -0.2, 0.2, 0.28], [3.7, 0.5, 0.36, 0.2],
			[4.3, 0.25, 0.28, 0.22], [4.7, -0.45, 0.22, 0.14], [5.6, 0.6, 0.2, 0.14]]:
		var d := Vector3(cos(q[0]) * cos(q[1]), sin(q[1]), sin(q[0]) * cos(q[1]))
		sph(Vector3(q[2], q[3], 0.12), c + d * (r - 0.038), "B9C99A", 12, Basis.looking_at(d))
	turning(before, c, 0.35, axis)


func _front() -> void:
	var y := bed_y
	# Slippers side by side, a story left open, a toy lantern.
	for x in [-1.5, -1.12]:
		var xf := at(Vector3(x, y, 1.95), 0.1)
		sph(Vector3(0.32, 0.07, 0.7), xf * Vector3(0, 0.035, 0), "E8DCC6", 16, xf.basis)
		sph(Vector3(0.34, 0.28, 0.4), xf * Vector3(0, 0.1, -0.13), "C3A6B0", 16, xf.basis)
		sph(Vector3(0.23, 0.12, 0.18), xf * Vector3(0, 0.1, 0.05), "8F7480", 12, xf.basis)
	start()
	var b := at(Vector3(0.5, y, 1.75), -0.25)
	bb(Vector3(1.02, 0.02, 0.66), b * Transform3D(Basis(), Vector3(0, 0.01, 0)), Color("7F93B0"), 0.006)
	for s in [-1.0, 1.0]:
		bb(Vector3(0.47, 0.035, 0.6), b * Transform3D(Basis(Vector3.BACK, -s * 0.05), Vector3(s * 0.245, 0.045, 0)), Color("FAF4E4"), 0.006)
		for k in 6:
			quad(b * Vector3(s * 0.245 - 0.17, 0.068 - s * 0.0, -0.2 + k * 0.07), b.basis * Vector3(0.34 - 0.08 * (k % 3), 0, 0), b.basis * Vector3(0, 0, 0.018), Vector3.UP, Color("B4AB9C"))
	solid()
	for q in [[2.2, 1.75, 0.3, "D9A79A"], [2.55, 1.9, 0.9, "9DB9CC"]]:
		start()
		wood_block(Vector3(q[0], y, q[1]), Vector3.ONE * 0.24, q[2], q[3])
		solid()
	spinning_top(Vector3(1.6, y, 2.1), 0.9)
