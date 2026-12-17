extends SceneTree
## Renders the home screen's animated picture once, into images that ship with
## the game (game/home_scene.gd plays them): a level's valley and bridge from
## the home camera, which never moves, so no 3D runs on the phone. Run it again
## whenever the valley, its light, the bridge or the vehicles change:
##   godot --path . --rendering-method gl_compatibility --script res://tools/render_home_bg.gd
## The picture is at the Sony's shape (9:16), the widest phone tried; narrower
## phones show its middle, cutting the sides (game/home.gd).
## Into assets/home: hills.webp (the valley, the bridge and the turbine's
## tower), rotor.webp (its blades from the front), vehicles.webp (each vehicle
## with its shadow from VIEWS places along the road), front.webp (what stands
## in front of the road and covers a vehicle: red; where the valley's own
## shadows lie, so a vehicle's does not darken them twice: green), beams.webp
## (the bridge as the sun sees it from the road), sun.webp (for each point of
## the vehicles, where the sun's ray to it passes, and how dark it gets in the
## shade: the bridge's shadows slide over them) and layers.json (where all
## of it goes). Then run --import.
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Home := preload("res://game/home.gd")

const W := 1350
const H := 2400
## Everything is drawn this much larger and shrunk: smooth edges.
const K := 2
## Drawn this much wider on each side, then cut: a vehicle at the edge is whole.
const PAD := 320
const WIDE := W + 2 * PAD
const VEHICLES := ["car", "van", "tractor"]
const VIEWS := 24
## The rims turn in the game (home_scene.gd), inside the picture. A tyre with
## lugs shows its turning at the edge too: so many pictures from one lug to the
## next, of which there are LUGS round the back wheels.
const PHASES := {tractor = 3}
const LUGS := 12
## The wind turbine stands lower than in the level, so its blades show on every
## phone, clear of the name (user, 2026-12-16).
const TURBINE := {at = Vector3(-0.45, 0, -7.0), size = 0.85, tower = 1.4}
## The plane between the road's vehicles and the bridge's near side.
const FRONT_Z := 0.215
## How far across the road a vehicle's shadow falls, from and to.
const ROAD_FAR := -0.36
const ROAD_EDGE := 0.25
## How much a full shadow takes off the road's light.
const DARK := 0.4
## Where the sun's ray to a point of a vehicle crosses the plane along the
## road's middle, from the vehicle's place there: from, and how far (x, y).
const RAY := Rect2(-0.9, -0.5, 1.8, 1.4)
const BEAMS_PX := 200         # beams.webp's pixels a unit
const ONLY := 1 << 10         # the camera's layer for a vehicle by itself

var _v
var _vp: SubViewport
var _cam: Camera3D
var _env: Environment
var _f := 0
var _sun_dir := Vector3.DOWN
var _rays: Image              # _vehicle's second picture, for sun.webp


func _initialize() -> void:
	load("res://world/hills_smooth.gd").turbine = TURBINE
	View3D.use_baked = false
	View3D.merge_static = false      # the blades stay a part by themselves
	View3D.quality.on_demand = false
	View3D.quality.max_scale = 1.0
	root.size = Vector2i(W, H) / 4
	_v = View3D.new()
	_v.size = Vector2(W, H)
	root.add_child(_v)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		var sc: Dictionary = Scenarios.HILLS[Home.SCENE]
		var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://designs/hills/%s_pool.json" % String(sc.name).to_lower().replace(" ", "_")))
		_v.data = sc
		for d in pool.designs:
			if d.id == Home.BRIDGE:
				_v.design = d
		_v.sim = Builder.build(_v.data, _v.design)
		_v._fit()
	if _f == 6:
		_render()
	return false


func _shot() -> Image:
	_v._model.request_reflection()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(WIDE, H, Image.INTERPOLATE_BILINEAR)    # exactly half: the mean of each 2 x 2
	return img


## A point in the picture.
func _at(p: Vector3) -> Vector2:
	return _cam.unproject_position(p) / K - Vector2(PAD, 0)


