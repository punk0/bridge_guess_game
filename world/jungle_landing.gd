## Down to the river, the Mountain jungle's sixth place: the road comes off a
## high rock and down to a landing on the Mekong, a low muddy shore on the
## right. Behind the bridge the gully opens on the wide brown-green river:
## boats drawn up on the mud, houses on stilts, a dipping net on its bamboo
## frame, traders' boats full of fruit, a wooden barge with eyes painted on its
## bow going by, and a golden stupa on the far shore.
extends "res://world/jungle_life.gd"

const WATER := ["9DB58A", "B4C79B", "8CA984", "C9D3A6"]
const GOLD := ["E9B83F", "F2C858", "D9A431"]
const FRUIT := ["F2A531", "E8443C", "F4D24C", "7FB24A", "C95A8C"]


func build() -> void:
	facets()
	rng.seed = 305
	unseen_out()
	noise.seed = 71
	noise.frequency = 0.25
	near_z = 5.0
	soft[1.0] = true
	back_z = -11.5
	out_x = 9.6
	mud = Color("8F6848")
	mud_wet = Color("6A4E3A")
	rock_a = Color("98A08C")
	rock_b = Color("848D7B")
	wet_stone = Color("6C776A")
	grass_a = Color("5A9040")
	grass_b = Color("47793A")
	grass_c = Color("7DA848")
	litter = Color("9A7B50")
	zones = [[2.9, -2.35, 0.7], [4.1, -3.2, 0.8], [5.4, -2.5, 0.8], [5.9, -4.1, 0.8], [2.35, -1.2, 0.35], [2.6, 1.25, 0.5], [-2.7, -1.05, 0.35]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_river()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0], -7.0, 4.6, 0.18, 0.42)
	_landing()
	_dip_net(Vector3(1.35, water_y, -2.75))
	_houses()
	_boats()
	_trees()
	_cover(150, -0.7, -5.0, 2.7)
	_cover(50, 0.72, 2.8, 2.3, 0.5, 0.85)
	_reeds()
	_front()
	_far()
	_life()


func _stone() -> Color:
	return pick(["9AA28F", "8A927F", "A9B09C", "7F8877"])


func water_args() -> Array:
	return [Vector3(22.0, 0.02, 18.0), Vector3(2.0, water_y - 0.01, -4.2), Color("7A9B78")]


## The gully's mouth: behind the bridge the right shore falls back and the big
## river lies across the picture.
func centre(z: float) -> float:
	var open := smoothstep(-2.6, -7.5, z)
	return 2.1 * open + 0.1 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var open := smoothstep(-2.6, -7.5, z)
	return half + 5.4 * open + 0.07 * sin(z * 2.1) * smoothstep(0.6, 1.2, absf(z))


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	if xs < centre(z):
		# The rock keeps its height a while, then comes down to the river.
		y += 0.22 * noise.get_noise_2d(xs * 1.3, z * 1.3) * smoothstep(0.7, 1.6, absf(z))
		y = lerpf(y, water_y + 0.75, smoothstep(-3.2, -7.0, z))
	else:
		y = lerpf(y, water_y + 0.46 + 0.07 * noise.get_noise_2d(xs, z), smoothstep(0.9, 2.4, absf(z)))
		y += 0.35 * smoothstep(5.5, 8.5, xs)
	return y


func bank_run(side: float, z: float) -> float:
	return 0.55 + 0.3 * smoothstep(-2.0, -5.0, z) if side < 0.0 else 1.15


# ---------------------------------------------------------------- water

func _river() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 15
	var still := []
	var bits := []
	glints(still, -11.0, -2.8, 150, WATER, rw, 0.006)
	glints(still, -2.8, 2.6, 34, WATER, rw, 0.006)
	# The big river runs across, to the right; the gully's water joins it.
	for k in 60:
		var z := rw.randf_range(-11.0, -4.6)
		var x := rw.randf_range(-2.4, 7.0)
		drift(bits, Vector3(x, water_y + 0.008, z), Vector3(x + rw.randf_range(1.0, 1.8), water_y + 0.008, z + 0.05), rw.randf_range(4.0, 7.0), rw, "E4E8C6", 0.9)
	for k in 18:
		var z := rw.randf_range(-3.2, 1.2)
		var u := rw.randf_range(-0.8, 0.6)
		drift(bits, Vector3(u * half, water_y + 0.008, z), Vector3(u * half + 0.1, water_y + 0.008, z - 1.2), rw.randf_range(6.0, 9.0), rw, "E4E8C6", 0.7)
	run_water(still, bits)


