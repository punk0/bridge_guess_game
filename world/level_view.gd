extends Control
## One bridge test in 3D, for a strip of the level screen (arg `3d`), in the
## look of the Green hills world picture. A first version, for judging the
## look. A scenario marked `picture` (level 1's Brook) is drawn in the world
## picture's valley, fitted to its gap, instead of plain ground.
##
## The ground is built from the same shapes the simulation collides with
## (sim/design_builder.gd ground_shapes), so what the player sees is what the
## bridge hits: the banks run along the river, the rock in the river is a
## boulder as wide as the bridge, and the crag has a tunnel for the road.
## Every piece is built once, lying along x from its first joint (with
## world/real_bridge.gd, as in the world picture), and each frame it is
## placed between its two joints, stretched to its length now. Pieces that
## snap become two halves, built when the simulation adds them. Joints turn
## with the first piece still attached to them. Vehicles are our own
## models with their wheels on the simulation's wheel points.
##
## Same properties as the 2D drawing, so the strip can hold either: data
## (the scenario), design, sim; `sync()` after each simulation frame.

const SceneView := preload("res://world/scene_view.gd")
const RealBridge := preload("res://world/real_bridge.gd")
const Hills := preload("res://world/hills_brook.gd")
## A scenario's own valley (its `look`); Brook's (Hills) otherwise.
const LOOKS := {mill = preload("res://world/hills_mill.gd"), farm = preload("res://world/hills_farm.gd"),
	rock = preload("res://world/hills_rock.gd"), dales = preload("res://world/hills_dales.gd"),
	canal = preload("res://world/hills_canal.gd"), power = preload("res://world/hills_power.gd"),
	crag = preload("res://world/hills_crag.gd"), soft = preload("res://world/hills_soft.gd"),
	gorge = preload("res://world/hills_gorge.gd"), race = preload("res://world/ind_race.gd"),
	wharf = preload("res://world/ind_wharf.gd"), piers = preload("res://world/ind_piers.gd"),
	dock = preload("res://world/ind_dock.gd"), locks = preload("res://world/ind_locks.gd"),
	mills = preload("res://world/ind_mills.gd"), gantry = preload("res://world/ind_gantry.gd"),
	slag = preload("res://world/ind_slag.gd"), cutting = preload("res://world/ind_cutting.gd"),
	chains = preload("res://world/ind_chains.gd"), rug = preload("res://world/toy_rug.gd"),
	landing = preload("res://world/toy_landing.gd"), viaduct = preload("res://world/toy_viaduct.gd"),
	stairs = preload("res://world/toy_stairs.gd"),
	shelves = preload("res://world/toy_shelves.gd"),
	bed = preload("res://world/toy_bed.gd"), cat = preload("res://world/toy_cat.gd"),
	ramp = preload("res://world/toy_ramp.gd"), bunk = preload("res://world/toy_bunk.gd"),
	junction = preload("res://world/toy_junction.gd"), stream = preload("res://world/jungle_stream.gd"),
	fig = preload("res://world/jungle_fig.gd"), boulders = preload("res://world/jungle_boulders.gd"),
	paddies = preload("res://world/jungle_paddies.gd"), falls = preload("res://world/jungle_falls.gd"),
	river_landing = preload("res://world/jungle_landing.gd"), leaning = preload("res://world/jungle_leaning.gd"),
	temple = preload("res://world/jungle_temple.gd"), railway = preload("res://world/jungle_railway.gd"),
	lost_city = preload("res://world/jungle_city.gd")}
const Builder := preload("res://sim/design_builder.gd")
const Sim := preload("res://sim/bridge_sim.gd")
const Loads := preload("res://world/loads.gd")

const U := 0.01               # one simulation unit, in 3D units
const Splash := preload("res://world/splash.gd")
## Something fell into the water: `big` for a vehicle, else a piece.
signal splashed(big: bool)
## Off while a test is jumped to its end (nothing seen falling, no splash).
var splashes := true
## Pieces splash at most this often, in test time (a collapse would be a fountain).
const SPLASH_GAP := 0.25
var _last_splash_t := -100.0
const ROAD_TOP := 0.015       # the road surface: the top of the deck
const BACK := -9.0            # how far the ground runs along the river, behind
const FRONT := 4.0            # and in front
const ROCK := ["A6A9A6", "B0B3AE", "9EA2A0", "989C99"]
const EARTH := ["8E6B4C", "9A7656", "84634A"]
const GRASS := ["86C25A", "7DBB52", "71B04B", "8CC660"]
## Each world's materials, by the simulation's piece type (as in
## world/material_sets.gd), and the style its bridges are drawn in.
const WORLD_KINDS := {
	hills = {Sim.DECK: "d", Sim.LIGHT: "timber", Sim.STRONG: "steel", Sim.PULL: "cable", Sim.PUSH: "stone"},
	industrial = {Sim.DECK: "d", Sim.LIGHT: "creosote", Sim.STRONG: "wrought", Sim.PULL: "eyebar", Sim.PUSH: "soot_brick"},
	toy = {Sim.DECK: "d", Sim.LIGHT: "lolly", Sim.STRONG: "plastic", Sim.PULL: "yarn", Sim.PUSH: "blocks"},
	jungle = {Sim.DECK: "d", Sim.LIGHT: "bamboo", Sim.STRONG: "logs", Sim.PULL: "rope", Sim.PUSH: "dry_stone"},
}
const WORLD_STYLES := {
	hills = {member = "steel", deck = "steel", pull = "cable", push = "stone"},
	industrial = {member = "wrought", deck = "wrought", pull = "eyebar", push = "soot_brick"},
	toy = {member = "plastic", deck = "plastic", pull = "yarn", push = "blocks"},
	jungle = {member = "logs", deck = "logs", pull = "rope", push = "dry_stone"},
}

var data: Dictionary:
	set(v):
		# The same place again (a new deal of the level) keeps its ground:
		# building it is most of a card's set-up, seconds for four on a phone.
		if v == data and _ground_built:
			return
		data = v
		_ground_built = false
var design: Dictionary = {}
var sim: RefCounted = null:
	set(v):
		sim = v
		_build_bridge()
# Properties of the 2D drawing that the strip sets; not used in 3D yet.
var keep_aspect := false
var play := true
var tint := true

## What the bridge cards spend on drawing (tools/perf.gd sets these to compare):
## scale of the screen's pixels, anti-aliasing, the water reflection's size and
## anti-aliasing, and the sun's shadows.
static var quality := {scale = 1.0, max_scale = 1.8, msaa = Viewport.MSAA_4X, refl_scale = 0.5,
	refl_msaa = Viewport.MSAA_DISABLED, refl_every = 1, shadows = true, on_demand = true,
	shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL, shadow_distance = 12.0}

var _view: Dictionary
var _model: Node3D
var _rb: RealBridge
var _hills
var _ground_built := false
var _bridge: Node3D           # everything of the bridge and vehicle, rebuilt per sim
var _pieces: Array = []       # per simulation piece: its node, or null
const Limp := preload("res://world/limp.gd")
## Pieces that only pull, gone limp: piece -> Limp. A whole one goes limp when
## its joints come this much closer than its length, and back at SLACK_OFF.
const SLACK_ON := 0.98
const SLACK_OFF := 0.998
var _limp := {}
static var _limp_meshes := {}
var _rest: PackedFloat64Array = PackedFloat64Array()   # per piece: built length (3D units)
var _joints: Array = []       # [node, joint index, rest position, [piece, rest angle] ...]

var _vehicle_key := ""


func _init() -> void:
	clip_contents = true
	var style := SceneView.hills({scene = "none", no_bridge = true, vehicle = "", design = "truss",
		sun_dir = Vector3(-0.5, -0.85, -0.45), sun = 1.4, ambient = 0.6, shadow_opacity = 0.8,
		ambient_color = Color("C9D6EE"), fog_begin = 14.0, fog_end = 34.0,
		refl_scale = quality.refl_scale, refl_msaa = quality.refl_msaa, shadows = quality.shadows,
		refl_every = quality.refl_every if quality.on_demand else 1,
		shadow_mode = quality.shadow_mode, shadow_distance = quality.shadow_distance})
	_view = SceneView.make(style, self)
	(_view.vp as SubViewport).msaa_3d = quality.msaa
	if quality.on_demand:
		# Drawn only when something in it changed (see _redraw): a bridge that
		# has settled, or all four while choosing, cost nothing.
		(_view.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	_model = _view.model
	(_view.rect as TextureRect).use_parent_material = true
	# Edge to edge: the card's frame is drawn over it.
	(_view.rect as TextureRect).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit)


## The same, for the level screen.
func draw_again() -> void:
	_redraw()


