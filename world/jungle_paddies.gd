## Rice terraces, the Mountain jungle's fourth place: a hillside cut into
## hundreds of steps, as on Bali, Java or Luzon, early in the morning. The road
## crosses a stream and climbs to the right; there the hill comes down to the
## water in terraces with stone walls, and struts can stand on the edges of the
## two lowest (the scenario's `ledges`). Flooded fields shine among the green
## ones; people plant, a buffalo ploughs, ducks look for snails; thatched huts,
## coconut palms, a volcano far off in the haze.
extends "res://world/jungle_river.gd"

## The heights the hill is cut to, above the road's left end, and what grows
## there: "water" (flooded), "young" (seedlings in water), "rice", "grass".
const STEPS := [-0.8, -0.525, -0.25, 0.0, 0.25, 0.5, 0.74, 0.98, 1.22, 1.46, 1.7, 1.94, 2.18, 2.42, 2.66, 2.9]
const KIND := ["young", "rice", "water", "young", "rice", "grass", "water", "rice", "young", "rice", "water", "rice", "young", "rice", "water", "rice"]
const RICE := ["7DBB3C", "8CC747", "6FAE38", "98CF52"]
const SKY := ["7FB4BC", "8CC0C4", "74A9B4", "9CCBCB"]
const YOUNG := ["86B58E", "93C090", "7CAC88", "9DC795"]
const FIELD_WALL := ["9A9585", "8A8778", "A9A391", "7E7C6E", "97957C"]

## What was cut: [level, middle of a face] of the flooded ones near the front.
var _wet := []


func build() -> void:
	facets()
	rng.seed = 211
	unseen_out()
	noise.seed = 67
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -13.0
	out_x = 9.0
	grass_a = Color("5A9440")
	grass_b = Color("47803C")
	grass_c = Color("7BAA48")
	litter = Color("94794C")
	rock_a = Color("C6C2B0")
	rock_b = Color("ABA896")
	wet_stone = Color("6E7669")
	zones = [[-2.6, -1.35, 0.4], [2.75, -1.85, 0.6]]
	_land([-1.0])
	_terraces()
	if not no_water:
		m.callv("_water", water_args())
	_stream()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0], -8.0, 4.6)
	_right_rocks()
	_trees()
	_huts()
	_cover(120, -0.7, -6.0, 2.8)
	_cover(40, 0.72, 2.8, 2.6, 0.5, 0.85)
	_front()
	_far()
	_life()


func _stone() -> Color:
	return pick(["CBC7B6", "BAB7A5", "D5D1BF", "AFAC9C"])


func water_args() -> Array:
	return [Vector3(9.0, 0.02, 14.0), Vector3(-1.0, water_y - 0.01, -2.2), Color("4E9C8E")]


# ---------------------------------------------------------------- ground

## The stream keeps to the left; the hill begins at its right edge.
func _left(z: float) -> float:
	return -half - 0.35 * smoothstep(1.0, 6.5, -z) + 0.09 * sin(z * 1.3) * smoothstep(0.7, 1.6, absf(z))


func _right(z: float) -> float:
	var w := lerpf(2.5, 1.5, smoothstep(0.9, 5.5, -z))
	w = lerpf(w, 0.2, smoothstep(-7.2, -8.8, z))
	return _left(z) + w + 0.1 * sin(z * 2.1) * smoothstep(0.8, 1.6, absf(z))


func centre(z: float) -> float:
	return (_left(z) + _right(z)) / 2.0 if absf(z) > 0.9 else 0.0


func cw(z: float) -> float:
	return (_right(z) - _left(z)) / 2.0 if absf(z) > 0.9 else half


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	return y + 0.55 * smoothstep(-2.0, -6.0, z) * smoothstep(0.2, 2.4, _left(z) - xs)


