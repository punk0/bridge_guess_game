## Jungle stream, the Mountain jungle's first place: deep in the rainforest a
## dirt road crosses a quick green stream between mossy rock walls. Upstream
## it comes down in steps from a waterfall that falls off a cliff hung with
## creepers; great buttressed trees go up out of sight on both sides, with
## lianas between them, over palms, tree ferns, banana plants and a floor of
## ferns: Southeast Asia, as the whole world is. A small ruined shrine in a strangler fig's roots stands behind the
## left bank. A gibbon, a hornbill, parakeets, butterflies, a frog.
## The forest pales quickly with distance (the scenario's `light`, its mist):
## dark and rich at the sides, pale and calm behind the bridge.
extends "res://world/jungle_base.gd"

## The cliff's foot (its z), its height, and the pool's half width.
const CLIFF_Z := -7.4
const CLIFF_H := 0.86
## Where the stream steps up: [z, the water's level above it, from the bridge's].
const STEPS := [[-2.5, 0.12], [-3.9, 0.26], [-5.3, 0.4]]
## Places scattered plants keep out of: [x, z, radius].
const SHRINE := Vector2(-1.72, -3.6)
const J_ZONES := [[-1.72, -3.6, 0.72], [-1.5, -2.75, 0.42], [2.3, -1.9, 0.4], [-3.2, -1.5, 0.4], [2.9, -3.9, 0.45], [-1.5, -5.0, 0.35]]


func build() -> void:
	facets()
	rng.seed = 305
	unseen_out()
	noise.seed = 21
	noise.frequency = 0.25
	near_z = 5.0
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_stream()
	dirt_road()
	rope_posts()
	_rocks()
	_shrine()
	_giants()
	_boughs()
	_middle()
	_floor()
	_forest()
	_front()
	_animals()
	sunbeams([[Vector3(-0.9, 1.7, -4.4), Vector3(-1.9, -0.1, -4.6), 0.34], [Vector3(-0.35, 1.8, -5.2), Vector3(-1.2, -0.1, -5.4), 0.2],
		[Vector3(1.55, 1.8, -5.4), Vector3(0.45, -0.2, -5.6), 0.42], [Vector3(2.5, 1.6, -4.0), Vector3(1.6, 0.0, -4.2), 0.24], [Vector3(-2.4, 1.5, -3.8), Vector3(-3.3, 0.1, -4.0), 0.26]])


func water_args() -> Array:
	return [Vector3(3.4, 0.02, 8.4), Vector3(0, water_y - 0.01, 1.2), Color("24766A")]


# ---------------------------------------------------------------- ground

## The stream's middle at z: straight by the bridge, then off to the right.
func centre(z: float) -> float:
	var t := maxf(0.0, -1.3 - z)
	return 0.75 * smoothstep(0.0, 6.0, t) + 0.1 * sin(t * 1.1) * smoothstep(0.0, 1.5, t)


## Half the stream's width at z: the gap itself by the bridge.
func cw(z: float) -> float:
	var w := half
	if z < -0.55:
		w = lerpf(half, 0.78, smoothstep(0.55, 2.3, -z)) + 0.07 * sin(z * 2.7)
		w = lerpf(w, 1.15, smoothstep(-5.7, -6.8, z))
		w = lerpf(w, 0.4, smoothstep(CLIFF_Z + 0.25, CLIFF_Z - 0.1, z))
	elif z > 0.55:
		w = lerpf(half, 1.12, smoothstep(0.55, 1.4, z)) + 0.07 * sin(z * 2.1)
	return w


func level(z: float) -> float:
	var y := water_y
	for s: Array in STEPS:
		if z < s[0]:
			y = water_y + s[1]
	if z < CLIFF_Z - 0.1:
		y = CLIFF_H - 0.1
	return y


## The forest floor away from the stream.
func _floor_h(x: float, z: float) -> float:
	var n1 := noise.get_noise_2d(x * 0.6, z * 0.6)
	var n2 := noise.get_noise_2d(x * 1.9 + 50.0, z * 1.9)
	var off := smoothstep(0.42, 1.5, absf(z))
	var y := TOP - 0.006 + off * (0.07 + 0.12 * n1 + 0.06 * n2)
	if z < 0.0:
		y += smoothstep(-0.8, -6.5, z) * 0.22 + smoothstep(2.2, 6.0, absf(x)) * smoothstep(-0.8, -3.5, z) * 0.35
		# The cliff.
		var foot := CLIFF_Z + 0.35 * n1 + 0.5 * smoothstep(1.5, 4.5, absf(x - centre(z)))
		y = lerpf(y, CLIFF_H + 0.15 * n1 + 0.12 * maxf(0.0, foot - z), smoothstep(foot, foot - 0.4, z))
	else:
		y -= off * 0.12 * smoothstep(1.0, 4.0, z)
	return y


