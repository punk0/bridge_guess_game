extends Node3D
## Builds one Workbench bridge model in 3D from joint and piece data.
## For now the model is static (style test). Later the pieces will be
## repositioned every frame from the 2D simulation state.

const HillsSmooth := preload("res://world/hills_smooth.gd")
const MoonSmooth := preload("res://world/moon_smooth.gd")
const HillsFaceted := preload("res://world/hills_faceted.gd")
const Canyon := preload("res://world/canyon.gd")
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
	flat_shapes = false
	_refl_vp = null
	for c in get_children():
		c.queue_free()
	var scene: String = _style.get("scene", "bench")
	match scene:
		"faceted":
			_build_tile(faceted_colors, "canyon")
		"canyon":
			Canyon.new(self).build()
		"hills":
			HillsFaceted.new(self).build()
		"hills_smooth":
			HillsSmooth.new(self).build()
		"moon_smooth":
			MoonSmooth.new(self).build()
		"moon":
			_build_moon_world(moon_colors)
			_build_stars()
		"toyroom":
			_build_toyroom()
		"lab":
			_build_lab()
		_:
			_build_bench()
			_build_blocks()
	var scenery := {}
	for c in get_children():
		scenery[c] = true
	_build_bridge(design(design_key))
	_build_vehicle(_style.get("vehicle", "cart"), Vector3(-1.8, DECK_T / 2.0, 0.0))
	if _style.get("dusk", false):
		_build_dusk_lights()
	if _style.get("paper", false):
		_paperize(scenery)
	elif _style.get("facet_edges", false):
		_paperize(scenery, true)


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
	if _style.get("bridge", "sticks") == "steel":
		_build_steel_bridge(d)
		return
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


# ---- Steel bridge (real-world settings) -----------------------------------
# Painted steel I-beams meeting at bolted gusset plates, a concrete deck on
# floor beams, bracing across the top, and steel rope for cables. Same joints
# and pieces as the stick model, so the simulation can drive either.

const BEAM_H := 0.05        # I-beam depth, in the truss plane
const BEAM_W := 0.044       # flange width, across the truss
const FLANGE_T := 0.011
const WEB_T := 0.009
const PLATE_T := 0.006


func _build_steel_bridge(d: Dictionary) -> void:
	var n: Array = d.n
	var paint: String = _style.get("steel", Color("41708A")).to_html(false)
	var bolt := Color(paint).darkened(0.35).to_html(false)
	var links := {}              # joint -> directions of the pieces that meet there
	var is_deck_joint := {}
	for i in n.size():
		links[i] = []
	for piece in d.b:
		var a := _p(n[piece[0]], 0.0)
		var b := _p(n[piece[1]], 0.0)
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var rot := Basis(Vector3.BACK, atan2(dir.y, dir.x))
		var mid := (a + b) / 2.0
		match piece[2]:
			"d":
				is_deck_joint[piece[0]] = true
				is_deck_joint[piece[1]] = true
				# Concrete slab with a kerb each side, on two bottom chords.
				_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.05), Transform3D(rot, mid), "BDB8AD")
				_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.12), Transform3D(rot, mid + rot * Vector3(0, DECK_T / 2.0, 0)), "6E7276", false)
				for z in [-1.0, 1.0]:
					_box(Vector3(length - 0.008, 0.022, 0.03), Transform3D(rot, mid + rot * Vector3(0, DECK_T / 2.0 + 0.009, 0) + Vector3(0, 0, z * (HALF_W - 0.045))), "D9D4C8")
					_ibeam(length, mid + Vector3(0, -0.012, z * HALF_W), rot, BEAM_H * 1.15, paint)
				links[piece[0]].append(Vector2(dir.x, dir.y))
				links[piece[1]].append(-Vector2(dir.x, dir.y))
			"w":
				for z in [-HALF_W, HALF_W]:
					_ibeam(length, mid + Vector3(0, 0, z), rot, BEAM_H, paint)
				links[piece[0]].append(Vector2(dir.x, dir.y))
				links[piece[1]].append(-Vector2(dir.x, dir.y))
			"s":
				var srot := Basis(Vector3.BACK, atan2(dir.y, dir.x) - PI / 2.0)
				for z in [-HALF_W, HALF_W]:
					_cyl(0.008, length, Transform3D(srot, mid + Vector3(0, 0, z)), "2E3338", 6)
					for end in [a, b]:
						var inward: Vector3 = (mid - end).normalized() * 0.03
						_cyl(0.014, 0.05, Transform3D(srot, end + inward + Vector3(0, 0, z)), bolt, 6)
	# Gusset plates, both faces of each truss, with bolts on the outer face.
	for i in n.size():
		var dirs: Array = links[i]
		if dirs.is_empty():
			continue
		var c := _p(n[i], 0.0)
		var pts := PackedVector2Array()
		var reach := 0.075
		for u: Vector2 in dirs:
			var side := Vector2(-u.y, u.x) * (BEAM_H * 0.5 + 0.006)
			pts.append(u * reach + side)
			pts.append(u * reach - side)
		pts.append(Vector2(0.03, 0.03))
		pts.append(Vector2(-0.03, -0.03))
		pts.append(Vector2(0.03, -0.03))
		pts.append(Vector2(-0.03, 0.03))
		if is_deck_joint.has(i):
			pts.append(Vector2(-0.05, -0.05))
			pts.append(Vector2(0.05, -0.05))
		var hull := Geometry2D.convex_hull(pts)
		for zs in [-1.0, 1.0]:
			var face := BEAM_W / 2.0 + PLATE_T / 2.0
			for f in [-1.0, 1.0]:
				_plate(hull, c + Vector3(0, 0, zs * HALF_W + f * face), paint)
			var outer: float = zs * (HALF_W + BEAM_W / 2.0 + PLATE_T + 0.002)
			var across := Basis(Vector3.RIGHT, PI / 2.0)
			for u: Vector2 in dirs:
				for k in [0.032, 0.058]:
					var q: Vector2 = u * k
					_cyl(0.0065, 0.006, Transform3D(across, c + Vector3(q.x, q.y, outer)), bolt, 6)
		# Bracing across the bridge: floor beams under the deck, struts and
		# crossed rods along the top.
		if is_deck_joint.has(i):
			_box(Vector3(0.032, 0.04, 2.0 * HALF_W), Transform3D(Basis(), c + Vector3(0, -0.035, 0)), paint)
		else:
			_box(Vector3(0.028, 0.034, 2.0 * HALF_W), Transform3D(Basis(), c), paint)
	var tops := []
	for i in n.size():
		if not is_deck_joint.has(i) and not links[i].is_empty():
			tops.append(_p(n[i], 0.0))
	tops.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.x < q.x)
	for k in tops.size() - 1:
		var a: Vector3 = tops[k]
		var b: Vector3 = tops[k + 1]
		if a.distance_to(b) > 0.8:
			continue
		for zz in [[-1.0, 1.0], [1.0, -1.0]]:
			var p0 := a + Vector3(0, 0.012, zz[0] * HALF_W)
			var p1 := b + Vector3(0, 0.012, zz[1] * HALF_W)
			var mid := (p0 + p1) / 2.0
			var dirv := (p1 - p0).normalized()
			var bx := dirv.cross(Vector3.UP).normalized()
			_cyl(0.006, p0.distance_to(p1), Transform3D(Basis(bx, dirv, bx.cross(dirv)), mid), paint, 6)


