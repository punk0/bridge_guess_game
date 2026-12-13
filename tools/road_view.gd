extends SceneTree
## How far along the road a 3D card shows, left and right of the gap, per
## scenario: with the tallest bridge in its pool (the framing that shows the
## most) at a card shape (width / height). Vehicles must start and leave
## beyond these to come and go out of view.
## Run: godot --path . --script res://tools/road_view.gd -- [aspect]

const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")

var _views := []
var _frames := 0
var _aspect := 2.91


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_aspect = float(args[0])
	for sc: Dictionary in Scenarios.HILLS:
		var slug: String = sc.name.to_lower().replace(" ", "_")
		var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://designs/hills/%s_pool.json" % slug))
		var top := INF
		var tallest: Dictionary = pool.designs[0]
		for d in pool.designs:
			for j in d.joints:
				if float(j[1]) - 15.0 < top:
					top = float(j[1]) - 15.0
					tallest = d
		var v = View3D.new()
		v.size = Vector2(300.0 * _aspect, 300.0)
		root.add_child(v)
		v.data = sc
		v.design = tallest
		v.frame_top = top
		_views.append(v)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 3:
		return false
	print("card shape %.2f : 1" % _aspect)
	for v in _views:
		v._fit()
		v._intro_on = false
		v._aim()
		var cam: Camera3D = (v._view.vp as SubViewport).get_camera_3d()
		var length: float = v.data.bays * 50.0
		var left := 0.0
		var right := length
		for x in range(0, -700, -1):
			if _shows(v, cam, float(x), 0.0):
				left = x
		for x in range(int(length), int(length) + 700):
			if _shows(v, cam, float(x), float(v.data.rise)):
				right = x
		print("  %-22s road shows from %4.0f to %4.0f (span 0 to %.0f): %3.0f before, %3.0f after" % [
			v.data.name, left, right, length, -left, right - length])
	return true


## Any part of a vehicle-sized box on the road at x shows.
func _shows(v, cam: Camera3D, x: float, road_y: float) -> bool:
	for y in [0.0, -12.0, -25.0]:
		for z in [-0.25, 0.25]:
			var p: Vector3 = (v._model as Node3D).to_global(v._p(x, road_y + y, z))
			if cam.is_position_in_frustum(p):
				return true
	return false
