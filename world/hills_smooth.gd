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
var fence_rails := true       # post-and-rail fence behind the road
var phone_poles := true       # telephone poles behind the road
var signpost_labels := ["Hill Farm", "River"]
## The gap, for building the valley around a level's bridge (world/level_view.gd).
## half: half the span (the road ends at -half and half); water_y, bed_y: the
## water and the river bed. flush: the abutments' faces stand at the road ends
## and go straight down to the bed, as the simulation's rock banks do, and the
## soft banks keep out of the bridge's path; otherwise the world picture's
## abutments, the bridge resting on seats.
var half := 1.5
var water_y := WATER_Y
var bed_y := -0.62
var flush := false
var no_water := false         # the caller draws the water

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
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_piers()
	_farm()
	_sheep_field()
	_turbine(Vector3(-1.4, 0, -9.6))
	_river_details()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()


## The river round its bend, past where the reflecting water (a flat
## rectangle along the straight part) reaches: a plain strip along the
## river's centre line, a little under that water, hidden by the banks at its
## edges. Not in the reflection (layer 2, as the water).
func _bend_water() -> void:
	if bend == 0.0:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := water_y - 0.004
	var w := half + 0.1
	var z := -4.0
	while z > -21.0:
		var z2 := z - 0.5
		var a := Vector3(centre(z) - w * _stretch(z), y, z)
		var b := Vector3(centre(z) + w * _stretch(z), y, z)
		var c := Vector3(centre(z2) + w * _stretch(z2), y, z2)
		var d := Vector3(centre(z2) - w * _stretch(z2), y, z2)
		for v in [a, c, b, a, d, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		z = z2
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m._mat(water_args()[2].to_html(false))
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mi)


## How much wider than across the river a line along x is, where it bends.
func _stretch(z: float) -> float:
	var slope := 2.0 * bend * maxf(0.0, -BEND_FROM - z)
	return sqrt(1.0 + slope * slope)


## A rock standing in the river for each pier.
func _piers() -> void:
	for p: Dictionary in piers:
		_rock_stack(p.x, p.top, p.hw)


## A rock under a pier anchor. Across the bridge (|z| < STACK_CORE) it stays
## inside the simulation's outline (a flat top 0.8 hw either side, sides near
## straight down): a rounded hump whose crest is the anchor, at the outline's
## top; a skirt of fallen rock at the waterline. Up- and downstream it falls
## to the water in ledges, a little wider.
const STACK_CORE := 0.42


func _rock_stack(cx: float, top: float, hw: float) -> void:
	var a0 := 0.8 * hw
	var xs := [-a0 - 0.004, -a0, a0, a0 + 0.004]
	var x := -0.66
	while x <= 0.661:
		if absf(absf(x) - a0) > 0.012:
			xs.append(x)
		x += 0.04
	xs.sort()
	var zs := []
	var z := -1.9
	while z <= 1.21:
		zs.append(z)
		z += 0.06
	for e in [-STACK_CORE, STACK_CORE]:
		zs.append(e)
	zs.sort()
	var grid := []
	for zz: float in zs:
		var row := []
		for xx: float in xs:
			row.append(Vector3(cx + xx, _stack_h(xx, zz, top, a0), zz))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := RandomNumberGenerator.new()
	shade.seed = 31
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < water_y - 0.04:
				continue
			_rock_tri(st, a, b, c, top, shade)
			_rock_tri(st, a, c, d, top, shade)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	m.add_child(mi)


func _stack_h(xx: float, z: float, top: float, a0: float) -> float:
	var core := absf(z) <= STACK_CORE + 0.001
	var n := noise.get_noise_2d(xx * 6.0 + 40.0, z * 6.0)
	# Rounded, never above the anchor; bumpy away from it.
	var crown := top - 1.8 * xx * xx - 0.35 * z * z - 0.035 * absf(n) * smoothstep(0.0, 0.12, absf(xx) + absf(z))
	if z < -0.35:
		crown -= snappedf((-0.35 - z) * 0.8, 0.09)
	elif z > 0.35:
		crown -= (z - 0.35) * 1.5
	var a := a0
	if not core:
		a = a0 + 0.14 * smoothstep(0.42, 1.0, -z) + 0.05 * n
	var dx := absf(xx) - a
	var y := crown
	if dx > 0.0:
		y = crown - dx * (30.0 if core else 4.0)
	# Fallen rock at the waterline, where the rock stands out of the water.
	y = maxf(y, minf(crown, water_y + 0.05 - maxf(0.0, dx - 0.04) * 1.3 + 0.03 * n))
	return maxf(y, water_y - 0.2)


## One face of a rock: grey, darker and wet near the water, moss on flat tops.
func _rock_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, top: float, shade: RandomNumberGenerator) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return
	n = n.normalized()
	if n.y < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var mid := (a + b + c) / 3.0
	var col := Color(["8F9390", "A3A6A2", "8A8E8B", "9A9C96"][shade.randi() % 4])
	# A low rock is wet only in a band at the water, dry and lichened on top.
	var above := top - water_y
	if mid.y < water_y + minf(0.12, above * 0.3):
		col = col.lerp(Color("5E625F"), 0.55)
	if n.y > 0.85 and mid.y > water_y + minf(0.15, above * 0.6):
		col = col.lerp(Color("7E9A5A") if mid.y > top - 0.03 else Color("A4A48C"), 0.7)
	var k := 1.0 + shade.randf_range(-0.04, 0.04)
	col = Color(col.r * k, col.g * k, col.b * k)
	for v in [a, c, b]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(v)


