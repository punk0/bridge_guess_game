extends SceneTree
## Builds the Mountain jungle's vehicles: assets/vehicles/built/{tuktuk, jeep,
## jungle_bus, log_truck}.tscn.
## Run: godot --headless --path . --script res://tools/make_jungle.gd
##
## Laid out as the Car Kit's models, with tools/make_industrial.gd's mesh
## builder and tools/make_toys.gd's cut shapes (copied: both scripts run as
## soon as they are made). Painted tin, dust and wood; no people on them. The
## weights are Green hills' car, van, tractor and truck.

const Build := preload("res://tools/make_industrial.gd").Build
const OUT := "res://assets/vehicles/built/%s.tscn"

const CREAM := Color("F4EAD0")
const YELLOW := Color("F2B632")
const GREEN := Color("2E9468")
const OLIVE := Color("87985A")
const OLIVE_DARK := Color("66753F")
const CANVAS := Color("D9C79C")
const RED := Color("D8463A")
const BLUE := Color("3C86C8")
const TEAL := Color("2FA39A")
const ORANGE := Color("EE8A3C")
const GLASS := Color("BFDDE2")
const DARK := Color("3A3F42")
const TYRE := Color("474B4E")
const STEEL := Color("A9B0B0")
const LOG := Color("A9713F")
const LOG_END := Color("E0B77E")
const WOOD := Color("B98650")
const LAMP := Color("FFE9A8")

var _root: Node3D
var _tris := 0


func _init() -> void:
	_tuktuk()
	_jeep()
	_bus()
	_log_truck()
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


## Window panes on both sides: cream frames with pale glass, a little proud.
func _side_window(b: RefCounted, pts: Array, w: float) -> void:
	for s in [-1.0, 1.0]:
		_cut(b, pts, 0.05, CREAM, s * (w / 2.0 + 0.005), 0.012)
		var c := Vector2.ZERO
		for p in pts:
			c += p / pts.size()
		_cut(b, pts.map(func(p): return c + (p - c) * 0.74), 0.05, GLASS, s * (w / 2.0 + 0.018), 0.01)


