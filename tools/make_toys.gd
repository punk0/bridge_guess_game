extends SceneTree
## Builds the Toy room's vehicles: assets/vehicles/built/{toy_car, toy_van,
## toy_loader, toy_truck, toy_engine, toy_coach, toy_wagon}.tscn.
## Run: godot --headless --path . --script res://tools/make_toys.gd
##
## Laid out as the Car Kit's models (see tools/make_industrial.gd, whose mesh
## builder they use). Painted wood and plastic: chunky shapes with every edge
## bevelled, big wheels, a wind-up key. Round parts have twelve flat sides at
## most and a matt finish, as the other worlds' vehicles (faceted: a MUST). The weights are Green hills' car, van,
## tractor and truck.

const Build := preload("res://tools/make_industrial.gd").Build
const OUT := "res://assets/vehicles/built/%s.tscn"

const RED := Color("E0483A")
const TEAL := Color("2FA39A")
const CREAM := Color("FBF1DA")
const YELLOW := Color("F5B82E")
const BLUE := Color("3B82CC")
const GREEN := Color("55B266")
const WOOD := Color("DDB07A")
const WOOD_DARK := Color("B98650")
const GLASS := Color("CFE9F2")
const DARK := Color("3B4048")
const TYRE := Color("4A4F58")
const BRASS := Color("E3B23C")

var _root: Node3D
var _tris := 0


func _init() -> void:
	_car()
	_van()
	_loader()
	_truck()
	_engine()
	_coach()
	_wagon()
	quit()


func _start(name: String) -> void:
	_root = Node3D.new()
	_root.name = name
	_tris = 0


