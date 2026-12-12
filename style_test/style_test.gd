extends Control
## Style test: the same Workbench model drawn in four rendering styles, at the
## real size of the game's strips. Tap a strip to see that style larger below.

const Model := preload("res://world/workbench_model.gd")

const STRIP_H := 132.0
const INK := Color("14262B")

var styles := [
	{
		name = "Storybook", bg = Color("A9D592"), scene = "meadow",
		ambient = 0.5, ambient_color = Color("CFE4FF"), sun = 0.95,
		sun_color = Color("FFEBC8"), sun_dir = Vector3(0.8, -0.75, -0.55), shadows = true,
	},
	{
		name = "Soft shadows", bg = Color("8FB3AE"),
		ambient = 0.55, sun = 0.8, shadows = true,
	},
	{
		name = "Toon outline", bg = Color("8FB3AE"),
		ambient = 0.6, sun = 0.75, shadows = true, toon = true, outline = true,
	},
	{
		name = "Faceted", bg = Color("A6D8D2"), scene = "faceted",
		ambient = 0.55, ambient_color = Color("98A2EA"), sun = 1.05,
		sun_color = Color("FFE7B4"), sun_dir = Vector3(-0.65, -0.8, -0.5), shadows = true,
		fog_begin = 10.5, fog_end = 22.0,
	},
]

var _design := "truss"
var _selected := 1
var _views: Array = []        # one per strip: {vp, model, rect, style}
var _frames: Array = []       # strip border panels
var _big: Dictionary = {}     # the large preview view
var _big_holder: Control
var _big_label: Label
var _design_button: Button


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
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	var title := Label.new()
	title.text = "Style test"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_design_button = Button.new()
	_design_button.custom_minimum_size = Vector2(150, 40)
	_design_button.pressed.connect(_toggle_design)
	header.add_child(_design_button)

	for i in styles.size():
		var strip := Control.new()
		strip.custom_minimum_size = Vector2(0, STRIP_H)
		col.add_child(strip)
		var view := _make_view(styles[i], strip)
		_views.append(view)
		_frames.append(_add_frame(strip))
		_add_tag(strip, "%s  %s" % ["ABCD"[i], styles[i].name])
		strip.gui_input.connect(_on_strip_input.bind(i))

	_big_holder = Control.new()
	_big_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_big_holder)

	get_viewport().size_changed.connect(_sync_sizes)
	_refresh_labels()
	_select(_selected)


func _make_view(style: Dictionary, parent: Control) -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = style.bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = style.get("ambient_color", Color.WHITE)
	env.ambient_light_energy = style.ambient
	if style.has("fog_begin"):
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = style.bg
		env.fog_depth_begin = style.fog_begin
		env.fog_depth_end = style.fog_end
		env.fog_density = 0.9
		env.fog_sun_scatter = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)

	# Fixed three-quarter camera: in front, above, a little to the right.
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 31.0
	cam.near = 1.0
	cam.far = 40.0
	var yaw := deg_to_rad(14.0)
	var pitch := deg_to_rad(18.0)
	var target := Vector3(0, 0.17, 0)
	var pos := target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 8.2
	cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	vp.add_child(cam)
	cam.current = true

	if style.sun > 0.0:
		var sun := DirectionalLight3D.new()
		sun.transform = Transform3D(Basis.looking_at(style.get("sun_dir", Vector3(0.55, -1.0, -0.6))), Vector3.ZERO)
		sun.light_energy = style.sun
		sun.light_color = style.get("sun_color", Color.WHITE)
		sun.shadow_enabled = style.shadows
		sun.directional_shadow_max_distance = 16.0
		sun.shadow_bias = 0.03
		vp.add_child(sun)
	if style.has("lamp"):
		var lamp := SpotLight3D.new()
		var lamp_pos := Vector3(-1.4, 2.6, 2.0)
		lamp.transform = Transform3D(Basis.looking_at(Vector3(0.2, -0.3, 0.0) - lamp_pos), lamp_pos)
		lamp.light_color = Color("FFE0AE")
		lamp.light_energy = style.lamp
		lamp.spot_range = 9.0
		lamp.spot_angle = 40.0
		lamp.shadow_enabled = true
		lamp.shadow_bias = 0.03
		vp.add_child(lamp)

	var model := Model.new()
	vp.add_child(model)
	model.build(_design, style)

	var rect := TextureRect.new()
	rect.texture = vp.get_texture()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	rect.resized.connect(_sync_sizes)
	return {vp = vp, model = model, rect = rect, style = style}


func _add_frame(parent: Control) -> Panel:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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


func _select(index: int) -> void:
	_selected = index
	for i in _frames.size():
		var color := Color("1E9E5A") if i == index else Color("C9D3D6")
		_frames[i].add_theme_stylebox_override("panel", _frame_style(color))
	for c in _big_holder.get_children():
		c.queue_free()
	_big = _make_view(styles[index], _big_holder)
	_add_frame(_big_holder).add_theme_stylebox_override("panel", _frame_style(Color("1E9E5A")))
	_big_label = _add_tag(_big_holder, "%s  %s" % ["ABCD"[index], styles[index].name])
	_sync_sizes.call_deferred()


func _toggle_design() -> void:
	_design = "string" if _design == "truss" else "truss"
	for v in _views:
		v.model.build(_design, v.style)
	_big.model.build(_design, _big.style)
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
