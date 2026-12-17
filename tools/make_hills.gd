extends SceneTree
## Builds Green hills' vehicles: assets/vehicles/built/{car, pickup, van,
## tractor, lorry, flatbed, milk_tanker}.tscn. They took the Car Kit's place
## (2026-12-17), so every world's vehicles have the same detail.
## Run: godot --headless --path . --script res://tools/make_hills.gd
##
## Each keeps its kit model's wheels, length, height and colour, so nothing
## about how it drives changed. tools/make_industrial.gd's mesh builder and
## tools/make_jungle.gd's cut shapes (copied: the scripts run as soon as they
## are made). No people in them.

const Build := preload("res://tools/make_industrial.gd").Build
const OUT := "res://assets/vehicles/built/%s.tscn"

const RED := Color("DC5434")
const RED_DARK := Color("A93C26")
const GREEN := Color("2F9A6A")
const GREEN_DARK := Color("23744F")
const BLUE := Color("4C7FD0")
const BLUE_DARK := Color("365FA0")
const YELLOW := Color("EDB23A")
const YELLOW_DARK := Color("C48A26")
const CREAM := Color("F1ECDD")
const WHITE := Color("E4E2D8")
const WHITE_DARK := Color("B9BAB6")
const ORANGE := Color("E2682F")
const GLASS := Color("A9CBD6")
const DARK := Color("3E4248")
const TYRE := Color("45484D")
const STEEL := Color("A7AEB4")
const LAMP := Color("FFE9A8")
const TAIL := Color("C8322A")
const WOOD := Color("B98650")
const CONCRETE := Color("BDB8AC")
const GRAVEL := Color("A79C88")

var _root: Node3D
var _tris := 0


func _init() -> void:
	_car()
	_pickup()
	_van()
	_tractor()
	_lorry()
	_flatbed()
	_milk_tanker()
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


## A pane lying on a sloping side seen as the line a-b (z, y), facing up and
## `front` (1 ahead, -1 behind): a frame and the glass, a little proud.
func _screen(b: RefCounted, a: Vector2, c: Vector2, w: float, frame: Color, front := 1.0) -> void:
	var d := c - a
	var n := Vector2(absf(d.y) * front, absf(d.x)).normalized()
	var mid := (a + c) / 2.0 + n * 0.006
	var rot := Vector3(atan2(d.x, d.y), 0, 0)
	b.box(Vector3(w, d.length() * 0.86, 0.03), _at(0, mid), frame, rot)
	b.box(Vector3(w - 0.1, d.length() * 0.7, 0.03), _at(0, mid + n * 0.012), GLASS, rot)


## The lamps, grille, plates and bumpers at both ends. z: where the nose and
## the tail are; y: the lamps' height.
func _ends(b: RefCounted, nose: float, tail: float, y: float, w: float, bumper := STEEL, lamp_x := 0.5) -> void:
	b.box(Vector3(lamp_x * 2.0 - 0.3, 0.17, 0.04), Vector3(0, y, nose), DARK)
	for k in 2:
		b.box(Vector3(lamp_x * 2.0 - 0.36, 0.03, 0.06), Vector3(0, y - 0.035 + k * 0.07, nose), STEEL)
	for s in [-1.0, 1.0]:
		b.cyl(0.1, 0.06, "z", Vector3(s * lamp_x, y, nose), CREAM, 10)
		b.cyl(0.075, 0.08, "z", Vector3(s * lamp_x, y, nose + 0.005), LAMP, 10)
		b.box(Vector3(0.14, 0.13, 0.05), Vector3(s * (lamp_x + 0.02), y, tail), TAIL)
		b.box(Vector3(0.14, 0.05, 0.06), Vector3(s * (lamp_x + 0.02), y - 0.04, tail), LAMP)
	_board(b, Vector3(w, 0.14, 0.12), Vector3(0, 0.33, nose + 0.03), bumper, 0.03)
	_board(b, Vector3(w, 0.14, 0.12), Vector3(0, 0.33, tail - 0.02), bumper, 0.03)
	b.box(Vector3(0.34, 0.1, 0.04), Vector3(0, 0.34, nose + 0.09), CREAM)
	b.box(Vector3(0.34, 0.1, 0.04), Vector3(0, 0.34, tail - 0.08), YELLOW)


