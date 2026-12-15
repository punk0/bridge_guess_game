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


## A mill front: brickwork, a blue-brick plinth, stone bands between the
## floors, and rows of windows. skip: [column, floor] places left bare.
func facade(o: Vector3, along: Vector3, out: Vector3, w: float, cols: int, floors: int, fh: float,
		win := Vector2(0.15, 0.2), skip: Array = [], fill := 0.3, panes := Vector2i(3, 4), top := 0.1) -> void:
	var hh := floors * fh + top
	var sooty := func(_x: float, y: float, c: Color) -> Color:
		return tint(c, lerpf(1.04, 0.84, clampf(y / hh, 0.0, 1.0)))
	bricks(o, along, out, w, hh, fill, Vector2(0.11, 0.045), BRICK, "", sooty)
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
	return TOP - 0.004 + back * (3.4 + 1.2 * n1) + out * (0.6 + n1)


func h(xs: float, z: float) -> float:
	var y := _ground(xs, z)
	var t := smoothstep(SHOULDER_FROM, SHOULDER_TO, absf(xs))
	return lerpf(y, minf(y, TOP - 0.004), t)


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
		quad(Vector3(r.position.x, TOP - 0.004, r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y), Vector3.UP, Color.WHITE)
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


## The quay walls along the water: every brick, darker and green toward the
## water, under a coping of sandstone blocks. They stand exactly at the gap's
## edge, where the simulation's banks are.
func _quays(z0: float, z1: float) -> void:
	var top := TOP - 0.055
	var foot := water_y - 0.05
	var wet := func(x: float, y: float, c: Color) -> Color:
		var up := y - (water_y - foot)
		var n := noise.get_noise_2d(x * 2.2, y * 5.0)
		c = c.lerp(Color("3B3430"), smoothstep(0.22 + 0.1 * n, 0.03, up) * 0.8)
		c = c.lerp(Color("55683A"), smoothstep(0.1, 0.4, noise.get_noise_2d(x * 1.4 + 60.0, y * 2.0)) * smoothstep(0.4, 0.1, up) * 0.7)
		# Soot and lime streaks from the top.
		return c.lerp(Color("4E4038"), smoothstep(0.15, 0.45, noise.get_noise_2d(x * 5.0 - 30.0, y * 0.6)) * 0.45)
	for side in [-1.0, 1.0]:
		start()
		bricks(Vector3(side * half, foot, z0), Vector3(0, 0, 1), Vector3(-side, 0, 0), z1 - z0, top - foot, 1.0,
			Vector2(0.13, 0.05), BRICK, "", wet)
		done(true)
		var z := z0
		while z < z1:
			var l := minf(rng.randf_range(0.26, 0.36), z1 - z)
			var col: String = SANDSTONE[rng.randi() % SANDSTONE.size()]
			# Under the road's setts where the road crosses it.
			var drop := 0.012 if absf(z + l / 2.0) < 0.42 else 0.0
			box(Vector3(0.13, 0.06, l - 0.008), Vector3(side * (half + 0.064), TOP - 0.027 - drop, z + l / 2.0), col)
			z += l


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


# ---------------------------------------------------------------- road

## A street of granite setts between kerbs, with flagged pavements.
func _road() -> void:
	start()
	for side in [-1.0, 1.0]:
		var x0: float = half if side > 0.0 else -half - 7.7
		paving(Rect2(x0, -0.25, 7.7, 0.5), TOP + 0.001, Vector2(0.075, 0.05))
		for z in [-0.43, 0.29]:
			paving(Rect2(x0 + (0.13 if side > 0.0 else 0.0), z, 7.57, 0.14), TOP + 0.006, Vector2(0.17, 0.14), FLAG, "857B69")
		# Cart ruts polished into the setts.
		for z in [-0.14, 0.1]:
			quad(Vector3(x0, TOP + 0.0052, z), Vector3(7.7, 0, 0), Vector3(0, 0, 0.018), Vector3.UP, Color("99958C"))
	done(true)
	for side in [-1.0, 1.0]:
		for z in [-0.27, 0.27]:
			var x := half + 0.005
			while x < half + 7.6:
				var l := rng.randf_range(0.3, 0.4)
				box(Vector3(l - 0.003, 0.03, 0.035), Vector3(side * (x + l / 2.0), TOP + 0.006, z), ["9C968B", "A8A297", "928C82"][rng.randi() % 3])
				x += l


## Brick piers with stone caps where the bridge starts, a gas lamp's height
## short of the cards' view.
func _bridge_ends() -> void:
	for side in [-1.0, 1.0]:
		for z in [-0.33, 0.33]:
			var p := Vector3(side * (half + 0.1), TOP, z)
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
		# Railings lead on to the bridge, then bollards along the kerb.
		for z in [-0.385, 0.385]:
			railings(Vector3(side * (o + 0.17), TOP, z), Vector3(side * (o + 1.27), TOP, z), 0.16)
			var bx := o + 1.6
			while bx < 8.6:
				var p := Vector3(side * bx, TOP, z)
				cyl(0.026, 0.02, p + Vector3(0, 0.01, 0), IRON, 8)
				cyl(0.018, 0.12, p + Vector3(0, 0.06, 0), IRON, 8, 0.014)
				sph(Vector3(0.036, 0.03, 0.036), p + Vector3(0, 0.125, 0), IRON, 6)
				bx += 0.72
		for lx in [o + 1.42, o + 3.4, o + 5.4]:
			gas_lamp(Vector3(side * lx, TOP, -0.47))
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


func _smoke_plume(p: Vector3, r: float) -> void:
	for k in 9:
		var t := float(k)
		var s := r * (1.1 + 0.5 * t)
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 7
		mesh.rings = 4
		var at := p + Vector3(0.05 * t * t * 0.55 + 0.05 * t, 0.12 * t + 0.02, -0.02 * t * t)
		m._add(mesh, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s * 0.85, s)), at),
			["6E6A68", "7C7875", "8A8682", "989490", "A6A29C", "B3AEA6", "BDB8AE", "C6C0B4", "CEC7B8"][k], false)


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
