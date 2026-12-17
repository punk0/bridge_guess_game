## Green hills' landscape at the Mountain jungle's level of detail (2026-12-17):
## banks and cliffs in courses of broken rock instead of tall slivers, plants
## made leaf by leaf, trees with boughs, stones along the water, and water that
## moves. Every Green hills place has it (_rich_start, or `rich` before it
## builds); other worlds that share these scripts stay as they are.
## The flat pieces, leaves and moving water are the jungle's own helpers
## (world/jungle_base.gd), used through `kit`.
extends "res://world/hills_faceted.gd"

var rich := false
var kit                       # a jungle_river.gd building into the same model
## Plants waiting for grow(): those that throw shadows and show in the water,
## and the small ones that do neither.
var _big := []
var _small := []
## A place's own choices, set before it builds (empty: the ones below).
var rock_cols := []           # its stones
var moss_key := R_MOSS        # what lies on top of them (snow in the gorge)
var leaf_cols := []           # its broadleaf trees and bushes
var cover_cols := []          # its long grass
var petals := []              # its wild flowers
var flower_share := 0.18      # how much of the cover is flowers
var fern_share := 0.0         # and how much is bracken
var keep_out := []            # no long grass here: [x, z, radius]
var bank_green := 0.8         # how green the banks are further up the valley
var sun_dir := Vector3.ZERO   # the level's sunlight (world/level_view.gd)
var shade_lift := 0.0         # how much lighter a steep face turned away from it is
var far_light := false        # fewer leaves on trees a long way off

const R_LEAF := ["4E9440", "5EA348", "458A3E", "6DAF4E"]
const R_LEAF_LIGHT := ["8CC258", "7DB850", "9BCB62"]
const R_TRUNK := ["7A5B42", "6E5140", "846650"]
const R_ROCK := ["A9ABA3", "9B9E97", "B7B7AD", "8F938D"]
const R_MOSS := "86A652"
const R_PETALS := ["F6D451", "FFFFFF", "F08CB0", "B58CE0", "F3A24A", "7FA6E8"]


func _ready_kit(seed_: int) -> void:
	kit = load("res://world/jungle_river.gd").new(m)
	kit.rng.seed = seed_
	kit.noise = noise
	kit.half = half
	kit.water_y = water_y
	kit.bed_y = bed_y
	kit.unseen_out()


## The ground and the river, for a place's build() in place of _terrain() and
## the water: `stones` stand in the stream, [share of the half width, z, size];
## `glints`, `drifts`: how much light and foam moves on it.
func _rich_start(seed_: int, stones := [], glints := 120, drifts := 60, cols := ["8CD0DE", "B4E4EC", "6FBFD2", "D8F2F5"]) -> void:
	rich = true
	far_light = true
	shade_lift = 0.6
	shore_boulders = false
	river_rocks = false
	_ready_kit(seed_)
	_rich_land()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
		_moving_water(stones, -9.0, near_z - 2.0, glints, drifts, cols)
	_stream_stones(stones)


# ---------------------------------------------------------------- ground

## The world x at which the bank's top stands, and the points further out that
## the ground must not cut across: [x, columns up to it from the one before].
## For a place with a crag, its foot too (with `wall`: straight up from there).
func _breaks(side: float, z: float) -> Array:
	var rim := _rim_x(side, z)
	return [[rim + side * 0.95, 8], [side * maxf(FINE_TO, absf(rim) + 2.0), 22], [side * SHOULDER_TO, 4]]


## Where the bank's top stands.
func _rim_x(side: float, z: float) -> float:
	return side * half if absf(z) < 0.63 else _world_x(side * edge(side, z), z)


func _world_x(d: float, z: float) -> float:
	var t := maxf(0.0, -BEND_FROM - z)
	var slope := 2.0 * bend * t
	return centre(z) + d * sqrt(1.0 + slope * slope)


## Courses of rock down a bank, and down a place's own cliff.
const BANK_ROWS := 8
var bank_rows := BANK_ROWS


## The ground, rows along the river and columns counted from the bank's top,
## so the banks follow the river and every steep face is cut into pieces about
## as wide as they are tall.
func _rich_land() -> void:
	var zs := []
	var z := z_start
	while z < near_z:
		zs.append(z)
		z += 0.34 if z < -12.0 else (0.22 if z < -4.0 else 0.19)
	for e in [-0.62, -0.5, 0.5, 0.62]:
		zs = zs.filter(func(q): return absf(q - e) > 0.07)
		zs.append(e)
	zs.sort()
	var shade := RandomNumberGenerator.new()
	shade.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var grid := []
		for j in zs.size():
			grid.append(_land_row(side, zs[j], j > 0 and j < zs.size() - 1 and absf(zs[j]) > 0.65, shade))
		for j in zs.size() - 1:
			for i in (grid[j] as Array).size() - 1:
				var a: Vector3 = grid[j][i]
				var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]
				var d: Vector3 = grid[j + 1][i]
				# Whole rows can run on one another where a cliff ends.
				if (i + j) % 2 == 0:
					_land_face(st, a, b, c, side, shade)
					_land_face(st, a, c, d, side, shade)
				else:
					_land_face(st, a, b, d, side, shade)
					_land_face(st, b, c, d, side, shade)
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


func _land_row(side: float, z: float, loose: bool, shade: RandomNumberGenerator) -> Array:
	var row := []
	var rim := _rim_x(side, z)
	var top := h(rim, z)
	var low := water_y - 0.12
	# The bank, from under the water up to its top.
	for k in bank_rows:
		var t := float(k) / bank_rows
		if loose and k > 0:
			t += shade.randf_range(-0.28, 0.28) / bank_rows
		var y := lerpf(low, top, t)
		var x: float = _x_at(side, rim, 1.1, y, z)
		row.append(_rough(Vector3(x, y, z), side, k, z, loose, shade))
	row.append(Vector3(rim, top, z))
	# Out over the land.
	var from := rim
	for b: Array in _breaks(side, z):
		if b.size() > 2:
			# Straight up here: a wall of rock b[2] high at b[0].
			var foot: float = b[0]
			_span(row, from, foot, b[1], z, loose, shade)
			var y0: float = h(foot + (0.004 * -side), z)
			var y1: float = h(foot + 0.006 * side, z)
			for k in int(b[2]):
				var t = float(k + 1) / b[2]
				var q := Vector3(foot + 0.006 * side, lerpf(y0, y1, t), z)
				if loose and t < 1.0:
					q.y += shade.randf_range(-0.25, 0.25) / b[2] * (y1 - y0)
				row.append(q if t == 1.0 else _rough(q, side, k + 1, z, loose, shade))
			from = foot + 0.006 * side
		else:
			_span(row, from, b[0], b[1], z, loose, shade)
			from = b[0]
	return row