## A door's edges and handle on both sides. z0, z1, y0, y1; w: the body's width.
func _door(b: RefCounted, z0: float, z1: float, y0: float, y1: float, w: float, line: Color) -> void:
	for s in [-1.0, 1.0]:
		for z in [z0, z1]:
			b.box(Vector3(0.02, y1 - y0, 0.022), Vector3(s * w / 2.0, (y0 + y1) / 2.0, z), line)
		b.box(Vector3(0.02, 0.022, z1 - z0), Vector3(s * w / 2.0, y0, (z0 + z1) / 2.0), line)
		b.box(Vector3(0.05, 0.035, 0.12), Vector3(s * w / 2.0, y1 - 0.09, z0 + 0.12), STEEL)


func _mirrors(b: RefCounted, z: float, y: float, x: float, col: Color) -> void:
	for s in [-1.0, 1.0]:
		b.bar(Vector3(s * (x - 0.06), y - 0.03, z), Vector3(s * (x + 0.05), y, z), 0.03, DARK)
		b.box(Vector3(0.1, 0.11, 0.05), Vector3(s * (x + 0.08), y + 0.03, z), col)


func _arches(b: RefCounted, zs: Array, r: float, w: float, col: Color, y := 0.3) -> void:
	for z in zs:
		_cut(b, _arc(z, y, r, 0, 180, 7), w, col, 0.0, 0.03)


## The family car, orange-red, a pale roof rack with a suitcase (13).
func _car() -> void:
	_start("car")
	var b := Build.new()
	_cut(b, [Vector2(-1.2, 0.26), Vector2(1.16, 0.26), Vector2(1.2, 0.54), Vector2(1.1, 0.7), Vector2(0.52, 0.79), Vector2(-1.08, 0.79), Vector2(-1.22, 0.66)], 1.32, RED, 0.0, 0.06)
	b.box(Vector3(1.335, 0.1, 1.9), Vector3(0, 0.3, 0), DARK)
	b.box(Vector3(1.34, 0.035, 2.0), Vector3(0, 0.56, -0.03), CREAM)
	_cut(b, [Vector2(-0.98, 0.76), Vector2(0.54, 0.76), Vector2(0.16, 1.2), Vector2(-0.72, 1.2)], 1.16, RED, 0.0, 0.06)
	_screen(b, Vector2(0.54, 0.76), Vector2(0.16, 1.2), 1.02, CREAM)
	_screen(b, Vector2(-0.98, 0.76), Vector2(-0.72, 1.2), 1.02, CREAM, -1.0)
	_side_window(b, [Vector2(-0.82, 0.82), Vector2(-0.28, 0.82), Vector2(-0.28, 1.13), Vector2(-0.67, 1.13)], 1.16)
	_side_window(b, [Vector2(-0.2, 0.82), Vector2(0.4, 0.82), Vector2(0.13, 1.13), Vector2(-0.2, 1.13)], 1.16)
	_door(b, -0.24, 0.4, 0.36, 0.78, 1.32, RED_DARK)
	_mirrors(b, 0.42, 0.86, 0.62, RED)
	for x in [-0.34, 0.34]:
		b.bar(Vector3(x, 1.23, -0.62), Vector3(x, 1.23, 0.06), 0.035, STEEL)
	_board(b, Vector3(0.5, 0.1, 0.34), Vector3(0, 1.27, -0.3), WOOD, 0.03)
	b.box(Vector3(0.52, 0.11, 0.04), Vector3(0, 1.272, -0.38), DARK)
	_ends(b, 1.18, -1.2, 0.56, 1.36)
	_arches(b, [0.66, -0.66], 0.39, 1.42, RED_DARK)
	_put(b, "body")
	_wheels(0.3, 0.66, -0.66, 0.24, WHITE, 0.74)
	_save()


