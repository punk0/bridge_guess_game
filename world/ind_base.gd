## What the Industrial places share: flat mill yards between brick quay walls
## instead of grassy banks, brickwork and sett paving drawn brick by brick,
## mill fronts full of windows, terraces, chimneys, and the road's furniture of
## the steam age (iron railings, gas lamps, a cast weight plate) in place of
## Green hills' guard rails, marker posts and signs.
## Brick, setts and windows are flat pieces laid into one mesh (quad, done),
## two triangles each, so a wall can have every brick and still be cheap.
extends "res://world/hills_mill.gd"

const BRICK := ["935344", "87493B", "9F5F4D", "7C4336", "A86B56"]
const BRICK_BASE := "8C4D3E"
const MORTAR := "6E5548"
const BLUE_BRICK := ["4A4650", "55505A", "413E48"]
const SANDSTONE := ["C2AE8A", "B5A07C", "CDBB98", "AA9674"]
const SETT := ["7C7870", "87837A", "716D67", "918C82", "7F7468"]
const FLAG := ["B4A88F", "A99D85", "BDB29A", "A0957E"]
const IRON := "23282B"
const IRON_GREEN := "234638"
const ROOF := "59616B"
const COAL := ["23232A", "2D2D34", "1B1B20"]
const GLASS := ["7F98A4", "728B98", "8CA4AE", "65808E"]
const LIT := "F4CB74"

## How far up the bank the ground is paved or bare; the green starts past it.
var yard_back := -7.0

var _st: SurfaceTool
var _quads := 0


# ---------------------------------------------------------------- flat pieces

## Starts a mesh of flat coloured pieces.
func start() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quads = 0


## Ends it. `long`: cut into squares when joined, as the ground is.
func done(long := false, layer := 1, into: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = layer
	if long:
		mi.set_meta("terrain", true)
	(into if into else m).add_child(mi)
	return mi


func tri3(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var vs := [a, c, b] if (b - a).cross(c - a).dot(n) > 0.0 else [a, b, c]
	for v in vs:
		_st.set_normal(n)
		_st.set_color(col)
		_st.add_vertex(v)


## A flat piece from its corner `o` along `u` and `v` (full edges), facing n.
func quad(o: Vector3, u: Vector3, v: Vector3, n: Vector3, col: Color) -> void:
	tri3(o, o + u, o + u + v, n, col)
	tri3(o, o + u + v, o + v, n, col)


func tint(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


## A wall's bricks, laid in courses on its base colour. o: the bottom corner,
## along: the way the courses run, out: the way it faces. fill: the share of
## the bricks drawn (1: all of them, on mortar; less: odd ones standing out of
## a plain wall). colour(x along, y up, shade) may change each brick's colour.
func bricks(o: Vector3, along: Vector3, out: Vector3, w: float, hh: float, fill := 1.0,
		size := Vector2(0.12, 0.045), shades: Array = BRICK, base := "", colour := Callable()) -> void:
	var up := Vector3.UP
	if base == "":
		base = MORTAR if fill >= 1.0 else BRICK_BASE
	var bcol := Color(base)
	if colour.is_valid():
		# The base in a few bands, so it follows the bricks' colours.
		var n := 6
		for k in n:
			quad(o + up * hh * k / n, along * w, up * hh / n, out, colour.call(w * 0.5, hh * (k + 0.5) / n, bcol))
	else:
		quad(o, along * w, up * hh, out, bcol)
	var gap := 0.007
	var rows := maxi(1, roundi(hh / size.y))
	var ch := hh / rows
	var lift_out := out * 0.004
	for r in rows:
		var x := -size.x * (0.5 if r % 2 == 1 else 0.0)
		while x < w - 0.01:
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + size.x - gap, w)
			x += size.x
			if x1 - x0 < 0.02 or (fill < 1.0 and rng.randf() > fill):
				continue
			var c := tint(Color(shades[rng.randi() % shades.size()]), rng.randf_range(0.94, 1.06))
			if colour.is_valid():
				c = colour.call((x0 + x1) / 2.0, (r + 0.5) * ch, c)
			quad(o + along * x0 + up * (r * ch + gap / 2.0) + lift_out, along * (x1 - x0), up * (ch - gap), out, c)


## The paved rectangles so far: the ground under them is left out (_hidden),
## so paving goes down before _terrain.
var _paved: Array = []


## Paving: setts (or flags) laid in rows across a level rectangle of ground.
func paving(r: Rect2, y: float, size := Vector2(0.085, 0.055), shades: Array = SETT, base := "5C5750", holes := 0.0) -> void:
	_paved.append(r)
	quad(Vector3(r.position.x, y, r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y), Vector3.UP, Color(base))
	var gap := 0.008
	var rows := maxi(1, roundi(r.size.y / size.y))
	var rz := r.size.y / rows
	for k in rows:
		var x := -rng.randf() * size.x
		while x < r.size.x - 0.005:
			var l := size.x * rng.randf_range(0.85, 1.15)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + l - gap, r.size.x)
			x += l
			if x1 - x0 < 0.015 or rng.randf() < holes:
				continue
			quad(Vector3(r.position.x + x0, y + 0.003, r.position.y + k * rz + gap / 2.0), Vector3(x1 - x0, 0, 0),
				Vector3(0, 0, rz - gap), Vector3.UP, tint(Color(shades[rng.randi() % shades.size()]), rng.randf_range(0.93, 1.07)))


## A mill window: a brick arch over it, an iron frame of small panes, a stone
## sill. c: its middle on the wall.
func mill_window(c: Vector3, along: Vector3, out: Vector3, size: Vector2, panes := Vector2i(3, 4), arch := true) -> void:
	var up := Vector3.UP
	var hw := size.x / 2.0
	var hh := size.y / 2.0
	if arch:
		# The arch: five bricks fanned over the head.
		for k in 5:
			var a0 := lerpf(-1.0, 1.0, k / 5.0) * (hw + 0.012)
			var a1 := lerpf(-1.0, 1.0, (k + 1) / 5.0) * (hw + 0.012) - 0.004
			var y0 := hh + 0.016 * (1.0 - pow(a0 / hw, 2.0))
			var y1 := hh + 0.016 * (1.0 - pow(a1 / hw, 2.0))
			var p := c + out * 0.006
			tri3(p + along * a0 + up * (y0 - 0.012), p + along * a1 + up * (y1 - 0.012), p + along * a1 * 1.06 + up * (y1 + 0.028), out, Color("C27A5A"))
			tri3(p + along * a0 + up * (y0 - 0.012), p + along * a1 * 1.06 + up * (y1 + 0.028), p + along * a0 * 1.06 + up * (y0 + 0.028), out, Color("C27A5A"))
	var o := c - along * hw - up * hh
	quad(o + out * 0.007, along * size.x, up * size.y, out, Color("2E3436"))
	var lit := rng.randf() < 0.1
	var gx := 0.008
	var pw := (size.x - gx * (panes.x + 1)) / panes.x
	var ph := (size.y - gx * (panes.y + 1)) / panes.y
	for i in panes.x:
		for j in panes.y:
			var col := Color(LIT) if lit else Color(GLASS[rng.randi() % GLASS.size()])
			if rng.randf() < 0.03:
				col = Color("39444A")
			quad(o + along * (gx + i * (pw + gx)) + up * (gx + j * (ph + gx)) + out * 0.01, along * pw, up * ph, out, col)
	quad(c - along * (hw + 0.015) - up * (hh + 0.022) + out * 0.014, along * (size.x + 0.03), up * 0.022, out, Color("CDBB98"))
	quad(c - along * (hw + 0.015) - up * hh + out * 0.002, along * (size.x + 0.03), out * 0.012, up, Color("D8C9A8"))


## The bricks of the fronts drawn next (facade, block): a place may have some
## in buff or pale brick.
var wall_shades: Array = BRICK
var wall_base := ""
const BUFF := ["BE9F70", "B29263", "C9AE82", "A58557", "B8986A"]
const BUFF_BASE := "B59666"


## A mill front: brickwork, a blue-brick plinth, stone bands between the
## floors, and rows of windows. skip: [column, floor] places left bare.
func facade(o: Vector3, along: Vector3, out: Vector3, w: float, cols: int, floors: int, fh: float,
		win := Vector2(0.15, 0.2), skip: Array = [], fill := 0.3, panes := Vector2i(3, 4), top := 0.1) -> void:
	var hh := floors * fh + top
	var sooty := func(_x: float, y: float, c: Color) -> Color:
		return tint(c, lerpf(1.04, 0.84, clampf(y / hh, 0.0, 1.0)))
	bricks(o, along, out, w, hh, fill, Vector2(0.11, 0.045), wall_shades, wall_base, sooty)
	bricks(o + out * 0.008, along, out, w, 0.09, 1.0, Vector2(0.11, 0.045), BLUE_BRICK, "34323A")
	for f in range(1, floors + 1):
		quad(o + Vector3.UP * (f * fh) + out * 0.01, along * w, Vector3.UP * 0.022, out, Color("BCA886"))
	var step := w / cols
	for f in floors:
		for i in cols:
			if [i, f] in skip:
				continue
			mill_window(o + along * (i + 0.5) * step + Vector3.UP * ((f + 0.5) * fh + 0.02), along, out, win, panes)


# ---------------------------------------------------------------- ground

## Straight walled banks: the edge is the gap's, everywhere.
func edge(_xs: float, _z: float) -> float:
	return half


func water_edge(xs: float, _z: float) -> float:
	return signf(xs) * half


## Level yards; hills behind the yard's back.
func _ground(xs: float, z: float) -> float:
	var n1 := noise.get_noise_2d(xs * 0.35, z * 0.35)
	var back := smoothstep(yard_back - 0.8, yard_back - 9.0, z)
	var out := smoothstep(6.4, 9.0, absf(xs)) * 0.12
	return top_at(xs) - 0.004 + back * (3.4 + 1.2 * n1) + out * (0.6 + n1)


func h(xs: float, z: float) -> float:
	var y := _ground(xs, z)
	var t := smoothstep(SHOULDER_FROM, SHOULDER_TO, absf(xs))
	return lerpf(y, minf(y, top_at(xs) - 0.004), t)


func _colour(xs: float, z: float) -> Color:
	var n1 := noise.get_noise_2d(xs * 1.3, z * 1.3)
	var n2 := noise.get_noise_2d(xs * 3.1 + 40.0, z * 3.1)
	# Trodden cinders and dirt in the yards, tired grass on the hills.
	var c := Color("8C8071").lerp(Color("746A5E"), clampf(0.5 + n1 * 1.5, 0.0, 1.0))
	c = c.lerp(Color("5C554D"), smoothstep(0.2, 0.45, n2) * 0.7)
	var grass := Color("848E62").lerp(Color("6F7C52"), clampf(0.5 + n1 * 1.6, 0.0, 1.0)).lerp(Color("98986C"), smoothstep(0.15, 0.4, n2))
	var green := maxf(smoothstep(yard_back - 0.4, yard_back - 1.2, z), smoothstep(6.0, 7.2, absf(xs)))
	green = maxf(green, smoothstep(0.22, 0.34, n1) * smoothstep(2.6, 3.4, absf(xs)) * smoothstep(0.7, 1.2, absf(z)))
	green = maxf(green, smoothstep(2.6, 3.4, z) * smoothstep(0.25, 0.1, n2))
	return c.lerp(grass, green)


## The yards either side, from the back of the quay walls' coping outward, and
## the ground behind where the race comes out from under the mill.
func _terrain() -> void:
	var shade := RandomNumberGenerator.new()
	shade.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := []
	var x := half + 0.05
	while x < 3.2:
		xs.append(x)
		x += 0.2
	while x <= FINE_TO:
		xs.append(x)
		x += 0.36
	for k in 6:
		xs.append(lerpf(FINE_TO, SHOULDER_TO, (k + 1) / 6.0))
	var zs := []
	var z := -21.0
	while z < near_z:
		zs.append(z)
		z += 0.42 if z < yard_back - 0.5 else 0.25
	for side in [-1.0, 1.0]:
		_patch(st, xs.map(func(v): return side * v), zs, shade)
	var mid := []
	for k in 8:
		mid.append(lerpf(-half - 0.05, half + 0.05, k / 7.0))
	_patch(st, mid, zs.filter(func(v): return v < yard_back - 0.3), shade)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	mi.set_meta("terrain", true)
	m.add_child(mi)
	# The ground left out under the paving still throws the quays' shadow on
	# the water: plain pieces that cast one and are not drawn.
	for r: Rect2 in _paved:
		start()
		quad(Vector3(r.position.x, top_at(r.get_center().x) - 0.004, r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y), Vector3.UP, Color.WHITE)
		done().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## A piece of ground with all its corners under one paved rectangle.
func _hidden(a: Vector3, b: Vector3, c: Vector3) -> bool:
	for r: Rect2 in _paved:
		if r.has_point(Vector2(a.x, a.z)) and r.has_point(Vector2(b.x, b.z)) and r.has_point(Vector2(c.x, c.z)):
			return true
	return false


func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: RandomNumberGenerator) -> void:
	if _hidden(a, b, c):
		shade.randf()    # the shades of the rest stay as they were
		return
	super(st, a, b, c, shade)