## `n` points from x0 (not itself) to x1, evenly along the ground as it climbs.
func _span(row: Array, x0: float, x1: float, n: int, z: float, loose: bool, shade: RandomNumberGenerator) -> void:
	var steps := n * 5
	var far := []
	var sum := 0.0
	var py := h(x0, z)
	for k in steps:
		var x := lerpf(x0, x1, float(k + 1) / steps)
		var y := h(x, z)
		# Level ground counts less the further out it is.
		sum += Vector2((x1 - x0) / steps * (1.35 - 0.7 * float(k) / steps), y - py).length()
		far.append(sum)
		py = y
	for i in n:
		var want := sum * (i + 1.0) / n
		if loose and i < n - 1:
			want += sum / n * shade.randf_range(-0.22, 0.22)
		var k := 0
		while k < steps - 1 and far[k] < want:
			k += 1
		var before: float = far[k - 1] if k > 0 else 0.0
		var u: float = (k + clampf((want - before) / maxf(far[k] - before, 1e-6), 0.0, 1.0)) / steps
		var x := lerpf(x0, x1, u)
		var zz := z + (shade.randf_range(-0.05, 0.05) if loose and i < n - 1 else 0.0)
		row.append(Vector3(x, h(x, zz), zz))


## The x where the bank stands at height y, between its top at `rim` and
## `reach` further into the river.
func _x_at(side: float, rim: float, reach: float, y: float, z: float) -> float:
	var a := rim - side * reach
	var b := rim
	for k in 18:
		var mid := (a + b) / 2.0
		if h(mid, z) < y:
			a = mid
		else:
			b = mid
	return b


## Broken rock: courses that stand out and step back, each block a little its
## own. By the bridge only ever back into the bank (the simulation's edge).
func _rough(p: Vector3, side: float, k: int, z: float, loose: bool, shade: RandomNumberGenerator) -> Vector3:
	var deep := _rock_depth(side, p)
	var by := smoothstep(0.65, 1.3, absf(z))
	var blocks := noise.get_noise_2d(z * 3.4 + side * 31.0, p.y * 4.6 + 17.0) * 1.7
	var out := deep * (blocks + (0.35 if k % 2 == 0 else -0.35))
	out = lerpf(-absf(out) * 0.45, out, by)
	var q: Vector3 = p + Vector3(-side * out, 0, 0)
	if loose:
		q.z += shade.randf_range(-0.05, 0.05)
	return q


## How far the rock of a steep face stands out and in.
func _rock_depth(_side: float, _p: Vector3) -> float:
	return 0.1


func _land_face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, side: float, shade: RandomNumberGenerator) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	# The way the grid runs says which side is out, however broken the rock.
	n = n.normalized() * -side
	var mid := (a + b + c) / 3.0
	var col := _face_colour(mid, n)
	var k := 1.0 + shade.randf_range(-0.05, 0.05)
	if shade_lift > 0.0:
		# Less for a pale one, which would lose its shades.
		k *= 1.0 + shade_lift * 1.9 * (1.0 - maxf(col.r, maxf(col.g, col.b))) * smoothstep(0.8, 0.5, n.y) * smoothstep(0.2, -0.2, n.dot(-sun_dir.normalized()))
	col = Color(col.r * k, col.g * k, col.b * k)
	# Light from the open sky reaches a steep face too: it is lit as if turned
	# a little upward, so a bank in the shade keeps its colours.
	var lit := (n + Vector3.UP * 0.55 * smoothstep(0.75, 0.3, n.y)).normalized()
	for v in ([a, c, b] if (b - a).cross(c - a).dot(n) > 0.0 else [a, b, c]):
		st.set_normal(lit)
		st.set_color(col)
		st.add_vertex(v)


## The colour of a steep face: two shades of its earth or rock in patches, a
## third stone showing here and there, grass hanging over its lip, dark where
## the water wets it; green again further up the valley.
func _bank_face(c: Color, mid: Vector3, n: Vector3, light: Color, dark: Color, odd: Color, green: Color, odd_share := 0.85) -> Color:
	if mid.y < water_y + 0.03:
		return dark.lerp(Color("7F8A80"), 0.6)
	var steep := smoothstep(0.78, 0.6, n.y) * (1.0 - bank_green * smoothstep(-2.8, -5.2, mid.z))
	if steep <= 0.0:
		return c
	var lip := h(_rim_x(signf(_rx(mid.x, mid.z)), mid.z), mid.z)
	var k := noise.get_noise_2d(mid.x * 4.0 + mid.z * 4.0, mid.y * 7.0)
	var face := light.lerp(dark, clampf(0.5 + 1.8 * k, 0.0, 1.0))
	face = face.lerp(odd, smoothstep(0.22, 0.4, noise.get_noise_2d(mid.z * 6.0 + 70.0, mid.y * 8.0)) * odd_share)
	face = face.lerp(green, smoothstep(lip - 0.2, lip - 0.06, mid.y + 0.12 * k) * 0.85)
	return c.lerp(face, steep)


# ---------------------------------------------------------------- plants

## Makes everything that was planted since the last time.
func grow() -> void:
	if not rich:
		return
	kit.start()
	for q: Array in _big:
		callv(q[0], q.slice(1))
	kit.done(true).cast_shadow = kit.SHADOW
	kit.plants(true)
	for q: Array in _small:
		callv(q[0], q.slice(1))
	kit.plants_done()
	_big = []
	_small = []


## A heap of leaves: an uneven faceted lump, light on top, with sprays of
## leaves standing out of it so its outline is not a ball's.
func _heap(c: Vector3, size: Vector3, col: Color, sprays := 9, sides := 7) -> void:
	var r: RandomNumberGenerator = kit.rng
	var turn := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.25, 0.25))
	kit.lump(size, Transform3D(turn, c), col, sides, 4, func(_r, mid: Vector3): return kit.tint(col, 0.8 + 0.42 * (mid.y + 0.5)))
	for k in sprays * 2:
		var a := TAU * (k * 0.5 + r.randf_range(0.0, 0.8)) / sprays
		var up := r.randf_range(-0.35, 0.95)
		var d := Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - up * up)), up, sin(a) * sqrt(maxf(0.0, 1.0 - up * up)))
		var q := c + d * size * 0.44
		var s := d.cross(Vector3.UP)
		s = (s if s.length() > 0.1 else Vector3.RIGHT).normalized()
		var l := (size.x + size.y) * r.randf_range(0.075, 0.12)
		# Lying against the heap more than standing out of it.
		var along: Vector3 = (s * r.randf_range(-0.9, 0.9) + d.cross(s) * r.randf_range(-0.5, 0.9)).normalized()
		var cc: Color = kit.tint(col, 0.92 + 0.3 * maxf(up, 0.0) + r.randf_range(-0.05, 0.08))
		var w := along.cross(d).normalized() * l * 0.5
		kit.two(q - w, q + w, q + (d * 0.75 + along * 0.8) * l, cc)