## The farmer's pickup, green, milk churns and a bale in its bed (15).
func _pickup() -> void:
	_start("pickup")
	var b := Build.new()
	_cut(b, [Vector2(-1.42, 0.28), Vector2(1.36, 0.28), Vector2(1.4, 0.56), Vector2(1.32, 0.74), Vector2(0.72, 0.82), Vector2(-0.22, 0.82), Vector2(-0.22, 0.5), Vector2(-1.42, 0.5)], 1.32, GREEN, 0.0, 0.05)
	b.box(Vector3(1.335, 0.1, 2.3), Vector3(0, 0.31, 0), DARK)
	_cut(b, [Vector2(-0.22, 0.78), Vector2(0.76, 0.78), Vector2(0.42, 1.26), Vector2(-0.2, 1.26)], 1.16, GREEN, 0.0, 0.06)
	_screen(b, Vector2(0.76, 0.78), Vector2(0.42, 1.26), 1.02, CREAM)
	b.box(Vector3(0.8, 0.28, 0.03), Vector3(0, 1.04, -0.215), GLASS)
	_side_window(b, [Vector2(-0.1, 0.84), Vector2(0.62, 0.84), Vector2(0.38, 1.18), Vector2(-0.1, 1.18)], 1.16)
	_door(b, -0.12, 0.62, 0.38, 0.81, 1.32, GREEN_DARK)
	_mirrors(b, 0.64, 0.9, 0.62, GREEN)
	# The bed: ribbed sides, a tailgate, a plank floor.
	for s in [-1.0, 1.0]:
		_board(b, Vector3(0.1, 0.36, 1.2), Vector3(s * 0.61, 0.66, -0.82), GREEN, 0.03)
		for k in 4:
			b.box(Vector3(0.03, 0.26, 0.05), Vector3(s * 0.665, 0.66, -1.24 + k * 0.28), GREEN_DARK)
	_board(b, Vector3(1.3, 0.34, 0.1), Vector3(0, 0.65, -1.4), GREEN, 0.03)
	b.box(Vector3(0.6, 0.08, 0.04), Vector3(0, 0.68, -1.45), CREAM)
	b.box(Vector3(1.1, 0.04, 1.14), Vector3(0, 0.51, -0.82), WOOD)
	for q in [[-0.32, -0.44], [0.02, -0.4]]:
		b.cyl(0.14, 0.32, "y", Vector3(q[0], 0.68, q[1]), STEEL, 10)
		b.cyl(0.14, 0.1, "y", Vector3(q[0], 0.89, q[1]), STEEL, 10, 0.09)
		b.cyl(0.1, 0.05, "y", Vector3(q[0], 0.96, q[1]), WHITE, 10)
	_board(b, Vector3(0.84, 0.32, 0.42), Vector3(0.04, 0.69, -1.02), Color("DDBB5C"), 0.04)
	for x in [-0.18, 0.26]:
		b.box(Vector3(0.04, 0.33, 0.43), Vector3(x, 0.692, -1.02), Color("A8793A"))
	_ends(b, 1.38, -1.4, 0.58, 1.36)
	_arches(b, [0.86, -0.76], 0.39, 1.42, GREEN_DARK)
	_put(b, "body")
	_wheels(0.3, 0.86, -0.76, 0.24, WHITE, 0.74)
	_save()