## The water's size, place and colour, for the model's _water.
func water_args() -> Array:
	return [Vector3(2.0 * half + 1.8, 0.02, 27.4), Vector3(0, water_y - 0.01, -8.4), Color("4FAFCB")]


# ---------------------------------------------------------------- ground

## Where the top of the bank is, as a distance from the centre line. It is
## `half` at the bridge, where the deck rests on it, and wanders further away.
func edge(xs: float, z: float) -> float:
	var phase := 1.3 if xs > 0.0 else 4.1
	return half + 0.38 * sin(z * 0.42 + phase) * smoothstep(1.0, 3.5, absf(z))


## Distance across from the top of the bank: `half` at the edge, less over the water.
func across(xs: float, z: float) -> float:
	return absf(xs) - (edge(xs, z) - half)


## Height of the ground at (xs, z); xs keeps its sign so the two banks differ.
## With close_valley a hill rises across the far end of the valley.
func h(xs: float, z: float) -> float:
	var d := _rx(xs, z)
	return _lifted(d, maxf(_h_open(d, z), _closing(d, z)))


## How much higher the right bank's road is than the left's (a scenario whose
## road climbs across the gap). The ground there is raised: fully from road
## height up, less and less down the bank, not at all at the water.
var lift := 0.0


## The road's height on the side of xs.
func top_at(xs: float) -> float:
	return TOP + (lift if xs > 0.0 else 0.0)


func _lifted(d: float, y: float) -> float:
	# Eased across the river's middle, where a hill may span it.
	var side := smoothstep(-0.3, 0.3, d)
	if lift == 0.0 or side <= 0.0:
		return y
	return y + lift * side * clampf((y - water_y) / (TOP - water_y), 0.0, 1.0)


## The hill across the far end of the valley (see close_valley), or -INF. In
## river coordinates (see _rx). With a bend the river cuts through it.
func _closing(xs: float, z: float) -> float:
	if not close_valley:
		return -INF
	var c := smoothstep(-7.0, -12.0, z)
	if c <= 0.0:
		return -INF
	var n := noise.get_noise_2d(xs * 0.35 + 30.0, z * 0.35)
	var land := 1.0
	if bend != 0.0:
		land = smoothstep(half - 0.2, half + 1.2, across(xs, z))
	# Where the river cuts through, the hill slopes down into its channel (it
	# used to stand at road height there: a flat wall across the river).
	return lerpf(bed_y - 0.2, TOP + c * c * (4.2 + 1.0 * n), land)


## How sharply the river turns upstream of the bridge (0: straight; positive
## turns to +x). Its centre line leaves x 0 from z = -BEND_FROM on.
var bend := 0.0
const BEND_FROM := 4.0


## The river's centre line at z.
func centre(z: float) -> float:
	var t := maxf(0.0, -BEND_FROM - z)
	return bend * t * t


## (xs, z) in river coordinates: the signed distance across from the centre
## line, square to the river, so the straight river's shapes follow the bend.
func _rx(xs: float, z: float) -> float:
	if bend == 0.0:
		return xs
	var t := maxf(0.0, -BEND_FROM - z)
	var slope := 2.0 * bend * t
	return (xs - centre(z)) / sqrt(1.0 + slope * slope)


## The 3D cards look straight up the river: without the hill at the far end
## the valley opened onto the hazy sky, a bright gap with hard hill edges.
var close_valley := false


## Rocks standing in the river, in model units: {x, top (y), hw (half the
## foot's width)}, from the scenario's piers.
var piers := []


func _h_open(xs: float, z: float) -> float:
	var x := across(xs, z)
	if x < half:
		# A soft grassy bank sloping down from the edge to below the water.
		# Flush: by the bridge the bank drops straight down at the abutment.
		var w := 0.78
		if flush:
			w = lerpf(0.004, 0.78, smoothstep(0.5, 1.3, absf(z)))
		var t := smoothstep(half - w, half, x)
		t = t * t * (2.0 - t)
		return lerpf(bed_y, _ground(signf(xs) * edge(xs, z), z), t)
	return _ground(xs, z)


## The x where the bank meets the water, on the side of xs.
func water_edge(xs: float, z: float) -> float:
	if bend != 0.0:
		var t := maxf(0.0, -BEND_FROM - z)
		var slope := 2.0 * bend * t
		return centre(z) + _straight_water_edge(xs, z) * sqrt(1.0 + slope * slope)
	return _straight_water_edge(xs, z)


