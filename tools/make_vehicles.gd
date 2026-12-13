extends SceneTree
## Builds vehicles that the kits lack from Car Kit parts, so they share its
## look (cab, wheels, palette): writes assets/vehicles/built/*.tscn.
## Run: godot --headless --path . --script res://tools/make_vehicles.gd
##
## Each must also match the kit's detail: 2000 to 2600 triangles in all, about
## 500 to 900 of them body (tools/poly_count.gd).
##
## tanker: the Car Kit flatbed carrying a steel drum in the kit's greys.
## bus: Quaternius's school bus body (Public Transport pack, CC0) in the kit's
##   colours, on the kit's wheels, lifted to sit on them as the kit's bodies do.

const KIT := "res://assets/vehicles/kenney_car_kit/%s.glb"
const OUT := "res://assets/vehicles/built/%s.tscn"
## Car Kit units: the body is 1.5 wide; the flatbed's bed runs from its tail
## (z -1.37) to the cab (z 0.12) and its top is y 0.55.
const BED := {z0 = -1.30, z1 = 0.08, y = 0.55, width = 1.18, height = 0.82}
const TANK := Color("aeb6c9")
const TANK_DARK := Color("6c7189")


func _init() -> void:
	_tanker()
	_bus()
	quit()


func _tanker() -> void:
	var root := Node3D.new()
	root.name = "tanker"
	var base: Node3D = (load(KIT % "truck-flat") as PackedScene).instantiate()
	root.add_child(base)
	base.owner = root
	# The tank: a 12-sided drum, a little flattened, with darker rings at the
	# ends and a hatch on top.
	var length: float = BED.z1 - BED.z0
	var mid_z: float = (BED.z0 + BED.z1) / 2.0
	var centre_y: float = BED.y + 0.1 + BED.height / 2.0
	_part(root, "tank", _drum(BED.width / 2.0, length - 0.16), TANK, Vector3(0, centre_y, mid_z), Vector3(1, BED.height / BED.width, 1))
	for z in [BED.z0 + 0.04, BED.z1 - 0.04]:
		_part(root, "ring", _drum(BED.width / 2.0 + 0.03, 0.1), TANK_DARK, Vector3(0, centre_y, z), Vector3(1, BED.height / BED.width, 1))
	var hatch := CylinderMesh.new()
	hatch.top_radius = 0.16
	hatch.bottom_radius = 0.18
	hatch.height = 0.1
	hatch.radial_segments = 8
	hatch.rings = 0
	_part(root, "hatch", hatch, TANK_DARK, Vector3(0, centre_y + BED.height / 2.0 + 0.02, mid_z), Vector3.ONE)
	# A short frame lifting the drum off the bed.
	var frame := BoxMesh.new()
	frame.size = Vector3(BED.width * 0.7, 0.12, length - 0.1)
	_part(root, "frame", frame, TANK_DARK, Vector3(0, BED.y + 0.06, mid_z), Vector3.ONE)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, OUT % "tanker")
	print("tanker built")


## The bus. Source units: the body runs along x with its front at -x, wheels
## on axles at x -0.373 and 3.189, centres at y -0.957; it is 1.88 wide and its
## floor is at y -1.0. Kit units: +z forward, 1.5 wide, wheels standing on y 0.
const BUS_SRC := "res://assets/vehicles/quaternius_public_transport/SchoolBus.fbx"
const BUS_COLOURS := {Yellow = "ffc044", Windows = "d0e8ff", Details = "4f5260", Bumper = "868ba1", Lights = "fde4c7"}
const BUS_WHEEL_R := 0.33


func _bus() -> void:
	var root := Node3D.new()
	root.name = "bus"
	var src: Node3D = (load(BUS_SRC) as PackedScene).instantiate()
	var body: MeshInstance3D = src.find_child("SchoolBus")
	var k := 1.5 / 1.88
	var mid_x := (-0.373 + 3.189) / 2.0
	var floor_y := BUS_WHEEL_R * 0.5
	# Turned so -x (its front) is +z, scaled to the kit's width, its axle
	# midpoint over the origin and its floor half a wheel up.
	var turn := Basis(Vector3.UP, PI / 2.0)
	var shell := MeshInstance3D.new()
	shell.name = "body"
	shell.mesh = body.mesh
	for i in body.mesh.get_surface_count():
		var name: String = body.mesh.surface_get_material(i).resource_name
		shell.set_surface_override_material(i, _mat(Color(BUS_COLOURS.get(name, "ffffff"))))
	var place := Transform3D(turn.scaled(Vector3(k, k, k)), Vector3.ZERO)
	place.origin = Vector3(0, floor_y, 0) - place.basis * Vector3(mid_x, -1.0, 0)
	# The part's own transform in the file (it is stored scaled).
	var own := body.transform
	var p := body.get_parent()
	while p is Node3D:
		own = (p as Node3D).transform * own
		p = p.get_parent()
	shell.transform = place * own
	root.add_child(shell)
	shell.owner = root
	src.free()
	# The kit's wheels, standing out of the body a little as the kit's do.
	# Axles closer together than the source's (1.42 each side), with a bus's long
	# overhangs: the game scales each model to its wheelbase, and the bus must
	# come out bigger than the truck.
	var half_wb := 1.0
	for w in [["wheel-front-left", half_wb, 1], ["wheel-front-right", half_wb, -1],
			["wheel-back-left", -half_wb, 1], ["wheel-back-right", -half_wb, -1]]:
		_kit_wheel(root, w[0], Vector3(0.66 * w[2], BUS_WHEEL_R, w[1]), w[2] < 0)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, OUT % "bus")
	print("bus built")


## One of the kit van's wheels (same mesh and colours as on the kit's cars),
## centred on its node (which turns it), radius BUS_WHEEL_R.
func _kit_wheel(root: Node3D, name: String, pos: Vector3, right: bool) -> void:
	var van: Node3D = (load(KIT % "van") as PackedScene).instantiate()
	var src: MeshInstance3D = van.find_child("wheel-front-right" if right else "wheel-front-left")
	var holder := Node3D.new()
	holder.name = name
	holder.position = pos
	root.add_child(holder)
	holder.owner = root
	var wheel := MeshInstance3D.new()
	wheel.name = "tyre"
	wheel.mesh = src.mesh
	var box: AABB = src.mesh.get_aabb()
	var k := BUS_WHEEL_R / (box.size.y / 2.0)
	var b := src.basis.scaled(Vector3(k, k, k))
	wheel.transform = Transform3D(b, -(b * box.get_center()))
	holder.add_child(wheel)
	wheel.owner = root
	van.free()


## A drum lying along z.
func _drum(radius: float, length: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = length
	m.radial_segments = 12
	m.rings = 0
	return m


func _part(root: Node3D, name: String, mesh: Mesh, col: Color, pos: Vector3, scale: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = _mat(col)
	if mesh is CylinderMesh and name != "hatch":
		mi.basis = Basis.from_scale(scale) * Basis(Vector3.RIGHT, PI / 2.0)
	mi.position = pos
	root.add_child(mi)
	mi.owner = root


func _mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	return m