func _put(b: RefCounted, name: String, at := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = b.mesh()
	var mat: StandardMaterial3D = mi.mesh.surface_get_material(0)
	mat.roughness = 0.8
	mat.metallic_specular = 0.25
	mi.position = at
	_root.add_child(mi)
	mi.owner = _root
	_tris += b.tris


func _save() -> void:
	var ps := PackedScene.new()
	ps.pack(_root)
	ResourceSaver.save(ps, OUT % _root.name)
	print("%s: %d triangles" % [_root.name, _tris])


## A shape cut from a board: `pts` (z, y) its outline seen from the side, w
## thick across x, every edge bevelled.
func _cut(b: RefCounted, pts: Array, w: float, col: Color, x := 0.0, bevel := 0.06) -> void:
	var outer := PackedVector2Array(pts)
	if Geometry2D.is_polygon_clockwise(outer):
		outer.reverse()
	# The same outline, smaller, corner for corner: each moved in along its bisector.
	var inner := PackedVector2Array()
	var n := outer.size()
	for k in n:
		var d0 := (outer[k] - outer[(k + n - 1) % n]).normalized()
		var d1 := (outer[(k + 1) % n] - outer[k]).normalized()
		var n0 := Vector2(-d0.y, d0.x)
		var n1 := Vector2(-d1.y, d1.x)
		var m := (n0 + n1).normalized()
		inner.append(outer[k] + m * bevel / maxf(0.4, m.dot(n1)))
	var tri := Geometry2D.triangulate_polygon(inner)
	for s in [-1.0, 1.0]:
		var xo: float = x + s * w / 2.0
		var xi: float = x + s * (w / 2.0 - bevel)
		for k in range(0, tri.size(), 3):
			_face(b, [_at(xo, inner[tri[k]]), _at(xo, inner[tri[k + 1]]), _at(xo, inner[tri[k + 2]])], Vector3(s, 0, 0), col)
		for k in n:
			var j := (k + 1) % n
			var d := (outer[j] - outer[k]).normalized()
			var out := Vector3(s * 0.7, -d.x * 0.7, d.y * 0.7)
			_face(b, [_at(xi, outer[k]), _at(xi, outer[j]), _at(xo, inner[j])], out, col)
			_face(b, [_at(xi, outer[k]), _at(xo, inner[j]), _at(xo, inner[k])], out, col)
	for k in n:
		var j := (k + 1) % n
		var d := (outer[j] - outer[k]).normalized()
		var a := x - w / 2.0 + bevel
		var c := x + w / 2.0 - bevel
		_face(b, [_at(a, outer[k]), _at(a, outer[j]), _at(c, outer[j])], Vector3(0, -d.x, d.y), col)
		_face(b, [_at(a, outer[k]), _at(c, outer[j]), _at(c, outer[k])], Vector3(0, -d.x, d.y), col)


func _at(x: float, p: Vector2) -> Vector3:
	return Vector3(x, p.y, p.x)


## A triangle turned to face `out`.
func _face(b: RefCounted, v: Array, out: Vector3, col: Color) -> void:
	if (v[2] - v[0]).cross(v[1] - v[0]).dot(out) < 0.0:
		b.tri(v[0], v[2], v[1], col)
	else:
		b.tri(v[0], v[1], v[2], col)


## A board with bevelled edges: w (x), h, l (z), its middle at `at`.
func _board(b: RefCounted, size: Vector3, at: Vector3, col: Color, bevel := 0.05) -> void:
	var z := size.z / 2.0
	var y := size.y / 2.0
	var pts := []
	for p in [[-z, -y], [z, -y], [z, y], [-z, y]]:
		pts.append(Vector2(p[0] + at.z, p[1] + at.y))
	_cut(b, pts, size.x, col, at.x, minf(bevel, minf(y, z) * 0.8))


## An arc of points round (z, y), for rounded outlines.
func _arc(z: float, y: float, r: float, from: float, to: float, n := 6) -> Array:
	var out := []
	for k in n + 1:
		var a := deg_to_rad(lerpf(from, to, float(k) / n))
		out.append(Vector2(z + cos(a) * r, y + sin(a) * r))
	return out


## A fat toy wheel: a tyre with a bevelled rim, a coloured hub with a pale cap.
func _wheel(name: String, at: Vector3, r: float, w: float, hub: Color, tyre := TYRE) -> void:
	var b := Build.new()
	b.cyl(r, w * 0.7, "x", Vector3.ZERO, tyre, 12)
	for s in [-1.0, 1.0]:
		b.cyl(r if s > 0.0 else r * 0.86, w * 0.15, "x", Vector3(s * w * 0.425, 0, 0), tyre, 12, r * 0.86 if s > 0.0 else r)
		if s * at.x < 0.0:
			continue    # the inner side never shows
		b.cyl(r * 0.62, w * 0.06, "x", Vector3(s * w * 0.51, 0, 0), hub, 12)
		b.cyl(r * 0.2, w * 0.1, "x", Vector3(s * w * 0.55, 0, 0), CREAM, 10)
		for k in 5:
			var a := TAU * k / 5.0
			b.cyl(r * 0.1, w * 0.04, "x", Vector3(s * w * 0.535, cos(a) * r * 0.41, sin(a) * r * 0.41), hub.darkened(0.3), 6)
	_put(b, name, at)


func _wheels(r: float, front: float, back: float, w: float, hub: Color, x := 0.75) -> void:
	for side in [["left", 1.0], ["right", -1.0]]:
		_wheel("wheel-front-" + side[0], Vector3(side[1] * (x - w / 2.0), r, front), r, w, hub)
		_wheel("wheel-back-" + side[0], Vector3(side[1] * (x - w / 2.0), r, back), r, w, hub)


## A wind-up key standing out of the back: a brass stem and two rings.
func _key(b: RefCounted, at: Vector3, s := 1.0) -> void:
	b.cyl(0.04 * s, 0.22 * s, "z", at + Vector3(0, 0, -0.1 * s), BRASS, 8)
	for k in [-1.0, 1.0]:
		var m := TorusMesh.new()
		m.inner_radius = 0.06 * s
		m.outer_radius = 0.14 * s
		m.rings = 10
		m.ring_segments = 5
		b.add(m, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(0, k * 0.12 * s, -0.24 * s)), BRASS)


