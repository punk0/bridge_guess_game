extends Node3D
## Builds one Workbench bridge model in 3D from joint and piece data.
## For now the model is static (style test). Later the pieces will be
## repositioned every frame from the 2D simulation state.

const U := 0.01            # one simulation unit, in 3D units
const HALF_W := 0.2        # distance from the centre line to each truss
const BENCH_Y := -0.5      # height of the cutting mat
const DECK_T := 0.03       # deck plank thickness
const STICK := 0.055       # stick cross-section

var colors := {
	mat = Color("2A7566"), grid = Color("4A8B7E"), block = Color("55697A"),
	stick = Color("EBC782"), deck = Color("D7AE69"), pin = Color("6B4A22"),
	string = Color("C8321F"), cart = Color("F2B92E"), weight = Color("2F3840"),
	wheel = Color("1B2226"),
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
	match scene:
		"faceted":
			_build_tile(faceted_colors, "canyon")
		"canyon":
			_build_canyon_world(faceted_colors)
		"canyon_plain":
			_build_canyon_plain()
		"moon":
			_build_moon_world(moon_colors)
			_build_stars()
		"toyroom":
			_build_toyroom()
		"toyroom_faceted":
			_build_toyroom_faceted()
		_:
			_build_bench()
			_build_blocks()
	_build_bridge(design(design_key))
	_build_vehicle(_style.get("vehicle", "cart"), Vector3(-1.8, DECK_T / 2.0, 0.0))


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
	var stick_t: float = _style.get("stick", STICK)
	var palette: Array = _style.get("stick_palette", ["stick"])
	var count := 0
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
				var key: String = palette[count % palette.size()]
				count += 1
				for z in [-HALF_W, HALF_W]:
					_box(Vector3(length, stick_t, stick_t), Transform3D(rot, mid + Vector3(0, 0, z)), key)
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


## Vehicles. `pos` is the point on the road under the middle of the vehicle,
## which faces +x. Each is built from boxes and cylinders, part by part.
var _vpos := Vector3.ZERO


func _build_vehicle(kind: String, pos: Vector3) -> void:
	_vpos = pos
	match kind:
		"pickup":
			_vehicle_pickup()
		"rover":
			_vehicle_rover()
		"toycar":
			_vehicle_toycar()
		_:
			_vehicle_cart()


func _vb(size: Vector3, at: Vector3, key: String, tilt := 0.0) -> void:
	_box(size, Transform3D(Basis(Vector3.BACK, tilt), _vpos + at), key)


## A cylinder part. axis: "y" upright, "z" across the vehicle, "x" along it.
func _vc(radius: float, length: float, at: Vector3, key: String, axis := "z", sides := 10, top := -1.0) -> void:
	var basis := Basis()
	if axis == "z":
		basis = Basis(Vector3.RIGHT, PI / 2.0)
	elif axis == "x":
		basis = Basis(Vector3.BACK, -PI / 2.0)
	_cyl(radius, length, Transform3D(basis, _vpos + at), key, sides, top)


func _wheels(r: float, width: float, xs: Array, dz: float, tyre: String, hub: String) -> void:
	for dx in xs:
		for z in [-dz, dz]:
			_vc(r, width, Vector3(dx, r, z), tyre, "z", 12)
			_vc(r * 0.5, width + 0.008, Vector3(dx, r, z), hub, "z", 8)
		_vc(0.008, dz * 2.0, Vector3(dx, r, 0), "8A949B", "z", 6)


## Lab trolley carrying a stack of brass test weights.
func _vehicle_cart() -> void:
	_wheels(0.04, 0.03, [-0.09, 0.09], 0.115, "1B2226", "C9D1D6")
	_vb(Vector3(0.28, 0.018, 0.19), Vector3(0, 0.068, 0), "2E6FB7")
	for z in [-0.089, 0.089]:
		_vb(Vector3(0.28, 0.03, 0.012), Vector3(0, 0.085, z), "24578F")
	_vb(Vector3(0.012, 0.03, 0.19), Vector3(-0.134, 0.085, 0), "24578F")
	_vb(Vector3(0.04, 0.01, 0.012), Vector3(0.155, 0.068, 0), "8A949B")
	var y := 0.077
	for r in [0.062, 0.056, 0.05]:
		_vc(r, 0.03, Vector3(0, y + 0.015, 0), "C79A3B", "y", 12)
		_vc(r * 0.96, 0.004, Vector3(0, y + 0.032, 0), "8C6A22", "y", 12)
		y += 0.034
	_vc(0.012, 0.04, Vector3(0, y + 0.02, 0), "8A949B", "y", 8)
	_vc(0.02, 0.008, Vector3(0, y + 0.044, 0), "8A949B", "y", 8)


## Small pickup truck with a crate in the back.
func _vehicle_pickup() -> void:
	var red := "D9482B"
	_wheels(0.045, 0.035, [-0.09, 0.09], 0.1, "1B2226", "E8E4D8")
	_vb(Vector3(0.3, 0.03, 0.17), Vector3(0, 0.055, 0), "2B3238")
	_vb(Vector3(0.31, 0.055, 0.2), Vector3(0, 0.097, 0), red)
	_vb(Vector3(0.07, 0.022, 0.19), Vector3(0.118, 0.135, 0), red)
	_vb(Vector3(0.11, 0.075, 0.18), Vector3(0.03, 0.162, 0), red)
	_vb(Vector3(0.125, 0.012, 0.19), Vector3(0.03, 0.205, 0), "F3EAD2")
	_vb(Vector3(0.006, 0.045, 0.15), Vector3(0.086, 0.168, 0), "243B53")
	_vb(Vector3(0.006, 0.04, 0.15), Vector3(-0.026, 0.17, 0), "243B53")
	_vb(Vector3(0.075, 0.042, 0.184), Vector3(0.03, 0.17, 0), "243B53")
	for z in [-0.094, 0.094]:
		_vb(Vector3(0.125, 0.04, 0.012), Vector3(-0.092, 0.144, z), red)
		_vb(Vector3(0.006, 0.02, 0.03), Vector3(0.157, 0.105, z * 0.72), "FFE9A8")
		_vb(Vector3(0.006, 0.018, 0.025), Vector3(-0.157, 0.105, z * 0.72), "8E1F16")
	_vb(Vector3(0.012, 0.04, 0.2), Vector3(-0.149, 0.144, 0), red)
	_vb(Vector3(0.014, 0.02, 0.21), Vector3(0.158, 0.072, 0), "C9D1D6")
	_vb(Vector3(0.014, 0.02, 0.21), Vector3(-0.158, 0.072, 0), "C9D1D6")
	_vb(Vector3(0.075, 0.055, 0.1), Vector3(-0.085, 0.152, 0), "C99A5B")
	_vb(Vector3(0.079, 0.008, 0.104), Vector3(-0.085, 0.152, 0), "9B7238")


## Six-wheeled moon rover with a solar panel, camera mast and dish.
func _vehicle_rover() -> void:
	_wheels(0.04, 0.035, [-0.105, 0.0, 0.105], 0.11, "5A5F6B", "D9DCE2")
	_vb(Vector3(0.27, 0.045, 0.15), Vector3(0, 0.088, 0), "ECEEF2")
	_vb(Vector3(0.11, 0.045, 0.12), Vector3(-0.06, 0.132, 0), "D9A93A")
	_vb(Vector3(0.15, 0.007, 0.21), Vector3(-0.06, 0.172, 0), "27407A", 0.18)
	_vb(Vector3(0.156, 0.004, 0.216), Vector3(-0.06, 0.168, 0), "C9D1D6", 0.18)
	_vc(0.006, 0.13, Vector3(0.1, 0.175, 0.03), "8A949B", "y", 6)
	_vb(Vector3(0.04, 0.028, 0.06), Vector3(0.1, 0.25, 0.03), "ECEEF2")
	for z in [0.015, 0.045]:
		_vb(Vector3(0.006, 0.014, 0.014), Vector3(0.122, 0.25, z), "1B2226")
	_vc(0.005, 0.07, Vector3(0.06, 0.145, -0.045), "8A949B", "y", 6)
	_vc(0.012, 0.03, Vector3(0.06, 0.195, -0.045), "ECEEF2", "y", 10, 0.055)
	_vb(Vector3(0.03, 0.012, 0.012), Vector3(0.15, 0.085, 0), "E4572E")


## Chunky wooden toy car.
func _vehicle_toycar() -> void:
	_wheels(0.055, 0.04, [-0.085, 0.085], 0.105, "F2B92E", "E4572E")
	_vb(Vector3(0.31, 0.065, 0.16), Vector3(0, 0.1, 0), "E4572E")
	_vc(0.072, 0.16, Vector3(-0.02, 0.135, 0), "3E8ED0", "z", 14)
	_vc(0.045, 0.165, Vector3(-0.02, 0.14, 0), "BFE3F5", "z", 12)
	_vb(Vector3(0.09, 0.03, 0.16), Vector3(0.105, 0.14, 0), "E4572E")
	for z in [-0.05, 0.05]:
		_vc(0.016, 0.012, Vector3(0.158, 0.11, z), "FFF6D8", "x", 8)
	_vc(0.03, 0.04, Vector3(-0.02, 0.215, 0), "F6C89F", "y", 10)
	_vc(0.034, 0.02, Vector3(-0.02, 0.24, 0), "58B368", "y", 10)


func _p(joint: Vector2, z: float) -> Vector3:
	return Vector3((joint.x - 150.0) * U, joint.y * U, z)


func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var overrides: Dictionary = _style.get("piece_colors", {})
	if overrides.has(key):
		m.albedo_color = overrides[key]
	elif colors.has(key):
		m.albedo_color = colors[key]
	else:
		m.albedo_color = Color(key)   # the key is itself a hex colour
	m.roughness = 1.0
	m.metallic_specular = 0.0
	_mats[key] = m
	return m


func _box(size: Vector3, xf: Transform3D, key: String, _unused := true, shadow := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, xf, key, shadow)


func _cyl(radius: float, height: float, xf: Transform3D, key: String, sides: int, top := -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	_add(mesh, xf, key, true)


func _add(mesh: Mesh, xf: Transform3D, key: String, shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(key)
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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
	ground = Color("EBA862"), ground2 = Color("E0954F"), path = Color("F7E2B8"),
	cliff = Color("CC7A4C"), earth = Color("A85C3E"), water = Color("45BFB6"),
	deep = Color("2E8F96"), shard = Color("F6E6C4"), boulder = Color("7C3D60"),
	pine = Color("2F8279"), pine2 = Color("266A6C"), trunk = Color("6E3B35"),
	crystal = Color("8CE6CF"),
}

var moon_colors := {
	ground = Color("B3B6C2"), ground2 = Color("A2A5B2"), path = Color("CDD0DA"),
	cliff = Color("8D90A0"), earth = Color("666A7C"), water = Color("3A3D52"),
	deep = Color("2B2D40"), water_vary = 0.05, rock = Color("8A8D9C"),
	rim = Color("C3C6D0"), pit = Color("7E8192"), pole = Color("E8EAF0"), flag = Color("F08A2C"),
}

const TILE_X := 2.15       # half length of the diorama tile
const TILE_BACK := -1.6
const TILE_FRONT := 0.9
const TILE_BOTTOM := -0.95


## A small cut-out landscape tile, like a papercraft diorama: two banks, a
## channel of water between them, and cut sides showing the earth.
func _build_tile(fc: Dictionary, kind: String) -> void:
	_rng.seed = 7
	_noise.seed = 3
	_noise.frequency = 0.35
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [1.5, 1.82, TILE_X]
	var nz := 8
	var dz := (TILE_FRONT - TILE_BACK) / (nz - 1)

	for side in [-1.0, 1.0]:
		# Bank top: a small grid. Only inner points are jittered, so every
		# edge is shared exactly with the wall below it and no gaps appear.
		var grid := []
		for ix in xs.size():
			var row := []
			for iz in nz:
				var x: float = xs[ix]
				var z := TILE_BACK + iz * dz
				if ix == 1 and iz > 0 and iz < nz - 1:
					x += _rng.randf_range(-0.09, 0.09)
					z += _rng.randf_range(-0.09, 0.09)
				row.append(Vector3(side * x, _ground_h(x, z), z))
			grid.append(row)
		for ix in xs.size() - 1:
			for iz in nz - 1:
				var a: Vector3 = grid[ix][iz]
				var b: Vector3 = grid[ix + 1][iz]
				var c: Vector3 = grid[ix + 1][iz + 1]
				var d: Vector3 = grid[ix][iz + 1]
				var mid := (a + c) / 2.0
				var col: Color = fc.path if absf(mid.z) < 0.25 else (fc.ground if (ix + iz) % 2 else fc.ground2)
				_tri(a, b, c, col, Vector3.UP)
				_tri(a, c, d, col, Vector3.UP)
		var inner := []
		var outer := []
		var front := []
		var back := []
		for iz in nz:
			inner.append(grid[0][iz])
			outer.append(grid[xs.size() - 1][iz])
		for ix in xs.size():
			front.append(grid[ix][nz - 1])
			back.append(grid[ix][0])
		_wall(inner, Vector3(-side, 0, 0), fc.cliff, fc.cliff)
		_wall(outer, Vector3(side, 0, 0), fc.cliff, fc.earth)
		_wall(front, Vector3(0, 0, 1), fc.cliff, fc.earth)
		_wall(back, Vector3(0, 0, -1), fc.cliff, fc.earth)

		if kind == "moon":
			_moon_props(side, fc)
		else:
			_canyon_props(side, fc)

	# Water: an uneven faceted sheet, with a cut face at the front.
	var wx := 7
	var wgrid := []
	for ix in wx:
		var row := []
		for iz in nz:
			row.append(Vector3(-1.5 + ix * 0.5, -0.45 + _rng.randf_range(-0.03, 0.03), TILE_BACK + iz * dz))
		wgrid.append(row)
	for ix in wx - 1:
		for iz in nz - 1:
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz], wgrid[ix + 1][iz + 1], fc.water, Vector3.UP, fc.get("water_vary", 0.09))
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz + 1], wgrid[ix][iz + 1], fc.water, Vector3.UP, fc.get("water_vary", 0.09))
	var wfront := []
	for ix in wx:
		wfront.append(wgrid[ix][nz - 1])
	_wall(wfront, Vector3(0, 0, 1), fc.deep, fc.deep)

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