func _render() -> void:
	_vp = _v._view.vp
	_cam = _vp.get_camera_3d()
	for n in _vp.get_children():
		if n is WorldEnvironment:
			_env = n.environment
	_v._place_camera(1.0)
	var c: Array = Home.VIEW_3D
	_v.look_from(c[0], c[1], c[2], c[3])
	# The same view, only wider.
	if _cam.keep_aspect == Camera3D.KEEP_WIDTH:
		_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_cam.fov) / 2.0) * H / W))
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_vp.size = Vector2i(WIDE, H) * K
	await process_frame
	var data := {size = [W, H]}

	# The turbine: its blades are a layer of their own.
	var rotor: Node3D = _v._model.find_child("Rotor", true, false)
	if rotor == null:
		for n in _v._model.find_children("*Rotor*", "Node3D", true, false):
			rotor = n
	var hub := rotor.global_position
	var long: float = rotor.scale.x * 1.02      # to the blades' tips
	var h := _at(hub)
	var ax := (_at(hub + Vector3(0.01, 0, 0)) - h) / 0.01 * long
	var ay := (_at(hub + Vector3(0, -0.01, 0)) - h) / 0.01 * long
	data.rotor = {hub = [h.x, h.y], x = [ax.x, ax.y], y = [ay.x, ay.y]}
	await _rotor_picture(rotor, long)
	rotor.visible = false

	var base := await _shot()
	_save(base.get_region(Rect2i(PAD, 0, W, H)), "hills", 0.92)

	# The same with nothing throwing a shadow.
	var sun: DirectionalLight3D = null
	for n in _vp.get_children():
		if n is DirectionalLight3D:
			sun = n
	var casters := sun.shadow_caster_mask
	sun.shadow_caster_mask = ONLY
	var lit := await _shot()
	sun.shadow_caster_mask = casters

	# What stands in front of the road: the same picture with a black and then
	# a white wall just in front of the vehicles; where they differ is the wall.
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(60, 30)
	wall.mesh = quad
	wall.position = Vector3(0, 0, FRONT_Z)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.layers = 2
	_v._model.add_child(wall)
	var front := _matte(await _wall(wall, Color.BLACK), await _wall(wall, Color.WHITE))
	wall.queue_free()

	# The vehicles, along the road from one side of the picture to the other.
	var y: float = _v._p(0, _v.sim.gap_ly).y + _v.ROAD_TOP
	var lo := -1.0
	while _at(Vector3(lo, y, 0)).x > -230.0:
		lo -= 0.05
	var hi := 1.0
	while _at(Vector3(hi, y, 0)).x < W + 230.0:
		hi += 0.05
	# The road's middle in the picture: straight in x before the division.
	var pa := _proj(Vector3(0, y, 0))
	var pb := _proj(Vector3(1, y, 0)) - pa
	data.road = {from = lo, to = hi, at = [pa.x, pa.y, pa.z], step = [pb.x, pb.y, pb.z]}
	print("road from %.2f to %.2f, y %.3f" % [lo, hi, y])
	_sun_dir = -sun.global_basis.z
	data.beams = await _beams(lo, hi, y)
	data.ray = [RAY.position.x, RAY.position.y, RAY.size.x, RAY.size.y]
	var cells := []
	var hubs := []              # for each, where its two near wheels lie
	data.wheels = []
	var all := Rect2()          # every view's picture around its point of the road, at scale 1
	for key: String in VEHICLES:
		var veh: Dictionary = View3D.make_vehicle(key)
		_v._model.add_child(veh.node)
		var near := _near_wheels(veh)
		data.wheels.append({phases = PHASES.get(key, 1), first = cells.size(), r = near.map(func(w): return snappedf(w.r, 0.00001))})
		for n in VIEWS * int(PHASES.get(key, 1)):
			var i := n % VIEWS
			for w: Array in veh.wheels:
				if String(w[0].name).begins_with("wheel-back"):
					w[0].basis = Basis(Vector3.RIGHT, TAU / LUGS * (n / VIEWS) / int(PHASES.get(key, 1))) * w[1]
			var x := lerpf(lo, hi, float(i) / (VIEWS - 1))
			veh.node.position = Vector3(x, y, 0)
			var img := await _vehicle(veh.node, sun)
			var used := img.get_used_rect()
			if used.has_area():
				used = used.grow(2).intersection(Rect2i(0, 0, WIDE, H))
			var p := _at(Vector3(x, y, 0))
			var k := 1.0 / _proj(Vector3(x, y, 0)).z * _proj(Vector3(0, y, 0)).z
			cells.append({img = img.get_region(used) if used.has_area() else Image.create_empty(2, 2, false, Image.FORMAT_RGBA8),
				rays = _rays.get_region(used) if used.has_area() else null,
				at = Vector2(used.position) - Vector2(PAD, 0) - p, k = k})
			hubs.append(_hubs(near, Vector2(used.position)))
			if used.has_area():
				var r := Rect2((Vector2(used.position) - Vector2(PAD, 0) - p) / k, Vector2(used.size) / k)
				all = r if not all.has_area() else all.merge(r)
		veh.node.queue_free()
		print(key, " done")
	_pack(cells, data)
	data.hubs = hubs
	data.around = [all.position.x, all.position.y, all.size.x, all.size.y]

	# Only the strip the vehicles pass.
	var top := minf(_at(Vector3(lo, y, 0)).y, _at(Vector3(hi, y, 0)).y) + all.position.y * 1.3
	var low := maxf(_at(Vector3(lo, y, 0)).y, _at(Vector3(hi, y, 0)).y) + all.end.y * 1.3
	var strip := Rect2i(PAD, int(top), W, int(low - top))
	data.front = [0, strip.position.y, strip.size.x, strip.size.y]
	front = front.get_region(strip)
	var own := base.get_region(strip)
	var bare := lit.get_region(strip)
	var sheet := Image.create_empty(strip.size.x, strip.size.y, false, Image.FORMAT_RGB8)
	for v in strip.size.y:
		for u in strip.size.x:
			var dark := 1.0 - own.get_pixel(u, v).get_luminance() / maxf(0.02, bare.get_pixel(u, v).get_luminance())
			sheet.set_pixel(u, v, Color(front.get_pixel(u, v).r, clampf(dark / DARK, 0.0, 1.0), 0))
	_save(sheet, "front", 0.0)
	data.vehicles = VEHICLES
	data.views = VIEWS
	data.lugs = LUGS
	var f := FileAccess.open("res://assets/home/layers.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	quit()


## The two wheels on the camera's side, the back one first: the node, the middle
## of its outer face in it, and its radius on the road.
func _near_wheels(veh: Dictionary) -> Array:
	var out := []
	for w: Array in veh.wheels:
		var c: Node3D = w[0]
		if c.global_position.z < veh.node.global_position.z:
			continue
		var box := AABB()
		for m: MeshInstance3D in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(c.global_transform.affine_inverse() * m.global_transform * m.get_aabb())
		var side := signf(c.position.x)
		var face := (box.end.x if side > 0.0 else -box.position.x) * 0.92
		var r: float = c.position.y       # they stand on the model's ground
		out.append({node = c, rest = w[1], face = Vector3(side * face, 0, 0), model_r = r,
			r = r * c.get_parent_node_3d().global_basis.y.length()})
	out.sort_custom(func(a, b): return a.node.global_position.x < b.node.global_position.x)
	return out


## Each wheel's middle in its cell, and where a radius forwards and a radius
## down end from there: the wheel's disc as it lies in the picture.
func _hubs(near: Array, corner: Vector2) -> Array:
	var out := []
	for w: Dictionary in near:
		var par: Node3D = w.node.get_parent_node_3d()
		var mid: Vector3 = par.global_transform * (w.node.position + w.face)
		var c := _at(mid)
		var u := _at(mid + par.global_basis.z * w.model_r) - c       # the model drives along its z
		var v := _at(mid - par.global_basis.y * w.model_r) - c
		c -= corner - Vector2(PAD, 0)
		for q in [c.x, c.y, u.x, u.y, v.x, v.y]:
			out.append(snappedf(q, 0.01))
	return out


## A point before the division by its depth: (x, y) = (r.x, r.y) / r.z.
func _proj(p: Vector3) -> Vector3:
	var d := -(_cam.global_transform.affine_inverse() * p).z
	var q := _at(p)
	return Vector3(q.x * d, q.y * d, d)


func _wall(wall: MeshInstance3D, col: Color) -> Image:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.albedo_color = col
	wall.material_override = mat
	return await _shot()


## How much of each pixel is not the wall (black in one, white in the other).
func _matte(black: Image, white: Image) -> Image:
	var b := black.get_data()
	var w := white.get_data()
	var out := PackedByteArray()
	out.resize(b.size() / 3)
	var full := 1
	for i in out.size():
		full = maxi(full, w[i * 3 + 1] - b[i * 3 + 1])
	for i in out.size():
		out[i] = 255 - clampi((w[i * 3 + 1] - b[i * 3 + 1]) * 255 / full, 0, 255)
	return Image.create_from_data(black.get_width(), black.get_height(), false, Image.FORMAT_L8, out)


## A vehicle by itself over the shadow it throws on the valley.
func _vehicle(node: Node3D, sun: DirectionalLight3D) -> Image:
	var parts := node.find_children("*", "GeometryInstance3D", true, false)
	# By itself before the camera and to the sun.
	var mask := _cam.cull_mask
	var bg := [_env.background_mode, _env.background_color]
	var casters := sun.shadow_caster_mask
	sun.shadow_caster_mask = ONLY
	_cam.cull_mask = ONLY
	_env.fog_enabled = false        # it would cover the empty background
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color.BLACK
	# The shadow: the vehicle out of sight over a bare road, which nothing of
	# the bridge hides.
	var bare := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(6, ROAD_EDGE - ROAD_FAR)
	bare.mesh = sheet
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("8A8580")
	grey.roughness = 1.0
	grey.metallic_specular = 0.0
	bare.material_override = grey
	bare.layers = ONLY
	bare.position = node.position + Vector3(0, 0, (ROAD_EDGE + ROAD_FAR) / 2.0)
	_v._model.add_child(bare)
	for p: GeometryInstance3D in parts:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		p.layers = ONLY
	var shade := (await _shot()).get_data()
	node.visible = false
	var under := (await _shot()).get_data()
	node.visible = true
	bare.free()
	# The vehicle, before the sky, which lights it a little.
	_env.background_mode = bg[0]
	_env.background_color = bg[1]
	node.visible = false
	var empty := (await _shot()).get_data()
	node.visible = true
	for p: GeometryInstance3D in parts:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var lit := (await _shot()).get_data()
	# All of it in the shade.
	var lid := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3, 3, 0.02)
	lid.mesh = box
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	lid.layers = ONLY
	_v._model.add_child(lid)
	lid.global_transform = Transform3D(Basis.looking_at(_sun_dir), node.global_position - _sun_dir * 1.2)
	var shady := (await _shot()).get_data()
	lid.free()
	# Where the sun's ray to each point passes, as a colour.
	var ray := ShaderMaterial.new()
	ray.shader = Shader.new()
	ray.shader.code = RAY_SHADER
	ray.set_shader_parameter("from", node.global_position)
	ray.set_shader_parameter("sun", _sun_dir)
	ray.set_shader_parameter("area", Vector4(RAY.position.x, RAY.position.y, RAY.size.x, RAY.size.y))
	for p: GeometryInstance3D in parts:
		p.material_override = ray
	# Without the valley's colour grading, which would change the numbers.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	_cam.environment = plain
	var rays := (await _shot()).get_data()
	_cam.environment = null
	for p: GeometryInstance3D in parts:
		p.material_override = null
	_env.background_mode = bg[0]
	_env.background_color = bg[1]
	_cam.cull_mask = mask
	sun.shadow_caster_mask = casters
	_env.fog_enabled = true
	var out := PackedByteArray()
	out.resize(WIDE * H * 4)
	var second := PackedByteArray()
	second.resize(WIDE * H * 3)
	second.fill(255)
	for i in WIDE * H:
		var j := i * 3
		# Not from a shot on black and one on white: the body takes some light
		# from the white.
		var a := rays[j + 2] / 255.0
		# The shadow: as dark as the colour it takes most of, and a little of
		# the sky's blue, which is left in it.
		var dark := 0.0
		for k in 3:
			if under[j + k] > 4:
				dark = maxf(dark, 1.0 - float(shade[j + k]) / under[j + k])
		if dark < 0.03:
			dark = 0.0
		var both := a + (1.0 - a) * dark
		if both < 0.012:
			continue
		# The vehicle's colour times its share: without the sky at its edges.
		for k in 3:
			var blue := maxf(shade[j + k] - under[j + k] * (1.0 - dark), 0.0) if dark > 0.0 else 0.0
			out[i * 4 + k] = clampi(roundi((lit[j + k] - empty[j + k] * (1.0 - a) + blue * (1.0 - a)) / both), 0, 255)
		out[i * 4 + 3] = roundi(both * 255.0)
		if a > 0.2:
			var sky := (empty[j] * 0.3 + empty[j + 1] * 0.59 + empty[j + 2] * 0.11) * (1.0 - a)
			var sunny := lit[j] * 0.3 + lit[j + 1] * 0.59 + lit[j + 2] * 0.11 - sky
			var dim := shady[j] * 0.3 + shady[j + 1] * 0.59 + shady[j + 2] * 0.11 - sky
			second[j] = clampi(roundi(255.0 * dim / maxf(sunny, 1.0)), 0, 255)
			second[j + 1] = clampi(roundi(rays[j] / a), 0, 255)
			second[j + 2] = clampi(roundi(rays[j + 1] / a), 0, 255)
	_rays = Image.create_from_data(WIDE, H, false, Image.FORMAT_RGB8, second)
	return Image.create_from_data(WIDE, H, false, Image.FORMAT_RGBA8, out)