## Draw the view once more (it is drawn only on demand).
func _redraw() -> void:
	if not quality.on_demand:
		return
	(_view.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if _model.has_method("request_reflection"):
		_model.request_reflection()


func _fit() -> void:
	_redraw()
	if size.x < 2.0 or size.y < 2.0:
		return
	var k := get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	# On dense phone screens (up to 3x) no more than max_scale pixels a point:
	# 1.8, about the Sony's own density (the Pixel 5's 2.77 drew at 2.0 and
	# ran four cards in a test at 32-33 fps; at 1.8, 34-36, the same look).
	k = minf(k, float(quality.max_scale)) * float(quality.scale)
	(_view.vp as SubViewport).size = Vector2i(roundi(size.x * k), roundi(size.y * k))
	_aim()


## Sim (x, y down) to 3D: the span centred on x 0, y up.
func _p(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3((x - data.bays * 25.0) * U, -y * U, z)


## The camera: the gap and a little bank either side across the strip's
## width, and from the top of the bridge down to the water.
## The top of the tallest bridge among the level's cards (sim units, y
## down), set by the level screen; NAN: this card's own bridge alone.
var frame_top := NAN
## The lowest joint of the level's four bridges, and the highest in their left
## part, where the name chip is (both set the same way).
var frame_low := NAN
var frame_left := NAN
## The name chip: it covers this much of the card's top (points), over this
## share of the span from the left.
const CHIP_H := 36.0
const CHIP_SPAN := 0.36
## To clear the chip the road may go this far below the middle (share of half
## the card's height).
const ROAD_BELOW := 0.3
## How far the camera rises from the middle of what must show towards the
## road's own height (1: the road at the card's middle).
const ROAD_TO_MIDDLE := 0.7


func _aim() -> void:
	if data.is_empty() or size.y < 2.0:
		return
	var length: float = data.bays * 50.0
	var top := minf(-60.0, data.rise - 60.0)
	for j in design.get("joints", []):
		top = minf(top, j[1] - 15.0)
	# A power line over the road (world/hills_power.gd): in the picture too.
	if data.has("power_line"):
		top = minf(top, float(data.power_line) - 30.0)
	# A crane over the road (world/ind_gantry.gd), as well.
	if data.has("gantry"):
		top = minf(top, float(data.gantry) - 14.0)
	# The level's four cards share one framing (their tallest bridge), so
	# the cars, banks and bridges stand at the same places in all four.
	if not is_nan(frame_top):
		top = minf(top, frame_top)
	var bottom: float = data.get("frame_bottom", minf(data.water + 10.0, 150.0))
	var cam := (_view.vp as SubViewport).get_camera_3d()
	var yaw := deg_to_rad(8.0)
	var pitch := deg_to_rad(9.0)
	var fov := 30.0
	# The gap and a little bank either side: close enough to see the joints.
	var width := (length + 80.0) * U
	var height := (bottom - top) * U
	# Fit the wider of the two at the strip's aspect (the camera keeps width).
	var need := maxf(width, height * size.x / size.y)
	var dist := need / 2.0 / tan(deg_to_rad(fov) / 2.0)
	# The road near the middle of the card, so that the chips along its top lie
	# over the sky and not over the bridge's ends; but the lowest pieces and
	# anchors of the four stay in the picture.
	var low := frame_low
	if is_nan(low):
		low = float(data.rise)
		for j in design.get("joints", []):
			low = maxf(low, j[1])
	var road: float = float(data.rise) / 2.0
	if data.has("deck2"):
		road = data.deck2.y / 2.0
	var half_h := need * size.y / size.x / 2.0 / U
	var middle := (top + bottom) / 2.0
	var want := minf(middle, lerpf(middle, road, ROAD_TO_MIDDLE))
	if not is_nan(frame_left):
		# No piece behind the name chip: one missing there would not be seen.
		var clear := frame_left - 5.0 + half_h * (1.0 - 2.0 * CHIP_H / size.y)
		want = minf(want, maxf(clear, road - ROAD_BELOW * half_h))
	middle = minf(middle, maxf(want, low + 16.0 - half_h))
	var target := _p(length / 2.0, middle)
	cam.fov = fov
	cam.near = 0.5
	cam.far = 60.0
	_shot = {target = target, yaw = yaw, pitch = pitch, dist = dist}
	_place_camera(_intro_ease() if _intro_on else 1.0)


## Level start: each strip's camera swings down from high over the valley, as
## in the world picture, to its side view of the gap. `intro_delay` staggers
## the four strips.
const INTRO_TIME := 2.4
var intro_delay := 0.0
var _intro_on := false
var _intro_t := 0.0            # seconds into the move (negative: still waiting)
var _shot := {}
## No opening move: the camera starts at the strip's view (a level reopened
## after its pick).
var skip_intro := false
## The opening move waits at its start (the other cards are still being built).
var hold_intro := false


func start_intro() -> void:
	if skip_intro:
		_intro_on = false
		_place_camera(1.0)
		return
	_intro_t = -intro_delay
	_intro_on = true
	set_process(true)
	_place_camera(0.0)


func _intro_ease() -> float:
	var u := clampf(_intro_t / INTRO_TIME, 0.0, 1.0)
	return u * u * u * (u * (6.0 * u - 15.0) + 10.0)


func _process(delta: float) -> void:
	_drive_off(delta)
	if _intro_on and hold_intro:
		return
	if not _intro_on or _shot.is_empty():
		if _leaving.is_empty():
			set_process(false)
		return
	if _intro_t > INTRO_TIME:
		_intro_on = false
		_place_camera(1.0)
		if _leaving.is_empty():
			set_process(false)
		return
	# A long frame slows the move instead of making it jump.
	_intro_t += minf(delta, 0.05)
	_place_camera(_intro_ease())


## The camera part way (0 to 1) from the opening view to the strip's view.
func _place_camera(u: float) -> void:
	_redraw()
	if _shot.is_empty():
		return
	var cam := (_view.vp as SubViewport).get_camera_3d()
	cam.transform = _camera_at(u)
	_cull_reflection()


## The card's picture as an image, drawn once at `k` times its size (the
## card shows the same view meanwhile). Await it; null if the card has gone.
func snapshot(k: float) -> Image:
	var vp := _view.vp as SubViewport
	var was := vp.size
	vp.size = Vector2i(Vector2(was) * k)
	_redraw()
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp) or not is_inside_tree():
		return null
	var img := vp.get_texture().get_image()
	vp.size = was
	_redraw()
	return img


## Whether the opening move is still running.
func in_intro() -> bool:
	return _intro_on


## A still view of the valley from (yaw, pitch in degrees) at `dist_k` times
## the card's distance, aimed `lift` above the card's target: for a picture of
## the level in another shape than a card (the home screen's background).
func look_from(yaw_deg: float, pitch_deg: float, dist_k: float, lift := 0.0) -> void:
	if _shot.is_empty():
		return
	_intro_on = false
	var yaw := deg_to_rad(yaw_deg)
	var pitch := deg_to_rad(pitch_deg)
	var target: Vector3 = _shot.target + Vector3(0, lift, 0)
	var pos: Vector3 = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(_shot.dist) * dist_k
	var cam := (_view.vp as SubViewport).get_camera_3d()
	cam.far = 80.0
	cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	# The reflection for this camera: with all that the cards' view left out of
	# it, and drawn anew (else it stays the one of the last camera).
	_culled_for = "free"
	for c in _model.get_children():
		if c is MeshInstance3D and c.layers == UNDER_WATER_LAYER:
			c.layers = 1
	_redraw()
	if not quality.on_demand and _model.has_method("request_reflection"):
		_model.request_reflection()


## The camera's place part way (0 to 1) through the opening move.
func _camera_at(u: float) -> Transform3D:
	var yaw: float = lerpf(deg_to_rad(34.0), _shot.yaw, u)
	var pitch: float = lerpf(deg_to_rad(30.0), _shot.pitch, u)
	var dist: float = _shot.dist * lerpf(1.55, 1.0, u)
	var target: Vector3 = _shot.target + Vector3(0, lerpf(-0.25, 0.0, u), lerpf(-1.2, 0.0, u))
	var pos := target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	return Transform3D(Basis.looking_at(target - pos), pos)


## The water's reflection draws the valley again, every frame: ground that
## can never show in the water leaves its layer. Something shows in the water
## where its mirror image (flipped through the water's surface) falls on the
## water in the picture; that is checked from points along the opening move
## and at the end, with boxes around each joined mesh (so it errs on the side
## of keeping). What lies wholly under the water never shows.
var _culled_for := ""
static var _cull_cache := {}


func _cull_reflection() -> void:
	if _model == null or _model.get("_refl_vp") == null or _shot.is_empty() or not _ground_built \
			or _flag("noreflcull"):
		return
	var vp := _view.vp as SubViewport
	var cam := vp.get_camera_3d()
	var key := "%s|%s|%s|%s" % [valley_key(data, _hills.bend), _shot, vp.size, cam.fov]
	if key == _culled_for:
		return
	_culled_for = key
	var t0 := Time.get_ticks_usec()
	var water_y: float = _model._water_y
	var aspect := float(vp.size.x) / maxf(1.0, float(vp.size.y))
	var tan_half := tan(deg_to_rad(cam.fov) / 2.0)
	var to_world: Transform3D = cam.get_parent().global_transform if cam.get_parent() is Node3D else Transform3D()
	var model_xf: Transform3D = _model.global_transform
	# The meshes to sort: the joined ground and anything else standing still.
	var meshes: Array = []
	var water: MeshInstance3D = null
	for c in _model.get_children():
		# The last place's ground, replaced but not gone until the frame's end.
		if c.is_queued_for_deletion():
			continue
		if c is MeshInstance3D:
			var sm = (c as MeshInstance3D).material_override
			if sm is ShaderMaterial and (sm as ShaderMaterial).get_shader_parameter("refl") != null:
				water = c
			elif c.layers == 1 or c.layers == UNDER_WATER_LAYER:
				meshes.append(c)
	if water == null:
		return
	# The level's cards share their ground and framing: one works it out.
	if _cull_cache.has(key) and (_cull_cache[key] as PackedByteArray).size() == meshes.size():
		var shows: PackedByteArray = _cull_cache[key]
		for k in meshes.size():
			meshes[k].layers = 1 if shows[k] else UNDER_WATER_LAYER
		return
	var waabb: AABB = water.transform * water.get_aabb()
	var river := _river_strips(waabb, water_y)
	var views: Array = []
	for u in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var view: Transform3D = (to_world * _camera_at(u)).affine_inverse()
		# The river's surface on the picture: a polygon per strip across it,
		# cut at the camera, with its bounding box for a quick first test.
		var polys := []
		for q: PackedVector3Array in river:
			var world_q := PackedVector3Array()
			for p in q:
				world_q.append(model_xf * p)
			var pts := _on_picture(_clip_near(world_q, view, cam.near), view, aspect, tan_half)
			if pts.size() >= 3:
				polys.append([pts, _rect(pts)])
		views.append([view, polys])
	var kept := 0
	var tris := [0, 0]
	var shows := PackedByteArray()
	for mi: MeshInstance3D in meshes:
		var box: AABB = mi.transform * mi.get_aabb()
		var show := false
		if box.end.y > water_y:
			# The box above the surface, flipped through it.
			var lo := maxf(box.position.y, water_y)
			var mirror := AABB(Vector3(box.position.x, 2.0 * water_y - box.end.y, box.position.z),
				Vector3(box.size.x, box.end.y - lo, box.size.z))
			var corners := PackedVector3Array()
			for k in 8:
				corners.append(mirror.get_endpoint(k))
			for c in corners.size():
				corners[c] = model_xf * corners[c]
			for v in views:
				var pts := _on_picture(_clip_hull(corners, v[0], cam.near), v[0], aspect, tan_half)
				if pts.size() < 3:
					continue
				var hull := Geometry2D.convex_hull(pts)
				var r := _rect(pts)
				for wp in v[1]:
					if r.intersects(wp[1]) and not Geometry2D.intersect_polygons(hull, wp[0]).is_empty():
						show = true
						break
				if show:
					break
		mi.layers = 1 if show else UNDER_WATER_LAYER
		shows.append(1 if show else 0)
		if show:
			kept += 1
		if OS.is_debug_build() and _flag("cullstats"):
			var n := 0
			for si in mi.mesh.get_surface_count():
				n += (mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			tris[0 if show else 1] += n
	_cull_cache[key] = shows
	if OS.is_debug_build() and _flag("cullstats"):
		print("level_view: reflection keeps %d of %d meshes, %dk of %dk triangles (%.1f ms)" % [
			kept, meshes.size(), tris[0] / 1000, (tris[0] + tris[1]) / 1000, (Time.get_ticks_usec() - t0) / 1000.0])


## The river's open water as strips across it (in the model's space): where
## the ground is below the water's surface, a little wider. Kept per valley.
static var _river_cache := {}


func _river_strips(waabb: AABB, water_y: float) -> Array:
	var key := "%s|%s|%s" % [data.name, _hills.bend, waabb]
	if _river_cache.has(key):
		return _river_cache[key]
	var rows := []
	var z := waabb.position.z
	while z <= waabb.end.z + 0.001:
		var lo := INF
		var hi := -INF
		var x := waabb.position.x
		while x <= waabb.end.x:
			if _hills.h(x, z) < water_y:
				lo = minf(lo, x)
				hi = maxf(hi, x)
			x += 0.1
		rows.append([z, lo - 0.4, hi + 0.4])
		z += 0.5
	var strips := []
	for k in rows.size() - 1:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		if is_inf(a[1]) or is_inf(b[1]):
			continue
		strips.append(PackedVector3Array([Vector3(a[1], water_y, a[0]), Vector3(a[2], water_y, a[0]),
			Vector3(b[2], water_y, b[0]), Vector3(b[1], water_y, b[0])]))
	_river_cache[key] = strips
	return strips


static func _rect(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


## Points in front of the camera's near plane (in camera space, z < -near);
## for a box, its corners behind are left out (the box is cut there: the
## part behind the camera is not in the picture).
func _clip_hull(pts: PackedVector3Array, view: Transform3D, near: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inside := []
	for p in pts:
		inside.append((view * p).z < -near)
	if not inside.has(false):
		return pts
	# Cut each corner-to-corner segment that crosses the near plane.
	for a in pts.size():
		var pa: Vector3 = view * pts[a]
		if inside[a]:
			out.append(pts[a])
		for b in range(a + 1, pts.size()):
			if inside[a] != inside[b]:
				var pb: Vector3 = view * pts[b]
				var t := (-near - 0.001 - pa.z) / (pb.z - pa.z)
				out.append(pts[a].lerp(pts[b], t))
	return out


## A polygon cut to the part in front of the camera's near plane, in order.
func _clip_near(poly: PackedVector3Array, view: Transform3D, near: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in poly.size():
		var a: Vector3 = poly[k]
		var b: Vector3 = poly[(k + 1) % poly.size()]
		var za := (view * a).z
		var zb := (view * b).z
		if za < -near:
			out.append(a)
		if (za < -near) != (zb < -near):
			out.append(a.lerp(b, (-near - 0.001 - za) / (zb - za)))
	return out


## Points (world) on the picture, in -1..1 (y up); the camera keeps width.
func _on_picture(pts: PackedVector3Array, view: Transform3D, aspect: float, tan_half: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var c: Vector3 = view * p
		var d := -c.z
		if d <= 0.0:
			continue
		out.append(Vector2(c.x / (d * tan_half), c.y / (d * tan_half / aspect)))
	return out


# ------------------------------------------------------------------ ground

func _build_ground() -> void:
	_spinners.clear()
	_apply_light()
	for c in _model.get_children():
		if c != _bridge:
			c.queue_free()
	_hills = LOOKS.get(data.get("look", ""), Hills).new(_model)
	_hills.rng.seed = 11
	_model.flat_shapes = true
	if data.get("picture", false):
		# The world picture's valley, fitted to this gap.
		var bed: float = maxf(data.left.bottom, data.right.bottom)
		_hills.half = data.bays * 25.0 * U
		_hills.water_y = -data.water * U
		_hills.bed_y = -bed * U
		_hills.flush = true
		# A road that climbs across the gap: the right bank higher.
		_hills.lift = -float(data.get("rise", 0.0)) * U
		# Rocks standing in the river (their outline the simulation's).
		_hills.piers = []
		for p: Dictionary in data.get("piers", []):
			_hills.piers.append({x = float(p.x) * U - _hills.half, top = -float(p.top) * U, hw = float(p.w) / 2.0 * U})
		_hills.close_valley = true
		if "sun_dir" in _hills:
			_hills.sun_dir = (data.get("light", {}) as Dictionary).get("sun_dir", (_view.style as Dictionary).sun_dir)
		_hills.x_start = 0.0     # the hill runs right across the river
		# The river turns right upstream (or as the scenario's `bend` says),
		# out of sight behind the bank;
		# the ground is finer there, as the turned banks are steep.
		_hills.bend = bend_test if not is_nan(bend_test) else float(data.get("bend", 0.2))
		_hills.far_z_step = 0.2
		_hills.far_step = 0.22
		# The four cards show the same place: the first builds it, the others
		# (and later deals of it) share its joined meshes.
		var key := valley_key(data, _hills.bend)
		if not _ground_cache.has(key):
			var baked := load_baked(data, key)
			if not baked.is_empty():
				_ground_cache[key] = baked
		if _ground_cache.has(key):
			_ground_from_cache(_ground_cache[key])
		else:
			_hills.build()
			if _hills.has_method("build_smoke"):
				_hills.build_smoke()
			for c in _model.get_children():
				if _moves(c):
					_merge_part(c)
			_merge_static()
			_ground_cache[key] = _ground_to_cache()
		_ground_built = true
		for c in _model.get_children():
			if _moves(c) and not c.is_queued_for_deletion():
				_spinners.append(c)
				if c.has_meta("smoke"):
					# Each card has its own clock.
					c.material_override = c.material_override.duplicate()
		_cull_reflection()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in Builder.ground_shapes(data):
		var z0 := BACK
		var z1 := FRONT
		if g.kind == "pier":
			z0 = -0.42
			z1 = 0.42
		_prism(st, g.poly, z0, z1, g.kind, rng)
	if data.has("crag"):
		# The crag beside the tunnel, down to the road: the tunnel is only as
		# wide as the road.
		var c: Dictionary = data.crag
		for zz in [[BACK, -0.3], [0.3, FRONT]]:
			_prism(st, PackedVector2Array([Vector2(-600, -26), Vector2(c.face, -26), Vector2(c.face, 0), Vector2(-600, 0)]),
				zz[0], zz[1], "crag", rng)
		_model._box(Vector3(0.5, 0.26, 0.6), Transform3D(Basis(), _p(c.face - 25.0, -13.0)), "2E2A26")
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	_model.add_child(mi)
	_water()
	_road()
	_scenery(rng)
	_merge_static()
	_ground_built = true


## The ground and its scenery are a couple of thousand small meshes, each
## its own draw call (twice with the shadow, again in the water's reflection):
## too many for a phone with four cards on screen. They never move, so they
## become a few meshes: each plain matte piece's colour goes into its
## vertices (as the material would have shaded it), and pieces that share a
## look, a shadow setting and a layer are joined into one mesh.
static var merge_static := true
## For trying river bends (level_screen's bend= argument).
static var bend_test := NAN
## The merged pieces are joined per square of ground this wide (3D units), so
## what is out of the camera's view, the shadow's or the reflection's is
## still left out; 0 joins each look into one mesh. 2 measured best on the
## Sony (42-44 fps in a test against 35-36 for one mesh and 26-27 unmerged).
static var merge_cell := 2.0


## A phone experiment flag (see game/perf_log.gd), in debug builds only.
static func _flag(name: String) -> bool:
	return OS.is_debug_build() and FileAccess.file_exists("user://perf_flags.txt") \
		and name in FileAccess.get_file_as_string("user://perf_flags.txt").split("\n")


func _merge_static() -> void:
	if OS.is_debug_build() and FileAccess.file_exists("user://perf_flags.txt"):
		# Phone experiments (see game/perf_log.gd): "nomerge", or "cell:<width>".
		for line in FileAccess.get_file_as_string("user://perf_flags.txt").split("\n"):
			if line.strip_edges() == "nomerge":
				merge_static = false
			elif line.begins_with("cell:"):
				merge_cell = float(line.substr(5))
	if not merge_static:
		return
	var groups := {}         # key -> {mat, shadow, layers, v, n, c, i}
	var done: Array = []
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var xf = _local_xf(mi)
		if mi.mesh == null or mi.get_script() != null or xf == null:
			continue
		var parts := []
		var ok := true
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si)
			var look := _plain_look(mat)
			# Primitive meshes (boxes, cylinders) are always triangles.
			var tris: bool = mi.mesh is PrimitiveMesh or (mi.mesh is ArrayMesh \
				and (mi.mesh as ArrayMesh).surface_get_primitive_type(si) == Mesh.PRIMITIVE_TRIANGLES)
			if look == "" or not tris:
				ok = false
				break
			parts.append([si, mat, look])
		if not ok or parts.is_empty():
			continue
		var cell := ""
		if merge_cell > 0.0:
			var at: Vector3 = (xf as Transform3D) * mi.mesh.get_aabb().get_center()
			cell = "%d,%d" % [floori(at.x / merge_cell), floori(at.z / merge_cell)]
		if mi.has_meta("terrain") and merge_cell > 0.0:
			# The ground is one big mesh: cut into the same squares, so what
			# the reflection (or the shadow) never sees can be left out.
			for part in parts:
				var cells := _split_cells(mi.mesh.surface_get_arrays(part[0]), xf)
				for c in cells:
					var key := "%s|%d|%d|%s" % [part[2], mi.cast_shadow, mi.layers, c]
					if not groups.has(key):
						groups[key] = {mat = part[1], shadow = mi.cast_shadow, layers = mi.layers,
							v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
					_append(groups[key], _shape_of(cells[c]), xf, part[1])
			done.append(mi)
			continue
		for part in parts:
			var key := "%s|%d|%d|%s" % [part[2], mi.cast_shadow, mi.layers, cell]
			if not groups.has(key):
				groups[key] = {mat = part[1], shadow = mi.cast_shadow, layers = mi.layers,
					v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
			_append(groups[key], _shape(mi.mesh, part[0]), xf, part[1])
		done.append(mi)
	for mi in done:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	_make_merged(groups, _model)


## A mesh's triangles sorted into merge_cell squares (by their middle, in
## the model's space), each square's as its own arrays.
func _split_cells(arr: Array, xf: Transform3D) -> Dictionary:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms = arr[Mesh.ARRAY_NORMAL]
	var cols = arr[Mesh.ARRAY_COLOR]
	var idx = arr[Mesh.ARRAY_INDEX]
	var tri: PackedInt32Array = idx if idx != null and (idx as PackedInt32Array).size() > 0 else PackedInt32Array(range(verts.size()))
	var has_n: bool = norms != null and (norms as PackedVector3Array).size() == verts.size()
	var has_c: bool = cols != null and (cols as PackedColorArray).size() == verts.size()
	var out := {}
	var remap := {}
	for k in range(0, tri.size() - 2, 3):
		var mid: Vector3 = xf * ((verts[tri[k]] + verts[tri[k + 1]] + verts[tri[k + 2]]) / 3.0)
		var c := "%d,%d" % [floori(mid.x / merge_cell), floori(mid.z / merge_cell)]
		if not out.has(c):
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = PackedVector3Array()
			a[Mesh.ARRAY_NORMAL] = PackedVector3Array() if has_n else null
			a[Mesh.ARRAY_COLOR] = PackedColorArray() if has_c else null
			a[Mesh.ARRAY_INDEX] = PackedInt32Array()
			out[c] = a
			remap[c] = {}
		var a: Array = out[c]
		var r: Dictionary = remap[c]
		for j in 3:
			var v: int = tri[k + j]
			if not r.has(v):
				r[v] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				a[Mesh.ARRAY_VERTEX].append(verts[v])
				if has_n:
					a[Mesh.ARRAY_NORMAL].append(norms[v])
				if has_c:
					a[Mesh.ARRAY_COLOR].append(cols[v])
			a[Mesh.ARRAY_INDEX].append(r[v])
	return out


## What a baked valley must match to be used: the scenario, the bend, the
## joining settings and VALLEY_VERSION. Raise VALLEY_VERSION whenever the
## valley's look changes (world/hills_*.gd, the settings above), and bake
## again: godot --path . --script res://tools/bake_valleys.gd
const VALLEY_VERSION := 8
## Added to it for a world, so one world's places can change alone.
const WORLD_VERSION := {industrial = ".1"}
const BAKED := "res://world/baked/%s_valley.scn"
## Off while baking (tools/bake_valleys.gd), which must build afresh.
static var use_baked := true


static func valley_key(sc: Dictionary, bend: float) -> String:
	return "%s|%s|%s|%s|%s|v%d" % [sc.name, bend, JSON.stringify(sc.get("piers", [])), merge_static, merge_cell,
		VALLEY_VERSION] + WORLD_VERSION.get(sc.get("world", "hills"), "")


static func baked_path(sc: Dictionary) -> String:
	return BAKED % String(sc.name).to_lower().replace(" ", "_")


## A valley baked by tools/bake_valleys.gd, in the cache's form; {} if there
## is none or it was baked for other settings.
static func load_baked(sc: Dictionary, key: String) -> Dictionary:
	var path := baked_path(sc)
	if not use_baked or not ResourceLoader.exists(path):
		return {}
	var root: Node = (load(path) as PackedScene).instantiate()
	if root.get_meta("key", "") != key:
		if OS.is_debug_build():
			print("level_view: %s was baked for %s, not %s: building instead" % [path, root.get_meta("key", ""), key])
		root.free()
		return {}
	var joined := []
	var others := []
	for c in root.get_children():
		if c is MeshInstance3D and c.has_meta("joined"):
			joined.append([c.mesh, c.material_override, c.transform, c.cast_shadow, c.layers])
		else:
			var copy: Node = c.duplicate()
			copy.owner = null
			others.append(copy)
	var water: Array = root.get_meta("water")
	root.free()
	return {joined = joined, others = others, water = water}


## Built valleys, by scenario and settings: the joined meshes (shared), the
## other scenery as nodes to copy, and the water (each card has its own, for its
## reflection).
static var _ground_cache := {}


## Starts loading a place's baked valley on another thread, for the level
## after this one; `warm` then readies it (a short step on this thread) and
## says whether it is done.
static func preload_valley(sc: Dictionary) -> void:
	var path := baked_path(sc)
	if not _ground_cache.has(_key_of(sc)) and ResourceLoader.exists(path):
		ResourceLoader.load_threaded_request(path)


static func warm(sc: Dictionary) -> bool:
	var key := _key_of(sc)
	var path := baked_path(sc)
	if _ground_cache.has(key):
		return true
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		# Held until load_baked has taken it from the resource cache.
		var held := ResourceLoader.load_threaded_get(path)
		var baked := load_baked(sc, key)
		if held != null and not baked.is_empty():
			_ground_cache[key] = baked
	return true


static func _key_of(sc: Dictionary) -> String:
	return valley_key(sc, bend_test if not is_nan(bend_test) else float(sc.get("bend", 0.2)))


static func _moves(n: Node) -> bool:
	return n.has_meta("spin") or n.has_meta("glide") or n.has_meta("flow") or n.has_meta("smoke") \
		or n.has_meta("breathe") or n.has_meta("awake")


func _ground_to_cache() -> Dictionary:
	var joined := []
	var others := []
	var water_vp = _model.get("_refl_vp")
	for c in _model.get_children():
		if c == _bridge or c == water_vp:
			continue
		if c is MeshInstance3D and c.has_meta("joined"):
			joined.append([c.mesh, c.material_override, c.transform, c.cast_shadow, c.layers])
		elif c is MeshInstance3D and c.material_override is ShaderMaterial \
				and (c.material_override as ShaderMaterial).get_shader_parameter("refl") != null:
			continue
		else:
			others.append(c.duplicate())
	return {joined = joined, others = others, water = _hills.water_args()}


func _ground_from_cache(cached: Dictionary) -> void:
	for j in cached.joined:
		var mi := MeshInstance3D.new()
		mi.mesh = j[0]
		mi.material_override = j[1]
		mi.transform = j[2]
		mi.cast_shadow = j[3]
		mi.layers = j[4]
		mi.set_meta("joined", true)
		_model.add_child(mi)
	for n: Node in cached.others:
		_model.add_child(n.duplicate())
	if cached.water.is_empty():
		_model._water_y = _hills.water_y    # a dry place: its floor
	else:
		_model.callv("_water", cached.water)


## A bridge part (a piece or a joint, moved and stretched as one): its plain
## meshes joined into one per look, in the part's own space.
func _merge_part(part: Node3D) -> void:
	var groups := {}
	var done: Array = []
	for mi: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.get_script() != null or not mi.visible:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != part:
			xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var parts := []
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si)
			var look := _plain_look(mat)
			var tris: bool = mi.mesh is PrimitiveMesh or (mi.mesh is ArrayMesh \
				and (mi.mesh as ArrayMesh).surface_get_primitive_type(si) == Mesh.PRIMITIVE_TRIANGLES)
			if look == "" or not tris:
				parts = []
				break
			parts.append([si, mat, look])
		if parts.is_empty():
			continue
		for pt in parts:
			var key := "%s|%d|%d" % [pt[2], mi.cast_shadow, mi.layers]
			if not groups.has(key):
				groups[key] = {mat = pt[1], shadow = mi.cast_shadow, layers = mi.layers,
					v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
			_append(groups[key], _shape(mi.mesh, pt[0]), xf, pt[1])
		done.append(mi)
	if done.size() < 2:
		return
	for mi in done:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	_make_merged(groups, part)


## One mesh per group, its colours in the vertices, added to `into`. Meshes
## of one look share a material.
static var _merged_mats := {}


func _make_merged(groups: Dictionary, into: Node3D) -> void:
	for key in groups:
		var g: Dictionary = groups[key]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v
		arr[Mesh.ARRAY_NORMAL] = g.n
		arr[Mesh.ARRAY_COLOR] = g.c
		arr[Mesh.ARRAY_INDEX] = g.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var look := _plain_look(g.mat)
		var mat: StandardMaterial3D = _merged_mats.get(look)
		if mat == null:
			mat = (g.mat as StandardMaterial3D).duplicate()
			mat.albedo_color = Color.WHITE
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			_merged_mats[look] = mat
		var out := MeshInstance3D.new()
		out.mesh = mesh
		out.material_override = mat
		out.cast_shadow = g.shadow
		out.layers = g.layers
		out.set_meta("joined", true)
		into.add_child(out)


## A mesh's place in _model's space, or null if it sits somewhere it must
## stay apart: in the bridge, in a sub-viewport, or hidden.
func _local_xf(n: Node3D) -> Variant:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != _model:
		if at == null or at == _bridge or at is SubViewport or (at is Node3D and not at.visible) \
				or _moves(at):
			return null
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## What a material looks like apart from its colour, if it is a plain one
## whose colour can go into the vertices; "" otherwise.
func _plain_look(m: Material) -> String:
	var sm := m as StandardMaterial3D
	if sm == null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.albedo_color.a < 1.0 \
			or sm.emission_enabled or sm.albedo_texture != null or sm.normal_enabled or sm.rim_enabled \
			or sm.clearcoat_enabled or sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
			or sm.grow or sm.uv1_triplanar or sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED \
			or sm.next_pass != null:
		return ""
	return "%d,%d,%d,%d,%.3f,%.3f,%.3f,%d,%d" % [sm.shading_mode, sm.diffuse_mode, sm.specular_mode,
		sm.cull_mode, sm.roughness, sm.metallic, sm.metallic_specular, int(sm.disable_receive_shadows),
		int(sm.disable_fog)]


## The shapes being joined, as arrays: {mesh, v, n, c, i (empty: in order),
## tint (the colours in each tint asked for)}. Most parts are copies of a few
## shapes, and reading one back from the graphics chip is slow on a phone.
static var _shapes := {}
const SHAPES_KEPT := 600


static func _shape(mesh: Mesh, si: int) -> Dictionary:
	var key := "%d|%d" % [mesh.get_instance_id(), si]
	if mesh is BoxMesh:
		key = "box%s|%s,%s,%s" % [mesh.size, mesh.subdivide_width, mesh.subdivide_height, mesh.subdivide_depth]
	if _shapes.has(key):
		return _shapes[key]
	# A primitive works its arrays out itself.
	var arr: Array = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(si)
	var out := _shape_of(arr)
	out.mesh = mesh       # kept, so that its id stays its own
	if _shapes.size() >= SHAPES_KEPT:
		_shapes.clear()
	_shapes[key] = out
	return out


static func _shape_of(arr: Array) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n = arr[Mesh.ARRAY_NORMAL]
	if n == null or (n as PackedVector3Array).size() != v.size():
		n = PackedVector3Array()
		n.resize(v.size())
		n.fill(Vector3.UP)
	var c = arr[Mesh.ARRAY_COLOR]
	if c == null or (c as PackedColorArray).size() != v.size():
		c = PackedColorArray()
	var i = arr[Mesh.ARRAY_INDEX]
	return {v = v, n = n, c = c, i = i if i != null else PackedInt32Array(), tint = {}}


## A shape's colours with a material's: the material's times the vertex
## colour it uses.
static func _tinted(shape: Dictionary, mat: StandardMaterial3D) -> PackedColorArray:
	var use_vc: bool = mat.vertex_color_use_as_albedo and not shape.c.is_empty()
	var key := "%s%s%s" % [mat.albedo_color, use_vc, mat.vertex_color_is_srgb]
	if shape.tint.has(key):
		return shape.tint[key]
	var base := mat.albedo_color.srgb_to_linear()
	var out := PackedColorArray()
	out.resize(shape.v.size())
	if use_vc:
		var cols: PackedColorArray = shape.c
		for k in cols.size():
			var vc: Color = cols[k].srgb_to_linear() if mat.vertex_color_is_srgb else cols[k]
			out[k] = Color(base.r * vc.r, base.g * vc.g, base.b * vc.b, 1.0).linear_to_srgb()
	else:
		out.fill(Color(base.r, base.g, base.b, 1.0).linear_to_srgb())
	shape.tint[key] = out
	return out


## 0, 1, 2...: the points of a shape without an index, in order.
static var _in_order := PackedInt32Array()


## One shape into a group: moved into place, its colour in the vertices.
func _append(g: Dictionary, shape: Dictionary, xf: Transform3D, mat: StandardMaterial3D) -> void:
	# Taken out of the dictionary while they grow, so they are not copied.
	var gv: PackedVector3Array = g.v
	var gn: PackedVector3Array = g.n
	var gc: PackedColorArray = g.c
	var gi: PackedInt32Array = g.i
	g.v = PackedVector3Array()
	g.n = PackedVector3Array()
	g.c = PackedColorArray()
	g.i = PackedInt32Array()
	var first: int = gv.size()
	var count: int = shape.v.size()
	gv.append_array(xf * (shape.v as PackedVector3Array))
	var nb := xf.basis.inverse().transposed()
	var turned: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (shape.n as PackedVector3Array)
	if not xf.basis.is_conformal() or absf(absf(xf.basis.determinant()) - 1.0) > 1e-4:
		for k in count:
			turned[k] = turned[k].normalized()
	gn.append_array(turned)
	gc.append_array(_tinted(shape, mat))
	var tri: PackedInt32Array = shape.i
	var flip := xf.basis.determinant() < 0.0
	if tri.is_empty() and not flip:
		while _in_order.size() < first + count:
			_in_order.append(_in_order.size())
		gi.append_array(_in_order.slice(first, first + count - count % 3))
	else:
		if tri.is_empty():
			tri = PackedInt32Array(range(count))
		var at := gi.size()
		var n := tri.size() - tri.size() % 3
		gi.resize(at + n)
		var second := 2 if flip else 1
		var third := 1 if flip else 2
		for k in range(0, n, 3):
			gi[at + k] = first + tri[k]
			gi[at + k + 1] = first + tri[k + second]
			gi[at + k + 2] = first + tri[k + third]
	g.v = gv
	g.n = gn
	g.c = gc
	g.i = gi


## A shape of ground pushed out along the river from z0 to z1. Faces that
## look up are grass, the rest rock or earth; every face is cut into small
## triangles with a slightly different shade, as the world picture's ground.
func _prism(st: SurfaceTool, poly: PackedVector2Array, z0: float, z1: float, kind: String, rng: RandomNumberGenerator) -> void:
	var pts: Array = []
	for p in poly:
		pts.append(_p(p.x, p.y))
	var n := pts.size()
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	mid /= n
	var side: Array = EARTH if kind == "earth" else ROCK
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var e := b - a
		var nrm := Vector3(e.y, -e.x, 0).normalized()
		if nrm.dot((a + b) / 2.0 - mid) < 0.0:
			nrm = -nrm
		var cols: Array = GRASS if nrm.y > 0.7 else side
		# Cells of about 0.25 along the edge and along the river.
		var ne := clampi(ceili(e.length() / 0.25), 1, 40)
		var nz := clampi(ceili((z1 - z0) / 0.3), 1, 60)
		for u in ne:
			for v in nz:
				var p00 := a + e * (float(u) / ne) + Vector3(0, 0, lerpf(z0, z1, float(v) / nz))
				var p10 := a + e * (float(u + 1) / ne) + Vector3(0, 0, lerpf(z0, z1, float(v) / nz))
				var p01 := p00 + Vector3(0, 0, (z1 - z0) / nz)
				var p11 := p10 + Vector3(0, 0, (z1 - z0) / nz)
				_tri(st, p00, p10, p11, nrm, cols, rng)
				_tri(st, p00, p11, p01, nrm, cols, rng)
	# The ends (only the rock's front shows).
	for zz in [z0, z1]:
		var out := Vector3(0, 0, signf(zz - (z0 + z1) / 2.0))
		for i in range(1, n - 1):
			var a: Vector3 = pts[0] + Vector3(0, 0, zz)
			var b: Vector3 = pts[i] + Vector3(0, 0, zz)
			var c: Vector3 = pts[i + 1] + Vector3(0, 0, zz)
			_tri(st, a, b, c, out, side, rng)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, cols: Array, rng: RandomNumberGenerator) -> void:
	if (b - a).cross(c - a).dot(nrm) < 0.0:
		var t := b
		b = c
		c = t
	var col := Color(cols[rng.randi() % cols.size()])
	var k := 1.0 + rng.randf_range(-0.04, 0.04)
	col = Color(col.r * k, col.g * k, col.b * k)
	for p in [a, c, b]:
		st.set_normal(nrm)
		st.set_color(col)
		st.add_vertex(p)


func _water() -> void:
	var length: float = data.bays * 50.0
	var w := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3((length + 140.0) * U, 0.02, FRONT - BACK)
	w.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("4FAFCB", 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.metallic_specular = 0.7
	w.material_override = m
	w.position = _p(length / 2.0, data.water) + Vector3(0, -0.01, (FRONT + BACK) / 2.0)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(w)
	# The river bed, seen through the water.
	var bed := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3((length + 140.0) * U, 0.02, FRONT - BACK)
	bed.mesh = bm
	bed.material_override = _model._mat("7D8C7A")
	bed.position = _p(length / 2.0, maxf(data.left.bottom, data.right.bottom)) + Vector3(0, 0, (FRONT + BACK) / 2.0)
	_model.add_child(bed)


## The road on both banks, with its white lines, up to the bridge ends.
func _road() -> void:
	var length: float = data.bays * 50.0
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else length
		var y0: float = 0.0 if side == 0 else data.rise
		var dir := -1.0 if side == 0 else 1.0
		var run := 600.0
		var c := _p(x0 + dir * run / 2.0, y0)
		var key_t := Transform3D(Basis(), c + Vector3(0, ROAD_TOP - 0.006, 0))
		_model._box(Vector3(run * U, 0.012, 0.5), key_t, "5F6469", true, false)
		for z in [-0.215, 0.215]:
			_model._box(Vector3(run * U, 0.003, 0.018), Transform3D(Basis(), c + Vector3(0, ROAD_TOP + 0.001, z)), "F2F2EC", true, false)
		for z in [-0.28, 0.28]:
			_model._box(Vector3(run * U, 0.008, 0.06), Transform3D(Basis(), c + Vector3(0, ROAD_TOP - 0.008, z)), "B8B29A", true, false)


## Trees, bushes and rocks on the banks, behind the road; boulders on the
## river's edge; clouds.
func _scenery(rng: RandomNumberGenerator) -> void:
	var length: float = data.bays * 50.0
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else length
		var y0: float = 0.0 if side == 0 else data.rise
		var dir := -1.0 if side == 0 else 1.0
		var top := y0
		if data.has("crag") and side == 0:
			top = data.crag.top
		for k in 9:
			var x := x0 + dir * rng.randf_range(60.0, 420.0)
			var z := rng.randf_range(-6.0, -0.9)
			var at := _p(x, top, z)
			match k % 4:
				0:
					_hills.tree(at, rng.randf_range(0.8, 1.1))
				1:
					_hills.pine(at, rng.randf_range(0.8, 1.2))
				2:
					_hills.bush(at, rng.randf_range(0.7, 1.0))
				_:
					_hills.boulder(at, rng.randf_range(0.15, 0.3))
		for k in 3:
			var x := x0 + dir * rng.randf_range(40.0, 300.0)
			_hills.flowers(_p(x, top, rng.randf_range(0.45, 1.6)), 0.9)
		# Boulders where the bank meets the water, away from the bridge.
		var bank: Dictionary = data.left if side == 0 else data.right
		var toe := x0 - dir * (48.0 if bank.kind == "earth" else 0.0)
		for k in 5:
			var z := rng.randf_range(-7.0, -0.8) if k < 3 else rng.randf_range(0.8, 3.0)
			_hills.boulder(_p(toe - dir * rng.randf_range(0.0, 8.0), data.water, z), rng.randf_range(0.12, 0.26))
	_hills._clouds()


# ------------------------------------------------------------------ bridge

func _build_bridge() -> void:
	_redraw()
	if data.is_empty() or sim == null:
		return
	if not _ground_built:
		# The last place's framing: _aim works out this one's below (else the
		# reflection was sorted for both).
		_shot = {}
		_build_ground()
		start_intro()
	# The camera frames the bridge too (its top), so again for a new one.
	_aim()
	if _bridge:
		_bridge.queue_free()
	_bridge = Node3D.new()
	_model.add_child(_bridge)
	var style: Dictionary = WORLD_STYLES[_world()].duplicate()
	style.deck = _deck_style(data.get("deck", "road"))
	_rb = RealBridge.new(_model, style)
	_limp = {}
	_pieces = []
	_rest = PackedFloat64Array()
	_joints = []
	_vehicles = []
	_leaving = []
	_vehicle_key = ""
	# Pieces, and what meets at each joint (for its plates).
	var links := {}
	var chord := {}
	_set_layers()
	_set_roads()
	for i in sim.ba.size():
		_pieces.append(null)
		_rest.append(0.0)
		chord[i] = _build_piece(i)
		if sim.btype[i] == Sim.PULL:
			_limp_parts()     # now, not during the test
	var kinds: Dictionary = WORLD_KINDS[_world()]
	var deck_joint := {}
	for i in sim.ba.size():
		var a: int = sim.ba[i]
		var b: int = sim.bb[i]
		var kind: String = kinds[sim.btype[i]]
		if kind == "d":
			deck_joint[a] = true
			deck_joint[b] = true
		var role: String = chord[i] if kind == "d" else kind
		if role == "" or role in RealBridge.PULLS:
			continue
		var d := Vector2(sim.nx[b] - sim.nx[a], -(sim.ny[b] - sim.ny[a])).normalized()
		links.get_or_add(a, []).append([d, role])
		links.get_or_add(b, []).append([-d, role])
	for j in links:
		var at := _p(sim.nx[j], sim.ny[j])
		var node := _capture(func(): _rb._joint(at, links[j], deck_joint.has(j), _over_road(at), _clear))
		for c in node.get_children():
			c.transform = Transform3D(Basis(), -at) * c.transform
		node.position = at
		var refs := []
		for i in sim.ba.size():
			if sim.ba[i] == j or sim.bb[i] == j:
				refs.append([i, _angle(i)])
		_joints.append([node, j, refs])
	sync()


func _deck_style(deck: String) -> String:
	if deck == "rail":
		return "jungle_rail" if _world() == "jungle" else "toy_rail"
	return String(WORLD_STYLES[_world()].deck)


## Whether road piece i is the lower deck's (or half of one: by the older of its
## joints, the bridge's own; the top deck's come first).
func _on_lower(i: int) -> bool:
	return mini(sim.ba[i], sim.bb[i]) > int(data.bays)


func _world() -> String:
	return data.get("world", "hills")


## Runs `build` and moves whatever it added to the model into a new node.
func _capture(build: Callable) -> Node3D:
	var before := _model.get_child_count()
	build.call()
	var node := Node3D.new()
	var added: Array = _model.get_children().slice(before)
	_bridge.add_child(node)
	for c in added:
		_model.remove_child(c)
		node.add_child(c)
	if merge_static and not _in_test:
		_merge_part(node)
	return node


## Set while the halves of snapped pieces are built during a test: they are
## not joined, which on a phone cost a frame or more a snap; they are few, and
## soon fall out of view.
var _in_test := false


## Each toy piece's layer, so that no two meeting at a joint or crossing share one:
## they are set a little in front of each other, as real construction beams are.
const LAYERS := 6
const LAYER_STEP := 0.003
var _layers := PackedInt32Array()


func _set_layers() -> void:
	_layers.clear()
	if _world() != "toy":
		return
	var used := {}          # joint -> the layers taken there, as bits
	for i in sim.ba.size():
		var taken: int = used.get(sim.ba[i], 0) | used.get(sim.bb[i], 0)
		var a := Vector2(sim.nx[sim.ba[i]], sim.ny[sim.ba[i]])
		var b := Vector2(sim.nx[sim.bb[i]], sim.ny[sim.bb[i]])
		for j in i:
			if Geometry2D.segment_intersects_segment(a, b, Vector2(sim.nx[sim.ba[j]], sim.ny[sim.ba[j]]), Vector2(sim.nx[sim.bb[j]], sim.ny[sim.bb[j]])) != null:
				taken |= 1 << _layers[j]
		var l := 0
		while l < LAYERS - 1 and taken & (1 << l):
			l += 1
		_layers.append(l)
		for n in [sim.ba[i], sim.bb[i]]:
			used[n] = int(used.get(n, 0)) | (1 << l)


func _layer_z(i: int) -> float:
	if _layers.is_empty():
		return 0.0
	# The halves of snapped pieces, built during a test: any.
	var l := _layers[i] if i < _layers.size() else i % LAYERS
	return (l - (LAYERS - 1) / 2.0) * LAYER_STEP


## Piece i, lying along x from the origin. Returns the deck's chord material
## (for the plates of the joints at its ends) for a deck piece.
func _build_piece(i: int) -> String:
	var length: float = sim.bl[i] * U
	var kind: String = WORLD_KINDS[_world()][sim.btype[i]]
	_rb.layer_z = _layer_z(i)
	if kind == "d" and data.has("deck2"):
		_rb.deck = _deck_style(data.deck2.deck if _on_lower(i) else data.deck)
	var chord := [""]          # an array: a lambda cannot assign to an outer local
	var masonry := kind in ["stone", "soot_brick", "blocks", "dry_stone"]
	var node := _capture(_piece_meshes.bind(kind, length, chord, _brick_ends(i) if kind in ["soot_brick", "blocks", "dry_stone"] else Vector2.ZERO,
		masonry and _stands_over_road(i)))
	if i < _pieces.size():
		_pieces[i] = node
		_rest[i] = length
	else:
		_pieces.append(node)
		_rest.append(length)
	return chord[0]


## The meshes a limp piece of this world is made of: {links, ends (each [mesh,
## material, shadow]), unit (a link's length)}.
func _limp_parts() -> Dictionary:
	var kind: String = WORLD_KINDS[_world()][Sim.PULL]
	if _limp_meshes.has(kind):
		return _limp_meshes[kind]
	var out := {unit = RealBridge.LIMP_LINK[kind], links = [], ends = []}
	for part in [["links", _rb.limp_link], ["ends", _rb.limp_end]]:
		var node := _capture((part[1] as Callable).bind(kind))
		_merge_part(node)
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			out[part[0]].append([mi.mesh, mi.get_active_material(0), mi.cast_shadow])
		node.queue_free()
	_limp_meshes[kind] = out
	return out


## Draws piece i, one that only pulls, limp if it is. True if so.
func _sync_limp(i: int) -> bool:
	var a: int = sim.ba[i]
	var b: int = sim.bb[i]
	var stub: bool = sim.bstub[i] != 0
	if stub and a > b:         # held by its older joint, the bridge's own
		var c := a
		a = b
		b = c
	var pa3 := _p(sim.nx[a], sim.ny[a])
	var pb3 := _p(sim.nx[b], sim.ny[b])
	var pa := Vector2(pa3.x, pa3.y)
	var pb := Vector2(pb3.x, pb3.y)
	var length: float = sim.bl[i] * U
	if not _limp.has(i):
		if not stub and pa.distance_to(pb) > length * SLACK_ON:
			return false
		var l = Limp.new(_limp_parts(), pa, pb, length, Vector2(sim.nvx[a], -sim.nvy[a]) * U, Vector2(sim.nvx[b], -sim.nvy[b]) * U,
			not stub, sim.t, 1.0 if i % 2 == 0 else -1.0)
		_bridge.add_child(l.node)
		_limp[i] = l
	elif not stub and pa.distance_to(pb) > length * SLACK_OFF:
		_limp[i].node.queue_free()
		_limp.erase(i)
		return false
	var rope = _limp[i]
	var water: float = -1e9 if data.get("dry", false) else float(_model._water_y)
	rope.move(sim.t, pa, pb, _p(0.0, sim.node_floor).y + 0.01, water, sim, U, data.bays * 25.0)
	var mid: Vector2 = rope.middle()
	_reflect(rope.node, mid.y)
	_wet(rope.node, Vector3(mid.x, mid.y, 0), false)
	return true


## The roads as built, each a line of points (3D, left to right), and how high
## over one a piece must be to cross it from side to side: the tallest vehicle
## of the place's tests, and a little.
var _roads: Array = []
var _clear := 0.0
## Tops of the vehicles' models over the road (tools: make_vehicle's bounds).
const VEHICLE_TOP := {car = 0.24, van = 0.27, pickup = 0.21, truck = 0.37, bus = 0.38, tractor = 0.23, tanker = 0.44,
	steam_car = 0.31, steam_bus = 0.36, steam_wagon = 0.44, traction_engine = 0.54,
	toy_car = 0.31, toy_van = 0.4, toy_loader = 0.41, toy_truck = 0.4, toy_engine = 0.36, toy_coach = 0.3, toy_wagon = 0.26,
	tuktuk = 0.38, jeep = 0.38, jungle_bus = 0.44, log_truck = 0.43,
	jungle_engine = 0.38, jungle_coach = 0.32, jungle_wagon = 0.32}


func _set_roads() -> void:
	var main := PackedVector2Array()
	for k in int(data.bays) + 1:
		var p := _p(sim.nx[k], sim.ny[k])
		main.append(Vector2(p.x, p.y))
	_roads = [main]
	if data.has("deck2"):
		var y := _p(0.0, float(data.deck2.y)).y
		_roads.append(PackedVector2Array([Vector2(main[0].x, y), Vector2(main[-1].x, y)]))
	_clear = 0.0
	for l in Loads.for_scenario(data):
		for key in Loads.vehicles(l):
			_clear = maxf(_clear, VEHICLE_TOP.get(key, 0.45))
	_clear += 0.05


## How high a point is over the nearest road under it; -1 if there is none.
func _over_road(p: Vector3) -> float:
	var out := -1.0
	for road: PackedVector2Array in _roads:
		var y := road[-1].y
		for k in road.size() - 1:
			if p.x <= road[k + 1].x:
				y = lerpf(road[k].y, road[k + 1].y, clampf((p.x - road[k].x) / (road[k + 1].x - road[k].x), 0.0, 1.0))
				break
		if p.y > y + 0.001 and (out < 0.0 or p.y - y < out):
			out = p.y - y
	return out


## Whether any of piece i is over a road, not just touching it.
func _stands_over_road(i: int) -> bool:
	var a := _p(sim.nx[sim.ba[i]], sim.ny[sim.ba[i]])
	var b := _p(sim.nx[sim.bb[i]], sim.ny[sim.bb[i]])
	for u in [0.0, 0.5, 1.0]:
		if _over_road(a.lerp(b, u)) > 0.02:
			return true
	return false


## How far a brick piece stops short of each end, so that its corner does not
## come up through the road where it meets it.
func _brick_ends(i: int) -> Vector2:
	var out := Vector2.ZERO
	var slope := absf(_angle(i))
	slope = minf(slope, PI - slope)
	if slope < 0.05:
		return out
	var back := maxf(0.0, (RealBridge.BRICK_T / 2.0 * cos(slope) - 0.012) / sin(slope))
	back = minf(back, sim.bl[i] * U * 0.3)
	for j in sim.btype.size():
		if sim.btype[j] != Sim.DECK or j == i:
			continue
		for e in 2:
			var n: int = sim.ba[i] if e == 0 else sim.bb[i]
			if sim.ba[j] == n or sim.bb[j] == n:
				out[e] = back
	return out


func _piece_meshes(kind: String, length: float, chord: Array, ends := Vector2.ZERO, ribs := false) -> void:
	var mid := Vector3(length / 2.0, 0, 0)
	match kind:
		"d":
			chord[0] = _rb._deck(length, mid, Basis())
		"steel":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._ibeam(length, mid + Vector3(0, 0, z), Basis(), RealBridge.BEAM_H, _rb.paint)
		"timber":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._timber(length, mid + Vector3(0, 0, z), Basis())
		"cable":
			_rb._cable(Vector3.ZERO, Vector3(length, 0, 0), mid, Vector3.RIGHT)
		"stone":
			if ribs:
				for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
					_rb._stone(length, mid + Vector3(0, 0, z), Basis(), RealBridge.BRICK_T, RealBridge.RIB)
			else:
				_rb._stone(length, mid, Basis())
		"creosote":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._timber(length, mid + Vector3(0, 0, z), Basis(), RealBridge.INDUSTRIAL.tar, RealBridge.INDUSTRIAL.tar_edge)
		"wrought":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._wrought(length, mid + Vector3(0, 0, z), Basis())
		"eyebar":
			_rb._eyebar(length, mid, Basis())
		"lolly":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._lolly(length, mid + Vector3(0, 0, z), Basis())
		"plastic":
			# Each beam of the kit in its own colour, the same on both sides.
			var col: String = RealBridge.TOY[_rb._toy_n % 4]
			_rb._toy_n += 1
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._plastic(length, mid + Vector3(0, 0, z), Basis(), col)
		"yarn":
			_rb._yarn(Vector3.ZERO, Vector3(length, 0, 0), mid, Vector3.RIGHT)
		"bamboo":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._bamboo(length, mid + Vector3(0, 0, z), Basis())
		"logs":
			for z in [-RealBridge.HALF_W, RealBridge.HALF_W]:
				_rb._log(length, mid + Vector3(0, 0, z), Basis())
		"rope":
			_rb._cord(Vector3.ZERO, Vector3(length, 0, 0), mid, Vector3.RIGHT, 0.011, RealBridge.ROPE, RealBridge.KNOT, true)
		"dry_stone":
			for z in ([-RealBridge.HALF_W, RealBridge.HALF_W] if ribs else [0.0]):
				_rb._dry_stone(length - ends.x - ends.y, mid + Vector3((ends.x - ends.y) / 2.0, 0, z), Basis(), RealBridge.BRICK_T, RealBridge.RIB if ribs else RealBridge.WIDE)
		"blocks":
			_rb._blocks(length - ends.x - ends.y, mid + Vector3((ends.x - ends.y) / 2.0, 0, 0), Basis(), 0.1, ribs)
		"soot_brick":
			for z in ([-RealBridge.HALF_W, RealBridge.HALF_W] if ribs else [0.0]):
				_rb._brick(length - ends.x - ends.y, mid + Vector3((ends.x - ends.y) / 2.0, 0, z), Basis(), RealBridge.BRICK_T, RealBridge.RIB if ribs else RealBridge.WIDE, 3, RealBridge.INDUSTRIAL.brick, RealBridge.INDUSTRIAL.mortar, RealBridge.INDUSTRIAL.edge)


func _angle(i: int) -> float:
	var a: int = sim.ba[i]
	var b: int = sim.bb[i]
	return atan2(-(sim.ny[b] - sim.ny[a]), sim.nx[b] - sim.nx[a])


## A scenario's own light (its `light`: any of sun, sun_color, sun_dir,
## ambient, ambient_color, bg, sky_top, fog_begin and fog_end), over the
## card's style.
func _apply_light() -> void:
	var l: Dictionary = (_view.style as Dictionary).duplicate()
	l.merge(data.get("light", {}), true)
	for n in (_view.vp as SubViewport).get_children():
		if n is WorldEnvironment:
			var env: Environment = (n as WorldEnvironment).environment
			env.background_color = l.bg
			env.fog_light_color = l.bg
			env.ambient_light_color = l.ambient_color
			env.ambient_light_energy = l.ambient * (float(SceneView.gl.ambient) if SceneView._gl() else 1.0)
			if l.has("fog_begin"):
				env.fog_depth_begin = l.fog_begin
				env.fog_depth_end = l.fog_end
			if env.sky and env.sky.sky_material is ShaderMaterial:
				(env.sky.sky_material as ShaderMaterial).set_shader_parameter("horizon", l.bg)
				(env.sky.sky_material as ShaderMaterial).set_shader_parameter("top", l.sky_top)
		elif n is DirectionalLight3D:
			var sun := n as DirectionalLight3D
			sun.light_color = l.sun_color
			sun.light_energy = l.sun * (float(SceneView.gl.sun) if SceneView._gl() else 1.0)
			sun.transform = Transform3D(Basis.looking_at(l.sun_dir), Vector3.ZERO)


## Scenery that moves while the card runs a test, by the test's clock, so a
## replay moves it the same: nodes with a "spin" meta, Vector4(axis x, y, z,
## radians a second), turn (a mill wheel); nodes with a "glide" meta,
## Vector4(velocity x, y, z, seconds), move from where they were built at that
## velocity for that many seconds, then stop (a barge passing under the bridge);
## nodes with a "flow" meta, Vector4(velocity x, y, z, seconds), do the same
## over and over (foam on fast water: the same again every velocity x seconds
## along it, so the jump back does not show); nodes with a "smoke" meta get the
## clock itself (world/smoke.gdshader); nodes with an "awake" meta show once the
## bridge has fallen, or until then (the cat's eyes). A glide with a "gentle" meta (a train)
## gathers speed and slows to its stop, and goes on after the test (drive_on); with an "eased"
## one (a boat with a wake) only the first.
var _spinners: Array = []


## How long at full speed a train that runs for `w` seconds has gone after `t`:
## it gathers speed, and slows to its stop (as in world/smoke.gdshader).
static func glide_at(t: float, w: float) -> float:
	var r := minf(2.0, w / 3.0)
	t = clampf(t, 0.0, w + r)
	if t < r:
		return t * t / (2.0 * r)
	if t < w:
		return t - r / 2.0
	return w - (w + r - t) * (w + r - t) / (2.0 * r)


## Seconds the scenery has gone on for since this card's test ended.
var _over := 0.0


## A place with a train: it drives on when the card's test is over, until it
## has gone by. False when there is nothing left to move.
func drive_on(delta: float) -> bool:
	if sim == null or not sim.done:
		return false
	var left := false
	for sp: Node3D in _spinners:
		if sp.has_meta("gentle") and float(sim.t) + _over < float((sp.get_meta("glide") as Vector4).w) + 2.0:
			left = true
	if not left:
		return false
	_over += delta
	_redraw()
	_move_scenery(float(sim.t) + _over)
	return true


func _move_scenery(t: float) -> void:
	for sp: Node3D in _spinners:
		if sp.has_meta("smoke"):
			(sp as MeshInstance3D).material_override.set_shader_parameter("time", t)
			continue
		if sp.has_meta("flow"):
			var fl: Vector4 = sp.get_meta("flow")
			sp.position = Vector3(fl.x, fl.y, fl.z) * fposmod(t, fl.w)
			continue
		if sp.has_meta("glide"):
			var gl: Vector4 = sp.get_meta("glide")
			if not sp.has_meta("glide_from"):
				sp.set_meta("glide_from", sp.position)
			sp.position = (sp.get_meta("glide_from") as Vector3) + Vector3(gl.x, gl.y, gl.z) \
				* (glide_at(t, gl.w) if sp.has_meta("gentle") or sp.has_meta("eased") else clampf(t, 0.0, gl.w))
			continue
		if sp.has_meta("breathe"):
			# Rises and falls on its foot: [how much, seconds a breath].
			var br: Vector4 = sp.get_meta("breathe")
			sp.scale = Vector3(1.0 + br.x * 0.3 * sin(TAU * t / br.y), 1.0 + br.x * sin(TAU * t / br.y), 1.0)
			continue
		if sp.has_meta("awake"):
			# Shown once this card's bridge has fallen (x 1), or until then (x 0).
			sp.visible = (sim != null and float(sim.fail_t) >= 0.0) == ((sp.get_meta("awake") as Vector4).x > 0.5)
			continue
		var s: Vector4 = sp.get_meta("spin")
		sp.basis = Basis(Vector3(s.x, s.y, s.z), t * s.w)


## Places everything where the simulation has it now.
func sync() -> void:
	_redraw()
	if sim == null or _bridge == null:
		return
	if not sim.done:
		_over = 0.0
	_move_scenery(float(sim.t) + _over)
	# Halves of snapped pieces, added since the last frame.
	_in_test = true
	while _pieces.size() < sim.ba.size():
		if sim.btype[_pieces.size()] == Sim.PULL:
			_pieces.append(null)       # a limp half (_sync_limp)
			_rest.append(0.0)
		else:
			_build_piece(_pieces.size())
	_in_test = false
	for i in sim.ba.size():
		var node: Node3D = _pieces[i]
		if sim.bbroken[i]:
			node.visible = false
			if _limp.has(i):
				_limp[i].node.queue_free()
				_limp.erase(i)
			continue
		if sim.btype[i] == Sim.PULL:
			var limp := _sync_limp(i)
			if node:
				node.visible = not limp
			if limp:
				continue
		var a := _p(sim.nx[sim.ba[i]], sim.ny[sim.ba[i]])
		var b := _p(sim.nx[sim.bb[i]], sim.ny[sim.bb[i]])
		var d := b - a
		var stretch := d.length() / _rest[i] if _rest[i] > 0.0 else 1.0
		node.transform = Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)) * Basis.from_scale(Vector3(stretch, 1, 1)), a)
		_reflect(node, (a.y + b.y) / 2.0)
		_wet(node, (a + b) / 2.0, false)
	for jt in _joints:
		var node: Node3D = jt[0]
		var j: int = jt[1]
		var turn := 0.0
		for ref in jt[2]:
			if not sim.bbroken[ref[0]]:
				turn = _angle(ref[0]) - ref[1]
				break
		node.transform = Transform3D(Basis(Vector3.BACK, turn), _p(sim.nx[j], sim.ny[j]))
		_reflect(node, node.position.y)
	_sync_vehicle()


## The water's mirror camera has no clipping plane: whatever lies under the
## water would show in it, mirrored the same distance above the surface (a
## sunken piece looks like a reflection further off). So what has sunk, its
## centre below the surface, leaves the reflection's layer (1) for layer 3,
## which only the card's own camera draws.
const UNDER_WATER_LAYER := 4
## What only the reflection draws: a trimmed valley (tools/trim_valleys.gd) has
## a mesh of its own for each pass.
const MIRROR_ONLY_LAYER := 16


func _reflect(node: Node3D, centre_y: float) -> void:
	if _model._refl_vp == null:
		return
	var above: bool = centre_y > _model._water_y
	if node.get_meta("above", true) == above:
		return
	node.set_meta("above", above)
	var all: Array = node.find_children("*", "VisualInstance3D", true, false)
	if node is VisualInstance3D:
		all.append(node)
	for vi: VisualInstance3D in all:
		vi.layers = 1 if above else UNDER_WATER_LAYER


## A splash when `node` (its middle at `centre`) goes under the water. The
## first look at a node only notes where it is: pieces built under the water,
## or a test jumped to its end, do not splash.
func _wet(node: Node3D, centre: Vector3, big: bool) -> void:
	var under: bool = centre.y < _model._water_y
	if not node.has_meta("under"):
		node.set_meta("under", under)
		return
	if node.get_meta("under") == under:
		return
	node.set_meta("under", under)
	if not under or not splashes or data.get("dry", false):
		return
	if not big and sim.t - _last_splash_t < SPLASH_GAP:
		return
	_last_splash_t = sim.t
	var sp = Splash.new()
	sp.size = 2.5 if big else 1.0
	# Placed before it joins: its droplets are thrown out in world space as
	# soon as it is ready.
	sp.position = Vector3(centre.x, _model._water_y, centre.z)
	_bridge.get_parent().add_child(sp)
	splashed.emit(big)


func _sync_vehicle() -> void:
	# The step on the road: its vehicle keys and each one's two wheel points.
	var step := ""
	var points := []
	if sim.done and not sim.results.is_empty() and sim.results[-1] == "held":
		# The last test got across: it drives on out of view (_drive_off).
		pass
	elif sim.vi >= 0 and not sim.veh.is_empty():
		step = String(sim.convoy[sim.vi]).get_slice(" ", 0)
		for k in sim.nw:
			points.append(_p(sim.wx[k], sim.wy[k]))
	elif sim.vi < 0 and not sim.convoy.is_empty():
		# Before the first step starts (the choosing, then the start delay
		# while gravity comes on) it waits where the simulation will set it
		# off from standstill, near the bridge.
		step = String(sim.convoy[0]).get_slice(" ", 0)
		for l in Sim.lanes(step):
			var rear: float = sim.gap_left - sim.spawn_back
			var road: float = sim.gap_ly + (sim.deck2_y if l.low else 0.0)
			for j in l.keys.size():
				var v: Dictionary = sim.VEHICLES[l.keys[j]]
				if j > 0:
					rear -= sim.VEHICLES[l.keys[j - 1]].r + v.get("follow", sim.FOLLOW) + v.r + v.wb
				points.append(_p(rear, road - v.r))
				points.append(_p(rear + v.wb, road - v.r))
	if step != _vehicle_key:
		# Vehicles that got across drive on out of view; the next test's may
		# already be coming in meanwhile. Others (fallen) go at once.
		var across: bool = not sim.results.is_empty() and sim.results[-1] == "held"
		for v in _vehicles:
			if across and v.has("x") and v.x > sim.gap_right:
				_leaving.append(v)
			else:
				v.node.queue_free()
		if not _leaving.is_empty():
			set_process(true)
		_vehicles = []
		_vehicle_key = step
		if step != "":
			for l in Sim.lanes(step):
				var slowest := 1e9
				for key in l.keys:
					slowest = minf(slowest, float(sim.VEHICLES[key].speed))
				for key in l.keys:
					_vehicles.append(_build_vehicle(key))
					_vehicles[-1].speed = slowest
	for j in _vehicles.size():
		var v: Dictionary = _vehicles[j]
		var w0: Vector3 = points[2 * j]
		var w1: Vector3 = points[2 * j + 1]
		var d := w1 - w0
		# On the ground under the simulation's wheel centres.
		var up := Vector3(-d.y, d.x, 0).normalized()
		var r: float = sim.VEHICLES[v.key].r * U
		v.node.transform = Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), (w0 + w1) / 2.0 - up * r + Vector3(0, ROAD_TOP, 0))
		# Its middle is about a wheel's radius above the wheels' bottom.
		_reflect(v.node, v.node.position.y + r)
		_wet(v.node, v.node.position + Vector3(0, r, 0), true)
		# Wheels roll with the distance driven.
		var spin: float = (w0.x + data.bays * 25.0 * U) / v.wheel_r
		for w in v.wheels:
			w[0].basis = Basis(Vector3.RIGHT, spin) * w[1]
		# Where it is, for driving off (simulation units).
		if sim.vi >= 0:
			v.x = sim.wx[2 * j]
			v.y = sim.wy[2 * j]
			v.spin = spin
			v.wb = float(sim.VEHICLES[v.key].wb)
			v.r = float(sim.VEHICLES[v.key].r)
			v.exit = sim.gap_right + sim.spawn_front + float(sim.VEHICLES[v.key].wb) + 20.0


## Vehicles that got across, after the simulation let go of them: they keep
## their speed along the far road (level there) until out of view.
var _leaving: Array = []


func _drive_off(delta: float) -> void:
	if _leaving.is_empty():
		return
	var keep := []
	for v in _leaving:
		if not is_instance_valid(v.node):
			continue
		v.x += v.speed * delta
		if v.x > v.exit:
			v.node.queue_free()
			continue
		var mid := _p(v.x + v.wb / 2.0, v.y)
		v.node.transform = Transform3D(Basis.IDENTITY, mid + Vector3(0, -v.r * U + ROAD_TOP, 0))
		v.spin += v.speed * delta * U / v.wheel_r
		for w in v.wheels:
			w[0].basis = Basis(Vector3.RIGHT, v.spin) * w[1]
		keep.append(v)
	_leaving = keep
	_redraw()


## The models for the simulation's vehicles, all built by our own tools, lightest to heaviest. Players see tests by number, not vehicle
## names, so a model only has to look its weight.
const MODELS := {
	# Green hills, from tools/make_hills.gd.
	car = "res://assets/vehicles/built/car.tscn", pickup = "res://assets/vehicles/built/pickup.tscn",
	van = "res://assets/vehicles/built/van.tscn", tractor = "res://assets/vehicles/built/tractor.tscn",
	truck = "res://assets/vehicles/built/lorry.tscn", tanker = "res://assets/vehicles/built/milk_tanker.tscn",
	bus = "res://assets/vehicles/built/flatbed.tscn",
	# Industrial, from tools/make_industrial.gd.
	steam_car = "res://assets/vehicles/built/steam_car.tscn", steam_bus = "res://assets/vehicles/built/steam_bus.tscn",
	steam_wagon = "res://assets/vehicles/built/steam_wagon.tscn",
	traction_engine = "res://assets/vehicles/built/traction_engine.tscn",
	# Toy room, from tools/make_toys.gd.
	toy_car = "res://assets/vehicles/built/toy_car.tscn", toy_van = "res://assets/vehicles/built/toy_van.tscn",
	toy_loader = "res://assets/vehicles/built/toy_loader.tscn", toy_truck = "res://assets/vehicles/built/toy_truck.tscn",
	toy_engine = "res://assets/vehicles/built/toy_engine.tscn", toy_coach = "res://assets/vehicles/built/toy_coach.tscn",
	toy_wagon = "res://assets/vehicles/built/toy_wagon.tscn",
	# Mountain jungle, from tools/make_jungle.gd.
	tuktuk = "res://assets/vehicles/built/tuktuk.tscn", jeep = "res://assets/vehicles/built/jeep.tscn",
	jungle_bus = "res://assets/vehicles/built/jungle_bus.tscn", log_truck = "res://assets/vehicles/built/log_truck.tscn",
	jungle_engine = "res://assets/vehicles/built/jungle_engine.tscn", jungle_coach = "res://assets/vehicles/built/jungle_coach.tscn",
	jungle_wagon = "res://assets/vehicles/built/jungle_wagon.tscn"}
## Widest a vehicle may be: about the road between the bridge's two trusses.
const MAX_WIDTH := 0.42


## A vehicle model, turned to drive along +x and scaled so its axles are the
## simulation's wheelbase apart: its wheels sit on the two wheel points. A
## vehicle that would then be wider than the road keeps the road's width and
## is lengthened instead. Returns {key, node, wheels ([node, rest basis]),
## wheel_r (the rear wheels' radius as built)}.
var _vehicles: Array = []


func _build_vehicle(key: String) -> Dictionary:
	var out := make_vehicle(key)
	_bridge.add_child(out.node)
	return out


## The same, for any caller (the vehicle icons): the node is not added anywhere.
static func make_vehicle(key: String) -> Dictionary:
	var v: Dictionary = (load("res://sim/bridge_sim.gd") as GDScript).VEHICLES[key]
	var model: String = MODELS.get(key, MODELS.car)
	var root: Node3D = (load(model) as PackedScene).instantiate()
	var wheels := []
	var front := []
	var back := []
	for c in root.find_children("wheel-*", "Node3D", true, false):
		var n := String(c.name)
		if n.begins_with("wheel-front"):
			front.append(c)
		elif n.begins_with("wheel-back-"):
			back.append(c)
	# Model units: wheels stand on y 0; the rear wheels' radius is their
	# centre height; the body is 1.5 wide.
	var r_model: float = back[0].position.y
	var wb_model: float = front[0].position.z - back[0].position.z
	var mid_z: float = (front[0].position.z + back[0].position.z) / 2.0
	var k: float = v.wb * U / wb_model
	var long := 1.0
	if k * 1.5 > MAX_WIDTH:
		long = k / (MAX_WIDTH / 1.5)
		k = MAX_WIDTH / 1.5
	for c in front + back:
		wheels.append([c, c.basis])
	var turn := Basis(Vector3.UP, PI / 2.0)
	root.transform = Transform3D(turn * Basis.from_scale(Vector3(k, k, k * long)), turn * Vector3(0, 0, -mid_z * k * long))
	var node := Node3D.new()
	node.add_child(root)
	return {key = key, node = node, wheels = wheels, wheel_r = r_model * k}
