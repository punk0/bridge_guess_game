extends Control
## The world intro: the world's name, a picture, and its four bridge materials,
## introduced once here so the level screen needs no key. "Play" goes on to
## the next level.

const Card := preload("res://style_test/scenario_card.gd")
const Sample := preload("res://game/material_sample.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Levels := preload("res://world/levels.gd")
const Progress := preload("res://game/progress.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")

## What each material does, in the words a player needs (values in
## sim/bridge_sim.gd: steel is about 2.5 times as strong as timber and twice as
## heavy; cable is the lightest; stone is the strongest when pushed and the
## heaviest).
const MATERIALS := [
	["light", "Timber", "Light. Takes pushing and pulling."],
	["strong", "Steel", "Much stronger than timber, and twice as heavy."],
	["pull", "Cable", "Very light, but it only pulls: pushed, it goes slack."],
	["push", "Stone", "The strongest when pushed, and the heaviest. Pulled, it comes apart."],
]

## The picture: a made-up bridge over the Brook using all four materials. Not
## one of the designs the levels draw, so it gives nothing away.
const PICTURE := {
	joints = [[100.0, -52.0], [0.0, 40.0], [200.0, 40.0]],
	pieces = [[0, 5, "strong"], [5, 4, "strong"], [5, 2, "light"], [1, 5, "pull"], [3, 5, "pull"],
		[6, 1, "push"], [7, 3, "push"]],
}


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	page.add_child(top)
	var back := Button.new()
	back.text = "‹ Worlds"
	back.flat = true
	back.add_theme_font_size_override("font_size", 15)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		back.add_theme_color_override(c, SOFT)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://game/world_select.tscn"))
	top.add_child(back)
	top.add_child(_label("World 1", 15, SOFT))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	top.add_child(_label("★ %d of %d" % [Progress.total(), Levels.hills().size() * 3], 15, SOFT))
	page.add_child(_label("Green hills", 32, INK))
	page.add_child(_wrapped("Farmland, rivers and gorges. Ten crossings, each played three times, harder every time.", 15, SOFT))

	var frame := _panel(10)
	frame.custom_minimum_size = Vector2(0, 170)
	page.add_child(frame)
	var pic := Card.new()
	pic.data = Scenarios.HILLS[0]
	pic.design = PICTURE
	pic.keep_aspect = false
	pic.play = true
	frame.add_child(pic)

	page.add_child(_label("The materials", 18, INK))
	var mats := _panel(12)
	page.add_child(mats)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	mats.add_child(list)
	for m in MATERIALS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var sample := Sample.new()
		sample.role = m[0]
		sample.custom_minimum_size = Vector2(64, 24)
		sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sample)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		text.add_child(_label(m[1], 16, INK))
		text.add_child(_wrapped(m[2], 14, SOFT))

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(fill)
	page.add_child(_wrapped("Pick the bridge that lasts longest. Every vehicle it carries over is a star.", 15, INK))
	var lv: Dictionary = Levels.hills()[Progress.level]
	var play := _button("Play" if Progress.best.is_empty() else "Play level %d · %s" % [Progress.level + 1,
		Levels.text(lv)])
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://game/level_screen.tscn"))
	page.add_child(play)


func _panel(pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(14)
	box.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", box)
	return p


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 17)
	for st in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = GOOD.darkened(0.12) if st == "pressed" else (GOOD.lightened(0.06) if st == "hover" else GOOD)
		box.draw_center = st != "focus"
		box.set_corner_radius_all(12)
		b.add_theme_stylebox_override(st, box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	return b


func _wrapped(text: String, px: int, colour: Color) -> Label:
	var l := _label(text, px, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
