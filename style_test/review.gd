extends Control
## Review sheet: the designs picked for one level, each drawn on its scenario
## with what the simulation found on all three runs. Approve or reject each;
## the choices are saved next to the designs file as <scenario>_review.json.

const Scenarios := preload("res://world/scenarios.gd")
const Sets := preload("res://world/material_sets.gd")
const Card := preload("res://style_test/scenario_card.gd")

const FILE := "res://designs/hills/brook.json"

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const BAD := Color("B23A2E")

var scroll: ScrollContainer
var _review := {}
var _summary: Label
var _ids: Array = []
var level := 1
var _data: Dictionary
var _sc: Dictionary
var _by_id := {}
var _list: VBoxContainer
var _heading: Label
var _intro: Label
var _tabs := []


func _ready() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for s in Scenarios.HILLS:
		if s.name == _data.scenario:
			_sc = s
	if FileAccess.file_exists(_review_path()):
		_review = JSON.parse_string(FileAccess.get_file_as_string(_review_path()))
	for d in _data.designs:
		_by_id[d.id] = d
	for a in OS.get_cmdline_user_args():
		if a.begins_with("level="):
			level = int(a.trim_prefix("level="))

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

	_heading = _label("", 24, INK)
	list.add_child(_heading)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	list.add_child(tabs)
	for r in 3:
		var b := _button("Run %d" % (r + 1))
		b.custom_minimum_size = Vector2(90, 40)
		b.pressed.connect(func(): _show(r + 1))
		tabs.add_child(b)
		_tabs.append(b)
	_intro = _label("", 13, SOFT)
	list.add_child(_intro)
	_summary = _label("", 14, INK)
	list.add_child(_summary)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	list.add_child(_list)
	_show(level)


func _show(which: int) -> void:
	level = which
	_ids = _data.levels[str(level)]
	for i in _tabs.size():
		_tint(_tabs[i], INK if i + 1 == level else Color("D9DED9"), i + 1 == level)
	_heading.text = "Review · %s, run %d" % [_data.scenario, level]
	_intro.text = "Convoy: %s. %d candidates labelled; these %d have clear results and vary%s." % [
		Scenarios.convoy_text(_sc.runs[level - 1]), _data.candidates, _ids.size(),
		"" if level == 1 else ", with the surprising ones first"]
	for c in _list.get_children():
		c.queue_free()
	var n := 1
	for id in _ids:
		_list.add_child(_card(n, _sc, _by_id[id]))
		n += 1
	if scroll:
		scroll.scroll_vertical = 0
	_update_summary()


func _card(n: int, sc: Dictionary, d: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(14)
	box.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	col.add_child(_label("%d · %s" % [n, d.name], 17, INK))
	var info := _materials(d)
	if d.get("variant", "") != "":
		info += " · " + d.variant
	col.add_child(_label(info, 13, SOFT))
	var card := Card.new()
	card.data = sc
	card.design = d
	col.add_child(card)
	for r in d.runs.size():
		var res: Dictionary = d.runs[r]
		var convoy := Scenarios.convoy_text(sc.runs[r])
		var l := _label("Run %d · %s: %s" % [r + 1, convoy, _outcome(res)], 13 if r + 1 != level else 14,
			INK if r + 1 == level else SOFT)
		if r + 1 == level:
			l.add_theme_color_override("font_color", GOOD if res.stars == res.of else BAD)
		col.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var yes := _button("Approve")
	var no := _button("Reject")
	row.add_child(yes)
	row.add_child(no)
	col.add_child(row)
	var paint := func() -> void:
		var state: String = _review.get(d.id, "")
		_tint(yes, GOOD if state == "approved" else Color("D9DED9"), state == "approved")
		_tint(no, BAD if state == "rejected" else Color("D9DED9"), state == "rejected")
	yes.pressed.connect(func():
		_review[d.id] = "" if _review.get(d.id, "") == "approved" else "approved"
		paint.call()
		_save())
	no.pressed.connect(func():
		_review[d.id] = "" if _review.get(d.id, "") == "rejected" else "rejected"
		paint.call()
		_save())
	paint.call()
	return panel


func _outcome(res: Dictionary) -> String:
	var text := _result(res)
	if res.has("margin"):
		text += " · margin %d%%" % roundi(res.margin * 100.0)
	return text


func _result(res: Dictionary) -> String:
	if res.stars == res.of:
		return "holds (peak %d%% of breaking)" % roundi(res.peak * 100.0)
	var text := "%d of %d across" % [res.stars, res.of]
	if res.fell:
		return "falls on its own before any vehicle"
	if res.why != "":
		text += "; first break: %s at %.1f s" % [_role_name(res.why.get_slice(" ", 0)), res.first_break]
	return text


func _materials(d: Dictionary) -> String:
	var parts := []
	for role in ["light", "strong", "pull", "push"]:
		if d.materials.has(role):
			parts.append("%s %d" % [_role_name(role), d.materials[role]])
	return ", ".join(parts) if not parts.is_empty() else "Road only"


## Green hills names for the roles.
func _role_name(role: String) -> String:
	if role == "road":
		return "road"
	var i := ["light", "strong", "pull", "push"].find(role)
	for w in Sets.WORLDS:
		if w.key == "hills" and i >= 0:
			return w.sets[i][0]
	return role


func _update_summary() -> void:
	var yes := 0
	var no := 0
	for id in _ids:
		var st: String = _review.get(id, "")
		if st == "approved":
			yes += 1
		elif st == "rejected":
			no += 1
	_summary.text = "Approved %d · Rejected %d · Not reviewed %d" % [yes, no, _ids.size() - yes - no]


func _save() -> void:
	var f := FileAccess.open(_review_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(_review, "\t"))
	f.close()
	_update_summary()


func _review_path() -> String:
	return FILE.get_basename() + "_review.json"


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.add_theme_font_size_override("font_size", 15)
	return b


func _tint(b: Button, colour: Color, on: bool) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = colour if state != "hover" else colour.lightened(0.08)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state, sb)
	var text_colour := Color.WHITE if on else INK
	b.add_theme_color_override("font_color", text_colour)
	b.add_theme_color_override("font_hover_color", text_colour)
	b.add_theme_color_override("font_pressed_color", text_colour)
	b.add_theme_color_override("font_focus_color", text_colour)