func _straight_water_edge(xs: float, z: float) -> float:
	if flush:
		return signf(xs) * (edge(xs, z) - 0.52 * smoothstep(0.5, 1.3, absf(z)))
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
	xs = _rx(xs, z)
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
	var a := across(xs, z) - half + 1.5
	# The closing hill is grass where it stands above the river's banks.
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := PEBBLE.lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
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
	# Cut into squares when joined (LevelView._merge_static).
	mi.set_meta("terrain", true)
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
		var cx: float = side * (half + 3.85)
		var top := top_at(side)
		box(Vector3(7.7, 0.012, 0.5), Vector3(cx, top - 0.002, 0), "5F6469", 0.0, false)
		# Soft verges either side of the asphalt.
		box(Vector3(7.7, 0.008, 0.06), Vector3(cx, top - 0.004, 0.28), "B8B29A", 0.0, false)
		box(Vector3(7.7, 0.008, 0.06), Vector3(cx, top - 0.004, -0.28), "B8B29A", 0.0, false)
		for z in [-0.215, 0.215]:
			box(Vector3(7.7, 0.003, 0.018), Vector3(cx, top + 0.005, z), "F2F2EC", 0.0, false)
		var dx := half + 0.25
		while dx < 9.0:
			box(Vector3(0.18, 0.003, 0.018), Vector3(side * dx, top + 0.005, 0), "F2F2EC", 0.0, false)
			dx += 0.4


func _roadside() -> void:
	# The roadside things near the bridge were placed for a gap of half 1.5:
	# they keep their distances from the gap's edge, whatever its width.
	var o := half - 1.5
	for side in [-1.0, 1.0]:
		# Guard rails leading onto the bridge: a W-beam on posts, flared away
		# from the road and down into the ground at the far end.
		for z in [-0.31, 0.31]:
			var px := 1.72 + o
			while px < 2.6 + o:
				box(Vector3(0.025, 0.1, 0.025), g(side * px, z) + Vector3(0, 0.05, 0), "8A9196")
				px += 0.25
			var x0: float = (1.64 if _abutment_kind() != "concrete" else 1.58) + o
			var x1 := 2.62 + o
			var rail_mid := Vector3(side * (x0 + x1) / 2.0, top_at(side) + 0.08, z)
			box(Vector3(x1 - x0, 0.013, 0.014), rail_mid + Vector3(0, 0.011, 0), "C3C8CC")
			box(Vector3(x1 - x0, 0.013, 0.014), rail_mid - Vector3(0, 0.011, 0), "C3C8CC")
			box(Vector3(x1 - x0, 0.01, 0.01), rail_mid, "99A0A6")
			var a := Vector3(side * x1, top_at(side) + 0.08, z)
			var b := g(side * (2.95 + o), z * 1.25) + Vector3(0, 0.02, 0)
			var d := b - a
			var basis := Basis(d.normalized(), Vector3.UP.cross(d).cross(d).normalized() * -1.0, Vector3.ZERO)
			basis.z = basis.x.cross(basis.y).normalized()
			m._box(Vector3(d.length(), 0.034, 0.014), Transform3D(basis, (a + b) / 2.0), "C3C8CC")
			cyl(0.022, 0.04, b + Vector3(0, 0.01, 0), "C3C8CC", 8)
		# White marker posts along the road.
		var px2 := 2.9 + o
		while px2 < 8.8:
			for z in [-0.34, 0.34]:
				var p := g(side * px2, z)
				box(Vector3(0.022, 0.13, 0.022), p + Vector3(0, 0.065, 0), "F4F4EE")
				box(Vector3(0.024, 0.025, 0.024), p + Vector3(0, 0.11, 0), "E04A2E" if z < 0 else "F2A33A", 0.0, false)
			px2 += 0.9
		# Wooden post-and-rail fence behind the road.
		var fx := 2.9 if fence_rails else 99.0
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
		for tx in ([3.1, 5.3, 7.5] if phone_poles else []):
			var p := g(side * tx, -0.85)
			cyl(0.022, 1.15, p + Vector3(0, 0.575, 0), "7A5A3E", 8)
			box(Vector3(0.03, 0.025, 0.32), p + Vector3(0, 1.08, 0), "7A5A3E")
			tops.append(p + Vector3(0, 1.08, 0))
		for i in tops.size() - 1:
			for dz in [-0.13, 0.13]:
				beam(tops[i] + Vector3(0, 0.02, dz), tops[i + 1] + Vector3(0, 0.02, dz), 0.004, "3A3F44", 4)

	# Weight limit sign before the bridge, for traffic from the left.
	_round_sign(Vector3(1.98 + o, 0, 0.47), Vector3(0.3, 0, 0.95), "5t")
	# Narrow bridge warning on the far side.
	_triangle_sign(Vector3(-2.2 - o, 0, -0.47), Vector3(-0.2, 0, 0.98))
	# A wooden signpost at the left with two arrow boards.
	var sp := g(-2.62 - o, -0.8)
	box(Vector3(0.035, 0.74, 0.035), sp + Vector3(0, 0.37, 0), "8B6A48")
	box(Vector3(0.045, 0.02, 0.045), sp + Vector3(0, 0.75, 0), "7A5A3E")
	var boards := [[signpost_labels[0], 0.64, -1.0, 0.42], [signpost_labels[1], 0.53, 1.0, 0.36]]
	for bd in boards:
		var length: float = bd[3]
		var dir: float = bd[2]
		var hh := 0.04
		var pts := [Vector2(-length / 2.0, -hh), Vector2(length / 2.0 - 0.05, -hh), Vector2(length / 2.0, 0), Vector2(length / 2.0 - 0.05, hh), Vector2(-length / 2.0, hh)]
		var bb := Basis(Vector3.UP, 0.0 if dir > 0.0 else PI)
		var cpos := sp + Vector3(dir * (length / 2.0 - 0.03), bd[1], 0.03)
		prism(pts, 0.016, Transform3D(bb, cpos), "F4F1E8")
		var inner := []
		for v in pts:
			inner.append(v * Vector2(0.94, 0.72))
		prism(inner, 0.004, Transform3D(bb, cpos + Vector3(0, 0, 0.009)), "2F7A4C")
		prism(inner, 0.004, Transform3D(bb, cpos - Vector3(0, 0, 0.009)), "2F7A4C")
		label(bd[0], cpos + Vector3(-dir * 0.015, 0, 0.0115), Vector3.BACK, 34, Color.WHITE)