# ---------------------------------------------------------------- the landing

## Planks and steps down the mud behind the bridge, jars and baskets waiting
## to be loaded, a painted sign.
func _landing() -> void:
	start()
	var z := -1.72
	var x0 := half + 0.62
	for k in 13:
		var x := x0 - k * 0.1
		var y := maxf(h(x, z) + 0.02, water_y + 0.1)
		bb(Vector3(0.088, 0.022, 0.46), at(Vector3(x, y + 0.012, z), rng.randf_range(-0.03, 0.03)), pick(["B58B58", "A67C4C", "C39A66"]), 0.004)
		if k % 4 == 3:
			for s in [-0.2, 0.2]:
				tube([Vector3(x, water_y - 0.2, z + s), Vector3(x, y + 0.12, z + s)], [0.02, 0.017], Transform3D.IDENTITY, [Color("7A5C3E")], 6)
	solid()
	# Goods on the shore.
	start()
	for q in [[2.2, -1.1, 0], [2.42, -1.2, 1], [2.3, -1.34, 0], [2.6, -1.05, 2]]:
		var p := g(q[0], q[1])
		match int(q[2]):
			0:
				tube([p, p + Vector3(0, 0.06, 0), p + Vector3(0, 0.15, 0), p + Vector3(0, 0.185, 0), p + Vector3(0, 0.205, 0)], [0.05, 0.078, 0.07, 0.04, 0.048], Transform3D.IDENTITY, [Color("8E5A3C"), Color("9C6645"), Color("7C4E34")], 9)
			1:
				tube([p, p + Vector3(0, 0.1, 0)], [0.075, 0.1], Transform3D.IDENTITY, [Color("C79A5A")], 9)
				for k in 8:
					lump(Vector3.ONE * 0.055, at(p + dir_of(k * 0.85) * 0.055 + Vector3(0, 0.12 + 0.014 * (k % 2), 0)), Color(FRUIT[k % 2]), 6, 4)
			2:
				for k in 3:
					bb(Vector3(0.2, 0.085, 0.15), at(p + Vector3(0.01 * k, 0.045 + 0.085 * k, 0), 0.2 * k), Color(["D9C79C", "CDB98A", "E3D3AC"][k]), 0.02)
	solid()


