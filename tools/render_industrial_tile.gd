extends SceneTree
## Renders Industrial's picture for the Worlds screen and the world's intro
## once, into an image that ships with the game (assets/worlds/
## tile_industrial.webp): Mill race with a whole brick arch, a bridge made for
## the picture and not one from the levels. Run it again whenever Mill race's
## set or light change:
##   godot --path . --rendering-method gl_compatibility --script res://tools/render_industrial_tile.gd
## Argument: view=yaw,pitch,distance,lift (LevelView.look_from) and out=<path> to try others.
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const F := preload("res://sim/families.gd")

const PX := Vector2i(1200, 660)
const PLACE := 100            # Mill race (Scenarios.by_index)

var _view := [17.0, 15.0, 1.2, 0.16]
var _out := "res://assets/worlds/tile_industrial.webp"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("view="):
			_view = Array(a.substr(5).split_floats(","))
		elif a.begins_with("out="):
			_out = a.substr(4)
	_run.call_deferred()


func _run() -> void:
	View3D.quality.on_demand = false
	View3D.quality.max_scale = 1.0
	root.size = PX
	var sc: Dictionary = Scenarios.by_index(PLACE)
	var v = View3D.new()
	v.size = Vector2(PX)
	root.add_child(v)
	v.data = sc
	v.design = F.arch(sc, "parabola", "push", "solid", "push")
	v.sim = Builder.build(sc, v.design)
	await process_frame
	v._fit()
	for f in 5:
		await process_frame
	v._place_camera(1.0)
	v.look_from(_view[0], _view[1], _view[2], _view[3])
	for f in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = v._view.vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var path := ProjectSettings.globalize_path(_out)
	var err := img.save_webp(path, true, 0.9)
	print("saved %s (%dx%d): %s" % [_out, img.get_width(), img.get_height(), error_string(err)])
	quit()