## A basis whose local Z points along `facing` (flattened) and Y stays up.
func upright_basis(facing: Vector3) -> Basis:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	return Basis(Vector3.UP.cross(f), Vector3.UP, f)


## Grey sign post with a cap, standing behind a sign face at `top`.
func _sign_post(base: Vector3, top: float) -> void:
	cyl(0.013, top, base + Vector3(0, top / 2.0, 0), "8A9196", 10)
	cyl(0.015, 0.012, base + Vector3(0, top + 0.006, 0), "6F767B", 10)


func _round_sign(at: Vector3, facing: Vector3, text: String) -> void:
	var base := g(at.x, at.z)
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := upright_basis(f)
	var c := base + Vector3(0, 0.5, 0) + f * 0.02
	_sign_post(base, 0.54)
	var disc := b * Basis(Vector3.RIGHT, PI / 2.0)
	cyl(0.1, 0.01, c, "9AA0A5", 28, -1.0, disc)
	cyl(0.1, 0.006, c + f * 0.007, "D23C2E", 28, -1.0, disc)
	cyl(0.074, 0.006, c + f * 0.009, "FAFAF5", 28, -1.0, disc)
	label(text, c + f * 0.0125, f, 60)


func _triangle_sign(at: Vector3, facing: Vector3) -> void:
	var base := g(at.x, at.z)
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := upright_basis(f)
	var c := base + Vector3(0, 0.5, 0) + f * 0.02
	_sign_post(base, 0.52)
	var tri := [Vector2(-0.15, -0.087), Vector2(0.15, -0.087), Vector2(0, 0.173)]
	prism(tri, 0.008, Transform3D(b, c), "9AA0A5")
	prism(tri, 0.006, Transform3D(b, c + f * 0.006), "D23C2E")
	var inner := []
	for v in tri:
		inner.append(v * 0.68)
	prism(inner, 0.006, Transform3D(b, c + f * 0.008), "FAFAF5")
	# "Road narrows": two edges bending in towards the top.
	var x := b.x
	for sgn in [-1.0, 1.0]:
		var p0: Vector3 = c + f * 0.0115 + x * sgn * 0.042 + Vector3(0, -0.045, 0)
		var p1: Vector3 = c + f * 0.0115 + x * sgn * 0.042 + Vector3(0, -0.005, 0)
		var p2: Vector3 = c + f * 0.0115 + x * sgn * 0.02 + Vector3(0, 0.04, 0)
		beam(p0, p1, 0.006, "1E2326", 6)
		beam(p1, p2, 0.006, "1E2326", 6)


## Extrudes a convex outline (in local XY) along local Z, with flat faces.
func prism(pts: Array, depth: float, xf: Transform3D, key: String, shadow := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := depth / 2.0
	var n := pts.size()
	var mid := Vector2.ZERO
	for p in pts:
		mid += p
	mid /= float(n)
	for i in range(1, n - 1):
		for zz in [hz, -hz]:
			_ptri(st, Vector3(pts[0].x, pts[0].y, zz), Vector3(pts[i].x, pts[i].y, zz), Vector3(pts[i + 1].x, pts[i + 1].y, zz), Vector3(0, 0, signf(zz)))
	for i in n:
		var a: Vector2 = pts[i]
		var e: Vector2 = pts[(i + 1) % n]
		var d := e - a
		var nn := Vector2(d.y, -d.x).normalized()
		if nn.dot((a + e) / 2.0 - mid) < 0.0:
			nn = -nn
		var nv := Vector3(nn.x, nn.y, 0)
		var a0 := Vector3(a.x, a.y, -hz)
		var a1 := Vector3(a.x, a.y, hz)
		var e0 := Vector3(e.x, e.y, -hz)
		var e1 := Vector3(e.x, e.y, hz)
		_ptri(st, a0, e0, e1, nv)
		_ptri(st, a0, e1, a1, nv)
	m._add(st.commit(), xf, key, shadow)


func _ptri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	st.set_normal(n)
	if (b - a).cross(c - a).dot(n) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)


# ---------------------------------------------------------------- farm