## A dipping net: a square net hung on four crossed bamboos from a long arm
## that tips over a frame on a platform over the water.
func _dip_net(p: Vector3) -> void:
	start()
	var cane := [Color("B9A65C"), Color("C9B76C")]
	var deck := p + Vector3(0.55, 0.42, 0.1)
	for x in [-0.22, 0.22]:
		for z in [-0.2, 0.2]:
			tube([Vector3(deck.x + x, p.y - 0.25, deck.z + z), deck + Vector3(x * 0.95, 0.02, z * 0.95)], [0.016, 0.014], Transform3D.IDENTITY, [Color("7C6040")], 5)
	for k in 6:
		bb(Vector3(0.078, 0.016, 0.46), at(deck + Vector3(-0.2 + k * 0.08, 0.015, 0)), pick(["B58B58", "A67C4C"]), 0.003)
	# The frame and the arm, its stone weight behind.
	for s in [-1.0, 1.0]:
		tube([deck + Vector3(-0.16, 0, 0.17 * s), deck + Vector3(-0.2, 0.5, 0.02 * s)], [0.016, 0.013], Transform3D.IDENTITY, cane, 5)
	var pivot := deck + Vector3(-0.2, 0.48, 0)
	var tip := pivot + Vector3(-0.78, 0.36, 0)
	var tail := pivot + Vector3(0.42, -0.2, 0)
	tube([tail, pivot, tip], [0.02, 0.018, 0.011], Transform3D.IDENTITY, cane, 6)
	lump(Vector3(0.1, 0.12, 0.1), at(tail - Vector3(0, 0.1, 0)), Color("9AA28F"), 6, 4)
	tube([tail, tail - Vector3(0, 0.06, 0)], [0.006, 0.006], Transform3D.IDENTITY, [Color("CDB27A")], 4)
	# The net: its four corners on two bent canes, sagging in the middle.
	var c := tip - Vector3(0, 0.3, 0)
	var corner := [c + Vector3(-0.42, -0.06, -0.42), c + Vector3(0.42, -0.06, -0.42), c + Vector3(0.42, -0.06, 0.42), c + Vector3(-0.42, -0.06, 0.42)]
	for k in 2:
		var a: Vector3 = corner[k]
		var b: Vector3 = corner[k + 2]
		tube([a, a.lerp(c, 0.5) + Vector3(0, 0.12, 0), c + Vector3(0, 0.15, 0), b.lerp(c, 0.5) + Vector3(0, 0.12, 0), b], [0.006, 0.008, 0.009, 0.008, 0.006], Transform3D.IDENTITY, cane, 5)
	tube([tip, c + Vector3(0, 0.15, 0)], [0.005, 0.005], Transform3D.IDENTITY, [Color("CDB27A")], 4)
	var N := func(i: int, j: int) -> Vector3:
		var u := i / 6.0
		var v := j / 6.0
		return Vector3(lerpf(corner[0].x, corner[1].x, u), c.y - 0.06 - 0.5 * u * (1.0 - u) * 4.0 * v * (1.0 - v), lerpf(corner[0].z, corner[2].z, v))
	var twine := Color("DDE3CE")
	for i in 7:
		for j in 6:
			tube([N.call(i, j), N.call(i, j + 1)], [0.0034, 0.0034], Transform3D.IDENTITY, [twine], 3)
			tube([N.call(j, i), N.call(j + 1, i)], [0.0034, 0.0034], Transform3D.IDENTITY, [twine], 3)
	for k in 4:
		lump(Vector3(0.05, 0.018, 0.02), at(c + Vector3(-0.06 + 0.04 * k, -0.49 + 0.012 * (k % 2), 0.03 * (k % 3)), k * 1.3), Color("C9D6DA"), 6, 3)
	solid()
	villager(deck + Vector3(0.1, 0.024, 0.0), PI, "C8553A")


func _houses() -> void:
	for q in [[2.9, -2.35, -0.35, 0.98], [4.1, -3.2, -0.15, 1.08], [5.4, -2.5, -0.6, 1.05], [5.9, -4.1, 0.1, 1.1]]:
		stilt_house(g(q[0], q[1]) - Vector3(0, 0.02, 0), q[2], q[3], 0.36, ["B78E5A", "A67C4C", "C49C66"][rng.randi() % 3])
	# Mats and cloth drying on a line between two of them, fish on a rack.
	start()
	var a := g(3.3, -1.75)
	var b := g(4.1, -1.95)
	for p in [a, b]:
		tube([p, p + Vector3(0, 0.42, 0)], [0.012, 0.01], Transform3D.IDENTITY, [Color("7C5E40")], 5)
	a.y += 0.4
	b.y += 0.4
	tube([a, b], [0.004, 0.004], Transform3D.IDENTITY, [Color("DCD2B8")], 3)
	for k in 5:
		var q := a.lerp(b, 0.1 + 0.17 * k)
		var d := (b - a) * 0.12
		var l := Vector3(0.01, -0.16 - 0.04 * (k % 2), 0)
		var col := Color(["3F8FB0", "F2B630", "E8D9B8", "C8453A", "7C9E5A"][k])
		two(q, q + d, q + d + l, col)
		two(q, q + d + l, q + l, tint(col, 0.94))
	solid()


## A longtail boat for goods, with a low arched roof of matting.
func _roofed(p: Vector3, yaw: float, s: float, key: String, band: String, load_ := true) -> void:
	longboat(p, yaw, s, key, band)
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	start()
	var R := func(x: float, k: int) -> Vector3:
		var a := PI * k / 6.0
		return Vector3(x, 0.07 + 0.13 * sin(a), -0.095 * cos(a))
	for i in 4:
		var x0 := -0.4 + i * 0.12
		for k in 6:
			var col := tint(Color(["C2A468", "B5965A"][i % 2]), 0.95 + 0.04 * (k % 3))
			two(xf * R.call(x0, k), xf * R.call(x0 + 0.122, k), xf * R.call(x0 + 0.122, k + 1), col)
			two(xf * R.call(x0, k), xf * R.call(x0 + 0.122, k + 1), xf * R.call(x0, k + 1), col)
	if load_:
		for k in 9:
			lump(Vector3(0.07, 0.06, 0.07) * s, at(xf * Vector3(0.12 + 0.07 * (k / 3), 0.065 + 0.03 * (k % 2), -0.045 + 0.045 * (k % 3))), Color(FRUIT[(k / 3 + int(p.x * 3.0)) % 5 if p.x > 0.0 else k / 3]), 6, 4)
	solid()


