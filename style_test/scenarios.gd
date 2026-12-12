extends Control
## Scenarios: every green hills scenario as a card with its name, what it
## tests, a side view of the gap and the convoy. For review only.

const Scenarios := preload("res://world/scenarios.gd")
const Card := preload("res://style_test/scenario_card.gd")
const Loads := preload("res://world/loads.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")

var scroll: ScrollContainer


var _frame := 0


## For screenshots: with "tour" after --, scroll a page per frame and print
## each frame's scroll position, then quit.
func _process(_delta: float) -> void:
	if not "tour" in OS.get_cmdline_user_args():
		return
	_frame += 1
	if _frame < 3:
		return
	var page := int(scroll.size.y)
	var bar := scroll.get_v_scroll_bar()
	var at := mini((_frame - 3) * page, int(bar.max_value - page))
	print("frame %d scroll %d of %d" % [Engine.get_frames_drawn(), at, int(bar.max_value)])
	if scroll.scroll_vertical >= int(bar.max_value - page) and _frame > 3:
		get_tree().quit()
	scroll.scroll_vertical = at


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	scroll = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	margin.add_child(list)

	list.add_child(_label("Green hills · scenarios", 26, INK))
	list.add_child(_label("Red ring: anchor. Dashed line: the road to bridge, one dot per joint. Orange: keep clear. Brown hatch: soft ground, no pins.", 13, SOFT))
	var i := 1
	for sc in Scenarios.HILLS:
		list.add_child(_card(i, sc))
		i += 1


func _card(i: int, sc: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(14)
	box.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(_label("%d · %s" % [i, sc.name], 19, INK))
	col.add_child(_label(sc.idea, 13, SOFT))
	var card := Card.new()
	card.data = sc
	col.add_child(card)
	col.add_child(_label("Loads: %d of the Green hills test loads" % Loads.for_scenario(sc).size(), 13, INK))
	return panel


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
