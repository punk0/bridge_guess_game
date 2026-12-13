extends SceneTree
## Builds vehicles that the kits lack from Car Kit parts, so they share its
## look (cab, wheels, palette): writes assets/vehicles/built/*.tscn.
## Run: godot --headless --path . --script res://tools/make_vehicles.gd
##
## Each must also match the kit's detail: 2000 to 2600 triangles in all, about
## 500 to 900 of them body (tools/poly_count.gd).
##
## tanker: the Car Kit flatbed carrying a steel drum in the kit's greys.

const KIT := "res://assets/vehicles/kenney_car_kit/%s.glb"
const OUT := "res://assets/vehicles/built/%s.tscn"
## Car Kit units: the body is 1.5 wide; the flatbed's bed runs from its tail
## (z -1.37) to the cab (z 0.12) and its top is y 0.55.
const BED := {z0 = -1.30, z1 = 0.08, y = 0.55, width = 1.18, height = 0.82}
const TANK := Color("aeb6c9")
const TANK_DARK := Color("6c7189")


func _init() -> void:
	_tanker()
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