## The post van, blue with a cream band, a ladder on its roof (19).
func _van() -> void:
	_start("van")
	var b := Build.new()
	_cut(b, [Vector2(-1.32, 0.28), Vector2(1.26, 0.28), Vector2(1.3, 0.56), Vector2(1.18, 0.76), Vector2(0.94, 0.84), Vector2(0.58, 1.25), Vector2(-1.24, 1.25), Vector2(-1.34, 1.12)], 1.32, BLUE, 0.0, 0.07)
	b.box(Vector3(1.335, 0.1, 2.2), Vector3(0, 0.31, 0), DARK)
	b.box(Vector3(1.335, 0.1, 1.5), Vector3(0, 0.72, -0.56), CREAM)
	b.box(Vector3(1.34, 0.03, 1.5), Vector3(0, 0.72, -0.56), BLUE_DARK)
	_screen(b, Vector2(0.94, 0.84), Vector2(0.58, 1.25), 1.14, CREAM)
	_side_window(b, [Vector2(0.26, 0.86), Vector2(0.82, 0.86), Vector2(0.55, 1.16), Vector2(0.26, 1.16)], 1.32)
	_door(b, 0.2, 0.84, 0.38, 0.84, 1.32, BLUE_DARK)
	# The load door's edges, the back doors with a pane each.
	for s in [-1.0, 1.0]:
		for z in [-0.98, -0.3]:
			b.box(Vector3(0.02, 0.8, 0.022), Vector3(s * 0.66, 0.78, z), BLUE_DARK)
		b.box(Vector3(0.04, 0.03, 1.3), Vector3(s * 0.66, 0.92, -0.62), STEEL)
		b.box(Vector3(0.46, 0.24, 0.03), Vector3(s * 0.29, 1.02, -1.335), CREAM)
		b.box(Vector3(0.36, 0.16, 0.04), Vector3(s * 0.29, 1.02, -1.34), GLASS)
		b.box(Vector3(0.05, 0.12, 0.04), Vector3(s * 0.07, 0.74, -1.335), STEEL)
	b.box(Vector3(0.022, 0.8, 0.03), Vector3(0, 0.78, -1.33), BLUE_DARK)
	_mirrors(b, 0.84, 0.92, 0.68, BLUE)
	# The ladder on two bars.
	for z in [-0.9, 0.1]:
		b.box(Vector3(1.1, 0.04, 0.05), Vector3(0, 1.27, z), DARK)
	for x in [-0.02, 0.3]:
		b.box(Vector3(0.045, 0.06, 1.6), Vector3(x, 1.315, -0.4), WOOD)
	for k in 7:
		b.box(Vector3(0.3, 0.035, 0.04), Vector3(0.14, 1.315, -1.08 + k * 0.23), WOOD)
	_ends(b, 1.28, -1.33, 0.56, 1.36)
	_arches(b, [0.76, -0.76], 0.39, 1.42, BLUE_DARK)
	_put(b, "body")
	_wheels(0.3, 0.76, -0.76, 0.24, WHITE, 0.74)
	_save()