## Window panes on both sides: cream frames with pale glass, a little proud.
func _side_window(b: RefCounted, pts: Array, w: float) -> void:
	for s in [-1.0, 1.0]:
		_cut(b, pts, 0.05, CREAM, s * (w / 2.0 + 0.005), 0.012)
		var c := Vector2.ZERO
		for p in pts:
			c += p / pts.size()
		_cut(b, pts.map(func(p): return c + (p - c) * 0.74), 0.05, GLASS, s * (w / 2.0 + 0.018), 0.01)


## A small round-nosed car in red, its roof in cream (13).
func _car() -> void:
	_start("toy_car")
	var b := Build.new()
	var low := [Vector2(-0.92, 0.2), Vector2(0.92, 0.2)] + _arc(0.72, 0.5, 0.24, 0, 80, 5) + _arc(-0.68, 0.54, 0.26, 100, 180, 5)
	_cut(b, low, 1.16, RED, 0.0, 0.09)
	# Over the wheels: mudguards, rounder and wider.
	for z in [0.52, -0.52]:
		_cut(b, [Vector2(z - 0.36, 0.34), Vector2(z + 0.36, 0.34)] + _arc(z, 0.36, 0.36, 0, 180, 8), 1.3, RED.darkened(0.1), 0.0, 0.07)
	var cab := [Vector2(-0.66, 0.68), Vector2(0.4, 0.68), Vector2(0.2, 1.04)] + _arc(-0.02, 1.0, 0.18, 60, 90, 2) + _arc(-0.38, 1.0, 0.18, 90, 150, 3)
	_cut(b, cab, 1.0, RED, 0.0, 0.08)
	_cut(b, [Vector2(-0.56, 1.06), Vector2(0.2, 1.06), Vector2(0.08, 1.21), Vector2(-0.44, 1.21)], 0.98, CREAM, 0.0, 0.07)
	_side_window(b, [Vector2(-0.12, 0.76), Vector2(0.27, 0.76), Vector2(0.15, 1.0), Vector2(-0.12, 1.0)], 1.0)
	_side_window(b, [Vector2(-0.56, 0.76), Vector2(-0.2, 0.76), Vector2(-0.2, 1.0), Vector2(-0.48, 1.0)], 1.0)
	# Screen, lamps, bumpers, a white stripe down the bonnet.
	b.box(Vector3(0.76, 0.3, 0.03), Vector3(0, 0.87, 0.325), GLASS, Vector3(-0.5, 0, 0))
	for x in [-0.4, 0.4]:
		b.cyl(0.11, 0.08, "z", Vector3(x, 0.52, 0.95), CREAM, 12)
		b.cyl(0.075, 0.1, "z", Vector3(x, 0.52, 0.96), YELLOW, 12)
		b.cyl(0.07, 0.06, "z", Vector3(x, 0.52, -0.94), YELLOW, 10)
	for z in [0.95, -0.95]:
		_board(b, Vector3(1.1, 0.13, 0.12), Vector3(0, 0.27, z), CREAM, 0.04)
	b.box(Vector3(0.2, 0.02, 0.44), Vector3(0, 0.755, 0.62), CREAM, Vector3(0.1, 0, 0))
	_key(b, Vector3(0, 0.72, -0.9), 1.1)
	_put(b, "body")
	_wheels(0.29, 0.52, -0.52, 0.28, YELLOW)
	_save()