## The hill's height before it is cut to steps.
func _hill(x: float, z: float) -> float:
	# By the bridge: the simulation's two ledges and the road's bank.
	var s := -1.4
	s = lerpf(s, STEPS[0] + 0.02, clampf((x - half + 1.0) / 0.012, 0.0, 1.0))
	s = lerpf(s, STEPS[2] + 0.02, clampf((x - half + 0.5) / 0.012, 0.0, 1.0))
	s = lerpf(s, STEPS[5] + 0.05, clampf((x - half) / 0.012, 0.0, 1.0))
	var n := noise.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + noise.get_noise_2d(x * 2.0 + 30.0, z * 2.0) * 0.12
	var a := x - _right(z)
	var y := -0.93 + 0.66 * a
	if z < 0.0:
		# It bends round the valley's end, and eases off above the road.
		y += 0.16 * maxf(0.0, -z - 1.0)
		y = minf(y, 0.62 + 0.2 * (a - 2.2) + 0.2 * maxf(0.0, -z - 0.9)) if a > 1.0 else y
		y += n * smoothstep(0.8, 2.0, -z)
		y = minf(y, 2.5 + n * 0.4)
	else:
		y = minf(y + n * 0.4 * smoothstep(0.8, 1.6, z), 0.53 - 0.2 * maxf(0.0, z - 0.7))
	# Down into the stream at its edge, whatever its height there.
	y -= 5.0 * maxf(0.0, -a - 0.02)
	return lerpf(s, y, smoothstep(0.56, 1.1, absf(z)))


func _step_of(y: float) -> int:
	var j := -1
	for k in STEPS.size():
		if y >= STEPS[k]:
			j = k
	return j


func h(xs: float, z: float) -> float:
	if xs < _right(z) - 0.1 and xs < half - 1.02:
		return super(xs, z)
	var j := _step_of(_hill(xs, z))
	return TOP + STEPS[j] - 0.006 if j >= 0 else bed_y


## On the hill wild plants grow only on the grass, not in the fields.
func _shut(x: float, z: float, room: float) -> bool:
	if x > _right(z) - 0.1:
		var lv := _step_of(_hill(x, z))
		if lv < 0 or KIND[lv] != "grass":
			return true
	return super(x, z, room)


## Behind the bridge the hill is paler and quieter, so the bridges stand out.
func _calm(c: Color, z: float) -> Color:
	return c.lerp(Color("C3D9BE"), 0.5 * smoothstep(-0.7, -1.7, z))


## Cuts the hill: each small triangle of it is sliced at every step's height,
## its parts laid flat, a wall along each slice and a low bund on the wall.
func _terraces() -> void:
	var xs := []
	var x := -2.6
	while x < 9.4:
		xs.append(x)
		x += 0.16 if x < 4.2 else 0.34
	for e in [half - 1.0, half - 0.5, half]:
		xs = xs.filter(func(q): return absf(q - e) > 0.07)
		xs.append_array([e, e + 0.012])
	xs.sort()
	var zs := []
	var z := -12.0
	while z < near_z:
		zs.append(z)
		z += 0.34 if z < -7.0 else 0.15
	var tops := []      # [level, a, b, c]
	var edges := []     # [level, a, b, uphill]
	var P := func(i: int, j: int) -> Vector3:
		return Vector3(xs[i], _hill(xs[i], zs[j]), zs[j])
	var rows := []
	for j in zs.size():
		var row := []
		for i in xs.size():
			row.append(P.call(i, j))
		rows.append(row)
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			if xs[i + 1] < _right(zs[j]) - 0.4 and xs[i + 1] < half - 1.1:
				continue
			var a: Vector3 = rows[j][i]
			var b: Vector3 = rows[j][i + 1]
			var c: Vector3 = rows[j + 1][i + 1]
			var d: Vector3 = rows[j + 1][i]
			for t in ([[a, b, c], [a, c, d]] if (i + j) % 2 == 0 else [[a, b, d], [b, c, d]]):
				_slice(t, tops, edges)
	start()
	for q: Array in tops:
		var lv: int = q[0]
		var mid: Vector3 = (q[1] + q[2] + q[3]) / 3.0
		var y: float = TOP + STEPS[lv] - 0.006
		var kind: String = KIND[lv]
		var near_road := absf(mid.z) < 0.62
		var col: Color
		match kind:
			"water", "young":
				col = pick(SKY if kind == "water" else YOUNG)
				if near_road:
					col = col.lerp(Color("8FB56A"), 0.35)
			"rice":
				col = pick(RICE)
			_:
				col = _ground_colour(Vector3(mid.x, 2.0, mid.z), Vector3.UP)
		tri3(Vector3(q[1].x, y, q[1].z), Vector3(q[2].x, y, q[2].z), Vector3(q[3].x, y, q[3].z), Vector3.UP, _calm(tint(col, rng.randf_range(0.97, 1.03)), mid.z))
	done(true).cast_shadow = SHADOW
	start()
	for q: Array in edges:
		_wall(q[0], q[1], q[2], q[3])
	done(true).cast_shadow = SHADOW
	_plant(tops)


