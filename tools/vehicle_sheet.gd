extends SceneTree
## Every vehicle on level 1's bridge, one per frame, for checking the models
## (world/level_view.gd). Run with --write-movie; vehicle k shows from frame 4k.
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const View := preload("res://world/level_view.gd")
const KEYS := ["car", "pickup", "van", "tractor", "truck", "tanker", "bus", "car+car", "van+van", "truck+truck"]
var view
var sc: Dictionary
var design: Dictionary
var frame := 0


func _init() -> void:
	sc = Scenarios.HILLS[0]
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://designs/hills/brook_pool.json"))
	# A bridge with nothing above the road, so the vehicles show.
	design = pool.designs[0]
	for d in pool.designs:
		if d.joints.all(func(j): return j[1] > 0.0):
			design = d
			break
	var c := Control.new()
	root.add_child(c)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	view = View.new()
	c.add_child(view)
	view.position = Vector2(0, 0)
	view.size = Vector2(390, 150)


func _show(k: int) -> void:
	var s = Builder.build(sc, design)
	s.start([KEYS[k]], false, 0.0)
	# Centred on the bridge, on the road.
	var shift: float = 100.0 - (s.wx[1] + s.wx[s.nw - 2]) / 2.0
	for w in s.nw:
		s.wx[w] += shift
		s.wy[w] = -s.wr[w]
	view.sim = s
	view.sync()


func _process(_d: float) -> bool:
	frame += 1
	if frame == 1:
		view.data = sc
		view.design = design
		_show(0)
		view._intro_on = false
	elif frame % 4 == 0:
		var k := frame / 4
		if k >= KEYS.size():
			return true
		_show(k)
	# Close on the vehicle, from the front and a little above.
	var cam: Camera3D = view._view.vp.get_camera_3d()
	var target := Vector3(0, 0.14, 0)
	var pos := target + Vector3(0.7, 0.55, 3.4) * (1.0 if frame < 28 else 1.6)
	cam.fov = 30.0
	cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	view._view.vp.size = Vector2i(780, 300)
	return false