## A camper van in teal and cream, a surfboard on its roof (19).
func _van() -> void:
	_start("toy_van")
	var b := Build.new()
	var low := [Vector2(-1.1, 0.2), Vector2(1.08, 0.2), Vector2(1.16, 0.4), Vector2(1.1, 0.76), Vector2(-1.1, 0.76)]
	_cut(b, low, 1.24, TEAL, 0.0, 0.08)
	var top := [Vector2(-1.08, 0.72), Vector2(1.08, 0.72), Vector2(0.9, 1.24)] + _arc(0.72, 1.24, 0.17, 30, 90, 3) + _arc(-0.92, 1.24, 0.17, 90, 180, 4)
	_cut(b, top, 1.2, CREAM, 0.0, 0.1)
	b.box(Vector3(1.26, 0.06, 2.2), Vector3(0, 0.77, 0.0), CREAM)
	for z in [0.66, -0.66]:
		_cut(b, [Vector2(z - 0.37, 0.3), Vector2(z + 0.37, 0.3)] + _arc(z, 0.32, 0.37, 0, 180, 8), 1.32, TEAL.darkened(0.14), 0.0, 0.05)
	_side_window(b, [Vector2(0.5, 0.86), Vector2(0.94, 0.86), Vector2(0.84, 1.2), Vector2(0.5, 1.2)], 1.2)
	for z in [0.06, -0.42, -0.86]:
		_side_window(b, [Vector2(z - 0.16, 0.88), Vector2(z + 0.22, 0.88), Vector2(z + 0.22, 1.2), Vector2(z - 0.16, 1.2)], 1.2)
	b.box(Vector3(0.96, 0.36, 0.03), Vector3(0, 1.02, 1.0), GLASS, Vector3(-0.33, 0, 0))
	b.box(Vector3(0.05, 0.37, 0.04), Vector3(0, 1.02, 1.0), CREAM, Vector3(-0.33, 0, 0))
	# The round badge and lamps; bumpers.
	b.cyl(0.15, 0.06, "z", Vector3(0, 0.56, 1.14), CREAM, 12)
	b.cyl(0.1, 0.08, "z", Vector3(0, 0.56, 1.14), YELLOW, 12)
	for x in [-0.42, 0.42]:
		b.cyl(0.12, 0.08, "z", Vector3(x, 0.52, 1.13), CREAM, 12)
		b.cyl(0.08, 0.1, "z", Vector3(x, 0.52, 1.14), YELLOW, 12)
		b.cyl(0.07, 0.06, "z", Vector3(x, 0.5, -1.11), RED, 10)
	for z in [1.14, -1.12]:
		_board(b, Vector3(1.2, 0.14, 0.13), Vector3(0, 0.26, z), CREAM, 0.04)
	b.box(Vector3(0.8, 0.28, 0.03), Vector3(0, 1.05, -1.1), GLASS)
	# A rack with a surfboard.
	for z in [0.4, -0.6]:
		b.box(Vector3(1.0, 0.06, 0.08), Vector3(0, 1.44, z), WOOD_DARK)
	var sb := []
	for k in 13:
		var a := TAU * k / 13.0
		sb.append(Vector3(cos(a) * 0.23, 0, sin(a) * 0.98 - 0.08))
	for k in 13:
		var j := (k + 1) % 13
		var up := Vector3(0, 1.54, 0)
		var dn := Vector3(0, 1.47, 0)
		_face(b, [up + Vector3(0, 0, -0.08), up + sb[k], up + sb[j]], Vector3.UP, RED)
		_face(b, [dn + Vector3(0, 0, -0.08), dn + sb[k], dn + sb[j]], Vector3.DOWN, RED)
		var out: Vector3 = sb[k] + sb[j]
		_face(b, [up + sb[k], up + sb[j], dn + sb[j]], out, RED.darkened(0.1))
		_face(b, [up + sb[k], dn + sb[j], dn + sb[k]], out, RED.darkened(0.1))
	b.box(Vector3(0.07, 0.012, 1.8), Vector3(0, 1.545, -0.08), CREAM)
	_key(b, Vector3(0.0, 0.62, -1.12), 1.1)
	_put(b, "body")
	_wheels(0.3, 0.66, -0.66, 0.28, CREAM)
	_save()