## A three-wheeler taxi: green below, a yellow canvas roof, open sides (13).
func _tuktuk() -> void:
	_start("tuktuk")
	var b := Build.new()
	# The tub: a low floor, the passengers' bench box behind, a rounded nose.
	_cut(b, [Vector2(-0.86, 0.22), Vector2(0.5, 0.22), Vector2(0.5, 0.34), Vector2(-0.12, 0.36), Vector2(-0.2, 0.68), Vector2(-0.9, 0.72)], 1.2, GREEN, 0.0, 0.06)
	_cut(b, [Vector2(0.36, 0.26), Vector2(0.72, 0.36), Vector2(0.8, 0.6), Vector2(0.66, 0.84), Vector2(0.46, 0.84), Vector2(0.36, 0.5)], 0.78, GREEN, 0.0, 0.08)
	# Front mudguard, a cream band round the tub, the lamp.
	_cut(b, _arc(0.5, 0.24, 0.33, 10, 170, 6), 0.3, YELLOW, 0.0, 0.04)
	b.box(Vector3(1.22, 0.07, 0.68), Vector3(0, 0.56, -0.54), CREAM)
	b.cyl(0.12, 0.08, "z", Vector3(0, 0.62, 0.79), CREAM, 10)
	b.cyl(0.085, 0.1, "z", Vector3(0, 0.62, 0.8), LAMP, 10)
	# Seats: the driver's and the bench with its back.
	_board(b, Vector3(0.5, 0.12, 0.3), Vector3(0, 0.5, 0.08), RED, 0.04)
	_board(b, Vector3(1.02, 0.1, 0.4), Vector3(0, 0.76, -0.46), RED, 0.04)
	_board(b, Vector3(1.02, 0.34, 0.1), Vector3(0, 0.92, -0.76), RED, 0.04)
	b.bar(Vector3(0, 0.82, 0.5), Vector3(0, 0.96, 0.42), 0.05, DARK)
	b.bar(Vector3(-0.28, 0.97, 0.42), Vector3(0.28, 0.97, 0.42), 0.05, DARK)
	# The screen in its frame, posts, the canvas roof with a scalloped edge.
	b.box(Vector3(0.94, 0.44, 0.03), Vector3(0, 1.04, 0.56), GLASS, Vector3(-0.28, 0, 0))
	for x in [-0.5, 0.5]:
		b.bar(Vector3(x, 0.62, 0.62), Vector3(x, 1.32, 0.46), 0.06, DARK)
		b.bar(Vector3(x * 1.1, 0.7, -0.84), Vector3(x * 1.1, 1.3, -0.84), 0.06, DARK)
		b.bar(Vector3(x * 1.1, 0.36, -0.12), Vector3(x * 1.1, 1.3, -0.12), 0.05, DARK)
	_cut(b, [Vector2(-0.96, 1.28), Vector2(0.64, 1.28), Vector2(0.6, 1.4), Vector2(0.34, 1.5), Vector2(-0.7, 1.5), Vector2(-0.94, 1.42)], 1.24, YELLOW, 0.0, 0.08)
	for s in [-1.0, 1.0]:
		for k in 6:
			var z := -0.8 + k * 0.27
			_face(b, [Vector3(s * 0.62, 1.3, z - 0.13), Vector3(s * 0.62, 1.3, z + 0.13), Vector3(s * 0.62, 1.19, z)], Vector3(s, 0, 0), RED if k % 2 == 0 else CREAM)
			_face(b, [Vector3(s * 0.615, 1.3, z - 0.13), Vector3(s * 0.615, 1.3, z + 0.13), Vector3(s * 0.615, 1.19, z)], Vector3(-s, 0, 0), RED if k % 2 == 0 else CREAM)
	for x in [-0.42, 0.42]:
		b.cyl(0.07, 0.05, "z", Vector3(x, 0.46, -0.9), RED, 8)
	_put(b, "body")
	_wheel("wheel-front-centre", Vector3(0, 0.24, 0.5), 0.24, 0.18, CREAM)
	_wheel("wheel-back-left", Vector3(0.58, 0.24, -0.5), 0.24, 0.2, CREAM)
	_wheel("wheel-back-right", Vector3(-0.58, 0.24, -0.5), 0.24, 0.2, CREAM)
	_save()


