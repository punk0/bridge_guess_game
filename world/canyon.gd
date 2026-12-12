## A desert river canyon, faceted: layered red-rock cliffs, a green river,
## a low desert bench by the road with a diner and gas station, and a high
## plateau behind with mesas, an arch and hoodoos. Real-world materials.
## Reuses the green hills builders (ground grid, signs, buildings, helpers).
extends "res://world/hills_faceted.gd"

const FLOOR_Y := -0.62
const SOIL := Color("D29C63")
const SOIL_2 := Color("C98F58")
const SAND := Color("E2C38E")
const STRATA := [Color("C4623A"), Color("D57D47"), Color("E4A469"), Color("B5532F"),
	Color("E8B884"), Color("C96E42"), Color("A9492C"), Color("DB9356")]
const RIVER := Color("4FA79E")

var mesas := [[-5.6, -10.5, 1.7, 1.1], [5.0, -12.0, 2.3, 1.5], [-3.6, -16.0, 2.2, 1.8],
	[4.4, -18.0, 2.6, 2.2], [8.0, -8.0, 1.3, 0.9], [-8.5, -7.0, 1.4, 1.0], [2.9, -8.2, 0.45, 1.0],
	[-2.7, -8.6, 0.4, 0.8]]


func _init(model) -> void:
	super(model)
	near_step = 0.075
	z_step = 0.2
	jitter = 0.07
	fence_rails = false
	signpost_labels = ["Mesa Diner", "River Camp"]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 31
	noise.seed = 17
	noise.frequency = 0.25
	_terrain()
	m._water(Vector3(4.8, 0.02, 27.4), Vector3(0, WATER_Y - 0.01, -8.4), RIVER)
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_diner()
	_water_tower(Vector3(-3.4, 0, -3.95))
	_windmill(Vector3(2.0, 0, -2.6))
	_overlook()
	_arch(Vector3(-2.95, 0, -6.1))
	_hoodoos()
	_river_life()
	_near_bridge_canyon()
	_scatter_desert()
	_clouds()
	_birds()


# ---------------------------------------------------------------- ground

func edge(xs: float, z: float) -> float:
	var phase := 0.4 if xs > 0.0 else 2.9
	return 1.5 + 0.32 * sin(z * 0.5 + phase) * smoothstep(1.0, 3.5, absf(z))


## Height of the land outside the canyon: a low desert bench by the road,
## a cliff band (the scarp) behind it, the high plateau, and mesas on top.
func _ground(xs: float, z: float) -> float:
	var x := absf(xs)
	var n1 := noise.get_noise_2d(xs * 0.5, z * 0.5)
	var n2 := noise.get_noise_2d(xs * 1.7 + 50.0, z * 1.7)
	var e := edge(xs, z)
	var away := smoothstep(0.5, 1.6, absf(z)) * smoothstep(e + 0.05, e + 0.8, x)
	var y := TOP - 0.004 + away * (0.04 + 0.05 * n1 + 0.025 * n2)
	# The scarp: a cliff running across the valley behind the bridge.
	var sz := z + 0.45 * noise.get_noise_2d(xs * 0.35 + 20.0, 3.0)
	y += 0.32 * smoothstep(-2.9, -3.15, sz) + 0.26 * smoothstep(-3.45, -3.7, sz)
	# A second step further out on each side.
	y += 0.35 * smoothstep(-5.0, -5.3, sz) * smoothstep(e + 2.6, e + 2.85, x + 0.5 * n1)
	for ms in mesas:
		var d := Vector2(xs - ms[0], (z - ms[1]) * 0.85).length()
		var r: float = ms[2] * (1.0 + 0.1 * noise.get_noise_2d(xs * 1.3 + ms[0] * 9.0, z * 1.3))
		var top: float = ms[3]
		y += top * 0.55 * smoothstep(r + 0.05, r - 0.1, d) + top * 0.45 * smoothstep(r - 0.25, r - 0.4, d)
	y += smoothstep(-13.0, -21.0, z) * (0.6 + 0.4 * n1)
	return maxf(y, TOP - 0.004)


