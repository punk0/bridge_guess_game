extends Control
## Style test: the same bridge drawn in several settings and rendering styles,
## at close to the real size of the game's strips. Tap a strip to see it large.

const Model := preload("res://world/workbench_model.gd")

const STRIP_H := 112.0
const TAGS := "ABCDEFGHIJKL"
const INK := Color("14262B")

## Real-world settings share a light: a fairly low warm sun with cool blue
## shadows, a sky that deepens overhead, and a slight warm/cool colour grade.
const OUTDOOR := {
	fog_begin = 12.0, fog_end = 32.0, ambient = 0.5, ambient_color = Color("8F9CD8"), sun = 1.25,
	sun_color = Color("FFD9A6"), sun_dir = Vector3(0.62, -0.55, -0.56), shadows = true, shadow_blur = 1.5,
	grade = true, bridge = "real", vehicle = "pickup",
}

var styles := [
	_wasteland({name = "Wasteland: scrap wood", member = "scrap_wood", design = "truss"}),
	_wasteland({name = "Wasteland: scrap steel", member = "scrap_steel", design = "truss"}),
	_wasteland({name = "Wasteland: scrap steel and chains", member = "scrap_steel", pull = "chain", design = "string"}),
	_wasteland({name = "Wasteland: aged concrete", push = "old_concrete", deck = "old_concrete", design = "arch"}),
	_hills({name = "Green hills: timber", member = "timber", design = "truss"}),
	_hills({name = "Green hills: steel", design = "truss"}),
	_hills({name = "Green hills: steel and cables", design = "string"}),
	_hills({name = "Green hills: stone", push = "stone", deck = "stone", design = "arch"}),
	{
		name = "Lab", bg = Color("E3E8E4"), scene = "lab", vehicle = "cart",
		fog_begin = 12.0, fog_end = 30.0,
		ambient = 0.6, ambient_color = Color("E4ECF4"), sun = 0.85,
		sun_color = Color("FFF6E6"), sun_dir = Vector3(-0.4, -1.0, -0.5), shadows = true,
	},
	{
		name = "Moon", bg = Color("0B0D1A"), scene = "moon", vehicle = "rover",
		ambient = 0.3, ambient_color = Color("93A4FF"), sun = 1.35,
		sun_dir = Vector3(-0.6, -0.65, -0.45), shadows = true,
		piece_colors = {
			stick = Color("E6E9EE"), deck = Color("AEB6C2"),
			pin = Color("F08A2C"), string = Color("F2C230"),
		},
	},
	{
		name = "Toy room", bg = Color("BFD8DC"), scene = "toyroom", vehicle = "toycar",
		fog_begin = 13.0, fog_end = 42.0,
		ambient = 0.6, ambient_color = Color("FFF3E2"), sun = 0.75,
		sun_color = Color("FFF0D6"), shadows = true, stick = 0.075,
		stick_palette = ["E4572E", "3E8ED0", "F2B92E", "58B368"],
		piece_colors = {deck = Color("F1E3C6"), pin = Color("FFFFFF"), string = Color("9B5DE5")},
	},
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

const SKY_SHADER := """
shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 top : source_color;
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	COLOR = mix(horizon, top, smoothstep(0.0, 0.55, pow(h, 0.7)));
}
"""

const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 ink : source_color = vec3(0.13, 0.08, 0.07);
uniform float strength = 0.92;
uniform float threshold = 0.03;
uniform float thickness = 1.6;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	float c = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = lin(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = lin(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = lin(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = lin(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Second difference: near zero across flat or gently curved ground,
	// large at silhouettes and sharp creases.
	float e = abs(l + r + u + d - 4.0 * c) / c;
	float on = smoothstep(threshold, threshold * 2.0, e);
	on *= 1.0 - smoothstep(14.0, 24.0, c);
	ALBEDO = ink;
	ALPHA = on * strength;
}
"""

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

## The wasteland (the canyon after the end of the world) with one of its four
## bridge materials. Dusty haze, a harsh sun, and an orange and teal grade.
static func _wasteland(extra: Dictionary) -> Dictionary:
	var out := _outdoor({scene = "wasteland", vehicle = "rig", bg = Color("E8C49A"), sky_top = Color("7FA9B0"),
		fog_begin = 9.0, fog_end = 27.0, sun = 1.35, sun_color = Color("FFD49A"), ambient_color = Color("8C9CB4"),
		grade_low = Color(0.0, 0.035, 0.05), grade_high = Color(1.0, 0.95, 0.84), saturation = 1.08, contrast = 1.08,
		member = "scrap_steel", deck = ""})
	out.merge(extra, true)
	if out.deck == "":
		out.deck = out.member
	return out


## The green hills with one of its four bridge materials. `design` fixes
## the bridge shape for the strip; the Model button does not change it.
static func _hills(extra: Dictionary) -> Dictionary:
	var out := _outdoor({scene = "hills", bg = Color("DCE9EE"), sky_top = Color("80B2E2"), steel = Color("A8432F")})
	out.merge(extra, true)
	return out


static func _outdoor(extra: Dictionary) -> Dictionary:
	var out := OUTDOOR.duplicate()
	out.merge(extra, true)
	return out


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
	if style.has("saturation"):
		env.adjustment_enabled = true
		env.adjustment_saturation = style.saturation
		env.adjustment_contrast = style.get("contrast", 1.0)
	if style.get("glow", false):
		env.glow_enabled = true
		env.glow_intensity = 0.9
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 1.0
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 2.2
	if style.has("sky_top"):
		# A sky that is pale and warm at the horizon (the fog colour) and
		# deepens to blue overhead.
		var sky_mat := ShaderMaterial.new()
		sky_mat.shader = Shader.new()
		sky_mat.shader.code = SKY_SHADER
		sky_mat.set_shader_parameter("horizon", style.bg)
		sky_mat.set_shader_parameter("top", style.sky_top)
		env.sky = Sky.new()
		env.sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
	if style.get("grade", false):
		# A slight colour grade: cool lifted shadows, warm highlights.
		var lut := Gradient.new()
		lut.set_color(0, style.get("grade_low", Color(0.0, 0.015, 0.06)))
		lut.set_color(1, style.get("grade_high", Color(1.0, 0.975, 0.93)))
		lut.add_point(0.5, Color(0.5, 0.49, 0.5))
		var lut_tex := GradientTexture1D.new()
		lut_tex.gradient = lut
		env.adjustment_enabled = true
		env.adjustment_color_correction = lut_tex
		env.adjustment_saturation = style.get("saturation", 1.06)
		env.adjustment_contrast = style.get("contrast", 1.04)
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
	var pitch := deg_to_rad(style.get("pitch", 18.0))
	var target := Vector3(0, 0.17, 0)
	var dist: float = style.get("distance", 8.2)
	var pos := target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	vp.add_child(cam)
	cam.current = true
	if style.get("outline", false):
		# Ink lines wherever the depth jumps: object outlines and sharp
		# creases, drawn by a full-screen pass. Kept off the water
		# reflection's layer.
		var ink := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		ink.mesh = quad
		var ink_mat := ShaderMaterial.new()
		ink_mat.shader = Shader.new()
		ink_mat.shader.code = OUTLINE_SHADER
		ink.material_override = ink_mat
		ink.layers = 1 << 10
		ink.extra_cull_margin = 16384.0
		ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink.position = Vector3(0, 0, -2.0)
		cam.add_child(ink)

	if style.sun > 0.0:
		var sun := DirectionalLight3D.new()
		sun.transform = Transform3D(Basis.looking_at(style.get("sun_dir", Vector3(0.55, -1.0, -0.6))), Vector3.ZERO)
		sun.light_energy = style.sun
		sun.light_color = style.get("sun_color", Color.WHITE)
		sun.shadow_enabled = style.shadows
		sun.directional_shadow_max_distance = 16.0
		sun.shadow_bias = 0.03
		sun.shadow_blur = style.get("shadow_blur", 1.0)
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
	model.build(style.get("design", _design), style)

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
