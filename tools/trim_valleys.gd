extends SceneTree
## Makes a baked valley lighter without changing its picture. A card draws its
## place three times: the picture, the sun's shadows and the water's reflection.
## Here every triangle is looked for from all the places the game's cameras
## stand at (the opening move and the rest, for low and tall bridges, on cards
## of several shapes), from the sun, and in the water; each pass then gets a
## mesh of its own with only what shows in it.
## Run after tools/bake_valleys.gd for the same place:
##   godot --path . --rendering-method gl_compatibility
##     --script res://tools/trim_valleys.gd -- "Jungle stream"
## (the place's whole name; one place a run)
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")

const W := 2000
const ASPECTS := [1.8, 2.4, 3.2]
const MOVES := 9                # moments of the opening move
const SUN_W := 6144
const SUN_SPAN := 24.0          # world units across the sun's picture
const CELL := 2.5
const WATER := -2
const TALL := 0.5

const ID_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
varying flat vec3 id;
void vertex() { id = COLOR.rgb; }
void fragment() { ALBEDO = id; }
"""

var tv := PackedVector3Array()    # the triangles' corners, in the model's space
var tn := PackedVector3Array()
var tc := PackedColorArray()
var tm := PackedInt32Array()      # per triangle: its material
var tcast := PackedByteArray()    # it throws a shadow
var tmirror := PackedByteArray()  # it may show in the water
var tshown := PackedByteArray()   # it is drawn (some pieces only throw a shadow)
var tmesh := PackedInt32Array()   # the joined mesh it comes from
var mats := []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var want := OS.get_cmdline_user_args()
	for sc: Dictionary in Scenarios.all():
		if not sc.get("picture", false) or want.is_empty() or String(sc.name).to_lower() != String(want[0]).to_lower():
			continue
		await _trim(sc)
	quit()


func _trim(sc: Dictionary) -> void:
	var path: String = View3D.baked_path(sc)
	var baked: Node = (load(path) as PackedScene).instantiate()
	if baked.has_meta("trimmed"):
		print("%s is trimmed already: bake it first" % sc.name)
		baked.free()
		return
	var pool: Dictionary = Scenarios.load_pool(sc)
	var v = View3D.new()
	v.size = Vector2(W, W / 2.4)
	v.skip_intro = true
	root.add_child(v)
	v.data = sc
	v.design = pool.designs[0]
	await process_frame
	v.sim = Builder.build(sc, v.design)
	await process_frame
	var water_y: float = v._model._water_y
	var wet: bool = not (baked.get_meta("water") as Array).is_empty()
	var xf: Transform3D = v._model.global_transform

	# All joined triangles.
	var nth := -1
	for c in baked.get_children():
		if not (c is MeshInstance3D and c.has_meta("joined")):
			continue
		nth += 1
		var mk := mats.find(c.material_override)
		if mk < 0:
			mats.append(c.material_override)
			mk = mats.size() - 1
		for si in c.mesh.get_surface_count():
			var a: Array = c.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns = a[Mesh.ARRAY_NORMAL]
			var cs = a[Mesh.ARRAY_COLOR]
			var ix = a[Mesh.ARRAY_INDEX]
			var order: PackedInt32Array = ix if ix != null and not (ix as PackedInt32Array).is_empty() else PackedInt32Array(range(vs.size()))
			for k in range(0, order.size() - 2, 3):
				for j in 3:
					var i := order[k + j]
					tv.append(c.transform * vs[i])
					tn.append((c.transform.basis * ns[i]).normalized())
					tc.append(cs[i] if cs != null and not cs.is_empty() else Color.WHITE)
				tm.append(mk)
				tcast.append(1 if c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0)
				var drawn: bool = c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				tmirror.append(1 if c.layers & 1 and drawn else 0)
				tshown.append(1 if drawn else 0)
				tmesh.append(nth)
	var count := tm.size()
	var seen := PackedByteArray()
	seen.resize(count)
	var cast := seen.duplicate()
	var mirrored := seen.duplicate()

	# The view for what each triangle is: its number as its colour.
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = ID_SHADER
	var all := _id_mesh(vp, mat, xf, func(t: int) -> bool: return tshown[t] == 1)
	var above := _id_mesh(vp, mat, xf, func(t: int) -> bool:
		return tmirror[t] and maxf(tv[t * 3].y, maxf(tv[t * 3 + 1].y, tv[t * 3 + 2].y)) > water_y)
	var sheet := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	# As large as the real one: further off a river may be painted ground.
	var args: Array = baked.get_meta("water")
	var lake: Vector3 = args[0] if wet else Vector3.ONE
	pm.size = Vector2(lake.x, lake.z)
	sheet.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = Shader.new()
	wm.shader.code = ID_SHADER.replace("COLOR.rgb", "vec3(240.0 / 255.0)")
	sheet.material_override = wm
	sheet.position = xf * Vector3(args[1].x if wet else 0.0, water_y, args[1].z if wet else 0.0)
	vp.add_child(sheet)

	# The framings: the extremes of many sets of four bridges.
	var shots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# The framing takes in the view's own bridge too: none there meanwhile, or
	# a tall one keeps every view far off.
	var own: Dictionary = v.design
	v.design = {}
	for asp: float in ASPECTS:
		v.size = Vector2(W, W / asp)
		var found := []
		for r in 60:
			var top := INF
			var low := float(sc.rise)
			var left := 0.0
			for k in (4 if r % 3 else 1):
				for j in pool.designs[rng.randi() % pool.designs.size()].get("joints", []):
					top = minf(top, float(j[1]) - 15.0)
					low = maxf(low, float(j[1]))
					if float(j[0]) < float(sc.bays) * 50.0 * View3D.CHIP_SPAN:
						left = minf(left, float(j[1]))
			v.frame_top = top
			v.frame_low = low
			v.frame_left = left
			v._fit()
			found.append(v._shot.duplicate())
		for by in [func(a, b): return a.dist < b.dist, func(a, b): return a.target.y < b.target.y]:
			found.sort_custom(by)
			for k in [0, 30, 59]:
				shots.append([asp, found[k]])
		# The closest view is of a few low bridges only, which the draw above
		# may miss: each bridge by itself, from the closest to the furthest.
		var alone := []
		for d: Dictionary in pool.designs:
			v.frame_top = INF
			v.frame_low = float(sc.rise)
			v.frame_left = 0.0
			for j in d.get("joints", []):
				v.frame_top = minf(v.frame_top, float(j[1]) - 15.0)
				v.frame_low = maxf(v.frame_low, float(j[1]))
				if float(j[0]) < float(sc.bays) * 50.0 * View3D.CHIP_SPAN:
					v.frame_left = minf(v.frame_left, float(j[1]))
			v._fit()
			alone.append(v._shot.duplicate())
		alone.sort_custom(func(a, b): return a.dist < b.dist)
		var last := -INF
		for k in 5:
			var want_dist := lerpf(alone[0].dist, alone[-1].dist, k / 4.0)
			var best: Dictionary = alone[0]
			for q: Dictionary in alone:
				if absf(q.dist - want_dist) < absf(best.dist - want_dist):
					best = q
			if best.dist > last + 0.01:
				shots.append([asp, best])
				last = best.dist
	v.design = own
	var views := 0
	var stood := PackedVector3Array()
	# The card leaves joined meshes out of its reflection (LevelView
	# _cull_reflection); what it leaves out in all framings stays out.
	var kept := {}
	for s in shots:
		v.size = Vector2(W, W / float(s[0]))
		v._fit()
		v._shot = s[1]
		v._culled_for = ""
		v._cull_reflection()
		var i := 0
		for c in v._model.get_children():
			if c is MeshInstance3D and c.has_meta("joined") and not c.is_queued_for_deletion():
				if c.layers & 1:
					kept[i] = true
				i += 1
		assert(i == nth + 1)
	for t in count:
		if not kept.has(tmesh[t]):
			tmirror[t] = 0
	above.free()
	above = _id_mesh(vp, mat, xf, func(t: int) -> bool:
		return tmirror[t] and maxf(tv[t * 3].y, maxf(tv[t * 3 + 1].y, tv[t * 3 + 2].y)) > water_y)
	for s in shots:
		v._shot = s[1]
		var size := Vector2i(W, int(W / float(s[0])))
		for m in MOVES:
			var t: Transform3D = v._camera_at(float(m) / (MOVES - 1))
			all.visible = true
			sheet.visible = wet
			stood.append(t.origin)
			above.visible = false
			var ids: PackedInt32Array = await _picture(vp, cam, t, size, v)
			_mark(ids, seen)
			views += 1
			if not wet:
				continue
			all.visible = false
			sheet.visible = false
			above.visible = true
			var o := t.origin
			var b := t.basis
			var mt := Transform3D(Basis(Vector3(b.x.x, -b.x.y, b.x.z), Vector3(-b.y.x, b.y.y, -b.y.z), Vector3(b.z.x, -b.z.y, b.z.z)),
				Vector3(o.x, 2.0 * sheet.position.y - o.y, o.z))
			var glass: PackedInt32Array = await _picture(vp, cam, mt, size, v)
			_mark_mirror(glass, ids, size, mirrored)

	# From the sun: what it meets first, and of that what stands in the light of
	# something seen, of the water, of the bridge and its traffic, or of what moves.
	var sun: DirectionalLight3D = v._view.vp.find_children("*", "DirectionalLight3D", true, false)[0]
	all.visible = false
	above.visible = false
	sheet.visible = false
	var casters := _id_mesh(vp, mat, xf, func(t: int) -> bool: return tcast[t] == 1)
	var st := Transform3D(sun.global_basis.orthonormalized(), Vector3.ZERO)
	var look := xf * Vector3(0.0, 0.0, -2.5)
	st.origin = look + st.basis.z * 40.0
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SUN_SPAN
	cam.near = 0.05
	cam.far = 90.0
	cam.global_transform = st
	vp.size = Vector2i(SUN_W, SUN_W)
	var inv := st.affine_inverse() * xf
	var step := 0.012
	var flats := []
	var wide := 6.0
	flats.append([Vector3(-wide, water_y, -8), Vector3(wide, water_y, -8), Vector3(wide, water_y, 3), Vector3(-wide, water_y, 3)])
	var boxes := [AABB(Vector3(-4.5, water_y, -0.6), Vector3(9.0, 2.6 - water_y, 1.2))]
	for c in baked.get_children():
		if c is Node3D and not c.has_meta("joined"):
			for g: GeometryInstance3D in ([c] if c is GeometryInstance3D else []) + c.find_children("*", "GeometryInstance3D", true, false):
				if not (g.material_override is StandardMaterial3D and g.material_override.transparency != 0):
					var at := Transform3D()
					var up: Node = g
					while up != baked:
						if up is Node3D:
							at = up.transform * at
						up = up.get_parent()
					var bx: AABB = at * g.get_aabb()
					if c.has_meta("spin"):
						bx = bx.grow(bx.get_longest_axis_size() * 0.2)
					if c.has_meta("glide"):
						var gl: Vector4 = c.get_meta("glide")
						bx = bx.merge(AABB(bx.position + Vector3(gl.x, gl.y, gl.z) * gl.w, bx.size))
					boxes.append(bx)
	for bx: AABB in boxes:
		for q in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
			flats.append([bx.get_endpoint(q[0]), bx.get_endpoint(q[1]), bx.get_endpoint(q[2]), bx.get_endpoint(q[3])])
	# Something tall far up the sun's way stands before all else here, but the
	# card's shadows do not reach that far: behind it what comes next counts too.
	var heights := PackedFloat32Array()
	for t in count:
		heights.append((inv * ((tv[t * 3] + tv[t * 3 + 1] + tv[t * 3 + 2]) / 3.0)).z)
	var sunny := PackedByteArray()
	sunny.resize(count)
	# The places in the sun's picture to look again at: [pixel, height].
	var deeper := {}
	for layer in 4:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var lit := _ids(vp)
		if layer == 0:
			for t in count:
				if seen[t] and _near(t, stood):
					_shade(lit, inv * tv[t * 3], inv * tv[t * 3 + 1], inv * tv[t * 3 + 2], t, step, cast, heights, deeper)
			for q in flats:
				_shade(lit, inv * q[0], inv * q[1], inv * q[2], -1, step, cast, heights, deeper)
				_shade(lit, inv * q[0], inv * q[2], inv * q[3], -1, step, cast, heights, deeper)
		else:
			for at: int in deeper.keys():
				var t := _tri_of(lit[at])
				if t >= 0 and heights[t] > deeper[at]:
					cast[t] = 1
				if t < 0 or heights[t] - deeper[at] < TALL:
					deeper.erase(at)
		if deeper.is_empty():
			break
		_mark(lit, sunny)
		casters.free()
		casters = _id_mesh(vp, mat, xf, func(t: int) -> bool: return tcast[t] == 1 and sunny[t] == 0)

	# A mesh for each pass.
	for c in baked.get_children():
		if c is MeshInstance3D and c.has_meta("joined"):
			baked.remove_child(c)
			c.free()
	var made := [0, 0, 0]
	var tris := [0, 0, 0]
	for p in 3:
		var keep: PackedByteArray = [seen, cast, mirrored][p]
		var groups := {}
		for t in count:
			if not keep[t]:
				continue
			tris[p] += 1
			var key := "%d" % tm[t]
			if p == 0:
				var mid := (tv[t * 3] + tv[t * 3 + 1] + tv[t * 3 + 2]) / 3.0
				key += "|%d|%d" % [floori(mid.x / CELL), floori(mid.z / CELL)]
			if not groups.has(key):
				groups[key] = [tm[t], []]
			groups[key][1].append(t)
		for key in groups:
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh(groups[key][1], p == 1)
			mi.material_override = mats[groups[key][0]]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if p == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = View3D.MIRROR_ONLY_LAYER if p == 2 else 2
			mi.set_meta("joined", true)
			baked.add_child(mi)
			mi.owner = baked
			made[p] += 1
	baked.set_meta("trimmed", true)
	var out := PackedScene.new()
	out.pack(baked)
	var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles; picture %d in %d meshes, shadows %d in %d, reflection %d in %d; from %d views (%s)" % [
		sc.name, count, tris[0], made[0], tris[1], made[1], tris[2], made[2], views, "saved" if err == OK else "error %d" % err])
	baked.free()


## Near enough to a camera for shadows to be drawn on it.
func _near(t: int, stood: PackedVector3Array) -> bool:
	var reach: float = float(View3D.quality.shadow_distance) + 0.5
	for p in stood:
		for k in 3:
			if tv[t * 3 + k].distance_squared_to(p) < reach * reach:
				return true
	# A big face may be near in its middle only.
	return (tv[t * 3] - tv[t * 3 + 1]).length() + (tv[t * 3] - tv[t * 3 + 2]).length() > 3.0


func _id_mesh(vp: SubViewport, mat: Material, xf: Transform3D, want: Callable) -> MeshInstance3D:
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	for t in tm.size():
		if not want.call(t):
			continue
		# Seven bits a colour, from 100 up: the renderer shifts dark values.
		var col := Color8(100 + (t & 127), 100 + ((t >> 7) & 127), 100 + (t >> 14))
		for k in 3:
			vs.append(tv[t * 3 + k])
			cs.append(col)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_COLOR] = cs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.transform = xf
	vp.add_child(mi)
	return mi


func _picture(vp: SubViewport, cam: Camera3D, t: Transform3D, size: Vector2i, v, wider := true) -> PackedInt32Array:
	var real: Camera3D = v._view.vp.get_camera_3d()
	vp.size = size
	# A little wider than the card's, for framings between those tried.
	cam.fov = real.fov * (1.05 if wider else 1.0)
	cam.keep_aspect = real.keep_aspect
	cam.near = real.near
	cam.far = real.far
	cam.global_transform = real.get_parent().global_transform * t if real.get_parent() is Node3D else t
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return _ids(vp)


## Per pixel: the colour; _tri_of makes it the triangle's number.
func _ids(vp: SubViewport) -> PackedInt32Array:
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im.get_data().to_int32_array()


## -1 for none, and WATER.
func _tri_of(q: int) -> int:
	if q & 0xFF == 240:
		return WATER
	var t := (q & 0xFF) - 100
	return t + ((((q >> 8) & 0xFF) - 100) << 7) + ((((q >> 16) & 0xFF) - 100) << 14) if t >= 0 else -1


func _mark(ids: PackedInt32Array, into: PackedByteArray) -> void:
	var last := -1
	var n := into.size()
	for q in ids:
		if q == last:
			continue
		last = q
		var t := _tri_of(q)
		if t >= 0 and t < n:
			into[t] = 1


## In the mirrored picture (upside down), only where the water shows.
func _mark_mirror(glass: PackedInt32Array, ids: PackedInt32Array, size: Vector2i, into: PackedByteArray) -> void:
	var n := into.size()
	for y in size.y:
		var a := y * size.x
		var b := (size.y - 1 - y) * size.x
		var last := -1
		for x in size.x:
			var q := glass[b + x]
			if q == last or ids[a + x] & 0xFF != 240:
				continue
			last = q
			var t := _tri_of(q)
			if t >= 0 and t < n:
				into[t] = 1


## Marks what the sun meets on its way to a triangle (a, b, c as the sun sees
## them), `own` left out, with a little around for the shadow's soft edge.
func _shade(lit: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, own: int, step: float, into: PackedByteArray,
		heights: PackedFloat32Array, deeper: Dictionary) -> void:
	var e1 := b - a
	var e2 := c - a
	var n1 := maxi(1, ceili(Vector2(e1.x, e1.y).length() / step))
	var n2 := maxi(1, ceili(Vector2(e2.x, e2.y).length() / step))
	var n := maxi(n1, n2)
	var px := SUN_W / SUN_SPAN
	for i in n + 1:
		for j in n + 1 - i:
			var p := a + e1 * (float(i) / n) + e2 * (float(j) / n)
			var x := int((p.x + SUN_SPAN / 2.0) * px)
			var y := int((SUN_SPAN / 2.0 - p.y) * px)
			for d in [0, 4, -4, 4 * SUN_W, -4 * SUN_W, 3 * SUN_W + 3, 3 * SUN_W - 3, -3 * SUN_W + 3, -3 * SUN_W - 3]:
				var at := y * SUN_W + x + int(d)
				if x < 4 or x >= SUN_W - 4 or y < 4 or y >= SUN_W - 4:
					continue
				var t := _tri_of(lit[at])
				if t >= 0 and t != own and t < into.size():
					into[t] = 1
					if heights[t] - p.z > TALL:
						deeper[at] = minf(p.z, deeper.get(at, p.z))


func _mesh(list: Array, bare: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: int in list:
		for k in 3:
			if not bare:
				st.set_normal(tn[t * 3 + k])
				st.set_color(tc[t * 3 + k])
			st.add_vertex(tv[t * 3 + k])
	st.index()
	return st.commit()