## An I-beam along local x: two flanges and a web, the web in the truss plane.
func _ibeam(length: float, mid: Vector3, rot: Basis, h: float, key: String) -> void:
	for y in [-1.0, 1.0]:
		_box(Vector3(length, FLANGE_T, BEAM_W), Transform3D(rot, mid + rot * Vector3(0, y * (h - FLANGE_T) / 2.0, 0)), key)
	_box(Vector3(length, h - 2.0 * FLANGE_T, WEB_T), Transform3D(rot, mid), Color(key).darkened(0.12).to_html(false))


## A flat steel plate in the truss plane, from a convex outline around `c`.
func _plate(hull: PackedVector2Array, c: Vector3, key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := hull.size() - 1     # convex_hull repeats the first point at the end
	var hz := PLATE_T / 2.0
	for i in range(1, k - 1):
		for zz in [hz, -hz]:
			var tri := [Vector3(hull[0].x, hull[0].y, zz), Vector3(hull[i].x, hull[i].y, zz), Vector3(hull[i + 1].x, hull[i + 1].y, zz)]
			_plate_tri(st, tri, Vector3(0, 0, signf(zz)))
	for i in k:
		var a := hull[i]
		var e := hull[i + 1]
		var nn := Vector2(e.y - a.y, a.x - e.x).normalized()
		if nn.dot((a + e) / 2.0) < 0.0:
			nn = -nn
		var nv := Vector3(nn.x, nn.y, 0)
		_plate_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, -hz), Vector3(e.x, e.y, hz)], nv)
		_plate_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, hz), Vector3(a.x, a.y, hz)], nv)
	_add(st.commit(), Transform3D(Basis(), c), Color(key).lightened(0.06).to_html(false), true)


