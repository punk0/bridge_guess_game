## Green hills in the smooth style: soft rolling ground with smooth normals
## and blended colours, round trees, and a lot of small roadside detail.
## Builds into a workbench_model node, using its mesh and material helpers.
extends RefCounted

const TOP := 0.015            # road and bank top height (deck height)
const WATER_Y := -0.45

var m                         # the model we build into (workbench_model.gd)
var noise := FastNoiseLite.new()
var x_start := 0.55           # nearest column of ground to the centre line
var z_start := -22.0          # furthest row of ground
var rng := RandomNumberGenerator.new()

const GRASS_A := Color("86C25A")
const GRASS_B := Color("71B04B")
const MEADOW := Color("A9D46B")
const WHEAT := Color("E2C76C")
const DARK_FIELD := Color("5E9A42")
const EARTH := Color("8E6B4C")
const PEBBLE := Color("CDBF98")
const LEAVES := ["4F9A3C", "63AE48", "3F8A34", "79B84A"]


func _init(model) -> void:
	m = model


func build() -> void:
	rng.seed = 23
	noise.seed = 6
	noise.frequency = 0.25
	_terrain()
	m._water(Vector3(4.8, 0.02, 27.4), Vector3(0, WATER_Y - 0.01, -8.4), Color("4FAFCB"))
	_road()
	_roadside()
	_farm()
	_sheep_field()
	_turbine(Vector3(-1.4, 0, -9.6))
	_river_details()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()


# ---------------------------------------------------------------- ground

## Where the top of the bank is, as a distance from the centre line. It is
## 1.5 at the bridge, where the deck rests on it, and wanders further away.
func edge(xs: float, z: float) -> float:
	var phase := 1.3 if xs > 0.0 else 4.1
	return 1.5 + 0.38 * sin(z * 0.42 + phase) * smoothstep(1.0, 3.5, absf(z))


## Distance across from the top of the bank: 1.5 at the edge, less over the water.
func across(xs: float, z: float) -> float:
	return absf(xs) - (edge(xs, z) - 1.5)


## Height of the ground at (xs, z); xs keeps its sign so the two banks differ.
func h(xs: float, z: float) -> float:
	var x := across(xs, z)
	if x < 1.5:
		# A soft grassy bank sloping down from the edge to below the water.
		var t := smoothstep(0.72, 1.5, x)
		t = t * t * (2.0 - t)
		return lerpf(-0.62, _ground(signf(xs) * edge(xs, z), z), t)
	return _ground(xs, z)


## The x where the bank meets the water, on the side of xs.
func water_edge(xs: float, z: float) -> float:
	return signf(xs) * (edge(xs, z) - 0.52)


func _ground(xs: float, z: float) -> float:
	var x := absf(xs)
	var n1 := noise.get_noise_2d(xs * 0.5, z * 0.5)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var e := edge(xs, z)
	var away := smoothstep(0.55, 2.0, absf(z)) * smoothstep(e + 0.05, e + 0.9, x)
	var back := smoothstep(-1.6, -10.0, z) * clampf((x - e) / 2.5, 0.25, 1.0)
	var far := smoothstep(-11.0, -20.0, z) * (1.2 + 0.8 * noise.get_noise_2d(xs * 0.3 + 7.0, z * 0.3))
	var y := TOP - 0.004 + away * (0.16 + 0.15 * n1 + 0.05 * n2) + back * (1.1 + 0.9 * n1) + far
	return maxf(y, TOP - 0.004)


func _colour(xs: float, z: float) -> Color:
	var x := absf(xs)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := GRASS_A.lerp(GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(MEADOW, smoothstep(0.15, 0.4, n3))
	# Fields on the hills at the back.
	var back := smoothstep(-2.5, -6.0, z) * smoothstep(2.2, 3.0, x)
	if back > 0.0:
		var f := noise.get_noise_2d(xs * 0.22 + 100.0, z * 0.22)
		g = g.lerp(WHEAT, smoothstep(0.18, 0.26, f) * back)
		g = g.lerp(DARK_FIELD, smoothstep(-0.2, -0.28, f) * back)
	var a := across(xs, z)
	if a < 1.4:
		var bank := PEBBLE.lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, smoothstep(1.12, 1.22, a))
	return g


