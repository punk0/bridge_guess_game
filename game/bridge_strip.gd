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
var _stars: HBoxContainer
var tag: Label
var sim: RefCounted
var _box: StyleBoxFlat
var _letter: LetterBadge
## The blueprint look (level screen arg `bp`): a thin white frame on the
## paper instead of a white card.
var blueprint := false
## The frame's colour when not picked.
var line := LINE


## The chips over the bridge's top edge: their row's height.
const LINE_H := 26.0
var _frame: Panel
var _frame_box: StyleBoxFlat
## How far the picked card's border reaches past the card's edge.
const FRAME_OUT := 6
var _stage: Control
## On the picked card after the test: watch it again, and try the level again
## (its text set by the level screen: free, an ad, or none left).
var watch_button: Pill
var share_button: Pill
var try_button: Pill
var _chip_box: StyleBoxFlat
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

	# The bridge fills the card. Over its top edge: a chip with the letter, the
	# stress gauge while a replay runs and the name or the result; the tag
	# ("Your pick", "Best") on the right.
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	pad.offset_bottom = LINE_H + 6.0
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(top)
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var chip_box := StyleBoxFlat.new()
	chip_box.bg_color = Color(1, 1, 1, 0.93)
	chip_box.set_corner_radius_all(int(LINE_H / 2.0))
	chip_box.content_margin_left = 3
	chip_box.content_margin_right = 11
	chip_box.content_margin_top = 2
	chip_box.content_margin_bottom = 2
	chip_box.shadow_color = Color(0, 0, 0, 0.18)
	chip_box.shadow_size = 3
	chip_box.shadow_offset = Vector2(0, 1)
	chip_box.anti_aliasing = true
	chip.add_theme_stylebox_override("panel", chip_box)
	_chip_box = chip_box
	top.add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	_letter = LetterBadge.new()
	_letter.custom_minimum_size = Vector2(21, 21)
	_letter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_letter)
	gauge = Gauge.new()
	gauge.custom_minimum_size = Vector2(90, 8)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gauge)
	_stars = HBoxContainer.new()
	_stars.add_theme_constant_override("separation", 1)
	_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars.visible = false
	status = _label("", 13, SOFT)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(status)
	row.add_child(_stars)
	# The letter alone (a bridge in play that isn't the pick) is a round chip.
	status.visibility_changed.connect(_fit_chip)
	gauge.visibility_changed.connect(_fit_chip)
	_fit_chip.call_deferred()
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

	card = Card.new()
	card.keep_aspect = false
	card.play = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(card)
	_stage.add_child(pad)

	# After the test, at the bottom left: the highest stress it reached.
	_most = PanelContainer.new()
	_most.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var most_box: StyleBoxFlat = chip_box.duplicate()
	most_box.set_corner_radius_all(10)
	most_box.content_margin_left = 9
	most_box.content_margin_right = 9
	_most.add_theme_stylebox_override("panel", most_box)
	var most_row := HBoxContainer.new()
	most_row.add_theme_constant_override("separation", 6)
	most_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_most.add_child(most_row)
	_most_bar = Gauge.new()
	_most_bar.custom_minimum_size = Vector2(44, 7)
	_most_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_most_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	most_row.add_child(_most_bar)
	_most_text = _label("", 12, INK)
	most_row.add_child(_most_text)
	_most.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_most.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_most.offset_left = 8
	_most.offset_bottom = -8
	_most.offset_top = -8
	_most.visible = false
	_stage.add_child(_most)

	# After the test, on the pick: share, try again and watch again, in a row
	# across the middle of the picture (the view matters less by then).
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	acts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acts.set_anchors_preset(Control.PRESET_CENTER)
	acts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	acts.grow_vertical = Control.GROW_DIRECTION_BOTH
	# A little below the middle, clear of the name tag at the top.
	acts.offset_top = 12
	acts.offset_bottom = 12
	_stage.add_child(acts)
	_acts = acts
	acts.resized.connect(fit_actions)
	_stage.resized.connect(fit_actions)
	share_button = Pill.new("share", "Share", Color("6D4AB8"))
	share_button.visible = false
	acts.add_child(share_button)
	try_button = Pill.new("retry", "Try again", Color("2F5FA8"))
	try_button.visible = false
	acts.add_child(try_button)
	watch_button = Pill.new("play", "Watch again", Color("2E7D4F"))
	watch_button.visible = false
	acts.add_child(watch_button)
	for b in [share_button, try_button, watch_button]:
		b.words_changed.connect(fit_actions)
		b.visibility_changed.connect(fit_actions)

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