func _plate_tri(st: SurfaceTool, tri: Array, n: Vector3) -> void:
	var a: Vector3 = tri[0]
	var b: Vector3 = tri[1]
	var c: Vector3 = tri[2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		b = tri[2]
		c = tri[1]
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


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
	elif key.begins_with("glass:"):
		# See-through glass, tinted by the colour after the prefix.
		m.albedo_color = Color(key.substr(6), 0.4)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.15
		m.metallic_specular = 0.6
		_mats[key] = m
		return m
	elif key.begins_with("glow:"):
		# A light source: shines in its own colour, brighter than white.
		m.albedo_color = Color(key.substr(5))
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 3.5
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


## When true, round shapes are cut down to a few flat faces, each with a
## slightly different shade: the faceted look, for any scene.
var flat_shapes := false
var _flat_cache := {}


func _add(mesh: Mesh, xf: Transform3D, key: String, shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(key)
	if flat_shapes and (mesh is SphereMesh or mesh is CylinderMesh):
		mi.mesh = _flat(mesh)
		mi.material_override = _flat_mat(key)
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A copy of a sphere or cylinder with fewer sides, flat faces and a shade
## per face in its vertex colours. Shared between copies of the same shape.
func _flat(mesh: PrimitiveMesh, cut := true) -> ArrayMesh:
	var id := ""
	if mesh is SphereMesh:
		var sm: SphereMesh = mesh
		if cut:
			sm.radial_segments = clampi(sm.radial_segments, 5, 8)
			sm.rings = clampi(sm.rings, 3, 4)
		id = "s%d,%d" % [sm.radial_segments, sm.rings]
	else:
		var cm: CylinderMesh = mesh
		cm.radial_segments = clampi(cm.radial_segments, 4, 10)
		id = "c%d,%.4f,%.4f,%.4f" % [cm.radial_segments, cm.top_radius, cm.bottom_radius, cm.height]
	if _flat_cache.has(id):
		return _flat_cache[id]
	var arr := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade_rng := RandomNumberGenerator.new()
	shade_rng.seed = hash(id)
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		var n := (b - a).cross(c - a)
		if n.length() < 1e-9:
			continue
		n = n.normalized()
		if n.dot(norms[idx[t]] + norms[idx[t + 1]] + norms[idx[t + 2]]) < 0.0:
			n = -n
		var k := 1.0 + shade_rng.randf_range(-0.05, 0.05)
		var bary := [Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)]
		for q in 3:
			st.set_normal(n)
			st.set_color(Color(k, k, k))
			st.set_uv(bary[q])
			st.add_vertex([a, b, c][q])
	var out := st.commit()
	out.set_meta("bary", true)
	_flat_cache[id] = out
	return out


func _flat_mat(key: String) -> StandardMaterial3D:
	if _mats.has(key + "#flat"):
		return _mats[key + "#flat"]
	var mt: StandardMaterial3D = _mat(key).duplicate()
	mt.vertex_color_use_as_albedo = true
	_mats[key + "#flat"] = mt
	return mt


# ---- Papercraft --------------------------------------------------------
# Every plain material is swapped for one that looks like matte card: a
# fibre grain, and a thin darker line along each face's edges (the folds)
# on meshes whose UVs carry the corners of each triangle.

const PAPER_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex = false;
uniform bool vertex_srgb = false;
uniform float edge = 0.0;
uniform int mode = 0;          // 1: UVs hold triangle corners, 2: a box
uniform float grain_amt = 1.0;
uniform bool light_folds = false;  // mode 1 edges lighter, not darker
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = albedo.rgb;
	if (use_vertex) {
		vec3 v = COLOR.rgb;
		if (vertex_srgb) {
			v = mix(pow((v + vec3(0.055)) / 1.055, vec3(2.4)), v / 12.92, lessThan(v, vec3(0.04045)));
		}
		c *= v;
	}
	vec3 n = abs(wnrm);
	vec2 p = n.y > max(n.x, n.z) ? wpos.xz : (n.x > n.z ? wpos.zy : wpos.xy);
	float coarse = texture(grain, p * 0.7).r;
	float fine = texture(grain, p * 5.0 + vec2(0.37, 0.71)).r;
	c *= mix(1.0, 0.87 + 0.13 * coarse + 0.12 * (fine - 0.5), grain_amt);
	if (mode == 1) {
		float b = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
		float w = fwidth(b) * 1.1;
		float on = 1.0 - smoothstep(0.0, w, b);
		c = light_folds ? mix(c, vec3(1.0), edge * on) : c * (1.0 - edge * on);
	} else if (mode == 2) {
		// Box faces carry 0 to 1 across each face in their UVs. Cut card
		// shows a lighter edge, where the paper's core catches the light.
		vec2 e = min(UV, 1.0 - UV);
		float b = min(e.x, e.y);
		float w = fwidth(b) * 2.6;
		c = mix(c, vec3(1.0), edge * (1.0 - smoothstep(0.0, w, b)));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

## Card edges go on the scenery only, so the bridge stays easy to read.
## With `facets`, the same pass draws no paper grain and gives each facet a
## thin light edge instead, as if every face were bevelled.
func _paperize(scenery: Dictionary, facets := false) -> void:
	var shader := Shader.new()
	shader.code = PAPER_SHADER
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX
	nz.frequency = 0.045
	nz.fractal_octaves = 4
	tex.noise = nz
	var made := {}
	var boxes := {}
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var sm := mi.material_override as StandardMaterial3D
		if sm == null or sm.emission_enabled or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var mode := 0
		if not scenery.has(mi):
			pass
		elif mi.mesh != null and mi.mesh.has_meta("bary"):
			mode = 1
		elif mi.mesh is BoxMesh:
			mode = 2
			mi.mesh = _paper_box((mi.mesh as BoxMesh).size, boxes)
		var id := "%d|%d" % [sm.get_instance_id(), mode]
		if not made.has(id):
			var pm := ShaderMaterial.new()
			pm.shader = shader
			pm.set_shader_parameter("albedo", sm.albedo_color)
			pm.set_shader_parameter("use_vertex", sm.vertex_color_use_as_albedo)
			pm.set_shader_parameter("vertex_srgb", sm.vertex_color_is_srgb)
			pm.set_shader_parameter("mode", mode)
			pm.set_shader_parameter("edge", ([0.0, 0.14, 0.24] if facets else [0.0, 0.12, 0.45])[mode])
			pm.set_shader_parameter("grain_amt", 0.0 if facets else 1.0)
			pm.set_shader_parameter("light_folds", facets)
			pm.set_shader_parameter("grain", tex)
			made[id] = pm
		mi.material_override = made[id]


## A box whose UVs run from 0 to 1 across each face, for the card edges.
func _paper_box(size: Vector3, cache: Dictionary) -> ArrayMesh:
	var id := "%.4f,%.4f,%.4f" % [size.x, size.y, size.z]
	if cache.has(id):
		return cache[id]
	var src := BoxMesh.new()
	src.size = size
	var arr := src.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs := PackedVector2Array()
	uvs.resize(verts.size())
	for i in verts.size():
		var n := norms[i].abs()
		var v := verts[i]
		var a := Vector2(v.y / size.y, v.z / size.z)
		if n.y > 0.5:
			a = Vector2(v.x / size.x, v.z / size.z)
		elif n.z > 0.5:
			a = Vector2(v.x / size.x, v.y / size.y)
		uvs[i] = a + Vector2(0.5, 0.5)
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	cache[id] = out
	return out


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


func _faceted_pine(base: Vector3, s: float, colours := {}) -> void:
	var fc: Dictionary = colours if not colours.is_empty() else faceted_colors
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
	_rng.seed = 21
	var flat := Basis()
	var bright := ["E4572E", "F2B92E", "3E8ED0", "58B368", "9B5DE5", "F28482"]
	var wall := "BFD8DC"
	var white := "FBF6EA"
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Floor: smooth flat planks, each one a slightly different shade.
	var row_w := 0.3
	var z := -9.0
	while z < 6.0:
		var x := -10.0 - _rng.randf_range(0.0, 1.5)
		while x < 10.0:
			var x1 := x + _rng.randf_range(1.3, 2.6)
			var k := 1.0 + _rng.randf_range(-0.07, 0.05)
			var base := Color("D8A565")
			var col := Color(base.r * k, base.g * k, base.b * k)
			var p0 := Vector3(x, BENCH_Y, z)
			var p1 := Vector3(x1, BENCH_Y, z)
			var p2 := Vector3(x1, BENCH_Y, z + row_w)
			var p3 := Vector3(x, BENCH_Y, z + row_w)
			_tri(p0, p1, p2, col, Vector3.UP, 0.0)
			_tri(p0, p2, p3, col, Vector3.UP, 0.0)
			_box(Vector3(0.012, 0.002, row_w), Transform3D(flat, Vector3(x1, BENCH_Y + 0.001, z + row_w / 2.0)), "BE8C50", false, false)
			x = x1
		_box(Vector3(20.0, 0.002, 0.012), Transform3D(flat, Vector3(0, BENCH_Y + 0.001, z)), "BE8C50", false, false)
		z += row_w

	# Back wall with a skirting board, a window and furniture against it.
	_box(Vector3(20.0, 7.0, 0.1), Transform3D(flat, Vector3(0, BENCH_Y + 3.5, -9.05)), wall, false)
	_box(Vector3(20.0, 0.22, 0.05), Transform3D(flat, Vector3(0, BENCH_Y + 0.11, -8.98)), white, false)
	_box(Vector3(2.6, 2.2, 0.06), Transform3D(flat, Vector3(0.6, BENCH_Y + 3.0, -8.98)), white, false)
	for wx in [-0.6, 0.6]:
		_box(Vector3(1.08, 1.96, 0.02), Transform3D(flat, Vector3(0.6 + wx, BENCH_Y + 3.0, -8.94)), "E6F4F8", false, false)
	# Bookshelf.
	var bx := -3.6
	_box(Vector3(2.2, 2.4, 0.5), Transform3D(flat, Vector3(bx, BENCH_Y + 1.2, -8.7)), white)
	for shelf in 3:
		var sy := BENCH_Y + 0.25 + shelf * 0.75
		_box(Vector3(2.0, 0.6, 0.06), Transform3D(flat, Vector3(bx, sy + 0.3, -8.44)), "D9CDB6", false, false)
		var ox := bx - 0.92
		var n := 0
		while ox < bx + 0.8:
			var w := _rng.randf_range(0.09, 0.16)
			var h := _rng.randf_range(0.38, 0.55)
			if _rng.randf() < 0.85:
				_box(Vector3(w, h, 0.1), Transform3D(flat, Vector3(ox + w / 2.0, sy + h / 2.0, -8.4)), bright[(n + shelf * 2) % bright.size()], false, false)
			ox += w + 0.012
			n += 1
	# Toy box with a lid.
	_box(Vector3(1.7, 0.7, 0.9), Transform3D(flat, Vector3(4.3, BENCH_Y + 0.35, -8.2)), "3E8ED0")
	_box(Vector3(1.8, 0.1, 1.0), Transform3D(flat, Vector3(4.3, BENCH_Y + 0.75, -8.2)), "F2B92E")
	# Bed on the far left: frame, mattress and legs.
	_box(Vector3(2.4, 0.3, 4.0), Transform3D(flat, Vector3(-7.6, BENCH_Y + 0.55, -6.6)), white)
	_box(Vector3(2.3, 0.22, 3.9), Transform3D(flat, Vector3(-7.6, BENCH_Y + 0.8, -6.6)), "8ED3DD")
	for lz in [-8.4, -4.8]:
		_box(Vector3(0.14, 0.4, 0.14), Transform3D(flat, Vector3(-6.55, BENCH_Y + 0.2, lz)), white)

	# Rug: the "river" the bridge crosses.
	_box(Vector3(2.7, 0.012, 1.5), Transform3D(flat, Vector3(0, BENCH_Y + 0.006, 0.05)), "5BB8C9", false)
	_box(Vector3(2.4, 0.014, 1.2), Transform3D(flat, Vector3(0, BENCH_Y + 0.007, 0.05)), "8ED3DD", false)
	# A second, round rug further back.
	_cyl(1.5, 0.012, Transform3D(flat, Vector3(2.6, BENCH_Y + 0.006, -4.4)), "F6C9B8", 28)
	_cyl(1.25, 0.014, Transform3D(flat, Vector3(2.6, BENCH_Y + 0.007, -4.4)), "FBE3D6", 28)

	# Block stacks under each end of the bridge.
	var h := (DECK_T / 2.0 - BENCH_Y) / 2.0
	var n := 0
	for side in [-1.0, 1.0]:
		for layer in 2:
			for ix in 2:
				for iz in 2:
					var c := Vector3(side * (1.655 + ix * 0.31), BENCH_Y + h * (layer + 0.5), -0.155 + iz * 0.31)
					_box(Vector3(0.3, h - 0.004, 0.3), Transform3D(flat, c), _shade(bright[(n * 5 + layer) % bright.size()]))
					n += 1
	# Loose blocks and towers: [x, z, size, turn, layers].
	for t in [[-2.55, 0.85, 0.2, 0.5, 1], [2.3, 1.0, 0.2, -0.3, 1], [-3.2, -1.9, 0.26, 0.2, 3], [-2.8, -2.3, 0.26, 0.9, 1],
			[1.2, -2.6, 0.24, 0.4, 2], [-1.0, -5.2, 0.3, 0.1, 4], [-0.6, -5.5, 0.3, 0.7, 2], [5.2, -2.2, 0.26, 0.3, 2], [-4.8, 0.2, 0.24, 1.1, 1]]:
		var sz: float = t[2]
		for layer in int(t[4]):
			var turn: float = t[3] + layer * 0.35
			_box(Vector3.ONE * sz, Transform3D(Basis(Vector3.UP, turn), Vector3(t[0], BENCH_Y + sz * (layer + 0.5), t[1])), _shade(bright[(n + layer) % bright.size()]))
		n += 1
	# Stacking rings.
	for ring in [[-1.9, -2.9, 1.0], [3.9, -0.9, 0.8]]:
		var ring_y := BENCH_Y
		var k := 0
		for r in [0.17, 0.14, 0.11, 0.08]:
			var rr: float = r * ring[2]
			var rh: float = 0.07 * ring[2]
			_cyl(rr, rh, Transform3D(flat, Vector3(ring[0], ring_y + rh / 2.0, ring[1])), bright[k + 1], 14)
			ring_y += rh
			k += 1
		_cyl(0.03 * ring[2], 0.08 * ring[2], Transform3D(flat, Vector3(ring[0], ring_y + 0.04 * ring[2], ring[1])), "F2B92E", 10)

	# Soft, lumpy things are faceted, the way rocks are outdoors.
	# Beanbags and cushions: [x, z, radius, height, colour].
	for t in [[-2.75, -1.25, 0.42, 0.42, "9B5DE5"], [2.0, -4.7, 0.75, 0.7, "F28482"], [-5.2, -3.4, 0.7, 0.62, "58B368"],
			[2.55, -1.2, 0.3, 0.15, "F2B92E"], [-1.3, 1.15, 0.24, 0.12, "F28482"], [0.6, -1.5, 0.26, 0.13, "58B368"],
			[4.4, -5.2, 0.34, 0.16, "3E8ED0"], [-2.2, -6.6, 0.34, 0.16, "E4572E"]]:
		_blob(Vector3(t[0], BENCH_Y, t[1]), t[2], t[3], 7, Color(t[4]), t[2] * 0.09)
	# Balls.
	for t in [[1.55, 1.05, 0.15, "E4572E"], [-0.75, -1.3, 0.2, "3E8ED0"], [0.9, -3.6, 0.28, "F2B92E"], [-4.0, -1.0, 0.18, "F28482"]]:
		_blob(Vector3(t[0], BENCH_Y, t[1]), t[2], t[2] * 2.0, 7, Color(t[3]), 0.006)
	# Teddy bears: [x, z, size, colour].
	for t in [[-0.3, -2.5, 1.1, "B5794A"], [-3.5, -4.0, 1.5, "D9A066"]]:
		_teddy(Vector3(t[0], BENCH_Y, t[1]), t[2], Color(t[3]))
	# A crumpled blanket on the floor.
	var bl := []
	for ix in 8:
		var row := []
		for iz in 7:
			var edge := ix == 0 or iz == 0 or ix == 7 or iz == 6
			var lift := 0.012 if edge else _rng.randf_range(0.04, 0.2)
			var v := Vector3(-0.2 + ix * 0.3, BENCH_Y + lift, -7.6 + iz * 0.28)
			v += Vector3(_rng.randf_range(-0.09, 0.09), 0, _rng.randf_range(-0.09, 0.09))
			row.append(v)
		bl.append(row)
	for ix in 7:
		for iz in 6:
			_tri(bl[ix][iz], bl[ix + 1][iz], bl[ix + 1][iz + 1], Color("9B5DE5"), Vector3.UP, 0.08)
			_tri(bl[ix][iz], bl[ix + 1][iz + 1], bl[ix][iz + 1], Color("9B5DE5"), Vector3.UP, 0.08)
	# Pillow and rumpled duvet on the bed.
	_blob(Vector3(-7.6, BENCH_Y + 0.9, -7.9), 0.6, 0.3, 6, Color(white), 0.05)
	_blob(Vector3(-7.5, BENCH_Y + 0.86, -6.0), 1.25, 0.34, 8, Color("F2B92E"), 0.1)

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


## A colour key a little lighter or darker than `hex`, one of five steps.
func _shade(hex: String) -> String:
	var k := 0.92 + 0.04 * _rng.randi_range(0, 4)
	var c := Color(hex)
	return "#" + Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0)).to_html(false)


