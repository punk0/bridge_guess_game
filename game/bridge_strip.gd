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
var tag: Label
var sim: RefCounted
var _box: StyleBoxFlat
var _letter: LetterBadge
## The blueprint look (level screen arg `bp`): a thin white frame on the
## paper instead of a white card.
var blueprint := false
## The frame's colour when not picked.
var line := LINE


## The card's one line above the bridge never changes height, so the four
## cards keep theirs.
const LINE_H := 31.0
var _frame: Panel
var _frame_box: StyleBoxFlat
var _stage: Control
## Watch again, on the picked card after the test.
var watch_button: Button
## Its result is on the line (the gauge no longer shows).
var has_result := false


func _init() -> void:
	_box = StyleBoxFlat.new()
	_box.bg_color = Color.WHITE
	_box.set_corner_radius_all(14)
	_box.set_content_margin_all(0)
	_box.anti_aliasing = true
	add_theme_stylebox_override("panel", _box)
	# The bridge runs to the card's edges: its corners are cut to the card's.
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	# The line: letter, the stress gauge while the test runs, then the result;
	# the tag ("Your pick", "Best") at the end.
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_theme_constant_override("margin_top", 5)
	pad.custom_minimum_size = Vector2(0, LINE_H)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pad)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(top)
	_letter = LetterBadge.new()
	_letter.custom_minimum_size = Vector2(21, 21)
	_letter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_letter)
	gauge = Gauge.new()
	gauge.custom_minimum_size = Vector2(90, 8)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gauge)
	status = _label("", 13, SOFT)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.clip_text = true
	top.add_child(status)
	tag = _label("", 14, Color.WHITE)
	tag.add_theme_font_override("font", UI._bold())
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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

	# The bridge, filling the rest of the card; its name on it after the test.
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_stage)
	card = Card.new()
	card.keep_aspect = false
	card.play = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(card)

	# Watch the test again: a round button on the bridge's corner.
	watch_button = WatchAgain.new()
	watch_button.custom_minimum_size = Vector2(44, 44)
	watch_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	watch_button.offset_left = -52
	watch_button.offset_top = -52
	watch_button.offset_right = -8
	watch_button.offset_bottom = -8
	watch_button.visible = false
	_stage.add_child(watch_button)

	# The frame, drawn over the bridge.
	_frame = Panel.new()
	_frame_box = StyleBoxFlat.new()
	_frame_box.draw_center = false
	_frame_box.set_corner_radius_all(14)
	_frame_box.anti_aliasing = true
	_frame.add_theme_stylebox_override("panel", _frame_box)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	set_border(LINE, 2)


## The bridge's name on the line, before the test.
func show_name(text: String) -> void:
	status.text = text
	status.add_theme_color_override("font_color", line if blueprint else SOFT)


func use_3d() -> void:
	var view := View3D.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(view)
	_stage.move_child(view, 0)
	_stage.remove_child(card)
	card.free()
	card = view


func use_blueprint() -> void:
	blueprint = true
	line = Color(1, 1, 1, 0.45)
	_box.bg_color = Color(1, 1, 1, 0.05)
	_box.set_corner_radius_all(6)
	status.add_theme_color_override("font_color", Color("C5D7EE"))
	card.blueprint = true
	gauge.back = Color(1, 1, 1, 0.18)
	gauge.tick = Color.WHITE
	set_border(line, 1)


func setup(scenario: Dictionary, design: Dictionary, letter: String, run: RefCounted) -> void:
	_letter.letter = letter
	_letter.queue_redraw()
	if card is View3D:
		card.intro_delay = 0.15 * "ABCD".find(letter)
	card.data = scenario
	card.design = design
	set_sim(run)
	show_name("")
	has_result = false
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
	_letter.fill = INK
	_letter.queue_redraw()
	_frame_box.border_color = colour
	_frame_box.set_border_width_all(width)
	_box.shadow_size = 0
	queue_redraw()


## The picked bridge: a thick frame in `colour` with a soft glow of it around.
func highlight(colour: Color) -> void:
	_letter.fill = colour
	_letter.queue_redraw()
	_frame_box.border_color = colour
	_frame_box.set_border_width_all(4)
	_box.shadow_color = Color(colour, 0.45)
	_box.shadow_size = 7
	queue_redraw()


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


## The option's letter: bold white in a round badge, dark, or the frame's
## colour when picked.
class LetterBadge extends Control:
	var letter := ""
	var fill := Color("1E2328")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r, fill, true, -1.0, true)
		var font: Font = UI._bold()
		var px := 13
		var tw := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(c.x - tw / 2.0, c.y + (font.get_ascent(px) - font.get_descent(px)) / 2.0),
			letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)


## A round white button with a circling arrow: watch the test again.
class WatchAgain extends Button:
	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Watch again"
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 1.0
		var down := is_pressed()
		var o := Vector2(0, 2) if down else Vector2.ZERO
		if not down:
			draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.25), true, -1.0, true)
		draw_circle(c + o, r, Color.WHITE, true, -1.0, true)
		var ink := Color("2E7D4F")
		var a := r * 0.48
		# Most of a circle, then an arrowhead at its end.
		draw_arc(c + o, a, deg_to_rad(-60), deg_to_rad(230), 24, ink, 3.2, true)
		var end := c + o + Vector2.from_angle(deg_to_rad(-60)) * a
		var tangent := Vector2.from_angle(deg_to_rad(-60 + 90))
		var side := Vector2.from_angle(deg_to_rad(-60))
		var tip := end - tangent * 5.5
		draw_colored_polygon(PackedVector2Array([tip, end + side * 5.0 + tangent * 2.0, end - side * 5.0 + tangent * 2.0]), ink)
