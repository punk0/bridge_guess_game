extends RefCounted
## The 3D settings drawn in a SubViewport: lighting, sky, camera and the model
## (world/workbench_model.gd). Shared by the style test and the world select
## screen. A style is a dictionary of settings (see the constants below).

const Model := preload("res://world/workbench_model.gd")

## Real-world settings share a light: a fairly low warm sun with cool blue
## shadows, a sky that deepens overhead, and a slight warm/cool colour grade.
const OUTDOOR := {
	fog_begin = 12.0, fog_end = 32.0, ambient = 0.5, ambient_color = Color("8F9CD8"), sun = 1.25,
	sun_color = Color("FFD9A6"), sun_dir = Vector3(0.62, -0.55, -0.56), shadows = true, shadow_blur = 1.5,
	grade = true, bridge = "real", vehicle = "pickup",
}

const LAB := {
	name = "Lab", bg = Color("E3E8E4"), scene = "lab", vehicle = "cart",
	fog_begin = 12.0, fog_end = 30.0,
	ambient = 0.6, ambient_color = Color("E4ECF4"), sun = 0.85,
	sun_color = Color("FFF6E6"), sun_dir = Vector3(-0.4, -1.0, -0.5), shadows = true,
}

const MOON := {
	name = "Moon", bg = Color("0B0D1A"), scene = "moon", vehicle = "rover",
	ambient = 0.3, ambient_color = Color("93A4FF"), sun = 1.35,
	sun_dir = Vector3(-0.6, -0.65, -0.45), shadows = true,
	piece_colors = {
		stick = Color("E6E9EE"), deck = Color("AEB6C2"),
		pin = Color("F08A2C"), string = Color("F2C230"),
	},
}

const TOY := {
	name = "Toy room", bg = Color("BFD8DC"), scene = "toyroom", vehicle = "toycar",
	fog_begin = 13.0, fog_end = 42.0,
	ambient = 0.6, ambient_color = Color("FFF3E2"), sun = 0.75,
	sun_color = Color("FFF0D6"), shadows = true, stick = 0.075,
	stick_palette = ["E4572E", "3E8ED0", "F2B92E", "58B368"],
	piece_colors = {deck = Color("F1E3C6"), pin = Color("FFFFFF"), string = Color("9B5DE5")},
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


## The wasteland (the canyon after the end of the world) with one of its four
## bridge materials. Dusty haze, a harsh sun, and an orange and teal grade.
static func wasteland(extra: Dictionary) -> Dictionary:
	var out := outdoor({scene = "wasteland", vehicle = "rig", bg = Color("E8C49A"), sky_top = Color("7FA9B0"),
		fog_begin = 9.0, fog_end = 27.0, sun = 1.35, sun_color = Color("FFD49A"), ambient_color = Color("8C9CB4"),
		grade_low = Color(0.0, 0.035, 0.05), grade_high = Color(1.0, 0.95, 0.84), saturation = 1.08, contrast = 1.08,
		member = "scrap_steel", deck = ""})
	out.merge(extra, true)
	if out.deck == "":
		out.deck = out.member
	return out


## The green hills with one of its four bridge materials. `design` fixes
## the bridge shape for the strip; the Model button does not change it.
static func hills(extra: Dictionary) -> Dictionary:
	var out := outdoor({scene = "hills", bg = Color("B4D8F4"), sky_top = Color("4F92E0"), steel = Color("A8432F")})
	out.merge(extra, true)
	return out


static func outdoor(extra: Dictionary) -> Dictionary:
	var out := OUTDOOR.duplicate()
	out.merge(extra, true)
	return out


## Builds `style` in a new SubViewport under `parent`, with a TextureRect
## showing it. `design_key` is the bridge used when the style names none.
## Returns {vp, model, rect, style}; the caller sizes the viewport.
## The Compatibility renderer (OpenGL ES; used on phones, where Vulkan drivers
## are often too old) lights the same scene brighter: these scale the sun,
## the ambient light and the exposure there, to keep the look of the Mobile
## renderer. Tuned with tools/quality_shot.gd against Mobile renders.
static var gl := {sun = 0.65, ambient = 0.3, exposure = 1.0}


static func _gl() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func make(style: Dictionary, parent: Control, design_key := "truss") -> Dictionary:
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
	env.ambient_light_energy = style.ambient * (float(gl.ambient) if _gl() else 1.0)
	if _gl():
		env.tonemap_exposure = float(gl.exposure)
	if style.has("fog_begin"):
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = style.bg
		env.fog_depth_begin = style.fog_begin
		env.fog_depth_end = style.fog_end
		env.fog_density = 0.9
		env.fog_sun_scatter = 0.0
	if style.has("exposure"):
		env.tonemap_exposure = style.exposure * (float(gl.exposure) if _gl() else 1.0)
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
	cam.fov = style.get("fov", 31.0)
	cam.near = 1.0
	cam.far = 40.0
	var yaw := deg_to_rad(style.get("yaw", 14.0))
	var pitch := deg_to_rad(style.get("pitch", 18.0))
	var target: Vector3 = style.get("target", Vector3(0, 0.17, 0))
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
		sun.light_energy = style.sun * (float(gl.sun) if _gl() else 1.0)
		sun.light_color = style.get("sun_color", Color.WHITE)
		sun.shadow_enabled = style.shadows
		sun.directional_shadow_max_distance = style.get("shadow_distance", 16.0)
		# One cascade is enough for a small fixed view; four draw the shadow
		# casters four times.
		sun.directional_shadow_mode = style.get("shadow_mode", DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
		sun.shadow_bias = 0.03
		sun.shadow_blur = style.get("shadow_blur", 1.0)
		sun.shadow_opacity = style.get("shadow_opacity", 1.0)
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
	model.build(style.get("design", design_key), style)

	var rect := TextureRect.new()
	rect.texture = vp.get_texture()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	return {vp = vp, model = model, rect = rect, style = style}