func _patch(st: SurfaceTool, xs: Array, zs: Array, shade: RandomNumberGenerator) -> void:
	var grid := []
	for j in zs.size():
		var row := []
		for i in xs.size():
			var xx: float = xs[i]
			var zz: float = zs[j]
			if i > 0 and i < xs.size() - 1 and j > 0 and j < zs.size() - 1 and absf(zz) > 0.45:
				xx += shade.randf_range(-1.0, 1.0) * absf(xs[i + 1] - xs[i - 1]) * jitter
				zz += shade.randf_range(-1.0, 1.0) * absf(zs[j + 1] - zs[j - 1]) * jitter
			row.append(Vector3(xx, h(xx, zz), zz))
		grid.append(row)
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			if (i + j) % 2 == 0:
				_face(st, a, b, c, shade)
				_face(st, a, c, d, shade)
			else:
				_face(st, a, b, d, shade)
				_face(st, b, c, d, shade)


## The quay walls' bricks.
var quay_shades: Array = BRICK


## The quay walls along the water: every brick, darker and green toward the
## water, under a coping of sandstone blocks. They stand exactly at the gap's
## edge, where the simulation's banks are. raise: a stretch standing higher
## than the road (beside locks).
func _quays(z0: float, z1: float, sides := [-1.0, 1.0], raise := 0.0) -> void:
	var foot := water_y - 0.05
	var wet := func(x: float, y: float, c: Color) -> Color:
		var up := y - (water_y - foot)
		var n := noise.get_noise_2d(x * 2.2, y * 5.0)
		c = c.lerp(Color("3B3430"), smoothstep(0.22 + 0.1 * n, 0.03, up) * 0.8)
		c = c.lerp(Color("55683A"), smoothstep(0.1, 0.4, noise.get_noise_2d(x * 1.4 + 60.0, y * 2.0)) * smoothstep(0.4, 0.1, up) * 0.7)
		# Soot and lime streaks from the top.
		return c.lerp(Color("4E4038"), smoothstep(0.15, 0.45, noise.get_noise_2d(x * 5.0 - 30.0, y * 0.6)) * 0.45)
	for side: float in sides:
		var top := top_at(side) + raise - 0.055
		start()
		bricks(Vector3(side * half, foot, z0), Vector3(0, 0, 1), Vector3(-side, 0, 0), z1 - z0, top - foot, 1.0,
			Vector2(0.13, 0.05), quay_shades, "", wet)
		done(true)
		var z := z0
		while z < z1:
			var l := minf(rng.randf_range(0.26, 0.36), z1 - z)
			var col: String = SANDSTONE[rng.randi() % SANDSTONE.size()]
			# Under the road's setts where the road crosses it.
			var drop := 0.012 if absf(z + l / 2.0) < 0.42 else 0.0
			box(Vector3(0.13, 0.06, l - 0.008), Vector3(side * (half + 0.064), top_at(side) + raise - 0.027 - drop, z + l / 2.0), col)
			z += l


## The wall the water ends at, where the ground behind goes across: bricks, a
## coping, a lane along its top. arches: [x, width] of tunnels through it.
func water_end(arches: Array = [], foot := NAN) -> void:
	if is_nan(foot):
		foot = water_y - 0.05
	var z := yard_back - 0.28
	var top := maxf(h(-half - 0.2, z), h(half + 0.2, z)) + 0.005
	start()
	bricks(Vector3(-half - 0.05, foot, z), Vector3.RIGHT, Vector3.BACK, 2.0 * half + 0.1, top - foot, 1.0, Vector2(0.15, 0.06), quay_shades)
	for a in arches:
		arch_hole(Vector3(a[0], foot, z + 0.004), a[1], top - foot - 0.1, Vector3.BACK)
	done()
	box(Vector3(2.0 * half + 0.1, 0.04, 0.8), Vector3(0, top - 0.025, z - 0.4), "8C8071", 0.0, false)
	box(Vector3(2.0 * half + 0.1, 0.07, 0.13), Vector3(0, top + 0.01, z + 0.02), "BCA886")


var stump_shades := SANDSTONE


## What is left of a pier of the old bridge: a stone block with a point up and
## down the stream, broken off low; across the bridge it keeps inside the
## simulation's outline, its top the anchor.
func stump(cx: float, top: float, hw: float) -> void:
	var w := hw * 0.94
	var foot := water_y - 0.06
	var pts := [Vector2(-w, 0.62), Vector2(0, 1.0), Vector2(w, 0.62), Vector2(w, -0.62), Vector2(0, -1.0), Vector2(-w, -0.62)]
	start()
	for k in 6:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % 6]
		var d := b - a
		var along := Vector3(d.x, 0, d.y).normalized()
		var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		if absf(along.z) > 0.99:
			out = Vector3(signf(a.x), 0, 0)
		else:
			out = Vector3(along.z, 0, -along.x)
			if out.dot(Vector3(a.x + b.x, 0, a.y + b.y)) < 0.0:
				out = -out
		var wet := func(_x: float, y: float, c: Color) -> Color:
			return c.lerp(Color("4E5A36"), 0.75 * smoothstep(0.17, 0.05, y))
		bricks(Vector3(cx + a.x, foot, a.y), along, out, d.length(), top - foot, 1.0, Vector2(0.2, 0.07), stump_shades, "7A6E5A", wet)
		tri3(Vector3(cx, top, 0), Vector3(cx + a.x, top, a.y), Vector3(cx + b.x, top, b.y), Vector3.UP, Color("A3967C"))
	done()
	# Its broken top: stones standing where the next course was, rubble core.
	for k in 34:
		var z := rng.randf_range(-0.85, 0.85)
		var lim := w * (1.0 if absf(z) < 0.6 else (1.0 - absf(z)) / 0.4) - 0.05
		var x := rng.randf_range(-lim, lim)
		var near := absf(z) < 0.42
		var s := Vector3(rng.randf_range(0.06, 0.15), 0.02 if near else rng.randf_range(0.04, 0.13), rng.randf_range(0.06, 0.16))
		box(s, Vector3(cx + x, top + s.y * 0.4 - (0.012 if near else 0.0), z), stump_shades[k % 4] if k % 4 else "8E8270", rng.randf() * TAU)
	for k in 3:
		m._box(Vector3(0.2, 0.12, 0.17), Transform3D(Basis(Vector3(rng.randf(), rng.randf(), 0.4).normalized(), rng.randf_range(-0.5, 0.5)), Vector3(cx + rng.randf_range(-0.07, 0.07), top + 0.05, [-0.66, 0.6, 0.76][k])), stump_shades[k])
	for k in 5:
		weeds(Vector3(cx + rng.randf_range(-0.1, 0.1), top, [-0.7, -0.56, 0.56, 0.68, 0.8][k]), 0.9)
	# Fallen blocks round the foot.
	for k in 8:
		var a := rng.randf() * TAU
		var p := Vector3(cx + cos(a) * (w + 0.09), water_y - 0.015, sin(a) * 1.02)
		if absf(p.z) < 0.45:
			p.z = signf(p.z + 0.01) * rng.randf_range(0.5, 0.95)
		m._box(Vector3(0.17, 0.11, 0.14), Transform3D(Basis(Vector3(rng.randf(), 0.6, rng.randf()).normalized(), rng.randf() * TAU), p), ["8E8270", "7A6E5A", "9C907A"][k % 3])
	gull(Vector3(cx + 0.02, top + 0.06, 0.72 if cx > 0.0 else -0.72), 0.5 if cx > 0.0 else 2.4)


## The far face of a wall across the water, a dark arch in it: its water end.
func arch_hole(c: Vector3, w: float, hh: float, out: Vector3, ring := "C2AE8A") -> void:
	var along := Vector3.UP.cross(out)
	var n := 12
	var r := w / 2.0
	var spring := hh - r * 0.6
	var pts := [c - along * r, c - along * r + Vector3.UP * spring]
	for k in range(1, n):
		var a := PI - PI * k / n
		pts.append(c + along * cos(a) * r + Vector3.UP * (spring + sin(a) * r * 0.6))
	pts.append(c + along * r + Vector3.UP * spring)
	pts.append(c + along * r)
	var centre_p := c + Vector3.UP * spring * 0.8
	for k in pts.size() - 1:
		tri3(centre_p + out * 0.012, pts[k] + out * 0.012, pts[k + 1] + out * 0.012, out, Color("1C1B1E"))
	tri3(centre_p + out * 0.012, pts[pts.size() - 1] + out * 0.012, pts[0] + out * 0.012, out, Color("1C1B1E"))
	for k in pts.size() - 1:
		var p0: Vector3 = pts[k]
		var p1: Vector3 = pts[k + 1]
		var o0 := (p0 - centre_p).normalized() * 0.075
		var o1 := (p1 - centre_p).normalized() * 0.075
		if k == 0 or k == pts.size() - 2:
			o0 = along * (-0.07 if k == 0 else 0.07)
			o1 = o0
		var col := tint(Color(ring), 1.0 if k % 2 == 0 else 0.88)
		tri3(p0 + out * 0.016, p1 + out * 0.016, p1 + o1 + out * 0.016, out, col)
		tri3(p0 + out * 0.016, p1 + o1 + out * 0.016, p0 + o0 + out * 0.016, out, col)


## A brick pier or block with every brick on its four sides. p: the middle of
## its foot.
func brick_box(p: Vector3, size: Vector3, brick := Vector2(0.08, 0.04), shades: Array = BRICK) -> void:
	box(size, p + Vector3(0, size.y / 2.0, 0), BRICK_BASE)
	start()
	var hx := size.x / 2.0
	var hz := size.z / 2.0
	bricks(p + Vector3(-hx, 0, hz + 0.001), Vector3.RIGHT, Vector3.BACK, size.x, size.y, 1.0, brick, shades)
	bricks(p + Vector3(hx + 0.001, 0, hz), Vector3.FORWARD, Vector3.RIGHT, size.z, size.y, 1.0, brick, shades)
	bricks(p + Vector3(-hx - 0.001, 0, -hz), Vector3.BACK, Vector3.LEFT, size.z, size.y, 1.0, brick, shades)
	done()


# ---------------------------------------------------------------- on the quay walls
# side: -1 the left wall, 1 the right. Heights hang from the side's road.

## A brick buttress up the wall, with a stone cap.
func buttress(side: float, z: float, hh := 0.56) -> void:
	var face := side * half
	brick_box(Vector3(face - side * 0.03, water_y - 0.03, z), Vector3(0.07, hh, 0.2), Vector2(0.1, 0.05), quay_shades)
	box(Vector3(0.08, 0.03, 0.22), Vector3(face - side * 0.032, water_y + hh - 0.02, z), "BCA886")


## An iron tie plate: a cross bolted through the wall.
func tie_plate(side: float, z: float, y := -0.25) -> void:
	var at := Vector3(side * half - side * 0.008, y + top_at(side) - TOP, z)
	for a in [PI / 4.0, -PI / 4.0]:
		m._box(Vector3(0.012, 0.17, 0.022), Transform3D(Basis(Vector3.RIGHT, a), at), IRON)
	sph(Vector3(0.02, 0.035, 0.035), at - Vector3(side * 0.006, 0, 0), IRON, 6)


func mooring_ring(side: float, z: float, y := -0.33) -> void:
	cyl(0.03, 0.008, Vector3(side * half - side * 0.01, y + top_at(side) - TOP, z), "3A3F44", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))


## An iron ladder from the quay down to the water.
func quay_ladder(side: float, z: float) -> void:
	var x := side * (half - 0.025)
	var y0 := water_y + 0.04
	var y1 := top_at(side) - 0.005
	for dz in [-0.05, 0.05]:
		box(Vector3(0.01, y1 - y0, 0.01), Vector3(x, (y0 + y1) / 2.0, z + dz), IRON)
	var y := y0 + 0.03
	while y < y1 - 0.02:
		box(Vector3(0.008, 0.007, 0.1), Vector3(x, y, z), IRON, 0.0, false)
		y += 0.07