func _boats() -> void:
	# Drawn up on the mud, their bows up the shore.
	for q in [[1.62, -1.25, 0.35, 0.72, "6E8A5A", "E8B93C"], [2.3, -4.1, 0.5, 0.95, "8A5A38", "D8443C"], [3.0, -4.6, 0.65, 0.95, "4F8FB0", "F4EAD0"]]:
		longboat(Vector3(q[0], maxf(h(q[0], q[1]) + 0.05, water_y + 0.02), q[1]), q[2], q[3], q[4], q[5])
	# The traders: three boats side by side out on the river, talking prices.
	var w := water_y + 0.015
	var before: int = m.get_child_count()
	_roofed(Vector3(-0.6, w, -4.7), 0.12, 1.0, "8A5A38", "D8443C")
	villager(Vector3(-0.34, w + 0.05, -4.67), 0.2, "3F6FB0")
	_roofed(Vector3(0.15, w, -5.2), 0.02, 1.0, "7A6A48", "3F8A5A")
	folk(Vector3(0.0, w + 0.05, -5.2), 0.3, "E65C93", "4A5470", {hat = "cone", skin = "B07A50", bare = true, pose = "carry"})
	group(before, Vector3(0, w, -5.0), "glide", Vector4(0.02, 0.0, 0.0, 14.0))
	before = m.get_child_count()
	_barge(Vector3(-1.1, water_y + 0.02, -7.6), 0.0)
	group(before, Vector3(-1.1, w, -7.6), "glide", Vector4(0.085, 0.0, 0.0, 14.0))


