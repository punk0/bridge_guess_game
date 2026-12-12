extends Node3D
## Builds one Workbench bridge model in 3D from joint and piece data.
## For now the model is static (style test). Later the pieces will be
## repositioned every frame from the 2D simulation state.

const U := 0.01            # one simulation unit, in 3D units
const HALF_W := 0.2        # distance from the centre line to each truss
const BENCH_Y := -0.5      # height of the cutting mat
const DECK_T := 0.03       # deck plank thickness
const STICK := 0.055       # stick cross-section
const OUTLINE := 0.007     # outline thickness (toon style only)

var colors := {
	mat = Color("2A7566"), grid = Color("4A8B7E"), block = Color("55697A"),
	stick = Color("EBC782"), deck = Color("D7AE69"), pin = Color("6B4A22"),
	string = Color("C8321F"), cart = Color("F2B92E"), weight = Color("2F3840"),
	wheel = Color("1B2226"), outline = Color("14262B"),
	grass = Color("7CBF45"), sand = Color("EAD9A8"), water = Color("3FCDB0"),
	rock = Color("A3A8AE"), leaf = Color("58A83C"), leaf2 = Color("6DBE48"),
	pine = Color("2E7A63"), trunk = Color("7A5230"), flower = Color("E58BC0"),
}

var _style: Dictionary = {}
var _mats: Dictionary = {}


## Joint and piece data. Joints are in simulation units, x along the span
## (0 to 300), y up from the deck. Piece types: d = deck, w = stick, s = string.
static func design(key: String) -> Dictionary:
	var n: Array[Vector2] = []
	var b: Array = []
	for i in 7:
		n.append(Vector2(i * 50, 0))
	for i in 6:
		b.append([i, i + 1, "d"])
	match key:
		"truss":
			for i in 6:
				n.append(Vector2(25 + i * 50, 44))
				b.append([i, 7 + i, "w"])
				b.append([7 + i, i + 1, "w"])
				if i > 0:
					b.append([6 + i, 7 + i, "w"])
		"string":
			n.append(Vector2(0, 70))
			n.append(Vector2(300, 70))
			b.append([0, 7, "w"])
			b.append([6, 8, "w"])
			for j in [1, 2, 3]:
				b.append([7, j, "s"])
			for j in [5, 4, 3]:
				b.append([8, j, "s"])
	return {n = n, b = b}


func build(design_key: String, style: Dictionary) -> void:
	_style = style
	_mats.clear()
	for c in get_children():
		c.queue_free()
	var scene: String = _style.get("scene", "bench")
	if scene == "meadow":
		_build_meadow()
	elif scene == "faceted":
		_build_faceted()
	else:
		_build_bench()
		_build_blocks()
	_build_bridge(design(design_key))
	_build_cart(Vector3(-1.8, DECK_T / 2.0, 0.0), 0.08)


func _build_bench() -> void:
	_box(Vector3(8.0, 0.04, 3.0), Transform3D(Basis(), Vector3(0, BENCH_Y - 0.02, 0)), "mat", false)
	var y := BENCH_Y + 0.001
	var x := -3.5
	while x <= 3.5:
		_box(Vector3(0.01, 0.002, 3.0), Transform3D(Basis(), Vector3(x, y, 0)), "grid", false, false)
		x += 0.5
	var z := -1.2
	while z <= 1.3:
		_box(Vector3(8.0, 0.002, 0.01), Transform3D(Basis(), Vector3(0, y, z)), "grid", false, false)
		z += 0.3


func _build_blocks() -> void:
	var top := DECK_T / 2.0
	var h := top - BENCH_Y
	for side in [-1.0, 1.0]:
		var c := Vector3(side * 1.8, BENCH_Y + h / 2.0, 0.0)
		_box(Vector3(0.6, h, 0.62), Transform3D(Basis(), c), "block")


func _build_bridge(d: Dictionary) -> void:
	var n: Array = d.n
	var is_deck_joint := {}
	for piece in d.b:
		var a := _p(n[piece[0]], 0.0)
		var b := _p(n[piece[1]], 0.0)
		var length := a.distance_to(b)
		var angle := atan2(b.y - a.y, b.x - a.x)
		var mid := (a + b) / 2.0
		var rot := Basis(Vector3.BACK, angle)
		match piece[2]:
			"d":
				is_deck_joint[piece[0]] = true
				is_deck_joint[piece[1]] = true
				_box(Vector3(length - 0.012, DECK_T, 2.0 * (HALF_W - 0.03)), Transform3D(rot, mid), "deck")
				for z in [-HALF_W, HALF_W]:
					_box(Vector3(length, 0.04, 0.04), Transform3D(rot, mid + Vector3(0, 0, z)), "deck")
			"w":
				for z in [-HALF_W, HALF_W]:
					_box(Vector3(length, STICK, STICK), Transform3D(rot, mid + Vector3(0, 0, z)), "stick")
			"s":
				var srot := Basis(Vector3.BACK, angle - PI / 2.0)
				for z in [-HALF_W, HALF_W]:
					_cyl(0.011, length, Transform3D(srot, mid + Vector3(0, 0, z)), "string", 6)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	for i in n.size():
		var p := _p(n[i], 0.0)
		for z in [-HALF_W, HALF_W]:
			_cyl(0.021, 0.085, Transform3D(across, p + Vector3(0, 0, z)), "pin", 8)
		if not is_deck_joint.has(i):
			_box(Vector3(0.035, 0.035, 2.0 * HALF_W), Transform3D(Basis(), p), "stick")