## A yellow wheel loader with its bucket up (22).
func _loader() -> void:
	_start("toy_loader")
	var b := Build.new()
	_cut(b, [Vector2(-0.98, 0.36), Vector2(0.78, 0.36), Vector2(0.86, 0.62), Vector2(-0.06, 0.74), Vector2(-0.98, 0.74)], 0.86, DARK, 0.0, 0.05)
	# Engine box behind, with grille bars and an exhaust.
	_cut(b, [Vector2(-1.08, 0.56), Vector2(-0.3, 0.56), Vector2(-0.3, 1.02)] + _arc(-0.92, 0.88, 0.16, 90, 180, 4), 0.96, YELLOW, 0.0, 0.07)
	for k in 3:
		b.box(Vector3(0.98, 0.04, 0.34), Vector3(0, 0.68 + k * 0.1, -0.68), DARK)
	b.cyl(0.05, 0.36, "y", Vector3(0.3, 1.16, -0.72), DARK, 8)
	b.cyl(0.07, 0.06, "y", Vector3(0.3, 1.34, -0.72), BRASS, 8)
	# The cab: four posts, glass, a red roof.
	_cut(b, [Vector2(-0.34, 0.72), Vector2(0.34, 0.72), Vector2(0.26, 1.46), Vector2(-0.34, 1.46)], 0.8, YELLOW, 0.0, 0.05)
	_side_window(b, [Vector2(-0.25, 0.86), Vector2(0.23, 0.86), Vector2(0.18, 1.38), Vector2(-0.25, 1.38)], 0.8)
	b.box(Vector3(0.62, 0.5, 0.03), Vector3(0, 1.12, 0.31), GLASS, Vector3(-0.11, 0, 0))
	_board(b, Vector3(0.98, 0.12, 0.86), Vector3(0, 1.52, -0.03), RED, 0.05)
	b.cyl(0.08, 0.12, "y", Vector3(0, 1.63, -0.2), BLUE, 10)
	# The nose, the arms and the bucket with its teeth, a load of red bricks.
	_cut(b, [Vector2(0.24, 0.56), Vector2(0.9, 0.56), Vector2(0.84, 0.9), Vector2(0.24, 0.98)], 0.62, YELLOW, 0.0, 0.06)
	for x in [-0.42, 0.42]:
		b.bar(Vector3(x, 0.98, 0.3), Vector3(x, 0.78, 0.98), 0.12, YELLOW.darkened(0.12))
		b.bar(Vector3(x, 0.78, 0.98), Vector3(x, 0.66, 1.3), 0.12, YELLOW.darkened(0.12))
		b.cyl(0.08, 0.16, "x", Vector3(x, 0.98, 0.3), DARK, 10)
	for x in [-0.66, 0.66]:
		_cut(b, [Vector2(1.18, 0.5), Vector2(1.72, 0.56), Vector2(1.76, 0.68), Vector2(1.36, 1.02), Vector2(1.14, 0.9)], 0.07, RED, x, 0.015)
	b.box(Vector3(1.3, 0.07, 0.56), Vector3(0, 0.55, 1.45), RED, Vector3(-0.1, 0, 0))
	b.box(Vector3(1.3, 0.44, 0.07), Vector3(0, 0.74, 1.18), RED, Vector3(0.1, 0, 0))
	for k in 5:
		_board(b, Vector3(0.12, 0.06, 0.14), Vector3(-0.52 + k * 0.26, 0.6, 1.77), CREAM, 0.02)
	for q in [[-0.38, 0.68, 1.4, BLUE, 0.3], [0.02, 0.69, 1.42, GREEN, -0.2], [0.4, 0.68, 1.4, YELLOW, 0.5], [-0.18, 0.88, 1.34, YELLOW, 0.1], [0.22, 0.88, 1.36, BLUE, 0.7]]:
		b.box(Vector3.ONE * 0.22, Vector3(q[0], q[1], q[2]), q[3], Vector3(0, q[4], 0))
	_key(b, Vector3(0, 0.82, -1.08), 1.0)
	_put(b, "body")
	_wheels(0.4, 0.62, -0.62, 0.32, RED)
	_save()