## An old olive field car with a canvas top, a spare wheel and jerrycans (19).
func _jeep() -> void:
	_start("jeep")
	var b := Build.new()
	_cut(b, [Vector2(-1.04, 0.34), Vector2(1.02, 0.34), Vector2(1.06, 0.78), Vector2(0.36, 0.86), Vector2(-1.04, 0.86)], 1.06, OLIVE, 0.0, 0.06)
	for z in [0.62, -0.53]:
		_cut(b, [Vector2(z - 0.44, 0.56), Vector2(z - 0.28, 0.76), Vector2(z + 0.28, 0.76), Vector2(z + 0.44, 0.56), Vector2(z + 0.34, 0.5), Vector2(z - 0.34, 0.5)], 1.4, OLIVE_DARK, 0.0, 0.04)
	# The grille and its lamps, the bumper with a winch.
	b.box(Vector3(0.62, 0.3, 0.04), Vector3(0, 0.58, 1.06), OLIVE_DARK)
	for k in 5:
		b.box(Vector3(0.05, 0.24, 0.06), Vector3(-0.2 + k * 0.1, 0.58, 1.06), DARK)
	for x in [-0.42, 0.42]:
		b.cyl(0.12, 0.07, "z", Vector3(x, 0.62, 1.06), CREAM, 10)
		b.cyl(0.085, 0.09, "z", Vector3(x, 0.62, 1.07), LAMP, 10)
		b.cyl(0.06, 0.05, "z", Vector3(x, 0.6, -1.05), RED, 8)
	_board(b, Vector3(1.28, 0.14, 0.14), Vector3(0, 0.38, 1.12), STEEL, 0.03)
	b.cyl(0.09, 0.34, "x", Vector3(0, 0.46, 1.14), ORANGE, 8)
	_board(b, Vector3(1.2, 0.12, 0.1), Vector3(0, 0.38, -1.08), STEEL, 0.03)
	# The screen, doors, the canvas over hoops.
	b.box(Vector3(0.98, 0.36, 0.03), Vector3(0, 1.04, 0.35), GLASS, Vector3(-0.2, 0, 0))
	for x in [-0.5, 0.5]:
		b.bar(Vector3(x, 0.84, 0.4), Vector3(x, 1.26, 0.3), 0.05, OLIVE_DARK)
	_cut(b, [Vector2(-1.0, 0.86), Vector2(-0.34, 0.86), Vector2(-0.34, 1.2), Vector2(0.34, 1.2), Vector2(0.28, 1.32), Vector2(-0.9, 1.34), Vector2(-1.02, 1.22)], 1.06, CANVAS, 0.0, 0.07)
	_side_window(b, [Vector2(-0.86, 0.96), Vector2(-0.46, 0.96), Vector2(-0.46, 1.2), Vector2(-0.86, 1.2)], 1.06)
	_board(b, Vector3(0.94, 0.14, 0.3), Vector3(0, 0.9, -0.08), WOOD, 0.04)
	# Spare wheel, two jerrycans, a rope coil on the bonnet.
	b.cyl(0.29, 0.16, "z", Vector3(0, 0.82, -1.14), TYRE, 12)
	b.cyl(0.14, 0.18, "z", Vector3(0, 0.82, -1.15), CREAM, 10)
	for x in [-0.28, 0.28]:
		_board(b, Vector3(0.22, 0.1, 0.36), Vector3(x, 1.4, -0.6), [RED, BLUE][int(x > 0.0)], 0.03)
	b.cyl(0.17, 0.07, "y", Vector3(0, 0.87, 0.74), CANVAS.darkened(0.12), 10)
	b.cyl(0.08, 0.08, "y", Vector3(0, 0.872, 0.74), OLIVE_DARK, 8)
	_put(b, "body")
	_wheels(0.307, 0.62, -0.53, 0.26, CREAM, 0.72)
	_save()