## Canyon props, kept clear of the path. Each is [distance from centre, z, size].
func _canyon_props(side: float, fc: Dictionary) -> void:
	for t in [[1.93, -1.25, 0.75], [1.72, -0.72, 0.55]]:
		_faceted_pine(_on_ground(side, t[0], t[1]), t[2] * (1.0 if side < 0 else 0.85))
	for t in [[1.98, -0.62, 1.0], [1.9, -0.5, 0.6], [2.04, -0.47, 0.75]]:
		var r: float = 0.07 * t[2]
		var h: float = 0.5 * t[2]
		_lathe(_on_ground(-side, t[0], t[1]), [Vector2(r, 0), Vector2(r * 1.25, h * 0.7), Vector2(0, h)], 5, fc.crystal, r * 0.15)
	for t in [[1.7, -1.3, 1.0], [1.95, 0.62, 0.7], [1.68, 0.55, 0.45]]:
		var r: float = 0.14 * t[2]
		_lathe(_on_ground(side, t[0], t[1]), [Vector2(0, 0), Vector2(r, 0.01), Vector2(r * 0.8, r * 0.75), Vector2(0, r * 1.1)], 5, fc.boulder, r * 0.2)
	var sr := 0.1
	_lathe(_on_ground(side, 2.0, -0.95 if side > 0 else 0.5), [Vector2(sr, 0), Vector2(sr * 0.6, 0.3), Vector2(0, 0.55)], 4, fc.shard, 0.02)