## A trunk with boughs to the places where its crown's heaps hang.
func _limbs_to(p: Vector3, r: float, fork: Vector3, tips: Array, key: Color) -> void:
	kit.tube([p - Vector3(0, 0.03, 0), p.lerp(fork, 0.5) + Vector3(r * 0.4, 0, 0), fork], [r * 1.35, r * 0.95, r * 0.8], Transform3D.IDENTITY, [key, kit.tint(key, 0.93)], 6)
	for t: Vector3 in tips:
		kit.tube([fork, t], [r * 0.55, r * 0.3], Transform3D.IDENTITY, [kit.tint(key, 0.96)], 4)


func _tree_r(p: Vector3, s: float, cols: Array, bark: String, tall := 1.0) -> void:
	var r: RandomNumberGenerator = kit.rng
	var lean := Vector3(r.randf_range(-0.04, 0.04), 0, r.randf_range(-0.03, 0.03)) * s
	var fork := p + lean + Vector3(0, 0.34 * s * tall, 0)
	var a0 := r.randf() * TAU
	var tips := []
	for k in 4:
		var a := a0 + TAU * k / 4.0 + r.randf_range(-0.3, 0.3)
		tips.append(fork + Vector3(cos(a) * 0.17, r.randf_range(0.08, 0.2) * tall, sin(a) * 0.15) * s)
	_limbs_to(p, 0.034 * s, fork, tips, Color(bark))
	if far_light and p.z < -8.5:
		for t: Vector3 in tips:
			_heap(t + Vector3(0, 0.05 * s, 0), Vector3(0.36, 0.28, 0.33) * s, kit.pick(cols), 3, 6)
		_heap(fork + Vector3(0.01, 0.34 * tall, 0) * s, Vector3(0.36, 0.36, 0.34) * s, kit.pick(cols), 4, 6)
		return
	for t: Vector3 in tips:
		_heap(t + Vector3(0, 0.05 * s, 0), Vector3(r.randf_range(0.3, 0.37), r.randf_range(0.23, 0.29), r.randf_range(0.28, 0.34)) * s, kit.pick(cols), 8)
	_heap(fork + Vector3(0.01, 0.3 * tall, 0) * s, Vector3(0.36, 0.32, 0.34) * s, kit.pick(cols), 10)
	_heap(fork + Vector3(-0.03, 0.46 * tall, 0.02) * s, Vector3(0.22, 0.2, 0.22) * s, kit.pick(cols), 7, 6)


func _birch_r(p: Vector3, s: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	var bark := Color("F0EEE6")
	var top := p + Vector3(r.randf_range(-0.05, 0.05), 0.82, 0.0) * s
	kit.tube([p - Vector3(0, 0.03, 0), p.lerp(top, 0.45) + Vector3(0.02 * s, 0, 0), top], [0.03 * s, 0.022 * s, 0.01 * s], Transform3D.IDENTITY, [bark, kit.tint(bark, 0.94)], 6)
	for k in 5:
		var q := p.lerp(top, 0.1 + 0.1 * k) + Vector3(0.009 * k * s * 0.4, 0, 0.0)
		kit.lump(Vector3(0.058 - 0.004 * k, 0.018, 0.058 - 0.004 * k) * s, kit.at(q, r.randf() * TAU), Color("3F3A38"), 5, 3)
	for k in 7:
		var a := k * 2.4 + r.randf() * 0.5
		var t := 0.5 + 0.075 * k
		var q := p.lerp(top, t) + Vector3(cos(a), 0, sin(a)) * s * 0.15 * (1.25 - 0.9 * (t - 0.4))
		_heap(q, Vector3(0.22, 0.2, 0.2) * s * (1.25 - 0.5 * (t - 0.5)), kit.pick(["93C05A", "86B552", "A0C766"]), 7, 6)


## A Scots pine: a bare, leaning red trunk and flat clouds of dark needles.
func _scots_r(p: Vector3, s: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	var lean := r.randf_range(-0.12, 0.12) * s
	var mid := p + Vector3(lean * 0.3, 0.34 * s, 0)
	var top := p + Vector3(lean, 0.72 * s, 0)
	kit.tube([p - Vector3(0, 0.03, 0), mid, top], [0.034 * s, 0.026 * s, 0.014 * s], Transform3D.IDENTITY, [Color("8A6250"), Color("C07A4E")], 6)
	var a0 := r.randf() * TAU
	for k in 5:
		var a := a0 + k * 2.4
		var from := mid.lerp(top, 0.25 + 0.17 * k)
		var tip := from + Vector3(cos(a) * (0.26 - 0.035 * k), 0.07, sin(a) * (0.22 - 0.03 * k)) * s
		kit.tube([from, tip], [0.012 * s, 0.007 * s], Transform3D.IDENTITY, [Color("B5744C")], 4)
		_heap(tip + Vector3(0, 0.02 * s, 0), Vector3(0.32 - 0.025 * k, 0.12, 0.27 - 0.02 * k) * s, kit.pick(["4B8258", "3F7650", "578F5E"]), 9)
	_heap(top + Vector3(0, 0.03 * s, 0), Vector3(0.26, 0.14, 0.24) * s, Color("5E9663"), 8)


## A fir: tiers of drooping boughs, each a ring of pointed sprays.
func _fir_r(p: Vector3, s: float, cols := ["3F8A62", "37805A", "4A9468"]) -> void:
	var r: RandomNumberGenerator = kit.rng
	kit.tube([p - Vector3(0, 0.03, 0), p + Vector3(0, 0.82 * s, 0)], [0.032 * s, 0.008 * s], Transform3D.IDENTITY, [Color("7A5B42")], 5)
	for j in 5:
		var y := (0.2 + 0.135 * j) * s
		var rad := (0.26 - 0.043 * j) * s
		var c: Color = kit.pick(cols)
		var apex := p + Vector3(0, y + 0.2 * s, 0)
		var n := 9 - j
		var a0 := r.randf() * TAU
		for k in n:
			var a := a0 + TAU * k / n
			var b := a0 + TAU * (k + 1) / n
			var am := (a + b) / 2.0
			var rim := rad * r.randf_range(0.9, 1.12)
			var e0 := p + Vector3(cos(a) * rad * 0.72, y + 0.045 * s, sin(a) * rad * 0.72)
			var e1 := p + Vector3(cos(b) * rad * 0.72, y + 0.045 * s, sin(b) * rad * 0.72)
			var tip := p + Vector3(cos(am) * rim, y - 0.02 * s, sin(am) * rim)
			var nn := (Vector3(cos(am), 0.7, sin(am))).normalized()
			kit.tri3(apex, e0, e1, nn, kit.tint(c, r.randf_range(0.95, 1.12)))
			kit.tri3(e0, tip, e1, nn, kit.tint(c, r.randf_range(0.86, 0.98)))
			kit.tri3(e0, e1, p + Vector3(0, y + 0.06 * s, 0), Vector3.DOWN, kit.tint(c, 0.6))


func _rowan_r(p: Vector3, s: float) -> void:
	_tree_r(p, s * 0.72, ["6FA84A", "7DB352", "62993F"], "7E7264", 1.1)
	var r: RandomNumberGenerator = kit.rng
	for k in 9:
		var a := k * 2.4
		kit.lump(Vector3(0.045, 0.034, 0.045) * s, kit.at(p + Vector3(cos(a) * 0.2, r.randf_range(0.36, 0.52), sin(a) * 0.19) * s), Color("E2522F"), 5, 3)


func _bush_r(p: Vector3, s: float, bloom := "", cols: Array = R_LEAF, blooms := 12) -> void:
	var r: RandomNumberGenerator = kit.rng
	var a0 := r.randf() * TAU
	for k in 4:
		var a := a0 + k * TAU / 3.0
		var out := 0.0 if k == 0 else 0.11
		_heap(p + Vector3(cos(a) * out, 0.09 if k == 0 else 0.055, sin(a) * out) * s, Vector3(0.22, 0.2, 0.21) * s * (1.0 if k == 0 else r.randf_range(0.66, 0.85)), kit.pick(cols), 8, 6)
	if bloom != "":
		for k in blooms:
			var a := k * 2.4
			var u := r.randf_range(0.3, 1.0)
			kit.lump(Vector3.ONE * 0.03 * s, kit.at(p + Vector3(cos(a) * 0.17 * u, 0.2 - 0.1 * u, sin(a) * 0.17 * u) * s), Color(bloom), 4, 2)


## A rock of flat faces, mossy on top, dark to the wet line.
func _stone_r(p: Vector3, size: Vector3, moss := 0.4, wet := -INF, cols: Array = []) -> void:
	var r: RandomNumberGenerator = kit.rng
	var c: Color = kit.pick(cols if cols else (rock_cols if rock_cols else R_ROCK))
	var turn := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.25, 0.25))
	kit.lump(size, Transform3D(turn, p), c, 6, 4, func(_r, mid: Vector3):
		if p.y + mid.y * size.y < wet:
			return c.darkened(0.28)
		if mid.y > 0.5 - moss * 0.6:
			return Color(moss_key).lerp(c, 0.2)
		return c)