## A painted country bus, stripes and all, its roof piled with baskets (22).
func _bus() -> void:
	_start("jungle_bus")
	var b := Build.new()
	_cut(b, [Vector2(-1.42, 0.34), Vector2(1.42, 0.34), Vector2(1.46, 0.74), Vector2(0.86, 0.88), Vector2(-1.46, 0.88)], 1.3, RED, 0.0, 0.07)
	b.box(Vector3(1.32, 0.09, 2.3), Vector3(0, 0.8, -0.3), YELLOW)
	b.box(Vector3(1.325, 0.07, 2.3), Vector3(0, 0.66, -0.3), TEAL)
	b.box(Vector3(1.32, 0.05, 2.3), Vector3(0, 0.57, -0.3), CREAM)
	# The coach: cream posts between open windows, a red roof edge.
	_cut(b, [Vector2(-1.44, 0.86), Vector2(0.9, 0.86), Vector2(0.74, 1.3), Vector2(-1.44, 1.3)], 1.24, CREAM, 0.0, 0.05)
	for k in 5:
		var z := -1.22 + k * 0.4
		for s in [-1.0, 1.0]:
			_cut(b, [Vector2(z - 0.15, 0.94), Vector2(z + 0.15, 0.94), Vector2(z + 0.15, 1.22), Vector2(z - 0.15, 1.22)], 0.04, GLASS, s * 0.625, 0.01)
			b.box(Vector3(0.05, 0.06, 0.34), Vector3(s * 0.64, 1.25, z), [YELLOW, TEAL, ORANGE][k % 3])
	_cut(b, [Vector2(-1.52, 1.28), Vector2(0.84, 1.28), Vector2(0.78, 1.38), Vector2(-1.46, 1.38)], 1.34, RED, 0.0, 0.04)
	b.box(Vector3(1.0, 0.34, 0.03), Vector3(0, 1.09, 0.845), GLASS, Vector3(-0.35, 0, 0))
	b.box(Vector3(0.04, 0.36, 0.04), Vector3(0, 1.09, 0.85), CREAM, Vector3(-0.35, 0, 0))
	# The bonnet's grille, lamps, mudguards, bumpers; the ladder behind.
	b.box(Vector3(0.6, 0.28, 0.04), Vector3(0, 0.58, 1.45), STEEL)
	for k in 3:
		b.box(Vector3(0.54, 0.04, 0.06), Vector3(0, 0.49 + k * 0.09, 1.455), DARK)
	for x in [-0.46, 0.46]:
		b.cyl(0.11, 0.07, "z", Vector3(x, 0.6, 1.46), CREAM, 10)
		b.cyl(0.08, 0.09, "z", Vector3(x, 0.6, 1.465), LAMP, 10)
		b.cyl(0.07, 0.05, "z", Vector3(x, 0.6, -1.45), ORANGE, 8)
	for z in [0.86, -0.74]:
		_cut(b, _arc(z, 0.34, 0.4, 0, 180, 7), 1.38, TEAL, 0.0, 0.04)
	_board(b, Vector3(1.34, 0.14, 0.12), Vector3(0, 0.36, 1.52), STEEL, 0.03)
	_board(b, Vector3(1.3, 0.12, 0.1), Vector3(0, 0.36, -1.5), STEEL, 0.03)
	for x in [0.2, 0.44]:
		b.bar(Vector3(x, 0.5, -1.5), Vector3(x, 1.46, -1.5), 0.035, STEEL)
	for k in 5:
		b.bar(Vector3(0.2, 0.6 + k * 0.18, -1.5), Vector3(0.44, 0.6 + k * 0.18, -1.5), 0.03, STEEL)
	# The roof rack, baskets of fruit, sacks, a bunch of green bananas.
	for x in [-0.58, 0.58]:
		b.bar(Vector3(x, 1.46, -1.38), Vector3(x, 1.46, 0.6), 0.035, STEEL)
	for z in [-1.38, 0.6]:
		b.bar(Vector3(-0.58, 1.46, z), Vector3(0.58, 1.46, z), 0.035, STEEL)
	for q in [[-0.26, -1.06, WOOD, ORANGE], [0.3, -0.94, WOOD.darkened(0.12), YELLOW], [0.2, 0.2, WOOD, Color("9CC24E")]]:
		b.cyl(0.21, 0.16, "y", Vector3(q[0], 1.46, q[1]), q[2], 8, 0.25)
		b.cyl(0.21, 0.07, "y", Vector3(q[0], 1.57, q[1]), q[3], 7, 0.1)
	for q in [[-0.24, -0.42, 0.2], [0.18, -0.4, -0.3], [-0.3, 0.28, 0.1]]:
		b.box(Vector3(0.34, 0.17, 0.46), Vector3(q[0], 1.465, q[1]), CANVAS, Vector3(0, q[2], 0))
	for k in 5:
		b.bar(Vector3(-0.1 + k * 0.05, 1.55, -0.5), Vector3(-0.16 + k * 0.08, 1.64, -0.2), 0.07, Color("A9C94E"))
	_put(b, "body")
	_wheels(0.305, 0.86, -0.74, 0.28, YELLOW, 0.7)
	_save()


