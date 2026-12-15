extends SceneTree
## Renders the Worlds screen's pictures of the worlds that have a 3D set
## (all but Green hills, which uses the home picture) once, into images that
## ship with the game (assets/worlds/tile_<key>.webp), so the screen builds no
## 3D when it opens (on the Pixel 5 that froze it for 1.8 s the first time).
## Run it again whenever a world's set, light or picture style changes:
##   godot --path . --rendering-method gl_compatibility --script res://tools/render_world_tiles.gd
## The size is a little over the largest tile tried (Sony, about 3x the
## 176 x 98 point tile); the screen covers the tile with it, keeping its shape.
const Pictures := preload("res://game/world_pictures.gd")
const Worlds := preload("res://game/worlds.gd")
const WorldSelect := preload("res://game/world_select.gd")

const PX := Vector2i(560, 304)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var studio := Control.new()
	root.add_child(studio)
	for w in Worlds.LIST:
		var style := Pictures.style(w.key, WorldSelect.DISTANCE)
		if style.is_empty() or w.key == "hills":
			continue
		var tex: ImageTexture = await Pictures.render(studio, "tile:" + w.key, style, PX)
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGB8)
		var path := WorldSelect.TILE_PICTURE % w.key
		var err := img.save_webp(ProjectSettings.globalize_path(path), true, 0.9)
		print("saved %s (%dx%d): %s" % [path, img.get_width(), img.get_height(), error_string(err)])
	quit()