## A building with a pitched roof. Returns its frame: origin on the floor
## at the centre, x along the ridge, z out of the front wall.
## floor_y: the floor's height, with no stone base (a building standing in
## water, say); by default the floor sits on the ground and the base follows it.
func gable(at: Vector2, w: float, d: float, wall_h: float, pitch: float, yaw: float, wall: String, roof: String, base_key := "A89F94", floor_y := NAN) -> Transform3D:
	var bs := Basis(Vector3.UP, yaw)
	if not is_nan(floor_y):
		var own := Transform3D(bs, Vector3(at.x, floor_y, at.y))
		_gable_walls(own, w, d, wall_h, pitch, yaw, wall, roof)
		return own
	var ymin := 99.0
	var ymax := -99.0
	for cx in [-0.5, 0.5]:
		for cz in [-0.5, 0.5]:
			var q: Vector3 = Vector3(at.x, 0, at.y) + bs * Vector3(cx * w, 0, cz * d)
			var gy := h(q.x, q.z)
			ymin = minf(ymin, gy)
			ymax = maxf(ymax, gy)
	# Set into the hillside: the uphill walls go into the ground, and the
	# stone base only shows on the downhill side.
	var fl := lerpf(ymin, ymax, 0.45) + 0.03
	var fr := Transform3D(bs, Vector3(at.x, fl, at.y))
	# Stone base down into the slope, walls, then the gable ends.
	var base_h := fl - (ymin - 0.12)
	box(Vector3(w + 0.03, base_h, d + 0.03), fr * Vector3(0, 0.02 - base_h / 2.0, 0), base_key, yaw)
	_gable_walls(fr, w, d, wall_h, pitch, yaw, wall, roof)
	return fr


func _gable_walls(fr: Transform3D, w: float, d: float, wall_h: float, pitch: float, yaw: float, wall: String, roof: String) -> void:
	var bs := fr.basis
	box(Vector3(w, wall_h, d), fr * Vector3(0, wall_h / 2.0, 0), wall, yaw)
	var tri := [Vector2(-d / 2.0, 0), Vector2(d / 2.0, 0), Vector2(0, pitch)]
	prism(tri, w, Transform3D(bs * Basis(Vector3.UP, PI / 2.0), fr * Vector3(0, wall_h, 0)), wall)
	# Two roof slabs with eaves, and a ridge cap.
	var half := d / 2.0
	var slope := Vector2(half, pitch).length()
	for sgn in [-1.0, 1.0]:
		var n := Vector3(0, half, sgn * pitch).normalized()
		var down := Vector3(0, -pitch, sgn * half).normalized()
		var centre := Vector3(0, wall_h + pitch / 2.0, sgn * half / 2.0) + down * 0.05 + n * 0.018
		var rb := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		m._box(Vector3(w + 0.14, 0.036, slope + 0.1), Transform3D(bs * rb, fr * centre), roof)
	box(Vector3(w + 0.15, 0.03, 0.05), fr * Vector3(0, wall_h + pitch + 0.02, 0), roof, yaw)


## A window with a white frame, glass, a sill and optional shutters, on the
## wall whose outward normal (in the building frame) is `nrm`.
func window(fr: Transform3D, at: Vector3, nrm: Vector3, size: Vector2, shutters := "") -> void:
	var yaw := fr.basis.get_euler().y + atan2(nrm.x, nrm.z)
	var side := Vector3(nrm.z, 0, -nrm.x)
	box(Vector3(size.x + 0.03, size.y + 0.03, 0.016), fr * (at + nrm * 0.006), "FAF7F0", yaw, false)
	box(Vector3(size.x, size.y, 0.016), fr * (at + nrm * 0.009), "86B4CF", yaw, false)
	box(Vector3(0.008, size.y, 0.018), fr * (at + nrm * 0.01), "FAF7F0", yaw, false)
	box(Vector3(size.x, 0.008, 0.018), fr * (at + nrm * 0.01), "FAF7F0", yaw, false)
	box(Vector3(size.x + 0.05, 0.014, 0.035), fr * (at + nrm * 0.016 - Vector3(0, size.y / 2.0 + 0.016, 0)), "FAF7F0", yaw)
	if shutters != "":
		for sg in [-1.0, 1.0]:
			box(Vector3(size.x * 0.42, size.y + 0.03, 0.012), fr * (at + nrm * 0.008 + side * sg * (size.x * 0.71 + 0.015)), shutters, yaw, false)


