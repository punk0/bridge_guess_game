extends SceneTree
## Flat-faced copies of the car kit's models that the game drives (the kit shades
## tyres and bonnets smooth; everything in the game is faceted: a MUST, see
## docs/GAME_PLAN.md, "Visual style"): assets/vehicles/built/kit_<model>.tscn.
## Run: godot --headless --path . --script res://tools/flat_kit.gd

const KIT := "res://assets/vehicles/kenney_car_kit/%s.glb"
const OUT := "res://assets/vehicles/built/kit_%s.scn"


func _init() -> void:
	for name in ["sedan", "truck", "van", "tractor", "truck-flat", "delivery-flat", "tanker"]:
		var path: String = "res://assets/vehicles/built/tanker.tscn" if name == "tanker" else KIT % name
		var root: Node3D = (load(path) as PackedScene).instantiate()
		var tris := 0
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var flat := _flat(mi.mesh)
			tris += flat.get_faces().size() / 3
			mi.mesh = flat
		_own(root, root)
		root.scene_file_path = ""
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, OUT % name, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles" % [name, tris])
		root.free()
	quit()


func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.scene_file_path = ""
		c.owner = root
		_own(c, root)


## The mesh with each triangle's own corners and the normal of its face.
func _flat(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.create_from(mesh, s)
		st.deindex()
		var a := st.commit_to_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var old: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var n := PackedVector3Array()
		n.resize(v.size())
		for k in range(0, v.size(), 3):
			var f := (v[k + 2] - v[k]).cross(v[k + 1] - v[k]).normalized()
			var was := old[k] + old[k + 1] + old[k + 2]
			if f == Vector3.ZERO:
				f = was.normalized()
			elif f.dot(was) < 0.0:
				f = -f
			for j in 3:
				n[k + j] = f
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out