## A faceted rounded lump sitting on `base`.
func _blob(base: Vector3, r: float, h: float, sides: int, col: Color, jitter: float) -> void:
	var prof := []
	for k in 5:
		var a := PI * k / 4.0
		prof.append(Vector2(sin(a) * r, (1.0 - cos(a)) * h / 2.0))
	_lathe(base, prof, sides, col, jitter)


## A sitting stuffed bear made of faceted lumps.
func _teddy(base: Vector3, s: float, col: Color) -> void:
	var j := 0.008 * s
	_blob(base, 0.15 * s, 0.3 * s, 6, col, j)
	_blob(base + Vector3(0, 0.25 * s, 0), 0.115 * s, 0.2 * s, 6, col, j)
	var pale := col.lightened(0.35)
	_blob(base + Vector3(0, 0.29 * s, 0.085 * s), 0.05 * s, 0.07 * s, 5, pale, 0.0)
	for side in [-1.0, 1.0]:
		_blob(base + Vector3(side * 0.085 * s, 0.4 * s, 0), 0.045 * s, 0.08 * s, 5, col, 0.0)
		_blob(base + Vector3(side * 0.17 * s, 0.13 * s, 0.03 * s), 0.055 * s, 0.14 * s, 5, col, j)
		_blob(base + Vector3(side * 0.1 * s, 0, 0.16 * s), 0.065 * s, 0.11 * s, 5, col, j)
		_blob(base + Vector3(side * 0.1 * s, 0.03 * s, 0.215 * s), 0.035 * s, 0.05 * s, 5, pale, 0.0)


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

	# Craters near the bridge, where the strip looks. [x, z, radius]
	for c in [[-2.3, -1.2, 0.32], [-2.75, 0.85, 0.26], [-2.0, 0.8, 0.15], [2.7, -1.1, 0.3], [2.5, 0.5, 0.28],
			[2.05, 1.3, 0.17], [-3.6, -2.4, 0.45], [3.9, -2.9, 0.5]]:
		_crater(Vector3(c[0], _moon_h(absf(c[0]), c[1]), c[1]), c[2], fc)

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



