extends SceneTree
## Renders the home screen's background picture once, into an image that ships
## with the game (game/home.gd shows it): a level's valley and bridge from the
## home camera. Run it again whenever the valley, its light or the bridge change:
##   godot --path . --rendering-method gl_compatibility --script res://tools/render_home_bg.gd
## The picture is at the Sony's shape (9:16), the widest phone tried; narrower
## phones show its middle, cutting the sides (game/home.gd).
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Home := preload("res://game/home.gd")

const W := 1350
const H := 2400

var _v
var _f := 0


func _initialize() -> void:
	View3D.quality.on_demand = false
	View3D.quality.max_scale = 1.0
	root.size = Vector2i(W, H)
	_v = View3D.new()
	_v.size = Vector2(W, H)
	root.add_child(_v)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		var sc: Dictionary = Scenarios.HILLS[Home.SCENE]
		var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://designs/hills/%s_pool.json" % String(sc.name).to_lower().replace(" ", "_")))
		_v.data = sc
		for d in pool.designs:
			if d.id == Home.BRIDGE:
				_v.design = d
		_v.sim = Builder.build(_v.data, _v.design)
		_v._fit()
		return false
	if _f == 6:
		_v._place_camera(1.0)
		var c: Array = Home.VIEW_3D
		_v.look_from(c[0], c[1], c[2], c[3])
		return false
	if _f < 14:
		return false
	var img: Image = _v._view.vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var path := ProjectSettings.globalize_path(Home.PICTURE)
	var err := img.save_webp(path, true, 0.92)
	print("saved %s (%dx%d): %s" % [Home.PICTURE, img.get_width(), img.get_height(), error_string(err)])
	return true