## A tractor: a yellow bonnet, a glazed cab, lugs on its back tyres (22).
func _tractor() -> void:
	_start("tractor")
	var b := Build.new()
	_board(b, Vector3(0.36, 0.3, 1.7), Vector3(0, 0.5, 0.06), DARK, 0.04)
	_cut(b, [Vector2(-0.02, 0.6), Vector2(0.98, 0.6), Vector2(1.02, 0.78), Vector2(0.94, 0.95), Vector2(-0.02, 1.0)], 0.5, YELLOW, 0.0, 0.06)
	b.box(Vector3(0.51, 0.05, 0.8), Vector3(0, 0.84, 0.44), DARK)
	for s in [-1.0, 1.0]:
		for k in 3:
			b.box(Vector3(0.02, 0.1, 0.1), Vector3(s * 0.25, 0.72, 0.3 + k * 0.17), DARK)
	b.box(Vector3(0.34, 0.24, 0.04), Vector3(0, 0.76, 1.0), DARK)
	for k in 3:
		b.box(Vector3(0.3, 0.025, 0.06), Vector3(0, 0.69 + k * 0.07, 1.0), STEEL)
	for s in [-1.0, 1.0]:
		b.cyl(0.07, 0.07, "z", Vector3(s * 0.22, 0.92, 0.97), CREAM, 8)
		b.cyl(0.05, 0.09, "z", Vector3(s * 0.22, 0.92, 0.975), LAMP, 8)
	for k in 4:
		_board(b, Vector3(0.09, 0.22, 0.12), Vector3(-0.165 + k * 0.11, 0.48, 1.03), STEEL, 0.02)
	b.cyl(0.04, 0.44, "y", Vector3(0.16, 1.18, 0.66), DARK, 8)
	b.cyl(0.055, 0.2, "y", Vector3(0.16, 1.16, 0.66), STEEL, 8)
	b.cyl(0.05, 0.1, "y", Vector3(-0.14, 1.02, 0.5), DARK, 8)
	# The cab: posts, glass, a roof with lamps; the seat and the wheel inside.
	_board(b, Vector3(0.66, 0.3, 0.76), Vector3(0, 0.78, -0.42), YELLOW_DARK, 0.04)
	for x in [-0.34, 0.34]:
		b.bar(Vector3(x, 0.9, -0.02), Vector3(x * 0.94, 1.5, -0.1), 0.05, DARK)
		b.bar(Vector3(x, 0.9, -0.84), Vector3(x * 0.94, 1.5, -0.76), 0.05, DARK)
		b.box(Vector3(0.02, 0.46, 0.62), Vector3(x * 0.97, 1.2, -0.43), GLASS)
		b.box(Vector3(0.04, 0.04, 0.12), Vector3(x * 1.0, 1.06, -0.18), STEEL)
	b.box(Vector3(0.58, 0.5, 0.02), Vector3(0, 1.2, -0.06), GLASS, Vector3(-0.13, 0, 0))
	b.box(Vector3(0.58, 0.46, 0.02), Vector3(0, 1.22, -0.8), GLASS, Vector3(0.13, 0, 0))
	_cut(b, [Vector2(-0.92, 1.48), Vector2(0.06, 1.48), Vector2(0.0, 1.6), Vector2(-0.86, 1.6)], 0.84, YELLOW, 0.0, 0.04)
	for x in [-0.28, 0.28]:
		b.box(Vector3(0.12, 0.07, 0.05), Vector3(x, 1.52, 0.05), LAMP)
		b.box(Vector3(0.1, 0.06, 0.05), Vector3(x, 1.52, -0.91), TAIL)
	# Mudguards over the back wheels, the step, the hitch.
	for s in [-1.0, 1.0]:
		_cut(b, _arc(-0.575, 0.5255, 0.6, 30, 160, 6) + _arc(-0.575, 0.5255, 0.54, 160, 30, 6), 0.34, YELLOW, s * 0.48, 0.015)
		b.box(Vector3(0.2, 0.04, 0.2), Vector3(s * 0.4, 0.42, 0.1), STEEL)
		b.bar(Vector3(s * 0.16, 0.56, 0.7305), Vector3(s * 0.42, 0.34, 0.7305), 0.07, DARK)
	b.bar(Vector3(0, 0.46, -0.8), Vector3(0, 0.4, -1.08), 0.07, STEEL)
	_put(b, "body")
	for side in [["left", 1.0], ["right", -1.0]]:
		_wheel("wheel-front-" + side[0], Vector3(side[1] * 0.52, 0.32564, 0.730523), 0.32564, 0.22, RED)
		_lugs("wheel-back-" + side[0], Vector3(side[1] * 0.5, 0.525511, -0.575265), 0.525511, 0.32, RED)
	_save()