## A stone-ringed drain in the wall, spilling down into the water.
func drain(side: float, z: float, y := -0.3) -> void:
	var x := side * half
	y += top_at(side) - TOP
	cyl(0.075, 0.03, Vector3(x - side * 0.01, y, z), "BCA886", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	cyl(0.05, 0.05, Vector3(x - side * 0.015, y, z), "1C1B1E", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	var fall := y - 0.035 - water_y
	# The water: three thin threads, the middle one to the bottom.
	for k in 3:
		var l: float = fall * [0.8, 1.0, 0.66][k]
		box(Vector3(0.006, l, 0.011), Vector3(x - side * (0.04 + 0.004 * k), y - 0.035 - l / 2.0, z + (k - 1) * 0.014), ["9FC4BF", "BAD6D2", "A9CBC6"][k], 0.0, false)
	box(Vector3(0.03, 0.01, 0.04), Vector3(x - side * 0.03, y - 0.038, z), "DDEBEA", 0.0, false)
	for k in 5:
		_bit(Vector3(0.07, 0.03, 0.06), Vector3(x - side * (0.05 + rng.randf() * 0.06), water_y + 0.01, z + rng.randf_range(-0.06, 0.06)), "F0F6F4")


## Iron bollards along the quay's edge with a chain between them.
func chained_bollards(side: float, z0: float, count: int, step := 0.62) -> void:
	var prev := Vector3.ZERO
	for k in count:
		var p := Vector3(side * (half + 0.09), top_at(side), z0 + k * step)
		cyl(0.028, 0.02, p + Vector3(0, 0.01, 0), IRON, 8)
		cyl(0.02, 0.11, p + Vector3(0, 0.055, 0), IRON, 8, 0.016)
		sph(Vector3(0.05, 0.03, 0.05), p + Vector3(0, 0.118, 0), IRON, 6)
		if prev != Vector3.ZERO:
			var sag := (prev + p) / 2.0 + Vector3(0, 0.045, 0)
			beam(prev + Vector3(0, 0.09, 0), sag, 0.005, "3A3F44", 4)
			beam(sag, p + Vector3(0, 0.09, 0), 0.005, "3A3F44", 4)
		prev = p


## A tuft of fern out of a crack in the wall: fronds fanned out, drooping.
func fern(side: float, z: float, y: float) -> void:
	var p := Vector3(side * (half - 0.005), y, z)
	for j in 6:
		var a := lerpf(-1.25, 1.25, j / 5.0)
		var mid := p + Vector3(-side * 0.035, 0.035 * cos(a) + 0.012, sin(a) * 0.05)
		var col: String = ["6E8C46", "5E7A3C", "7C9A50"][j % 3]
		beam(p, mid, 0.007, col, 3)
		beam(mid, mid + Vector3(-side * 0.02, -0.05, sin(a) * 0.035), 0.006, col, 3)


# ---------------------------------------------------------------- road

## A street of granite setts between kerbs, with flagged pavements.
func _road() -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side)
		var x0: float = half if side > 0.0 else -half - 7.7
		paving(Rect2(x0, -0.25, 7.7, 0.5), top + 0.001, Vector2(0.075, 0.05))
		for z in [-0.43, 0.29]:
			paving(Rect2(x0 + (0.13 if side > 0.0 else 0.0), z, 7.57, 0.14), top + 0.006, Vector2(0.17, 0.14), FLAG, "857B69")
		# Cart ruts polished into the setts.
		for z in [-0.14, 0.1]:
			quad(Vector3(x0, top + 0.0052, z), Vector3(7.7, 0, 0), Vector3(0, 0, 0.018), Vector3.UP, Color("99958C"))
	done(true)
	for side in [-1.0, 1.0]:
		for z in [-0.27, 0.27]:
			var x := half + 0.005
			while x < half + 7.6:
				var l := rng.randf_range(0.3, 0.4)
				box(Vector3(l - 0.003, 0.03, 0.035), Vector3(side * (x + l / 2.0), top_at(side) + 0.006, z), ["9C968B", "A8A297", "928C82"][rng.randi() % 3])
				x += l


## Brick piers with stone caps where the bridge starts, a gas lamp's height
## short of the cards' view.
func _bridge_ends() -> void:
	for side in [-1.0, 1.0]:
		for z in [-0.33, 0.33]:
			var p := Vector3(side * (half + 0.1), top_at(side), z)
			box(Vector3(0.1, 0.17, 0.1), p + Vector3(0, 0.085, 0), BRICK_BASE)
			start()
			for f in [[Vector3(-0.05, 0, 0.0505), Vector3.RIGHT, Vector3.BACK], [Vector3(-side * 0.0505, 0, -0.05), Vector3.BACK, Vector3(-side, 0, 0)]]:
				bricks(p + f[0], f[1], f[2], 0.1, 0.17, 1.0, Vector2(0.05, 0.028))
			done()
			box(Vector3(0.13, 0.025, 0.13), p + Vector3(0, 0.182, 0), "C9B48E")
			m._cyl(0.085, 0.03, Transform3D(Basis(Vector3.UP, PI / 4.0), p + Vector3(0, 0.209, 0)), "BCA886", 4, 0.02)


## A run of cast-iron railings from a to b: spiked bars between two rails,
## posts with ball tops.
func railings(a: Vector3, b: Vector3, hh := 0.17, bars := 0.055, col := IRON) -> void:
	var d := b - a
	var l := d.length()
	var yaw := atan2(-d.z, d.x)
	var dir := d / l
	for y in [0.03, hh - 0.03]:
		box(Vector3(l, 0.01, 0.012), a + d / 2.0 + Vector3(0, y, 0), col, yaw, y > 0.1)
	var n := maxi(1, roundi(l / bars))
	var posts := maxi(1, roundi(l / 0.55))
	for k in n + 1:
		var p := a + dir * l * k / n
		box(Vector3(0.007, hh, 0.007), p + Vector3(0, hh / 2.0, 0), col, yaw, false)
	for k in posts + 1:
		var p := a + dir * l * k / posts
		box(Vector3(0.022, hh + 0.02, 0.022), p + Vector3(0, hh / 2.0 + 0.01, 0), col, yaw)
		sph(Vector3.ONE * 0.032, p + Vector3(0, hh + 0.032, 0), col, 6)


## A gas lamp: a fluted iron post with a ladder bar, a glass lantern.
func gas_lamp(p: Vector3, hh := 0.7, col := IRON_GREEN) -> void:
	cyl(0.035, 0.05, p + Vector3(0, 0.025, 0), col, 8, 0.028)
	cyl(0.02, 0.1, p + Vector3(0, 0.1, 0), col, 8, 0.014)
	cyl(0.011, hh, p + Vector3(0, hh / 2.0, 0), col, 6)
	box(Vector3(0.11, 0.009, 0.009), p + Vector3(0, hh - 0.07, 0), col, 0.3)
	var l := p + Vector3(0, hh, 0)
	var q := Basis(Vector3.UP, PI / 4.0)
	m._cyl(0.022, 0.015, Transform3D(q, l + Vector3(0, 0.005, 0)), col, 4)
	m._cyl(0.03, 0.08, Transform3D(q, l + Vector3(0, 0.052, 0)), "F7E3A0", 4, 0.052)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		beam(l + Vector3(cos(a) * 0.031, 0.012, sin(a) * 0.031), l + Vector3(cos(a) * 0.054, 0.092, sin(a) * 0.054), 0.004, col, 4)
	m._cyl(0.066, 0.04, Transform3D(q, l + Vector3(0, 0.112, 0)), col, 4, 0.012)
	sph(Vector3.ONE * 0.02, l + Vector3(0, 0.138, 0), col, 6)


func _roadside() -> void:
	var o := half
	for side in [-1.0, 1.0]:
		var top := top_at(side)
		# Railings lead on to the bridge, then bollards along the kerb.
		for z in [-0.385, 0.385]:
			railings(Vector3(side * (o + 0.17), top, z), Vector3(side * (o + 1.27), top, z), 0.16)
			var bx := o + 1.6
			while bx < 8.6:
				var p := Vector3(side * bx, top, z)
				cyl(0.026, 0.02, p + Vector3(0, 0.01, 0), IRON, 8)
				cyl(0.018, 0.12, p + Vector3(0, 0.06, 0), IRON, 8, 0.014)
				sph(Vector3(0.036, 0.03, 0.036), p + Vector3(0, 0.125, 0), IRON, 6)
				bx += 0.72
		for lx in [o + 1.42, o + 3.4, o + 5.4]:
			gas_lamp(Vector3(side * lx, top, -0.47))
	# A cast-iron weight plate at the bridge, behind the pavement.
	var sp := Vector3(-o - 0.66, TOP, -0.47)
	cyl(0.014, 0.4, sp + Vector3(0, 0.2, -0.018), IRON, 8)
	box(Vector3(0.3, 0.17, 0.014), sp + Vector3(0, 0.42, 0), IRON)
	box(Vector3(0.276, 0.146, 0.016), sp + Vector3(0, 0.42, 0), "E9E2CC", 0.0, false)
	label("BRIDGE", sp + Vector3(0, 0.455, 0.0095), Vector3.BACK, 34)
	label("5 TONS", sp + Vector3(0, 0.4, 0.0095), Vector3.BACK, 46)


# ---------------------------------------------------------------- buildings

## A tall round or eight-sided brick chimney: bands, a corbelled head, smoke.
func stack(p: Vector3, hh: float, r: float, smoke := true, sides := 8) -> void:
	box(Vector3(r * 2.9, 0.4, r * 2.9), p + Vector3(0, 0.2, 0), "7E4437")
	box(Vector3(r * 3.1, 0.04, r * 3.1), p + Vector3(0, 0.41, 0), "BCA886")
	var n := 6
	for k in n:
		var y0 := 0.4 + (hh - 0.4) * k / n
		var r0 := lerpf(r, r * 0.66, float(k) / n)
		var r1 := lerpf(r, r * 0.66, (k + 1.0) / n)
		cyl(r0, (hh - 0.4) / n, p + Vector3(0, y0 + (hh - 0.4) / n / 2.0, 0), tint(Color("935344"), 1.0 - 0.06 * k).to_html(false), sides, r1)
		if k > 0:
			cyl(r0 + 0.006, 0.018, p + Vector3(0, y0, 0), "3A3A3E", sides)
	cyl(r * 0.7, 0.07, p + Vector3(0, hh + 0.01, 0), "7E4437", sides, r * 0.94)
	cyl(r * 0.98, 0.05, p + Vector3(0, hh + 0.07, 0), "4A4650", sides)
	cyl(r * 0.62, 0.02, p + Vector3(0, hh + 0.1, 0), "1C1B1E", sides)
	if smoke:
		_smoke_plume(p + Vector3(0, hh + 0.1, 0), r)


## Every chimney's plume, gathered for build_smoke.
var _plumes: Array = []


## close: how tightly the puffs follow each other (a small funnel: under 1).
func _smoke_plume(p: Vector3, r: float, close := 1.0) -> void:
	for k in 9:
		rng.randf()    # as when the puffs were shapes: the scenery after stays put
	_plume({at = p + Vector3(0, 0.02, 0), a = Vector3(0.05, 0.12, 0.0) * close, b = Vector3(0.0275, 0.0, -0.02) * close,
		n = 9, size = r * 1.1, grow = 0.45, every = 0.9 * sqrt(close), smoke = true, idle = 0.8})


## A wisp of white steam, drifting right; it throws no shadow.
func steam(p: Vector3, r: float, n := 6, rise := 0.085) -> void:
	for k in n:
		rng.randf()
	_plume({at = p, a = Vector3(0.07, rise, 0), b = Vector3(0.01, 0.006, 0), n = n + 1, size = r, grow = 0.5, every = 0.5, smoke = false, idle = 1.0})


func _plume(d: Dictionary) -> void:
	d.moves = false
	d.child = m.get_child_count()
	_plumes.append(d)


## All the smoke as one mesh, which world/smoke.gdshader moves by the test's
## clock: meta "smoke", the velocity and time of the place's moving chimney
## (LevelView "glide"; one a place). Called by LevelView once the place is built.
func build_smoke() -> void:
	if _plumes.is_empty():
		return
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	var arr := ball.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 4:
		st.set_custom_format(c, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var glide := Vector4(0, 0, 0, 1)
	var box_all := AABB(_plumes[0].at, Vector3.ZERO)
	var first := 0
	for q in _plumes.size():
		var d: Dictionary = _plumes[q]
		if d.moves:
			glide = d.glide
		for k: int in d.n:
			for i in v.size():
				st.set_normal(nn[i])
				st.set_uv(Vector2(1.0 if d.smoke else 0.0, 1.0 if d.moves else 0.0))
				st.set_custom(0, Color(d.at.x, d.at.y, d.at.z, k))
				st.set_custom(1, Color(d.a.x, d.a.y, d.a.z, d.n))
				st.set_custom(2, Color(d.b.x, d.b.y, d.b.z, d.size))
				st.set_custom(3, Color(d.grow, d.every, fposmod(0.5 + q * 0.37, 1.0), d.idle if d.moves or not d.smoke else 1.0))
				st.add_vertex(v[i])
			for i in ix:
				st.add_index(first + i)
			first += v.size()
		var far: float = d.n
		var reach: float = d.size * (1.0 + d.grow * far)
		for end: Vector3 in [d.at, d.at + d.a * far + d.b * far * far]:
			for along in [0.0, 1.0] if d.moves else [0.0]:
				box_all = box_all.merge(AABB(end + Vector3(glide.x, glide.y, glide.z) * glide.w * along, Vector3.ZERO).grow(reach))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = box_all
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/smoke.gdshader")
	mat.set_shader_parameter("glide", glide)
	mi.material_override = mat
	mi.set_meta("smoke", glide)
	m.add_child(mi)


## A row of workers' houses: one long roof, a door and windows each, steps,
## chimneys on the party walls. at: the left end of its front, on the ground.
func terrace(at: Vector3, yaw: float, n: int, front_detail := true, house_w := 0.46, wall := BRICK_BASE, far := false) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var along := bs * Vector3.RIGHT
	var out := bs * Vector3.BACK
	var w := house_w * n
	var d := 0.5
	var wh := 0.5
	var mid := at + along * w / 2.0 - out * d / 2.0
	var ymin := minf(at.y, (at + along * w).y)
	var floor_y := ymin
	var fr := gable(Vector2(mid.x, mid.z), w, d, wh, 0.22, yaw, wall, ROOF, "", floor_y)
	start()
	var o := Vector3(at.x, floor_y, at.z) + out * 0.004
	var sooty := func(_x: float, y: float, c: Color) -> Color:
		return tint(c, lerpf(1.02, 0.86, y / wh))
	bricks(o, along, out, w, wh, 0.28 if front_detail else 0.12, Vector2(0.1, 0.042), BRICK, wall, sooty)
	bricks(Vector3(at.x, floor_y, at.z) - out * d + along * w + along * 0.004, out, along, d, wh, 0.2, Vector2(0.1, 0.042), BRICK, wall, sooty)
	bricks(Vector3(at.x, floor_y, at.z) - along * 0.004, -out, -along, d, wh, 0.2, Vector2(0.1, 0.042), BRICK, wall, sooty)
	var doors := ["234638", "5E2420", "26374E", "4A3426", "234638", "6B5A2E"]
	for k in n:
		var flip := k % 2 == 1
		var dx := (k + (0.76 if flip else 0.24)) * house_w
		var wx := (k + (0.32 if flip else 0.68)) * house_w
		var dp := o + along * dx
		# The door: a stone surround, two panels, a light over it.
		quad(dp - along * 0.062 + out * 0.004, along * 0.124, Vector3.UP * 0.262, out, Color("C9B996"))
		quad(dp - along * 0.045 + out * 0.008, along * 0.09, Vector3.UP * 0.2, out, Color(doors[(k * 5 + int(at.x * 3.0)) % doors.size()]))
		quad(dp - along * 0.045 + Vector3.UP * 0.208 + out * 0.008, along * 0.09, Vector3.UP * 0.034, out, Color(LIT if k % 3 == 0 else GLASS[1]))
		for py in ([] if far else [0.03, 0.115]):
			quad(dp - along * 0.03 + Vector3.UP * py + out * 0.01, along * 0.06, Vector3.UP * 0.07, out, Color(0, 0, 0).lerp(Color(doors[(k * 5 + int(at.x * 3.0)) % doors.size()]), 0.78))
		for q in [[wx, 0.145], [wx, 0.38], [dx, 0.38]]:
			_sash(o + along * q[0] + Vector3.UP * q[1], along, out, Vector2(0.11, 0.13), far)
	done()
	if front_detail:
		for k in n:
			var dx := (k + (0.76 if k % 2 == 1 else 0.24)) * house_w
			var dp := at + along * dx + out * 0.05
			box(Vector3(0.13, 0.025, 0.08), Vector3(dp.x, floor_y + 0.012, dp.z), "D8CBA8", yaw)
	for k in n + 1:
		if k % 2 == 1 or k == n or k == 0:
			var c := fr * Vector3(clampf(-w / 2.0 + k * house_w, -w / 2.0 + 0.06, w / 2.0 - 0.06), wh + 0.22, 0)
			box(Vector3(0.1, 0.2, 0.13), c + Vector3(0, 0.07, 0), "7E4437", yaw)
			box(Vector3(0.12, 0.02, 0.15), c + Vector3(0, 0.175, 0), "4A4650", yaw)
			for j in (0 if far else 3):
				cyl(0.014, 0.055, c + out * (j - 1) * 0.042 + Vector3(0, 0.21, 0), "B5734E", 6, 0.011)


## A house's sash window, with a stone lintel and sill and white curtains.
func _sash(c: Vector3, along: Vector3, out: Vector3, size := Vector2(0.11, 0.13), far := false) -> void:
	var up := Vector3.UP
	var o := c - along * size.x / 2.0 - up * size.y / 2.0
	quad(o - along * 0.014 + up * size.y + out * 0.005, along * (size.x + 0.028), up * 0.024, out, Color("C9B996"))
	quad(o - along * 0.014 - up * 0.02 + out * 0.012, along * (size.x + 0.028), up * 0.02, out, Color("D8CBA8"))
	quad(o + out * 0.006, along * size.x, up * size.y, out, Color("EDE6D2"))
	for j in 2:
		quad(o + along * 0.01 + up * (0.008 + j * (size.y / 2.0)) + out * 0.009, along * (size.x - 0.02), up * (size.y / 2.0 - 0.014), out, Color(GLASS[j]))
	if far:
		return    # the curtains are too small to see from the bridge
	for s in [0.01, size.x - 0.034]:
		quad(o + along * s + up * 0.008 + out * 0.011, along * 0.024, up * (size.y - 0.016), out, Color("F0EADB"))


# ---------------------------------------------------------------- goods, people

## A pressed cotton bale: sacking bound with iron bands.
func bale(p: Vector3, yaw := 0.0, key := "E2D6B8") -> void:
	box(Vector3(0.2, 0.13, 0.13), p + Vector3(0, 0.065, 0), key, yaw)
	for dx in [-0.06, 0.0, 0.06]:
		var r := Basis(Vector3.UP, yaw)
		box(Vector3(0.008, 0.134, 0.134), p + r * Vector3(dx, 0.065, 0), "6E5A44", yaw, false)


func barrel(p: Vector3, s := 1.0, lying := false, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, PI / 2.0) if lying else Basis())
	var c := p + Vector3(0, (0.055 if lying else 0.07) * s, 0)
	m._cyl(0.042 * s, 0.07 * s, Transform3D(b, c + b * Vector3(0, -0.035 * s, 0)), "8B6238", 8, 0.055 * s)
	m._cyl(0.055 * s, 0.07 * s, Transform3D(b, c + b * Vector3(0, 0.035 * s, 0)), "8B6238", 8, 0.042 * s)
	for y in [-0.05, 0.0, 0.05]:
		m._cyl((0.057 if y == 0.0 else 0.049) * s, 0.01 * s, Transform3D(b, c + b * Vector3(0, y * s, 0)), IRON, 8)


func crate(p: Vector3, s := 0.15, yaw := 0.0) -> void:
	var r := Basis(Vector3.UP, yaw)
	box(Vector3(s, s * 0.8, s), p + Vector3(0, s * 0.4, 0), "A37C4E", yaw)
	for y in [0.05, 0.75]:
		box(Vector3(s + 0.01, s * 0.12, s + 0.01), p + Vector3(0, s * y, 0) + Vector3(0, s * 0.0, 0), "86623A", yaw, false)
	for c in [-1.0, 1.0]:
		box(Vector3(s * 0.12, s * 0.8, s + 0.012), p + r * Vector3(c * s * 0.45, s * 0.4, 0), "86623A", yaw, false)


## A heap of coal: one dark mound and lumps over it.
func coal_heap(p: Vector3, s: float) -> void:
	m._cyl(s * 0.5, s * 0.36, Transform3D(Basis(), p + Vector3(0, s * 0.17, 0)), COAL[0], 9, s * 0.1)
	for k in int(34 * s + 14):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * s * 0.56
		var y := maxf(0.0, (0.5 * s - r) * 0.72)
		var l := rng.randf_range(0.04, 0.085)
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 5
		mesh.rings = 2
		m._add(mesh, Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), a).scaled(Vector3(l, l * 0.7, l * 0.9)),
			p + Vector3(cos(a) * r, y + 0.01, sin(a) * r)), COAL[rng.randi() % 3], false)