const RAY_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 from;
uniform vec3 sun;
uniform vec4 area;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - from;
}
void fragment() {
	vec2 at = (p.xy - sun.xy / sun.z * p.z - area.xy) / area.zw;
	// Compatibility writes an unshaded colour as it is: the number itself.
	// Blue is how much of the pixel the vehicle fills.
	ALBEDO = clamp(vec3(at, 1.0), 0.0, 1.0);
}
"""


## The bridge (and all else on the near side) as the sun sees it from the
## road, laid on the upright plane along the road's middle: white where it
## keeps the sun off a vehicle. Returns where it lies there (x, y, size).
func _beams(lo: float, hi: float, y: float) -> Array:
	var area := Rect2(lo + RAY.position.x, RAY.position.y, hi - lo + RAY.size.x, RAY.size.y)
	var cam := Camera3D.new()
	_vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 9.0
	var mid := Vector3(area.get_center().x, y + area.get_center().y, 0)
	cam.transform = Transform3D(Basis.looking_at(_sun_dir), mid - _sun_dir * 9.0)
	cam.far = 20.0
	cam.cull_mask = 1
	var walls := []
	for w in [[Vector3(0, y + 0.02, -FRONT_Z + 10.0), Vector3(40, 0.002, 20)], [Vector3(0, y + 10.0, -FRONT_Z), Vector3(40, 20, 0.002)]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = w[1]
		mi.mesh = box
		mi.position = w[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_v._model.add_child(mi)
		walls.append(mi)
	var was := [_vp.size, _env.fog_enabled]
	_vp.size = Vector2i(3600, 1600)
	_env.fog_enabled = false
	cam.make_current()
	var pics := []
	for col in [Color.BLACK, Color.WHITE]:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		for mi in walls:
			mi.material_override = mat
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		pics.append(img)
	var seen := _matte(pics[0], pics[1])
	var o := cam.unproject_position(Vector3(0, y, 0))
	var ax := cam.unproject_position(Vector3(1, y, 0)) - o
	var ay := cam.unproject_position(Vector3(0, y + 1, 0)) - o
	var out := Image.create_empty(ceili(area.size.x * BEAMS_PX), ceili(area.size.y * BEAMS_PX), false, Image.FORMAT_L8)
	for v in out.get_height():
		for u in out.get_width():
			var sum := 0.0
			for k in 25:        # a soft edge, as the valley's shadows have
				var at := area.position + (Vector2(u, v) + Vector2(k % 5, k / 5) * 1.5 - Vector2(2.5, 2.5)) / BEAMS_PX
				var q := o + ax * at.x + ay * at.y
				sum += seen.get_pixel(clampi(int(q.x), 0, 3599), clampi(int(q.y), 0, 1599)).r
			out.set_pixel(u, v, Color(sum / 25.0, 0, 0))
	_save(out, "beams", 0.0)
	for mi in walls:
		mi.free()
	_vp.size = was[0]
	_env.fog_enabled = was[1]
	_cam.make_current()
	cam.queue_free()
	return [area.position.x, area.position.y, area.size.x, area.size.y]


## The blades from the front, hub in the middle, tips at the edge.
func _rotor_picture(rotor: Node3D, long: float) -> void:
	for p: GeometryInstance3D in rotor.find_children("*", "GeometryInstance3D", true, false):
		p.layers |= ONLY
	for t in get_processed_tweens():
		t.kill()
	rotor.rotation = Vector3.ZERO
	var cam := Camera3D.new()
	_vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = long * 2.0
	cam.position = rotor.global_position + Vector3(0, 0, 1)
	cam.cull_mask = ONLY
	for n in _vp.get_children():
		if n is DirectionalLight3D:
			n.layers |= ONLY
	var was := [_vp.size, _env.background_mode, _env.background_color, _env.fog_enabled]
	_vp.size = Vector2i(1024, 1024)
	_env.background_mode = Environment.BG_COLOR
	_env.fog_enabled = false
	cam.make_current()
	var pics := []
	for col in [Color.BLACK, Color.WHITE]:
		_env.background_color = col
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		pics.append(img)
	var a := _matte(pics[0], pics[1])
	var out := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var s := a.get_pixel(x, y).r
			if s > 0.01:
				var q: Color = pics[0].get_pixel(x, y)
				out.set_pixel(x, y, Color(minf(q.r / s, 1), minf(q.g / s, 1), minf(q.b / s, 1), s))
	_save(out, "rotor", 0.95)
	_env.background_mode = was[1]
	_env.background_color = was[2]
	_env.fog_enabled = was[3]
	_vp.size = was[0]
	_cam.make_current()
	cam.queue_free()


## All the views side by side in rows; layers.json says where each one is and
## how it lies around its point of the road.
func _pack(cells: Array, data: Dictionary) -> void:
	var wide := 2048
	var x := 0
	var y := 0
	var row := 0
	for c in cells:
		var s: Vector2i = c.img.get_size()
		if x + s.x + 2 > wide:
			x = 0
			y += row + 2
			row = 0
		c.pos = Vector2i(x, y)
		x += s.x + 2
		row = maxi(row, s.y)
	var sheet := Image.create_empty(wide, y + row, false, Image.FORMAT_RGBA8)
	var rays := Image.create_empty(wide, y + row, false, Image.FORMAT_RGB8)
	rays.fill(Color.WHITE)
	data.sheet = [wide, y + row]
	data.cells = []
	for c in cells:
		sheet.blit_rect(c.img, Rect2i(Vector2i.ZERO, c.img.get_size()), c.pos)
		if c.rays:
			rays.blit_rect(c.rays, Rect2i(Vector2i.ZERO, c.rays.get_size()), c.pos)
		data.cells.append([c.pos.x, c.pos.y, c.img.get_width(), c.img.get_height(), snappedf(c.at.x, 0.01), snappedf(c.at.y, 0.01), snappedf(c.k, 0.0001)])
	sheet.fix_alpha_edges()
	_save(sheet, "vehicles", 0.9)
	_save(rays, "sun", 0.0)


## `quality` 0: without loss.
func _save(img: Image, name: String, quality: float) -> void:
	var path := ProjectSettings.globalize_path("res://assets/home/%s.webp" % name)
	var err := img.save_webp(path, quality > 0.0, quality if quality > 0.0 else 1.0)
	print("saved %s.webp (%dx%d, %d KB): %s" % [name, img.get_width(), img.get_height(),
		FileAccess.get_file_as_bytes(path).size() / 1024, error_string(err)])