var _acts: HBoxContainer
var _most: PanelContainer
var _most_bar: Control
var _most_text: Label


## The highest stress the bridge reached over its tests, as a share of
## breaking (a bridge with a broken piece reached all of it). Only with the
## results: during a test it would tell whether the next one holds.
func show_most(on: bool) -> void:
	_most.visible = on
	if not on:
		return
	var f := 1.0 if sim.bbroken.has(1) else minf(sim.peak, 0.99)
	_most_bar.now = f
	_most_bar.peak = f
	_most_bar.queue_redraw()
	_most_text.text = "Max stress %d%%" % roundi(f * 100.0)
var _flash: PanelContainer


## The buttons across the card, fitted to its width: their words get smaller
## (down to 12 px) when they are too long, as they may be in other languages,
## and as a last resort buttons show their icon alone, from the left.
func fit_actions() -> void:
	if _acts == null or _stage == null or _stage.size.x < 10.0:
		return
	var shown: Array = _acts.get_children().filter(func(b): return b.visible)
	if shown.is_empty():
		return
	var room := _stage.size.x - 16.0 - 8.0 * (shown.size() - 1)
	for p in range(Pill.PX, 11, -1):
		var total := 0.0
		for b in shown:
			total += b.width_at(p, true)
		if total <= room:
			for b in shown:
				b.set_fit(p, true)
			return
	# Still too wide at the smallest size: icons alone, from the left.
	var with_words: Array = shown.duplicate()
	for b in shown:
		var total := 0.0
		for o in shown:
			total += o.width_at(12, o in with_words)
		if total <= room:
			break
		with_words.erase(b)
	for b in shown:
		b.set_fit(12, b in with_words)


## A short message over the card for a moment (as "coming soon").
func flash(text: String) -> void:
	if _flash == null:
		_flash = PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.12, 0.15, 0.85)
		box.set_corner_radius_all(14)
		box.content_margin_left = 14
		box.content_margin_right = 14
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		_flash.add_theme_stylebox_override("panel", box)
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_flash.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_flash.offset_top = 46
		_flash.add_child(UI.label("", 14, Color.WHITE, true))
		_stage.add_child(_flash)
	(_flash.get_child(0) as Label).text = text
	_flash.visible = true
	_flash.modulate.a = 1.0
	var tw := _flash.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_flash, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): _flash.visible = false)


## The bridge's name on the line, before the test.
func show_name(text: String) -> void:
	status.text = text
	status.visible = text != ""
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
	show_stars(0, 0)
	tag.visible = false
	gauge.now = 0.0
	gauge.peak = 0.0
	set_border(line, 1 if blueprint else 2)


## Covers the bridge (and puts away the last one's result) while the next
## level's is built; `uncover` fades the cover away.
func cover(letter: String) -> void:
	_letter.letter = letter
	_letter.queue_redraw()
	if _cover == null:
		_cover = ColorRect.new()
		_cover.color = Color("DCEAF0")
		_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_stage.add_child(_cover)
		_stage.move_child(_cover, card.get_index() + 1)
	_cover.modulate.a = 1.0
	_cover.visible = true
	show_most(false)
	show_name("")
	show_stars(0, 0)
	tag.visible = false
	has_result = false
	set_border(line, 1 if blueprint else 2)


func uncover() -> void:
	if _cover == null or not _cover.visible:
		return
	var tw := _cover.create_tween()
	tw.tween_property(_cover, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func(): _cover.visible = false)


var _cover: ColorRect


func set_sim(run: RefCounted) -> void:
	sim = run
	card.sim = run
	card.queue_redraw()


func set_border(colour: Color, width: int) -> void:
	_letter.fill = INK
	_letter.queue_redraw()
	_frame_box.border_color = colour
	_frame_box.set_border_width_all(width)
	_frame_box.set_expand_margin_all(0)
	_frame_box.set_corner_radius_all(14)
	_box.shadow_size = 0
	queue_redraw()


## The picked bridge: a thick frame in `colour` with a soft glow of it around.
func highlight(colour: Color) -> void:
	_letter.fill = colour
	_letter.queue_redraw()
	_frame_box.border_color = colour
	# Thick, and reaching past the card's edge: the 3D view's square corners
	# show outside the rounded clip on phones, and this covers them. Out by
	# FRAME_OUT with the radius grown to match, the band takes in the view's
	# corner (14 * (sqrt 2 - 1) = 5.8 needed).
	_frame_box.set_border_width_all(FRAME_OUT + 6)
	_frame_box.set_expand_margin_all(FRAME_OUT)
	_frame_box.set_corner_radius_all(14 + FRAME_OUT)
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