func _moon_props(side: float, fc: Dictionary) -> void:
	for t in [[1.9, -1.15, 1.0], [1.78, 0.58, 0.6]]:
		var r: float = 0.17 * t[2] * (1.0 if side < 0 else 0.8)
		var base := _on_ground(side, t[0], t[1]) + Vector3(0, 0.035, 0)
		_lathe(base, [Vector2(r * 1.25, -0.01), Vector2(r, 0.045), Vector2(r * 0.7, 0.0)], 8, fc.rim, 0.006)
		_lathe(base, [Vector2(r * 0.7, 0.0), Vector2(0, -0.005)], 8, fc.pit, 0.0)
	for t in [[2.02, -0.6, 1.0], [1.7, -1.4, 0.7], [1.98, 0.7, 0.5], [1.66, -0.55, 0.4]]:
		var r: float = 0.11 * t[2]
		_lathe(_on_ground(-side, t[0], t[1]), [Vector2(0, 0), Vector2(r, 0.01), Vector2(r * 0.8, r * 0.8), Vector2(0, r * 1.15)], 5, fc.rock, r * 0.22)
	if side > 0:
		var foot := _on_ground(side, 1.95, -0.85) + Vector3(0, 0.03, 0)
		_lathe(foot, [Vector2(0.008, 0), Vector2(0.008, 0.5)], 4, fc.pole, 0.0)
		_tri(foot + Vector3(0, 0.5, 0), foot + Vector3(0.2, 0.44, 0), foot + Vector3(0, 0.38, 0), fc.flag, Vector3(0, 0, 1), 0.0)
		_tri(foot + Vector3(0, 0.5, 0), foot + Vector3(0.2, 0.44, 0), foot + Vector3(0, 0.38, 0), fc.flag, Vector3(0, 0, -1), 0.0)