## A flat sheet of water that mirrors what stands above it. A second camera,
## flipped below the water line, renders the scene into `_refl_vp`, and the
## water's shader lays that picture over its own colour.
var _refl_vp: SubViewport
var _refl_cam: Camera3D
var _water_y := 0.0

const WATER_SHADER := """
shader_type spatial;
uniform sampler2D refl : source_color, filter_linear;
uniform vec3 tint : source_color;
uniform float strength = 0.13;
void fragment() {
	vec3 r = texture(refl, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y)).rgb;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(tint, r, clamp(strength * (0.5 + f), 0.0, 0.9));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""


func _water(size: Vector3, pos: Vector3, col: Color) -> void:
	_water_y = pos.y + size.y / 2.0
	_refl_vp = SubViewport.new()
	_refl_vp.msaa_3d = Viewport.MSAA_2X
	_refl_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_refl_vp)
	_refl_cam = Camera3D.new()
	_refl_cam.cull_mask = 1
	_refl_vp.add_child(_refl_cam)

	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size.x, size.z)
	var shader := Shader.new()
	shader.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("refl", _refl_vp.get_texture())
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("strength", _style.get("mirror_strength", 0.13))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(pos.x, _water_y, pos.z)
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _process(_delta: float) -> void:
	if _refl_vp == null:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	_refl_vp.world_3d = vp.find_world_3d()
	var want := Vector2i(vp.get_visible_rect().size)
	if want.x > 0 and want.y > 0 and _refl_vp.size != want:
		_refl_vp.size = want
	# Flip the camera through the water plane. Its up axis is negated to keep
	# a normal right-handed camera, which the shader undoes by flipping v.
	var t := cam.global_transform
	var o := t.origin
	var bx := t.basis.x
	var by := t.basis.y
	var bz := t.basis.z
	_refl_cam.global_transform = Transform3D(
		Basis(Vector3(bx.x, -bx.y, bx.z), Vector3(-by.x, by.y, -by.z), Vector3(bz.x, -bz.y, bz.z)),
		Vector3(o.x, 2.0 * _water_y - o.y, o.z))
	_refl_cam.fov = cam.fov
	_refl_cam.keep_aspect = cam.keep_aspect
	_refl_cam.near = cam.near
	_refl_cam.far = cam.far


## Evening extras: street lamps along the road and the pickup's lights on.
func _build_dusk_lights() -> void:
	var top := DECK_T / 2.0
	for lx in [-4.4, -2.9, -1.75, 1.75, 2.9, 4.4]:
		var foot := Vector3(lx, top, -0.42)
		_cyl(0.018, 0.95, Transform3D(Basis(), foot + Vector3(0, 0.47, 0)), "2B3238", 6)
		_box(Vector3(0.03, 0.03, 0.26), Transform3D(Basis(), foot + Vector3(0, 0.95, 0.11)), "2B3238")
		_box(Vector3(0.07, 0.02, 0.1), Transform3D(Basis(), foot + Vector3(0, 0.93, 0.21)), "glow:FFD27A", false, false)
		var lamp := OmniLight3D.new()
		lamp.position = foot + Vector3(0, 0.85, 0.24)
		lamp.light_color = Color("FFC56B")
		lamp.light_energy = 0.8
		lamp.omni_range = 2.2
		lamp.omni_attenuation = 1.4
		add_child(lamp)
	# Pickup: headlights, tail lights and a beam along the road.
	var car := Vector3(-1.8, top, 0.0)
	for z in [-0.068, 0.068]:
		_box(Vector3(0.008, 0.022, 0.032), Transform3D(Basis(), car + Vector3(0.162, 0.105, z)), "glow:FFF1C2", false, false)
		_box(Vector3(0.008, 0.02, 0.027), Transform3D(Basis(), car + Vector3(-0.162, 0.105, z)), "glow:FF3B2A", false, false)
	var beam := SpotLight3D.new()
	var from := car + Vector3(0.17, 0.12, 0)
	beam.transform = Transform3D(Basis.looking_at(Vector3(1.0, -0.12, 0.0)), from)
	beam.light_color = Color("FFE9B8")
	beam.light_energy = 3.0
	beam.spot_range = 2.6
	beam.spot_angle = 26.0
	add_child(beam)


## A crater: a raised ring of rim, then a bowl sinking to a darker floor.
func _crater(at: Vector3, r: float, fc: Dictionary) -> void:
	var rim: Color = fc.rim
	var pit: Color = fc.pit
	_lathe(at, [Vector2(r * 1.45, -0.03), Vector2(r * 1.12, r * 0.28), Vector2(r * 0.95, r * 0.26)], 9, rim.lightened(0.12), r * 0.05)
	_lathe(at, [Vector2(r * 0.95, r * 0.26), Vector2(r * 0.7, -r * 0.06), Vector2(r * 0.35, -r * 0.16), Vector2(0, -r * 0.18)], 9, pit.darkened(0.35), 0.0)


## The lab: a long wooden lab table with the green cutting mat and two steel
## blocks for the bridge, lab equipment around it and the room behind.
func _build_lab() -> void:
	_rng.seed = 31
	var flat := Basis()
	var t := BENCH_Y           # top of the cutting mat
	var table := t - 0.04      # top of the table
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Table top, running past both sides of the view, and its front edge.
	_box(Vector3(14.0, 0.12, 7.5), Transform3D(flat, Vector3(0, table - 0.06, -0.6)), "D9B98A", false)
	_box(Vector3(14.0, 0.05, 0.05), Transform3D(flat, Vector3(0, table - 0.03, 3.13)), "C4A272", false)
	# Room: floor far below, back wall with a whiteboard, shelves and a window.
	_box(Vector3(30.0, 0.1, 30.0), Transform3D(flat, Vector3(0, table - 1.6, -4.0)), "B9C2C4", false)
	_box(Vector3(30.0, 8.0, 0.1), Transform3D(flat, Vector3(0, table + 3.0, -4.4)), "E3E8E4", false)
	_box(Vector3(30.0, 0.5, 0.06), Transform3D(flat, Vector3(0, table + 0.25, -4.33)), "C7D0CE", false)
	_box(Vector3(3.2, 1.6, 0.05), Transform3D(flat, Vector3(-0.6, table + 1.9, -4.32)), "FAFBF8", false)
	_box(Vector3(3.3, 0.06, 0.12), Transform3D(flat, Vector3(-0.6, table + 1.08, -4.28)), "9AA4A6", false)
	# A truss sketched on the whiteboard.
	var wb := Vector3(-0.6, table + 1.9, -4.29)
	for seg in [[-1.0, -0.3, 1.0, -0.3], [-0.7, 0.2, 0.7, 0.2], [-1.0, -0.3, -0.7, 0.2], [-0.7, 0.2, -0.35, -0.3],
			[-0.35, -0.3, 0.0, 0.2], [0.0, 0.2, 0.35, -0.3], [0.35, -0.3, 0.7, 0.2], [0.7, 0.2, 1.0, -0.3]]:
		var a := Vector2(seg[0], seg[1])
		var b := Vector2(seg[2], seg[3])
		var mid := (a + b) / 2.0
		var ang := (b - a).angle()
		_box(Vector3((b - a).length(), 0.025, 0.01), Transform3D(Basis(Vector3.BACK, ang), wb + Vector3(mid.x, mid.y, 0)), "2E6FB7", false, false)
	# Window on the right.
	_box(Vector3(2.4, 1.8, 0.06), Transform3D(flat, Vector3(3.6, table + 2.1, -4.32)), "FAFBF8", false)
	for wx in [-0.58, 0.58]:
		_box(Vector3(1.06, 1.6, 0.02), Transform3D(flat, Vector3(3.6 + wx, table + 2.1, -4.28)), "CFEAF4", false, false)
	# Shelf with bottles on the left wall.
	_box(Vector3(2.6, 0.06, 0.4), Transform3D(flat, Vector3(-4.6, table + 1.5, -4.2)), "FAFBF8")
	for i in 7:
		var bx := -5.7 + i * 0.36
		var bh := _rng.randf_range(0.25, 0.45)
		var key: String = ["glass:7FB5C9", "glass:A6D38D", "glass:E9A86A", "4A5A66"][i % 4]
		_cyl(0.09, bh, Transform3D(flat, Vector3(bx, table + 1.53 + bh / 2.0, -4.15)), key, 10)

	# The cutting mat and its grid.
	_box(Vector3(6.0, 0.04, 2.6), Transform3D(flat, Vector3(0, t - 0.02, 0)), "mat", false)
	var gx := -2.5
	while gx <= 2.5:
		_box(Vector3(0.01, 0.002, 2.6), Transform3D(flat, Vector3(gx, t + 0.001, 0)), "grid", false, false)
		gx += 0.5
	var gz := -1.2
	while gz <= 1.3:
		_box(Vector3(6.0, 0.002, 0.01), Transform3D(flat, Vector3(0, t + 0.001, gz)), "grid", false, false)
		gz += 0.3
	_build_blocks()

	# Glassware behind the bridge: beakers with coloured liquid, a flask.
	for b in [[2.3, -1.05, 0.22, 0.5, "4FB0C6"], [2.75, -1.15, 0.17, 0.4, "E86A5A"], [0.6, -1.9, 0.18, 0.42, "F2B92E"]]:
		var r: float = b[2]
		var h: float = b[3]
		var c := Vector3(b[0], _lab_floor(b[0], b[1]), b[1])
		_cyl(r * 0.92, h * 0.55, Transform3D(flat, c + Vector3(0, h * 0.28, 0)), b[4], 14)
		_cyl(r, h, Transform3D(flat, c + Vector3(0, h / 2.0, 0)), "glass:DDEFF2", 14)
	var fl := Vector3(-2.6, _lab_floor(-2.6, -0.95), -0.95)
	_cyl(0.27, 0.24, Transform3D(flat, fl + Vector3(0, 0.12, 0)), "8E6AD0", 14, 0.13)
	_cyl(0.3, 0.48, Transform3D(flat, fl + Vector3(0, 0.24, 0)), "glass:DDEFF2", 14, 0.07)
	_cyl(0.07, 0.26, Transform3D(flat, fl + Vector3(0, 0.6, 0)), "glass:DDEFF2", 10)

	# Test tube rack.
	var rk := Vector3(-1.75, _lab_floor(-1.75, -1.5), -1.5)
	_box(Vector3(0.62, 0.03, 0.2), Transform3D(flat, rk + Vector3(0, 0.02, 0)), "FAFBF8")
	_box(Vector3(0.62, 0.03, 0.2), Transform3D(flat, rk + Vector3(0, 0.2, 0)), "FAFBF8")
	for sx in [-0.3, 0.3]:
		_box(Vector3(0.02, 0.2, 0.2), Transform3D(flat, rk + Vector3(sx, 0.11, 0)), "FAFBF8")
	for i in 5:
		var tx := -0.22 + i * 0.11
		var col: String = ["E86A5A", "4FB0C6", "A6D38D", "F2B92E", "8E6AD0"][i]
		_cyl(0.028, 0.18, Transform3D(flat, rk + Vector3(tx, 0.1, 0)), col, 8)
		_cyl(0.032, 0.34, Transform3D(flat, rk + Vector3(tx, 0.18, 0)), "glass:DDEFF2", 8)

	# Microscope.
	var ms := Vector3(-1.0, _lab_floor(-1.0, -1.95), -1.95)
	_box(Vector3(0.32, 0.05, 0.4), Transform3D(flat, ms + Vector3(0, 0.025, 0)), "EDEFEC")
	_box(Vector3(0.08, 0.42, 0.1), Transform3D(Basis(Vector3.RIGHT, -0.25), ms + Vector3(0, 0.25, -0.12)), "EDEFEC")
	_box(Vector3(0.24, 0.025, 0.22), Transform3D(flat, ms + Vector3(0, 0.2, 0.04)), "2F3840")
	_cyl(0.045, 0.3, Transform3D(Basis(Vector3.RIGHT, 0.45), ms + Vector3(0, 0.42, 0.0)), "2F3840", 10)
	_cyl(0.03, 0.08, Transform3D(Basis(Vector3.RIGHT, 0.45), ms + Vector3(0, 0.58, -0.07)), "EDEFEC", 10)

	# Retort stand holding a round flask over a burner.
	var rs := Vector3(1.3, _lab_floor(1.3, -1.75), -1.75)
	_box(Vector3(0.36, 0.03, 0.24), Transform3D(flat, rs + Vector3(0, 0.015, 0)), "2F3840")
	_cyl(0.015, 1.0, Transform3D(flat, rs + Vector3(-0.12, 0.5, 0)), "B9C2C4", 8)
	_box(Vector3(0.26, 0.025, 0.025), Transform3D(flat, rs + Vector3(0.0, 0.62, 0)), "B9C2C4")
	_cyl(0.11, 0.014, Transform3D(Basis(Vector3.RIGHT, 0.0), rs + Vector3(0.1, 0.62, 0)), "B9C2C4", 12)
	_ball(Vector3.ONE * 0.24, rs + Vector3(0.1, 0.72, 0), "glass:DDEFF2")
	_ball(Vector3(0.18, 0.12, 0.18), rs + Vector3(0.1, 0.69, 0), "4FB0C6")
	_cyl(0.05, 0.3, Transform3D(flat, rs + Vector3(0.1, 0.15, 0)), "5D6C78", 10)

	# Further back: a digital scale with brass weights, a laptop, books, a lamp.
	var sc := Vector3(-0.3, _lab_floor(-0.3, -2.3), -2.3)
	_box(Vector3(0.5, 0.08, 0.5), Transform3D(flat, sc + Vector3(0, 0.04, 0)), "EDEFEC")
	_box(Vector3(0.22, 0.004, 0.07), Transform3D(Basis(Vector3.RIGHT, -0.0), sc + Vector3(0, 0.082, 0.17)), "2D4A3E", false, false)
	_cyl(0.18, 0.015, Transform3D(flat, sc + Vector3(0, 0.09, -0.04)), "B9C2C4", 16)
	var wy := 0.1
	for r in [0.08, 0.065, 0.05]:
		_cyl(r, 0.05, Transform3D(flat, sc + Vector3(0, wy + 0.025, -0.04)), "C79A3B", 12)
		wy += 0.05
	var lp := Vector3(2.3, _lab_floor(2.3, -2.6), -2.6)
	_box(Vector3(0.7, 0.03, 0.48), Transform3D(flat, lp + Vector3(0, 0.015, 0)), "8A949B")
	_box(Vector3(0.7, 0.46, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.25), lp + Vector3(0, 0.25, -0.27)), "8A949B")
	_box(Vector3(0.64, 0.4, 0.004), Transform3D(Basis(Vector3.RIGHT, -0.25), lp + Vector3(0, 0.25, -0.255)), "2B4A6A", false, false)
	var by := _lab_floor(-1.9, -2.6)
	for bk in [[0.8, 0.12, "2E6FB7"], [0.72, 0.1, "C8321F"], [0.76, 0.14, "F2B92E"], [0.66, 0.09, "3E8E5E"]]:
		_box(Vector3(bk[0], bk[1], 0.55), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)), Vector3(-1.9, by + bk[1] / 2.0, -2.6)), bk[2])
		by += bk[1]
	var lm := Vector3(-3.6, _lab_floor(-3.6, -2.6), -2.6)
	_cyl(0.16, 0.04, Transform3D(flat, lm + Vector3(0, 0.02, 0)), "2F3840", 14)
	_box(Vector3(0.04, 0.7, 0.04), Transform3D(Basis(Vector3.BACK, -0.3), lm + Vector3(0.1, 0.36, 0)), "2F3840")
	_box(Vector3(0.04, 0.5, 0.04), Transform3D(Basis(Vector3.BACK, 1.0), lm + Vector3(0.42, 0.78, 0)), "2F3840")
	_cyl(0.07, 0.2, Transform3D(Basis(Vector3.BACK, 2.6), lm + Vector3(0.66, 0.72, 0)), "F2B92E", 12, 0.16)

	# On the mat in front: a steel ruler, pencils, a notebook, string, pins, sticks.
	_box(Vector3(2.4, 0.006, 0.12), Transform3D(Basis(Vector3.UP, 0.04), Vector3(0.2, _lab_floor(0.2, 1.15) + 0.003, 1.15)), "D3D8DB", false)
	for i in 23:
		_box(Vector3(0.006, 0.002, 0.05 if i % 2 else 0.08), Transform3D(Basis(Vector3.UP, 0.04), Vector3(-0.9 + i * 0.1, t + 0.007, 1.11 + i * 0.004)), "2F3840", false, false)
	for i in 3:
		var col: String = ["F2B92E", "2E6FB7", "C8321F"][i]
		_cyl(0.018, 0.55, Transform3D(Basis(Vector3.UP, 0.4 + i * 0.12) * Basis(Vector3.BACK, PI / 2.0), Vector3(1.15 + i * 0.05, _lab_floor(9.0, 9.0) + 0.018, 1.6 + i * 0.06)), col, 6)
	_box(Vector3(0.7, 0.03, 0.5), Transform3D(Basis(Vector3.UP, -0.2), Vector3(-1.6, _lab_floor(-1.6, 1.7) + 0.015, 1.7)), "2E6FB7")
	_box(Vector3(0.66, 0.006, 0.46), Transform3D(Basis(Vector3.UP, -0.2), Vector3(-1.6, _lab_floor(-1.6, 1.7) + 0.033, 1.7)), "FAFBF8", false, false)
	var sp := Vector3(2.25, _lab_floor(2.25, 0.9), 0.9)
	_cyl(0.1, 0.12, Transform3D(flat, sp + Vector3(0, 0.06, 0)), "C8321F", 14)
	_cyl(0.13, 0.015, Transform3D(flat, sp + Vector3(0, 0.0075, 0)), "D9B98A", 14)
	_cyl(0.13, 0.015, Transform3D(flat, sp + Vector3(0, 0.1275, 0)), "D9B98A", 14)
	_box(Vector3(0.3, 0.06, 0.2), Transform3D(Basis(Vector3.UP, 0.3), Vector3(-2.55, _lab_floor(-2.55, 0.95) + 0.03, 0.95)), "C79A3B")
	for i in 6:
		_box(Vector3(1.1, 0.04, 0.04), Transform3D(Basis(Vector3.UP, 0.08 * i - 0.2), Vector3(3.6, _lab_floor(3.6, 0.4) + 0.02 + (i / 3) * 0.04, 0.4 + (i % 3) * 0.05)), "stick")

	# A tray of test weights, the same kind the carts carry.
	var tr := Vector3(0.0, _lab_floor(0.0, 2.05), 2.05)
	_box(Vector3(1.1, 0.04, 0.42), Transform3D(Basis(Vector3.UP, 0.05), tr + Vector3(0, 0.02, 0)), "5D6C78")
	var wx := -0.35
	for w in [0.07, 0.09, 0.12]:
		_cyl(w, w * 1.3, Transform3D(flat, tr + Vector3(wx, 0.04 + w * 0.65, 0)), "2F3840", 6)
		_cyl(w * 0.35, 0.04, Transform3D(flat, tr + Vector3(wx, 0.06 + w * 1.3, 0)), "2F3840", 8)
		wx += 0.33

	# Soft, crumpled things are faceted: paper balls and a plant.
	for p in [[-3.4, 0.6, 0.11], [1.95, 1.65, 0.09], [-0.6, 1.75, 0.1], [4.2, -1.1, 0.12]]:
		_blob(Vector3(p[0], _lab_floor(p[0], p[1]) - p[2] * 0.3, p[1]), p[2], p[2] * 1.7, 6, Color("F4F1E8"), p[2] * 0.25)
	var pt := Vector3(4.6, _lab_floor(4.6, -2.3), -2.3)
	_cyl(0.18, 0.3, Transform3D(flat, pt + Vector3(0, 0.15, 0)), "C8673C", 10, 0.22)
	for lf in [[0.0, 0.0, 0.26, 0.5], [0.12, 0.08, 0.18, 0.34], [-0.13, -0.05, 0.17, 0.3]]:
		_blob(pt + Vector3(lf[0], 0.28, lf[1]), lf[2], lf[3], 7, Color("4E9E3A"), 0.03)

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


## Height of whatever is under (x, z) in the lab: the top of the cutting mat,
## or the table top, which is a mat's thickness lower.
func _lab_floor(x: float, z: float) -> float:
	if absf(x) <= 3.0 and absf(z) <= 1.3:
		return BENCH_Y
	return BENCH_Y - 0.04
