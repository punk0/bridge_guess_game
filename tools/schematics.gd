extends SceneTree
## A sheet of a world's places as 2D schematics (style_test/scenario_card.gd),
## each with its idea and an easy level's three tests.
## Run: godot --path . --rendering-method gl_compatibility --script
##   res://tools/schematics.gd -- [world=toy|jungle] out=/abs/sheet.png
const Scenarios := preload("res://world/scenarios.gd")
const Card := preload("res://style_test/scenario_card.gd")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const W := 700.0


## Three tests side by side: what crosses, and on which deck.
class Tests extends Control:
	var tests := []
	var two := false
	func _ready() -> void:
		custom_minimum_size = Vector2(0, 92 if two else 50)
	func _draw() -> void:
		var f := ThemeDB.fallback_font
		for i in 3:
			var x := size.x * i / 3.0
			var w := size.x / 3.0 - 8.0
			draw_rect(Rect2(x, 0, w, size.y), Color("F4F6F3"))
			draw_string(f, Vector2(x + 8, 18), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, SOFT)
			for part: String in String(tests[i]).split(" & "):
				var low := part.begins_with("low ")
				var y := 82.0 if low else 40.0
				part = part.trim_prefix("low ").trim_prefix("top ")
				var at := x + w - 12.0
				for key in part.split("+"):
					at -= Card.draw_toy(self, key, Vector2(at, y), 1.15 if key.begins_with("to") or key.begins_with("tr") else 1.0) + 10.0
			for y in ([40.0, 82.0] if two else [40.0]):
				draw_line(Vector2(x + 22, y), Vector2(x + w - 6, y), Color("8A9299"), 2.0)


func _initialize() -> void:
	_go.call_deferred()


func _label(text: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _go() -> void:
	var out := "user://schematics.png"
	var places := Scenarios.TOYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a == "world=jungle":
			places = Scenarios.JUNGLE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	var vp := SubViewport.new()
	vp.size = Vector2i(int(W) * 2 + 60, 3000)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color("E3E8E4")
	bg.size = vp.size
	vp.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(20, 20)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	vp.add_child(grid)
	var i := 0
	for sc: Dictionary in places:
		i += 1
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(W, 0)
		col.add_theme_constant_override("separation", 6)
		grid.add_child(col)
		var kind := "Double decker" if sc.has("deck2") else ("Rail" if sc.deck == "rail" else "Road")
		col.add_child(_label("%d. %s  ·  %s  ·  %d bays%s" % [i, sc.name, kind, sc.bays, (", up %d" % roundi(-sc.rise / 50.0) if sc.rise < 0.0 else (", down %d" % roundi(sc.rise / 50.0) if sc.rise > 0.0 else ""))], 22, INK))
		var text := _label(sc.idea, 15, SOFT)
		text.custom_minimum_size = Vector2(W, 42)
		col.add_child(text)
		var card := Card.new()
		card.data = sc
		card.keep_aspect = false
		card.custom_minimum_size = Vector2(W, 300)
		col.add_child(card)
		var t := Tests.new()
		t.tests = sc.tests
		t.two = sc.has("deck2")
		col.add_child(t)
	for k in 6:
		RenderingServer.force_draw(false)
		await process_frame
	var img := vp.get_texture().get_image()
	img = img.get_region(Rect2i(0, 0, img.get_width(), mini(img.get_height(), int(grid.position.y + grid.size.y) + 20)))
	img.save_png(out)
	print("sheet %s" % img.get_size())
	quit()