func _on_ground(side: float, x: float, z: float) -> Vector3:
	return Vector3(side * x, _ground_h(x, z) - 0.03, z)


## A vertical cut face hanging from a line of points down to the tile bottom,
## in two colour bands. Neighbouring quads share their corners exactly.
func _wall(top_pts: Array, out: Vector3, col_top: Color, col_low: Color) -> void:
	var band := -0.2
	for i in top_pts.size() - 1:
		var a: Vector3 = top_pts[i]
		var b: Vector3 = top_pts[i + 1]
		var a1 := Vector3(a.x, minf(band, a.y - 0.05), a.z)
		var b1 := Vector3(b.x, minf(band, b.y - 0.05), b.z)
		var a2 := Vector3(a.x, TILE_BOTTOM, a.z)
		var b2 := Vector3(b.x, TILE_BOTTOM, b.z)
		_tri(a, b, b1, col_top, out)
		_tri(a, b1, a1, col_top, out)
		_tri(a1, b1, b2, col_low, out)
		_tri(a1, b2, a2, col_low, out)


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
	_lathe_faces(rings, sides, col, centre, 0.06)


func _lathe_faces(rings: Array, sides: int, col: Color, centre: Vector3, vary: float) -> void:
	for r in rings.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][j]
			var c: Vector3 = rings[r + 1][j]
			var d: Vector3 = rings[r + 1][i]
			_tri(a, b, c, col, (a + b + c) / 3.0 - centre, vary)
			_tri(a, c, d, col, (a + c + d) / 3.0 - centre, vary)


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
	var k := 1.0
	if vary > 0.0:
		k += _rng.randf_range(-vary, vary)
	var shade := Color(col.r * k, col.g * k, col.b * k)
	for v in [a, c, b]:
		_st.set_normal(n)
		_st.set_color(shade)
		_st.add_vertex(v)


## Stars and a distant planet behind the moon tile. Unshaded, one mesh.
func _build_stars() -> void:
	_rng.seed = 21
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 460:
		var c := Vector3(_rng.randf_range(-15, 15), _rng.randf_range(-10, 5), _rng.randf_range(-19, -11))
		var r := _rng.randf_range(0.02, 0.05)
		var col := Color(1, 1, 1).lerp(Color("9FC0FF"), _rng.randf())
		_tri(c + Vector3(-r, 0, 0), c + Vector3(r, 0, 0), c + Vector3(0, r * 1.6, 0), col, Vector3(0, 0, 1), 0.0)
		_tri(c + Vector3(-r, 0, 0), c + Vector3(r, 0, 0), c + Vector3(0, -r * 1.6, 0), col, Vector3(0, 0, 1), 0.0)
	var pr := 0.8
	var profile := []
	for k in 7:
		var a := PI * k / 6.0
		profile.append(Vector2(sin(a) * pr, -cos(a) * pr))
	_lathe(Vector3(0.6, -3.0, -16.0), profile, 9, Color("3D7FD6"), 0.03)
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_st = null


## Toy room: wooden floor, a rug, and the bridge resting on stacks of blocks.
func _build_toyroom() -> void:
	var flat := Basis()
	var bright := ["E4572E", "F2B92E", "3E8ED0", "58B368", "9B5DE5", "F28482"]
	_box(Vector3(9.0, 0.04, 3.0), Transform3D(flat, Vector3(0, BENCH_Y - 0.02, 0)), "D8A565", false)
	var z := -1.2
	while z <= 1.3:
		_box(Vector3(9.0, 0.002, 0.012), Transform3D(flat, Vector3(0, BENCH_Y + 0.001, z)), "BE8C50", false, false)
		z += 0.3
	_box(Vector3(9.0, 0.14, 0.04), Transform3D(flat, Vector3(0, BENCH_Y + 0.07, -1.48)), "FBF6EA", false)
	_box(Vector3(2.7, 0.012, 1.5), Transform3D(flat, Vector3(0, BENCH_Y + 0.006, 0.05)), "5BB8C9", false)
	_box(Vector3(2.4, 0.014, 1.2), Transform3D(flat, Vector3(0, BENCH_Y + 0.007, 0.05)), "8ED3DD", false)
	var h := (DECK_T / 2.0 - BENCH_Y) / 2.0
	var n := 0
	for side in [-1.0, 1.0]:
		for layer in 2:
			for ix in 2:
				for iz in 2:
					var c := Vector3(side * (1.655 + ix * 0.31), BENCH_Y + h * (layer + 0.5), -0.155 + iz * 0.31)
					_box(Vector3(0.3, h - 0.004, 0.3), Transform3D(flat, c), bright[(n * 5 + layer) % bright.size()])
					n += 1
	# Toys lying around behind the bridge.
	_ball(Vector3.ONE * 0.36, Vector3(-0.75, BENCH_Y + 0.18, -1.0), "E4572E")
	_ball(Vector3(0.365, 0.09, 0.365), Vector3(-0.75, BENCH_Y + 0.18, -1.0), "FBF6EA")
	var ring_y := BENCH_Y
	var k := 0
	for r in [0.17, 0.14, 0.11, 0.08]:
		_cyl(r, 0.07, Transform3D(flat, Vector3(0.75, ring_y + 0.035, -1.05)), bright[k + 1], 14)
		ring_y += 0.07
		k += 1
	_cyl(0.03, 0.08, Transform3D(flat, Vector3(0.75, ring_y + 0.04, -1.05)), "F2B92E", 10)
	_box(Vector3.ONE * 0.2, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.05, BENCH_Y + 0.1, -0.95)), "58B368")
	_box(Vector3.ONE * 0.2, Transform3D(Basis(Vector3.UP, -0.3), Vector3(1.35, BENCH_Y + 0.1, 0.95)), "9B5DE5")