func h(xs: float, z: float) -> float:
	var v := absf(xs - centre(z)) - cw(z)
	if v <= 0.0:
		return level(z) - 0.2
	var wide := lerpf(0.004, 0.62, smoothstep(0.5, 1.25, absf(z)))
	if z < CLIFF_Z + 0.3:
		wide = 0.2
	var t := clampf(v / wide, 0.0, 1.0)
	# The bank: a steep foot, then easing over into the floor.
	t = 1.0 - pow(1.0 - t, 1.8)
	return lerpf(level(z) - 0.2, _floor_h(xs, z), t)


func water_edge(xs: float, z: float) -> float:
	return centre(z) + signf(xs) * cw(z)


## The ground: rows along the stream, columns counted from its edge, so the
## banks follow it and drop straight down under the bridge's ends.
func _land() -> void:
	var zs := []
	var z := -11.0
	while z < near_z:
		zs.append(z)
		z += 0.34 if z < CLIFF_Z - 1.0 else (0.17 if absf(z) < 2.0 or z < CLIFF_Z + 0.6 else 0.22)
	for e in [-0.5, 0.5, -0.36, 0.36]:
		zs = zs.filter(func(q): return absf(q - e) > 0.06)
		zs.append(e)
	zs.sort()
	var vs := [-0.4, 0.0, 0.005, 0.12, 0.26, 0.42, 0.6, 0.8, 1.02, 1.26, 1.52, 1.8, 2.1, 2.45, 2.85, 3.3, 3.8, 4.4, 5.1, 6.0, 7.2, 8.8]
	start()
	for side: float in [-1.0, 1.0]:
		var grid := []
		for j in zs.size():
			var row := []
			for i in vs.size():
				var zz: float = zs[j]
				var v: float = vs[i]
				if i > 2 and j > 0 and j < zs.size() - 1 and absf(zz) > 0.55:
					zz += rng.randf_range(-0.05, 0.05)
					v += rng.randf_range(-0.16, 0.16) * (vs[i] - vs[i - 1])
				var x := centre(zz) + side * (cw(zz) + v)
				row.append(Vector3(x, h(x, zz) if i != 1 else level(zz) - 0.2, zz))
			grid.append(row)
		for j in zs.size() - 1:
			for i in vs.size() - 1:
				var a: Vector3 = grid[j][i]
				var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]
				var d: Vector3 = grid[j + 1][i]
				if i == 2 or i == 1:
					# The wall under the bridge's end: courses of its own.
					if absf((zs[j] + zs[j + 1]) / 2.0) < 0.6 and i == 1:
						continue
				if (i + j) % 2 == 0:
					_ground_face(a, b, c)
					_ground_face(a, c, d)
				else:
					_ground_face(a, b, d)
					_ground_face(b, c, d)
	done(true).cast_shadow = SHADOW
	_walls_by_bridge()