## A mill hand: boots, trousers or a long skirt, a jacket or shawl, a flat cap.
func worker(p: Vector3, yaw: float, coat := "4A4038", woman := false, carrying := false) -> void:
	var r := Basis(Vector3.UP, yaw)
	if woman:
		cyl(0.048, 0.13, p + Vector3(0, 0.065, 0), "3B4250", 8, 0.026)
		box(Vector3(0.05, 0.1, 0.012), p + r * Vector3(0, 0.075, 0.037), "E6DEC8", yaw, false)
	else:
		for s in [-0.016, 0.016]:
			beam(p + r * Vector3(s * 1.3, 0.0, 0.006 * signf(s)), p + r * Vector3(s * 0.8, 0.11, 0), 0.013, "3A342E", 5)
	sph(Vector3(0.076, 0.11, 0.055), p + Vector3(0, 0.155, 0), coat, 8, r)
	sph(Vector3.ONE * 0.044, p + Vector3(0, 0.232, 0), "E0B08C", 8)
	if woman:
		sph(Vector3(0.056, 0.05, 0.056), p + r * Vector3(0, 0.238, -0.008), "8C4A3C", 8)
	else:
		cyl(0.029, 0.014, p + Vector3(0, 0.254, 0), "5A5148", 8)
		box(Vector3(0.036, 0.006, 0.024), p + r * Vector3(0, 0.25, 0.026), "4A4239", yaw, false)
	for s in [-1.0, 1.0]:
		var sh := p + r * Vector3(s * 0.036, 0.19, 0)
		var hand := p + (r * Vector3(s * 0.026, 0.15, 0.06) if carrying else r * Vector3(s * 0.05, 0.1, 0.008))
		beam(sh, hand, 0.011, coat, 5)
	if carrying:
		sph(Vector3(0.085, 0.06, 0.06), p + r * Vector3(0, 0.165, 0.07), "D9CBA4", 8, r)


## A tired weed or two where the paving ends.
func weeds(p: Vector3, s := 1.0) -> void:
	for k in 4:
		var a := rng.randf() * TAU
		var tip := Vector3(cos(a) * 0.04, rng.randf_range(0.05, 0.1), sin(a) * 0.04) * s
		beam(p, p + tip, 0.006, ["7C8E48", "8E9A52", "6B7D3E"][k % 3], 3)
	if rng.randf() < 0.5:
		_bit(Vector3.ONE * 0.028 * s, p + Vector3(0.01, 0.085 * s, 0), "E2C84E")

func pigeon(p: Vector3) -> void:
	var yaw := Basis(Vector3.UP, rng.randf() * TAU)
	_bit(Vector3(0.05, 0.026, 0.028), p + Vector3(0, 0.024, 0), "7E8894", yaw)
	_bit(Vector3.ONE * 0.018, p + Vector3(0, 0.012, 0) + yaw * Vector3(0.024, 0.03, 0), "4E6A64")


func dog(p: Vector3, yaw := 0.0, coat := "8A5E3A") -> void:
	var r := Basis(Vector3.UP, yaw)
	sph(Vector3(0.1, 0.045, 0.04), p + Vector3(0, 0.06, 0), coat, 8, r)
	sph(Vector3(0.045, 0.035, 0.032), p + r * Vector3(0.06, 0.085, 0), coat, 8, r)
	for lx in [-0.035, 0.035]:
		for lz in [-0.012, 0.012]:
			cyl(0.006, 0.05, p + r * Vector3(lx, 0.025, lz), "6E4A2E", 5)


## Gathers everything added to the model since `before` (its child count then)
## into one node at `at`, so it can move as one: meta "spin", "glide" or "flow"
## (LevelView).
func group(before: int, at: Vector3, meta: String, value: Vector4) -> Node3D:
	var parts: Array = m.get_children().slice(before)
	var node := Node3D.new()
	node.position = at
	node.set_meta(meta, value)
	if meta == "glide":
		node.set_meta("glide_from", at)
		for d: Dictionary in _plumes:
			if d.child >= before:
				# An engine: its smoke moves with it, and it starts and stops
				# gently.
				d.moves = true
				d.glide = value
				node.set_meta("gentle", true)
	m.add_child(node)
	for q: Node in parts:
		var mi := q as Node3D
		var xf := mi.transform
		m.remove_child(mi)
		node.add_child(mi)
		mi.transform = Transform3D(Basis(), -at) * xf
	return node


