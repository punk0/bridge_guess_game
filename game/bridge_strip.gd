extends PanelContainer
## One of the four bridges on the level screen: a letter, the bridge on its
## gap (drawn from its simulation), a stress gauge and a status line. Tapping
## it emits `tapped`. The bridge's name stays hidden until the results, since
## names such as "one strong piece in light" would give the answer away.
## The drawing is style_test/scenario_card.gd for now; the 3D view replaces it.

signal tapped

const Card := preload("res://style_test/scenario_card.gd")
const Gauge := preload("res://game/stress_gauge.gd")
const View3D := preload("res://world/level_view.gd")
const UI := preload("res://game/ui_kit.gd")

const INK := Color("1E2328")
const SOFT := Color("5A636B")
const LINE := Color("D3DAD5")
const GOOD := Color("2E7D4F")

var card: Control
var gauge: Control
var status: Label
var name_label: Label
var tag: Label
var sim: RefCounted
var _box: StyleBoxFlat
var _letter: Label
## The blueprint look (level screen arg `bp`): a thin white frame on the
## paper instead of a white card.
var blueprint := false
## The frame's colour when not picked.
var line := LINE


func _init() -> void:
	_box = StyleBoxFlat.new()
	_box.bg_color = Color.WHITE
	_box.set_corner_radius_all(14)
	_box.set_content_margin_all(8)
	_box.content_margin_top = 6
	add_theme_stylebox_override("panel", _box)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_border(LINE, 2)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	_letter = _label("", 15, INK)
	top.add_child(_letter)
	name_label = _label("", 13, SOFT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	top.add_child(name_label)
	tag = _label("", 14, Color.WHITE)
	tag.add_theme_font_override("font", UI._bold())
	var tag_box := StyleBoxFlat.new()
	tag_box.bg_color = GOOD
	tag_box.set_corner_radius_all(9)
	tag_box.content_margin_left = 10
	tag_box.content_margin_right = 10
	tag_box.content_margin_top = 1
	tag_box.content_margin_bottom = 1
	tag.add_theme_stylebox_override("normal", tag_box)
	tag.visible = false
	top.add_child(tag)

	card = Card.new()
	card.keep_aspect = false
	card.play = true
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	gauge = Gauge.new()
	gauge.custom_minimum_size = Vector2(90, 8)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gauge)
	status = _label("", 13, SOFT)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(status)


## The bridge in 3D (world/level_view.gd) instead of the flat drawing.
func use_3d() -> void:
	var view := View3D.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent := card.get_parent()
	parent.add_child(view)
	parent.move_child(view, card.get_index())
	parent.remove_child(card)
	card.free()
	card = view
	_box.set_content_margin_all(4)
	_box.content_margin_top = 3


func use_blueprint() -> void:
	blueprint = true
	line = Color(1, 1, 1, 0.45)
	_box.bg_color = Color(1, 1, 1, 0.05)
	_box.set_corner_radius_all(6)
	_letter.add_theme_color_override("font_color", Color.WHITE)
	name_label.add_theme_color_override("font_color", Color("C5D7EE"))
	status.add_theme_color_override("font_color", Color("C5D7EE"))
	card.blueprint = true
	gauge.back = Color(1, 1, 1, 0.18)
	gauge.tick = Color.WHITE
	set_border(line, 1)


func setup(scenario: Dictionary, design: Dictionary, letter: String, run: RefCounted) -> void:
	_letter.text = letter
	if card is View3D:
		card.intro_delay = 0.15 * "ABCD".find(letter)
	card.data = scenario
	card.design = design
	set_sim(run)
	name_label.text = ""
	status.text = ""
	tag.visible = false
	gauge.now = 0.0
	gauge.peak = 0.0
	set_border(line, 1 if blueprint else 2)


func set_sim(run: RefCounted) -> void:
	sim = run
	card.sim = run
	card.queue_redraw()


func set_border(colour: Color, width: int) -> void:
	_box.border_color = colour
	_box.set_border_width_all(width)
	_box.shadow_size = 0


## The picked bridge: a thick frame in `colour` with a soft glow of it around.
func highlight(colour: Color) -> void:
	_box.border_color = colour
	_box.set_border_width_all(4)
	_box.shadow_color = Color(colour, 0.45)
	_box.shadow_size = 7


func show_tag(text: String, colour: Color) -> void:
	tag.text = text
	(tag.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = colour
	tag.visible = true


## After one simulation frame: redraw, gauge.
func refresh() -> void:
	if card is View3D:
		card.sync()
	else:
		card.queue_redraw()
	var now := 0.0
	for p in sim.ba.size():
		if not sim.bbroken[p] and not sim.bstub[p]:
			now = maxf(now, sim.bstress[p])
	gauge.now = now
	gauge.peak = sim.peak
	gauge.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		accept_event()


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
