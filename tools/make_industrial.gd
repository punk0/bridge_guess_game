extends SceneTree
## Builds the Industrial world's vehicles: assets/vehicles/built/{steam_car,
## steam_bus, steam_wagon, traction_engine}.tscn.
## Run: godot --headless --path . --script res://tools/make_industrial.gd
##
## Laid out as the Car Kit's models, so world/level_view.gd make_vehicle can
## place them: driving along +z, standing on y 0, at most 1.5 wide, with wheel
## nodes "wheel-front-*" and "wheel-back-*" at their centres. Each body is one
## flat-shaded mesh with its colours in the vertices, each wheel another.
## No people on them, as on the Car Kit's.

const OUT := "res://assets/vehicles/built/%s.tscn"

const BLACK := Color("2B2D31")
const IRON := Color("4A4E55")
const BRASS := Color("D9A73E")
const GREEN := Color("2F6B4A")
const GREEN_DARK := Color("214B35")
const RED := Color("A8342C")
const CREAM := Color("EBDDB8")
const MAROON := Color("7E2A30")
const WOOD := Color("A3713F")
const WOOD_DARK := Color("6E4A2B")
const GLASS := Color("5C7C8E")
const BLUE := Color("2F5F8F")
const BLUE_DARK := Color("234769")
const COPPER := Color("B5673C")
const LEATHER := Color("7A4A2E")
const COAL := Color("26272A")


## Collects flat-shaded, vertex-coloured triangles.
class Build:
	var st := SurfaceTool.new()
	var tris := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func add(m: Mesh, t: Transform3D, col: Color, surface := 0) -> void:
		var a := m.surface_get_arrays(surface)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		var n: int = idx.size() if idx != null and idx.size() > 0 else v.size()
		for k in range(0, n, 3):
			var p := []
			for j in 3:
				p.append(t * v[idx[k + j] if idx != null and idx.size() > 0 else k + j])
			tri(p[0], p[1], p[2], col)

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-12:
			return
		n = n.normalized()
		for p in [a, b, c]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)
		tris += 1

	func box(size: Vector3, at: Vector3, col: Color, rot := Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(Basis.from_euler(rot), at), col)

	## A cylinder along an axis ("x", "y" or "z"); r2 its far (top, +) radius.
	func cyl(r: float, h: float, axis: String, at: Vector3, col: Color, seg := 10, r2 := -1.0) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r
		m.top_radius = r if r2 < 0.0 else r2
		m.height = h
		m.radial_segments = seg
		m.rings = 0
		var b: Basis = {x = Basis(Vector3.BACK, -PI / 2.0), y = Basis.IDENTITY, z = Basis(Vector3.RIGHT, PI / 2.0)}[axis]
		add(m, Transform3D(b, at), col)

	## A bar between two points.
	func bar(a: Vector3, b: Vector3, w: float, col: Color) -> void:
		var m := BoxMesh.new()
		m.size = Vector3(w, w, a.distance_to(b))
		var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
		add(m, Transform3D(Basis.looking_at(b - a, up), (a + b) / 2.0), col)

	func mesh() -> ArrayMesh:
		var out := st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.85
		mat.metallic_specular = 0.2
		out.surface_set_material(0, mat)
		return out


var _root: Node3D
var _tris := 0


func _init() -> void:
	_steam_car()
	_steam_bus()
	_steam_wagon()
	_traction_engine()
	quit()


func _start(name: String) -> void:
	_root = Node3D.new()
	_root.name = name
	_tris = 0