## A hand crane: post, jib (from its foot to its tip), stay, gear, and a bale
## or a crate in its slings.
func hand_crane(c: Vector3, jib: Vector3, load_kind := "bale") -> void:
	cyl(0.12, 0.05, c + Vector3(0, 0.025, 0), "9C968B", 10)
	cyl(0.05, 0.1, c + Vector3(0, 0.09, 0), IRON_GREEN, 10, 0.035)
	cyl(0.032, 0.7, c + Vector3(0, 0.4, 0), IRON_GREEN, 8, 0.024)
	var tip := c + jib
	beam(c + Vector3(0, 0.22, 0), tip, 0.02, IRON_GREEN, 6)
	beam(c + Vector3(0, 0.74, 0), tip, 0.008, IRON, 4)
	cyl(0.032, 0.016, tip, IRON, 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.08, 0.016, c + Vector3(-0.07, 0.3, 0.05), IRON, 12, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.035, 0.07, c + Vector3(0.0, 0.3, 0.05), IRON, 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	beam(c + Vector3(-0.07, 0.3, 0.07), c + Vector3(-0.15, 0.36, 0.07), 0.007, "B08A4A", 4)
	beam(tip, tip - Vector3(0, 0.42, 0), 0.005, IRON, 4)
	var bp := tip - Vector3(0, 0.63, 0)
	if load_kind == "crate":
		crate(bp, 0.16, 0.4)
	else:
		bale(bp, 0.4)
	for s in [-1.0, 1.0]:
		beam(bp + Vector3(s * 0.08, 0.13, 0), tip - Vector3(0, 0.42, 0), 0.004, "8B7A5A", 4)


## A coal tub, full or empty.
func tub(p: Vector3, full: bool) -> void:
	box(Vector3(0.17, 0.02, 0.25), p + Vector3(0, 0.05, 0), IRON)
	box(Vector3(0.18, 0.11, 0.24), p + Vector3(0, 0.115, 0), "6E3A2C")
	for dz in [-0.08, 0.0, 0.08]:
		box(Vector3(0.188, 0.11, 0.014), p + Vector3(0, 0.115, dz), IRON, 0.0, false)
	box(Vector3(0.196, 0.014, 0.256), p + Vector3(0, 0.172, 0), IRON)
	for sx in [-0.07, 0.07]:
		for dz in [-0.07, 0.07]:
			cyl(0.034, 0.014, p + Vector3(sx, 0.03, dz), "3A3F44", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	if full:
		for k in 11:
			_bit(Vector3(0.07, 0.05, 0.06), p + Vector3(rng.randf_range(-0.06, 0.06), 0.185 + rng.randf() * 0.02, rng.randf_range(-0.09, 0.09)), COAL[k % 3])
	else:
		box(Vector3(0.15, 0.006, 0.21), p + Vector3(0, 0.178, 0), "1C1B1E", 0.0, false)


## A wicker skip of bobbins.
func skip(p: Vector3, full: bool) -> void:
	cyl(0.06, 0.1, p + Vector3(0, 0.05, 0), "B08A58", 8, 0.075)
	for y in [0.03, 0.065, 0.1]:
		cyl(0.067 + y * 0.12, 0.01, p + Vector3(0, y, 0), "8B6A40", 8)
	if full:
		for k in 7:
			var a := TAU * k / 6.0
			var r := 0.0 if k == 6 else 0.04
			cyl(0.015, 0.035, p + Vector3(cos(a) * r, 0.112, sin(a) * r), ["F2EDE0", "C8584A", "E8E0CC", "5A7A9A"][k % 4], 6)


## A sooty plane tree.
func plane(p: Vector3, s: float) -> void:
	cyl(0.04 * s, 0.42 * s, p + Vector3(0, 0.21 * s, 0), "5E5248", 8, 0.026 * s)
	var n := 6 if p.z < -8.0 else 8    # far off, fewer sides
	var a: String = ["6C8446", "77904C", "5F7740"][rng.randi() % 3]
	sph(Vector3(0.44, 0.4, 0.44) * s, p + Vector3(0, 0.56 * s, 0), a, n)
	sph(Vector3(0.32, 0.28, 0.32) * s, p + Vector3(0.15 * s, 0.46 * s, 0.07 * s), "7F9650", n)
	sph(Vector3(0.3, 0.28, 0.3) * s, p + Vector3(-0.14 * s, 0.5 * s, -0.06 * s), "66803F", n)
	sph(Vector3(0.26, 0.22, 0.26) * s, p + Vector3(0.02 * s, 0.75 * s, 0.02 * s), "869C56", n)


## Planes at [x, z, size], then `count` planes, bushes and boulders scattered
## over the hill and, past front_from either side, before the bridge.
func trees(at: Array, count := 60, front_from := 3.5) -> void:
	for t in at:
		plane(g(t[0], t[1]), t[2])
	var placed := 0
	var tries := 0
	while placed < count and tries < 1500:
		tries += 1
		var xs := rng.randf_range(-9.0, 9.0)
		var z := rng.randf_range(-16.0, -8.4) if rng.randf() < 0.6 else rng.randf_range(0.9, 5.4)
		if z > 0.0 and absf(xs) < front_from or z < -8.0 and absf(noise.get_noise_2d(xs * 2.0, z * 2.0)) < 0.06:
			continue
		if absf(xs) < half + 0.4 and z > yard_back - 1.2:
			continue    # the water, or the lane at its end
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var k := rng.randf()
		if k < 0.3:
			plane(p, rng.randf_range(0.6, 0.9))
		elif k < 0.75:
			bush(p, rng.randf_range(0.7, 1.1))
		else:
			boulder(p, rng.randf_range(0.12, 0.25), "8F8A80")
		placed += 1


## Rows of houses up the hill in the smoke, and chimneys. rows: [x, z, yaw,
## houses]; stacks: [x, z, height, radius].
func hill_town(rows: Array, stacks: Array) -> void:
	for t in rows:
		var p := g(t[0], t[1])
		var e := g(t[0] + t[3] * 0.46, t[1])
		p.y = minf(p.y, e.y) - 0.02
		terrace(p, t[2], t[3], false, 0.46, ["8C4D3E", "7F463A", "93574A"][absi(int(t[0] * 7.0)) % 3], true)
	for c in stacks:
		stack(g(c[0], c[1]) - Vector3(0, 0.1, 0), c[2], c[3], true, 7)


## A gasholder: the iron bell in its ring of columns.
func gasholder(c: Vector3) -> void:
	cyl(0.66, 0.1, c + Vector3(0, 0.05, 0), "7E4437", 10)
	cyl(0.6, 0.55, c + Vector3(0, 0.36, 0), "7C8C86", 10)
	cyl(0.6, 0.07, c + Vector3(0, 0.67, 0), "6E7E78", 10, 0.1)
	for y in [0.2, 0.42]:
		cyl(0.607, 0.018, c + Vector3(0, y, 0), "5A6A64", 10)
	var n := 10
	for k in n:
		var a := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p := c + Vector3(cos(a) * 0.74, 0, sin(a) * 0.74)
		var q := c + Vector3(cos(a1) * 0.74, 0, sin(a1) * 0.74)
		cyl(0.026, 1.0, p + Vector3(0, 0.5, 0), IRON_GREEN, 6, 0.02)
		sph(Vector3.ONE * 0.05, p + Vector3(0, 1.03, 0), IRON_GREEN, 6)
		for y in [0.55, 0.98]:
			beam(p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.012, IRON_GREEN, 4)
		beam(p + Vector3(0, 0.57, 0), q + Vector3(0, 0.96, 0), 0.005, IRON, 3)


# ---------------------------------------------------------------- boats, ships

## A triangle facing away from `inside`, for closed shapes.
func facet(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		n = -n
	tri3(a, b, c, n, col)


## A hull along its frame's z, bow at +z, its keel line on the frame's origin:
## l long, w wide, hh from the waterline to the rail. full: how far the sides
## run straight (0 to 1); stern: the stern's width as a share of w; sheer: the
## rise of the rail at the bow. bands: [share of the height from the top,
## colour] painted along the sides. Open on top: add a deck.
func hull(xf: Transform3D, l: float, w: float, hh: float, key: String, bands: Array = [], full := 0.6, stern := 0.7, sheer := 0.06) -> void:
	start()
	var ts := _frames_of(full)
	var n := ts.size() - 1
	# rows: heights as shares of hh, from the rail down; cols: between them.
	var rows := [1.0]
	var cols := []
	for q in bands:
		rows.append(1.0 - float(q[0]))
		cols.append(q[1])
	rows.append_array([0.0, -0.35])
	cols.append_array([key, key])
	var ring := func(k: int, y_share: float) -> Array:
		var t: float = ts[k]
		var bow := clampf((t - (1.0 - (1.0 - full) * 0.62)) / ((1.0 - full) * 0.62), 0.0, 1.0)
		var aft := clampf(1.0 - t / ((1.0 - full) * 0.38 + 0.001), 0.0, 1.0)
		var hw := w / 2.0 * sqrt(maxf(0.0, 1.0 - bow * bow)) * lerpf(1.0, stern, aft * aft)
		var rail := hh + sheer * (bow * bow + 0.4 * aft * aft)
		var tuck := lerpf(0.86, 1.0, clampf(y_share, 0.0, 1.0))
		var z := (t - 0.5) * l + bow * 0.06 * l * y_share
		return [Vector3(-hw * tuck, rail * y_share, z), Vector3(hw * tuck, rail * y_share, z)]
	var mid := xf * Vector3(0, hh * 0.4, 0)
	for r in rows.size() - 1:
		var col := Color(cols[mini(r, cols.size() - 1)])
		for k in n:
			var a: Array = ring.call(k, rows[r])
			var b: Array = ring.call(k + 1, rows[r])
			var c: Array = ring.call(k, rows[r + 1])
			var d: Array = ring.call(k + 1, rows[r + 1])
			var shade := tint(col, 1.0 - 0.04 * (k % 2))
			for s in 2:
				facet(xf * a[s], xf * b[s], xf * d[s], mid, shade)
				facet(xf * a[s], xf * d[s], xf * c[s], mid, shade)
		# The stern.
		var e: Array = ring.call(0, rows[r])
		var f: Array = ring.call(0, rows[r + 1])
		facet(xf * e[0], xf * e[1], xf * f[1], mid, tint(col, 0.94))
		facet(xf * e[0], xf * f[1], xf * f[0], mid, tint(col, 0.94))
	done().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Where along a hull its frames stand (0 stern to 1 bow): closer at the bow,
## so that it comes to a round point.
func _frames_of(full: float) -> Array:
	var bow := 1.0 - (1.0 - full) * 0.62
	var out := []
	for k in 9:
		out.append(bow * k / 9.0)
	for k in 7:
		out.append(lerpf(bow, 1.0, sin(PI / 2.0 * k / 6.0)))
	return out


## A deck inside a hull of the same size, at height y; share: how far up the
## hull that is (0 to 1), as its sides and bow lean out.
func deck_in(xf: Transform3D, l: float, w: float, y: float, key := "A88A5E", full := 0.6, stern := 0.7, share := 0.7) -> void:
	start()
	var ts := _frames_of(full)
	var n := ts.size() - 1
	var prev := []
	for k in n + 1:
		var t: float = ts[k]
		var bow := clampf((t - (1.0 - (1.0 - full) * 0.62)) / ((1.0 - full) * 0.62), 0.0, 1.0)
		var aft := clampf(1.0 - t / ((1.0 - full) * 0.38 + 0.001), 0.0, 1.0)
		var hw := w / 2.0 * sqrt(maxf(0.0, 1.0 - bow * bow)) * lerpf(1.0, stern, aft * aft) * 0.97 * lerpf(0.86, 1.0, share)
		var z := (t - 0.5) * l + bow * 0.06 * l * share - bow * 0.012
		var here := [xf * Vector3(-hw, y, z), xf * Vector3(hw, y, z)]
		if k > 0:
			var col := tint(Color(key), 1.0 - 0.05 * (k % 2))
			tri3(prev[0], prev[1], here[1], Vector3.UP, col)
			tri3(prev[0], here[1], here[0], Vector3.UP, col)
		prev = here
	done()


## A working narrowboat: black hull, painted bands, the family's cabin at the
## stern with its roses and castles, brass-ringed chimney, water can, and the
## long hold: "coal", "crates", "bales", "sheet" (covered) or "" (empty).
## p: the waterline's middle; colours [cabin, panel, trim].
func narrowboat(p: Vector3, yaw: float, colours: Array, cargo := "sheet", boat_name := "") -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	var l := 2.5
	var w := 0.32
	hull(xf, l, w, 0.1, "222226", [[0.3, colours[2]]], 0.8, 0.6, 0.05)
	deck_in(xf, l, w, 0.07, "5A4434", 0.8, 0.6)
	# The cabin, its sides in panels.
	var cz := -0.83
	var b := func(size: Vector3, at: Vector3, key: String, sh := true) -> void: m._box(size, xf * Transform3D(Basis(), at), key, true, sh)
	b.call(Vector3(w - 0.05, 0.15, 0.56), Vector3(0, 0.155, cz), colours[0])
	b.call(Vector3(w - 0.025, 0.016, 0.6), Vector3(0, 0.236, cz), "5E2420")
	for s in [-1.0, 1.0]:
		var sx: float = s * (w / 2.0 - 0.024)
		for k in 2:
			b.call(Vector3(0.004, 0.1, 0.24), Vector3(sx, 0.155, cz - 0.135 + k * 0.27), colours[2], false)
			b.call(Vector3(0.006, 0.08, 0.22), Vector3(sx, 0.155, cz - 0.135 + k * 0.27), colours[1], false)
		# A castle on one panel, roses on the other.
		b.call(Vector3(0.008, 0.035, 0.05), Vector3(sx, 0.15, cz - 0.135), "F0E6CC", false)
		b.call(Vector3(0.008, 0.02, 0.016), Vector3(sx, 0.172, cz - 0.15), "C8584A", false)
		for q in [[0.0, 0.02], [-0.035, -0.01], [0.035, -0.012]]:
			m._box(Vector3(0.008, 0.022, 0.022), xf * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(sx, 0.155 + q[1], cz + 0.135 + q[0])), "E8D8C8" if q[0] == 0.0 else "D8483A", true, false)
		# A porthole, brass-ringed.
		m._cyl(0.018, 0.01, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(sx, 0.175, cz - 0.25)), "E2C46A", 8)
	m._cyl(0.016, 0.13, xf * Transform3D(Basis(), Vector3(-0.07, 0.3, cz + 0.16)), "1E1E22", 8)
	for y in [0.31, 0.335]:
		m._cyl(0.018, 0.008, xf * Transform3D(Basis(), Vector3(-0.07, y, cz + 0.16)), "E2C46A", 8)
	m._cyl(0.026, 0.055, xf * Transform3D(Basis(), Vector3(0.06, 0.27, cz + 0.14)), "D8483A", 8, 0.02)
	m._cyl(0.027, 0.01, xf * Transform3D(Basis(), Vector3(0.06, 0.262, cz + 0.14)), "F2D24A", 8)
	beam(xf * Vector3(0, 0.14, -l / 2.0 + 0.1), xf * Vector3(0, 0.27, -l / 2.0 - 0.04), 0.012, "D8483A", 5)
	beam(xf * Vector3(0, 0.27, -l / 2.0 - 0.04), xf * Vector3(0, 0.25, -l / 2.0 + 0.24), 0.01, "F4F1E8", 5)
	# The hold.
	var z0 := -0.48
	var z1 := 0.82
	var zm := (z0 + z1) / 2.0
	var hl := z1 - z0
	for s in [-1.0, 1.0]:
		b.call(Vector3(0.014, 0.05, hl), Vector3(s * (w / 2.0 - 0.02), 0.115, zm), "7A5A3A")
	match cargo:
		"coal":
			b.call(Vector3(w - 0.05, 0.05, hl), Vector3(0, 0.1, zm), COAL[0])
			for k in 60:
				m._box(Vector3(0.06, 0.045, 0.05) * rng.randf_range(0.7, 1.2), xf * Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU),
					Vector3(rng.randf_range(-0.1, 0.1), 0.135 + rng.randf() * 0.035, rng.randf_range(z0 + 0.04, z1 - 0.04))), COAL[k % 3], true, false)
		"crates":
			for k in 7:
				for s in [-0.068, 0.068]:
					crate(xf * Vector3(s, 0.1, z0 + 0.1 + k * 0.18), 0.125, yaw + rng.randf_range(-0.05, 0.05))
				if k % 3 != 1:
					crate(xf * Vector3(0.0, 0.2, z0 + 0.1 + k * 0.18), 0.12, yaw + rng.randf_range(-0.2, 0.2))
		"bales":
			for k in 8:
				bale(xf * Vector3(0.0, 0.09, z0 + 0.09 + k * 0.155), yaw, ["E2D6B8", "D8CAA8"][k % 2])
				if k % 4 != 3:
					bale(xf * Vector3(0.0, 0.222, z0 + 0.09 + k * 0.155), yaw + rng.randf_range(-0.08, 0.08), "E8DDC2")
		"sheet":
			for s in [-1.0, 1.0]:
				m._box(Vector3(0.185, 0.012, hl), xf * Transform3D(Basis(Vector3.BACK, -s * 0.62), Vector3(s * 0.073, 0.175, zm)), "3A3E40")
			for k in 6:
				for s in [-1.0, 1.0]:
					m._box(Vector3(0.19, 0.006, 0.012), xf * Transform3D(Basis(Vector3.BACK, -s * 0.62), Vector3(s * 0.076, 0.184, z0 + 0.1 + k * hl / 6.0)), "C9BFA4", true, false)
			b.call(Vector3(0.05, 0.016, hl + 0.06), Vector3(0, 0.235, zm), "8B6A40")
		_:
			b.call(Vector3(w - 0.05, 0.01, hl), Vector3(0, 0.085, zm), "6E5540", false)
			for k in 4:
				b.call(Vector3(w - 0.02, 0.014, 0.025), Vector3(0, 0.13, z0 + 0.15 + k * 0.33), "7A5A3A")
	# The triangular board at the fore end, its fender.
	prism([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, 0.13)], 0.02, xf * Transform3D(Basis(), Vector3(0, 0.1, z1 + 0.03)), colours[0])
	m._ball(Vector3(0.05, 0.06, 0.04), xf * Vector3(0, 0.1, l / 2.0 + 0.07), "C9B27E")
	if boat_name != "":
		var out := xf.basis * Vector3.RIGHT
		label(boat_name, xf * Vector3(w / 2.0 - 0.018, 0.155, cz) , out, 22, Color("F2E6C4"))