func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := []
	var x := x_start
	while x < 2.4:
		xs.append(x)
		x += 0.06
	while x <= 9.4:
		xs.append(x)
		x += 0.2
	var zs := []
	var z := z_start
	while z <= 5.3:
		zs.append(z)
		z += 0.2
	var nx := xs.size()
	var count := 0
	for side in [-1.0, 1.0]:
		var pts := []
		for zz in zs:
			for xx in xs:
				var p := Vector3(side * xx, h(side * xx, zz), zz)
				pts.append(p)
				st.set_color(_colour(side * xx, zz))
				st.add_vertex(p)
		for j in zs.size() - 1:
			for i in nx - 1:
				var a := count + j * nx + i
				var b := a + 1
				var c := a + nx + 1
				var d := a + nx
				_tri_idx(st, pts, count, a, b, c)
				_tri_idx(st, pts, count, a, c, d)
		count += pts.size()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	m.add_child(mi)


## Adds one triangle by index, wound so its front faces up.
func _tri_idx(st: SurfaceTool, pts: Array, base: int, a: int, b: int, c: int) -> void:
	var pa: Vector3 = pts[a - base]
	var pb: Vector3 = pts[b - base]
	var pc: Vector3 = pts[c - base]
	if (pb - pa).cross(pc - pa).y > 0.0:
		st.add_index(a)
		st.add_index(c)
		st.add_index(b)
	else:
		st.add_index(a)
		st.add_index(b)
		st.add_index(c)


# ---------------------------------------------------------------- helpers

func sph(size: Vector3, pos: Vector3, key: String, segs := 16, rot := Basis()) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = segs
	mesh.rings = segs / 2
	m._add(mesh, Transform3D(rot * Basis.from_scale(size), pos), key, true)


func cyl(r: float, length: float, pos: Vector3, key: String, sides := 16, top := -1.0, basis := Basis()) -> void:
	m._cyl(r, length, Transform3D(basis, pos), key, sides, top)


func box(size: Vector3, pos: Vector3, key: String, yaw := 0.0, shadow := true) -> void:
	m._box(size, Transform3D(Basis(Vector3.UP, yaw), pos), key, true, shadow)


## A round bar from a to b.
func beam(a: Vector3, b: Vector3, r: float, key: String, sides := 6) -> void:
	var d := b - a
	var basis := Basis(Quaternion(Vector3.UP, d.normalized()))
	m._cyl(r, d.length(), Transform3D(basis, (a + b) / 2.0), key, sides)


## Ground point under (xs, z).
func g(xs: float, z: float) -> Vector3:
	return Vector3(xs, h(xs, z), z)


## A basis whose y axis points along `facing` and whose z axis points up,
## for discs and plates that face a direction.
func facing_basis(facing: Vector3) -> Basis:
	var y := facing.normalized()
	var zz := (Vector3.UP - y * Vector3.UP.dot(y)).normalized()
	return Basis(y.cross(zz), y, zz)


func label(text: String, pos: Vector3, facing: Vector3, size := 48, col := Color("1E2326")) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.pixel_size = 0.0012
	l.modulate = col
	l.transform = Transform3D(Basis.looking_at(-facing.normalized()), pos)
	m.add_child(l)


# ---------------------------------------------------------------- road