func _put(b: Build, name: String, at := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = b.mesh()
	mi.position = at
	_root.add_child(mi)
	mi.owner = _root
	_tris += b.tris


func _save() -> void:
	var ps := PackedScene.new()
	ps.pack(_root)
	ResourceSaver.save(ps, OUT % _root.name)
	print("%s: %d triangles" % [_root.name, _tris])


## A spoked wheel at its centre, rolling about x.
func _wheel(name: String, at: Vector3, r: float, w: float, rim: Color, spokes: Color, n := 8, thick := 0.16) -> void:
	var b := Build.new()
	var seg := 16
	var ri := r * (1.0 - thick)
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var P := func(rr: float, a: float, x: float) -> Vector3: return Vector3(x, cos(a) * rr, sin(a) * rr)
		for q in [[r, w / 2, r, -w / 2], [ri, -w / 2, ri, w / 2], [ri, w / 2, r, w / 2], [r, -w / 2, ri, -w / 2]]:
			var p0: Vector3 = P.call(q[0], a0, q[1])
			var p1: Vector3 = P.call(q[0], a1, q[1])
			var p2: Vector3 = P.call(q[2], a1, q[3])
			var p3: Vector3 = P.call(q[2], a0, q[3])
			b.tri(p0, p1, p2, rim)
			b.tri(p0, p2, p3, rim)
	for k in n:
		var a := TAU * k / n
		var m := BoxMesh.new()
		m.size = Vector3(w * 0.45, ri, r * 0.1)
		b.add(m, Transform3D(Basis(Vector3.RIGHT, a), Basis(Vector3.RIGHT, a) * Vector3(0, ri / 2.0, 0)), spokes)
	b.cyl(r * 0.2, w * 1.25, "x", Vector3.ZERO, spokes.darkened(0.15), 8)
	_put(b, name, at)


func _wheels(front_r: float, front_z: float, back_r: float, back_z: float, w: float, x: float, rim: Color,
		spokes: Color, back_w := -1.0) -> void:
	var bw := w if back_w < 0.0 else back_w
	for side in [["left", 1.0], ["right", -1.0]]:
		_wheel("wheel-front-" + side[0], Vector3(side[1] * (x - w / 2.0), front_r, front_z), front_r, w, rim, spokes)
		_wheel("wheel-back-" + side[0], Vector3(side[1] * (x - bw / 2.0), back_r, back_z), back_r, bw, rim, spokes, 10)


## An empty seat and a steering wheel on its post.
func _seat(b: Build, at: Vector3, w: float, wheel_x := 0.0) -> void:
	b.box(Vector3(w, 0.16, 0.36), at, LEATHER)
	b.box(Vector3(w, 0.42, 0.12), at + Vector3(0, 0.24, -0.2), LEATHER, Vector3(-0.15, 0, 0))
	b.bar(at + Vector3(wheel_x, -0.15, 0.62), at + Vector3(wheel_x, 0.36, 0.4), 0.05, BLACK)
	var m := TorusMesh.new()
	m.inner_radius = 0.13
	m.outer_radius = 0.18
	m.rings = 10
	m.ring_segments = 4
	b.add(m, Transform3D(Basis(Vector3.RIGHT, -0.4), at + Vector3(wheel_x, 0.37, 0.39)), BLACK)


func _lamp(b: Build, at: Vector3, r: float) -> void:
	b.cyl(r, r * 1.5, "z", at, BRASS, 10)
	b.cyl(r * 0.78, 0.03, "z", at + Vector3(0, 0, r * 0.75), CREAM, 10)


func _steam_car() -> void:
	_start("steam_car")
	var b := Build.new()
	b.box(Vector3(0.8, 0.12, 2.5), Vector3(0, 0.5, 0.0), BLACK)
	for z in [-0.85, 0.85]:
		b.box(Vector3(1.2, 0.08, 0.08), Vector3(0, 0.45, z), IRON)
	# The body: a low tub, a short sloping bonnet, brass along the edge.
	b.box(Vector3(1.0, 0.36, 1.5), Vector3(0, 0.72, -0.28), BLUE)
	b.box(Vector3(1.04, 0.05, 1.54), Vector3(0, 0.91, -0.28), BRASS)
	b.box(Vector3(0.86, 0.36, 0.7), Vector3(0, 0.72, 0.76), BLUE)
	b.box(Vector3(0.8, 0.08, 0.72), Vector3(0, 0.93, 0.76), BLUE_DARK, Vector3(0.12, 0, 0))
	b.box(Vector3(0.7, 0.3, 0.06), Vector3(0, 0.72, 1.13), BRASS)
	for x in [-0.22, -0.07, 0.08, 0.23]:
		b.box(Vector3(0.06, 0.22, 0.03), Vector3(x, 0.72, 1.17), BLACK)
	b.box(Vector3(0.96, 0.4, 0.06), Vector3(0, 1.08, 0.42), BLUE, Vector3(-0.25, 0, 0))
	_seat(b, Vector3(0, 1.02, -0.2), 0.9, 0.2)
	for x in [-0.46, 0.46]:
		b.box(Vector3(0.08, 0.2, 0.42), Vector3(x, 1.16, -0.24), LEATHER)
		_lamp(b, Vector3(x * 1.06, 0.98, 1.06), 0.13)
	# Its boiler, upright behind the seat, with a brass band and a chimney.
	b.box(Vector3(0.9, 0.1, 0.62), Vector3(0, 0.66, -1.1), BLACK)
	b.cyl(0.33, 0.72, "y", Vector3(0, 1.05, -0.95), COPPER, 12)
	for y in [0.78, 1.32]:
		b.cyl(0.345, 0.05, "y", Vector3(0, y, -0.95), BRASS, 12)
	b.cyl(0.33, 0.14, "y", Vector3(0, 1.48, -0.95), BLACK, 12, 0.14)
	b.cyl(0.09, 0.42, "y", Vector3(0, 1.7, -0.95), BLACK, 9)
	b.cyl(0.09, 0.09, "y", Vector3(0, 1.94, -0.95), BRASS, 9, 0.14)
	# Mudguards over the wheels, and the step between them.
	for s in [-1.0, 1.0]:
		for z in [-0.85, 0.85]:
			for k in 5:
				var a := deg_to_rad(-64.0 + 32.0 * k)
				b.box(Vector3(0.2, 0.04, 0.3), Vector3(s * 0.64, 0.45 + cos(a) * 0.53, z + sin(a) * 0.53), BLUE_DARK, Vector3(a, 0, 0))
		b.box(Vector3(0.2, 0.05, 0.9), Vector3(s * 0.62, 0.5, 0.0), WOOD_DARK)
	_put(b, "body")
	_wheels(0.45, 0.85, 0.45, -0.85, 0.12, 0.72, BLACK, CREAM)
	_save()


func _steam_bus() -> void:
	_start("steam_bus")
	var b := Build.new()
	b.box(Vector3(0.74, 0.14, 2.9), Vector3(0, 0.5, 0.06), BLACK)
	for z in [-0.9, 1.0]:
		b.box(Vector3(1.2, 0.08, 0.08), Vector3(0, 0.45, z), IRON)
	# The saloon: red below, cream above, four windows a side.
	b.box(Vector3(1.24, 0.42, 1.86), Vector3(0, 0.86, -0.6), RED)
	b.box(Vector3(1.28, 0.05, 1.9), Vector3(0, 1.08, -0.6), BRASS)
	b.box(Vector3(1.22, 0.56, 1.84), Vector3(0, 1.38, -0.6), CREAM)
	for z in [-1.26, -0.82, -0.38, 0.06]:
		b.box(Vector3(1.25, 0.36, 0.33), Vector3(0, 1.38, z), GLASS)
	b.box(Vector3(0.8, 0.36, 1.88), Vector3(0, 1.38, -0.6), GLASS)
	# One roof over the saloon and the open cab; a rail and bags on top.
	b.box(Vector3(1.4, 0.07, 2.72), Vector3(0, 1.7, -0.2), RED)
	b.box(Vector3(1.2, 0.05, 2.5), Vector3(0, 1.75, -0.2), CREAM)
	for x in [-0.56, 0.56]:
		b.bar(Vector3(x, 1.94, -1.4), Vector3(x, 1.94, 0.3), 0.035, BRASS)
		for z in [-1.4, -0.55, 0.3]:
			b.bar(Vector3(x, 1.75, z), Vector3(x, 1.94, z), 0.035, BRASS)
		b.bar(Vector3(x * 1.05, 0.9, 1.08), Vector3(x * 1.05, 1.68, 1.08), 0.05, BLACK)
	b.box(Vector3(0.5, 0.24, 0.6), Vector3(-0.2, 1.89, -0.95), LEATHER)
	b.box(Vector3(0.4, 0.2, 0.45), Vector3(0.24, 1.87, -0.3), WOOD)
	b.box(Vector3(0.36, 0.16, 0.4), Vector3(-0.24, 1.85, -0.2), GREEN)
	# The cab.
	b.box(Vector3(1.24, 0.08, 0.8), Vector3(0, 0.66, 0.74), BLACK)
	for x in [-0.59, 0.59]:
		b.box(Vector3(0.06, 0.3, 0.76), Vector3(x, 0.82, 0.72), RED)
	_seat(b, Vector3(0.26, 0.96, 0.55), 0.5)
	# The boiler in front, low and short, and its chimney.
	b.box(Vector3(0.8, 0.4, 0.1), Vector3(0, 0.86, 1.12), RED)
	b.cyl(0.29, 0.46, "z", Vector3(0, 0.92, 1.36), RED, 12)
	for z in [1.2, 1.46]:
		b.cyl(0.305, 0.045, "z", Vector3(0, 0.92, z), BRASS, 12)
	b.cyl(0.31, 0.14, "z", Vector3(0, 0.92, 1.6), BLACK, 12)
	b.cyl(0.2, 0.04, "z", Vector3(0, 0.92, 1.68), IRON, 10)
	b.cyl(0.085, 0.85, "y", Vector3(0, 1.6, 1.56), BLACK, 9)
	b.cyl(0.085, 0.1, "y", Vector3(0, 2.05, 1.56), BRASS, 9, 0.14)
	for x in [-0.45, 0.45]:
		_lamp(b, Vector3(x, 0.98, 1.24), 0.11)
	# The platform and rail at the back.
	b.box(Vector3(1.0, 0.07, 0.34), Vector3(0, 0.48, -1.62), WOOD_DARK)
	b.bar(Vector3(0.55, 0.5, -1.74), Vector3(0.55, 1.66, -1.56), 0.045, BRASS)
	_put(b, "body")
	_wheels(0.44, 1.0, 0.5, -0.9, 0.14, 0.75, BLACK, Color("D9A73E"))
	_save()


func _steam_wagon() -> void:
	_start("steam_wagon")
	var b := Build.new()
	b.box(Vector3(0.74, 0.16, 3.1), Vector3(0, 0.56, 0.0), BLACK)
	for z in [-1.0, 1.15]:
		b.box(Vector3(1.2, 0.09, 0.09), Vector3(0, 0.42, z), IRON)
	# The flat bed, low sides, with its load of sacks and crates.
	b.box(Vector3(1.4, 0.1, 1.95), Vector3(0, 0.95, -0.82), WOOD)
	for x in [-0.68, 0.68]:
		b.box(Vector3(0.06, 0.26, 1.95), Vector3(x, 1.1, -0.82), GREEN)
	for z in [-1.78, 0.13]:
		b.box(Vector3(1.4, 0.26, 0.06), Vector3(0, 1.1, z), GREEN)
	for q in [[-0.33, 1.24, -1.4], [0.33, 1.24, -1.4], [-0.33, 1.24, -0.82], [0.33, 1.24, -0.82]]:
		b.box(Vector3(0.56, 0.5, 0.5), Vector3(q[0], q[1], q[2]), Color("C9A36A"))
		b.box(Vector3(0.59, 0.07, 0.53), Vector3(q[0], q[1] + 0.05, q[2]), WOOD_DARK)
	for q in [[-0.3, -0.28], [0.06, -0.3], [0.4, -0.26]]:
		b.cyl(0.18, 0.42, "y", Vector3(q[0], 1.2, q[1]), CREAM.darkened(0.12), 7, 0.11)
	# The cab: open sides, a back sheet, a roof on four posts.
	b.box(Vector3(1.3, 0.5, 0.06), Vector3(0, 1.0, 0.22), GREEN)
	b.box(Vector3(1.3, 0.08, 0.72), Vector3(0, 0.72, 0.55), BLACK)
	for x in [-0.62, 0.62]:
		b.box(Vector3(0.06, 0.42, 0.66), Vector3(x, 0.96, 0.55), GREEN)
		for z in [0.24, 0.86]:
			b.bar(Vector3(x, 0.9, z), Vector3(x, 1.92, z), 0.05, BLACK)
	b.box(Vector3(1.44, 0.07, 0.86), Vector3(0, 1.95, 0.55), GREEN_DARK)
	b.box(Vector3(1.2, 0.05, 0.7), Vector3(0, 2.0, 0.55), GREEN)
	_seat(b, Vector3(0.28, 1.0, 0.42), 0.5)
	# The boiler in front, its smokebox, brass bands and chimney.
	b.box(Vector3(0.66, 0.62, 0.3), Vector3(0, 1.0, 0.98), GREEN_DARK)
	b.cyl(0.31, 0.62, "z", Vector3(0, 1.06, 1.38), GREEN, 12)
	for z in [1.16, 1.42, 1.66]:
		b.cyl(0.325, 0.045, "z", Vector3(0, 1.06, z), BRASS, 12)
	b.cyl(0.33, 0.2, "z", Vector3(0, 1.06, 1.78), BLACK, 12)
	b.cyl(0.23, 0.04, "z", Vector3(0, 1.06, 1.89), IRON, 10)
	b.cyl(0.1, 0.8, "y", Vector3(0, 1.72, 1.74), BLACK, 9)
	b.cyl(0.1, 0.12, "y", Vector3(0, 2.16, 1.74), BRASS, 9, 0.15)
	b.box(Vector3(0.3, 0.2, 0.42), Vector3(0, 1.42, 1.3), IRON)
	for x in [-0.42, 0.42]:
		b.cyl(0.08, 0.1, "z", Vector3(x, 1.02, 1.84), BRASS, 8)
	_put(b, "body")
	_wheels(0.42, 1.15, 0.48, -1.0, 0.17, 0.75, BLACK, RED, 0.22)
	_save()


func _traction_engine() -> void:
	_start("traction_engine")
	var b := Build.new()
	# The boiler, smokebox and chimney.
	b.cyl(0.35, 1.3, "z", Vector3(0, 1.12, 0.5), MAROON, 12)
	for z in [0.1, 0.55, 1.0]:
		b.cyl(0.365, 0.05, "z", Vector3(0, 1.12, z), BRASS, 12)
	b.cyl(0.38, 0.3, "z", Vector3(0, 1.12, 1.28), BLACK, 12)
	b.cyl(0.27, 0.05, "z", Vector3(0, 1.12, 1.44), IRON, 10)
	b.cyl(0.12, 0.95, "y", Vector3(0, 1.9, 1.28), BLACK, 10, 0.1)
	b.cyl(0.12, 0.16, "y", Vector3(0, 2.44, 1.28), BRASS, 10, 0.19)
	# The firebox and the footplate with its coal behind.
	b.box(Vector3(0.74, 0.95, 0.5), Vector3(0, 1.02, -0.32), MAROON)
	b.box(Vector3(0.82, 0.08, 1.1), Vector3(0, 0.6, -0.95), BLACK)
	b.box(Vector3(0.84, 0.62, 0.46), Vector3(0, 0.92, -1.3), MAROON)
	b.box(Vector3(0.88, 0.05, 0.5), Vector3(0, 1.22, -1.3), BRASS)
	for q in [[-0.2, -1.36, 0.16], [0.14, -1.24, 0.19], [0.24, -1.42, 0.13], [-0.06, -1.2, 0.12]]:
		b.cyl(q[2], 0.2, "y", Vector3(q[0], 1.3, q[1]), COAL, 6, q[2] * 0.5)
	# The engine on top: cylinder, crank, and the big flywheel on its side.
	b.box(Vector3(0.34, 0.3, 0.46), Vector3(0, 1.58, 0.72), IRON)
	b.cyl(0.09, 0.12, "y", Vector3(0, 1.78, 0.72), BRASS, 8)
	b.bar(Vector3(0.1, 1.56, 0.5), Vector3(0.1, 1.6, -0.1), 0.06, Color("B9BEC4"))
	b.cyl(0.05, 1.04, "x", Vector3(0, 1.62, -0.1), IRON, 8)
	# The canopy.
	for x in [-0.6, 0.6]:
		for z in [-1.38, 0.95]:
			b.bar(Vector3(x * 0.72, 1.15, z), Vector3(x, 2.28, z), 0.045, BLACK)
	b.box(Vector3(1.4, 0.06, 2.6), Vector3(0, 2.3, -0.24), CREAM)
	b.box(Vector3(1.44, 0.1, 2.64), Vector3(0, 2.25, -0.24), MAROON)
	b.box(Vector3(1.0, 0.05, 2.3), Vector3(0, 2.35, -0.24), CREAM)
	# The front axle under the smokebox, and the steering chains' bar.
	b.box(Vector3(0.3, 0.36, 0.26), Vector3(0, 0.66, 1.16), BLACK)
	b.box(Vector3(1.2, 0.1, 0.1), Vector3(0, 0.45, 1.16), IRON)
	b.box(Vector3(1.2, 0.12, 0.12), Vector3(0, 0.72, -0.5), IRON)
	b.bar(Vector3(0.4, 0.5, 1.1), Vector3(0.36, 0.72, -0.1), 0.04, IRON)
	b.bar(Vector3(-0.4, 0.5, 1.1), Vector3(-0.36, 0.72, -0.1), 0.04, IRON)
	_put(b, "body")
	_wheel("flywheel", Vector3(0.53, 1.62, -0.1), 0.42, 0.1, BLACK, RED, 6, 0.2)
	_wheels(0.45, 1.16, 0.72, -0.5, 0.18, 0.72, BLACK, RED, 0.28)
	_save()