## A heavy horse in harness.
func horse(p: Vector3, yaw: float, coat := "6A4630", harness := true) -> void:
	var r := Basis(Vector3.UP, yaw)
	sph(Vector3(0.28, 0.13, 0.115), p + Vector3(0, 0.22, 0), coat, 8, r)
	sph(Vector3(0.12, 0.14, 0.12), p + r * Vector3(-0.1, 0.23, 0), coat, 8, r)
	beam(p + r * Vector3(0.1, 0.25, 0), p + r * Vector3(0.19, 0.37, 0), 0.038, coat, 6)
	beam(p + r * Vector3(0.18, 0.385, 0), p + r * Vector3(0.265, 0.325, 0), 0.026, coat, 6)
	beam(p + r * Vector3(0.09, 0.3, 0), p + r * Vector3(0.175, 0.41, 0), 0.014, "2E2622", 4)
	for e in [-0.014, 0.014]:
		beam(p + r * Vector3(0.17, 0.395, e), p + r * Vector3(0.168, 0.43, e * 1.3), 0.008, coat, 4)
	for q in [[0.1, 0.032], [0.1, -0.032], [-0.11, 0.034], [-0.11, -0.034]]:
		beam(p + r * Vector3(q[0], 0.2, q[1]), p + r * Vector3(q[0] + 0.004, 0.05, q[1]), 0.016, coat, 5)
		cyl(0.023, 0.05, p + r * Vector3(q[0] + 0.004, 0.028, q[1]), "E8E0D0", 6, 0.016)
	beam(p + r * Vector3(-0.15, 0.25, 0), p + r * Vector3(-0.175, 0.1, 0), 0.016, "2E2622", 5)
	if harness:
		m._cyl(0.075, 0.03, Transform3D(r * Basis(Vector3.BACK, PI / 2.0 - 0.6), p + r * Vector3(0.105, 0.265, 0)), "3A2A20", 8)
		for s in [-1.0, 1.0]:
			beam(p + r * Vector3(0.1, 0.21, s * 0.062), p + r * Vector3(-0.15, 0.19, s * 0.062), 0.005, "3A2A20", 4)


# ---------------------------------------------------------------- larger buildings

## A brick block with a gabled roof and rows of windows on the sides that show:
## c: its middle on the ground; w along its ridge, d deep. sides: any of "f"
## (its front, +z before turning), "l", "r" (the gable ends), "b". doors: a
## column of loading doors on the front, counted from the left (-1: none).
## Returns its frame (the ground's middle).
func block(c: Vector3, w: float, d: float, floors: int, fh: float, yaw: float, cols: int, cols_d: int,
		sides := "fl", pitch := 0.4, doors: Array = [], fill := 0.3, win := Vector2(0.16, 0.2), wall := "7C4436") -> Transform3D:
	var wh := floors * fh + 0.1
	gable(Vector2(c.x, c.z), w, d, wh, pitch, yaw, wall, ROOF, "", c.y - 0.02)
	var fr := Transform3D(Basis(Vector3.UP, yaw), c)
	var f := func(o: Vector3, along: Vector3, out: Vector3, ww: float, n: int, skip: Array) -> void:
		facade(fr * o, fr.basis * along, fr.basis * out, ww, n, floors, fh, win, skip, fill)
	start()
	if "f" in sides:
		var skip := []
		for dc in doors:
			for fl in floors:
				skip.append([dc, fl])
		f.call(Vector3(-w / 2.0, 0, d / 2.0 + 0.004), Vector3.RIGHT, Vector3.BACK, w, cols, skip)
		for dc in doors:
			for fl in floors:
				var at := fr * Vector3(-w / 2.0 + (dc + 0.5) * w / cols, fl * fh, d / 2.0 + 0.02)
				var al := fr.basis * Vector3.RIGHT
				var out := fr.basis * Vector3.BACK
				quad(at - al * 0.115, al * 0.23, Vector3(0, fh * 0.8, 0), out, Color("C2AE8A"))
				var open: bool = (fl + dc) % 3 == 1
				quad(at - al * 0.095 + out * 0.003, al * 0.19, Vector3(0, fh * 0.74, 0), out, Color("26221F" if open else IRON_GREEN))
				if not open:
					for k in 4:
						quad(at + al * (-0.09 + k * 0.047) + out * 0.005, al * 0.038, Vector3(0, fh * 0.71, 0), out, tint(Color("2F5A48"), 1.0 - 0.06 * (k % 2)))
	if "b" in sides:
		f.call(Vector3(w / 2.0, 0, -d / 2.0 - 0.004), Vector3.LEFT, Vector3.FORWARD, w, cols, [])
	if "l" in sides:
		f.call(Vector3(-w / 2.0 - 0.004, 0, -d / 2.0), Vector3.BACK, Vector3.LEFT, d, cols_d, [])
	if "r" in sides:
		f.call(Vector3(w / 2.0 + 0.004, 0, d / 2.0), Vector3.FORWARD, Vector3.RIGHT, d, cols_d, [])
	done()
	for dc in (doors if "f" in sides else []):
		var dx: float = -w / 2.0 + (dc + 0.5) * w / cols
		for fl in range(1, floors):
			m._box(Vector3(0.27, 0.018, 0.1), fr * Transform3D(Basis(), Vector3(dx, fl * fh - 0.008, d / 2.0 + 0.05)), "7A5A3E")
		# The hoist's covered beam over them, its chain.
		m._box(Vector3(0.18, 0.16, 0.26), fr * Transform3D(Basis(), Vector3(dx, wh + 0.02, d / 2.0 + 0.1)), "6E4E34")
		prism([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0, 0.1)], 0.3, fr * Transform3D(Basis(), Vector3(dx, wh + 0.1, d / 2.0 + 0.11)), ROOF)
		beam(fr * Vector3(dx, wh - 0.05, d / 2.0 + 0.18), fr * Vector3(dx, fh * 1.35, d / 2.0 + 0.18), 0.005, IRON, 4)
	return fr


## A painted name on a white band. at: its middle on the wall.
func name_band(text: String, at: Vector3, out: Vector3, w: float, size := 60, hh := 0.1, band := "E6DCC2", ink := "2A2A2C") -> void:
	var yaw := atan2(out.x, out.z)
	box(Vector3(w, hh, 0.014), at + out * 0.006, band, yaw, false)
	label(text, at + out * 0.016, out, size, Color(ink))


## A bottle kiln: the potteries' brick ovens in their bottle-shaped hovels.
func bottle_kiln(p: Vector3, s := 1.0, smoke := true) -> void:
	var prof := [[0.0, 0.36], [0.34, 0.38], [0.62, 0.31], [0.86, 0.19], [1.04, 0.125], [1.3, 0.1]]
	for k in prof.size() - 1:
		var y0: float = prof[k][0] * s
		var y1: float = prof[k + 1][0] * s
		cyl(prof[k][1] * s, y1 - y0, p + Vector3(0, (y0 + y1) / 2.0, 0), tint(Color("9A5844"), 1.0 - 0.07 * k).to_html(false), 12, prof[k + 1][1] * s)
	for y in [0.34, 0.62, 0.86]:
		var r: float = {0.34: 0.385, 0.62: 0.315, 0.86: 0.195}[y]
		cyl(r * s, 0.022 * s, p + Vector3(0, y * s, 0), IRON, 12)
	cyl(0.118 * s, 0.05 * s, p + Vector3(0, 1.31 * s, 0), "6A3C30", 12)
	arch_hole_mesh(p + Vector3(0, 0, 0.368 * s), 0.2 * s, 0.28 * s, Vector3.BACK)
	if smoke:
		_smoke_plume(p + Vector3(0, 1.34 * s, 0), 0.09 * s)


func arch_hole_mesh(c: Vector3, w: float, hh: float, out: Vector3) -> void:
	start()
	arch_hole(c, w, hh, out)
	done()


func gull(p: Vector3, yaw: float, flying := false) -> void:
	var r := Basis(Vector3.UP, yaw)
	_bit(Vector3(0.07, 0.03, 0.032), p + Vector3(0, 0.035, 0), "F4F4F0", r)
	_bit(Vector3.ONE * 0.022, p + r * Vector3(0.034, 0.052, 0), "F4F4F0")
	_bit(Vector3(0.016, 0.006, 0.006), p + r * Vector3(0.05, 0.05, 0), "E8A83A", r)
	if flying:
		for s in [-1.0, 1.0]:
			m._box(Vector3(0.035, 0.005, 0.1), Transform3D(r * Basis(Vector3.RIGHT, -s * 0.45), p + r * Vector3(0, 0.055, s * 0.055)), "A8B0B8", true, false)
	else:
		_bit(Vector3(0.06, 0.012, 0.034), p + r * Vector3(-0.006, 0.048, 0), "A8B0B8", r)


func duck(p: Vector3, yaw: float, drake := true) -> void:
	var r := Basis(Vector3.UP, yaw)
	_bit(Vector3(0.08, 0.036, 0.042), p + Vector3(0, 0.012, 0), "9A938A" if drake else "8A6A48", r)
	_bit(Vector3.ONE * 0.028, p + r * Vector3(0.036, 0.042, 0), "2F6A45" if drake else "7A5C3E")
	_bit(Vector3(0.022, 0.008, 0.014), p + r * Vector3(0.056, 0.038, 0), "E2B23A", r)