## A test cart with its weight block. `pos` is the point on the road surface
## under the middle of the cart. `weight_size` is the edge of the weight cube.
func _build_cart(pos: Vector3, weight_size: float) -> void:
	var r := 0.045
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	for dx in [-0.08, 0.08]:
		for dz in [-0.12, 0.12]:
			_cyl(r, 0.035, Transform3D(across, pos + Vector3(dx, r, dz)), "wheel", 10)
	var body_y: float = r + 0.03
	_box(Vector3(0.26, 0.07, 0.2), Transform3D(Basis(), pos + Vector3(0, body_y, 0)), "cart")
	var wy: float = body_y + 0.035 + weight_size / 2.0
	_box(Vector3.ONE * weight_size, Transform3D(Basis(), pos + Vector3(0, wy, 0)), "weight")


func _p(joint: Vector2, z: float) -> Vector3:
	return Vector3((joint.x - 150.0) * U, joint.y * U, z)


func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = colors[key]
	m.roughness = 1.0
	m.metallic_specular = 0.0
	if _style.get("toon", false):
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if key == "outline":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_FRONT
	_mats[key] = m
	return m


func _box(size: Vector3, xf: Transform3D, key: String, outlined := true, shadow := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, xf, key, shadow)
	if outlined and _style.get("outline", false):
		var hull := BoxMesh.new()
		hull.size = size + Vector3.ONE * 2.0 * OUTLINE
		_add(hull, xf, "outline", false)


