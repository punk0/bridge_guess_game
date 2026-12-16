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
## shadows lie, so a vehicle's does not darken them twice: green) and layers.json (where all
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
## The wind turbine stands lower than in the level, so its blades show on every
## phone, clear of the name (user, 2026-12-16).
const TURBINE := {at = Vector3(-0.6, 0, -6.2), size = 0.5}
## The plane between the road's vehicles and the bridge's near side.
const FRONT_Z := 0.215
## How far across the road a vehicle's shadow falls, from and to.
const ROAD_FAR := -0.36
const ROAD_EDGE := 0.25
## How much a full shadow takes off the road's light.
const DARK := 0.4
const ONLY := 1 << 10         # the camera's layer for a vehicle by itself

var _v
var _vp: SubViewport
var _cam: Camera3D
var _env: Environment
var _f := 0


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
	var cells := []
	var all := Rect2()          # every view's picture around its point of the road, at scale 1
	for key: String in VEHICLES:
		var veh: Dictionary = View3D.make_vehicle(key)
		_v._model.add_child(veh.node)
		for i in VIEWS:
			var x := lerpf(lo, hi, float(i) / (VIEWS - 1))
			veh.node.position = Vector3(x, y, 0)
			var img := await _vehicle(veh.node, sun)
			var used := img.get_used_rect()
			if used.has_area():
				used = used.grow(2).intersection(Rect2i(0, 0, WIDE, H))
			var p := _at(Vector3(x, y, 0))
			var k := 1.0 / _proj(Vector3(x, y, 0)).z * _proj(Vector3(0, y, 0)).z
			cells.append({img = img.get_region(used) if used.has_area() else Image.create_empty(2, 2, false, Image.FORMAT_RGBA8),
				at = Vector2(used.position) - Vector2(PAD, 0) - p, k = k})
			if used.has_area():
				var r := Rect2((Vector2(used.position) - Vector2(PAD, 0) - p) / k, Vector2(used.size) / k)
				all = r if not all.has_area() else all.merge(r)
		veh.node.queue_free()
		print(key, " done")
	_pack(cells, data)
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
	var f := FileAccess.open("res://assets/home/layers.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	quit()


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
	# The vehicle, on black and on white.
	for p: GeometryInstance3D in parts:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var black := (await _shot()).get_data()
	_env.background_color = Color.WHITE
	var white := (await _shot()).get_data()
	_env.background_mode = bg[0]
	_env.background_color = bg[1]
	_cam.cull_mask = mask
	sun.shadow_caster_mask = casters
	_env.fog_enabled = true
	var out := PackedByteArray()
	out.resize(WIDE * H * 4)
	var full := float(white[1] - black[1])      # an empty corner
	for i in WIDE * H:
		var j := i * 3
		var a := clampf(1.0 - (white[j + 1] - black[j + 1]) / full, 0.0, 1.0)
		var lum := under[j] * 0.3 + under[j + 1] * 0.59 + under[j + 2] * 0.11
		var dark := 0.0
		if lum > 4.0:
			dark = 1.0 - (shade[j] * 0.3 + shade[j + 1] * 0.59 + shade[j + 2] * 0.11) / lum
			dark = clampf(dark, 0.0, 1.0) if dark > 0.03 else 0.0
		var both := a + (1.0 - a) * dark
		if both < 0.012:
			continue
		# The vehicle's colour over black (`black` has it times its share).
		for k in 3:
			out[i * 4 + k] = clampi(roundi((black[j + k]) / both), 0, 255)
		out[i * 4 + 3] = roundi(both * 255.0)
	return Image.create_from_data(WIDE, H, false, Image.FORMAT_RGBA8, out)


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
	data.sheet = [wide, y + row]
	data.cells = []
	for c in cells:
		sheet.blit_rect(c.img, Rect2i(Vector2i.ZERO, c.img.get_size()), c.pos)
		data.cells.append([c.pos.x, c.pos.y, c.img.get_width(), c.img.get_height(), snappedf(c.at.x, 0.01), snappedf(c.at.y, 0.01), snappedf(c.k, 0.0001)])
	sheet.fix_alpha_edges()
	_save(sheet, "vehicles", 0.9)


## `quality` 0: without loss.
func _save(img: Image, name: String, quality: float) -> void:
	var path := ProjectSettings.globalize_path("res://assets/home/%s.webp" % name)
	var err := img.save_webp(path, quality > 0.0, quality if quality > 0.0 else 1.0)
	print("saved %s.webp (%dx%d, %d KB): %s" % [name, img.get_width(), img.get_height(),
		FileAccess.get_file_as_bytes(path).size() / 1024, error_string(err)])
