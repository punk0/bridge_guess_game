## Cushion landing, the Toy room's second place: a toy airfield on a play mat,
## crossed from a firm pile of books to a pile of soft floor cushions. On the
## left a shoebox hangar and the control tower, on the right a tin carousel of
## little planes and a play tent; the window and its curtains behind. Paper
## planes lie in front.
## The carousel turns and the helicopter's rotor spins while a card runs a test
## (LevelView "spin"). Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.4
const MAT_Z := [-7.0, 3.4]
const MAT_W := 1.36                 # half the mat's width
const RUNWAY := 0.6                 # half the runway's
const CLOTH := ["E98B7A", "F1C75B", "7FB7C9", "A7C98F", "C7A3D0", "F0DDBE"]


func build() -> void:
	m.flat_shapes = false
	rng.seed = 271
	near_z = 6.4
	sun_patch(Vector2(-4.6, 1.9), Vector2(2.3, -0.4), Vector2(1.2, -2.4), 2, 2)
	sun_patch(Vector2(1.7, -2.2), Vector2(2.3, -0.4), Vector2(1.2, -2.6), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "E3D3C6")
	_mat()
	_books()
	_cushions()
	toy_road()
	_road_toys()
	_airfield()
	_carousel(Vector3(2.7, bed_y, -3.5))
	_tent(Vector3(3.9, bed_y, -6.3))
	_far_side()
	_front()


func water_args() -> Array:
	return []


## The play mat: printed grass, a runway going away under the bridge, a
## taxiway to the hangar, a helicopter's circle.
func _mat() -> void:
	var y := bed_y + 0.014
	var z0: float = MAT_Z[0]
	var z1: float = MAT_Z[1]
	start()
	bb(Vector3(2.0 * MAT_W, 0.014, z1 - z0), at(Vector3(0, bed_y + 0.007, (z0 + z1) / 2.0)), Color("3F7F55"), 0.005)
	solid()
	start()
	sunlit(rect(Rect2(-MAT_W + 0.02, z0 + 0.02, 2.0 * MAT_W - 0.04, z1 - z0 - 0.04)), y + 0.001, Color("F2E6C4"))
	# Mown in bands.
	var z := z0 + 0.07
	var k := 0
	while z < z1 - 0.08:
		sunlit(rect(Rect2(-MAT_W + 0.07, z, 2.0 * MAT_W - 0.14, minf(0.5, z1 - 0.07 - z))), y + 0.003, Color("79B765" if k % 2 else "86C270"))
		z += 0.5
		k += 1
	# Runway and taxiway.
	var tar := Color("69717D")
	sunlit(rect(Rect2(-RUNWAY - 0.035, z0 + 0.3, 2.0 * RUNWAY + 0.07, z1 - z0 - 0.6)), y + 0.005, Color(CREAM))
	sunlit(rect(Rect2(-MAT_W + 0.07, -3.35, MAT_W - RUNWAY, 0.62)), y + 0.0062, Color("7A828D"))
	sunlit(rect(Rect2(-RUNWAY, z0 + 0.33, 2.0 * RUNWAY, z1 - z0 - 0.66)), y + 0.0075, tar)
	var line := func(r: Rect2, c := "FDFBF3") -> void: flat(rect(r), y + 0.0098, Color(c))
	z = z0 + 1.6
	while z < z1 - 1.5:
		line.call(Rect2(-0.024, z, 0.048, 0.42))
		z += 0.74
	for e in [[z1 - 0.95, 0.5], [z0 + 0.45, 0.5]]:
		for i in 8:
			line.call(Rect2(-0.5 + i * 0.133 + (0.02 if i > 3 else 0.0), e[0], 0.06, e[1]))
	for s in [-1.0, 1.0]:
		for zz in [1.0, -0.9, -4.6]:
			line.call(Rect2(s * 0.33 - 0.06, zz, 0.12, 0.34))
	line.call(Rect2(-MAT_W + 0.1, -3.052, MAT_W - RUNWAY - 0.04, 0.02), "F5C64A")
	# Lights down both edges.
	for i in 24:
		var zz := lerpf(z0 + 0.45, z1 - 0.45, i / 23.0)
		for s in [-1.0, 1.0]:
			disc(Vector2(s * (RUNWAY + 0.085), zz), Vector2(0.02, 0.02), y + 0.0055, Color("F5C64A" if i % 2 else "E98B7A"), 7)
	# The helicopter's circle.
	var hc := Vector2(0.99, -1.75)
	disc(hc, Vector2(0.29, 0.29), y + 0.0055, Color(CREAM), 20)
	disc(hc, Vector2(0.26, 0.26), y + 0.0068, Color("5E8FB5"), 20)
	# Printed bushes and flowers.
	for i in 46:
		var s := -1.0 if i % 2 else 1.0
		var c := Vector2(s * rng.randf_range(0.8, 1.22), rng.randf_range(z0 + 0.2, z1 - 0.2))
		if c.distance_to(hc) < 0.4 or (s < 0.0 and c.y > -3.5 and c.y < -2.6):
			continue
		if i % 4 == 0:
			for q in [[0.0, 0.0, 0.07], [0.06, 0.02, 0.05], [-0.05, 0.025, 0.05]]:
				disc(c + Vector2(q[0], q[1]), Vector2(q[2], q[2]), y + 0.0052, Color("5A9E55"), 9)
		else:
			disc(c, Vector2(0.02, 0.02), y + 0.0052, Color(["FBF6EA", "F5C64A", "F28482"][i % 3]), 6)
	done(true)