## Inside the canyon: a flat floor under the river, then a wall in two
## steep steps with a ledge between them, up to the land at the rim.
func h(xs: float, z: float) -> float:
	var x := across(xs, z)
	if x >= 1.5:
		return _ground(xs, z)
	var rim := _ground(signf(xs) * edge(xs, z), z)
	if x < 1.06:
		return FLOOR_Y
	var t := (x - 1.06) / 0.44
	var prof := 0.45 * smoothstep(0.0, 0.32, t) + 0.55 * smoothstep(0.55, 0.95, t)
	return lerpf(FLOOR_Y, rim, prof)


func water_edge(xs: float, z: float) -> float:
	return signf(xs) * (edge(xs, z) - 0.42)


## Flat ground is desert soil; steep ground shows the rock layers by height.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var wobble := noise.get_noise_2d(mid.x * 2.0 + 30.0, mid.z * 2.0)
	if n.y > 0.8:
		var col := SOIL.lerp(SOIL_2, clampf(0.5 + wobble * 1.5, 0.0, 1.0))
		if across(mid.x, mid.z) < 1.2 and mid.y < WATER_Y + 0.12:
			col = SAND
		return col
	var band := int(floor((mid.y + 0.8 + 0.05 * wobble) / 0.13))
	var c: Color = STRATA[posmod(band, STRATA.size())]
	if n.y > 0.55:
		c = c.lerp(SOIL, 0.45)
	return c


# ---------------------------------------------------------------- places

## Keeps scattered plants off the road, the canyon and the buildings.
func _blocked(xs: float, z: float) -> bool:
	if absf(z) < 0.85 or absf(xs) < edge(xs, z) + 0.22:
		return true
	for zone in [[-3.05, -1.9, 0.95], [-3.4, -3.95, 0.4], [2.0, -2.6, 0.3], [2.1, -1.9, 0.55], [-2.95, -6.1, 0.8], [-1.95, -1.55, 0.15]]:
		if Vector2(xs, z).distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	return false


## A roadside diner with a gas canopy and pumps, on the low bench left of
## the bridge.
func _diner() -> void:
	var at := Vector2(-3.05, -2.4)
	var y := h(at.x, at.y)
	var base := Vector3(at.x, y, at.y)
	box(Vector3(1.0, 0.1, 0.62), base - Vector3(0, 0.03, 0), "B9A58A")
	box(Vector3(0.95, 0.4, 0.56), base + Vector3(0, 0.22, 0), "EADBC0")
	box(Vector3(0.99, 0.08, 0.6), base + Vector3(0, 0.45, 0), "B8502F")
	box(Vector3(0.99, 0.02, 0.6), base + Vector3(0, 0.495, 0), "EADBC0")
	# Front: big windows, a door, an awning and the name.
	var fz := at.y + 0.28
	for wx in [-0.3, 0.27]:
		box(Vector3(0.26, 0.17, 0.014), Vector3(at.x + wx, y + 0.24, fz + 0.006), "FAF7F0", 0.0, false)
		box(Vector3(0.23, 0.14, 0.016), Vector3(at.x + wx, y + 0.24, fz + 0.009), "7FB0C8", 0.0, false)
	box(Vector3(0.13, 0.26, 0.014), Vector3(at.x - 0.02, y + 0.15, fz + 0.007), "FAF7F0", 0.0, false)
	box(Vector3(0.1, 0.23, 0.016), Vector3(at.x - 0.02, y + 0.135, fz + 0.01), "5E8C9A", 0.0, false)
	m._box(Vector3(0.95, 0.018, 0.16), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(at.x, y + 0.36, fz + 0.07)), "D9473A")
	for k in 6:
		m._box(Vector3(0.08, 0.019, 0.16), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(at.x - 0.4 + k * 0.16, y + 0.361, fz + 0.07)), "F4F1E8")
	label("DINER", Vector3(at.x, y + 0.45, fz + 0.022), Vector3.BACK, 64, Color("F4F1E8"))
	# Air-con box and a vent on the roof.
	box(Vector3(0.16, 0.08, 0.12), base + Vector3(0.25, 0.54, -0.1), "B9BDC2")
	cyl(0.025, 0.1, base + Vector3(-0.3, 0.55, -0.12), "8E9398", 8)
	# Gas canopy and two pumps, by the road.
	var cp := g(-3.45, -1.4)
	for px in [-0.32, 0.32]:
		for pz in [-0.14, 0.14]:
			cyl(0.016, 0.42, cp + Vector3(px, 0.21, pz), "F4F1E8", 8)
	box(Vector3(0.82, 0.04, 0.42), cp + Vector3(0, 0.44, 0), "F4F1E8")
	box(Vector3(0.84, 0.05, 0.44), cp + Vector3(0, 0.405, 0), "C8402E")
	box(Vector3(0.7, 0.02, 0.2), cp + Vector3(0, 0.01, 0), "B9B2A4")
	for px in [-0.17, 0.17]:
		var pp := cp + Vector3(px, 0, 0)
		box(Vector3(0.07, 0.17, 0.06), pp + Vector3(0, 0.1, 0), "C8402E")
		box(Vector3(0.072, 0.04, 0.062), pp + Vector3(0, 0.19, 0), "F4F1E8")
		box(Vector3(0.04, 0.035, 0.01), pp + Vector3(0, 0.15, 0.031), "2B3136", 0.0, false)
	# Tall sign by the road.
	var sp := g(-1.95, -1.55)
	cyl(0.02, 0.85, sp + Vector3(0, 0.425, 0), "8E9398", 8)
	box(Vector3(0.36, 0.16, 0.04), sp + Vector3(0, 0.86, 0), "F4F1E8")
	box(Vector3(0.38, 0.03, 0.045), sp + Vector3(0, 0.95, 0), "C8402E")
	label("GAS · EAT", sp + Vector3(0, 0.855, 0.022), Vector3.BACK, 36, Color("C8402E"))