## A full faceted landscape that runs past every edge of the view: two wide
## banks, a river through the whole depth, scattered props and far mountains.
func _build_canyon_world(fc: Dictionary) -> void:
	_rng.seed = 11
	_noise.seed = 3
	_noise.frequency = 0.35
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 13
	var nz := 44
	var cell := 0.42
	var z0 := -12.6

	for side in [-1.0, 1.0]:
		var grid := []
		for ix in nx:
			var row := []
			for iz in nz:
				var x := 1.5 + ix * cell
				var z := z0 + iz * cell
				if ix > 0:
					x += _rng.randf_range(-0.13, 0.13)
					z += _rng.randf_range(-0.13, 0.13)
				# Land rises in steps towards the back.
				var rise := smoothstep(-2.5, -8.5, z) * 1.3 * clampf((x - 1.5) / 1.5, 0.2, 1.0)
				row.append(Vector3(side * x, _ground_h(x, z) + rise, z))
			grid.append(row)
		for ix in nx - 1:
			for iz in nz - 1:
				var a: Vector3 = grid[ix][iz]
				var b: Vector3 = grid[ix + 1][iz]
				var c: Vector3 = grid[ix + 1][iz + 1]
				var d: Vector3 = grid[ix][iz + 1]
				var mid := (a + c) / 2.0
				var col: Color = fc.path if absf(mid.z) < 0.25 else (fc.ground if (ix + iz) % 2 else fc.ground2)
				_tri(a, b, c, col, Vector3.UP)
				_tri(a, c, d, col, Vector3.UP)
		var inner := []
		for iz in nz:
			inner.append(grid[0][iz])
		_wall(inner, Vector3(-side, 0, 0), fc.cliff, fc.cliff)

	# River.
	var wgrid := []
	for ix in 7:
		var row := []
		for iz in nz:
			row.append(Vector3(-1.5 + ix * 0.5, -0.45 + _rng.randf_range(-0.03, 0.03), z0 + iz * cell))
		wgrid.append(row)
	for ix in 6:
		for iz in nz - 1:
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz], wgrid[ix + 1][iz + 1], fc.water, Vector3.UP, 0.09)
			_tri(wgrid[ix][iz], wgrid[ix + 1][iz + 1], wgrid[ix][iz + 1], fc.water, Vector3.UP, 0.09)
	# Rocks standing in the river, away from the bridge.
	for t in [[-0.7, -2.2, 0.3], [0.6, -3.6, 0.4], [-0.2, -5.5, 0.5], [0.9, 1.5, 0.25], [-1.0, -1.3, 0.2]]:
		var r: float = t[2]
		_lathe(Vector3(t[0], -0.5, t[1]), [Vector2(r, 0), Vector2(r * 0.8, r * 0.7), Vector2(0, r * 1.1)], 5, fc.cliff, r * 0.2)

	# Props scattered over both banks, clear of the road.
	var placed := 0
	while placed < 130:
		var x := _rng.randf_range(1.7, 5.6)
		var z := _rng.randf_range(-10.5, 4.6)
		if absf(z) < 0.55:
			continue
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var rise := smoothstep(-2.5, -8.5, z) * 1.3 * clampf((x - 1.5) / 1.5, 0.2, 1.0)
		var base := Vector3(side * x, _ground_h(x, z) + rise - 0.04, z)
		var s := _rng.randf_range(0.6, 1.2)
		var kind := _rng.randf()
		if z > 0.4:
			s *= 0.5
			kind = maxf(kind, 0.4)
		if kind < 0.35:
			_faceted_pine(base, s)
		elif kind < 0.55:
			for k in 3:
				var r := 0.07 * s * _rng.randf_range(0.6, 1.1)
				var h := 0.5 * s * _rng.randf_range(0.5, 1.1)
				var off := Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1)) * s
				_lathe(base + off, [Vector2(r, 0), Vector2(r * 1.25, h * 0.7), Vector2(0, h)], 5, fc.crystal, r * 0.15)
		elif kind < 0.85:
			var r := 0.15 * s
			_lathe(base, [Vector2(0, 0), Vector2(r, 0.01), Vector2(r * 0.8, r * 0.75), Vector2(0, r * 1.1)], 5, fc.boulder, r * 0.2)
		else:
			var r := 0.11 * s
			_lathe(base, [Vector2(r, 0), Vector2(r * 0.6, 0.35 * s), Vector2(0, 0.65 * s)], 4, fc.shard, 0.02)
		placed += 1

	# Far mountains, seen in the taller view.
	for m in [[-4.8, -13.0, 3.2, 3.6], [0.0, -15.0, 4.4, 4.6], [4.6, -13.4, 3.4, 3.8], [-8.4, -10.5, 2.8, 2.8], [8.0, -10.2, 3.0, 3.0]]:
		var r: float = m[2]
		var h: float = m[3]
		_lathe(Vector3(m[0], 0.6, m[1]), [Vector2(r, 0), Vector2(r * 0.6, h * 0.5), Vector2(r * 0.22, h * 0.88), Vector2(0, h)], 7, fc.cliff, r * 0.14)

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


## How far the moon's surface has dropped away at depth z. The ground curves
## down towards the back so the horizon and the sky sit inside the view.
func _moon_drop(z: float) -> float:
	var d := minf(0.0, z + 0.8)
	return 0.035 * d * d


func _moon_h(x: float, z: float) -> float:
	return DECK_T / 2.0 + (_ground_h(x, z) - DECK_T / 2.0) * 0.6 - _moon_drop(z)