## One triangle (its y the hill's height) into the parts between the steps.
func _slice(t: Array, tops: Array, edges: Array) -> void:
	var lo: float = minf(t[0].y, minf(t[1].y, t[2].y))
	var hi: float = maxf(t[0].y, maxf(t[1].y, t[2].y))
	var grad := Vector3.ZERO
	var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
	if nn.y < 0.0:
		nn = -nn
	if nn.y > 1e-9:
		grad = Vector3(-nn.x, 0, -nn.z).normalized()
	for lv in STEPS.size():
		var y0: float = STEPS[lv]
		var y1: float = STEPS[lv + 1] if lv + 1 < STEPS.size() else 99.0
		if hi < y0 or lo >= y1:
			continue
		var poly := _keep(_keep(t, y0, 1.0), y1, -1.0)
		for k in range(1, poly.size() - 1):
			if (poly[k] - poly[0]).cross(poly[k + 1] - poly[0]).length() > 1e-7:
				tops.append([lv, poly[0], poly[k], poly[k + 1]])
		if lo < y0 and hi >= y0:
			var cut := []
			for k in 3:
				var a: Vector3 = t[k]
				var b: Vector3 = t[(k + 1) % 3]
				if (a.y < y0) != (b.y < y0):
					cut.append(a.lerp(b, (y0 - a.y) / (b.y - a.y)))
			if cut.size() == 2 and cut[0].distance_to(cut[1]) > 0.003:
				edges.append([lv, cut[0], cut[1], grad])


func _keep(poly: Array, y: float, side: float) -> Array:
	var out := []
	for k in poly.size():
		var a: Vector3 = poly[k]
		var b: Vector3 = poly[(k + 1) % poly.size()]
		var da := (a.y - y) * side
		var db := (b.y - y) * side
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## A step's wall under its edge, stones in courses, and the grassy bund that
## holds its water.
func _wall(lv: int, a: Vector3, b: Vector3, up: Vector3) -> void:
	var y1: float = TOP + STEPS[lv]
	var y0: float = TOP + STEPS[lv - 1] - 0.02 if lv > 0 else bed_y - 0.02
	var near := a.z > -3.6 and a.x < 5.0
	var n := -up
	var rows := maxi(1, roundi((y1 - y0) / 0.13)) if near else 1
	for k in rows:
		var t0 := lerpf(y0, y1, float(k) / rows)
		var t1 := lerpf(y0, y1, float(k + 1) / rows)
		var col := pick(FIELD_WALL) if near else pick(["8E9A6A", "7F8E5E"])
		var gr := noise.get_noise_2d(a.x * 5.0 + a.z * 4.0, t0 * 7.0)
		if gr > 0.06 or (k == rows - 1 and gr > -0.1):
			col = pick(["6C9444", "5C873E"])
		if t1 < water_y + 0.1:
			col = wet_stone
		var q := [Vector3(a.x, t0, a.z), Vector3(b.x, t0, b.z), Vector3(b.x, t1, b.z), Vector3(a.x, t1, a.z)]
		col = _calm(col, a.z)
		var vary := lerpf(0.07, 0.025, smoothstep(-0.7, -1.7, a.z))
		tri3(q[0], q[1], q[2], n, tint(col, rng.randf_range(1.0 - vary, 1.0 + vary)))
		tri3(q[0], q[2], q[3], n, tint(col, rng.randf_range(1.0 - vary, 1.0 + vary)))
	if KIND[lv] == "grass":
		return
	var top := y1 + (0.004 if absf(a.z) < 0.5 else 0.026)
	var w := up * 0.055
	var g0 := _calm(pick(["7FB04A", "8DBC52", "72A444"]), a.z)
	# A hand's breadth in front of the wall, so the two never share a face.
	var out := n * (0.012 if absf(a.z) > 0.5 else 0.003)
	a += out
	b += out
	w -= out
	var A := Vector3(a.x, top, a.z)
	var B := Vector3(b.x, top, b.z)
	tri3(A, B, B + w, Vector3.UP, g0)
	tri3(A, B + w, A + w, Vector3.UP, tint(g0, 1.04))
	if near:
		# Its inner side, down to the field.
		var d := Vector3(0, y1 - 0.012 - top, 0)
		tri3(A + w, B + w, B + w + d, up, tint(g0, 0.86))
		tri3(A + w, B + w + d, A + w + d, up, tint(g0, 0.86))
	tri3(Vector3(a.x, y1 - 0.01, a.z), Vector3(b.x, y1 - 0.01, b.z), B, n, tint(g0, 0.9))
	tri3(Vector3(a.x, y1 - 0.01, a.z), B, A, n, tint(g0, 0.9))