## An old wooden water tower on four legs.
func _water_tower(at: Vector3) -> void:
	var p := g(at.x, at.z)
	var top := 0.62
	for lx in [-0.16, 0.16]:
		for lz in [-0.16, 0.16]:
			beam(p + Vector3(lx * 1.25, 0, lz * 1.25), p + Vector3(lx, top, lz), 0.016, "6E5340", 6)
	for y in [0.2, 0.42]:
		for side in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			var a := Vector3(side[0] * 0.18 + side[1] * 0.18, y, side[1] * 0.18 + side[0] * -0.18)
			var b := Vector3(side[0] * 0.18 - side[1] * 0.18, y + 0.15, side[1] * 0.18 + side[0] * 0.18)
			beam(p + a, p + b, 0.007, "6E5340", 4)
	box(Vector3(0.46, 0.03, 0.46), p + Vector3(0, top, 0), "7A5E48")
	cyl(0.21, 0.32, p + Vector3(0, top + 0.17, 0), "9C6E48", 12)
	for y in [0.06, 0.17, 0.28]:
		cyl(0.214, 0.015, p + Vector3(0, top + y, 0), "4A3A30", 12)
	cyl(0.23, 0.14, p + Vector3(0, top + 0.4, 0), "6B4A36", 12, 0.0)
	# Ladder up one leg.
	for o in [-0.03, 0.03]:
		beam(p + Vector3(0.22 + o, 0, 0.12), p + Vector3(0.2 + o, top, 0.1), 0.005, "6E5340", 4)