## A blue timber lorry, five great logs chained on its bed (28).
func _log_truck() -> void:
	_start("log_truck")
	var b := Build.new()
	_board(b, Vector3(0.72, 0.16, 3.0), Vector3(0, 0.44, -0.02), DARK, 0.04)
	# The cab, its bonnet, a cream roof.
	_cut(b, [Vector2(0.5, 0.4), Vector2(1.5, 0.4), Vector2(1.56, 0.62), Vector2(1.5, 0.9), Vector2(1.14, 0.98), Vector2(0.5, 0.98)], 1.24, BLUE, 0.0, 0.07)
	_cut(b, [Vector2(0.48, 0.94), Vector2(1.18, 0.94), Vector2(1.02, 1.36), Vector2(0.48, 1.36)], 1.16, BLUE, 0.0, 0.06)
	_side_window(b, [Vector2(0.62, 1.0), Vector2(1.06, 1.0), Vector2(0.95, 1.28), Vector2(0.62, 1.28)], 1.16)
	b.box(Vector3(0.94, 0.34, 0.03), Vector3(0, 1.15, 1.115), GLASS, Vector3(-0.36, 0, 0))
	_board(b, Vector3(1.22, 0.09, 0.68), Vector3(0, 1.39, 0.74), CREAM, 0.03)
	b.box(Vector3(0.66, 0.3, 0.04), Vector3(0, 0.68, 1.545), CREAM)
	for k in 3:
		b.box(Vector3(0.58, 0.045, 0.06), Vector3(0, 0.59 + k * 0.09, 1.55), DARK)
	for x in [-0.47, 0.47]:
		b.cyl(0.11, 0.07, "z", Vector3(x, 0.66, 1.53), CREAM, 10)
		b.cyl(0.08, 0.09, "z", Vector3(x, 0.66, 1.54), LAMP, 10)
		b.cyl(0.07, 0.05, "z", Vector3(x * 0.6, 0.46, -1.54), RED, 8)
	_board(b, Vector3(1.36, 0.17, 0.14), Vector3(0, 0.36, 1.58), STEEL, 0.03)
	_cut(b, _arc(0.94, 0.32, 0.4, 0, 180, 7), 1.36, BLUE.darkened(0.16), 0.0, 0.04)
	b.cyl(0.05, 0.72, "y", Vector3(-0.5, 1.2, 0.4), STEEL, 8)
	b.cyl(0.065, 0.06, "y", Vector3(-0.5, 1.56, 0.4), DARK, 8)
	# The bed: bolsters with stakes, the logs, chains over them.
	for z in [0.16, -0.62, -1.36]:
		_board(b, Vector3(1.34, 0.14, 0.14), Vector3(0, 0.58, z), DARK, 0.02)
		for x in [-0.64, 0.64]:
			b.box(Vector3(0.07, 0.62, 0.09), Vector3(x, 0.92, z), STEEL)
	for q in [[-0.4, 0.83, 0.195, 0.0], [0.0, 0.84, 0.2, 0.03], [0.4, 0.83, 0.195, -0.02], [-0.2, 1.17, 0.19, 0.02], [0.2, 1.17, 0.195, -0.03]]:
		b.cyl(q[2], 1.98, "z", Vector3(q[0], q[1], -0.64 + q[3]), LOG.darkened(0.06 * (int(q[0] * 10) % 3)), 9)
		for e in [-1.0, 1.0]:
			b.cyl(q[2] * 0.82, 0.02, "z", Vector3(q[0], q[1], -0.64 + q[3] + e * 1.0), LOG_END, 9)
			b.cyl(q[2] * 0.4, 0.03, "z", Vector3(q[0], q[1], -0.64 + q[3] + e * 1.0), LOG, 7)
	for z in [-0.22, -1.02]:
		var path := [Vector3(-0.62, 0.62, z), Vector3(-0.6, 0.95, z), Vector3(-0.34, 1.36, z), Vector3(0.34, 1.37, z), Vector3(0.6, 0.95, z), Vector3(0.62, 0.62, z)]
		for k in path.size() - 1:
			b.bar(path[k], path[k + 1], 0.045, DARK)
	_put(b, "body")
	_wheels(0.296, 0.94, -0.76, 0.28, CREAM, 0.7)
	_save()