func _books() -> void:
	start()
	var top := top_at(-1.0) - 0.032
	book_pile(-half, -1.0, 1.4, 0.98, top, [0.18, 0.12, 0.16, 0.1, 0.17, 0.12, 0.16],
		["2C8C93", "E2A52F", "B83E6B", "2F6FAE", "C5453F", "3F9466", "2F6FAE"],
		["THE ATLAS", "", "KNIGHTS AND CASTLES", "", "HOW THINGS FLY", "", "ONE HUNDRED AEROPLANES"])
	var x := half + 1.46
	var k := 0
	while x < half + 7.6:
		var hs := []
		var cs := []
		for j in 6 + (k % 3):
			hs.append(rng.randf_range(0.09, 0.17))
			cs.append(COVERS[(k * 3 + j * 5 + 4) % COVERS.size()])
		book_pile(-x, -1.0, 1.32, 0.96, top, hs, cs)
		x += 1.38
		k += 1
	solid()


## The soft side: piles of floor cushions, their top level with the road.
func _cushions() -> void:
	var top := top_at(1.0) - 0.028
	var hh := top - bed_y
	var x := half
	for k in 5:
		var w := [1.5, 1.4, 1.55, 1.4, 1.5][k] as float
		var parts := [0.36, 0.33, 0.31] if k % 2 == 0 else [0.28, 0.38, 0.34]
		var y := bed_y
		for j in 3:
			var c: float = parts[j] * hh
			# The lower ones bulge a little under the weight, back from the edge.
			var off := 0.0 if j == 2 else [0.05, 0.02][j] as float
			cushion(Vector3(x + w / 2.0 + off, y, 0.02 * (j - 1)), Vector3(w, c, 1.12 + 0.05 * (2 - j)), CLOTH[(k * 2 + [3, 2, 0][j]) % 5],
				CLOTH[(k + j * 3 + 5) % 6], j + k)
			y += c
		x += w + 0.04