## A farm windmill pumping water: a steel lattice tower and a bladed wheel
## that turns, with a tail vane.
func _windmill(at: Vector3) -> void:
	var p := g(at.x, at.z)
	var hgt := 1.05
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c in corners:
		beam(p + Vector3(c.x * 0.13, 0, c.y * 0.13), p + Vector3(c.x * 0.03, hgt, c.y * 0.03), 0.009, "8A9096", 4)
	for k in 4:
		var y := 0.15 + k * 0.22
		var w := lerpf(0.13, 0.03, y / hgt)
		for i in 4:
			var a: Vector2 = corners[i] * w
			var b: Vector2 = corners[(i + 1) % 4] * w
			beam(p + Vector3(a.x, y, a.y), p + Vector3(b.x, y, b.y), 0.005, "8A9096", 4)
	var hub := p + Vector3(0, hgt + 0.02, 0.06)
	box(Vector3(0.05, 0.05, 0.14), p + Vector3(0, hgt + 0.02, -0.02), "8A9096")
	# Tail vane behind.
	beam(p + Vector3(0, hgt + 0.02, -0.05), p + Vector3(0, hgt + 0.06, -0.3), 0.006, "8A9096", 4)
	box(Vector3(0.01, 0.12, 0.16), p + Vector3(0, hgt + 0.08, -0.34), "C9CDD2")
	var rotor := Node3D.new()
	rotor.position = hub
	m.add_child(rotor)
	for k in 14:
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.16, 0.006)
		blade.mesh = bm
		blade.material_override = m._mat("D5D9DD")
		var b := Basis(Vector3.BACK, TAU * k / 14.0) * Basis(Vector3.UP, 0.35)
		blade.transform = Transform3D(b, Basis(Vector3.BACK, TAU * k / 14.0) * Vector3(0, 0.12, 0))
		rotor.add_child(blade)
	var tw := rotor.create_tween().set_loops()
	tw.tween_property(rotor, "rotation:z", -TAU, 5.0).as_relative()
	# Stock tank at its foot.
	cyl(0.13, 0.07, p + Vector3(0.22, 0.035, 0.15), "8A9096", 14)
	cyl(0.12, 0.072, p + Vector3(0.22, 0.04, 0.15), RIVER.to_html(false), 14)


## A scenic overlook right of the bridge: a little gravel pad, a railing
## along the rim, a coin telescope and an information board.
func _overlook() -> void:
	var c := g(2.1, -1.9)
	cyl(0.42, 0.012, c + Vector3(0, 0.002, 0), "C9B48E", 18)
	var prev := Vector3.ZERO
	var z := -1.2
	while z > -2.75:
		var p := g(edge(1.0, z) + 0.12, z)
		cyl(0.008, 0.14, p + Vector3(0, 0.07, 0), "5C5F63", 6)
		if prev != Vector3.ZERO:
			beam(prev + Vector3(0, 0.13, 0), p + Vector3(0, 0.13, 0), 0.005, "5C5F63", 4)
			beam(prev + Vector3(0, 0.07, 0), p + Vector3(0, 0.07, 0), 0.004, "5C5F63", 4)
		prev = p
		z -= 0.22
	var tp := g(edge(1.0, -1.75) + 0.26, -1.75)
	cyl(0.012, 0.16, tp + Vector3(0, 0.08, 0), "3E6E8E", 8)
	m._cyl(0.022, 0.09, Transform3D(Basis(Vector3.BACK, -PI / 2.0 + 0.25), tp + Vector3(-0.02, 0.18, 0)), "3E6E8E", 10)
	var bp := g(2.35, -2.25)
	for o in [-0.1, 0.1]:
		box(Vector3(0.02, 0.24, 0.02), bp + Vector3(o, 0.12, 0), "6E5340")
	m._box(Vector3(0.28, 0.16, 0.02), Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, -0.35), bp + Vector3(0, 0.26, 0)), "6B4A36")
	m._box(Vector3(0.24, 0.12, 0.022), Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, -0.35), bp + Vector3(0, 0.26, 0.002)), "E9DFC9")
	# Brown visitor sign facing the road.
	var vs := g(1.9, -0.62)
	_sign_post(vs, 0.42)
	box(Vector3(0.3, 0.13, 0.014), vs + Vector3(0, 0.4, 0.02), "6B4A36")
	label("VIEWPOINT", vs + Vector3(0, 0.4, 0.029), Vector3.BACK, 30, Color("F4F1E8"))


