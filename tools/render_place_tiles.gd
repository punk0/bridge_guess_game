extends SceneTree
## Renders a world's picture for the Worlds screen and the world's intro once,
## into an image that ships with the game (assets/worlds/tile_<world>.webp):
## one of its places with a bridge made for the picture, not one from the levels
## (Industrial: Mill race with a whole brick arch; Toy room: Rug river with a
## plastic bow hung with yarn; Mountain jungle: Waterfall with a rope
## suspension bridge between log towers). Run it again whenever that place's set or light
## changes:
##   godot --path . --rendering-method gl_compatibility --script res://tools/render_place_tiles.gd -- world=toy
## Arguments: view=yaw,pitch,distance,lift (LevelView.look_from), place=<n>
## and out=<path> to try others.
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const F := preload("res://sim/families.gd")

const PX := Vector2i(1200, 660)
const PLACES := {industrial = 100, toy = 200, jungle = 304}      # Scenarios.by_index
const VIEWS := {industrial = [17.0, 15.0, 1.2, 0.16], toy = [-18.0, 16.0, 1.22, 0.14], jungle = [17.0, 14.0, 1.2, 0.16]}

var _world := "industrial"
var _view := []
var _out := ""
var _place := -1


func _initialize() -> void:
	# A free view: a trimmed valley lacks what the cards never show.
	View3D.use_baked = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("world="):
			_world = a.substr(6)
		elif a.begins_with("view="):
			_view = Array(a.substr(5).split_floats(","))
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("place="):
			_place = int(a.substr(6))
	if _view.is_empty():
		_view = VIEWS[_world]
	if _out == "":
		_out = "res://assets/worlds/tile_%s.webp" % _world
	_run.call_deferred()


func _run() -> void:
	View3D.quality.on_demand = false
	View3D.quality.max_scale = 1.0
	root.size = PX
	var sc: Dictionary = Scenarios.by_index(PLACES[_world] if _place < 0 else _place)
	var v = View3D.new()
	v.size = Vector2(PX)
	root.add_child(v)
	v.data = sc
	if _world == "toy":
		v.design = F.bowstring(sc, 78.0, "strong", "pull", true)
	elif _world == "jungle":
		v.design = F.suspension(sc, 78.0, 62.0, "strong", "pull")
	else:
		v.design = F.arch(sc, "parabola", "push", "solid", "push")
	v.sim = Builder.build(sc, v.design)
	await process_frame
	v._fit()
	for f in 5:
		await process_frame
	(v._view.vp as SubViewport).size = PX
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
