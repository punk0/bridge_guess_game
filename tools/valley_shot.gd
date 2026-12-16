extends SceneTree
## Large stills of a picture scenario's 3D valley, for judging its look: the
## card's view, the opening move's start, and a free view from high up.
## Run: godot --path . --rendering-method gl_compatibility --script
##   res://tools/valley_shot.gd -- scenario=1 out=/abs/prefix [w=1400 h=560]
##   [cam=yaw,pitch,dist,x,y,z] (degrees; a free view instead of the three;
##   several with ; between them: free, free1, free2...)
##   [look=<name or none>] [bend=<b>] (another valley for the scenario, to compare)
##   [design=<json list of designs>:<which>] [steps=<a,b,c> at=<sim steps>] (another bridge; partway through a test)
##   [rel=yaw,pitch,dist_k[,lift]] (LevelView.look_from: the home screen's view)
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const F := preload("res://sim/families.gd")

var _v
var _out := ""
var _cam := ""
var _look := ""
var _bend := ""
var _rel := ""
var _steps := ""
var _at := 0
var _frames := 0
var _shots := []


func _initialize() -> void:
	var si := 0
	var w := 1400
	var hh := 560
	var which := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		match kv[0]:
			"scenario": si = int(kv[1])
			"out": _out = kv[1]
			"w": w = int(kv[1])
			"h": hh = int(kv[1])
			"cam": _cam = kv[1]
			"look": _look = kv[1]
			"bend": _bend = kv[1]
			"rel": _rel = kv[1]
			"design": which = kv[1]
			"steps": _steps = kv[1]
			"at": _at = int(kv[1])
	View3D.use_baked = false
	View3D.quality.on_demand = false    # drawn every frame, so camera moves show
	var sc: Dictionary = Scenarios.by_index(si).duplicate()
	if _look != "":
		sc.look = "" if _look == "none" else _look
	if _bend != "":
		sc.bend = float(_bend)
	var pool: Dictionary = Scenarios.load_pool(sc)
	root.size = Vector2i(w, hh)
	_v = View3D.new()
	_v.size = Vector2(w, hh)
	root.add_child(_v)
	_v.data = sc
	# No bridges made for it yet: a plain truss.
	_v.design = pool.designs[0] if not pool.get("designs", []).is_empty() else F.truss(sc, 44.0, "warren", "light", "light")
	if which != "":
		var k := which.rfind(":")
		_v.design = JSON.parse_string(FileAccess.get_file_as_string(which.left(k)))[int(which.substr(k + 1))]


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_v.sim = Builder.build(_v.data, _v.design)
		if _steps != "":
			_v.sim.start(_steps.split(","), false, 1.0)
			_v.sim.run(_at)
		_v._fit()    # its size was set before it was ready
		return false
	if _frames == 4:
		_v._intro_on = false    # no opening move
		if _steps != "":
			_v.sync()
		# The valley's size: joined meshes and their triangles, other nodes.
		var cached: Dictionary = View3D._ground_cache[View3D.valley_key(_v.data, _v._hills.bend)]
		var tris := 0
		for j in cached.joined:
			var mesh: Mesh = j[0]
			for si in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(si)
				var idx = arr[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
		print("valley %s: %d joined meshes, %d triangles, %d other nodes" % [_v.data.name, cached.joined.size(), tris, cached.others.size()])
		if _rel != "":
			# rel=yaw,pitch,dist_k[,lift]: look_from (the home screen's view).
			var r := _rel.split(",")
			_v._place_camera(1.0)
			_v.look_from(float(r[0]), float(r[1]), float(r[2]), float(r[3]) if r.size() > 3 else 0.0)
			_shots = ["rel"]
		elif _cam != "":
			_shots = []
			for k in _cam.split(";").size():
				_shots.append("free" if k == 0 else "free%d" % k)
			_free(0)
		else:
			_v._place_camera(1.0)
			_shots = ["card", "intro"]
		return false
	if _frames < 12:
		return false
	if _shots.is_empty():
		return true
	var name: String = _shots.pop_front()
	# What the card drew: its view, its shadows, and the water's reflection.
	var vp: SubViewport = _v._view.vp
	var line := "%s drew: view %d tris, shadow %d" % [name,
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	var rv = _v._model.get("_refl_vp")
	if rv:
		line += ", reflection %d" % (rv as SubViewport).get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	print(line)
	_v._view.vp.get_texture().get_image().save_png("%s_%s.png" % [_out, name])
	print("saved %s_%s.png" % [_out, name])
	if not _shots.is_empty():
		if _cam != "":
			_free(_cam.split(";").size() - _shots.size())
			_frames = 5
			return false
		_v._place_camera(0.0)
		_v._cull_reflection()
		_frames = 5
	return false


## Puts the camera at the k-th free view.
func _free(k: int) -> void:
	var c := _cam.split(";")[k].split(",")
	var cam: Camera3D = (_v._view.vp as SubViewport).get_camera_3d()
	var yaw := deg_to_rad(float(c[0]))
	var pitch := deg_to_rad(float(c[1]))
	var target := Vector3(float(c[3]), float(c[4]), float(c[5]))
	var pos := target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(c[2])
	cam.far = 80.0
	cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	_v._culled_for = "free"