## A natural sandstone arch on the plateau behind: one swept rock ring,
## thick at the feet and thin at the top, in two bands of colour.
func _arch(at: Vector3) -> void:
	var base := g(at.x, at.z) - Vector3(0, 0.05, 0)
	var span := 0.9
	var rise := 0.78
	var n := 14
	var sides := 6
	var rings := []
	for k in n + 1:
		var t := float(k) / n
		var a := PI * t
		var c := base + Vector3(-cos(a) * span / 2.0, sin(a) * rise, 0)
		var tangent := Vector3(sin(a) * span / 2.0, cos(a) * rise, 0).normalized()
		var side := Vector3.BACK
		var out := tangent.cross(side).normalized()
		var r := 0.09 + 0.08 * pow(absf(cos(a)), 2.0)
		var ring := []
		for j in sides:
			var ang := TAU * j / sides
			var wob := 1.0 + 0.12 * noise.get_noise_2d(k * 3.1, j * 2.7)
			ring.append(c + (out * cos(ang) * r + side * sin(ang) * r * 1.5) * wob)
		rings.append([c, ring])
	var sts := [SurfaceTool.new(), SurfaceTool.new()]
	for st in sts:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		var st: SurfaceTool = sts[(k / 2) % 2]
		var c: Vector3 = (rings[k][0] + rings[k + 1][0]) / 2.0
		for j in sides:
			var a0: Vector3 = rings[k][1][j]
			var a1: Vector3 = rings[k][1][(j + 1) % sides]
			var b0: Vector3 = rings[k + 1][1][j]
			var b1: Vector3 = rings[k + 1][1][(j + 1) % sides]
			for tri in [[a0, b0, b1], [a0, b1, a1]]:
				var nrm: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				if nrm.dot((tri[0] + tri[1] + tri[2]) / 3.0 - c) < 0.0:
					nrm = -nrm
				_ptri(st, tri[0], tri[1], tri[2], nrm)
	m._add(sts[0].commit(), Transform3D.IDENTITY, "D57D47", true)
	m._add(sts[1].commit(), Transform3D.IDENTITY, "C66A40", true)
	for sx in [-1.0, 1.0]:
		boulder(base + Vector3(sx * span / 2.0, 0.06, 0), 0.42, "C4623A")


## Hoodoos: knobbly rock spires, soft layers worn thin between harder
## ones, each with a dark cap stone.
func _hoodoos() -> void:
	var bands := ["D57D47", "E4A469", "C96E42", "DB9356"]
	for cl in [[2.0, -4.8, 4], [-2.2, -4.25, 3], [-4.2, -5.0, 4]]:
		for k in cl[2]:
			var p := g(cl[0] + rng.randf_range(-0.3, 0.3), cl[1] + rng.randf_range(-0.25, 0.25)) - Vector3(0, 0.02, 0)
			var r := rng.randf_range(0.06, 0.09)
			var segs := rng.randi_range(3, 4)
			var y := 0.0
			for j in segs:
				var seg_h := rng.randf_range(0.1, 0.16)
				var w := r * (1.0 - 0.12 * j)
				cyl(w * 0.7, seg_h, p + Vector3(0, y + seg_h / 2.0, 0), bands[(j + k) % bands.size()], 6, w * 0.7)
				sph(Vector3(w * 2.4, seg_h * 0.9, w * 2.3), p + Vector3(0, y + seg_h * 0.55, 0), bands[(j + k + 1) % bands.size()], 6)
				y += seg_h
			sph(Vector3(r * 2.6, r * 0.9, r * 2.3), p + Vector3(0, y + 0.02, 0), "8A4A30", 6)


# ---------------------------------------------------------------- river

func _river_life() -> void:
	_raft(Vector3(-0.25, WATER_Y, 1.8), 0.3)
	_raft(Vector3(0.35, WATER_Y, -4.6), -0.2)
	# Rocks with white water around them.
	for r in [[0.55, -2.6, 0.2], [-0.5, -6.0, 0.28], [0.2, -8.5, 0.3], [0.7, 2.8, 0.16], [-0.75, -1.4, 0.13]]:
		boulder(Vector3(r[0], WATER_Y - 0.02, r[1]), r[2] * 1.6, "9C6B50")
		# White water trailing downstream of the rock.
		for k in 4:
			var fp := Vector3(r[0] + rng.randf_range(-0.6, 0.6) * r[2], WATER_Y + 0.008, r[1] + r[2] * (0.7 + 0.45 * k))
			sph(Vector3(r[2] * (0.9 - 0.15 * k), 0.012, r[2] * 0.3), fp, "D8EFEA", 6)
	# Willows and reeds where the river meets a ledge.
	for side in [-1.0, 1.0]:
		var z := -7.0
		while z < 4.5:
			if absf(z) > 0.9 and rng.randf() < 0.4:
				var p := Vector3(water_edge(side, z) + side * 0.02, WATER_Y - 0.02, z)
				sph(Vector3(0.18, 0.16, 0.16), p + Vector3(0, 0.05, 0), "7E9C52", 7)
				sph(Vector3(0.12, 0.13, 0.12), p + Vector3(side * 0.05, 0.1, 0.06), "6F8E48", 6)
			z += rng.randf_range(0.6, 1.2)