## The tractor's back wheel: the tyre with slanted lugs, a spoked red hub.
func _lugs(name: String, at: Vector3, r: float, w: float, hub: Color) -> void:
	var b := Build.new()
	var s := signf(at.x)
	b.cyl(r * 0.93, w, "x", Vector3.ZERO, TYRE, 12)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		for q in [-1.0, 1.0]:
			b.box(Vector3(w * 0.52, 0.09, 0.07), Vector3(q * w * 0.25, cos(a + q * 0.1) * r * 0.945, sin(a + q * 0.1) * r * 0.945), TYRE.darkened(0.18), Vector3(a + q * 0.1, 0, 0))
	b.cyl(r * 0.6, w * 0.06, "x", Vector3(s * w * 0.51, 0, 0), hub, 12)
	b.cyl(r * 0.46, w * 0.04, "x", Vector3(s * w * 0.535, 0, 0), hub.darkened(0.2), 12)
	b.cyl(r * 0.16, w * 0.14, "x", Vector3(s * w * 0.56, 0, 0), CREAM, 10)
	for k in 6:
		var a := TAU * k / 6.0
		b.cyl(r * 0.05, w * 0.05, "x", Vector3(s * w * 0.56, cos(a) * r * 0.32, sin(a) * r * 0.32), CREAM, 6)
	_put(b, name, at)


## A lorry's cab, its front at `nose`, and the frame under the bed behind it.
func _cab(b: RefCounted, back: float, nose: float, top: float, col: Color, dark: Color) -> void:
	_cut(b, [Vector2(back, 0.34), Vector2(nose - 0.04, 0.34), Vector2(nose, 0.56), Vector2(nose - 0.06, 0.78), Vector2(nose - 0.2, 0.84), Vector2(back, 0.84)], 1.34, col, 0.0, 0.06)
	_cut(b, [Vector2(back, 0.8), Vector2(nose - 0.18, 0.8), Vector2(nose - 0.4, top - 0.06), Vector2(back, top - 0.06)], 1.22, col, 0.0, 0.06)
	_board(b, Vector3(1.26, 0.07, nose - 0.36 - back), Vector3(0, top - 0.035, (nose - 0.4 + back) / 2.0 + 0.02), dark, 0.02)
	_screen(b, Vector2(nose - 0.18, 0.8), Vector2(nose - 0.4, top - 0.06), 1.08, CREAM)
	_side_window(b, [Vector2(back + 0.12, 0.86), Vector2(nose - 0.28, 0.86), Vector2(nose - 0.44, top - 0.14), Vector2(back + 0.12, top - 0.14)], 1.22)
	_door(b, back + 0.1, nose - 0.26, 0.5, 0.83, 1.34, dark)
	_mirrors(b, nose - 0.24, 0.98, 0.66, dark)
	for s in [-1.0, 1.0]:
		b.box(Vector3(0.1, 0.05, 0.05), Vector3(s * 0.4, top + 0.005, nose - 0.5), LAMP)