func _road_toys() -> void:
	var y := top_at(1.0) - 0.03
	for side in [-1.0, 1.0]:
		for z in [-0.35, 0.35]:
			# Posts at the bridge's ends, as a runway's markers.
			var p := Vector3(side * (half + 0.09), y, z)
			cyl(0.055, 0.02, p + Vector3(0, 0.01, 0), "E2BA85", 12)
			for k in 4:
				cyl(0.032, 0.045, p + Vector3(0, 0.042 + k * 0.045, 0), "F07F3A" if k % 2 == 0 else CREAM, 12)
			sph(Vector3.ONE * 0.075, p + Vector3(0, 0.225, 0), "E0483A", 12)
	for q in [[-2.0, 0.38], [-2.35, -0.37], [1.95, -0.37], [2.35, 0.38]]:
		_cone(Vector3(q[0], y, q[1]))
	# The windsock, on the books.
	var s := Vector3(-2.65, y, -0.4)
	cyl(0.05, 0.02, s + Vector3(0, 0.01, 0), "E2BA85", 12)
	cyl(0.01, 0.46, s + Vector3(0, 0.24, 0), CREAM, 8)
	var along := Basis(Vector3.BACK, -PI / 2.0 - 0.18)
	for k in 5:
		cyl(0.052 - k * 0.006, 0.055, s + Vector3(0.036 + k * 0.054, 0.45 - k * 0.0098, 0), "F07F3A" if k % 2 == 0 else CREAM, 10, 0.046 - k * 0.006, along)


func _cone(p: Vector3) -> void:
	box(Vector3(0.09, 0.012, 0.09), p + Vector3(0, 0.006, 0), "F07F3A")
	cyl(0.035, 0.05, p + Vector3(0, 0.035, 0), "F07F3A", 10, 0.025)
	cyl(0.025, 0.025, p + Vector3(0, 0.072, 0), CREAM, 10, 0.019)
	cyl(0.019, 0.035, p + Vector3(0, 0.102, 0), "F07F3A", 10, 0.008)


func _airfield() -> void:
	# The airliner, waiting at the far end; a small one on the taxiway.
	toy_plane(Vector3(0.04, bed_y + 0.03, -3.5), -PI / 2.0 - 0.06, "E0483A", 1.3)
	toy_plane(Vector3(-1.04, bed_y + 0.03, -2.98), 0.1, "F5B82E", 0.72, true)
	_helicopter(Vector3(0.99, bed_y + 0.022, -1.75), 2.5, 1.0)
	_hangar(Vector3(-2.75, bed_y, -3.1))
	_tower(Vector3(-1.85, bed_y, -4.85))
	# A fuel cart and luggage on the grass.
	toy_wagon(Vector3(-0.98, bed_y + 0.02, -2.15), 0.35, "3B82CC", "blocks", 1.0)
	toy_wagon(Vector3(-1.02, bed_y + 0.02, -1.72), 0.15, "55B266", "", 1.0)
	for q in [[1.1, -3.1, 1.0, true], [1.05, -4.4, 1.2, false], [-1.15, -5.6, 1.1, false], [1.15, -5.7, 0.9, true]]:
		toy_tree(Vector3(q[0], bed_y + 0.018, q[1]), q[2], "55A35C" if q[3] else "489451", q[3])