## An old brick bridge over the water, humped, on one low arch: every brick of
## the side that shows, a stone ring, a string course and coping. z: its near
## face; deep: its width; crown: the parapet's height over the banks at the
## middle; spring, rise: the arch's from the water.
func hump_bridge(z: float, deep: float, crown := 0.42, spring := 0.3, rise := 0.55) -> void:
	var reach := half + 0.95
	var line := func(x: float) -> float: return TOP + 0.13 + (crown - 0.13) * cos(clampf(x / reach, -1.0, 1.0) * PI / 2.0)
	var under := func(x: float) -> float:
		if absf(x) >= half - 0.12:
			return water_y - 0.05
		var q := x / (half - 0.12)
		return water_y + spring + rise * sqrt(1.0 - q * q)
	start()
	var n := 48
	for k in n:
		var x0 := lerpf(-reach, reach, float(k) / n)
		var x1 := lerpf(-reach, reach, (k + 1.0) / n)
		var y0: float = under.call((x0 + x1) / 2.0) if absf((x0 + x1) / 2.0) < half else TOP - 0.05
		var t0: float = line.call(x0)
		var t1: float = line.call(x1)
		tri3(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, t1, z), Vector3.BACK, Color("7E4437"))
		tri3(Vector3(x0, y0, z), Vector3(x1, t1, z), Vector3(x0, t0, z), Vector3.BACK, Color("7E4437"))
		# The arch's underside, and the road over it.
		if absf(x0) < half - 0.1 and absf(x1) < half - 0.1:
			var u0: float = under.call(x0)
			var u1: float = under.call(x1)
			var nn := Vector3(u1 - u0, x0 - x1, 0).normalized()
			tri3(Vector3(x0, u0, z), Vector3(x1, u1, z), Vector3(x1, u1, z - deep), nn, Color("5A3A30"))
			tri3(Vector3(x0, u0, z), Vector3(x1, u1, z - deep), Vector3(x0, u0, z - deep), nn, Color("5A3A30"))
	var y := water_y
	var row := 0
	while y < TOP + crown:
		var x := -reach - (0.06 if row % 2 else 0.0)
		while x < reach:
			var mid := x + 0.06
			var low: float = under.call(mid) if absf(mid) < half else TOP - 0.02
			if absf(mid) < half - 0.08 and y < water_y + spring + 0.06:
				x += 0.12
				continue
			if y > low + 0.05 and y + 0.045 < line.call(mid):
				quad(Vector3(x + 0.004, y, z + 0.004), Vector3(0.112, 0, 0), Vector3(0, 0.038, 0), Vector3.BACK, tint(Color(BRICK[rng.randi() % BRICK.size()]), rng.randf_range(0.88, 1.04)))
			x += 0.12
		y += 0.045
		row += 1
	done()
	for s in [-1.0, 1.0]:
		brick_box(Vector3(s * (half - 0.06), water_y - 0.05, z - deep / 2.0), Vector3(0.13, spring + 0.05, deep + 0.02), Vector2(0.12, 0.045))
		box(Vector3(0.17, 0.05, deep + 0.05), Vector3(s * (half - 0.07), water_y + spring, z - deep / 2.0), "BCA886")
	start()
	# The ring of stones.
	var r := half - 0.12
	for k in 19:
		var a0 := PI * k / 19.0
		var a1 := PI * (k + 1) / 19.0
		var p0 := Vector3(-cos(a0) * r, water_y + spring + sin(a0) * rise, z + 0.01)
		var p1 := Vector3(-cos(a1) * r, water_y + spring + sin(a1) * rise, z + 0.01)
		var q0 := p0 + Vector3(-cos(a0) * 0.06, 0.11 * maxf(sin(a0), 0.35), 0)
		var q1 := p1 + Vector3(-cos(a1) * 0.06, 0.11 * maxf(sin(a1), 0.35), 0)
		var col := tint(Color(SANDSTONE[k % 4]), 0.96)
		tri3(p0, p1, q1, Vector3.BACK, col)
		tri3(p0, q1, q0, Vector3.BACK, col)
	done()
	for zz in [z - 0.03, z - deep + 0.03]:
		for k in 22:
			var x0 := lerpf(-reach, reach, k / 22.0)
			var x1 := lerpf(-reach, reach, (k + 1) / 22.0)
			var a := Vector3(x0, line.call(x0), zz)
			var b := Vector3(x1, line.call(x1), zz)
			m._box(Vector3(a.distance_to(b) - 0.006, 0.035, 0.11), Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)), (a + b) / 2.0), SANDSTONE[k % 4])
	# The road between the parapets, and what throws its shadow.
	for k in 12:
		var x0 := lerpf(-reach, reach, k / 12.0)
		var x1 := lerpf(-reach, reach, (k + 1) / 12.0)
		var a := Vector3(x0, line.call(x0) - 0.13, z - deep / 2.0)
		var b := Vector3(x1, line.call(x1) - 0.13, z - deep / 2.0)
		m._box(Vector3(a.distance_to(b) + 0.01, 0.03, deep - 0.1), Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)), (a + b) / 2.0), "8C8071")


## Water that hardly moves: long pale streaks and a few leaves.
func still_water(z0: float, z1: float, n := 60, cols := ["7FA8A6", "8FB4B0", "729C9B"]) -> void:
	start()
	for k in n:
		var c := Vector3(rng.randf_range(-half + 0.2, half - 0.2), water_y + 0.003 + 0.0004 * (k % 5), rng.randf_range(z0, z1))
		var l := rng.randf_range(0.12, 0.4)
		var w := rng.randf_range(0.004, 0.009)
		tri3(c - Vector3(l, 0, 0), c + Vector3(l, 0, 0), c + Vector3(0, 0, w), Vector3.UP, Color(cols[k % cols.size()]))
		tri3(c - Vector3(l, 0, 0), c + Vector3(l, 0, 0), c - Vector3(0, 0, w), Vector3.UP, Color(cols[k % cols.size()]))
	done(false, 2)


# ---------------------------------------------------------------- railways

## A brick viaduct across the water: round arches on tall piers, a string
## course, a parapet. z: its near face; top: the rails' height; x0: its left
## end; n arches of `span`.
func viaduct(z: float, deep: float, top: float, x0: float, n: int, span: float, foot := NAN, shades: Array = BRICK, base := "7E4437") -> void:
	if is_nan(foot):
		foot = water_y - 0.05
	var pier := span * 0.25    # two of the 16 slices a span is drawn in, each side
	var r := (span - pier) / 2.0
	var crown := top - 0.2
	var under := func(x: float) -> float:
		var u := fposmod(x - x0, span) - span / 2.0
		if absf(u) >= r:
			return foot
		return crown - r + sqrt(r * r - u * u)
	start()
	var slices := n * 16
	for k in slices:
		var xa := x0 + n * span * k / slices
		var xb := x0 + n * span * (k + 1) / slices
		var ya: float = under.call(xa + 0.0005)
		var yb: float = under.call(xb - 0.0005)
		tri3(Vector3(xa, ya, z), Vector3(xb, yb, z), Vector3(xb, top + 0.1, z), Vector3.BACK, Color(base))
		tri3(Vector3(xa, ya, z), Vector3(xb, top + 0.1, z), Vector3(xa, top + 0.1, z), Vector3.BACK, Color(base))
		if ya > foot and yb > foot:
			var nn := Vector3(yb - ya, xa - xb, 0).normalized()
			quad(Vector3(xa, ya, z), Vector3(xb - xa, yb - ya, 0), Vector3(0, 0, -deep), nn, Color("543930"))
	for k in n + 1:
		# The piers' sides, under the arches.
		for s in [-1.0, 1.0]:
			var x: float = x0 + k * span + s * pier / 2.0
			quad(Vector3(x, foot, z), Vector3(0, crown - r - foot, 0), Vector3(0, 0, -deep), Vector3(s, 0, 0), tint(Color(base), 0.8))
	var y := foot
	var row := 0
	while y < top + 0.06:
		var x := x0 - (0.07 if row % 2 else 0.0)
		while x < x0 + n * span:
			if rng.randf() < 0.4 and y > float(under.call(x + 0.005)) + 0.07 and y > float(under.call(x + 0.13)) + 0.07:
				quad(Vector3(x + 0.005, y, z + 0.004), Vector3(0.13, 0, 0), Vector3(0, 0.043, 0), Vector3.BACK, tint(Color(shades[rng.randi() % shades.size()]), rng.randf_range(0.88, 1.04)))
			x += 0.14
		y += 0.05
		row += 1
	for k in n:
		var cx := x0 + (k + 0.5) * span
		for j in 13:
			var a0 := PI * j / 13.0
			var a1 := PI * (j + 1) / 13.0
			var p0 := Vector3(cx - cos(a0) * r, crown - r + sin(a0) * r, z + 0.008)
			var p1 := Vector3(cx - cos(a1) * r, crown - r + sin(a1) * r, z + 0.008)
			var q0 := p0 + Vector3(-cos(a0), sin(a0), 0) * 0.07
			var q1 := p1 + Vector3(-cos(a1), sin(a1), 0) * 0.07
			var col := tint(Color(BLUE_BRICK[j % 3]), 1.15)
			tri3(p0, p1, q1, Vector3.BACK, col)
			tri3(p0, q1, q0, Vector3.BACK, col)
	done()
	var mid := x0 + n * span / 2.0
	box(Vector3(n * span, 0.03, 0.03), Vector3(mid, top - 0.06, z + 0.01), "BCA886")
	for zz in [z - 0.02, z - deep + 0.02]:
		box(Vector3(n * span, 0.04, 0.07), Vector3(mid, top + 0.12, zz), "BCA886")
	box(Vector3(n * span, 0.02, deep - 0.05), Vector3(mid, top - 0.01, z - deep / 2.0), "6E675E")
	for k in n + 1:
		box(Vector3(pier + 0.06, 0.05, deep + 0.06), Vector3(x0 + k * span, crown - r, z - deep / 2.0), "BCA886")


## A small tank engine heading along +x before turning, in steam.
func tank_engine(p: Vector3, yaw := 0.0, key := "2E5E46", steam := true) -> void:
	var r := Basis(Vector3.UP, yaw)
	var b := func(size: Vector3, at: Vector3, c: String, sh := true) -> void: m._box(size, Transform3D(r, p + r * at), c, true, sh)
	b.call(Vector3(0.78, 0.04, 0.24), Vector3(0, 0.115, 0), "23282B")
	for s in [-1.0, 1.0]:
		b.call(Vector3(0.03, 0.06, 0.25), Vector3(s * 0.395, 0.11, 0), "B5302A")
		for z in [-0.075, 0.075]:
			m._cyl(0.024, 0.04, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(s * 0.425, 0.11, z)), "3A3F44", 8)
		for k in 3:
			m._cyl(0.075, 0.02, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(-0.2 + k * 0.19, 0.075, s * 0.095)), "8E2A22", 10)
			m._cyl(0.03, 0.026, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(-0.2 + k * 0.19, 0.075, s * 0.097)), "3A3F44", 8)
		b.call(Vector3(0.4, 0.014, 0.012), Vector3(-0.01, 0.06, s * 0.112), "A8ACAC")
		# The side tanks, lined.
		b.call(Vector3(0.36, 0.14, 0.055), Vector3(0.03, 0.205, s * 0.1), key)
		b.call(Vector3(0.32, 0.1, 0.004), Vector3(0.03, 0.205, s * 0.129), "E8C860", false)
		b.call(Vector3(0.305, 0.085, 0.006), Vector3(0.03, 0.205, s * 0.129), key, false)
	m._cyl(0.085, 0.5, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(0.1, 0.235, 0)), key, 10)
	m._cyl(0.088, 0.07, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(0.34, 0.235, 0)), "23282B", 10)
	m._cyl(0.034, 0.15, Transform3D(r, p + r * Vector3(0.33, 0.38, 0)), "23282B", 8, 0.04)
	m._cyl(0.046, 0.02, Transform3D(r, p + r * Vector3(0.33, 0.455, 0)), "C9A24A", 8)
	m._cyl(0.04, 0.06, Transform3D(r, p + r * Vector3(0.13, 0.34, 0)), "C9A24A", 8, 0.03)
	# The cab and bunker.
	b.call(Vector3(0.16, 0.16, 0.24), Vector3(-0.28, 0.21, 0), key)
	for q in [[-0.205, 0.1], [-0.205, -0.1], [-0.345, 0.1], [-0.345, -0.1]]:
		b.call(Vector3(0.02, 0.14, 0.025), Vector3(q[0], 0.35, q[1]), key)
	b.call(Vector3(0.02, 0.13, 0.2), Vector3(-0.205, 0.345, 0), key)
	b.call(Vector3(0.022, 0.05, 0.06), Vector3(-0.205, 0.37, 0.05), "E9DDA8", false)
	b.call(Vector3(0.022, 0.05, 0.06), Vector3(-0.205, 0.37, -0.05), "E9DDA8", false)
	b.call(Vector3(0.24, 0.02, 0.28), Vector3(-0.28, 0.43, 0), "3A3F44")
	if steam:
		_plume({at = p + r * Vector3(0.33, 0.5, 0), a = Vector3(0.012, 0.078, 0.0), b = Vector3(0.0022, -0.0012, 0.0),
			n = 9, size = 0.1, grow = 0.36, every = 0.36, smoke = false, idle = 0.5})


## An open goods wagon: load "coal", "ore", "rails", "crates" or "".
func wagon(p: Vector3, yaw := 0.0, load_kind := "coal", key := "8A4A38") -> void:
	var r := Basis(Vector3.UP, yaw)
	var b := func(size: Vector3, at: Vector3, c: String, sh := true) -> void: m._box(size, Transform3D(r, p + r * at), c, true, sh)
	b.call(Vector3(0.5, 0.03, 0.22), Vector3(0, 0.11, 0), "3A3430")
	b.call(Vector3(0.48, 0.12, 0.23), Vector3(0, 0.185, 0), key)
	for s in [-1.0, 1.0]:
		for y in [0.165, 0.205]:
			b.call(Vector3(0.482, 0.006, 0.004), Vector3(0, y, s * 0.116), "4A2A20", false)
		for x in [-0.2, 0.0, 0.2]:
			b.call(Vector3(0.018, 0.12, 0.008), Vector3(x, 0.185, s * 0.117), "3A3430", false)
		for x in [-0.15, 0.15]:
			m._cyl(0.06, 0.02, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(x, 0.06, s * 0.09)), "3A3F44", 8)
		for z in [-0.07, 0.07]:
			m._cyl(0.02, 0.03, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(s * 0.265, 0.11, z)), "3A3F44", 6)
	b.call(Vector3(0.44, 0.01, 0.19), Vector3(0, 0.243, 0), "2A2422", false)
	match load_kind:
		"coal", "ore":
			for k in 16:
				m._box(Vector3(0.1, 0.07, 0.08) * rng.randf_range(0.7, 1.15), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU),
					p + r * Vector3(rng.randf_range(-0.18, 0.18), 0.25 + rng.randf() * 0.03, rng.randf_range(-0.06, 0.06))), COAL[k % 3] if load_kind == "coal" else ["8A4A34", "9A5A40", "7A4030"][k % 3], true, false)
		"rails":
			for k in 5:
				b.call(Vector3(0.62, 0.018, 0.02), Vector3(0, 0.255 + 0.02 * (k % 2), -0.07 + k * 0.035), ["8A8C8C", "9A6A50"][k % 2])
		"crates":
			for x in [-0.14, 0.02, 0.16]:
				crate(p + r * Vector3(x, 0.235, 0), 0.15, yaw + rng.randf_range(-0.1, 0.1))