## Rice in the fields near enough to see it: tufts, thick in the green ones,
## in thin rows in the new ones.
func _plant(tops: Array) -> void:
	plants(true)
	var i := 0
	for ix in range(-12, 48):
		for iz in range(-50, 27):
			i += 1
			var x := ix * 0.115 + 0.02 * sin(iz * 1.7)
			var z := iz * 0.1 - 0.2 + 0.02 * sin(ix * 2.3)
			if z < -4.6 or z > 2.4 or x < _right(z) - 0.05 or x > 2.3 - z * 0.5:
				continue
			var y := _hill(x, z)
			var lv := _step_of(y)
			if lv < 0 or KIND[lv] == "grass" or KIND[lv] == "water":
				continue
			# Not on the edge, nor where the next wall stands.
			if _step_of(_hill(x - 0.07, z)) != lv or _step_of(_hill(x + 0.06, z)) != lv or _step_of(_hill(x, z - 0.06)) != lv or _step_of(_hill(x, z + 0.06)) != lv:
				continue
			var young: bool = KIND[lv] == "young"
			if young and (ix % 2 != 0 or iz % 2 != 0):
				continue
			if not young and z < -2.4 and i % 2 == 0:
				continue
			var p := Vector3(x, TOP + STEPS[lv] - 0.008, z)
			var c := _calm(pick(RICE) if not young else pick(["8CC747", "A4D65E"]), z)
			var tall := rng.randf_range(0.075, 0.115) if not young else 0.06
			if absf(z) < 0.5 and x < half:
				tall *= 0.6
			for k in 3:
				var d := dir_of(k * 2.1 + rng.randf()) * 0.026
				var w := Vector3(-d.z, 0, d.x) * 0.36
				two(p - w, p + w, p + d * 1.5 + Vector3(0, tall, 0), tint(c, rng.randf_range(0.9, 1.14)))
	plants_done()


# ---------------------------------------------------------------- water

func _stream() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 13
	var still := []
	var bits := []
	for k in 60:
		var z := rw.randf_range(-7.5, -0.7)
		var x := lerpf(_left(z), _right(z), rw.randf_range(0.1, 0.9))
		var l := rw.randf_range(0.14, 0.36)
		var y := water_y + 0.006
		var col := Color(["9ED0C0", "BFE4D6", "84BFB2"][rw.randi() % 3])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x, y, z - 0.02), Vector3(x + l * 0.5, y, z), col])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x + l * 0.5, y, z), Vector3(x, y, z + 0.02), col])
	for k in 70:
		var z := rw.randf_range(-7.2, 1.4)
		var z1 := z + rw.randf_range(1.0, 1.8)
		var u := rw.randf_range(0.1, 0.9)
		var x0 := lerpf(_left(z), _right(z), u)
		var x1 := lerpf(_left(z1), _right(z1), u)
		drift(bits, Vector3(x0, water_y + 0.009, z), Vector3(x1, water_y + 0.009, z1), rw.randf_range(2.2, 3.8), rw)
	# The fields' overflow: a thread of water from each step to the next.
	for q in [[2.35, -3.3], [1.5, -5.2], [0.3, -6.6], [3.2, -5.0], [2.5, 1.2]]:
		_spill(q[0], q[1], bits, rw)
	run_water(still, bits)