func _rocks_r(p: Vector3, s: float, moss := 0.35) -> void:
	var r: RandomNumberGenerator = kit.rng
	_stone_r(p + Vector3(0, 0.02, 0) * s, Vector3(0.3, 0.2, 0.24) * s, moss)
	for k in 3:
		var a := r.randf() * TAU
		_stone_r(p + Vector3(cos(a) * 0.19, 0.0, sin(a) * 0.15) * s, Vector3(0.15, 0.1, 0.12) * s * r.randf_range(0.7, 1.2), moss)


## Wild flowers: stems out of a tuft of leaves, each with an open flower.
func _flowers_r(p: Vector3, s: float, key := "") -> void:
	var r: RandomNumberGenerator = kit.rng
	var col: Color = Color(key) if key != "" else kit.pick(R_PETALS)
	kit.tuft(p, 1.0 * s, kit.pick(R_LEAF))
	for k in 7:
		var f := p + Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.09, 0.09)) * s
		var top := f + Vector3(r.randf_range(-0.015, 0.015), r.randf_range(0.05, 0.1), r.randf_range(-0.01, 0.02)) * s
		kit.two(f - Vector3(0.004, 0, 0), f + Vector3(0.004, 0, 0), top, Color("6FA04A"))
		if k % 2 == 0:
			kit.two(f, f + Vector3(0.03, 0.02, 0.012) * s, f + Vector3(0.012, 0.045, 0.01) * s, Color("6DAA4A"))
		for j in 5:
			var a := TAU * j / 5.0 + k
			# Turned to the sun and the view.
			var d0 := Vector3(cos(a), sin(a) * 0.62, -sin(a) * 0.78) * 0.027 * s
			var d1 := Vector3(cos(a + 0.95), sin(a + 0.95) * 0.62, -sin(a + 0.95) * 0.78) * 0.027 * s
			kit.two(top, top + d0, top + d1, kit.tint(col, 0.94 + 0.08 * (j % 2)))
		kit.two(top + Vector3(-0.009, -0.002, 0.007) * s, top + Vector3(0.009, -0.002, 0.007) * s, top + Vector3(0, 0.012, 0.002) * s, Color("F2C230"))


## Long grass: a clump of blades bending over.
func _grass_r(p: Vector3, s: float, col: Color) -> void:
	var r: RandomNumberGenerator = kit.rng
	for k in 6:
		var a := k * 1.05 + r.randf()
		var d: Vector3 = kit.dir_of(a)
		var w := Vector3(-d.z, 0, d.x) * 0.008 * s
		var q := p + d * 0.02 * s
		var knee := q + d * 0.02 * s + Vector3(0, r.randf_range(0.05, 0.075) * s, 0)
		var c: Color = kit.tint(col, r.randf_range(0.86, 1.14))
		kit.two(q - w, q + w, knee, c)
		kit.two(knee - w * 0.9, knee + w * 0.9, knee + d * 0.03 * s + Vector3(0, r.randf_range(0.015, 0.04) * s, 0), kit.tint(c, 1.08))


func _fern_r(p: Vector3, s: float, col: Color) -> void:
	kit.fern_at(p, s, col, 7)