func _ground_face(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if n.y < 0.0:
		n = -n
	tri3(a, b, c, n, _ground_colour((a + b + c) / 3.0, n))


func _ground_colour(p: Vector3, n: Vector3) -> Color:
	var n2 := noise.get_noise_2d(p.x * 1.7 + 50.0, p.z * 1.7)
	var n3 := noise.get_noise_2d(p.x * 3.1 - 20.0, p.z * 3.1)
	var g := Color("2C5F2B").lerp(Color("21502C"), clampf(0.5 + n2 * 1.8, 0.0, 1.0))
	g = g.lerp(Color("42762F"), smoothstep(0.12, 0.35, n3) * 0.6)
	g = g.lerp(Color("5C4630"), smoothstep(0.05, 0.3, -n3) * 0.65)    # leaf litter
	if n.y < 0.72:
		var rock := Color("667062").lerp(Color("535D52"), clampf(0.5 + 2.2 * noise.get_noise_2d(p.x * 4.0 + p.y * 3.0, p.z * 4.0 - p.y * 5.0), 0.0, 1.0))
		rock = rock.lerp(Color(MOSS), smoothstep(0.05, 0.3, noise.get_noise_2d(p.x * 3.0 + 90.0, p.z * 3.0 + p.y * 4.0)) * 0.8)
		g = rock.lerp(g, smoothstep(0.5, 0.72, n.y))
	if p.y < level(p.z) + 0.05:
		g = Color("454F46")
	return tint(g, rng.randf_range(0.95, 1.05))


## The rock walls the bridges stand against: straight down at the gap's edge
## (the simulation's bank), in mossy blocks of flat faces.
func _walls_by_bridge() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var ys := [TOP - 0.006, -0.07, -0.19, -0.31, -0.44, -0.56, -0.67, -0.8, bed_y - 0.05]
		var zs := []
		for k in 15:
			zs.append(-0.74 + k * 1.48 / 14.0)
		var P := func(i: int, j: int) -> Vector3:
			var zz: float = zs[i] + (0.03 * sin(i * 5.0 + j * 2.3) if i > 0 and i < 14 else 0.0)
			# Never out past the edge: only into the bank.
			var dent := 0.03 * absf(sin(i * 3.1 + j * 1.9)) if j > 0 else 0.0
			return Vector3(side * (half + dent), ys[j], zz)
		for i in 14:
			for j in ys.size() - 1:
				var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]
				var ts := [[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]
				for t in ts:
					var a: Vector3 = q[t[0]]
					var b: Vector3 = q[t[1]]
					var c: Vector3 = q[t[2]]
					var n := (b - a).cross(c - a).normalized()
					if n.x * side > 0.0:
						n = -n
					var mid := (a + b + c) / 3.0
					var col := pick(ROCKS)
					var mn := noise.get_noise_2d(mid.z * 4.0 + side * 30.0, mid.y * 5.0)
					if mn > 0.02 or mid.y > -0.06:
						col = Color(MOSS).lerp(Color("3B7036"), rng.randf())
					if mid.y < water_y + 0.07:
						col = Color("454F48")
					tri3(a, b, c, n, tint(col, rng.randf_range(0.94, 1.06)))
	solid()


# ---------------------------------------------------------------- water

## The stream above the bridge: level pools with white steps between them,
## rocks and foam, then the pool under the waterfall.
func _stream() -> void:
	var cols := ["348574", "2C7969", "3D907D", "30806E"]
	var edges := [-2.5, -3.9, -5.3, CLIFF_Z - 0.05]
	var still := []
	var bits := []
	var rw := RandomNumberGenerator.new()
	rw.seed = 17
	for s in 3:
		var y: float = water_y + STEPS[s][1]
		var z: float = edges[s]
		while z > edges[s + 1]:
			var z1 := maxf(z - 0.24, edges[s + 1])
			var n := 8
			for k in n:
				var u0 := -1.0 + 2.0 * k / n
				var u1 := -1.0 + 2.0 * (k + 1) / n
				var a := Vector3(centre(z) + u0 * (cw(z) + 0.2), y, z)
				var b := Vector3(centre(z) + u1 * (cw(z) + 0.2), y, z)
				var c := Vector3(centre(z1) + u1 * (cw(z1) + 0.2), y, z1)
				var d := Vector3(centre(z1) + u0 * (cw(z1) + 0.2), y, z1)
				var col := Color(cols[rng.randi() % 4])
				still.append([a, b, c, col])
				still.append([a, c, d, tint(col, 1.04)])
			z = z1
		# Foam drifting down each pool, from the foot of one step to the next.
		for k in 22:
			var u := -0.86 + 1.72 * (k + 0.5) / 22.0
			var z0: float = edges[s + 1] + (0.16 if s < 2 else 0.45)
			var l := rw.randf_range(0.14, 0.3)
			var w := rw.randf_range(0.01, 0.02)
			bits.append([Vector3(centre(z0) + u * cw(z0), y + 0.012, z0), Vector3(centre(edges[s]) + u * cw(edges[s]), y + 0.012, edges[s] - 0.1),
				(edges[s] - z0) / rw.randf_range(0.34, 0.5),
				[Vector3(-w, 0, 0), Vector3(0, 0, -l * 0.5), Vector3(w, 0, 0.01), Vector3(0.004, 0, l * 0.6)], Vector3.UP, Color("E4F6F2")])
	# The steps: short sheets of white water over mossy stones.
	start()
	for s in 3:
		var z: float = STEPS[s][0]
		var y: float = water_y + STEPS[s][1]
		var y0: float = water_y + (STEPS[s - 1][1] if s > 0 else 0.0)
		var n := 13
		for k in n:
			var x0 := centre(z) + (-1.0 + 2.0 * k / n) * cw(z)
			var x1 := centre(z) + (-1.0 + 2.0 * (k + 1) / n) * cw(z)
			var o0 := 0.05 * sin(k * 2.1 + s)
			var o1 := 0.05 * sin((k + 1) * 2.1 + s)
			var a := Vector3(x0, y + 0.012, z + 0.01 + o0)
			var b := Vector3(x1, y + 0.012, z + 0.01 + o1)
			var c := Vector3(x1, y0, z + 0.1 + o1)
			var d := Vector3(x0, y0, z + 0.1 + o0)
			var col := Color(["B8DDD6", "DFF0EB", "8FC6BB", "CBE6DF"][(k * 5 + s) % 4])
			var l0 := Vector3(x0, y + 0.006, z - 0.11 + o0 * 0.4 - 0.05 * (k % 2))
			var l1 := Vector3(x1, y + 0.006, z - 0.11 + o1 * 0.4 - 0.05 * ((k + 1) % 2))
			tri3(l0, l1, b, Vector3.UP, tint(col, 0.96))
			tri3(l0, b, a, Vector3.UP, col)
			tri3(a, b, c, Vector3(0, 0.5, 0.86), col)
			tri3(a, c, d, Vector3(0, 0.5, 0.86), tint(col, 0.97))
			# Strands running over the lip and down.
			for j in 4:
				var u := (j + rw.randf_range(0.2, 0.8)) / 4.0
				var wd := rw.randf_range(0.009, 0.016)
				var lg: float = (y - y0) * rw.randf_range(0.4, 0.6)
				bits.append([a.lerp(b, u) + Vector3(0, 0.01, 0.022), d.lerp(c, u) + Vector3(0, 0.02, 0.022), rw.randf_range(0.42, 0.6),
					[Vector3(-wd, 0, 0), Vector3(0, lg * 0.5, -lg * 0.3), Vector3(wd, 0, 0), Vector3(0, -lg, lg * 0.7)], Vector3(0, 0.5, 0.86), Color("FFFFFF") if j else Color("8CC4B9")])
			for j in 2:
				var sz := rng.randf_range(0.05, 0.11)
				lump(Vector3(sz * 1.3, sz * 0.45, sz), at(Vector3(rng.randf_range(x0, x1), y0 + 0.005, z + 0.12 + o0 + rng.randf_range(0.0, 0.12)), rng.randf() * 3.0), Color(FOAM if j else "D8EFEB"), 5, 3)
	done(true)
	run_water(still, bits)
	waterfall(Vector3(centre(CLIFF_Z), CLIFF_H - 0.09, CLIFF_Z - 0.12), 0.95, water_y + 0.4, 0.3)
	# White water and stones along its lip.
	start()
	for k in 11:
		var x := centre(CLIFF_Z) - 0.5 + k * 0.1
		lump(Vector3(0.15, 0.07 + 0.03 * (k % 3), 0.12), at(Vector3(x, CLIFF_H - 0.085, CLIFF_Z - 0.1 + 0.03 * (k % 2)), k * 1.3), Color(FOAM if k % 3 else "CBE6DF"), 6, 4)
	for q in [[-0.52, 0.22], [0.53, 0.26], [0.13, 0.15]]:
		mossy(Vector3(centre(CLIFF_Z) + q[0], CLIFF_H - 0.07, CLIFF_Z - 0.1), Vector3(q[1] * 1.2, q[1], q[1]), 0.6)
	done(true)
	# Foam carried down past the bridge: the same again every 0.9 along.
	var before: int = m.get_child_count()
	start()
	for k in 5:
		for q in [[-0.72, 0.05], [0.31, 0.33], [0.78, 0.6], [-0.2, 0.74]]:
			var c := Vector3(q[0] + 0.0, water_y + 0.008, -2.3 + k * 0.9 + q[1])
			var l: float = 0.11 + 0.04 * sin(q[0] * 9.0)
			tri3(c + Vector3(-0.018, 0, 0), c + Vector3(0.018, 0, 0.01), c + Vector3(0.006, 0, l), Vector3.UP, Color("E4F6F2"))
			tri3(c + Vector3(-0.018, 0, 0), c + Vector3(0.018, 0, 0.01), c + Vector3(0.0, 0, -l * 0.5), Vector3.UP, Color("E4F6F2"))
	done(false, 2)
	group(before, Vector3.ZERO, "flow", Vector4(0, 0, 0.45, 2.0))


func _rocks() -> void:
	start()
	# In the stream: never under the bridge itself.
	for r in [[-0.62, -1.55, 0.3], [0.5, -2.05, 0.22], [-0.85, -2.45, 0.34], [0.75, -2.6, 0.3], [0.1, -2.62, 0.2], [-0.35, -2.5, 0.22], [0.42, -2.44, 0.26], [0.3, -3.86, 0.24], [-0.4, -5.22, 0.24],
			[-0.7, -3.95, 0.34], [0.62, -3.95, 0.3], [-0.1, -4.05, 0.2], [0.7, -5.4, 0.3], [-0.65, -5.35, 0.36], [0.05, -5.42, 0.2],
			[-0.8, 1.6, 0.26], [0.75, 2.1, 0.32], [0.95, 1.35, 0.2], [-0.95, 2.5, 0.36], [0.2, 3.1, 0.3]]:
		var w := level(r[1] - 0.12)
		mossy(Vector3(centre(r[1]) + r[0], w - 0.02, r[1]), Vector3(r[2] * 1.25, r[2] * 0.95, r[2]), 0.6, w + 0.04)
	# Along both edges.
	for side: float in [-1.0, 1.0]:
		var z := -7.0
		while z < 4.6:
			if absf(z) > 0.72:
				var s := rng.randf_range(0.16, 0.36)
				mossy(Vector3(water_edge(side, z) + side * rng.randf_range(0.0, 0.14), level(z) + 0.03, z), Vector3(s * 1.2, s, s), 0.65, level(z) + 0.05)
			z += rng.randf_range(0.2, 0.42)
	# Ledges and blocks on the cliff, beside the fall and along it.
	for k in 40:
		var sg := -1.0 if k % 2 == 0 else 1.0
		var x := centre(CLIFF_Z) + sg * (0.62 + pow(rng.randf(), 1.4) * 4.2)
		var s := rng.randf_range(0.24, 0.5)
		var y := rng.randf_range(-0.2, CLIFF_H - 0.1)
		# Set into the face: where the cliff reaches that height.
		var z := CLIFF_Z + 1.4
		while z > CLIFF_Z - 1.0 and h(x, z) < y:
			z -= 0.04
		mossy(Vector3(x, y, z - s * 0.12), Vector3(s * 1.3, s * 0.8, s), 0.62)
	var mi := done(true)
	mi.cast_shadow = SHADOW


# ---------------------------------------------------------------- forest

## A little shrine, long left: stepped blocks and a dark doorway, a carved face
## above it, a strangler fig sitting on its roof with its roots run down it.
func _shrine() -> void:
	var c := Vector3(SHRINE.x, 0, SHRINE.y)
	c.y = h(c.x, c.z) - 0.05
	var r := Basis(Vector3.UP, 0.32).scaled(Vector3.ONE * 0.8)
	var B := func(size: Vector3, o: Vector3, k := 1.0) -> void:
		var col := Color(["A9A88F", "9C9C84", "B4B197", "8F927C"][rng.randi() % 4])
		if rng.randf() < 0.26:
			col = Color("8AA565")
		bb(size, Transform3D(r * Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), c + r * o), tint(col, k), 0.012)
	plants()
	# Two steps, the walls in blocks, the lintel and a stepped roof.
	for s in [[1.16, 0.0, 0.92], [1.0, 0.1, 0.8]]:
		for k in 5:
			B.call(Vector3(s[0] / 5.0 - 0.006, 0.1, s[2]), Vector3((k - 2) * s[0] / 5.0, s[1] + 0.05, 0))
	for j in 5:
		for k in 5:
			if (k == 2 and j < 4) or (j == 3 and k == 4):
				continue
			B.call(Vector3(0.162, 0.108, 0.6), Vector3((k - 2) * 0.168, 0.255 + j * 0.112, 0))
	bb(Vector3(0.2, 0.46, 0.5), Transform3D(r, c + r * Vector3(0, 0.42, -0.04)), Color("2E3A30"), 0.004)
	for k in 4:
		B.call(Vector3(0.25, 0.1, 0.74), Vector3((k - 1.5) * 0.254, 0.81, 0))
	for k in 3:
		B.call(Vector3(0.24, 0.11, 0.58), Vector3((k - 1) * 0.245, 0.915, 0))
	B.call(Vector3(0.36, 0.14, 0.42), Vector3(0, 1.03, 0))
	# The face over the door.
	bb(Vector3(0.2, 0.19, 0.06), Transform3D(r, c + r * Vector3(0, 0.79, 0.385)), Color("B9B69C"), 0.02)
	for sg in [-1.0, 1.0]:
		bb(Vector3(0.045, 0.03, 0.02), Transform3D(r, c + r * Vector3(0.045 * sg, 0.815, 0.417)), Color("4E5646"), 0.004)
	bb(Vector3(0.035, 0.06, 0.03), Transform3D(r, c + r * Vector3(0, 0.79, 0.42)), Color("A5A389"), 0.008)
	bb(Vector3(0.1, 0.022, 0.02), Transform3D(r, c + r * Vector3(0, 0.735, 0.417)), Color("4E5646"), 0.004)
	# Fallen blocks.
	for q in [[0.62, 0.05, 0.62, 0.5], [-0.75, 0.06, 0.5, 1.1], [0.82, 0.04, 0.2, 0.2], [0.3, 0.03, 0.78, 1.9]]:
		bb(Vector3(0.17, 0.12, 0.15), Transform3D(r * Basis(Vector3.UP, q[3]) * Basis(Vector3.BACK, 0.2), c + r * Vector3(q[0], q[1] + 0.04, q[2])), Color("9C9C84"), 0.014)
	# The fig: roots over the front and the sides, trunk and crown on top.
	var bark := Color("B3A080")
	for q in [[-0.34, 0.1], [-0.16, -0.34], [0.3, 0.42], [0.46, 0.52], [-0.5, -0.56]]:
		var x0: float = q[0]
		var x1: float = q[1] + x0 * 0.4
		tube([c + r * Vector3(x0 * 0.3, 1.12, 0.02), c + r * Vector3(x0 * 0.8, 1.0, 0.3), c + r * Vector3(x0, 0.84, 0.41), c + r * Vector3(x0 * 1.02 + 0.02, 0.5, 0.36), c + r * Vector3(x1, 0.2, 0.46), c + r * Vector3(x1 * 1.15, -0.02, 0.62)],
			[0.03, 0.026, 0.022, 0.019, 0.02, 0.013], Transform3D.IDENTITY, [bark, tint(bark, 0.93)], 6)
	tube([c + r * Vector3(0, 1.05, 0), c + r * Vector3(0.05, 1.4, -0.02), c + r * Vector3(-0.02, 1.8, 0)], [0.08, 0.055, 0.045], Transform3D.IDENTITY, [bark], 8)
	for k in 4:
		var a := 0.5 + k * 1.6
		var tip := c + r * Vector3(cos(a) * 0.5, 1.85 + 0.1 * k, sin(a) * 0.4)
		tube([c + r * Vector3(0, 1.55, 0), tip], [0.045, 0.02], Transform3D.IDENTITY, [bark], 5)
		crown(tip, Vector3(0.6, 0.28, 0.5), LEAF, 3, 8)
	creepers(c + r * Vector3(-0.46, 0.86, 0.38), c + r * Vector3(0.48, 0.86, 0.38), 5, 0.1, 0.35)
	plants_done()