## Water spilling down the terraces from (x, z), the way the hill falls.
func _spill(x: float, z: float, bits: Array, rw: RandomNumberGenerator) -> void:
	start()
	var lv := _step_of(_hill(x, z))
	var falls := 0
	for step in 160:
		var e := 0.05
		var d := Vector3(_hill(x - e, z) - _hill(x + e, z), 0, _hill(x, z - e) - _hill(x, z + e))
		if d.length_squared() < 1e-10:
			break
		d = d.normalized()
		var j := _step_of(_hill(x, z))
		if j < lv and j >= 0 and x > _right(z):
			var y1: float = TOP + STEPS[lv] + 0.032
			var y0: float = TOP + STEPS[j]
			var a := Vector3(x, y1, z) + d * 0.012
			var b := Vector3(x, y0, z) + d * 0.05
			var w := Vector3(-d.z, 0, d.x) * 0.036
			var up := Vector3(0, 0.3, 0)
			for k in 3:
				var s0 := -1.0 + k * 0.667
				var s1 := s0 + 0.667
				var col := Color(["B5DAD8", "9ACACB", "CFE8E4"][k])
				tri3(a + w * s0, a + w * s1, b + w * 1.25 * s1, (d + up).normalized(), col)
				tri3(a + w * s0, b + w * 1.25 * s1, b + w * 1.25 * s0, (d + up).normalized(), tint(col, 0.97))
			for k in 4:
				lump(Vector3(0.05, 0.025, 0.04), at(b + w * (-0.9 + 0.6 * k) + d * 0.012 * (k % 2), k * 1.1), Color(FOAM), 5, 3)
			for k in 5:
				var o := d * 0.012 + w * rw.randf_range(-0.85, 0.85)
				bits.append([a + o, b + o, rw.randf_range(0.35, 0.55), [w * -0.16, Vector3(0, 0.04, 0), w * 0.16, Vector3(0, -0.05, 0)], (d + up).normalized(), Color("FFFFFF")])
			falls += 1
			if falls == 3:
				break
		lv = j
		x += d.x * 0.02
		z += d.z * 0.02
	done(true, 2)


func _right_rocks() -> void:
	start()
	var z := -7.8
	while z < 4.4:
		if absf(z) > 0.85:
			var s := rng.randf_range(0.12, 0.28)
			mossy(Vector3(_right(z) + rng.randf_range(-0.06, 0.06), water_y + 0.02, z), Vector3(s * 1.2, s, s), 0.5, water_y + 0.05)
		z += rng.randf_range(0.25, 0.5)
	for q in [[-1.0, -1.7, 0.26], [-0.2, -2.3, 0.3], [-1.3, -2.7, 0.3], [0.2, -1.5, 0.2], [-0.6, -3.4, 0.28], [-0.9, 1.6, 0.28], [0.1, 2.2, 0.3]]:
		mossy(Vector3(q[0], water_y, q[1]), Vector3(q[2] * 1.25, q[2] * 0.9, q[2]), 0.45, water_y + 0.04)
	done(true).cast_shadow = SHADOW


# ---------------------------------------------------------------- what stands on it

## A place on the hill at (x, z) with the same step all round it (r): moved
## about until it is found.
func _flat(x: float, z: float, r: float) -> Vector3:
	for k in 60:
		var q := Vector2(x, z) + Vector2.from_angle(k * 2.4) * 0.028 * sqrt(k) * 2.0
		var lv := _step_of(_hill(q.x, q.y))
		if lv >= 0 and range(8).all(func(i): return _step_of(_hill(q.x + cos(i * TAU / 8.0) * r, q.y + sin(i * TAU / 8.0) * r * 0.7)) == lv):
			return Vector3(q.x, TOP + STEPS[lv] - 0.004, q.y)
	return Vector3(x, h(x, z), z)