func _cyl(radius: float, height: float, xf: Transform3D, key: String, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	_add(mesh, xf, key, true)
	if _style.get("outline", false):
		var hull := CylinderMesh.new()
		hull.top_radius = radius + OUTLINE
		hull.bottom_radius = radius + OUTLINE
		hull.height = height + 2.0 * OUTLINE
		hull.radial_segments = sides
		hull.rings = 0
		_add(hull, xf, "outline", false)


func _add(mesh: Mesh, xf: Transform3D, key: String, shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(key)
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Outdoor storybook setting: grassy banks, a stream, boulders and trees.
func _build_meadow() -> void:
	var top := DECK_T / 2.0
	var flat := Basis()
	for side in [-1.0, 1.0]:
		_box(Vector3(4.0, 1.2, 10.0), Transform3D(flat, Vector3(side * 3.5, top - 0.6, -2.5)), "grass", false)
		_box(Vector3(2.6, 0.006, 0.5), Transform3D(flat, Vector3(side * 2.8, top + 0.003, 0)), "sand", false, false)
	_box(Vector3(3.2, 0.1, 10.0), Transform3D(flat, Vector3(0, -0.47, -2.5)), "water", false, false)
	# Boulders lining both sides of the stream.
	var i := 0
	var z := -6.0
	while z <= 1.6:
		for side in [-1.0, 1.0]:
			var k := float((i * 7 + int(side) * 3) % 5) / 5.0
			var size := Vector3(0.42 + 0.25 * k, 0.5 + 0.3 * (1.0 - k), 0.5 + 0.15 * k)
			if absf(z) < 0.4:
				size.y = 0.42
			_ball(size, Vector3(side * (1.52 - 0.05 * k), -0.28 + 0.08 * k, z), "rock")
			i += 1
		z += 0.42
	for r in [[-1.95, -0.62, 0.34], [2.25, -0.7, 0.4], [-2.2, -2.3, 0.6], [1.75, -2.6, 0.5], [2.1, 0.72, 0.22]]:
		_ball(Vector3(r[2], r[2] * 0.8, r[2] * 0.9), Vector3(r[0], top + r[2] * 0.25, r[1]), "rock")
	for t in [[-2.05, -1.15, 1.2], [-1.75, -1.9, 1.0], [1.95, -1.25, 1.3], [2.3, -2.1, 1.1], [-2.3, -3.2, 1.3], [1.8, -3.6, 1.2]]:
		_tree(Vector3(t[0], top, t[1]), t[2])
	for t in [[1.72, -0.72, 0.8], [-1.65, -2.7, 1.1], [2.2, -3.0, 1.2], [-2.25, -0.55, 0.7], [-1.7, -4.2, 1.2], [2.0, -4.6, 1.3]]:
		_pine(Vector3(t[0], top, t[1]), t[2])
	for b in [[-2.15, 0.7, 0.2], [-1.72, 0.55, 0.14], [1.7, 0.62, 0.18], [1.85, -0.45, 0.15], [-1.8, -0.42, 0.13]]:
		_ball(Vector3.ONE * b[2], Vector3(b[0], top + b[2] * 0.3, b[1]), "leaf2")
		_ball(Vector3.ONE * b[2] * 0.3, Vector3(b[0] + b[2] * 0.2, top + b[2] * 0.75, b[1] + b[2] * 0.2), "flower")


func _tree(base: Vector3, s: float) -> void:
	_cyl(0.05 * s, 0.4 * s, Transform3D(Basis(), base + Vector3(0, 0.2 * s, 0)), "trunk", 6)
	_ball(Vector3.ONE * 0.5 * s, base + Vector3(0, 0.55 * s, 0), "leaf")
	_ball(Vector3.ONE * 0.36 * s, base + Vector3(0.18 * s, 0.45 * s, 0.1 * s), "leaf2")
	_ball(Vector3.ONE * 0.34 * s, base + Vector3(-0.17 * s, 0.5 * s, 0.08 * s), "leaf")
	_ball(Vector3.ONE * 0.3 * s, base + Vector3(0.04 * s, 0.76 * s, 0), "leaf2")


func _pine(base: Vector3, s: float) -> void:
	_cyl(0.04 * s, 0.2 * s, Transform3D(Basis(), base + Vector3(0, 0.1 * s, 0)), "trunk", 6)
	for j in 3:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = (0.26 - 0.06 * j) * s
		mesh.height = 0.36 * s
		mesh.radial_segments = 8
		mesh.rings = 0
		_add(mesh, Transform3D(Basis(), base + Vector3(0, (0.32 + 0.2 * j) * s, 0)), "pine", true)


func _ball(size: Vector3, pos: Vector3, key: String) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	_add(mesh, Transform3D(Basis.from_scale(size), pos), key, true)


# ---- Faceted low-poly setting -------------------------------------------
# Everything here goes into one mesh with flat-shaded triangles and a small
# colour change per face, which is what gives the cut-paper look.

var _st: SurfaceTool
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()

var faceted_colors := {
	ground = Color("C6D267"), ground2 = Color("AFC457"), path = Color("EBE2AE"),
	cliff = Color("D8C68C"), water = Color("4DC4C6"), shard = Color("F3E9BE"),
	boulder = Color("7C3D60"), pine = Color("5C9150"), pine2 = Color("47785A"),
	trunk = Color("8A4B3A"), hill = Color("9DBB5E"),
}


func _build_faceted() -> void:
	_rng.seed = 7
	_noise.seed = 3
	_noise.frequency = 0.35
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fc := faceted_colors
	var top := DECK_T / 2.0

	# Banks: a jittered grid on each side of the stream, plus a cliff face.
	var cell := 0.42
	var nx := 11
	var nz := 26
	for side in [-1.0, 1.0]:
		var grid := []
		for ix in nx:
			var row := []
			for iz in nz:
				var x := 1.5 + ix * cell
				var z := -8.5 + iz * cell
				if ix > 0:
					x += _rng.randf_range(-0.13, 0.13)
					z += _rng.randf_range(-0.13, 0.13)
				row.append(Vector3(side * x, _ground_h(x, z), z))
			grid.append(row)
		for ix in nx - 1:
			for iz in nz - 1:
				var a: Vector3 = grid[ix][iz]
				var b: Vector3 = grid[ix + 1][iz]
				var c: Vector3 = grid[ix + 1][iz + 1]
				var d: Vector3 = grid[ix][iz + 1]
				var mid := (a + c) / 2.0
				var col: Color = fc.path if absf(mid.z) < 0.27 else (fc.ground if (ix + iz) % 3 else fc.ground2)
				_tri(a, b, c, col, Vector3.UP)
				_tri(a, c, d, col, Vector3.UP)
		for iz in nz - 1:
			var a: Vector3 = grid[0][iz]
			var d: Vector3 = grid[0][iz + 1]
			var foot_a := Vector3(side * (1.44 + _rng.randf_range(-0.05, 0.05)), -0.75, a.z)
			var foot_d := Vector3(side * (1.44 + _rng.randf_range(-0.05, 0.05)), -0.75, d.z)
			var out := Vector3(-side, 0.3, 0)
			_tri(a, d, foot_d, fc.cliff, out)
			_tri(a, foot_d, foot_a, fc.cliff, out)

	# Water: a slightly uneven faceted sheet.
	var wgrid := []
	for ix in 7:
		var row := []
		for iz in 23:
			row.append(Vector3(-1.5 + ix * 0.5, -0.45 + _rng.randf_range(-0.025, 0.025), -8.5 + iz * 0.48))
		wgrid.append(row)
	for ix in 6:
		for iz in 22:
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz], wgrid[ix + 1][iz + 1], fc.water, Vector3.UP, 0.09)
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz + 1], wgrid[ix][iz + 1], fc.water, Vector3.UP, 0.09)

	# Scattered props, kept clear of the path.
	var placed := 0
	while placed < 46:
		var x := _rng.randf_range(1.75, 5.2)
		var z := _rng.randf_range(-7.0, 1.4)
		if absf(z) < 0.6:
			continue
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var base := Vector3(side * x, _ground_h(x, z) - 0.03, z)
		var kind := _rng.randf()
		var s := _rng.randf_range(0.7, 1.3)
		if z > 0.3:
			s *= 0.45
			kind = 0.5
		if kind < 0.3:
			_faceted_pine(base, s)
		elif kind < 0.7:
			var r := 0.22 * s
			_lathe(base, [Vector2(0, 0), Vector2(r, 0.02), Vector2(r * 0.85, r * 0.7), Vector2(0, r * 1.05)], 5, fc.boulder, r * 0.22)
		else:
			var r := 0.2 * s
			var h := _rng.randf_range(0.6, 1.1) * s
			_lathe(base, [Vector2(r, 0), Vector2(r * 0.6, h * 0.55), Vector2(0, h)], 4, fc.shard, r * 0.3)
		placed += 1

	# Far hills.
	for m in [[-3.6, -7.6, 2.4, 2.2], [0.2, -9.0, 3.2, 2.6], [3.8, -7.9, 2.6, 2.0], [-6.0, -6.0, 2.0, 1.6], [6.2, -5.8, 2.2, 1.7]]:
		var r: float = m[2]
		var h: float = m[3]
		_lathe(Vector3(m[0], -0.2, m[1]), [Vector2(r, 0), Vector2(r * 0.62, h * 0.5), Vector2(r * 0.25, h * 0.88), Vector2(0, h)], 7, fc.hill, r * 0.16)

	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	add_child(mi)
	_st = null