func _road() -> void:
	for side in [-1.0, 1.0]:
		var cx: float = side * 5.35
		box(Vector3(7.7, 0.012, 0.5), Vector3(cx, TOP - 0.002, 0), "5F6469", 0.0, false)
		# Soft verges either side of the asphalt.
		box(Vector3(7.7, 0.008, 0.06), Vector3(cx, TOP - 0.004, 0.28), "B8B29A", 0.0, false)
		box(Vector3(7.7, 0.008, 0.06), Vector3(cx, TOP - 0.004, -0.28), "B8B29A", 0.0, false)
		for z in [-0.215, 0.215]:
			box(Vector3(7.7, 0.003, 0.018), Vector3(cx, TOP + 0.005, z), "F2F2EC", 0.0, false)
		var dx := 1.75
		while dx < 9.0:
			box(Vector3(0.18, 0.003, 0.018), Vector3(side * dx, TOP + 0.005, 0), "F2F2EC", 0.0, false)
			dx += 0.4


func _roadside() -> void:
	for side in [-1.0, 1.0]:
		# Guard rails leading onto the bridge.
		for z in [-0.31, 0.31]:
			var px := 1.58
			while px < 2.6:
				box(Vector3(0.025, 0.1, 0.025), g(side * px, z) + Vector3(0, 0.05, 0), "8A9196")
				px += 0.25
			box(Vector3(1.05, 0.035, 0.012), Vector3(side * 2.08, TOP + 0.08, z), "C3C8CC")
		# White marker posts along the road.
		var px2 := 2.9
		while px2 < 8.8:
			for z in [-0.34, 0.34]:
				var p := g(side * px2, z)
				box(Vector3(0.022, 0.13, 0.022), p + Vector3(0, 0.065, 0), "F4F4EE")
				box(Vector3(0.024, 0.025, 0.024), p + Vector3(0, 0.11, 0), "E04A2E" if z < 0 else "F2A33A", 0.0, false)
			px2 += 0.9
		# Wooden post-and-rail fence behind the road.
		var fx := 2.9
		var prev := Vector3.ZERO
		while fx < 8.9:
			var p := g(side * fx, -0.58)
			box(Vector3(0.03, 0.18, 0.03), p + Vector3(0, 0.09, 0), "8B6A48")
			if prev != Vector3.ZERO:
				for y in [0.07, 0.14]:
					beam(prev + Vector3(0, y, 0), p + Vector3(0, y, 0), 0.009, "A07D58")
			prev = p
			fx += 0.45
		# Telephone poles with wires.
		var tops := []
		for tx in [3.1, 5.3, 7.5]:
			var p := g(side * tx, -0.85)
			cyl(0.022, 1.15, p + Vector3(0, 0.575, 0), "7A5A3E", 8)
			box(Vector3(0.03, 0.025, 0.32), p + Vector3(0, 1.08, 0), "7A5A3E")
			tops.append(p + Vector3(0, 1.08, 0))
		for i in tops.size() - 1:
			for dz in [-0.13, 0.13]:
				beam(tops[i] + Vector3(0, 0.02, dz), tops[i + 1] + Vector3(0, 0.02, dz), 0.004, "3A3F44", 4)

	# Weight limit sign before the bridge, for traffic from the left.
	_round_sign(Vector3(1.98, 0, 0.47), Vector3(0.3, 0, 0.95), "5t")
	# Narrow bridge warning on the far side.
	_triangle_sign(Vector3(-2.2, 0, -0.47), Vector3(-0.2, 0, 0.98))
	# A signpost at the left with two arrows.
	var sp := g(-3.6, 0.5)
	cyl(0.016, 0.75, sp + Vector3(0, 0.375, 0), "F4F4EE", 8)
	box(Vector3(0.36, 0.075, 0.012), sp + Vector3(-0.12, 0.66, 0.0), "2F7A4C")
	box(Vector3(0.32, 0.075, 0.012), sp + Vector3(0.1, 0.55, 0.0), "2F7A4C")
	label("Hill Farm", sp + Vector3(-0.12, 0.66, 0.008), Vector3.BACK, 40, Color.WHITE)
	label("River", sp + Vector3(0.1, 0.55, 0.008), Vector3.BACK, 40, Color.WHITE)