func _farm() -> void:
	# Farmhouse: front faces the road.
	var fr := gable(Vector2(-3.7, -3.4), 0.95, 0.66, 0.46, 0.34, 0.0, "F3EBDD", "B54A35")
	var front := Vector3(0, 0, 1)
	var fz := 0.33
	window(fr, Vector3(-0.29, 0.26, fz), front, Vector2(0.13, 0.13), "3F7A5A")
	window(fr, Vector3(0.29, 0.26, fz), front, Vector2(0.13, 0.13), "3F7A5A")
	window(fr, Vector3(0.475, 0.26, 0.0), Vector3(1, 0, 0), Vector2(0.13, 0.13), "3F7A5A")
	window(fr, Vector3(0.475, 0.6, 0.0), Vector3(1, 0, 0), Vector2(0.09, 0.09))
	# Door with a step and a little porch roof on posts.
	box(Vector3(0.17, 0.3, 0.014), fr * Vector3(0, 0.15, fz + 0.005), "FAF7F0", 0.0, false)
	box(Vector3(0.13, 0.27, 0.016), fr * Vector3(0, 0.135, fz + 0.008), "6E4A2E", 0.0, false)
	sph(Vector3.ONE * 0.014, fr * Vector3(0.04, 0.13, fz + 0.018), "E2C46A", 8)
	box(Vector3(0.28, 0.04, 0.12), fr * Vector3(0, -0.01, fz + 0.06), "B8AFA3")
	for px in [-0.15, 0.15]:
		cyl(0.012, 0.36, fr * Vector3(px, 0.18, fz + 0.17), "FAF7F0", 8)
	m._box(Vector3(0.38, 0.025, 0.22), Transform3D(Basis(Vector3.RIGHT, 0.25), fr * Vector3(0, 0.38, fz + 0.1)), "B54A35")
	# Chimney through the back slope.
	box(Vector3(0.1, 0.3, 0.1), fr * Vector3(-0.28, 0.72, -0.12), "A0715A")
	box(Vector3(0.12, 0.025, 0.12), fr * Vector3(-0.28, 0.875, -0.12), "8A5E4A")
	# Flower boxes under the front windows.
	for wx in [-0.29, 0.29]:
		box(Vector3(0.15, 0.035, 0.04), fr * Vector3(wx, 0.165, fz + 0.03), "8B6A48")
		for k in 4:
			sph(Vector3.ONE * 0.028, fr * Vector3(wx - 0.05 + k * 0.033, 0.19, fz + 0.03), ["E05A7A", "F2C230", "FFFFFF", "E05A7A"][k], 8)
	# Stepping stones from the porch down to the road.
	for i in 9:
		var t := float(i) / 8.0
		var px := lerpf(-3.7, -3.3, t) + 0.04 * sin(t * 6.0)
		var pz := lerpf(-3.4 + 0.5, -0.66, t)
		cyl(0.07, 0.03, g(px, pz) + Vector3(0, 0.002, 0), "D8C79E", 14)
	# Mailbox by the road.
	var mb := g(-3.05, -0.66)
	box(Vector3(0.025, 0.24, 0.025), mb + Vector3(0, 0.12, 0), "6B4A33")
	box(Vector3(0.07, 0.07, 0.11), mb + Vector3(0, 0.26, 0), "D23C2E")
	cyl(0.035, 0.11, mb + Vector3(0, 0.295, 0), "D23C2E", 14, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.008, 0.05, 0.012), mb + Vector3(0.04, 0.3, 0.02), "F2C230")

	# Barn: the gable end with the big doors faces the road.
	var bfr := gable(Vector2(-5.4, -5.2), 1.15, 0.85, 0.6, 0.4, -PI / 2.0, "B23A2E", "5E6468")
	var out := Vector3(1, 0, 0)    # the gable end facing +z in the world
	var ex := 0.575
	box(Vector3(0.016, 0.47, 0.44), bfr * Vector3(ex + 0.006, 0.235, 0), "F4F1E8", -PI / 2.0, false)
	box(Vector3(0.016, 0.43, 0.4), bfr * Vector3(ex + 0.01, 0.215, 0), "8E2A22", -PI / 2.0, false)
	for sz in [-1.0, 1.0]:
		var c0 := Vector3(ex + 0.02, 0.02, sz * 0.19)
		var c1 := Vector3(ex + 0.02, 0.41, sz * 0.01)
		beam(bfr * c0, bfr * c1, 0.01, "F4F1E8", 4)
		beam(bfr * Vector3(ex + 0.02, 0.02, sz * 0.01), bfr * Vector3(ex + 0.02, 0.41, sz * 0.19), 0.01, "F4F1E8", 4)
	box(Vector3(0.016, 0.012, 0.4), bfr * Vector3(ex + 0.02, 0.43, 0), "F4F1E8", -PI / 2.0, false)
	window(bfr, Vector3(ex, 0.78, 0), out, Vector2(0.16, 0.16))
	box(Vector3(0.017, 0.15, 0.15), bfr * Vector3(ex + 0.012, 0.78, 0), "8E2A22", -PI / 2.0, false)
	# White trim on the corners.
	for cz in [-0.425, 0.425]:
		for cx in [-ex, ex]:
			box(Vector3(0.03, 0.6, 0.03), bfr * Vector3(cx, 0.3, cz), "F4F1E8", -PI / 2.0, false)
	# Silo beside it, with bands and a ladder.
	var sb := g(-4.45, -5.55) - Vector3(0, 0.1, 0)
	cyl(0.22, 1.5, sb + Vector3(0, 0.75, 0), "C9CED2", 24)
	for k in 5:
		cyl(0.226, 0.025, sb + Vector3(0, 0.2 + k * 0.28, 0), "AEB4B9", 24)
	sph(Vector3.ONE * 0.45, sb + Vector3(0, 1.5, 0), "B4BBC0", 24)
	for sz in [-0.04, 0.04]:
		box(Vector3(0.01, 1.4, 0.01), sb + Vector3(0.2, 0.75, 0.1 + sz), "8A9196", 0.0, false)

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
	var bp := Vector3(water_edge(1.0, 1.45) - 0.24, water_y, 1.45)
	var yaw := Basis(Vector3.UP, 0.25)
	sph(Vector3(0.48, 0.16, 0.19), bp + Vector3(0, 0.01, 0), "8B5A3A", 18, yaw)
	sph(Vector3(0.42, 0.06, 0.15), bp + Vector3(0, 0.07, 0), "C29A6B", 16, yaw)
	m._box(Vector3(0.04, 0.012, 0.15), Transform3D(yaw, bp + Vector3(0, 0.085, 0)), "8B5A3A")
	var stake := g(edge(1.0, 1.3) - 0.3, 1.3)
	cyl(0.018, 0.2, stake + Vector3(0, 0.08, 0), "7A5A3E", 8)
	beam(bp + yaw * Vector3(0.22, 0.07, 0), stake + Vector3(0, 0.14, 0), 0.004, "D9CBA3", 4)
	# Lily pads, some flowering, in the calm water by the banks.
	for lp in [[-1.15, -2.0, 1], [-1.05, -2.3, 0], [-1.2, -2.5, 0], [1.15, 0.9, 1], [1.05, 1.15, 0], [-1.1, 1.5, 0], [1.2, -3.2, 1]]:
		var p := Vector3(water_edge(lp[0], lp[1]) - signf(lp[0]) * (absf(lp[0]) - 1.0) - signf(lp[0]) * 0.08, water_y + 0.012, lp[1])
		cyl(0.05, 0.006, p, "5E9E48", 14)
		if lp[2] == 1:
			sph(Vector3(0.035, 0.025, 0.035), p + Vector3(0.01, 0.012, 0), "F3A6C4", 10)
	# Rocks standing in the river.
	for r in [[-0.55, -2.7, 0.22], [0.5, -4.6, 0.3], [-0.2, -7.0, 0.36], [0.75, 1.9, 0.16], [-0.9, -0.9, 0.12]]:
		sph(Vector3(r[2] * 1.3, r[2] * 0.7, r[2]), Vector3(centre(r[1]) + r[0] * half / 1.5, water_y, r[1]), "9EA3A6", 16)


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
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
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
				reeds(Vector3(we + side * rng.randf_range(-0.04, 0.03), water_y - 0.02, z), rng.randf_range(0.8, 1.2))
			z += rng.randf_range(0.35, 0.8)
	# Ducks.
	for d in [[-0.5, 2.2, 0.4], [-0.3, 2.45, 0.1], [-0.65, 2.55, 0.7], [0.4, -3.3, 2.8]]:
		var p := Vector3(d[0] * half / 1.5, water_y + 0.01, d[1])
		var r := Basis(Vector3.UP, d[2])
		sph(Vector3(0.11, 0.07, 0.07), p + Vector3(0, 0.02, 0), "F4F1E8", 12, r)
		sph(Vector3.ONE * 0.05, p + r * Vector3(0.05, 0.07, 0), "2F7A4C", 10)
		sph(Vector3(0.03, 0.012, 0.02), p + r * Vector3(0.085, 0.065, 0), "F2A33A", 8, r)
	# Jetty on the left bank, in front of the bridge.
	var jz := 2.0
	var land := water_edge(-1.0, jz) - 0.25
	var jx := land + 0.12
	var top := water_y + 0.1
	var jl := 0.7 * minf(1.0, half / 1.5)
	box(Vector3(jl, 0.02, 0.24), Vector3(jx + jl / 2.0 - 0.05, top, jz), "A07D58")
	for k in roundi(6 * jl / 0.7):
		box(Vector3(0.004, 0.022, 0.24), Vector3(jx + 0.01 + k * 0.11, top + 0.001, jz), "7A5A3E", 0.0, false)
	for px in [0.03, jl - 0.1]:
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