func _giants() -> void:
	plants()
	# [x, z, size, height].
	for t in [[2.3, -1.9, 1.0, 3.0], [-3.2, -1.5, 1.0, 3.2], [2.9, -3.9, 1.15, 3.2], [-1.5, -5.0, 0.95, 3.0], [-3.9, -4.4, 1.2, 3.3], [4.6, -5.0, 1.2, 3.3], [4.4, -2.0, 1.1, 3.2]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 4)
	# Lianas slung from tree to tree.
	liana(Vector3(2.3, 1.1, -1.85), Vector3(2.9, 1.6, -3.9), 0.3, 0.015)
	liana(Vector3(-3.2, 1.2, -1.5), Vector3(-1.5, 1.75, -5.0), 0.45, 0.016)
	liana(Vector3(-1.5, 1.6, -5.0), Vector3(2.9, 1.55, -3.9), 0.42, 0.016)
	liana(Vector3(-1.5, 2.0, -5.0), Vector3(2.9, 2.3, -3.9), 0.75, 0.013)
	plants_done(true)


## The low canopy: boughs reaching in at the top of the picture on both
## sides, heavy with leaves, creepers hanging from them.
func _boughs() -> void:
	plants()
	for q in [[-3.2, 0.95, -1.5, -2.05, 0.7, -1.7], [2.3, 0.95, -1.9, 1.75, 0.8, -2.2], [-1.5, 1.5, -5.0, -0.5, 1.4, -4.8], [2.9, 1.5, -3.9, 1.8, 1.3, -4.1], [2.3, 0.9, -1.9, 3.1, 0.74, -1.7], [-3.9, 1.5, -4.4, -2.8, 1.4, -4.6]]:
		var a := Vector3(q[0], q[1], q[2])
		var b := Vector3(q[3], q[4], q[5])
		tube([a, a.lerp(b, 0.5) + Vector3(0, 0.07, 0), b], [0.045, 0.03, 0.012], Transform3D.IDENTITY, [Color("7E6E58")], 6)
		for k in 4:
			var p := a.lerp(b, 0.35 + k * 0.22) + Vector3(0, 0.05 + 0.04 * (k % 2), rng.randf_range(-0.1, 0.1))
			crown(p, Vector3(0.52, 0.2, 0.42), LEAF, 2, 7)
			for j in 5:
				leaf(p - Vector3(0, 0.03, 0), dir_of(rng.randf() * TAU), 0.2, 0.045, 0.1, 0.8, pick(LEAF + LEAF_LIGHT), 3)
		creepers(a.lerp(b, 0.3), b, 5, 0.12, 0.42)
	plants_done(true)