## Reeds and bulrushes: bent blades with a few brown heads.
func _reeds_r(p: Vector3, s: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	for k in 9:
		var a := r.randf() * TAU
		var d: Vector3 = kit.dir_of(a)
		var q := p + d * r.randf_range(0.0, 0.07) * s
		var l := r.randf_range(0.17, 0.3) * s
		var knee := q + d * 0.015 * s + Vector3(0, l * 0.7, 0)
		var tip := knee + d * r.randf_range(0.02, 0.06) * s + Vector3(0, l * 0.3, 0)
		var c: Color = kit.pick(["7FB04A", "6E9F42", "92BC5A"])
		var w := Vector3(0.008, 0, 0.002) * s
		kit.two(q - w, q + w, knee + w * 0.7, c)
		kit.two(q - w, knee + w * 0.7, knee - w * 0.7, c)
		kit.two(knee - w * 0.7, knee + w * 0.7, tip, kit.tint(c, 1.1))
		if k % 3 == 0:
			kit.tube([q, q + Vector3(0.006, l, 0)], [0.0045 * s, 0.0035 * s], Transform3D.IDENTITY, [Color("8FAA58")], 3)
			kit.lump(Vector3(0.026, 0.075, 0.026) * s, kit.at(q + Vector3(0.006, l, 0)), Color("8A5A36"), 5, 3)


## A poplar: a tall narrow column of leaves.
func _poplar_r(p: Vector3, s: float, cols := ["5C9B42", "6BAB4C", "4F8F3C"]) -> void:
	var r: RandomNumberGenerator = kit.rng
	kit.tube([p - Vector3(0, 0.03, 0), p + Vector3(0, 0.95 * s, 0)], [0.032 * s, 0.012 * s], Transform3D.IDENTITY, [Color("7A5B42")], 5)
	for k in 7:
		var t := k / 6.0
		var w := 0.24 * sin(PI * (0.2 + 0.66 * t))
		var a := k * 2.4
		_heap(p + Vector3(cos(a) * 0.03, 0.26 + 0.92 * t, sin(a) * 0.03) * s, Vector3(w, 0.27, w) * s * r.randf_range(0.95, 1.1), kit.pick(cols), 5, 6)


## A weeping willow: a low crown and long curtains of hanging leaves.
func _willow_r(p: Vector3, s: float, cols := ["A3C66E", "93BA60", "B2D07A"]) -> void:
	var r: RandomNumberGenerator = kit.rng
	var fork := p + Vector3(0.02, 0.36, 0.0) * s
	var tips := []
	for k in 4:
		var a := k * TAU / 4.0 + 0.5
		tips.append(fork + Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17) * s)
	_limbs_to(p, 0.042 * s, fork, tips, Color("7C6850"))
	for t: Vector3 in tips:
		_heap(t, Vector3(0.32, 0.22, 0.32) * s, kit.pick(cols), 5, 6)
	_heap(fork + Vector3(0, 0.31 * s, 0), Vector3(0.36, 0.24, 0.36) * s, kit.pick(cols), 7)
	for k in 34:
		var a := TAU * k / 34.0 * 2.0 + r.randf_range(-0.1, 0.1)
		var rad := (0.33 if k % 2 == 0 else 0.22) * r.randf_range(0.9, 1.1)
		var d: Vector3 = kit.dir_of(a)
		var top := p + (d * rad * 0.82 + Vector3(0, r.randf_range(0.55, 0.64), 0)) * s
		var knee := p + (d * rad * 1.12 + Vector3(0, 0.4, 0)) * s
		var tip := p + (d * rad * 1.08 + Vector3(0, r.randf_range(0.07, 0.2), 0)) * s
		var w := Vector3(-d.z, 0, d.x) * 0.055 * s
		var c: Color = kit.tint(kit.pick(cols), r.randf_range(0.9, 1.08))
		kit.two(top, knee - w, knee + w, c)
		kit.two(knee - w, knee + w, tip, kit.tint(c, 0.93))


## An oak: a stout trunk and a wide crown.
func _oak_r(p: Vector3, s: float, cols := ["4E9440", "5C9E46", "43863A"]) -> void:
	_tree_r(p, s * 1.32, cols, "6E5A48", 0.72)


## A small fruit tree: three heaps on a short trunk, and its fruit.
func _fruit_r(p: Vector3, s: float, cols: Array, fruit: Array, n := 8) -> void:
	var r: RandomNumberGenerator = kit.rng
	var fork := p + Vector3(0, 0.26 * s, 0)
	var a0 := r.randf() * TAU
	var tips := []
	for k in 3:
		var a := a0 + k * TAU / 3.0
		tips.append(fork + Vector3(cos(a) * 0.16, 0.17, sin(a) * 0.16) * s)
	_limbs_to(p, 0.034 * s, fork, tips, Color("75563E"))
	for t: Vector3 in tips:
		_heap(t, Vector3(0.36, 0.29, 0.36) * s, kit.pick(cols), 6, 6)
	_heap(fork + Vector3(0, 0.31 * s, 0), Vector3(0.36, 0.28, 0.34) * s, kit.pick(cols), 6, 6)
	for k in n:
		# On a heap's outer side.
		var a := a0 + (k % 3) * TAU / 3.0 + r.randf_range(-0.9, 0.9)
		var up := r.randf_range(-0.5, 0.5)
		var d := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		kit.lump(Vector3.ONE * 0.05 * s, kit.at(tips[k % 3] + d * Vector3(0.175, 0.14, 0.175) * s), kit.pick(fruit), 5, 3)


## A tree in blossom, a few green leaves through it.
func _blossom_r(p: Vector3, s: float, pink: bool) -> void:
	var r: RandomNumberGenerator = kit.rng
	var cols := ["F4BFD0", "F8D2DE", "EBA9BE"] if pink else ["FAF5F0", "F3EBE6", "FFFDFA"]
	_tree_r(p, s * 0.86, cols, "5E4A40", 0.9)
	for k in 10:
		var a := k * 2.4
		var q := p + Vector3(cos(a) * 0.27, r.randf_range(0.36, 0.66), sin(a) * 0.26) * s * 0.9
		kit.lump(Vector3(0.1, 0.06, 0.09) * s, kit.at(q, a), kit.pick(["7DB850", "8CC258"]), 5, 3)