func _round_sign(at: Vector3, facing: Vector3, text: String) -> void:
	var base := g(at.x, at.z)
	cyl(0.012, 0.5, base + Vector3(0, 0.25, 0), "8A9196", 8)
	var c := base + Vector3(0, 0.52, 0)
	var b := facing_basis(facing)
	cyl(0.1, 0.012, c, "D23C2E", 24, -1.0, b)
	cyl(0.077, 0.014, c + facing.normalized() * 0.001, "FAFAF5", 24, -1.0, b)
	label(text, c + facing.normalized() * 0.009, facing, 56)


func _triangle_sign(at: Vector3, facing: Vector3) -> void:
	var base := g(at.x, at.z)
	cyl(0.012, 0.5, base + Vector3(0, 0.25, 0), "8A9196", 8)
	var c := base + Vector3(0, 0.52, 0)
	var b := facing_basis(facing)
	cyl(0.13, 0.012, c, "D23C2E", 3, -1.0, b)
	cyl(0.095, 0.014, c + facing.normalized() * 0.001 - Vector3(0, 0.008, 0), "FAFAF5", 3, -1.0, b)
	# Two posts narrowing: the "narrow bridge" symbol.
	var f := facing.normalized() * 0.009
	var side := facing.normalized().cross(Vector3.UP).normalized()
	for s in [-1.0, 1.0]:
		var a: Vector3 = c + f + side * s * 0.035 + Vector3(0, -0.04, 0)
		var e: Vector3 = c + f + side * s * 0.018 + Vector3(0, 0.035, 0)
		beam(a, e, 0.006, "1E2326", 4)


# ---------------------------------------------------------------- farm

func _farm() -> void:
	# Farmhouse.
	var hp := Vector3(-3.7, 0, -3.4)
	var y := minf(minf(h(hp.x - 0.5, hp.z - 0.35), h(hp.x + 0.5, hp.z - 0.35)), minf(h(hp.x - 0.5, hp.z + 0.35), h(hp.x + 0.5, hp.z + 0.35)))
	box(Vector3(1.0, 0.9, 0.7), Vector3(hp.x, y + 0.15, hp.z), "F3EBDD")
	var roof := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	cyl(0.46, 1.14, Vector3(hp.x, y + 0.83, hp.z), "B54A35", 3, -1.0, roof)
	box(Vector3(0.12, 0.35, 0.12), Vector3(hp.x + 0.3, y + 1.0, hp.z - 0.12), "9C8F84")
	box(Vector3(0.15, 0.26, 0.02), Vector3(hp.x, y + 0.73, hp.z + 0.355), "6E4A2E")
	for wx in [-0.32, 0.32]:
		box(Vector3(0.2, 0.18, 0.02), Vector3(hp.x + wx, y + 0.82, hp.z + 0.352), "FFFFFF")
		box(Vector3(0.16, 0.14, 0.024), Vector3(hp.x + wx, y + 0.82, hp.z + 0.354), "8FC0DB")
	box(Vector3(0.5, 0.04, 0.3), Vector3(hp.x, y + 0.6, hp.z + 0.5), "D9CBB0")
	# Garden path from the house down to the road.
	for i in 6:
		var t := float(i) / 5.0
		var px := lerpf(hp.x, -3.25, t)
		var pz := lerpf(hp.z + 0.5, -0.62, t)
		box(Vector3(0.22, 0.01, 0.42), g(px, pz) + Vector3(0, 0.004, 0), "D8C79E", 0.0, false)
	box(Vector3(0.06, 0.1, 0.05), g(-3.05, -0.66) + Vector3(0, 0.28, 0), "2E6FB7")
	cyl(0.01, 0.24, g(-3.05, -0.66) + Vector3(0, 0.12, 0), "6B4A33", 6)

	# Barn and silo.
	var bp := Vector3(-5.4, 0, -5.2)
	var by := h(bp.x, bp.z) - 0.25
	box(Vector3(1.1, 1.0, 0.8), Vector3(bp.x, by + 0.5, bp.z), "B23A2E")
	cyl(0.5, 1.2, Vector3(bp.x, by + 1.17, bp.z), "5E6468", 3, -1.0, roof)
	box(Vector3(0.36, 0.42, 0.02), Vector3(bp.x, by + 0.46, bp.z + 0.405), "F4F1E8")
	box(Vector3(0.3, 0.36, 0.024), Vector3(bp.x, by + 0.46, bp.z + 0.407), "8E2A22")
	cyl(0.22, 1.4, Vector3(bp.x + 0.85, by + 0.7, bp.z - 0.1), "C9CED2", 20)
	sph(Vector3.ONE * 0.44, Vector3(bp.x + 0.85, by + 1.4, bp.z - 0.1), "B4BBC0", 20)

	# Hay bales in a field.
	for hb in [[-4.6, -1.7, 0.2], [-5.1, -2.0, 1.4], [-4.3, -2.3, 2.2], [-5.6, -1.5, 0.7]]:
		var p := g(hb[0], hb[1])
		cyl(0.12, 0.2, p + Vector3(0, 0.11, 0), "E2C46A", 18, -1.0, Basis(Vector3.UP, hb[2]) * Basis(Vector3.BACK, PI / 2.0))