## The abutment each side, matched to the bridge it carries:
##   concrete - plain cast concrete (the stick bridges of the style test)
##   seat     - concrete with a bridge seat, steel bearings and a back wall (steel)
##   stone    - dressed stone with a seat and a timber sill (timber)
##   arch     - full-height dressed stone the arch springs from (brick)
func _abutment_kind() -> String:
	if m._style.get("bridge", "") != "real":
		return "concrete"
	if m._style.get("deck", "") in ["brick", "stone"]:
		return "arch"
	if m._style.get("member", "steel") == "timber":
		return "stone"
	return "seat"


func _abutments() -> void:
	if flush:
		_flush_abutments()
		return
	var kind := _abutment_kind()
	var top := TOP - 0.012
	var bottom := water_y - 0.1
	var seat := -0.075 if kind in ["seat", "stone"] else top
	var mason := kind in ["stone", "arch"]
	var body := "BDB6A6" if mason else "C4C6C2"
	var trim := "CFC8B6" if mason else "A9ACA8"
	for side in [-1.0, 1.0]:
		# Body up to the seat, and a back wall up to the road behind it.
		box(Vector3(0.4, seat - bottom, 0.7), Vector3(side * 1.36, (seat + bottom) / 2.0, 0), body)
		if seat < top:
			box(Vector3(0.06, top - seat, 0.7), Vector3(side * 1.57, (top + seat) / 2.0, 0), body)
			box(Vector3(0.07, 0.02, 0.72), Vector3(side * 1.57, top - 0.005, 0), trim)
		box(Vector3(0.05, 0.03, 0.72), Vector3(side * 1.165, seat - 0.015, 0), trim)
		for z in [-0.36, 0.36]:
			box(Vector3(0.5, top - bottom + 0.03, 0.06), Vector3(side * 1.42, bottom + (top - bottom + 0.03) / 2.0, z), body)
			box(Vector3(0.52, 0.02, 0.08), Vector3(side * 1.42, top + 0.025, z), trim)
		if mason:
			# Stone blocks on the faces the camera sees: the river face and the
			# outer face of the near wing wall.
			_stone_face(Vector3(side * 1.16, bottom, -0.33), Vector3(0, 0, 1), 0.66, seat - bottom - 0.03, Vector3(-side, 0, 0))
			_stone_face(Vector3(side * 1.17, bottom, 0.39), Vector3(side, 0, 0), 0.5, top - bottom + 0.015, Vector3(0, 0, 1))
		# What the bridge sits on: steel bearings, or a timber sill.
		if kind == "seat":
			for z in [-0.2, 0.2]:
				box(Vector3(0.07, 0.012, 0.07), Vector3(side * 1.47, seat + 0.006, z), "3A3F44")
				box(Vector3(0.06, 0.012, 0.06), Vector3(side * 1.47, seat + 0.018, z), "4E5459")
		elif kind == "stone":
			box(Vector3(0.08, 0.03, 0.52), Vector3(side * 1.47, seat + 0.015, 0), "7A5233")