## The quarry's lorry: a cream cab, a ribbed bed full of gravel (28).
func _lorry() -> void:
	_start("lorry")
	var b := Build.new()
	_board(b, Vector3(0.8, 0.16, 2.5), Vector3(0, 0.42, -0.06), DARK, 0.03)
	_cab(b, 0.36, 1.3, 1.28, WHITE, WHITE_DARK)
	var bed := Vector3(0, 0.52, -0.52)
	_board(b, Vector3(1.36, 0.08, 1.66), bed, DARK, 0.02)
	for s in [-1.0, 1.0]:
		_board(b, Vector3(0.08, 0.42, 1.66), bed + Vector3(s * 0.66, 0.23, 0), WHITE, 0.025)
		b.box(Vector3(0.09, 0.05, 1.67), bed + Vector3(s * 0.67, 0.42, 0), ORANGE)
		for k in 5:
			b.box(Vector3(0.04, 0.34, 0.07), bed + Vector3(s * 0.705, 0.2, -0.74 + k * 0.37), WHITE_DARK)
	for z in [-0.8, 0.8]:
		_board(b, Vector3(1.3, 0.42, 0.07), bed + Vector3(0, 0.23, z), WHITE, 0.025)
	b.box(Vector3(0.9, 0.12, 0.04), bed + Vector3(0, 0.25, -0.84), ORANGE)
	# The gravel: two heaps of flat faces and some stones.
	_heap(b, Vector3(0, 0.88, -0.86), Vector3(0.6, 0.26, 0.5), 5)
	_heap(b, Vector3(0.02, 0.88, -0.2), Vector3(0.6, 0.3, 0.5), 9)
	for q in [[-0.3, 1.02, -0.5, 0.13], [0.34, 1.0, -0.92, 0.11], [0.26, 1.06, -0.36, 0.12], [-0.28, 1.04, -0.06, 0.1], [-0.2, 1.04, -1.0, 0.11]]:
		b.box(Vector3(q[3] * 1.3, q[3], q[3]), Vector3(q[0], q[1], q[2]), GRAVEL.lightened(0.16), Vector3(q[0] * 3.0, q[2] * 4.0, 0.3))
	_ends(b, 1.31, -1.33, 0.6, 1.4)
	_arches(b, [0.7826], 0.39, 1.46, WHITE_DARK)
	_put(b, "body")
	_wheels(0.3, 0.782557, -0.637443, 0.26, ORANGE, 0.75)
	_save()


## A heap: a low cone of eight uneven flat faces, flat-topped.
func _heap(b: RefCounted, at: Vector3, size: Vector3, turn: int) -> void:
	var low := []
	var mid := []
	for k in 8:
		var a := TAU * k / 8.0
		var r := 1.0 + 0.07 * sin(k * 2.3 + turn)
		low.append(at + Vector3(cos(a) * size.x, 0, sin(a) * size.z) * Vector3(1.08, 1, 1.08))
		mid.append(at + Vector3(cos(a) * size.x * 0.55 * r, size.y * (0.66 + 0.08 * sin(k * 1.7 + turn)), sin(a) * size.z * 0.55 * r))
	for k in 8:
		var j := (k + 1) % 8
		var c := GRAVEL.lightened(0.07 * ((k + turn) % 3))
		_face(b, [low[k], low[j], mid[j]], mid[k] - at + Vector3.UP * 0.2, c)
		_face(b, [low[k], mid[j], mid[k]], mid[k] - at + Vector3.UP * 0.2, c)
		_face(b, [mid[k], mid[j], at + Vector3(0.02, size.y, 0.03)], Vector3.UP, c.lightened(0.05))


## The flatbed, orange, with five concrete pipes strapped down (32).
func _flatbed() -> void:
	_start("flatbed")
	var b := Build.new()
	_board(b, Vector3(0.8, 0.16, 3.0), Vector3(0, 0.42, -0.08), DARK, 0.03)
	_cab(b, 0.6, 1.54, 1.33, ORANGE, RED_DARK)
	b.box(Vector3(0.5, 0.08, 0.16), Vector3(0, 1.335, 0.86), YELLOW)
	_board(b, Vector3(1.42, 0.1, 2.14), Vector3(0, 0.56, -0.54), STEEL, 0.02)
	for k in 8:
		b.box(Vector3(1.3, 0.02, 0.03), Vector3(0, 0.612, -1.5 + k * 0.28), DARK)
	for s in [-1.0, 1.0]:
		b.box(Vector3(0.03, 0.06, 2.1), Vector3(s * 0.71, 0.56, -0.54), YELLOW)
	_board(b, Vector3(1.3, 0.6, 0.07), Vector3(0, 0.88, 0.46), DARK, 0.02)
	for q in [[-0.43, 0.82, 0.0], [0.0, 0.82, 0.03], [0.43, 0.82, -0.02], [-0.215, 1.15, 0.02], [0.215, 1.15, -0.03]]:
		var at := Vector3(q[0], q[1], -0.6 + q[2])
		b.cyl(0.2, 1.76, "z", at, CONCRETE.darkened(0.04 * (int(absf(q[0]) * 10.0) % 3)), 10)
		for e in [-1.0, 1.0]:
			b.cyl(0.212, 0.12, "z", at + Vector3(0, 0, e * 0.83), CONCRETE.lightened(0.14), 10)
			b.cyl(0.145, 0.02, "z", at + Vector3(0, 0, e * 0.885), DARK, 10)
	for z in [-0.1, -1.08]:
		var path := [Vector3(-0.7, 0.6, z), Vector3(-0.65, 0.92, z), Vector3(-0.35, 1.36, z), Vector3(0.35, 1.36, z), Vector3(0.65, 0.92, z), Vector3(0.7, 0.6, z)]
		for k in path.size() - 1:
			b.bar(path[k], path[k + 1], 0.045, BLUE)
	_ends(b, 1.55, -1.58, 0.6, 1.4)
	_arches(b, [1.01], 0.39, 1.46, RED_DARK)
	_put(b, "body")
	_wheels(0.3, 1.01, -0.61, 0.26, WHITE, 0.75)
	_save()