func _trees() -> void:
	plants()
	# Left: palms and plants on a steeper, wooded side.
	for t in [[-2.9, -2.3, 1.35, 0.3], [-3.7, -3.4, 1.6, 0.25], [-2.75, -4.2, 1.4, 0.35], [-4.3, -1.9, 1.5, 0.2], [-3.4, -5.8, 1.6, 0.3], [-4.6, -5.0, 1.7, 0.2]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.05))
	for t in [[-2.45, -1.0, 0.8], [-3.5, -1.2, 0.95], [-4.4, -1.1, 1.0], [-3.1, -3.0, 0.9]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-2.9, -0.82, 0.8, "E8443C"], [-2.35, -1.75, 0.8, "F0792E"], [-3.9, -0.85, 0.8, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	for t in [[-3.3, -1.75, 1.0], [-4.8, -3.0, 1.1]]:
		tree_fern(g(t[0], t[1]), t[2])
	bamboo(g(-3.95, -2.6), 1.0, 10, 2.0)
	bamboo(g(-5.1, -2.2), 1.1, 10, 2.1)
	for k in 26:
		var z := rng.randf_range(-8.6, -3.4)
		var x := _left(z) - rng.randf_range(0.7, 5.0)
		if rng.randi() % 3:
			jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.9, 1.4), ["3C7E3B", "4E8F42", "2E6F38", "5E9E40"])
		else:
			palm(g(x, z), rng.randf_range(1.2, 1.7))
	# Coconut palms on the bunds, thin and few, so the steps stay in view.
	for t in [[2.65, -2.15, 1.25, -0.25], [3.6, -3.4, 1.5, -0.2], [1.5, -4.4, 1.25, 0.2], [4.2, -5.6, 1.6, -0.25], [2.4, -6.4, 1.5, 0.2], [0.4, -6.9, 1.4, -0.2], [5.4, -4.4, 1.6, 0.2], [3.4, -8.0, 1.5, 0.15], [-0.7, -8.8, 1.4, 0.2], [1.6, -9.4, 1.5, -0.2]]:
		palm(_flat(t[0], t[1], 0.06), t[2], Vector3(t[3], 0, 0.05), Color("5E9E40"))
	plants_done(true)


func _huts() -> void:
	for q in [[3.3, -2.35, -0.5, 0.82], [1.9, -5.4, -0.35, 0.8], [4.6, -6.6, -0.5, 0.95]]:
		var p := _flat(q[0], q[1], 0.16)
		stilt_house(p - Vector3(0, 0.02, 0), q[2], q[3], 0.14)
	# A shrine on a bund, as every field's corner has: stone, a yellow parasol.
	var p := _flat(2.45, -1.1, 0.1)
	start()
	for s in [[0.17, 0.05, 0.0], [0.12, 0.05, 0.05], [0.085, 0.13, 0.1], [0.14, 0.025, 0.23], [0.1, 0.09, 0.255]]:
		bb(Vector3(s[0], s[1], s[0]), at(p + Vector3(0, s[2] + s[1] / 2.0, 0), -0.25), pick(["A9A48F", "9A9682", "B7B29C"]), 0.006)
	for k in 3:
		var r := 0.09 - 0.025 * k
		tube([p + Vector3(0, 0.35 + 0.035 * k, 0), p + Vector3(0, 0.385 + 0.035 * k, 0)], [r, r * 0.45], Transform3D.IDENTITY, [Color("4A3E32")], 6)
	tube([p + Vector3(0.16, 0, 0.02), p + Vector3(0.16, 0.52, 0.02)], [0.008, 0.007], Transform3D.IDENTITY, [Color("8A6642")], 5)
	solid()
	start()
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var c := p + Vector3(0.16, 0.56, 0.02)
		var e0 := c + Vector3(cos(a0) * 0.15, -0.075, sin(a0) * 0.15)
		var e1 := c + Vector3(cos(a1) * 0.15, -0.075, sin(a1) * 0.15)
		two(c, e0, e1, tint(Color("F2C230"), 0.94 + 0.1 * (k % 2)))
		two(e0, e1, (e0 + e1) / 2.0 - Vector3(0, 0.045, 0), Color("E8A62C"))
	solid()