## A shoebox on its side for a hangar, its lid for a roof.
func _hangar(p: Vector3) -> void:
	var card := Color("C9A273")
	var w := 1.5      # along z
	var d := 1.35     # along x
	var hh := 0.95
	start()
	bb(Vector3(d, 0.03, w), at(p + Vector3(0, 0.015, 0)), card, 0.005)
	bb(Vector3(0.03, hh, w), at(p + Vector3(-d / 2.0, hh / 2.0, 0)), card.darkened(0.1), 0.005)
	for s in [-1.0, 1.0]:
		bb(Vector3(d, hh, 0.03), at(p + Vector3(0, hh / 2.0, s * w / 2.0)), card, 0.005)
	# The lid: blue paper with white stripes, its rim turned down.
	bb(Vector3(d + 0.1, 0.03, w + 0.1), at(p + Vector3(0, hh + 0.02, 0)), Color("7FB7C9"), 0.006)
	bb(Vector3(0.025, 0.2, w + 0.1), at(p + Vector3(d / 2.0 + 0.05, hh - 0.07, 0)), Color("7FB7C9"), 0.005)
	for s in [-1.0, 1.0]:
		bb(Vector3(d + 0.1, 0.2, 0.025), at(p + Vector3(0, hh - 0.07, s * (w / 2.0 + 0.05))), Color("7FB7C9"), 0.005)
		for i in 7:
			quad(p + Vector3(-0.66 + i * 0.2, hh - 0.165, s * (w / 2.0 + 0.0635)), Vector3(0.06, 0, 0), Vector3(0, 0.19, 0), Vector3(0, 0, s), Color(CREAM))
	solid()
	# Crayon drawings on the side: a sun, a plane, a name.
	label("HANGAR", p + Vector3(0, 0.46, w / 2.0 + 0.018), Vector3.BACK, 190, Color("B5483C"))
	start()
	var f := p + Vector3(0, 0, w / 2.0 + 0.017)
	for i in 10:
		var a := TAU * i / 10.0
		var c := f + Vector3(0.47, 0.68, 0)
		tri3(c, c + Vector3(cos(a), sin(a), 0) * 0.055, c + Vector3(cos(a + 0.63), sin(a + 0.63), 0) * 0.055, Vector3.BACK, Color("F5B82E"))
		quad(c + Vector3(cos(a), sin(a), 0) * 0.07, Vector3(cos(a), sin(a), 0) * 0.03, Vector3(-sin(a), cos(a), 0) * 0.01, Vector3.BACK, Color("F5B82E"))
	for i in 12:
		quad(f + Vector3(-0.62 + i * 0.105, 0.05, 0), Vector3(0.06, 0, 0), Vector3(0, rng.randf_range(0.07, 0.15), 0), Vector3.BACK, Color("79B765"))
	done()
	toy_plane(p + Vector3(0.05, 0.03, 0), 0.0, "3B82CC", 0.85, true)


## The control tower: a cardboard tube with a glass room on top.
func _tower(p: Vector3) -> void:
	cyl(0.3, 0.05, p + Vector3(0, 0.025, 0), "E2BA85", 20)
	for k in 5:
		cyl(0.17, 0.2, p + Vector3(0, 0.15 + k * 0.2, 0), CREAM if k % 2 == 0 else "E98B7A", 20)
	cyl(0.19, 0.08, p + Vector3(0, 1.09, 0), "E2BA85", 20, 0.29)
	cyl(0.27, 0.22, p + Vector3(0, 1.24, 0), "9CCBDD", 12, 0.31)
	for k in 12:
		var a := TAU * k / 12.0
		beam(p + Vector3(cos(a) * 0.275, 1.13, sin(a) * 0.275), p + Vector3(cos(a) * 0.315, 1.35, sin(a) * 0.315), 0.011, CREAM, 4)
	cyl(0.36, 0.05, p + Vector3(0, 1.375, 0), "E0483A", 20, 0.33)
	cyl(0.1, 0.06, p + Vector3(0, 1.43, 0), "E0483A", 12, 0.06)
	cyl(0.008, 0.3, p + Vector3(0, 1.6, 0), "B98650", 6)
	sph(Vector3.ONE * 0.05, p + Vector3(0, 1.76, 0), "F5B82E", 8)