## A hedge's next length, from a to b on the ground: clipped sides, a rounded
## top, uneven, with shoots standing out of it. Lengths meet without a seam.
func _hedge_r(a: Vector3, b: Vector3, col: Color) -> void:
	var r: RandomNumberGenerator = kit.rng
	var d := (b - a).normalized()
	var s := Vector3(-d.z, 0, d.x).normalized()
	var ring := func(p: Vector3) -> Array:
		var out := []
		for k in 6:
			var u: float = [-0.1, -0.098, -0.058, 0.058, 0.098, 0.1][k]
			var y: float = [-0.04, 0.1, 0.165, 0.165, 0.1, -0.04][k]
			var n1 := noise.get_noise_2d(p.x * 9.0 + k * 13.0, p.z * 9.0)
			var n2 := noise.get_noise_2d(p.z * 9.0 - k * 17.0, p.x * 9.0 + 40.0)
			out.append(p + s * (u * (1.0 + 0.5 * n1)) + Vector3(0, y + (0.05 * n2 if k in [1, 2, 3, 4] else 0.0), 0))
		return out
	var pa: Array = ring.call(a)
	var pb: Array = ring.call(b)
	for k in 5:
		var nn: Vector3 = [-s, (-s + Vector3.UP).normalized(), Vector3.UP, (s + Vector3.UP).normalized(), s][k]
		var c: Color = kit.tint(col, [0.86, 1.02, 1.14, 1.02, 0.86][k] * r.randf_range(0.95, 1.05))
		if r.randf() < 0.5:
			kit.tri3(pa[k], pa[k + 1], pb[k + 1], nn, c)
			kit.tri3(pa[k], pb[k + 1], pb[k], nn, kit.tint(c, 0.95))
		else:
			kit.tri3(pa[k], pa[k + 1], pb[k], nn, c)
			kit.tri3(pa[k + 1], pb[k + 1], pb[k], nn, kit.tint(c, 1.05))
	for q: Array in [[pa, -d], [pb, d]]:
		for k in range(1, 5):
			kit.tri3(q[0][0], q[0][k], q[0][k + 1], q[1], kit.tint(col, 0.9))
	for k in 4:
		var q := a.lerp(b, r.randf()) + s * r.randf_range(-0.06, 0.09) + Vector3(0, 0.145, 0)
		var w: Vector3 = kit.dir_of(r.randf() * TAU) * 0.03
		kit.two(q - w, q + w, q + Vector3(w.z, r.randf_range(0.04, 0.065), -w.x), kit.tint(col, r.randf_range(1.08, 1.25)))