## A big tipper lorry in blue, its yellow tub heaped with blocks (28).
func _truck() -> void:
	_start("toy_truck")
	var b := Build.new()
	_board(b, Vector3(0.8, 0.2, 2.9), Vector3(0, 0.44, -0.02), DARK, 0.05)
	# The cab over the front wheels, with a round nose.
	var cab := [Vector2(0.56, 0.4), Vector2(1.48, 0.4)] + _arc(1.36, 0.78, 0.18, 0, 70, 4) + [Vector2(1.2, 1.42)] + _arc(1.04, 1.4, 0.15, 40, 90, 3) + [Vector2(0.56, 1.55)]
	_cut(b, cab, 1.22, BLUE, 0.0, 0.09)
	_side_window(b, [Vector2(0.68, 0.98), Vector2(1.24, 0.98), Vector2(1.1, 1.4), Vector2(0.68, 1.4)], 1.22)
	b.box(Vector3(0.96, 0.4, 0.03), Vector3(0, 1.2, 1.3), GLASS, Vector3(-0.3, 0, 0))
	b.box(Vector3(0.7, 0.2, 0.06), Vector3(0, 0.66, 1.53), CREAM)
	for k in 4:
		b.box(Vector3(0.1, 0.16, 0.07), Vector3(-0.24 + k * 0.16, 0.66, 1.535), DARK)
	for x in [-0.46, 0.46]:
		b.cyl(0.12, 0.08, "z", Vector3(x, 0.66, 1.53), CREAM, 12)
		b.cyl(0.08, 0.1, "z", Vector3(x, 0.66, 1.54), YELLOW, 12)
	_board(b, Vector3(1.28, 0.18, 0.16), Vector3(0, 0.4, 1.5), CREAM, 0.05)
	for x in [-0.36, 0.0, 0.36]:
		b.cyl(0.06, 0.08, "y", Vector3(x, 1.59, 0.86), YELLOW, 8)
	# The tub: sloping ends, ribs along its sides.
	var tub := [Vector2(-1.34, 0.62), Vector2(0.36, 0.62), Vector2(0.48, 1.24), Vector2(-1.58, 1.24)]
	for x in [-0.64, 0.64]:
		_cut(b, tub, 0.1, YELLOW, x, 0.03)
		for z in [-1.16, -0.72, -0.28, 0.16]:
			_board(b, Vector3(0.06, 0.54, 0.1), Vector3(x * 1.1, 0.92, z), YELLOW.darkened(0.14), 0.02)
	_board(b, Vector3(1.3, 0.1, 1.74), Vector3(0, 0.66, -0.5), YELLOW, 0.03)
	b.box(Vector3(1.2, 0.64, 0.08), Vector3(0, 0.92, 0.41), YELLOW, Vector3(0.19, 0, 0))
	b.box(Vector3(1.2, 0.66, 0.08), Vector3(0, 0.92, -1.45), YELLOW, Vector3(-0.37, 0, 0))
	for x in [-0.64, 0.64]:
		_board(b, Vector3(0.18, 0.09, 2.1), Vector3(x, 1.26, -0.55), YELLOW.darkened(0.1), 0.03)
	var cols := [RED, GREEN, BLUE, CREAM, WOOD, TEAL]
	var n := 0
	for z in 5:
		for x in 3:
			b.box(Vector3.ONE * 0.36, Vector3(-0.38 + x * 0.38 + 0.03 * sin(n * 2.1), 1.12 + 0.07 * sin(n * 1.7), -1.24 + z * 0.37), cols[(n * 5 + z) % 6], Vector3(0.1 * sin(n), n * 0.7, 0.12 * cos(n)))
			n += 1
	for q in [[-0.18, -0.9, RED], [0.2, -0.5, BLUE], [-0.16, -0.12, GREEN]]:
		b.box(Vector3.ONE * 0.34, Vector3(q[0], 1.42, q[1]), q[2], Vector3(0.1, q[1] * 3.0, 0.15))
	_put(b, "body")
	_wheels(0.36, 0.98, -0.92, 0.32, RED)
	_save()