func _sheep_field() -> void:
	for s in [[3.7, -3.0, 0.3], [4.2, -3.5, 2.0], [4.9, -3.1, 1.0], [4.5, -4.3, 4.0], [5.3, -4.0, 2.6], [3.9, -4.6, 5.2], [5.6, -3.4, 0.8]]:
		_sheep(g(s[0], s[1]), s[2])


func _sheep(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.26, 0.17, 0.17), p + Vector3(0, 0.15, 0), "F4F1E8", 14, r)
	sph(Vector3(0.09, 0.1, 0.085), p + fwd * 0.15 + Vector3(0, 0.19, 0), "3B3533", 12, r)
	for lx in [-0.07, 0.07]:
		for lz in [-0.045, 0.045]:
			cyl(0.012, 0.1, p + r * Vector3(lx, 0.05, lz), "3B3533", 6)


func _turbine(at: Vector3) -> void:
	var p := g(at.x, at.z) - Vector3(0, 0.05, 0)
	cyl(0.05, 2.4, p + Vector3(0, 1.2, 0), "F4F5F2", 14, 0.03)
	box(Vector3(0.12, 0.1, 0.24), p + Vector3(0, 2.42, 0), "F4F5F2")
	var rotor := Node3D.new()
	rotor.position = p + Vector3(0, 2.42, 0.14)
	m.add_child(rotor)
	var hub := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.06
	hm.height = 0.12
	hub.mesh = hm
	hub.material_override = m._mat("F4F5F2")
	rotor.add_child(hub)
	for k in 3:
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, 1.0, 0.015)
		blade.mesh = bm
		blade.material_override = m._mat("F4F5F2")
		var b := Basis(Vector3.BACK, TAU * k / 3.0)
		blade.transform = Transform3D(b, b * Vector3(0, 0.5, 0))
		rotor.add_child(blade)
	var tw := rotor.create_tween().set_loops()
	tw.tween_property(rotor, "rotation:z", -TAU, 7.0).as_relative()


# ---------------------------------------------------------------- river