## A river barge of the south: a high wooden hull, red bows with white eyes, a
## cabin aft with a green roof, heaped with rice husk.
func _barge(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	start()
	var n := 10
	var rows := []
	for k in n + 1:
		var t := float(k) / n
		var x := lerpf(-1.25, 1.3, t)
		var w := 0.3 * pow(sin(PI * clampf(t * 0.8 + 0.16, 0.0, 1.0)), 0.5)
		var sheer := 0.24 + 0.06 * pow(1.0 - t, 2.0) + 0.2 * pow(t, 3.5)
		rows.append([Vector3(x, sheer, -w), Vector3(x + 0.05 * t, -0.1, -w * 0.66), Vector3(x + 0.05 * t, -0.1, w * 0.66), Vector3(x, sheer, w)])
	for k in n:
		for q in [[0, 1], [2, 3]]:
			for part in 3:
				var f0 := part / 3.0
				var f1 := (part + 1) / 3.0
				var lo := 1 if q[0] == 0 else 2
				var hi := 0 if q[0] == 0 else 3
				var a: Vector3 = (rows[k][lo] as Vector3).lerp(rows[k][hi], f0)
				var b: Vector3 = (rows[k + 1][lo] as Vector3).lerp(rows[k + 1][hi], f0)
				var c: Vector3 = (rows[k + 1][lo] as Vector3).lerp(rows[k + 1][hi], f1)
				var d: Vector3 = (rows[k][lo] as Vector3).lerp(rows[k][hi], f1)
				var col := Color(["7C5738", "8E6642", "4F8FA0"][part])
				if k >= n - 2:
					col = Color("CF4436")
				two(xf * a, xf * b, xf * c, tint(col, 1.0 + 0.05 * (k % 2)))
				two(xf * a, xf * c, xf * d, tint(col, 1.0 + 0.05 * (k % 2)))
		two(xf * (rows[k][0] - Vector3(0, 0.03, 0)), xf * (rows[k + 1][0] - Vector3(0, 0.03, 0)), xf * (rows[k + 1][3] - Vector3(0, 0.03, 0)), Color("A98458"))
		two(xf * (rows[k][0] - Vector3(0, 0.03, 0)), xf * (rows[k + 1][3] - Vector3(0, 0.03, 0)), xf * (rows[k][3] - Vector3(0, 0.03, 0)), Color("A07C50"))
	# The eyes.
	for s in [-1.0, 1.0]:
		var e := Vector3(1.1, 0.235, 0.14 * s)
		var b := xf.basis * Basis(Vector3.UP, -0.62 * s)
		lump(Vector3(0.13, 0.075, 0.03), Transform3D(b, xf * (e + Vector3(0, 0, 0.02 * s))), Color("F8F4E8"), 8, 4)
		lump(Vector3(0.05, 0.05, 0.03), Transform3D(b, xf * (e + Vector3(0.01, 0, 0.032 * s))), Color("26242A"), 6, 4)
	# The cabin, its windows and roof.
	bb(Vector3(0.62, 0.28, 0.42), Transform3D(xf.basis, xf * Vector3(-0.74, 0.4, 0)), Color("E9DDB8"), 0.012)
	for k in 4:
		for s in [-1.0, 1.0]:
			bb(Vector3(0.095, 0.11, 0.012), Transform3D(xf.basis, xf * Vector3(-0.965 + k * 0.15, 0.43, 0.212 * s)), Color("3F6F78"), 0.003)
	bb(Vector3(0.74, 0.035, 0.52), Transform3D(xf.basis, xf * Vector3(-0.74, 0.555, 0)), Color("3F8A5A"), 0.01)
	tube([Vector3(-0.98, 0.57, 0.1), Vector3(-0.98, 0.72, 0.1)], [0.022, 0.02], xf, [Color("555A5C")], 6)
	# The load, under the edge of a blue sheet.
	for k in 5:
		lump(Vector3(0.36, 0.26, 0.42), Transform3D(xf.basis * Basis(Vector3.UP, k * 1.1), xf * Vector3(-0.2 + k * 0.23, 0.27 + 0.03 * (k % 2), 0)), Color("D9B86A" if k % 2 else "CFAC5C"), 9, 5)
	solid()
	villager(xf * Vector3(0.92, 0.34, 0.0), yaw, "D8443C", 0.0, 0)


# ---------------------------------------------------------------- plants

func _trees() -> void:
	plants()
	# The rock's forest, left; the shore's palms, right.
	for t in [[-3.5, -1.8, 1.0, 3.1], [-4.8, -3.4, 1.15, 3.3], [-3.9, -5.2, 1.05, 2.9]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 4)
	for t in [[-2.75, -2.1, 0.95], [-3.0, -3.6, 1.0], [-4.2, -0.95, 0.9]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[3.3, -1.15, 0.9], [4.9, -1.5, 1.0], [3.4, -3.3, 0.85], [-3.2, -1.0, 0.9], [5.0, -4.4, 1.0], [2.25, -2.9, 0.75]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[2.45, -1.75, 1.35, -0.32], [3.5, -2.35, 1.6, 0.25], [4.7, -2.7, 1.75, -0.2], [5.1, -3.5, 1.6, 0.3], [6.4, -3.2, 1.8, -0.25], [4.0, -1.2, 1.4, 0.2], [6.6, -1.6, 1.6, -0.2]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.06))
	for t in [[2.35, -0.85, 0.7, "E8443C"], [-2.4, -0.85, 0.75, "F0792E"], [3.0, -0.85, 0.75, "E65C93"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	for t in [[-2.5, -4.6, 0.9], [-5.6, -2.2, 1.0]]:
		bamboo(g(t[0], t[1]), t[2], 8, 2.1)
	var placed := 0
	var tries := 0
	while placed < 16 and tries < 900:
		tries += 1
		var z := rng.randf_range(-6.6, -2.0)
		var x := rng.randf_range(-6.5, -2.6)
		if _shut(x, z, 0.6):
			continue
		jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.9, 1.45), LEAF + LEAF_LIGHT)
		placed += 1
	plants_done(true)