## Bluebells: a tuft with nodding flowers on bent stems.
func _bluebells_r(p: Vector3, s: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	kit.tuft(p, 1.1 * s, kit.pick(R_LEAF))
	for k in 9:
		var f := p + Vector3(r.randf_range(-0.15, 0.15), 0, r.randf_range(-0.11, 0.11)) * s
		var top := f + Vector3(r.randf_range(-0.02, 0.02), r.randf_range(0.06, 0.1), 0.01) * s
		kit.two(f - Vector3(0.004, 0, 0), f + Vector3(0.004, 0, 0), top, Color("6FA04A"))
		var c: Color = kit.pick(["7474E0", "8678E8", "6A70D8"])
		for j in 3:
			var q := top + Vector3(0.014 * (j - 1), -0.012 * j, 0.008) * s
			kit.two(q + Vector3(0, 0.013, 0) * s, q + Vector3(-0.013, -0.014, 0.006) * s, q + Vector3(0.013, -0.014, 0.006) * s, kit.tint(c, 0.94 + 0.07 * j))


## A fir with snow on its boughs.
func _snowfir_r(p: Vector3, s: float) -> void:
	_fir_r(p, s, ["3F7A62", "37705A", "4A8468"])
	var r: RandomNumberGenerator = kit.rng
	for j in 5:
		var y := (0.2 + 0.135 * j) * s
		var rad := (0.26 - 0.043 * j) * s
		var apex := p + Vector3(0, y + 0.206 * s, 0)
		var n := 9 - j
		var a0 := r.randf() * TAU
		for k in n:
			if k % 4 == 3:
				continue
			var a := a0 + TAU * k / n
			var b := a0 + TAU * (k + 0.92) / n
			var t := r.randf_range(0.45, 0.8)
			var e0 := p + Vector3(cos(a) * rad * 0.76, y + 0.05 * s, sin(a) * rad * 0.76)
			var e1 := p + Vector3(cos(b) * rad * 0.76, y + 0.05 * s, sin(b) * rad * 0.76)
			var up := Vector3(0, 0.012 * s, 0)
			var nn := Vector3(cos((a + b) / 2.0), 0.9, sin((a + b) / 2.0)).normalized()
			kit.tri3(apex, apex.lerp(e0, t) + up, apex.lerp(e1, t) + up, nn, kit.tint(Color("EDF2F5"), r.randf_range(0.95, 1.02)))


## A bare winter tree: a trunk, forking boughs and twigs, snow along them.
func _bare_r(p: Vector3, s: float, bark: String) -> void:
	var r: RandomNumberGenerator = kit.rng
	var key := Color(bark)
	var fork := p + Vector3(r.randf_range(-0.03, 0.03), 0.36, 0) * s
	kit.tube([p - Vector3(0, 0.03, 0), fork, fork + Vector3(0.02, 0.36, 0.01) * s], [0.034 * s, 0.024 * s, 0.006 * s], Transform3D.IDENTITY, [key, kit.tint(key, 0.93)], 6)
	for k in 6:
		var a := k * 2.4 + r.randf() * 0.4
		var d: Vector3 = kit.dir_of(a)
		var from := fork + Vector3(0.003 * k, 0.045 * k - 0.04, 0) * s
		var tip := from + (d * r.randf_range(0.18, 0.25) + Vector3(0, r.randf_range(0.14, 0.22), 0)) * s * (1.0 - 0.07 * k)
		kit.tube([from, tip], [0.013 * s, 0.006 * s], Transform3D.IDENTITY, [kit.tint(key, 0.96)], 4)
		for j in 4:
			var q := from.lerp(tip, 0.45 + 0.18 * j)
			var e: Vector3 = kit.dir_of(a + (0.9 if j % 2 else -0.9))
			var w := Vector3(0.005, 0, 0.003) * s
			kit.two(q - w, q + w, q + (e * 0.1 + Vector3(0, 0.1, 0)) * s, kit.tint(key, 1.05))
		var side := Vector3(-d.z, 0, d.x) * 0.009 * s
		kit.two(from + Vector3(0, 0.014, 0) * s - side, from + Vector3(0, 0.014, 0) * s + side, tip + Vector3(0, 0.01, 0) * s, Color("F2F5F7"))


## Holly: dark glossy leaves, red berries, a dusting of snow.
func _holly_r(p: Vector3, s: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	var a0 := r.randf() * TAU
	for k in 4:
		var a := a0 + k * TAU / 3.0
		var c := p + Vector3(cos(a) * (0.1 if k else 0.0), 0.07 if k else 0.15, sin(a) * (0.1 if k else 0.0)) * s
		var size := Vector3(0.21, 0.19, 0.2) * s * r.randf_range(0.85, 1.05)
		_heap(c, size, kit.pick(["41754A", "4C8354", "386B42"]), 9, 6)
		for j in 3:
			var b := a + (j - 1) * 0.9 + (j * 2.1 if k == 0 else 0.0)
			kit.lump(Vector3.ONE * 0.026 * s, kit.at(c + Vector3(cos(b) * size.x * 0.48, size.y * r.randf_range(0.0, 0.25), sin(b) * size.z * 0.48)), Color("D8382C"), 4, 3)
		if k % 2 == 0:
			kit.lump(Vector3(size.x * 0.6, 0.035 * s, size.z * 0.6), kit.at(c + Vector3(0, size.y * 0.47, 0), r.randf()), Color("F2F5F7"), 6, 3)


## Grass in a hard frost: pale blades, a little snow at their feet.
func _frost_r(p: Vector3, s: float) -> void:
	_grass_r(p, s, kit.pick(["B9C8A2", "CBD8C4", "A6B98E"]))
	if kit.rng.randf() < 0.5:
		kit.lump(Vector3(0.1, 0.028, 0.08) * s, kit.at(p + Vector3(0.02, 0.008, 0.02) * s, kit.rng.randf() * TAU), Color("F2F5F7"), 6, 3)


func tree(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_tree_r", p, s, leaf_cols if leaf_cols else R_LEAF, R_TRUNK[rng.randi() % 3]])
	else:
		super(p, s)


func pine(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_fir_r", p, s])
	else:
		super(p, s)


func birch(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_birch_r", p, s])
	else:
		super(p, s)


func bush(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_bush_r", p, s, ["", "", "F6D451", "F4F1E6"][rng.randi() % 4], leaf_cols if leaf_cols else R_LEAF])
	else:
		super(p, s)


func rock(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_rocks_r", p, s])
	else:
		super(p, s)


func boulder(p: Vector3, s: float, key := "A6A9A6") -> void:
	if rich:
		_big.append(["_stone_r", p, Vector3(s * 1.1, s * 0.75, s * 0.9), 0.35, water_y + 0.04])
	else:
		super(p, s, key)


func flowers(p: Vector3, s: float) -> void:
	if rich:
		_small.append(["_flowers_r", p, s, _petal()])
	else:
		super(p, s)


func reeds(p: Vector3, s: float) -> void:
	if rich:
		_small.append(["_reeds_r", p, s])
	else:
		super(p, s)


## Long grass, ferns and flowers all over the ground in the picture, thickest
## near the bridge. `fern_share(x, z)`: how much of it is bracken there.
func _cover_r(count: int, z0: float, z1: float, lo := 0.8, hi := 1.35) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var z := z1 + (z0 - z1) * pow(rng.randf(), 1.25)
		var x := rng.randf_range(-1.0, 1.0) * (half + 2.2 + absf(z) * 0.5)
		var d := _rx(x, z)
		if absf(z) < 0.5 or absf(d) < edge(d, z) + 0.06:
			continue
		if absf(z) < 0.95 and absf(x) > half and absf(x) < half + 0.4:
			continue
		if not _may_cover(x, z):
			continue
		var p := g(x, z) - Vector3(0, 0.008, 0)
		# Not on a cliff.
		if absf(h(x + 0.06, z) - h(x - 0.06, z)) > 0.14:
			continue
		var s := rng.randf_range(lo, hi)
		_plant_cover(p, s * (0.7 if absf(z) < 0.9 else 1.0))
		placed += 1


func _may_cover(x: float, z: float) -> bool:
	for q in keep_out:
		if Vector2(x - q[0], z - q[1]).length() < q[2] * 0.85:
			return false
	return true


func _petal() -> String:
	return petals[rng.randi() % petals.size()] if petals else ""


func _plant_cover(p: Vector3, s: float) -> void:
	var cols: Array = cover_cols if cover_cols else ["7DB548", "8FC257", "6FA843", "A5CB62"]
	var k := rng.randf()
	if k < fern_share:
		_small.append(["_fern_r", p, s * 0.85, Color(cols[rng.randi() % cols.size()])])
	elif k < 1.0 - flower_share:
		_small.append(["_grass_r", p, s, Color(cols[rng.randi() % cols.size()])])
	else:
		_small.append(["_flowers_r", p, s * 0.8, _petal()])


# ---------------------------------------------------------------- water

## Stones all along both edges of the water, reeds between them.
func _edge_stones(z0: float, z1: float, lo := 0.13, hi := 0.3, every := 0.24, sides := [-1.0, 1.0]) -> void:
	for side: float in sides:
		var z := z0
		while z < z1:
			if absf(z) > 0.72:
				var s := rng.randf_range(lo, hi)
				var x := water_edge(side, z) + side * rng.randf_range(-0.04, 0.08)
				_big.append(["_stone_r", Vector3(x, water_y + 0.02, z), Vector3(s * 1.25, s * 0.95, s), rng.randf_range(0.1, 0.5), water_y + 0.05])
			z += rng.randf_range(0.7, 1.4) * every


## Stones standing in the stream: [share of the half width, z, size].
func _stream_stones(list: Array) -> void:
	for q: Array in list:
		_big.append(["_stone_r", Vector3(centre(q[1]) + q[0] * half, water_y, q[1]), Vector3(q[2] * 1.4, q[2] * 0.8, q[2]), 0.45, water_y + 0.04])


## The water's glints, the bits of foam that drift down it, and the white
## water round the stones standing in it.
func _moving_water(stones: Array, z0 := -9.0, z1 := 3.4, glints := 120, drifts := 60,
		cols := ["8CD0DE", "B4E4EC", "6FBFD2", "D8F2F5"]) -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 9
	var still := []
	var bits := []
	var wide := func(z: float) -> float: return absf(water_edge(1.0, z) - water_edge(-1.0, z)) / 2.0
	for k in glints:
		var z := lerpf(z0, z1, rw.randf())
		var mid := (water_edge(1.0, z) + water_edge(-1.0, z)) / 2.0
		var x: float = mid + rw.randf_range(-0.88, 0.88) * wide.call(z)
		var l := rw.randf_range(0.12, 0.4)
		var d := rw.randf_range(0.008, 0.02)
		var y := water_y + 0.006
		var col := Color(cols[rw.randi() % cols.size()])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x, y, z - d), Vector3(x + l * 0.5, y, z), col])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x + l * 0.5, y, z), Vector3(x, y, z + d), col])
	for k in drifts:
		var a := rw.randf_range(z0, z1 - 1.4)
		var b := a + rw.randf_range(1.0, 1.8)
		var u := rw.randf_range(-0.85, 0.85)
		var ma := (water_edge(1.0, a) + water_edge(-1.0, a)) / 2.0
		var mb := (water_edge(1.0, b) + water_edge(-1.0, b)) / 2.0
		kit.drift(bits, Vector3(ma + u * wide.call(a), water_y + 0.009, a), Vector3(mb + u * wide.call(b), water_y + 0.009, b), rw.randf_range(3.6, 6.0), rw, "E9F7FA", 0.85)
	for q: Array in stones:
		var c := Vector3(centre(q[1]) + q[0] * half, water_y + 0.011, q[1])
		var r: float = q[2] * 0.72
		for sg: float in [-1.0, 1.0]:
			for k in 4:
				var a := c + Vector3(sg * 0.02, 0, -r - 0.1)
				var b := c + Vector3(sg * (r + 0.05), 0, 0.02)
				var e := c + Vector3(sg * (r * 0.5 + 0.05), 0, r + 0.5)
				kit.drift(bits, a, b, rw.randf_range(1.0, 1.4), rw, "F6FCFD", 0.7)
				kit.drift(bits, b, e, rw.randf_range(1.5, 2.2), rw, "F6FCFD", 0.8)
	kit.run_water(still, bits)


## Water running down `path`, `w` wide: a faceted sheet in strips of blue and
## white that lies on the ground (`lift` over it), and with `fast` above 0
## white streaks that run down it over and over, that many seconds a stretch.
func _running(path: Array, w: float, cols: Array, fast := 0.0, lift := 0.02) -> void:
	_small.append(["_sheet_r", path, w, cols, lift])
	if fast <= 0.0:
		return
	var rw := RandomNumberGenerator.new()
	rw.seed = path.size()
	var bits := []
	var up := Vector3(0, 0.0005, 0)
	var still := [[path[0], path[0] + up, path[0] + Vector3(0.0005, 0, 0), Color(cols[0])]]
	for i in range(0, path.size() - 2, 2):
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 2]
		var d := (b - a).normalized()
		var s := d.cross(Vector3.UP).normalized()
		var nn := s.cross(d).normalized()
		if nn.y < 0.0:
			nn = -nn
		for k in maxi(3, int(w / 0.03)):
			var off := s * rw.randf_range(-0.45, 0.45) * w + nn * (lift + 0.014)
			var l := rw.randf_range(0.05, 0.1)
			var t := rw.randf_range(0.009, 0.018)
			bits.append([a + off, b + off, fast * rw.randf_range(0.85, 1.15), [s * -t, d * -l, s * t, d * l], (nn + Vector3(0, 1, 1.5)).normalized(), Color("FFFFFF")])
	kit.run_water(still, bits)