func _river_details() -> void:
	# Rowing boat tied up by the right bank.
	var bp := Vector3(water_edge(1.0, 1.45) - 0.24, WATER_Y, 1.45)
	var yaw := Basis(Vector3.UP, 0.25)
	sph(Vector3(0.48, 0.16, 0.19), bp + Vector3(0, 0.01, 0), "8B5A3A", 18, yaw)
	sph(Vector3(0.42, 0.06, 0.15), bp + Vector3(0, 0.07, 0), "C29A6B", 16, yaw)
	m._box(Vector3(0.04, 0.012, 0.15), Transform3D(yaw, bp + Vector3(0, 0.085, 0)), "8B5A3A")
	var stake := g(edge(1.0, 1.3) - 0.3, 1.3)
	cyl(0.018, 0.2, stake + Vector3(0, 0.08, 0), "7A5A3E", 8)
	beam(bp + yaw * Vector3(0.22, 0.07, 0), stake + Vector3(0, 0.14, 0), 0.004, "D9CBA3", 4)
	# Lily pads, some flowering, in the calm water by the banks.
	for lp in [[-1.15, -2.0, 1], [-1.05, -2.3, 0], [-1.2, -2.5, 0], [1.15, 0.9, 1], [1.05, 1.15, 0], [-1.1, 1.5, 0], [1.2, -3.2, 1]]:
		var p := Vector3(water_edge(lp[0], lp[1]) - signf(lp[0]) * (absf(lp[0]) - 1.0) - signf(lp[0]) * 0.08, WATER_Y + 0.012, lp[1])
		cyl(0.05, 0.006, p, "5E9E48", 14)
		if lp[2] == 1:
			sph(Vector3(0.035, 0.025, 0.035), p + Vector3(0.01, 0.012, 0), "F3A6C4", 10)
	# Rocks standing in the river.
	for r in [[-0.55, -2.7, 0.22], [0.5, -4.6, 0.3], [-0.2, -7.0, 0.36], [0.75, 1.9, 0.16], [-0.9, -0.9, 0.12]]:
		sph(Vector3(r[2] * 1.3, r[2] * 0.7, r[2]), Vector3(r[0], WATER_Y, r[1]), "9EA3A6", 16)


# ---------------------------------------------------------------- plants

func tree(p: Vector3, s: float) -> void:
	var leaf: String = LEAVES[rng.randi() % LEAVES.size()]
	var leaf2: String = LEAVES[rng.randi() % LEAVES.size()]
	cyl(0.045 * s, 0.45 * s, p + Vector3(0, 0.225 * s, 0), "6B4A33", 10, 0.028 * s)
	sph(Vector3.ONE * 0.44 * s, p + Vector3(0, 0.55 * s, 0), leaf)
	sph(Vector3.ONE * 0.32 * s, p + Vector3(0.14 * s, 0.44 * s, 0.07 * s), leaf2)
	sph(Vector3.ONE * 0.3 * s, p + Vector3(-0.13 * s, 0.47 * s, -0.06 * s), leaf2)
	sph(Vector3.ONE * 0.26 * s, p + Vector3(0.02 * s, 0.76 * s, 0.02 * s), leaf)


func pine(p: Vector3, s: float) -> void:
	cyl(0.035 * s, 0.25 * s, p + Vector3(0, 0.125 * s, 0), "6B4A33", 8)
	for j in 3:
		var r := (0.24 - 0.05 * j) * s
		var y := (0.22 + 0.18 * j) * s
		cyl(r, 0.32 * s, p + Vector3(0, y + 0.16 * s, 0), "2E7A55" if j % 2 == 0 else "36895E", 18, 0.0)


func birch(p: Vector3, s: float) -> void:
	cyl(0.03 * s, 0.6 * s, p + Vector3(0, 0.3 * s, 0), "EDEBE4", 10, 0.022 * s)
	for k in 3:
		box(Vector3(0.062 * s, 0.015 * s, 0.062 * s), p + Vector3(0, (0.12 + 0.15 * k) * s, 0), "3B3533", 0.0, false)
	sph(Vector3(0.3, 0.42, 0.3) * s, p + Vector3(0, 0.72 * s, 0), "9CCB5A")
	sph(Vector3(0.22, 0.3, 0.22) * s, p + Vector3(0.1 * s, 0.6 * s, 0.05 * s), "8EC24E")


