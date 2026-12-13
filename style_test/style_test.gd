extends Control
## Style test: the same bridge drawn in several settings and rendering styles,
## at close to the real size of the game's strips. Tap a strip to see it large.

const Model := preload("res://world/workbench_model.gd")
const SceneView := preload("res://world/scene_view.gd")

const STRIP_H := 112.0
const TAGS := "ABCDEFGHIJKL"
const INK := Color("14262B")

const OUTDOOR := SceneView.OUTDOOR

var styles := [
	_wasteland({name = "Wasteland: scrap wood", member = "scrap_wood", design = "truss"}),
	_wasteland({name = "Wasteland: scrap steel", member = "scrap_steel", design = "truss"}),
	_wasteland({name = "Wasteland: scrap steel and chains", member = "scrap_steel", pull = "chain", design = "string"}),
	_wasteland({name = "Wasteland: aged concrete", push = "old_concrete", deck = "old_concrete", design = "arch"}),
	_hills({name = "Green hills: timber", member = "timber", design = "truss"}),
	_hills({name = "Green hills: steel", design = "truss"}),
	_hills({name = "Green hills: steel and cables", design = "string"}),
	_hills({name = "Green hills: stone", push = "stone", deck = "stone", design = "arch"}),
	SceneView.LAB,
	SceneView.MOON,
	SceneView.TOY,
]

## Not shown. A dusk version of the canyon (low sun, haze, glow, street lamps,
## headlights). Set aside on 2026-12-12; add it to `styles` to see it again.
const DUSK_CANYON := {
		name = "Canyon, dusk", bg = Color("F2A46C"), scene = "canyon", vehicle = "pickup",
		dusk = true, glow = true, mirror_strength = 0.45,
		fog_begin = 8.0, fog_end = 24.0,
		ambient = 0.8, ambient_color = Color("8C8FDC"), sun = 1.6,
		sun_color = Color("FF9550"), sun_dir = Vector3(0.8, -0.32, 0.45), shadows = true,
	}

## Not shown. The green hills valley in the smooth style, built to compare with the
## faceted one. Faceted was chosen on 2026-12-12.
const SMOOTH_HILLS := {
		name = "Green hills, smooth", bg = Color("CFE6F2"), scene = "hills_smooth", vehicle = "pickup",
		fog_begin = 12.0, fog_end = 32.0,
		ambient = 0.55, ambient_color = Color("BCD0F2"), sun = 1.05,
		sun_color = Color("FFF1D6"), sun_dir = Vector3(0.6, -0.78, -0.4), shadows = true, shadow_blur = 2.0,
	}

## Not shown. The moon in the smooth style, set aside with the smooth hills.
const SMOOTH_MOON := {
		name = "Moon, smooth", bg = Color("0B0D1A"), scene = "moon_smooth", vehicle = "rover",
		ambient = 0.36, ambient_color = Color("93A4FF"), sun = 1.3,
		sun_dir = Vector3(-0.66, -0.66, 0.3), shadows = true, shadow_blur = 0.6,
		piece_colors = {
			stick = Color("E6E9EE"), deck = Color("AEB6C2"),
			pin = Color("F08A2C"), string = Color("F2C230"),
		},
	}

## Edge treatments tried on 2026-12-12 and not chosen (the plain faceted
## look won). Add `outline = true` (ink lines where depth jumps) or
## `facet_edges = true` (a light line on each facet) to an outdoor style to see them.

## Not shown. Papercraft (paper grain, fold creases, light cut edges) over the
## faceted look: set aside on 2026-12-12 when faceted was chosen. The model
## still supports it with `paper = true`.
const PAPER_CANYON := {
		name = "Canyon, papercraft", bg = Color("D6E4EA"), scene = "canyon", vehicle = "pickup",
		fog_begin = 12.0, fog_end = 32.0, ambient = 0.5, paper = true, saturation = 0.88, ambient_color = Color("B8C6EC"), sun = 1.1,
		sun_color = Color("FFEBC8"), sun_dir = Vector3(0.6, -0.72, -0.4), shadows = true, shadow_blur = 2.0,
	}



var _design := "truss"
var _selected := -1
var _views: Array = []        # one per strip: {vp, model, rect, style}
var _frames: Array = []       # strip border panels
var _big: Dictionary = {}     # the large preview view
var _big_holder: Control
var _overlay: ColorRect
var _big_label: Label
var _design_button: Button
var _list: VBoxContainer
var title_text := "Style test"


## Not shown. Reinforced concrete (a cast strut frame) was prototyped as a fifth
## "heavy" material and dropped on 2026-12-12: worlds have four. The builder
## still draws it with this style.
const CONCRETE_HILLS := {name = "Green hills: reinforced concrete", deck = "concrete", design = "frame"}