## Rails on sleepers from a to b, level.
func track(a: Vector3, b: Vector3, gauge := 0.19) -> void:
	var d := b - a
	var l := d.length()
	var yaw := atan2(-d.z, d.x)
	var n := int(l / 0.14)
	for k in n:
		var p := a + d * (k + 0.5) / n
		box(Vector3(0.06, 0.014, gauge + 0.13), p + Vector3(0, 0.006, 0), ["5A4434", "63503E", "544030"][k % 3], yaw, false)
	var side := Vector3(-d.z, 0, d.x).normalized()
	for s in [-1.0, 1.0]:
		box(Vector3(l, 0.02, 0.014), a + d / 2.0 + side * s * gauge / 2.0 + Vector3(0, 0.022, 0), "9A9C9A", yaw, false)


# ---------------------------------------------------------------- sea-going ships

## A square-rigged ship, bow at +z of xf, its waterline's middle on the origin:
## l long, n masts, sails furled on the yards. far: only what shows from a
## distance.
func sailing_ship(xf: Transform3D, l: float, n := 3, key := "26262A", band := "E6DCC2", far := false) -> void:
	var w := l * 0.21
	var hh := l * 0.125
	hull(xf, l, w, hh, key, [[0.16, "8A6238"], [0.36, band], [0.46, key]] if not far else [[0.3, band]], 0.5, 0.75, l * 0.035)
	deck_in(xf, l, w, hh * 0.86, "B89868", 0.5, 0.75, 0.85)
	var b := func(size: Vector3, at: Vector3, c: String, sh := true) -> void: m._box(size, xf * Transform3D(Basis(), at), c, true, sh)
	if not far:
		# Gun-port squares along the pale band, the poop, deck houses, boats.
		for k in 9:
			for s in [-1.0, 1.0]:
				b.call(Vector3(0.012, hh * 0.13, 0.05), Vector3(s * (w / 2.0 - 0.006), hh * 0.58, lerpf(-0.3, 0.24, k / 8.0) * l), "26262A", false)
		b.call(Vector3(w * 0.7, hh * 0.3, l * 0.14), Vector3(0, hh * 1.05, -l * 0.41), "8A6238")
		b.call(Vector3(w * 0.74, 0.012, l * 0.15), Vector3(0, hh * 1.22, -l * 0.41), "B89868")
		b.call(Vector3(w * 0.4, hh * 0.35, l * 0.11), Vector3(0, hh * 1.05, l * 0.06), "EDE4CC")
		b.call(Vector3(w * 0.44, 0.014, l * 0.12), Vector3(0, hh * 1.24, l * 0.06), "6E5540")
		for s in [-1.0, 1.0]:
			m._ball(Vector3(0.07, 0.05, 0.26), xf * Vector3(s * w * 0.3, hh * 1.35, -l * 0.12), "F2EDE0")
		for k in 3:
			b.call(Vector3(0.16, 0.03, 0.13), Vector3(0, hh * 0.92, [-0.2, 0.17, -0.02][k] * l), "6E5540")
	# The bowsprit and a figurehead.
	var tip := xf * Vector3(0, hh * 1.75, l * 0.68)
	beam(xf * Vector3(0, hh * 1.1, l * 0.44), tip, 0.02, "9A7448", 5)
	if not far:
		m._ball(Vector3(0.05, 0.11, 0.06), xf * Vector3(0, hh * 0.95, l * 0.555), "F2E6C4")
	var prev := tip
	for i in n:
		var z := lerpf(0.27, -0.3, float(i) / maxi(1, n - 1)) * l
		var tall: float = l * (0.78 if i == 1 or n == 2 else 0.68)
		var foot := xf * Vector3(0, hh * 0.8, z)
		var top := xf * Vector3(0, tall, z - 0.03)
		beam(foot, foot.lerp(top, 0.55), 0.026 * l / 3.4, "B08A58", 6)
		beam(foot.lerp(top, 0.5), top, 0.015 * l / 3.4, "B08A58", 5)
		beam(top, prev, 0.0035, "3A3430", 3)
		prev = top
		var yards := [0.42, 0.63, 0.82] if not far else [0.45, 0.7]
		for k in yards.size():
			var y: float = yards[k]
			var half_yard: float = l * lerpf(0.19, 0.1, k / float(yards.size() - 1))
			var c := foot.lerp(top, y)
			var a := xf.basis * Vector3.RIGHT
			beam(c - a * half_yard, c + a * half_yard, 0.011, "6E4E34", 4)
			# The sail, furled on its yard.
			for j in (6 if not far else 3):
				var u := lerpf(-0.82, 0.82, j / (5.0 if not far else 2.0))
				var r: float = half_yard * (0.42 if not far else 0.8)
				m._ball(Vector3(r if absf(a.x) > 0.5 else 0.05, 0.055, 0.05 if absf(a.x) > 0.5 else r), c + a * half_yard * u + Vector3(0, 0.02, 0), ["EFE8D6", "E4DCC6"][j % 2])
		if far:
			continue
		for s in [-1.0, 1.0]:
			# Shrouds with their ratlines.
			var head := foot.lerp(top, 0.5)
			var base_pts := []
			for k in 4:
				var q := xf * Vector3(s * w * 0.47, hh * 1.02, z - 0.1 + k * 0.055)
				base_pts.append(q)
				beam(q, head, 0.0035, "3A3430", 3)
			for k in 6:
				var t := 0.12 + k * 0.12
				beam((base_pts[0] as Vector3).lerp(head, t), (base_pts[3] as Vector3).lerp(head, t), 0.0025, "3A3430", 3)
	if not far:
		beam(prev, xf * Vector3(0, hh * 1.4, -l * 0.5), 0.003, "3A3430", 3)
		m._box(Vector3(0.005, 0.11, 0.19), xf * Transform3D(Basis(), Vector3(0, hh * 1.75, -l * 0.53)), "C8302A")
		beam(xf * Vector3(0, hh * 1.2, -l * 0.49), xf * Vector3(0, hh * 2.2, -l * 0.5), 0.006, "9A7448", 4)


## A paddle tug, bow at +z of xf, in steam.
func tug(xf: Transform3D, tug_name := "") -> void:
	var l := 1.45
	var w := 0.36
	hull(xf, l, w, 0.15, "26262A", [[0.22, "C8302A"]], 0.5, 0.75, 0.06)
	deck_in(xf, l, w, 0.125, "B89868", 0.5, 0.75, 0.83)
	var b := func(size: Vector3, at: Vector3, c: String, sh := true) -> void: m._box(size, xf * Transform3D(Basis(), at), c, true, sh)
	for s in [-1.0, 1.0]:
		# The paddle box: half a drum, rayed like a fan.
		m._cyl(0.2, 0.11, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (w / 2.0 + 0.055), 0.11, 0.0)), "EDE4CC", 14)
		m._cyl(0.16, 0.114, xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (w / 2.0 + 0.055), 0.11, 0.0)), "2E5E46", 14)
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			m._box(Vector3(0.118, 0.012, 0.14), xf * Transform3D(Basis(Vector3.RIGHT, -a), Vector3(s * (w / 2.0 + 0.055), 0.11 + sin(a) * 0.085, cos(a) * 0.085)), "C9A24A", true, false)
		b.call(Vector3(0.13, 0.02, 0.44), Vector3(s * (w / 2.0 + 0.055), 0.14, 0.0), "8A6238")
	b.call(Vector3(0.22, 0.12, 0.42), Vector3(0, 0.19, -0.02), "8A6238")
	b.call(Vector3(0.6, 0.02, 0.16), Vector3(0, 0.3, 0.02), "B89868")
	for s in [-1.0, 1.0]:
		b.call(Vector3(0.6, 0.012, 0.012), Vector3(0, 0.38, 0.02 + s * 0.075), "EDE4CC", false)
	m._cyl(0.035, 0.06, xf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.06, 0.37, 0.03)), "7A5A3A", 8)
	for k in 2:
		var z := 0.17 - k * 0.36
		m._cyl(0.042, 0.46, xf * Transform3D(Basis(), Vector3(0, 0.44, z)), "C8302A", 8)
		m._cyl(0.046, 0.09, xf * Transform3D(Basis(), Vector3(0, 0.64, z)), "26262A", 8)
		_smoke_plume(xf * Vector3(0, 0.7, z), 0.055, 0.5)
	b.call(Vector3(0.18, 0.1, 0.2), Vector3(0, 0.17, -0.42), "EDE4CC")
	beam(xf * Vector3(0, 0.12, 0.45), xf * Vector3(0, 0.78, 0.44), 0.012, "B08A58", 5)
	worker(xf * Vector3(-0.1, 0.31, 0.02), atan2(xf.basis.z.x, xf.basis.z.z), "2E3A50")
	if tug_name != "":
		label(tug_name, xf * Vector3(0, 0.1, -l / 2.0 - 0.012), xf.basis * Vector3.FORWARD, 18, Color("F2E6C4"))


# ---------------------------------------------------------------- iron and earth

## A lattice girder from a to b, hh high, its crosses between two chords.
func lattice(a: Vector3, b: Vector3, hh: float, key: String, n: int, r := 0.011) -> void:
	var up := Vector3(0, hh, 0)
	var d := b - a
	var yaw := atan2(-d.z, d.x)
	var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, atan2(d.y, Vector2(d.x, d.z).length()))
	for y in [0.0, hh]:
		m._box(Vector3(d.length(), r * 3.0, r * 4.0), Transform3D(rot, a + d / 2.0 + Vector3(0, y, 0)), key)
	for k in n:
		var p := a + d * k / n
		var q := a + d * (k + 1) / n
		beam(p, q + up, r * 0.75, key, 4)
		beam(p + up, q, r * 0.75, key, 4)
	for k in n + 1:
		var p := a + d * k / n
		beam(p, p + up, r * 0.8, key, 4)


## A sloping bank of loose ground: from the gap's edge at the road down to its
## toe at the bottom (the simulation's earth bank), crumbling only into itself.
## colour(t, z): t from 0 at the top to 1 at the bottom.
func slope(side: float, z0: float, z1: float, colour: Callable, jag := 0.05, step := 0.2, rows := 7, toe := 0.48) -> void:
	start()
	var prev := []
	var z := z0
	while z <= z1 + 0.001:
		var row := []
		for j in rows + 1:
			var t := float(j) / rows
			var edge_row := j == 0 or j == rows
			var inward := 0.0 if j == 0 else rng.randf() * jag * (0.4 if absf(z) < 0.5 else 1.0)
			var y := lerpf(top_at(side) - 0.005, bed_y, t)
			var x := half - toe * t + inward
			var zz := z + (0.0 if edge_row else rng.randf_range(-0.4, 0.4) * step)
			row.append(Vector3(side * x, y, zz))
		if not prev.is_empty():
			# The lip, to where the ground behind starts.
			var a: Vector3 = prev[0]
			var b: Vector3 = row[0]
			var a2 := Vector3(side * (half + 0.09), h(side * (half + 0.09), a.z) + 0.003, a.z)
			var b2 := Vector3(side * (half + 0.09), h(side * (half + 0.09), b.z) + 0.003, b.z)
			var lip := tint(colour.call(0.0, a.z), rng.randf_range(0.97, 1.05))
			tri3(a, b, b2, Vector3.UP, lip)
			tri3(a, b2, a2, Vector3.UP, lip)
			for j in rows:
				for f in [[prev[j], prev[j + 1], row[j + 1]], [prev[j], row[j + 1], row[j]]]:
					var n: Vector3 = (f[1] - f[0]).cross(f[2] - f[0]).normalized()
					if n.x * side > 0.0:
						n = -n
					var mid: Vector3 = (f[0] + f[1] + f[2]) / 3.0
					tri3(f[0], f[1], f[2], n, tint(colour.call(clampf((top_at(side) - mid.y) / (top_at(side) - bed_y), 0.0, 1.0), mid.z), rng.randf_range(0.93, 1.06)))
		prev = row
		z += step
	done(true)


## A third-class carriage behind an engine heading along +x before turning.
func carriage(p: Vector3, yaw := 0.0, key := "7A2E30", l := 1.15) -> void:
	var r := Basis(Vector3.UP, yaw)
	var b := func(size: Vector3, at: Vector3, c: String, sh := true) -> void: m._box(size, Transform3D(r, p + r * at), c, true, sh)
	b.call(Vector3(l, 0.035, 0.22), Vector3(0, 0.115, 0), "23282B")
	b.call(Vector3(l, 0.14, 0.25), Vector3(0, 0.2, 0), key)
	b.call(Vector3(l, 0.12, 0.244), Vector3(0, 0.33, 0), "E6DCC2")
	b.call(Vector3(l + 0.02, 0.02, 0.28), Vector3(0, 0.4, 0), "8C8E90")
	b.call(Vector3(l - 0.06, 0.02, 0.2), Vector3(0, 0.418, 0), "9A9C9E")
	var n := roundi(l / 0.19)
	for s in [-1.0, 1.0]:
		for k in n:
			var x := (k + 0.5) * l / n - l / 2.0
			b.call(Vector3(0.12, 0.08, 0.004), Vector3(x, 0.33, s * 0.124), "3F535E" if k % 3 else "C9B98A", false)
			b.call(Vector3(0.006, 0.23, 0.005), Vector3(x + l / n / 2.0, 0.25, s * 0.126), "4A1C1E", false)
			b.call(Vector3(0.012, 0.012, 0.01), Vector3(x + 0.04, 0.24, s * 0.129), "D9A73E", false)
		b.call(Vector3(l, 0.01, 0.005), Vector3(0, 0.268, s * 0.127), "D9A73E", false)
		for x in [-l * 0.34, 0.0, l * 0.34]:
			m._cyl(0.06, 0.02, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(x, 0.06, s * 0.09)), "3A3F44", 8)
	for k in 3:
		m._cyl(0.018, 0.04, Transform3D(r, p + r * Vector3((k - 1) * l * 0.3, 0.445, 0)), "4A4E55", 6)