## The dairy's tanker: a cream cab, a steel tank with a blue band (30).
func _milk_tanker() -> void:
	_start("milk_tanker")
	var b := Build.new()
	_board(b, Vector3(0.8, 0.16, 2.5), Vector3(0, 0.42, -0.06), DARK, 0.03)
	_cab(b, 0.4, 1.3, 1.28, WHITE, BLUE_DARK)
	_board(b, Vector3(1.3, 0.1, 1.66), Vector3(0, 0.55, -0.52), DARK, 0.02)
	_tank(b, -1.3, 0.26, 0.0, STEEL.lightened(0.18))
	_tank(b, -0.78, -0.26, 0.012, BLUE)
	for z in [-1.24, 0.2]:
		_tank(b, z - 0.05, z + 0.05, 0.03, STEEL.darkened(0.1))
	_tank(b, -0.83, -0.78, 0.016, CREAM)
	_tank(b, -0.26, -0.21, 0.016, CREAM)
	# The hatch, the walkway and its rail, the ladder and the valve behind.
	b.box(Vector3(0.34, 0.03, 1.3), Vector3(0, 1.425, -0.52), DARK)
	b.cyl(0.15, 0.08, "y", Vector3(0, 1.47, -0.52), STEEL, 10, 0.13)
	b.cyl(0.05, 0.05, "y", Vector3(0, 1.515, -0.52), BLUE, 8)
	for x in [-0.14, 0.14]:
		b.bar(Vector3(x, 0.5, -1.36), Vector3(x, 1.44, -1.34), 0.035, STEEL)
	for k in 5:
		b.bar(Vector3(-0.14, 0.66 + k * 0.17, -1.355), Vector3(0.14, 0.66 + k * 0.17, -1.355), 0.03, STEEL)
	b.cyl(0.07, 0.1, "z", Vector3(0.4, 0.66, -1.33), TAIL, 8)
	for s in [-1.0, 1.0]:
		b.box(Vector3(0.08, 0.14, 0.6), Vector3(s * 0.62, 0.44, 0.06), STEEL)
	_ends(b, 1.31, -1.33, 0.6, 1.4)
	_arches(b, [0.7826], 0.39, 1.46, BLUE_DARK)
	_put(b, "body")
	_wheels(0.3, 0.782557, -0.637443, 0.26, BLUE, 0.75)
	_save()


## A length of the tank, wider than tall, `grow` proud of it.
func _tank(b: RefCounted, z0: float, z1: float, grow: float, col: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = 1.0
	m.top_radius = 1.0
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 0
	b.add(m, Transform3D(Basis(Vector3(0.64 + grow, 0, 0), Vector3(0, 0, z1 - z0), Vector3(0, -0.41 - grow, 0)), Vector3(0, 1.01, (z0 + z1) / 2.0)), col)