func _reeds() -> void:
	plants(true)
	var z := -5.2
	while z < 4.0:
		if absf(z) > 0.95 and absf(z + 1.7) > 0.35 and rng.randf() < 0.85:
			var x := water_edge(1.0, z) + rng.randf_range(-0.05, 0.2)
			var p := Vector3(x, maxf(h(x, z), water_y) - 0.02, z)
			var c := pick(["8FAE4A", "7DA044", "A3B656"])
			for k in 8:
				leaf(p + dir_of(k * 1.9) * 0.03, dir_of(k * 1.9 + rng.randf()), rng.randf_range(0.2, 0.36), 0.011, 1.5, 0.75, tint(c, rng.randf_range(0.88, 1.1)), 3)
		z += rng.randf_range(0.14, 0.3)
	# Water hyacinth adrift in the slack water.
	for q in [[0.95, -1.35], [1.1, 1.35], [0.7, 1.75], [-1.1, 2.0], [0.5, -3.6]]:
		for k in 5:
			var p := Vector3(q[0] + rng.randf_range(-0.17, 0.17), water_y + 0.005, q[1] + rng.randf_range(-0.14, 0.14))
			broadleaf(p, 0.42, pick(["6FA84C", "5F9A45", "82B557"]), 5)
			if k % 2 == 0:
				for j in 4:
					two(p + Vector3(0, 0.08, 0), p + dir_of(j * 1.6) * 0.022 + Vector3(0, 0.12, 0), p + dir_of(j * 1.6 + 0.9) * 0.022 + Vector3(0, 0.12, 0), Color("B9A0DC"))
	plants_done()


func _front() -> void:
	# The rock's near corner; on the right the shore runs out in the mud.
	start()
	for q in [[0.06, 0.86, -0.3, 0.42], [0.02, 1.04, -0.75, 0.5], [0.16, 1.15, -0.46, 0.46], [-0.02, 1.24, -1.15, 0.5], [0.12, 0.82, -0.95, 0.42], [0.3, 1.35, -0.8, 0.5], [0.26, 1.4, -1.2, 0.5]]:
		mossy(Vector3(-half - q[0] - 0.1, TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.6, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	creepers(Vector3(-half - 0.02, TOP, 0.66), Vector3(-half - 0.12, TOP, 1.05), 8, 0.25, 0.8)
	creepers(Vector3(-half - 0.01, TOP, -0.66), Vector3(-half - 0.1, TOP, -1.3), 8, 0.25, 0.8)
	for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.42]]:
		fern_at(Vector3(-half - q[0], TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.4, 1.2, 1.0], [4.6, 1.25, 1.0], [5.6, 2.2, 1.1]]:
		banana(g(t[0], t[1]), t[2])
	plants_done()


# ---------------------------------------------------------------- far shore

func _far() -> void:
	# The far shore: a sandy lip, then grass under the trees.
	start()
	var n := 44
	var P := func(k: int, j: int) -> Vector3:
		var x := -11.0 + 22.0 * k / n
		return Vector3(x + 0.1 * sin(j * 5.0 + k), water_y + [-0.04, 0.07, 0.16, 0.5][j], -10.3 + 0.14 * sin(k * 1.7) - [0.0, 0.25, 0.7, 3.2][j])
	for k in n:
		for j in 3:
			var c := pick([["D9C593", "CDB783"], ["A9B96A", "B5BF74"], ["7FA658", "8BB062"]][j])
			tri3(P.call(k, j), P.call(k + 1, j), P.call(k + 1, j + 1), Vector3.UP, tint(c, rng.randf_range(0.96, 1.04)))
			tri3(P.call(k, j), P.call(k + 1, j + 1), P.call(k, j + 1), Vector3.UP, tint(c, rng.randf_range(0.96, 1.04)))
	done(true)
	var greens := ["6C9F55", "7BAC5E", "5E9150", "8AB868"]
	plants(true)
	for row in [[-11.6, 46, 0.62, greens], [-12.8, 40, 1.0, ["86B070", "93BA7A", "7AA468"]]]:
		for k in int(row[1]):
			var x := -10.5 + 21.0 * (k + rng.randf()) / float(row[1])
			var z: float = row[0] + rng.randf_range(-0.35, 0.35)
			var s: float = row[2] * rng.randf_range(0.8, 1.25)
			if absf(x - 2.3) < 0.8 and z > -12.2:
				continue
			crown(Vector3(x, water_y + 0.25 + s * 0.25, z), Vector3(1.25, 0.85, 1.0) * s, row[3], 4, 8)
	for q in [[-3.6, 1.0], [-0.6, 1.15], [0.2, 0.95], [4.0, 1.2], [6.6, 1.1]]:
		palm(Vector3(q[0], water_y + 0.2, -11.4), q[1], Vector3(rng.randf_range(-0.35, 0.35), 0, 0.1), Color("7FAA5C"))
	for q in [[-7.5, 3.6, 8.0, "A5C29C"], [-1.0, 2.5, 8.0, "B6CFAB"], [6.0, 4.0, 8.5, "A9C5A0"], [2.4, 3.0, 5.0, "C0D6B6"]]:
		lump(Vector3(q[2], q[1], 2.4), at(Vector3(q[0], water_y + 0.5, -16.0), 0.2), Color(q[3]), 11, 7)
	plants_done()
	# The golden stupa on the shore, a white wall and steps at its foot.
	_stupa(Vector3(2.3, water_y + 0.16, -11.1), 1.1)