## Not shown. The canyon before it became the wasteland (2026-12-12), with a
## blue steel bridge.
const CANYON := {name = "Canyon", scene = "canyon", bg = Color("F2DEC6"), sky_top = Color("78A9DA"), steel = Color("3F6F88")}

static func _wasteland(extra: Dictionary) -> Dictionary:
	return SceneView.wasteland(extra)


static func _hills(extra: Dictionary) -> Dictionary:
	return SceneView.hills(extra)


static func _outdoor(extra: Dictionary) -> Dictionary:
	return SceneView.outdoor(extra)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("EDF1F2")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	var header := HBoxContainer.new()
	col.add_child(header)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_design_button = Button.new()
	_design_button.custom_minimum_size = Vector2(150, 40)
	_design_button.pressed.connect(_on_header_button)
	header.add_child(_design_button)
	col.add_child(scroll)

	_fill_list()

	# Large view, shown over the strips when one is tapped. Tap it to close.
	_overlay = ColorRect.new()
	_overlay.color = Color(0.08, 0.15, 0.17, 0.82)
	_overlay.visible = false
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.gui_input.connect(_on_overlay_input)
	_big_holder = Control.new()
	_big_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_big_holder)
	_big_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_big_holder.custom_minimum_size = Vector2(366, 420)
	_big_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

	get_viewport().size_changed.connect(_sync_sizes)
	_refresh_labels()
	_sync_sizes.call_deferred()


## One strip per style. A style with a `section` key starts a new section,
## with that heading (and `section_note` under it, if given).
func _fill_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_views.clear()
	_frames.clear()
	for i in styles.size():
		if styles[i].has("section"):
			var head := Label.new()
			head.text = styles[i].section
			head.add_theme_font_size_override("font_size", 19)
			head.add_theme_color_override("font_color", INK)
			_list.add_child(head)
			if styles[i].has("section_note"):
				var note := Label.new()
				note.text = styles[i].section_note
				note.add_theme_font_size_override("font_size", 14)
				note.add_theme_color_override("font_color", Color("4E6268"))
				_list.add_child(note)
		var strip := Control.new()
		strip.custom_minimum_size = Vector2(0, STRIP_H)
		_list.add_child(strip)
		var view := _make_view(styles[i], strip)
		_views.append(view)
		_frames.append(_add_frame(strip))
		_add_tag(strip, _tag_text(i))
		strip.gui_input.connect(_on_strip_input.bind(i))
	_sync_sizes.call_deferred()


func _tag_text(i: int) -> String:
	return "%s  %s" % [TAGS[i], styles[i].name]


func _on_header_button() -> void:
	_toggle_design()


func _make_view(style: Dictionary, parent: Control) -> Dictionary:
	var view := SceneView.make(style, parent, _design)
	view.rect.resized.connect(_sync_sizes)
	return view


func _add_frame(parent: Control) -> Panel:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", _frame_style(Color("C9D3D6")))
	return frame


func _frame_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = color
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(14)
	return sb


func _add_tag(parent: Control, text: String) -> Label:
	var tag := Label.new()
	tag.text = text
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = INK
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	tag.add_theme_stylebox_override("normal", sb)
	tag.position = Vector2(10, 10)
	parent.add_child(tag)
	return tag


func _on_strip_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(index)


func _on_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close_big()


func _select(index: int) -> void:
	_selected = index
	for i in _frames.size():
		_frames[i].add_theme_stylebox_override("panel", _frame_style(Color("C9D3D6")))
	for c in _big_holder.get_children():
		c.queue_free()
	_big = _make_view(styles[index], _big_holder)
	_add_frame(_big_holder).add_theme_stylebox_override("panel", _frame_style(Color("1E9E5A")))
	_big_label = _add_tag(_big_holder, _tag_text(index))
	_overlay.visible = true
	_sync_sizes.call_deferred()


func _close_big() -> void:
	_overlay.visible = false
	for c in _big_holder.get_children():
		c.queue_free()
	_big = {}


func _toggle_design() -> void:
	_design = "string" if _design == "truss" else "truss"
	for v in _views:
		v.model.build(v.style.get("design", _design), v.style)
	if not _big.is_empty():
		_big.model.build(_big.style.get("design", _design), _big.style)
	_refresh_labels()


func _refresh_labels() -> void:
	_design_button.text = "Model: sticks" if _design == "truss" else "Model: string"


## Render each 3D view at the real pixel size of its rectangle on screen,
## so it stays sharp on high-resolution phones.
func _sync_sizes() -> void:
	var s := get_viewport().get_stretch_transform().get_scale()
	var all := _views.duplicate()
	if not _big.is_empty():
		all.append(_big)
	for v in all:
		if not is_instance_valid(v.rect):
			continue
		var px: Vector2 = v.rect.size * s
		v.vp.size = Vector2i(maxi(2, roundi(px.x)), maxi(2, roundi(px.y)))