# ---------------------------------------------------------------- the train

## The underframe every piece of the train has: a dark sill, buffers and a
## brass hook at each end (the wagons stand `follow` apart, see bridge_sim.gd).
func _frame(b: RefCounted, l: float, y: float, sill: Color, front := true) -> void:
	_board(b, Vector3(1.06, 0.13, l), Vector3(0, y, 0), sill, 0.03)
	for s in ([-1.0, 1.0] if front else [-1.0]):
		for x in [-0.34, 0.34]:
			b.cyl(0.035, 0.07, "z", Vector3(x, y, s * (l / 2.0 + 0.03)), DARK, 6)
			b.cyl(0.085, 0.03, "z", Vector3(x, y, s * (l / 2.0 + 0.07)), BRASS, 10)
		b.box(Vector3(0.07, 0.05, 0.16), Vector3(0, y - 0.02, s * (l / 2.0 + 0.07)), BRASS)


## The engine (18): a red cab, a blue boiler with brass bands, a fat chimney.
func _engine() -> void:
	_start("toy_engine")
	var b := Build.new()
	_frame(b, 1.78, 0.42, DARK, false)
	# The cab, open at the sides, under a round roof.
	_cut(b, [Vector2(-0.86, 0.48), Vector2(-0.2, 0.48), Vector2(-0.2, 1.16), Vector2(-0.86, 1.16)], 1.08, RED, 0.0, 0.06)
	_side_window(b, [Vector2(-0.73, 0.78), Vector2(-0.33, 0.78), Vector2(-0.33, 1.06), Vector2(-0.73, 1.06)], 1.08)
	_cut(b, [Vector2(-0.98, 1.16), Vector2(-0.08, 1.16), Vector2(-0.12, 1.27), Vector2(-0.94, 1.27)], 1.26, CREAM, 0.0, 0.05)
	# The boiler, with its bands, smokebox and round door.
	b.cyl(0.37, 0.86, "z", Vector3(0, 0.83, 0.22), BLUE, 12)
	for z in [-0.06, 0.2, 0.46]:
		b.cyl(0.385, 0.05, "z", Vector3(0, 0.83, z), BRASS, 12)
	b.cyl(0.4, 0.24, "z", Vector3(0, 0.83, 0.74), DARK, 12)
	b.cyl(0.33, 0.05, "z", Vector3(0, 0.83, 0.88), RED, 12)
	b.cyl(0.09, 0.07, "z", Vector3(0, 0.83, 0.91), BRASS, 10)
	# Chimney, dome, whistle, a lamp on the front.
	b.cyl(0.11, 0.22, "y", Vector3(0, 1.26, 0.7), DARK, 12, 0.15)
	b.cyl(0.19, 0.08, "y", Vector3(0, 1.4, 0.7), BRASS, 12)
	b.cyl(0.15, 0.1, "y", Vector3(0, 1.21, 0.32), BRASS, 12)
	b.cyl(0.15, 0.1, "y", Vector3(0, 1.3, 0.32), BRASS, 12, 0.06)
	b.cyl(0.035, 0.14, "y", Vector3(0, 1.22, 0.02), BRASS, 8)
	_board(b, Vector3(1.1, 0.17, 0.09), Vector3(0, 0.42, 0.9), RED, 0.03)
	for x in [-0.4, 0.4]:
		b.cyl(0.075, 0.07, "z", Vector3(x, 0.44, 0.97), CREAM, 10)
	# The guard in front of the wheels.
	_cut(b, [Vector2(0.84, 0.36), Vector2(0.98, 0.14), Vector2(0.9, 0.12), Vector2(0.78, 0.34)], 0.9, YELLOW, 0.0, 0.02)
	# A running board along each side, over the wheels.
	for s in [-1.0, 1.0]:
		b.box(Vector3(0.05, 0.12, 0.72), Vector3(s * 0.47, 0.54, 0.18), RED)
	_put(b, "body")
	_train_wheels(0.26, 0.52, YELLOW)
	_save()