## A full moon surface that runs past every edge of the view, split by a dry
## canyon with a rocky floor. No water.
func _build_moon_world(fc: Dictionary) -> void:
	_rng.seed = 5
	_noise.seed = 9
	_noise.frequency = 0.35
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var nz := 37
	var cell := 0.42
	var z0 := -9.6
	var depth := 1.5

	for side in [-1.0, 1.0]:
		var grid := []
		for ix in nx:
			var row := []
			for iz in nz:
				var x := 1.5 + ix * cell
				var z := z0 + iz * cell
				if ix > 0:
					x += _rng.randf_range(-0.13, 0.13)
					z += _rng.randf_range(-0.13, 0.13)
				row.append(Vector3(side * x, _moon_h(x, z), z))
			grid.append(row)
		for ix in nx - 1:
			for iz in nz - 1:
				var a: Vector3 = grid[ix][iz]
				var b: Vector3 = grid[ix + 1][iz]
				var c: Vector3 = grid[ix + 1][iz + 1]
				var d: Vector3 = grid[ix][iz + 1]
				var mid := (a + c) / 2.0
				var col: Color = fc.path if absf(mid.z) < 0.25 else (fc.ground if (ix + iz) % 2 else fc.ground2)
				_tri(a, b, c, col, Vector3.UP)
				_tri(a, c, d, col, Vector3.UP)
		# Canyon wall: two bands, with a jittered ledge line between them.
		# The ledge points are made once per row so neighbours share them.
		var ledge := []
		for iz in nz:
			var top: Vector3 = grid[0][iz]
			ledge.append(Vector3(side * (1.5 - _rng.randf_range(0.03, 0.16)), top.y - depth * _rng.randf_range(0.35, 0.55), top.z))
		var out := Vector3(-side, 0.2, 0)
		for iz in nz - 1:
			var a: Vector3 = grid[0][iz]
			var b: Vector3 = grid[0][iz + 1]
			var a1: Vector3 = ledge[iz]
			var b1: Vector3 = ledge[iz + 1]
			var a2 := Vector3(side * 1.3, a.y - depth - 0.1, a.z)
			var b2 := Vector3(side * 1.3, b.y - depth - 0.1, b.z)
			_tri(a, b, b1, fc.cliff, out)
			_tri(a, b1, a1, fc.cliff, out)
			_tri(a1, b1, b2, fc.earth, out)
			_tri(a1, b2, a2, fc.earth, out)

	# Canyon floor: dark, uneven rock.
	var fgrid := []
	for ix in 7:
		var row := []
		for iz in nz:
			var z := z0 + iz * cell
			row.append(Vector3(-1.5 + ix * 0.5, DECK_T / 2.0 - _moon_drop(z) - depth + _rng.randf_range(-0.09, 0.09), z))
		fgrid.append(row)
	for ix in 6:
		for iz in nz - 1:
			_tri(fgrid[ix][iz], fgrid[ix + 1][iz], fgrid[ix + 1][iz + 1], fc.water, Vector3.UP, 0.1)
			_tri(fgrid[ix][iz], fgrid[ix + 1][iz + 1], fgrid[ix][iz + 1], fc.water, Vector3.UP, 0.1)
	for t in [[-0.6, -1.6, 0.3], [0.5, -3.0, 0.4], [0.2, 1.2, 0.3], [-0.9, 0.7, 0.2], [0.8, -0.6, 0.22]]:
		var r: float = t[2]
		var base := Vector3(t[0], DECK_T / 2.0 - _moon_drop(t[1]) - depth - 0.05, t[1])
		_lathe(base, [Vector2(r, 0), Vector2(r * 0.8, r * 0.7), Vector2(0, r * 1.1)], 5, fc.earth, r * 0.2)

	# Craters and rocks over both sides, clear of the track.
	var placed := 0
	while placed < 110:
		var x := _rng.randf_range(1.75, 6.4)
		var z := _rng.randf_range(-8.6, 4.8)
		if absf(z) < 0.55:
			continue
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var base := Vector3(side * x, _moon_h(x, z), z)
		var s := _rng.randf_range(0.5, 1.4)
		if z > 0.4:
			s *= 0.6
		if _rng.randf() < 0.45 and x > 1.95:
			var r := 0.17 * s
			var c := base + Vector3(0, 0.01, 0)
			_lathe(c, [Vector2(r * 1.3, -0.03), Vector2(r, 0.05 * s), Vector2(r * 0.68, -0.005)], 8, fc.rim, 0.008)
			_lathe(c, [Vector2(r * 0.68, -0.005), Vector2(0, -0.01)], 8, fc.pit, 0.0)
		else:
			var r := 0.1 * s
			_lathe(base - Vector3(0, 0.03, 0), [Vector2(0, 0), Vector2(r, 0.01), Vector2(r * 0.8, r * 0.8), Vector2(0, r * 1.15)], 5, fc.rock, r * 0.22)
		placed += 1

	# Flag by the far end of the bridge.
	var foot := Vector3(1.95, _moon_h(1.95, -0.85) - 0.02, -0.85)
	_lathe(foot, [Vector2(0.008, 0), Vector2(0.008, 0.5)], 4, fc.pole, 0.0)
	for face in [1.0, -1.0]:
		_tri(foot + Vector3(0, 0.5, 0), foot + Vector3(0.2, 0.44, 0), foot + Vector3(0, 0.38, 0), fc.flag, Vector3(0, 0, face), 0.0)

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