## What stands between the great trees: small enough for their crowns to be
## in the picture.
func _middle() -> void:
	plants()
	for t in [[-1.62, -1.25, 0.72], [1.9, -2.9, 0.85], [-2.7, -1.15, 0.8], [3.3, -2.6, 1.0], [1.85, -4.6, 1.0], [-3.3, -3.6, 1.1]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[1.8, -1.2, 0.72], [-3.0, -2.6, 1.0], [2.95, -1.15, 0.8], [-3.9, -1.2, 0.9], [3.9, -3.2, 1.1], [-1.75, -5.6, 1.0], [2.5, -5.4, 1.1]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[2.55, -2.9, 0.95, -0.25], [-2.35, -2.2, 0.75, 0.2], [-2.9, -4.2, 1.1, 0.2], [1.95, -3.7, 0.9, -0.3], [3.6, -4.4, 1.25, -0.2], [-4.3, -3.2, 1.2, 0.2], [2.1, -6.3, 1.2, -0.2], [-0.95, -6.2, 1.05, 0.2], [-2.4, -6.3, 1.35, 0.1]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.05))
	for t in [[-2.1, -0.92, 0.85, "E8443C"], [2.2, -0.88, 0.8, "F0792E"], [3.5, -0.85, 0.85, "E8443C"], [-3.4, -0.85, 0.8, "F0792E"], [1.6, -1.85, 0.85, "E8443C"], [-2.35, -2.9, 0.85, "E65C93"], [1.55, -3.4, 0.9, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done()
	plants()
	var placed := 0
	var tries := 0
	while placed < 40 and tries < 900:
		tries += 1
		var z := rng.randf_range(-6.9, -2.6)
		var x := rng.randf_range(-1.0, 1.0) * (2.6 - z * 0.62)
		if _shut(x, z, 0.5):
			continue
		var p := g(x, z) - Vector3(0, 0.03, 0)
		match rng.randi() % 4:
			0: palm(p, rng.randf_range(0.9, 1.4))
			1: tree_fern(p, rng.randf_range(0.9, 1.3))
			_: jungle_tree(p, rng.randf_range(0.9, 1.5), LEAF)
		placed += 1
	plants_done()


func _shut(x: float, z: float, room: float) -> bool:
	if absf(z) < 0.62 or absf(x - centre(z)) < cw(z) + room:
		return true
	for q in J_ZONES:
		if Vector2(x, z).distance_to(Vector2(q[0], q[1])) < q[2]:
			return true
	return false


## The forest floor: ferns and broad leaves, thick behind the road.
func _floor() -> void:
	plants(true)
	var placed := 0
	var tries := 0
	while placed < 225 and tries < 5000:
		tries += 1
		var z := -0.7 - 5.6 * pow(rng.randf(), 1.3)
		var x := rng.randf_range(-1.0, 1.0) * (3.1 - z * 0.6)
		if _shut(x, z, 0.22):
			continue
		var p := g(x, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.65, 1.15)
		if z > -1.1:
			s = minf(s, 0.75)
		var k := rng.randf()
		if k < 0.5:
			fern_at(p, s)
		elif k < 0.86:
			broadleaf(p, s)
		elif k < 0.95:
			blossoms(p, s)
		else:
			mossy(p + Vector3(0, 0.02, 0), Vector3(0.24, 0.17, 0.2) * s, 0.7)
		placed += 1
	# Ferns and creepers over the banks.
	for side: float in [-1.0, 1.0]:
		var z := -6.8
		while z < -0.8:
			for row in [[0.1, 0.3, 0.6, 0.85], [0.34, 0.62, 0.65, 0.95], [0.62, 1.0, 0.65, 1.0]]:
				var zz := z + rng.randf_range(-0.12, 0.12)
				var x: float = water_edge(side, zz) + side * rng.randf_range(row[0], row[1])
				if rng.randf() < 0.62:
					fern_at(g(x, zz), rng.randf_range(row[2], row[3]), pick(LEAF), 7)
				else:
					broadleaf(g(x, zz), rng.randf_range(row[2], row[3]) * 1.1, pick(LEAF + LEAF_LIGHT), 5)
			z += rng.randf_range(0.3, 0.46)
		for zz in [-0.68, 0.68]:
			creepers(Vector3(side * (half + 0.06), TOP, zz - 0.12), Vector3(side * (half + 0.06), TOP, zz + 0.12), 3, 0.1, 0.38)
	plants_done()


## The wall of forest behind: crowns in rows over the cliff and up both
## sides, with palms standing out of them; the mist takes them.
func _forest() -> void:
	plants(true)
	var far := ["4F8F58", "5A9A5E", "44835A", "679F60"]
	for k in 54:
		var x := -8.0 + 16.0 * (k + rng.randf()) / 54.0
		var z := CLIFF_Z - rng.randf_range(0.7, 2.4)
		if absf(x - centre(z)) < 0.7:
			continue
		var s := rng.randf_range(0.6, 1.0)
		crown(Vector3(x, _floor_h(x, z) + s * rng.randf_range(0.2, 0.6), z), Vector3(1.25, 0.95, 1.1) * s, far, 3, 7)
	for k in 26:
		var x := -8.5 + 17.0 * (k + rng.randf()) / 26.0
		crown(Vector3(x, CLIFF_H + rng.randf_range(0.6, 1.5), CLIFF_Z - 3.2), Vector3(1.8, 1.3, 1.3), ["6FAE78", "66A572", "7AB680"], 3, 7)
	for sg: float in [-1.0, 1.0]:
		for k in 14:
			var z := rng.randf_range(-7.2, -3.4)
			var x := sg * (3.6 - z * 0.45 + rng.randf_range(0.0, 1.0))
			crown(Vector3(x, _floor_h(x, z) + rng.randf_range(0.2, 1.3), z), Vector3(1.3, 1.0, 1.2), LEAF, 3, 7)
	for q in [[-2.6, -8.1], [2.6, -8.0], [-0.75, -8.2], [4.0, -8.4], [-4.4, -8.2], [1.75, -8.3]]:
		palm(Vector3(q[0], _floor_h(q[0], q[1]), q[1]), 1.1, Vector3(rng.randf_range(-0.2, 0.2), 0, 0.1), Color("559A58"))
	# Over the stream where it comes to the edge: the forest closes behind it.
	for q in [[-0.62, 0.35, 1.9], [0.6, 0.4, 2.0], [0.0, 0.5, 2.7], [-0.3, 0.95, 2.9], [0.45, 0.9, 2.6]]:
		crown(Vector3(centre(CLIFF_Z) + q[0], CLIFF_H + q[1], CLIFF_Z - q[2]), Vector3(1.1, 0.85, 0.9), far, 3, 7)
	# Creepers over the cliff's edge.
	for sg: float in [-1.0, 1.0]:
		var x0 := centre(CLIFF_Z) + sg * 0.66
		creepers(Vector3(x0, CLIFF_H - 0.02, CLIFF_Z + 0.16), Vector3(x0 + sg * 2.4, CLIFF_H + 0.03, CLIFF_Z + 0.36), 18, 0.25, 0.85)
	plants_done()


## In front of the road: low by the bridge, so nothing covers it, big leaves
## out at the sides.
func _front() -> void:
	plants(true)
	var placed := 0
	var tries := 0
	while placed < 62 and tries < 2000:
		tries += 1
		var z := rng.randf_range(0.72, 2.8)
		var x := rng.randf_range(-4.4, 4.4)
		if _shut(x, z, 0.25):
			continue
		var p := g(x, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.5, 0.8) if absf(x) < 3.0 else rng.randf_range(0.8, 1.2)
		var k := rng.randf()
		if k < 0.5:
			fern_at(p, s)
		elif k < 0.85:
			broadleaf(p, s)
		else:
			blossoms(p, s)
		placed += 1
	for t in [[-4.3, 1.1, 1.0], [4.5, 1.15, 1.05], [-5.2, 2.2, 1.2], [5.4, 2.4, 1.2]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-3.5, 0.95, 0.75, "E8443C"], [3.4, 0.95, 0.75, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done()


func _animals() -> void:
	# A hornbill on a dead branch over the left bank, a gibbon on a liana.
	start()
	var f := Vector3(-1.78, h(-1.78, -1.0) - 0.03, -1.0)
	tube([f, f + Vector3(0.02, 0.18, 0), f + Vector3(0.1, 0.29, 0.02), f + Vector3(0.27, 0.35, 0.04)], [0.026, 0.02, 0.016, 0.009], Transform3D.IDENTITY, [Color("8C7B62")], 6)
	tube([f + Vector3(0.06, 0.25, 0.01), f + Vector3(-0.08, 0.42, 0.0)], [0.013, 0.006], Transform3D.IDENTITY, [Color("8C7B62")], 5)
	solid()
	hornbill(f + Vector3(0.2, 0.34, 0.04), -0.25, 1.0)
	start()
	liana(Vector3(2.2, 1.35, -1.85), Vector3(1.47, 0.65, -1.51), 0.04, 0.013)
	plants_done()
	gibbon(Vector3(1.47, 0.66, -1.5), 0.2, 0.95)
	# The frog on a rock in front, parakeets going by, butterflies in circles.
	frog(Vector3(-1.62, h(-1.62, 0.86) + 0.02, 0.86), 0.5, 1.2)
	var before: int = m.get_child_count()
	parakeet(Vector3(-2.9, 0.86, -3.9), 0.12, 1.2)
	parakeet(Vector3(-3.35, 1.02, -4.2), 0.1, 1.15, 0.1)
	parakeet(Vector3(-3.25, 0.74, -4.3), 0.14, 1.1, 0.5)
	group(before, Vector3(-2.9, 0.86, -3.9), "glide", Vector4(0.75, 0.035, -0.08, 12.0))
	for q in [[1.75, 0.5, -1.0, "3FA3E8", 1.3], [-1.9, 0.42, -0.85, "F2A531", -1.6], [2.6, 0.38, 0.9, "E65C93", 1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])