func _train_wheels(r: float, z: float, hub: Color) -> void:
	for side in [["left", 1.0], ["right", -1.0]]:
		for e in [["front", 1.0], ["back", -1.0]]:
			var b := Build.new()
			var s: float = side[1]
			b.cyl(r, 0.1, "x", Vector3.ZERO, DARK, 12)
			b.cyl(r * 1.14, 0.03, "x", Vector3(-s * 0.06, 0, 0), DARK, 12)
			b.cyl(r * 0.76, 0.05, "x", Vector3(s * 0.04, 0, 0), hub, 12)
			b.cyl(r * 0.22, 0.07, "x", Vector3(s * 0.05, 0, 0), CREAM, 8)
			for k in 4:
				var a := TAU * k / 4.0
				b.cyl(r * 0.15, 0.02, "x", Vector3(s * 0.062, cos(a) * r * 0.48, sin(a) * r * 0.48), hub.darkened(0.35), 6)
			_put(b, "wheel-%s-%s" % [e[0], side[0]], Vector3(s * 0.54, r, z * e[1]))


## A passenger coach (10): green, cream round the windows, a pale roof.
func _coach() -> void:
	_start("toy_coach")
	var b := Build.new()
	_frame(b, 1.5, 0.37, DARK)
	_cut(b, [Vector2(-0.73, 0.43), Vector2(0.73, 0.43), Vector2(0.73, 0.72), Vector2(-0.73, 0.72)], 1.1, GREEN, 0.0, 0.04)
	_cut(b, [Vector2(-0.73, 0.7), Vector2(0.73, 0.7), Vector2(0.73, 1.06), Vector2(-0.73, 1.06)], 1.06, CREAM, 0.0, 0.04)
	for s in [-1.0, 1.0]:
		for z in [-0.48, 0.0, 0.48]:
			_cut(b, [Vector2(z - 0.17, 0.77), Vector2(z + 0.17, 0.77), Vector2(z + 0.17, 1.0), Vector2(z - 0.17, 1.0)], 0.05, GLASS, s * 0.525, 0.012)
	_cut(b, [Vector2(-0.8, 1.06), Vector2(0.8, 1.06), Vector2(0.74, 1.18), Vector2(-0.74, 1.18)], 1.2, RED, 0.0, 0.05)
	_put(b, "body")
	_train_wheels(0.22, 0.44, YELLOW)
	_save()


## An open wagon loaded with bricks (15).
func _wagon() -> void:
	_start("toy_wagon")
	var b := Build.new()
	_frame(b, 1.5, 0.37, DARK)
	for s in [-1.0, 1.0]:
		_board(b, Vector3(0.07, 0.34, 1.46), Vector3(s * 0.52, 0.6, 0), YELLOW, 0.02)
		_board(b, Vector3(1.0, 0.34, 0.07), Vector3(0, 0.6, s * 0.7), YELLOW, 0.02)
		for z in [-0.4, 0.4]:
			_board(b, Vector3(0.04, 0.36, 0.08), Vector3(s * 0.565, 0.6, z), WOOD_DARK, 0.01)
	# Bricks: a full layer, and a few on top.
	for i in 3:
		for j in 4:
			_board(b, Vector3(0.3, 0.2, 0.31), Vector3(-0.32 + i * 0.32, 0.72, -0.5 + j * 0.333), [RED, BLUE, GREEN, WOOD][(i * 2 + j * 3) % 4], 0.025)
	for q in [[-0.17, -0.34, 1], [0.16, -0.05, 0], [-0.15, 0.3, 3], [0.2, 0.36, 2]]:
		_board(b, Vector3(0.3, 0.2, 0.31), Vector3(q[0], 0.92, q[1]), [RED, BLUE, GREEN, WOOD][q[2]], 0.025)
	_put(b, "body")
	_train_wheels(0.22, 0.44, RED)
	_save()