func _front() -> void:
	start()
	for q in [[0.06, 0.86, -0.3, 0.4], [0.02, 1.04, -0.7, 0.46], [0.16, 1.15, -0.46, 0.42], [-0.02, 1.22, -0.98, 0.44], [0.12, 0.82, -0.78, 0.34]]:
		mossy(Vector3(-half - q[0] - 0.1, TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.6, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	creepers(Vector3(-half - 0.02, TOP, 0.66), Vector3(-half - 0.12, TOP, 1.05), 6, 0.2, 0.55)
	for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.4]]:
		fern_at(Vector3(-half - q[0], TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.2, 1.2, 1.0], [-5.3, 2.2, 1.2]]:
		banana(g(t[0], t[1]), t[2])
	# Grass and flowers on the bunds in front.
	for k in 40:
		var z := rng.randf_range(0.75, 2.6)
		var x := rng.randf_range(_right(z) + 0.2, 4.4)
		if _step_of(_hill(x, z)) != _step_of(_hill(x - 0.1, z)):
			tuft(Vector3(x, h(x, z) + 0.01, z), rng.randf_range(0.8, 1.3))
	plants_done()


## Ridges fading one behind the other, and the volcano with its small cloud.
func _far() -> void:
	plants(true)
	for k in 40:
		var x := -10.0 + 20.0 * (k + rng.randf()) / 40.0
		var z := rng.randf_range(-12.6, -11.0)
		var y := maxf(_floor_h(x, z) if x < _left(z) else TOP + _hill(x, z), TOP + 0.2)
		crown(Vector3(x, y + 0.1, z), Vector3(1.05, 0.7, 0.9) * rng.randf_range(0.7, 1.15), ["7FAE66", "8DB970", "72A35E"], 4, 7)
	for q in [[-7.5, 2.4, 8.0, "A3C39A"], [5.5, 3.6, 9.0, "ABC9A0"], [0.5, 1.7, 7.0, "B6D0AC"]]:
		lump(Vector3(q[2], q[1], 2.2), at(Vector3(q[0], TOP, -14.8), 0.15), Color(q[3]), 13, 7)
	plants_done()
	# A cone of flat faces, its flanks in folds.
	start()
	var c := Vector3(-3.6, TOP - 0.2, -21.0)
	var sides := 18
	var P := func(j: int, k: int) -> Vector3:
		var t: float = [0.0, 0.28, 0.55, 0.8, 1.0][j]
		var r := lerpf(6.6, 0.62, pow(t, 0.62)) * (1.0 + 0.06 * sin(k * 2.7) * (1.0 - t))
		var a := TAU * (k + 0.5 * (j % 2)) / sides
		return c + Vector3(cos(a) * r, t * 4.1 + (0.07 * sin(k * 3.1) if j == 4 else 0.0), sin(a) * r * 0.6)
	for j in 4:
		for k in sides:
			var o := j % 2
			for t in [[P.call(j, k), P.call(j, k + 1), P.call(j + 1, k + o)], [P.call(j + 1, k), P.call(j + 1, k + 1), P.call(j, k + 1 - o)]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if n.y < 0.0:
					n = -n
				tri3(t[0], t[1], t[2], n, tint(Color(["8FB59A", "7FA6A4", "7698AC", "6C8AA8"][j]), rng.randf_range(0.96, 1.04)))
	for q in [[0.1, 4.35, 0.9], [0.65, 4.6, 1.15], [1.45, 4.75, 1.0], [2.1, 4.95, 0.7]]:
		lump(Vector3(q[2], q[2] * 0.42, 0.5), at(c + Vector3(q[0], q[1], 0)), Color("F2F3EC"), 9, 5)
	done(false, 2)


# ---------------------------------------------------------------- life

func _life() -> void:
	# Planting in a row, bent over the young rice; one resting on the bund.
	for q in [[1.15, -1.35, 0.5, "C8453A"], [1.42, -1.55, 0.35, "3F6FB0"], [2.0, -3.0, 0.4, "E2A33A"], [0.75, -2.75, 0.2, "7C5AA0"]]:
		villager(_flat(q[0], q[1], 0.05), q[2], 0.95, q[3], 1.0, 0)
	villager(_flat(2.95, -1.45, 0.08), 2.7, 1.0, "4F8F6A", 0.0, 0)
	# The buffalo at the plough, its man behind.
	var b := _flat(2.75, -1.85, 0.12)
	# Along the field, wherever that runs level for the two of them.
	var yaw := PI - 0.25
	for k in 36:
		var w := PI + 0.09 * ceilf(k / 2.0) * (1.0 if k % 2 else -1.0)
		var d := Vector3(cos(w), 0, -sin(w))
		if [-0.5, -0.42, -0.34, -0.2, 0.16, 0.3].all(func(e): return absf(h(b.x + d.x * e, b.z + d.z * e) - h(b.x, b.z)) < 0.01):
			yaw = w
			break
	var fw := Vector3(cos(yaw), 0, -sin(yaw))
	buffalo(b, yaw, 0.82, false)
	villager(b - fw * 0.42, yaw, 1.0, "3F6FB0")
	start()
	tube([b - fw * 0.13 + Vector3(0, 0.14, 0), b - fw * 0.28 + Vector3(0, 0.06, 0), b - fw * 0.34 + Vector3(0, 0.16, 0)], [0.008, 0.01, 0.007], Transform3D.IDENTITY, [Color("7C5E40")], 4)
	solid()
	# Ducks in a flooded field, egrets on the bunds.
	var d := _flat(1.35, 1.35, 0.16)
	for k in 6:
		duck(d + Vector3(-0.14 + 0.06 * k, 0.0, 0.05 * sin(k * 2.0)), 0.4 + 0.5 * sin(k * 1.7), k % 3 == 0)
	for q in [[0.95, -2.0, 0.6], [2.2, -2.45, 2.6]]:
		egret(_flat(q[0], q[1], 0.03), q[2], 1.0)
	# A scarecrow in the green rice.
	var s := _flat(1.62, -2.2, 0.08)
	start()
	tube([s, s + Vector3(0, 0.36, 0)], [0.01, 0.009], Transform3D.IDENTITY, [Color("8A6642")], 5)
	tube([s + Vector3(-0.14, 0.26, 0), s + Vector3(0.14, 0.27, 0)], [0.008, 0.008], Transform3D.IDENTITY, [Color("8A6642")], 5)
	for k in 4:
		two(s + Vector3(-0.12 + 0.06 * k, 0.275, 0.01), s + Vector3(-0.06 + 0.06 * k, 0.275, 0.01), s + Vector3(-0.1 + 0.065 * k, 0.12 - 0.02 * (k % 2), 0.012), Color(["D8443C", "F2B630", "4F8FB0", "F4EEDF"][k]))
	lump(Vector3(0.06, 0.065, 0.06), at(s + Vector3(0, 0.36, 0)), Color("E6CD8C"), 7, 4)
	tube([s + Vector3(0, 0.38, 0), s + Vector3(0, 0.43, 0)], [0.07, 0.008], Transform3D.IDENTITY, [Color("C9A55E")], 7)
	solid()
	# A myna on a post, swallows over the fields, butterflies.
	var before: int = m.get_child_count()
	for q in [[-1.2, 0.95, -4.4], [-0.85, 1.12, -4.8], [-1.5, 1.2, -5.1]]:
		_swallow(Vector3(q[0], q[1], q[2]), -0.1)
	group(before, Vector3(-1.2, 0.95, -4.4), "glide", Vector4(0.6, 0.03, 0.0, 12.0))
	for q in [[-2.3, 0.42, -0.8, "F2A531", 1.4], [2.3, 0.85, -0.85, "FBF3EC", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])


func _swallow(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	var c := Color("2F4468")
	start()
	tube([Vector3(-0.04, 0, 0), Vector3(0.0, 0.0, 0), Vector3(0.045, 0.004, 0)], [0.008, 0.017, 0.008], xf, [c], 6)
	for sg in [-1.0, 1.0]:
		two(xf * Vector3(0.02, 0.005, 0.008 * sg), xf * Vector3(-0.015, 0.005, 0.008 * sg), xf * Vector3(-0.02, 0.035, 0.11 * sg), c)
		two(xf * Vector3(-0.035, 0, 0.004 * sg), xf * Vector3(-0.03, 0, 0), xf * Vector3(-0.1, 0.0, 0.028 * sg), c)
	solid()