## The result's stars after the status: n of `of` filled (0 of 0: none).
## Drawn, not typed (see UI.star_mark).
func show_stars(n: int, of: int, full := Color("FFB81C"), empty := Color("7A8580")) -> void:
	while _stars.get_child_count() < of:
		_stars.add_child(UI.star_mark(13, false, empty))
	for i in _stars.get_child_count():
		var m = _stars.get_child(i)
		m.visible = i < of
		m.full = i < n
		m.colour = full if i < n else empty
	_stars.visible = of > 0


func _fit_chip() -> void:
	var alone := not status.visible and not gauge.visible
	_chip_box.content_margin_right = 3 if alone else 11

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


## A white pill on the bridge: a round mark and the words. "play" (watch the
## test again) and "retry" (try the level again) differ in mark and colour, so
## watching never reads as trying again.
class Pill extends Button:
	var kind := "play"
	var words := ""
	## A small tag on the icon (try again's "AD" when it costs an ad), or "".
	var badge := "":
		set(v):
			badge = v
			queue_redraw()
	var ink := Color("2E7D4F")
	const PX := 16
	const H := 42.0
	## The words' size, smaller when the row is short of room (fit_row), and
	## whether they show at all (an icon alone as the last resort).
	var px := PX
	var show_words := true
	## Emitted when the words change, so the row fits itself again.
	signal words_changed

	func _init(k := "play", w := "", colour := Color("2E7D4F")) -> void:
		kind = k
		ink = colour
		flat = true
		focus_mode = Control.FOCUS_NONE
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
		set_words(w)

	## The words; the pill sizes to them.
	func set_words(w: String) -> void:
		words = w
		var font: Font = UI._bold()
		custom_minimum_size = Vector2(width_at(px, show_words), H)
		modulate.a = 0.5 if disabled else 1.0
		queue_redraw()
		words_changed.emit()

	## The pill's width with its words at size `p` (or the icon alone).
	func width_at(p: int, with_words: bool) -> float:
		if not with_words or words == "":
			return H
		return UI._bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x + H + 14.0

	func set_fit(p: int, with_words: bool) -> void:
		if p == px and with_words == show_words:
			return
		px = p
		show_words = with_words
		custom_minimum_size = Vector2(width_at(px, show_words), H)
		queue_redraw()

	func _draw() -> void:
		modulate.a = 0.5 if disabled else 1.0
		var down := is_pressed()
		var o := Vector2(0, 2) if down else Vector2.ZERO
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.set_corner_radius_all(int(size.y / 2.0))
		box.anti_aliasing = true
		if not down:
			box.shadow_color = Color(0, 0, 0, 0.28)
			box.shadow_size = 3
			box.shadow_offset = Vector2(0, 2)
		draw_style_box(box, Rect2(o, size - Vector2(0, 2)))
		var h := size.y - 2.0
		var c := o + Vector2(h / 2.0 + 2.0, h / 2.0)
		var r := h / 2.0 - 5.0
		draw_circle(c, r, ink, true, -1.0, true)
		if kind == "play":
			var s := r * 0.5
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s * 1.1, 0), c + Vector2(-s * 0.7, s)]), Color.WHITE)
		elif kind == "share":
			# Three linked dots: one left, two right.
			var a := c + Vector2(-r * 0.36, 0)
			var b := c + Vector2(r * 0.34, -r * 0.4)
			var d := c + Vector2(r * 0.34, r * 0.4)
			draw_line(a, b, Color.WHITE, 1.8, true)
			draw_line(a, d, Color.WHITE, 1.8, true)
			for p in [a, b, d]:
				draw_circle(p, r * 0.2, Color.WHITE, true, -1.0, true)
		else:
			# A circular arrow.
			var ar := r * 0.5
			draw_arc(c, ar, deg_to_rad(-60.0), deg_to_rad(220.0), 20, Color.WHITE, 2.2, true)
			var tip := c + Vector2(cos(deg_to_rad(-60.0)), sin(deg_to_rad(-60.0))) * ar
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-4.2, -1.6), tip + Vector2(2.4, -3.4), tip + Vector2(1.4, 3.2)]), Color.WHITE)
		var font: Font = UI._bold()
		if show_words:
			draw_string(font, o + Vector2(h + 3.0, h / 2.0 + (font.get_ascent(px) - font.get_descent(px)) / 2.0),
				words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
		if badge != "":
			# On the icon's lower right (the arrow's head is at its top right).
			UI.draw_ad_tag(self, c + Vector2(r * 0.7, r * 0.85), 9)