## The canyon built from plain boxes, cylinders and cones with flat colours,
## in the same clean look as the Workbench.
func _build_canyon_plain() -> void:
	var top := DECK_T / 2.0
	var flat := Basis()
	var ground := "EBA862"
	var ground2 := "E0954F"
	var cliff := "CC7A4C"
	var earth := "A85C3E"
	for side in [-1.0, 1.0]:
		_box(Vector3(7.0, 1.4, 26.0), Transform3D(flat, Vector3(side * 5.0, top - 0.76, -6.0)), cliff, false)
		_box(Vector3(7.0, 0.06, 26.0), Transform3D(flat, Vector3(side * 5.0, top - 0.03, -6.0)), ground, false)
		_box(Vector3(7.0, 0.006, 0.5), Transform3D(flat, Vector3(side * 5.0, top + 0.003, 0)), "F7E2B8", false, false)
		# Rock layers showing in the canyon wall.
		_box(Vector3(0.05, 0.1, 26.0), Transform3D(flat, Vector3(side * 1.49, -0.2, -6.0)), earth, false)
		_box(Vector3(0.09, 0.16, 26.0), Transform3D(flat, Vector3(side * 1.48, -0.42, -6.0)), earth, false)
	_box(Vector3(3.2, 0.1, 26.0), Transform3D(flat, Vector3(0, -0.5, -6.0)), "45BFB6", false, false)

	# Flat-topped mesas, stacked in steps. Each is [x, z, width, depth, height, level].
	var mesas := [
		[-3.7, -2.1, 2.6, 1.9, 0.32, 0], [-4.0, -2.3, 1.5, 1.1, 0.3, 1],
		[-2.7, -5.4, 2.0, 2.4, 0.5, 0], [-4.6, -6.2, 3.0, 3.2, 0.95, 0], [-4.8, -6.4, 1.8, 1.9, 0.45, 2],
		[3.5, -1.7, 2.2, 1.5, 0.3, 0], [3.9, -1.9, 1.2, 0.8, 0.28, 1],
		[2.9, -4.9, 2.2, 2.6, 0.6, 0], [4.7, -7.0, 3.0, 3.2, 1.05, 0], [4.9, -7.2, 1.7, 1.8, 0.5, 2],
		[-3.2, -11.0, 4.5, 4.0, 1.5, 0], [3.4, -11.5, 4.5, 4.0, 1.7, 0],
		[-3.3, 1.7, 1.5, 1.0, 0.2, 0], [3.1, 2.0, 1.6, 1.0, 0.24, 0],
	]
	var level_top := {}
	for m in mesas:
		var base_y: float = top if m[5] == 0 else level_top.get(m[5] - 1, top)
		if m[5] == 2:
			base_y = level_top.get(0, top)
		var c := Vector3(m[0], base_y + m[4] / 2.0, m[1])
		_box(Vector3(m[2], m[4], m[3]), Transform3D(flat, c), cliff if int(m[5]) % 2 == 0 else ground2)
		_box(Vector3(m[2], 0.03, m[3]), Transform3D(flat, c + Vector3(0, m[4] / 2.0 + 0.015, 0)), ground)
		level_top[m[5]] = base_y + m[4] + 0.03

	# Blocky rocks: [x, z, size, turn, colour].
	for r in [
		[-1.95, -0.62, 0.2, 0.4, "7C3D60"], [-2.3, 0.7, 0.14, 1.0, "7C3D60"], [1.75, 0.62, 0.16, 0.2, "7C3D60"],
		[2.2, -0.6, 0.22, 0.9, "7C3D60"], [-2.5, -1.0, 0.3, 0.3, "F6E6C4"], [2.6, 0.9, 0.2, 0.6, "F6E6C4"],
		[-1.8, -3.4, 0.3, 0.7, "7C3D60"], [1.9, -3.0, 0.35, 0.2, "F6E6C4"],
	]:
		var sz: float = r[2]
		_box(Vector3(sz, sz * 0.7, sz * 0.8), Transform3D(Basis(Vector3.UP, r[3]), Vector3(r[0], top + sz * 0.35, r[1])), r[4])
	for r in [[-0.7, -2.2, 0.5, 0.5], [0.6, -3.8, 0.6, 1.1], [0.9, 1.4, 0.4, 0.3]]:
		var sz: float = r[2]
		_box(Vector3(sz, sz * 0.7, sz * 0.8), Transform3D(Basis(Vector3.UP, r[3]), Vector3(r[0], -0.45 + sz * 0.2, r[1])), cliff)

	# Pines and crystal clusters: [x, z, size].
	for t in [[-2.0, -1.2, 1.0], [-1.72, -0.75, 0.7], [1.95, -1.25, 1.0], [2.5, -0.9, 0.8], [-2.9, -3.6, 1.2], [2.0, -6.4, 1.3], [-1.9, -7.4, 1.3], [-2.6, 1.0, 0.6]]:
		_plain_pine(Vector3(t[0], top, t[1]), t[2])
	for t in [[1.72, -0.72, 1.0], [-2.35, -0.55, 0.8], [2.4, 1.2, 0.6], [-1.75, -2.4, 1.1]]:
		for k in [[0.0, 0.0, 1.0], [0.11, 0.05, 0.65], [-0.07, 0.1, 0.8]]:
			var s: float = t[2] * k[2]
			var p := Vector3(t[0] + k[0] * t[2], top, t[1] + k[1] * t[2])
			_cyl(0.06 * s, 0.3 * s, Transform3D(flat, p + Vector3(0, 0.15 * s, 0)), "8CE6CF", 6)
			_cyl(0.06 * s, 0.12 * s, Transform3D(flat, p + Vector3(0, 0.36 * s, 0)), "8CE6CF", 6, 0.0)


func _plain_pine(base: Vector3, s: float) -> void:
	_cyl(0.04 * s, 0.2 * s, Transform3D(Basis(), base + Vector3(0, 0.1 * s, 0)), "6E3B35", 6)
	for j in 3:
		var y := (0.32 + 0.2 * j) * s
		_cyl((0.26 - 0.06 * j) * s, 0.36 * s, Transform3D(Basis(), base + Vector3(0, y, 0)), "2F8279" if j % 2 == 0 else "266A6C", 8, 0.0)