func _helicopter(p: Vector3, yaw: float, s: float) -> void:
	var xf := at(p, yaw)
	var b := xf.basis
	sph(Vector3(0.34, 0.25, 0.23) * s, xf * (Vector3(0, 0.19, 0) * s), "55B266", 16, b)
	sph(Vector3(0.2, 0.18, 0.2) * s, xf * (Vector3(0.085, 0.205, 0) * s), "9CCBDD", 14, b)
	beam(xf * (Vector3(-0.12, 0.21, 0) * s), xf * (Vector3(-0.42, 0.25, 0) * s), 0.028 * s, "55B266", 8)
	prism([Vector2(-0.46, 0.24) * s, Vector2(-0.38, 0.24) * s, Vector2(-0.43, 0.37) * s, Vector2(-0.48, 0.37) * s], 0.02 * s, xf, "F5B82E")
	m._cyl(0.012 * s, 0.08 * s, Transform3D(b, xf * (Vector3(0, 0.33, 0) * s)), "3B4048", 8)
	for z in [-0.1, 0.1]:
		beam(xf * (Vector3(-0.15, 0.015, z) * s), xf * (Vector3(0.16, 0.015, z) * s), 0.011 * s, "3B4048", 6)
		for x in [-0.07, 0.08]:
			beam(xf * (Vector3(x, 0.015, z) * s), xf * (Vector3(x, 0.1, z * 0.6) * s), 0.008 * s, "3B4048", 5)
	var before: int = m.get_child_count()
	var top := xf * (Vector3(0, 0.372, 0) * s)
	start()
	for k in 3:
		bb(Vector3(0.36, 0.01, 0.045) * s, Transform3D(Basis(Vector3.UP, TAU * k / 3.0), top) * Transform3D(Basis(), Vector3(0.18 * s, 0, 0)), Color("F5B82E"), 0.003)
	solid()
	sph(Vector3.ONE * 0.04 * s, top, "E0483A", 8)
	turning(before, top, 5.0)


## A tin carousel: four little planes on arms round a striped post.
func _carousel(p: Vector3) -> void:
	cyl(0.62, 0.07, p + Vector3(0, 0.035, 0), "3B82CC", 28)
	cyl(0.63, 0.025, p + Vector3(0, 0.07, 0), "F5C64A", 28)
	cyl(0.5, 0.1, p + Vector3(0, 0.13, 0), "E98B7A", 24, 0.4)
	for k in 7:
		cyl(0.065, 0.12, p + Vector3(0, 0.24 + k * 0.12, 0), CREAM if k % 2 == 0 else "E0483A", 14)
	var before: int = m.get_child_count()
	var top := p + Vector3(0, 1.08, 0)
	cyl(0.4, 0.2, top + Vector3(0, 0.1, 0), "F5C64A", 16, 0.03)
	cyl(0.42, 0.03, top, "E0483A", 16)
	sph(Vector3.ONE * 0.09, top + Vector3(0, 0.23, 0), "E0483A", 10)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		beam(top + d * 0.3, top + d * 0.84 + Vector3(0, 0.04, 0), 0.014, "B98650", 6)
		beam(top + d * 0.82 + Vector3(0, 0.04, 0), top + d * 0.86 + Vector3(0, -0.3, 0), 0.006, "3B4048", 4)
		# Nose first along the circle, as it turns.
		toy_plane(top + d * 0.86 + Vector3(0, -0.53, 0), atan2(-cos(a), -sin(a)) + PI, ["E0483A", "55B266", "8E62C4", "3B82CC"][k], 0.52, true)
	turning(before, top, 0.5)


## A play tent: four poles, cloth, a string of flags.
func _tent(p: Vector3) -> void:
	m.flat_shapes = true
	var r := 1.35
	var hh := 2.7
	var tip := p + Vector3(0, hh, 0)
	start()
	var n := 8
	for k in n:
		var a0 := TAU * (k + 0.5) / n + PI / 2.0
		var a1 := TAU * (k + 1.5) / n + PI / 2.0
		var f0 := p + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var f1 := p + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var nn := Vector3(cos((a0 + a1) / 2.0), 0.45, sin((a0 + a1) / 2.0)).normalized()
		var col := Color("F4EAD6") if k % 2 else Color("E7B7A2")
		if k == n - 1:
			# The way in: dark inside, the cloth tied back.
			var mid := (f0 + f1) / 2.0
			var up := tip.lerp(mid, 0.28)
			tri3(f0, f1, up, nn, Color("6B5248"))
			tri3(f0, f0.lerp(f1, 0.22), up, nn, col.darkened(0.06))
			tri3(f1.lerp(f0, 0.22), f1, up, nn, col.darkened(0.06))
			tri3(tip.lerp(f0, 0.28), tip.lerp(f1, 0.28), tip, nn, col)
			tri3(f0, up, tip.lerp(f0, 0.28), nn, col)
			tri3(f1, up, tip.lerp(f1, 0.28), nn, col)
		else:
			tri3(f0, f1, tip, nn, col)
	solid()
	m.flat_shapes = false
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		beam(p + Vector3(0, hh - 0.3, 0) + d * 0.1, tip - d * 0.16 + Vector3(0, 0.3, 0), 0.03, "C99A60", 8)
	beanbag(p + Vector3(-1.9, 0, 0.5), Vector3(1.1, 0.75, 1.0), "C7A3D0", 0.6)


