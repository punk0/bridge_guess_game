extends SceneTree
## Contact sheet of candidate world thumbnails, for choosing a picture.
## Run: godot --path . --write-movie <dir>/t.png --fixed-fps 30 --quit-after 20 --script res://tools/thumb_lab.gd -- <world key> [name,name,...]
## Up to five candidates (game/world_pictures.gd, candidates), one above the
## other at the tile's shape, each with its name.

const SceneView := preload("res://world/scene_view.gd")
const Pictures := preload("res://game/world_pictures.gd")

const W := 370.0              # canvas units; the pictures render at twice this
const H := 162.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var key: String = args[0] if args.size() > 0 else "hills"
	var only: Array = Array(args[1].split(",")) if args.size() > 1 else []
	var holder := Control.new()
	root.add_child(holder)
	var bg := ColorRect.new()
	bg.color = Color("1E4E8C")
	bg.size = Vector2(4000, 4000)
	holder.add_child(bg)
	var i := 0
	for c in Pictures.candidates(key):
		if not only.is_empty() and not c.name in only:
			continue
		var cell := Control.new()
		cell.position = Vector2(10, 4 + i * (H + 6))
		cell.size = Vector2(W, H)
		cell.clip_contents = true
		holder.add_child(cell)
		var view := SceneView.make(c.style, cell, "truss")
		view.vp.size = Vector2i(int(W * 2), int(H * 2))
		var l := Label.new()
		l.text = " %s " % c.name
		l.position = Vector2(4, 4)
		l.add_theme_font_size_override("font_size", 11)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.55)
		l.add_theme_stylebox_override("normal", sb)
		cell.add_child(l)
		i += 1