## The toy room in the faceted look: a floor of uneven wood triangles, a
## rumpled rug, slightly crooked blocks and low-poly toys. One mesh.
func _build_toyroom_faceted() -> void:
	_rng.seed = 13
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bright := [Color("E4572E"), Color("F2B92E"), Color("3E8ED0"), Color("58B368"), Color("9B5DE5"), Color("F28482")]

	# Floor: straight plank rows, with the triangle corners shifted along them.
	var rows := 11
	var cols := 23
	var fgrid := []
	for iz in rows:
		var row := []
		for ix in cols:
			var x := -4.95 + ix * 0.45
			if ix > 0 and ix < cols - 1:
				x += _rng.randf_range(-0.16, 0.16)
			row.append(Vector3(x, BENCH_Y, -1.5 + iz * 0.3))
		fgrid.append(row)
	for iz in rows - 1:
		var wood := Color("D8A565") if iz % 2 == 0 else Color("CC9656")
		for ix in cols - 1:
			_tri(fgrid[iz][ix], fgrid[iz][ix + 1], fgrid[iz + 1][ix + 1], wood, Vector3.UP, 0.08)
			_tri(fgrid[iz][ix], fgrid[iz + 1][ix + 1], fgrid[iz + 1][ix], wood, Vector3.UP, 0.08)

	# Rug: lies flat at its edge, rumpled in the middle.
	var rx := 8
	var rz := 6
	var rgrid := []
	for ix in rx:
		var row := []
		for iz in rz:
			var edge := ix == 0 or iz == 0 or ix == rx - 1 or iz == rz - 1
			var lift := 0.012 if edge else _rng.randf_range(0.02, 0.06)
			var p := Vector3(-1.35 + ix * 2.7 / (rx - 1), BENCH_Y + lift, -0.7 + iz * 1.5 / (rz - 1))
			if not edge:
				p += Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.06, 0.06))
			row.append(p)
		rgrid.append(row)
	for ix in rx - 1:
		for iz in rz - 1:
			var border := ix == 0 or iz == 0 or ix == rx - 2 or iz == rz - 2
			var col := Color("5BB8C9") if border else Color("8ED3DD")
			_tri(rgrid[ix][iz], rgrid[ix + 1][iz], rgrid[ix + 1][iz + 1], col, Vector3.UP, 0.07)
			_tri(rgrid[ix][iz], rgrid[ix + 1][iz + 1], rgrid[ix][iz + 1], col, Vector3.UP, 0.07)

	# Block stacks under each end of the bridge.
	var h := (DECK_T / 2.0 - BENCH_Y) / 2.0
	var n := 0
	for side in [-1.0, 1.0]:
		for layer in 2:
			for ix in 2:
				for iz in 2:
					var c := Vector3(side * (1.655 + ix * 0.31), BENCH_Y + h * (layer + 0.5), -0.155 + iz * 0.31)
					var top_layer := layer == 1
					_fbox(c, Vector3(0.3, h - 0.004, 0.3), bright[(n * 5 + layer) % bright.size()], 0.012, top_layer)
					n += 1

	# Toys behind the bridge.
	var pr := 0.2
	var ball := []
	for k in 6:
		var a := PI * k / 5.0
		ball.append(Vector2(sin(a) * pr, pr - cos(a) * pr))
	_lathe(Vector3(-0.75, BENCH_Y, -1.0), ball, 8, bright[0], 0.012)
	var ring_y := BENCH_Y
	var k2 := 1
	for r in [0.18, 0.15, 0.12, 0.09]:
		_lathe(Vector3(0.85, ring_y, -1.05), [Vector2(0, 0), Vector2(r, 0), Vector2(r * 1.08, 0.04), Vector2(r, 0.08), Vector2(0, 0.08)], 8, bright[k2], 0.008)
		ring_y += 0.08
		k2 += 1
	_lathe(Vector3(0.05, BENCH_Y, -1.05), [Vector2(0.24, 0), Vector2(0, 0.42)], 4, bright[1], 0.01)
	_fbox(Vector3(-2.75, BENCH_Y + 0.11, -0.95), Vector3.ONE * 0.22, bright[3], 0.015, false)
	_fbox(Vector3(2.75, BENCH_Y + 0.11, -1.05), Vector3.ONE * 0.22, bright[4], 0.015, false)
	_fbox(Vector3(1.35, BENCH_Y + 0.1, 0.98), Vector3.ONE * 0.2, bright[5], 0.015, false)
	# Cushions: squashed lumpy blobs.
	for cu in [[-1.9, -1.15, 0.42, Color("F28482")], [2.05, -1.2, 0.38, Color("9B5DE5")], [-3.2, 0.6, 0.4, Color("58B368")]]:
		var cr: float = cu[2]
		var prof := []
		for k in 5:
			var a := PI * k / 4.0
			prof.append(Vector2(sin(a) * cr, (1.0 - cos(a)) * cr * 0.32))
		_lathe(Vector3(cu[0], BENCH_Y, cu[1]), prof, 7, cu[3], 0.03)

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
	_box(Vector3(10.0, 0.14, 0.04), Transform3D(Basis(), Vector3(0, BENCH_Y + 0.07, -1.5)), "FBF6EA", false)


## A box with slightly shifted corners, as flat triangles. When `flat_top` is
## set the top corners stay level, so things can rest on it.
func _fbox(centre: Vector3, size: Vector3, col: Color, jitter: float, flat_top: bool) -> void:
	var c := []
	for i in 8:
		var sx := -0.5 if i & 1 == 0 else 0.5
		var sy := -0.5 if i & 2 == 0 else 0.5
		var sz := -0.5 if i & 4 == 0 else 0.5
		var j := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * jitter
		if sy < 0.0 or (flat_top and sy > 0.0):
			j.y = 0.0
		c.append(centre + Vector3(sx * size.x, sy * size.y, sz * size.z) + j)
	for f in [[0, 1, 3, 2, Vector3(0, 0, -1)], [4, 5, 7, 6, Vector3(0, 0, 1)], [0, 2, 6, 4, Vector3(-1, 0, 0)],
			[1, 3, 7, 5, Vector3(1, 0, 0)], [2, 3, 7, 6, Vector3(0, 1, 0)], [0, 1, 5, 4, Vector3(0, -1, 0)]]:
		_tri(c[f[0]], c[f[1]], c[f[2]], col, f[4], 0.05)
		_tri(c[f[0]], c[f[2]], c[f[3]], col, f[4], 0.05)
