extends SceneTree
## Triangles per model (body and wheels separately), for checking that a new
## vehicle is as detailed as the Car Kit's.
## Run: godot --headless --path . --script res://tools/poly_count.gd -- <res paths...>


func _init() -> void:
	for path in OS.get_cmdline_user_args():
		var n: Node = (load(path) as PackedScene).instantiate()
		var body := 0
		var wheels := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var tris := 0
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var idx = a[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			if String(mi.name).to_lower().contains("wheel"):
				wheels += tris
			else:
				body += tris
		print("%-58s body %5d  wheels %5d  total %5d" % [path.trim_prefix("res://assets/vehicles/"), body, wheels, body + wheels])
		n.free()
	quit()