func bush(p: Vector3, s: float) -> void:
	sph(Vector3(0.24, 0.18, 0.22) * s, p + Vector3(0, 0.07 * s, 0), "5A9F3F")
	sph(Vector3(0.18, 0.14, 0.17) * s, p + Vector3(0.12 * s, 0.05 * s, 0.05 * s), "6DB34A")
	sph(Vector3(0.15, 0.12, 0.15) * s, p + Vector3(-0.1 * s, 0.05 * s, -0.03 * s), "4F9A3C")


func rock(p: Vector3, s: float) -> void:
	var yaw := Basis(Vector3.UP, rng.randf() * TAU)
	sph(Vector3(0.3, 0.17, 0.23) * s, p + Vector3(0, 0.03 * s, 0), "9EA3A6", 14, yaw)
	sph(Vector3(0.16, 0.1, 0.14) * s, p + yaw * Vector3(0.14 * s, 0.01, 0.06 * s), "8C9194", 12, yaw)


func flowers(p: Vector3, s: float) -> void:
	var cols := ["F4D35E", "FFFFFF", "F08CB0", "B58CE0"]
	var col: String = cols[rng.randi() % cols.size()]
	for k in 7:
		var off := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.09, 0.09)) * s
		sph(Vector3.ONE * 0.035 * s, p + off + Vector3(0, 0.025, 0), col, 8)
	sph(Vector3(0.2, 0.05, 0.16) * s, p + Vector3(0, 0.0, 0), "5FA440", 10)


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	tree(g(-2.35, -1.35), 1.05)
	bush(g(-1.85, -0.95), 0.9)
	flowers(g(-2.05, -1.25), 1.0)
	pine(g(2.45, -1.5), 1.1)
	birch(g(3.0, -1.15), 1.0)
	rock(g(1.9, -0.95), 0.9)
	flowers(g(2.25, -0.95), 0.9)
	rock(g(-2.1, 0.95), 0.8)
	flowers(g(-2.5, 1.2), 1.0)
	bush(g(2.3, 1.05), 0.8)
	flowers(g(1.95, 1.4), 0.9)
	# Picnic table on the right bank in front.
	var pt := g(3.0, 1.6)
	box(Vector3(0.36, 0.025, 0.2), pt + Vector3(0, 0.16, 0), "A07D58", 0.3)
	for dz in [-0.16, 0.16]:
		box(Vector3(0.36, 0.02, 0.07), pt + Basis(Vector3.UP, 0.3) * Vector3(0, 0.09, dz), "A07D58", 0.3)
	for dx in [-0.13, 0.13]:
		box(Vector3(0.025, 0.16, 0.36), pt + Basis(Vector3.UP, 0.3) * Vector3(dx, 0.075, 0), "8B6A48", 0.3)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	if absf(z) < 0.95 or absf(xs) < edge(xs, z) + 0.3:
		return true
	for zone in [[-3.7, -3.4, 1.1], [-5.2, -5.2, 1.3], [-4.9, -1.9, 0.8], [4.6, -3.8, 1.25], [-1.4, -9.6, 0.5], [3.0, 1.6, 0.4]]:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	# Path from the farmhouse to the road.
	if xs < -3.0 and xs > -4.0 and z > -3.0 and z < 0.0:
		return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 210 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.25)
		var k := rng.randf()
		if z > 0.9:
			# In front of the bridge: keep it low near the river.
			if absf(xs) < 2.9:
				k = maxf(k, 0.62)
			s *= 0.85
		if k < 0.36:
			tree(p, s)
		elif k < 0.5:
			pine(p, s)
		elif k < 0.6:
			birch(p, s)
		elif k < 0.75:
			bush(p, s)
		elif k < 0.85:
			rock(p, s * 0.9)
		else:
			flowers(p, s)
		placed += 1