## Concrete abutments whose faces stand at the road ends, from the road
## down to the river bed: what the simulation's rock bank is.
func _flush_abutments() -> void:
	var bottom := bed_y - 0.05
	for side in [-1.0, 1.0]:
		var top := top_at(side) - 0.012
		box(Vector3(0.45, top - bottom, 0.74), Vector3(side * (half + 0.225), (top + bottom) / 2.0, 0), "C4C6C2")
		box(Vector3(0.03, 0.02, 0.76), Vector3(side * (half + 0.015), top - 0.008, 0), "A9ACA8")
		for z in [-0.37, 0.37]:
			# Wing walls holding back the bank, stepping down away from the road.
			box(Vector3(0.6, top - bottom + 0.03, 0.06), Vector3(side * (half + 0.3), bottom + (top - bottom + 0.03) / 2.0, z), "C4C6C2")
			box(Vector3(0.62, 0.02, 0.08), Vector3(side * (half + 0.3), top + 0.025, z), "A9ACA8")
		# Seams in the poured concrete.
		var y := bottom + 0.12
		while y < top - 0.05:
			box(Vector3(0.004, 0.004, 0.74), Vector3(side * (half - 0.001), y, 0), "AEB1AD", 0.0, false)
			y += 0.12


## Coursed stone blocks on a wall face. `origin` is the bottom start corner,
## `along` the direction the courses run, `out` the way the face looks.
func _stone_face(origin: Vector3, along: Vector3, length: float, height: float, out: Vector3) -> void:
	var shades := ["A8A091", "B7AF9F", "9E9687", "C2BAA9", "AFA796"]
	# Own random numbers, so the scenery scattered later is the same
	# whichever abutment is built.
	var srng := RandomNumberGenerator.new()
	srng.seed = hash(origin)
	var course := 0.075
	var rows := maxi(1, roundi(height / course))
	var ch := height / rows
	var yaw := atan2(along.z, along.x) * -1.0
	for r in rows:
		var t := 0.0
		var first := true
		while t < length - 0.01:
			var w := srng.randf_range(0.09, 0.16)
			if first and r % 2 == 1:
				w = srng.randf_range(0.04, 0.08)
			first = false
			var t1 := minf(t + w, length)
			var centre := origin + along * ((t + t1) / 2.0) + Vector3(0, r * ch + ch / 2.0, 0) + out * 0.008
			box(Vector3(t1 - t - 0.008, ch - 0.008, 0.02), centre, shades[srng.randi() % shades.size()], yaw)
			t = t1


## A post at each corner of the bridge where the guard rail meets it:
## a stone pier for brick and timber bridges, a concrete end block for steel.
func _bridge_ends() -> void:
	var kind := _abutment_kind()
	for side in [-1.0, 1.0]:
		for z in [-0.31, 0.31]:
			var p := Vector3(side * (half + 0.1), top_at(side), z)
			if kind in ["stone", "arch"]:
				box(Vector3(0.075, 0.15, 0.075), p + Vector3(0, 0.075, 0), "B7AF9F")
				box(Vector3(0.095, 0.022, 0.095), p + Vector3(0, 0.16, 0), "CFC8B6")
			elif kind == "seat":
				box(Vector3(0.09, 0.13, 0.07), p + Vector3(0, 0.065, 0), "C4C6C2")
				box(Vector3(0.1, 0.015, 0.08), p + Vector3(0, 0.137, 0), "A9ACA8")