func _raft(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	sph(Vector3(0.44, 0.09, 0.2), p + Vector3(0, 0.02, 0), "F2B630", 10, r)
	m._box(Vector3(0.32, 0.02, 0.12), Transform3D(r, p + Vector3(0, 0.05, 0)), "3E4A52")
	var vests := ["E8572E", "2F6FB7", "E8572E", "3E9E5A"]
	for k in 4:
		var q := p + r * Vector3(-0.13 + k * 0.085, 0.05, 0.035 * (1 if k % 2 == 0 else -1))
		cyl(0.022, 0.07, q + Vector3(0, 0.035, 0), vests[k], 8)
		sph(Vector3.ONE * 0.035, q + Vector3(0, 0.09, 0), "F2F2F0", 8)
		var paddle_side := 1.0 if k % 2 == 0 else -1.0
		beam(q + Vector3(0, 0.06, 0), q + r * Vector3(0.03, -0.04, paddle_side * 0.12), 0.004, "6B4A36", 4)


# ---------------------------------------------------------------- plants

func saguaro(p: Vector3, s: float) -> void:
	var hgt := rng.randf_range(0.45, 0.65) * s
	var r := 0.042 * s
	var col := "5E8A4A"
	cyl(r, hgt, p + Vector3(0, hgt / 2.0, 0), col, 8, r * 0.92)
	sph(Vector3(r * 2.0, r * 1.6, r * 2.0), p + Vector3(0, hgt, 0), col, 8)
	var arms := rng.randi_range(1, 3)
	var yaw0 := rng.randf() * TAU
	for k in arms:
		var dir := Basis(Vector3.UP, yaw0 + k * TAU / arms + rng.randf_range(-0.4, 0.4)) * Vector3(1, 0, 0)
		var ay := hgt * rng.randf_range(0.35, 0.6)
		var out := p + Vector3(0, ay, 0) + dir * 0.1 * s
		beam(p + Vector3(0, ay - 0.02 * s, 0), out, r * 0.7, col, 7)
		var up := rng.randf_range(0.12, 0.22) * s
		cyl(r * 0.75, up, out + Vector3(0, up / 2.0, 0), col, 7)
		sph(Vector3(r * 1.5, r * 1.2, r * 1.5), out + Vector3(0, up, 0), col, 7)


func prickly_pear(p: Vector3, s: float) -> void:
	for k in rng.randi_range(4, 6):
		var yaw := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
		var off := Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.04, 0.12), rng.randf_range(-0.06, 0.06)) * s
		sph(Vector3(0.1, 0.13, 0.03) * s, p + off, "6E9A4E", 7, yaw)
	for k in 3:
		sph(Vector3.ONE * 0.025 * s, p + Vector3(rng.randf_range(-0.07, 0.07), 0.17, rng.randf_range(-0.04, 0.04)) * s, "C2405A", 6)


func barrel(p: Vector3, s: float) -> void:
	sph(Vector3(0.1, 0.12, 0.1) * s, p + Vector3(0, 0.05 * s, 0), "5F8E4C", 8)
	sph(Vector3(0.05, 0.02, 0.05) * s, p + Vector3(0, 0.11 * s, 0), "F2C230", 6)


func sage(p: Vector3, s: float) -> void:
	sph(Vector3(0.2, 0.13, 0.18) * s, p + Vector3(0, 0.05 * s, 0), "95A77C", 7)
	sph(Vector3(0.14, 0.1, 0.13) * s, p + Vector3(0.09 * s, 0.04 * s, 0.05 * s), "A6B58C", 6)
	sph(Vector3(0.12, 0.09, 0.12) * s, p + Vector3(-0.08 * s, 0.035 * s, -0.04 * s), "889B70", 6)