## Ground height on a bank. `x` is the distance from the centre line.
## Flat along the path and at the stream edge, rolling everywhere else.
func _ground_h(x: float, z: float) -> float:
	var away := smoothstep(0.45, 1.7, absf(z)) * clampf((x - 1.5) / 0.7, 0.12, 1.0)
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0)
	return DECK_T / 2.0 + maxf(0.0, n + 0.2) * 0.75 * away


func _faceted_pine(base: Vector3, s: float) -> void:
	var fc := faceted_colors
	_lathe(base, [Vector2(0.05 * s, 0), Vector2(0.04 * s, 0.3 * s)], 5, fc.trunk, 0.0)
	for j in 4:
		var y := (0.2 + 0.17 * j) * s
		var r := (0.3 - 0.06 * j) * s
		var h := 0.27 * s
		var col: Color = fc.pine if j % 2 == 0 else fc.pine2
		_lathe(base, [Vector2(0, y), Vector2(r, y), Vector2(r * 0.4, y + h), Vector2(0, y + h)], 6, col, r * 0.1)


## A shape made by spinning a profile around a vertical axis, with jitter.
## `profile` is a list of Vector2(radius, height) from bottom to top.
func _lathe(origin: Vector3, profile: Array, sides: int, col: Color, jitter: float) -> void:
	var rings := []
	var phase := _rng.randf() * TAU
	for p in profile:
		var ring := []
		for i in sides:
			var a := phase + TAU * i / sides
			var v := Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
			if p.x > 0.0 and jitter > 0.0:
				v += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * jitter
			ring.append(origin + v)
		rings.append(ring)
	var centre: Vector3 = origin + Vector3(0, (profile[0].y + profile[-1].y) / 2.0, 0)
	for r in rings.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][j]
			var c: Vector3 = rings[r + 1][j]
			var d: Vector3 = rings[r + 1][i]
			_tri(a, b, c, col, (a + b + c) / 3.0 - centre)
			_tri(a, c, d, col, (a + c + d) / 3.0 - centre)


## One flat triangle. `out` says roughly which way its visible side faces.
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, vary := 0.06) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-7:
		return
	n = n.normalized()
	if n.dot(out) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var k := 1.0 + _rng.randf_range(-vary, vary)
	var shade := Color(col.r * k, col.g * k, col.b * k)
	for v in [a, c, b]:
		_st.set_normal(n)
		_st.set_color(shade)
		_st.add_vertex(v)