## A bell-shaped stupa in gold on white terraces, as at Luang Prabang.
func _stupa(p: Vector3, s: float) -> void:
	var xf := at(p, 0.4).scaled_local(Vector3.ONE * s)
	start()
	for k in 3:
		bb(Vector3(0.95 - 0.2 * k, 0.12, 0.95 - 0.2 * k) * s, Transform3D(xf.basis.orthonormalized(), xf * Vector3(0, 0.05 + 0.11 * k, 0)), Color(["EFEAD9", "F8F4E6", "E9B83F"][k]), 0.01)
	tube([Vector3(0, 0.3, 0), Vector3(0, 0.42, 0), Vector3(0, 0.56, 0), Vector3(0, 0.66, 0), Vector3(0, 0.74, 0), Vector3(0, 0.95, 0), Vector3(0, 1.22, 0)],
		[0.24, 0.235, 0.17, 0.1, 0.085, 0.045, 0.008], xf, [Color(GOLD[0]), Color(GOLD[1]), Color(GOLD[0]), Color(GOLD[2]), Color(GOLD[1])], 10)
	for k in 4:
		var d := dir_of(PI / 4.0 + k * PI / 2.0) * 0.5
		tube([d + Vector3(0, 0.0, 0), d + Vector3(0, 0.14, 0), d + Vector3(0, 0.36, 0)], [0.06, 0.05, 0.005], xf, [Color("F8F4E6"), Color(GOLD[0])], 7)
	solid()


# ---------------------------------------------------------------- life

func _life() -> void:
	var w := water_y
	buffalo(Vector3(1.0, w - 0.12, 1.55), 2.7, 1.1, true)
	buffalo(Vector3(2.55, h(2.55, 1.3), 1.3), 2.9, 1.0, false, "6A6468")
	egret(Vector3(2.5, h(2.55, 1.3) + 0.31, 1.3), 2.6, 0.85)
	egret(Vector3(1.28, w + 0.01, -1.0), 2.7, 1.1)
	egret(Vector3(0.75, w, -2.0), 0.4, 1.0)
	# Down to the boats with their baskets; a child waving at the road.
	folk(g(2.5, -1.62), -1.9, "E8B93C", "4A5470", {hat = "cone", skin = "B07A50", bare = true, pose = "carry"})
	folk(g(2.78, -0.82), -0.5, "3F8FB0", "6A5A48", {hat = "hair", skin = "B07A50", bare = true, pose = "pick"})
	folk(g(3.6, 0.78), 1.3, "C8553A", "4A5470", {hat = "cone", skin = "B07A50", bare = true, pose = "walk"})
	macaque(Vector3(-half - 0.45, g(-half - 0.45, -0.75).y, -0.75), -0.4, 1.0, false)
	kingfisher(Vector3(-half - 0.55, TOP + 0.128, 0.315), 0.3, 1.15)
	var before: int = m.get_child_count()
	for q in [[-2.0, 0.95, -5.2], [-2.35, 1.08, -5.5], [-1.85, 1.16, -5.6]]:
		egret_flying(Vector3(q[0], q[1], q[2]), 0.12, 1.0)
	group(before, Vector3(-2.0, 0.95, -5.2), "glide", Vector4(0.42, 0.02, -0.03, 14.0))
	for q in [[-2.1, 0.4, -0.78, "3FA3E8", 1.4], [2.35, -0.55, 0.85, "F2A531", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])
