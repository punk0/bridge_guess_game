extends SceneTree
## Bakes the 3D cards' picture valleys into world/baked/<scenario>_valley.scn,
## so the game loads them instead of building them (about 4 s on a phone).
## Run after any change to the valley's look, with LevelView.VALLEY_VERSION
## raised: godot --path . --script res://tools/bake_valleys.gd [-- <part of a
## place's name>: only that one]
## Every place is then trimmed: tools/trim_valleys.gd.
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")

var _views := []
var _frames := 0


func _initialize() -> void:
	View3D.use_baked = false
	# A whole name is only that place ("Gorge" is not Chain gorge too).
	var args := OS.get_cmdline_user_args()
	var exact := not args.is_empty() and Scenarios.all().any(func(sc): return String(sc.name).to_lower() == args[0].to_lower())
	for sc: Dictionary in Scenarios.all():
		if not sc.get("picture", false):
			continue
		var only := OS.get_cmdline_user_args()
		if not only.is_empty() and (String(sc.name).to_lower() != only[0].to_lower() if exact else not String(sc.name).containsn(only[0])):
			continue
		var pool: Dictionary = Scenarios.load_pool(sc)
		var v = View3D.new()
		v.size = Vector2(700, 240)
		root.add_child(v)
		v.data = sc
		v.design = pool.designs[0]
		_views.append(v)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		# The ground is built with the bridge, once the card has a simulation.
		for v in _views:
			v.sim = Builder.build(v.data, v.design)
	if _frames < 3:
		return false
	for v in _views:
		var key: String = View3D.valley_key(v.data, v._hills.bend)
		var cached: Dictionary = View3D._ground_cache[key]
		var out := Node3D.new()
		out.name = "Valley"
		out.set_meta("key", key)
		out.set_meta("water", cached.water)
		for j in cached.joined:
			var mi := MeshInstance3D.new()
			mi.mesh = j[0]
			mi.material_override = j[1]
			mi.transform = j[2]
			mi.cast_shadow = j[3]
			mi.layers = j[4]
			mi.set_meta("joined", true)
			out.add_child(mi)
			mi.owner = out
		for n: Node in cached.others:
			var c: Node = n.duplicate()
			out.add_child(c)
			c.owner = out
			# Nodes with children of their own (a mill wheel): those too.
			for d in c.find_children("*", "", true, false):
				d.owner = out
		var ps := PackedScene.new()
		ps.pack(out)
		var path: String = View3D.baked_path(v.data)
		var err := ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %s, %d meshes (%s)" % [v.data.name, path, cached.joined.size(), "saved" if err == OK else "error %d" % err])
		out.free()
	return true