func juniper(p: Vector3, s: float) -> void:
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 0.22, rng.randf_range(-0.08, 0.08)) * s
	beam(p, p + lean, 0.028 * s, "7A5E48", 6)
	sph(Vector3(0.3, 0.22, 0.26) * s, p + lean + Vector3(0, 0.06 * s, 0), "4F6B44", 7)
	sph(Vector3(0.2, 0.16, 0.2) * s, p + lean + Vector3(0.1 * s, 0.12 * s, 0.05 * s), "5B7A4C", 6)
	sph(Vector3(0.18, 0.14, 0.18) * s, p + lean + Vector3(-0.1 * s, 0.02 * s, -0.04 * s), "476340", 6)


func dead_tree(p: Vector3, s: float) -> void:
	var top := p + Vector3(0.03, 0.45, 0) * s
	beam(p, top, 0.025 * s, "8C8070", 5)
	for k in 4:
		var a := p + (top - p) * rng.randf_range(0.4, 0.9)
		var dir := Basis(Vector3.UP, rng.randf() * TAU) * Vector3(0.16, 0.12, 0) * s
		beam(a, a + dir, 0.012 * s, "8C8070", 4)


func grass_tuft(p: Vector3, s: float) -> void:
	for k in 5:
		var off := Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.04, 0.04)) * s
		var tip := off + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(0.08, 0.13), rng.randf_range(-0.03, 0.03)) * s
		beam(p + off, p + tip, 0.006 * s, "CDB36E", 4)


func desert_rock(p: Vector3, s: float) -> void:
	boulder(p + Vector3(0, 0.02 * s, 0), 0.24 * s, ["B5532F", "C4623A", "9C4A30"][rng.randi() % 3])
	if rng.randf() < 0.5:
		boulder(p + Vector3(0.13, 0, 0.05) * s, 0.13 * s, "C96E42")


# ---------------------------------------------------------------- placement

## Hand-placed things near the bridge ends, where the strip looks.
func _near_bridge_canyon() -> void:
	saguaro(g(-1.95, -1.25), 1.0)
	barrel(g(-1.8, -0.75), 0.9)
	sage(g(-2.15, -1.6), 1.0)
	desert_rock(g(-1.8, -1.9), 0.9)
	prickly_pear(g(1.82, 0.72), 0.9)
	sage(g(2.15, 1.05), 0.9)
	barrel(g(1.75, -0.72), 0.8)
	saguaro(g(2.6, 1.4), 1.1)
	grass_tuft(g(-1.75, 0.7), 1.0)
	grass_tuft(g(1.9, 1.3), 1.0)
	dead_tree(g(-1.75, -2.35), 1.0)


func _scatter_desert() -> void:
	var placed := 0
	var tries := 0
	while placed < 230 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.6, 9.0)
		var z := rng.randf_range(-15.0, 4.8)
		if _blocked(xs, z):
			continue
		# Skip the steep cliff faces of the scarp and the mesas.
		var p := g(xs, z)
		if absf(h(xs + 0.06, z) - p.y) > 0.04 or absf(h(xs, z + 0.06) - p.y) > 0.04:
			continue
		p -= Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.75, 1.25)
		var k := rng.randf()
		if k < 0.3:
			sage(p, s)
		elif k < 0.45:
			grass_tuft(p, s)
		elif k < 0.57:
			saguaro(p, s)
		elif k < 0.67:
			juniper(p, s)
		elif k < 0.75:
			prickly_pear(p, s)
		elif k < 0.83:
			barrel(p, s)
		elif k < 0.95:
			desert_rock(p, s)
		else:
			dead_tree(p, s)
		placed += 1


## Two vultures on a dead tree and a hawk circling over the canyon.
func _birds() -> void:
	for b in [[-0.6, 1.7, -6.5, 0.3], [0.9, 2.0, -9.0, -0.6], [-0.2, 2.2, -12.0, 1.2]]:
		var p := Vector3(b[0], b[1], b[2])
		var r := Basis(Vector3.UP, b[3])
		sph(Vector3(0.1, 0.035, 0.04), p, "3A2F2A", 6, r)
		for side in [-1.0, 1.0]:
			m._box(Vector3(0.05, 0.006, 0.16), Transform3D(r * Basis(Vector3.RIGHT, side * 0.25), p + r * Vector3(0, 0.01, side * 0.09)), "3A2F2A")