## The window with its curtains, a radiator under it, a shelf of toys, a kite.
func _far_side() -> void:
	var c := Vector3(-0.5, bed_y, WALL_Z)
	start()
	var white := Color("FBF6EA")
	bb(Vector3(3.5, 3.3, 0.06), at(c + Vector3(0, 3.35, 0.03)), white, 0.02)
	bb(Vector3(3.8, 0.1, 0.42), at(c + Vector3(0, 1.72, 0.2)), white, 0.03)
	for i in 2:
		for j in 2:
			quad(c + Vector3(-1.6 + i * 1.65, 1.95 + j * 1.5, 0.064), Vector3(1.52, 0, 0), Vector3(0, 1.36, 0), Vector3.BACK, Color("CDE8F2"))
			quad(c + Vector3(-1.6 + i * 1.65, 1.95 + j * 1.5, 0.066), Vector3(1.52, 0, 0), Vector3(0, 0.3 if j == 0 else 0.0, 0), Vector3.BACK, Color("BFDDB8"))
	# The radiator: a flat panel, its ribs only faint lines (real fins made hard
	# dark stripes right behind the bridge).
	bb(Vector3(2.7, 0.95, 0.14), at(c + Vector3(0, 0.82, 0.2)), white, 0.04)
	for k in 17:
		quad(c + Vector3(-1.21 + k * 0.15, 0.42, 0.2712), Vector3(0.022, 0, 0), Vector3(0, 0.8, 0), Vector3.BACK, Color("EDE5D6"))
	solid()
	# Curtains: folds down to the floor.
	m.flat_shapes = true
	for s in [-1.0, 1.0]:
		start()
		var n := 14
		for k in n:
			var a := Vector2(s * (1.6 + k * 0.065), 0.16 + 0.07 * (k % 2))
			var b := Vector2(s * (1.6 + (k + 1) * 0.065), 0.16 + 0.07 * ((k + 1) % 2))
			var p0 := c + Vector3(a.x, 0.06, a.y)
			var p1 := c + Vector3(b.x, 0.06, b.y)
			var nn := Vector3(-(b.y - a.y) * s * 0.25, 0, 0.065).normalized()
			_quad4(p0, p1, p1 + Vector3(0, 5.2, 0), p0 + Vector3(0, 5.2, 0), nn, Color("A3C4CC" if k % 2 else "ABCBD2"))
		solid()
	m.flat_shapes = false
	bookcase(Vector3(-4.7, bed_y, WALL_Z + 0.55), 3.0, 3.4, 3)
	# A globe on the floor, a kite against the wall, a rocking horse.
	_globe(Vector3(-3.1, bed_y, -6.4), 1.2)
	_kite(Vector3(2.0, bed_y + 0.75, WALL_Z + 0.35))
	dinosaur(Vector3(-5.2, bed_y, -5.0), 0.5, 1.2, "D99A6C")
	rocket(Vector3(-6.2, bed_y, -3.2), 1.5)
	drum(Vector3(-1.7, bed_y, -7.5), 1.2)