func _sheet_r(path: Array, w: float, cols: Array, lift: float) -> void:
	var r: RandomNumberGenerator = kit.rng
	var n := maxi(2, int(w / 0.06))
	var prev := []
	for i in path.size():
		var p: Vector3 = path[i]
		var d: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var s := d.cross(Vector3.UP).normalized()
		var nn := s.cross(d).normalized()
		if nn.y < 0.0:
			nn = -nn
		var row := []
		for k in n + 1:
			var u := float(k) / n - 0.5
			var edge_ := 1.0 + (r.randf_range(-0.12, 0.2) if k == 0 or k == n else 0.0)
			row.append(p + s * u * w * edge_ + nn * (lift * (0.1 if k == 0 or k == n else 1.0) + r.randf_range(0.0, 0.008)))
		for k in n if prev else 0:
			var c := Color(cols[(k + i / 3) % cols.size()])
			# Bright in the shade too.
			var lit := (nn + Vector3(0, 1, 1.5)).normalized()
			kit.tri3(prev[k], prev[k + 1], row[k + 1], lit, kit.tint(c, r.randf_range(0.95, 1.03)))
			kit.tri3(prev[k], row[k + 1], row[k], lit, kit.tint(c, r.randf_range(0.95, 1.03)))
		prev = row


# ---------------------------------------------------------------- further off

## A dry-stone wall along the ground through these places (x, z).
func _stone_wall(pts: Array, cols: Array, high := 0.13) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 0.24))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			_big.append(["_wall_bit", g(p.x, p.y), g(q.x, q.y), high * rng.randf_range(0.88, 1.12), Color(cols[rng.randi() % cols.size()]), Color(cols[rng.randi() % cols.size()])])


func _wall_bit(a: Vector3, b: Vector3, hh: float, c0: Color, c1: Color) -> void:
	var d := b - a
	var s := Vector3(-d.z, 0, d.x).normalized() * 0.035
	var up := Vector3(0, hh, 0)
	var mid := a.lerp(b, 0.5)
	for sg in [-1.0, 1.0]:
		var o: Vector3 = s * sg
		var nn := (o.normalized() + Vector3(0, 0.25, 0)).normalized()
		kit.tri3(a + o - up * 0.3, mid + o - up * 0.3, a + o * 0.7 + up, nn, c0)
		kit.tri3(mid + o - up * 0.3, mid + o * 0.7 + up, a + o * 0.7 + up, nn, kit.tint(c0, 1.07))
		kit.tri3(mid + o - up * 0.3, b + o - up * 0.3, b + o * 0.7 + up, nn, c1)
		kit.tri3(mid + o - up * 0.3, b + o * 0.7 + up, mid + o * 0.7 + up, nn, kit.tint(c1, 0.94))
	kit.tri3(a - s * 0.7 + up, a + s * 0.7 + up, b + s * 0.7 + up, Vector3.UP, kit.tint(c0, 1.14))
	kit.tri3(a - s * 0.7 + up, b + s * 0.7 + up, b - s * 0.7 + up, Vector3.UP, kit.tint(c1, 1.1))


## A wood far off: heaps of leaves packed together, pale with the distance.
func _far_wood(x0: float, x1: float, z0: float, z1: float, n: int, cols: Array) -> void:
	for k in n:
		var x := rng.randf_range(x0, x1)
		var z := rng.randf_range(z0, z1)
		if absf(_rx(x, z)) < edge(_rx(x, z), z) + 1.2:
			continue
		var s := rng.randf_range(0.5, 0.85)
		_big.append(["_heap", g(x, z) + Vector3(0, s * 0.25, 0), Vector3(s, s * 0.85, s), Color(cols[rng.randi() % cols.size()]), 5, 6])
