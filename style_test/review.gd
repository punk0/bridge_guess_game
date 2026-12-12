extends Control
## Review sheet for a scenario's pool: every design in it, drawn on the
## scenario, with its stars under each test load. Approve or reject each; the
## choices are saved next to the designs file as <scenario>_review.json. After
## rejecting, run tools/generate.gd <scenario> pool to refill the pool.

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Draw := preload("res://world/round_draw.gd")
const Sets := preload("res://world/material_sets.gd")
const Card := preload("res://style_test/scenario_card.gd")

const FILE := "res://designs/hills/brook"

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const MID := Color("C98A1B")
const BAD := Color("B23A2E")
const FAINT := Color("B9C0C4")

var scroll: ScrollContainer
var _review := {}
var _summary: Label
var _pool: Dictionary


func _ready() -> void:
	_pool = JSON.parse_string(FileAccess.get_file_as_string(FILE + "_pool.json"))
	var sc: Dictionary = {}
	for s in Scenarios.HILLS:
		if s.name == _pool.scenario:
			sc = s
	if FileAccess.file_exists(_review_path()):
		_review = JSON.parse_string(FileAccess.get_file_as_string(_review_path()))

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

	list.add_child(_label("Review · %s pool" % _pool.scenario, 24, INK))
	list.add_child(_label("%d designs. Each play of a level draws a test load and four of them: one that gets 0 stars under it, one 1, one 2 and one 3." % _pool.designs.size(), 13, SOFT))
	var cov := Draw.coverage(_pool)
	var lines := []
	for tier in ["1", "2", "3"]:
		var c: Dictionary = cov[tier]
		lines.append("Tier %s: %d of %d loads can make a round, %s different rounds" % [tier, c.usable, c.loads,
			_big(c.rounds)])
	list.add_child(_label("\n".join(lines), 13, INK))
	var legend := []
	for slot in _pool.loads.size():
		var li: int = _pool.loads[slot]
		legend.append("%d · %s  (tier %d+)" % [slot + 1, Loads.text(li), Loads.HILLS[li].tier])
	list.add_child(_label("Loads, three vehicles each, heavier in turn:\n" + "\n".join(legend), 12, SOFT))
	list.add_child(_label("Under each design: its stars under each load. Faint: too close to call for any tier.", 12, SOFT))
	_summary = _label("", 14, INK)
	list.add_child(_summary)
	var n := 1
	for d in _pool.designs:
		list.add_child(_card(n, sc, d))
		n += 1
	_update_summary()
	# For screenshots: scroll=<pixels> after --.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scroll="):
			await get_tree().process_frame
			await get_tree().process_frame
			scroll.scroll_vertical = int(a.trim_prefix("scroll="))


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
	# Stars under each load.
	var grid := GridContainer.new()
	grid.columns = 4          # one row per tier's new loads
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	for slot in d.labels.size():
		var lab: Dictionary = d.labels[slot]
		var stars := int(lab.stars)
		var text := "%d %s" % [slot + 1, "★".repeat(stars) + "☆".repeat(3 - stars)]
		var colour := GOOD if stars == 3 else (BAD if stars == 0 else MID)
		if not Draw.qualifies(lab, 3):
			colour = FAINT
		if lab.fell:
			text = "%d fell" % (slot + 1)
		var cell := _label(text, 13, colour)
		cell.autowrap_mode = TextServer.AUTOWRAP_OFF
		cell.custom_minimum_size = Vector2(68, 0)
		grid.add_child(cell)
	col.add_child(grid)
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


func _big(x: float) -> String:
	if x >= 1e6:
		return "%.1f million" % (x / 1e6)
	if x >= 1e3:
		return "%d thousand" % roundi(x / 1e3)
	return str(int(x))


func _materials(d: Dictionary) -> String:
	var parts := []
	for role in ["light", "strong", "pull", "push"]:
		if d.materials.has(role):
			parts.append("%s %d" % [_role_name(role), d.materials[role]])
	return ", ".join(parts) if not parts.is_empty() else "Road only"


## Green hills names for the roles.
func _role_name(role: String) -> String:
	var i := ["light", "strong", "pull", "push"].find(role)
	for w in Sets.WORLDS:
		if w.key == "hills" and i >= 0:
			return w.sets[i][0]
	return role


func _update_summary() -> void:
	var yes := 0
	var no := 0
	for d in _pool.designs:
		var st: String = _review.get(d.id, "")
		if st == "approved":
			yes += 1
		elif st == "rejected":
			no += 1
	_summary.text = "Approved %d · Rejected %d · Not reviewed %d" % [yes, no, _pool.designs.size() - yes - no]


func _save() -> void:
	var f := FileAccess.open(_review_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(_review, "\t"))
	f.close()
	_update_summary()


func _review_path() -> String:
	return FILE + "_review.json"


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