func _globe(p: Vector3, s: float) -> void:
	cyl(0.2 * s, 0.05 * s, p + Vector3(0, 0.025 * s, 0), "B98650", 18, 0.16 * s)
	cyl(0.025 * s, 0.14 * s, p + Vector3(0, 0.1 * s, 0), "E3B23C", 10)
	var c := p + Vector3(0, 0.52 * s, 0)
	var tilt := Basis(Vector3.BACK, -0.4)
	ring(c, 0.4 * s, 0.014 * s, "E3B23C", tilt * Basis(Vector3.RIGHT, PI / 2.0))
	sph(Vector3.ONE * 0.7 * s, c, "6AA9CF", 24, tilt)
	# Lands: patches laid on the ball.
	start()
	for q in [[0.5, 0.35, 0.5], [0.75, -0.25, 0.4], [1.9, 0.45, 0.62], [2.0, -0.35, 0.36], [1.35, 0.1, 0.22], [2.7, 0.2, 0.3]]:
		var n := tilt * Vector3(cos(q[0]) * cos(q[1]), sin(q[1]), sin(q[0]) * cos(q[1]))
		var u := n.cross(Vector3.UP).normalized()
		var v := u.cross(n)
		var k := 10
		for i in k:
			var r0: float = q[2] * (0.75 + 0.3 * sin(i * 2.3 + q[0] * 5.0)) * 0.6
			var r1: float = q[2] * (0.75 + 0.3 * sin(((i + 1) % k) * 2.3 + q[0] * 5.0)) * 0.6
			var a := (n + (u * cos(TAU * i / k) + v * sin(TAU * i / k)) * r0).normalized()
			var b := (n + (u * cos(TAU * (i + 1) / k) + v * sin(TAU * (i + 1) / k)) * r1).normalized()
			# Two rings each, so that it follows the ball.
			var am := (n + a).normalized()
			var bm := (n + b).normalized()
			var R := 0.357 * s
			tri3(c + n * R, c + am * R, c + bm * R, n, Color("8CC474"))
			_quad4(c + am * R, c + a * R, c + b * R, c + bm * R, n, Color("8CC474"))
	done()


func _kite(p: Vector3) -> void:
	start()
	var lean := Transform3D(Basis(Vector3.BACK, 0.25) * Basis(Vector3.RIGHT, -0.16), p)
	var pts := [Vector3(0, 0.95, 0), Vector3(0.5, 0.35, 0), Vector3(0, -0.6, 0), Vector3(-0.5, 0.35, 0)]
	var mid := lean * Vector3(0, 0.35, 0.02)
	for k in 4:
		tri3(mid, lean * pts[k], lean * pts[(k + 1) % 4], lean.basis * Vector3.BACK, Color(["E98B7A", "F1C75B", "7FB7C9", "A7C98F"][k]))
	solid()
	for k in 5:
		sph(Vector3(0.13, 0.07, 0.05), p + Vector3(0.22 + k * 0.13, -0.66 - 0.02 * k, 0.12 + 0.07 * k), ["E98B7A", "F1C75B", "7FB7C9"][k % 3], 8, Basis(Vector3.BACK, k * 0.9))


func _front() -> void:
	# Paper planes that didn't make it over, pencils, a folded map of the field.
	for q in [[-2.25, 1.2, 0.5, "FDFBF3"], [-3.1, 1.75, -0.4, "F6E3A8"], [2.15, 1.15, 2.5, "CFE6F0"], [2.9, 1.9, 0.2, "FDFBF3"]]:
		paper_plane(Vector3(q[0], bed_y, q[1]), q[2], q[3], 1.15)
	for q in [[-1.85, 1.9, 0.3, "3B82CC"], [-2.0, 2.15, 0.7, "E0483A"], [-3.6, 1.25, 1.4, "55B266"]]:
		crayon(Vector3(q[0], bed_y, q[1]), q[2], q[3], 1.2)
	rubber_duck(Vector3(3.6, bed_y, 1.15), 2.4, 0.9)
	for q in [[1.75, 1.75, "3B82CC"], [1.9, 1.6, "F5B82E"], [-1.65, 1.35, "8E62C4"]]:
		sph(Vector3.ONE * 0.09, Vector3(q[0], bed_y + 0.045, q[1]), q[2], 12)