func _far_hills() -> void:
	for hl in [[-6.5, -16.5, 6.0, 2.2], [0.5, -18.0, 7.0, 2.8], [7.0, -16.0, 5.5, 2.0], [-12.0, -13.0, 5.0, 1.8], [12.0, -13.0, 5.0, 1.8]]:
		sph(Vector3(hl[2], hl[3], hl[2] * 0.7), Vector3(hl[0], 0.3, hl[1]), "7FB257", 24)
		for k in 6:
			var a := rng.randf_range(-0.8, 0.8)
			var tp := Vector3(hl[0] + sin(a) * hl[2] * 0.35, 0.3 + cos(a) * hl[3] * 0.42, hl[1] + hl[2] * 0.2)
			sph(Vector3.ONE * 0.45, tp, "4F9A3C", 10)


# ---------------------------------------------------------------- second pass

## Low things in front of the bridge, so the near banks are not bare.
func _foreground() -> void:
	var placed := 0
	var tries := 0
	while placed < 40 and tries < 800:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(0.9, 3.8)
		var xs := side * rng.randf_range(edge(side, z) + 0.2, 3.6)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var k := rng.randf()
		if absf(xs) > 3.0 and k < 0.3:
			tree(p, rng.randf_range(0.8, 1.1))
		elif k < 0.55:
			flowers(p, rng.randf_range(0.8, 1.2))
		elif k < 0.8:
			bush(p, rng.randf_range(0.7, 1.0))
		else:
			rock(p, rng.randf_range(0.6, 0.9))
		placed += 1


## Reeds along the water's edge, ducks, and a small wooden jetty.
func _shore() -> void:
	for side in [-1.0, 1.0]:
		var z := -9.0
		while z < 4.8:
			if absf(z) > 0.7 and rng.randf() < 0.55:
				var we := water_edge(side, z)
				reeds(Vector3(we + side * rng.randf_range(-0.04, 0.03), WATER_Y - 0.02, z), rng.randf_range(0.8, 1.2))
			z += rng.randf_range(0.35, 0.8)
	# Ducks.
	for d in [[-0.5, 2.2, 0.4], [-0.3, 2.45, 0.1], [-0.65, 2.55, 0.7], [0.4, -3.3, 2.8]]:
		var p := Vector3(d[0], WATER_Y + 0.01, d[1])
		var r := Basis(Vector3.UP, d[2])
		sph(Vector3(0.11, 0.07, 0.07), p + Vector3(0, 0.02, 0), "F4F1E8", 12, r)
		sph(Vector3.ONE * 0.05, p + r * Vector3(0.05, 0.07, 0), "2F7A4C", 10)
		sph(Vector3(0.03, 0.012, 0.02), p + r * Vector3(0.085, 0.065, 0), "F2A33A", 8, r)
	# Jetty on the left bank, in front of the bridge.
	var jz := 2.0
	var land := water_edge(-1.0, jz) - 0.25
	var jx := land + 0.12
	var top := WATER_Y + 0.1
	box(Vector3(0.7, 0.02, 0.24), Vector3(jx + 0.3, top, jz), "A07D58")
	for k in 6:
		box(Vector3(0.004, 0.022, 0.24), Vector3(jx + 0.01 + k * 0.11, top + 0.001, jz), "7A5A3E", 0.0, false)
	for px in [0.03, 0.6]:
		for pz in [-0.1, 0.1]:
			cyl(0.016, 0.22, Vector3(jx + px, top - 0.08, jz + pz), "7A5A3E", 8)


func reeds(p: Vector3, s: float) -> void:
	for k in 5:
		var off := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
		var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.2))
		var rl := rng.randf_range(0.18, 0.3) * s
		var base := p + off
		m._cyl(0.006, rl, Transform3D(lean, base + lean * Vector3(0, rl / 2.0, 0)), "6E9A3E", 5)
		if k % 2 == 0:
			m._cyl(0.013, 0.05, Transform3D(lean, base + lean * Vector3(0, rl - 0.02, 0)), "7A5230", 8)
