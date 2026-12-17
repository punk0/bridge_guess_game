## Leaning giant, the Mountain jungle's seventh place: a clear brown-green
## stream deep in the old lowland forest, as in Taman Negara or on Borneo. A
## tree of many hundred years has tipped over the road on the left and gone on
## growing: its trunk lies over the first half of the bridge (the scenario's
## `leaning`), propped with timbers, hung with ferns and orchids. Tapirs, a sun
## bear, a rafflesia in flower, a walkway of ropes high between two trees.
extends "res://world/jungle_life.gd"

const OLD_BARK := ["A08D70", "917F64", "AE9B7C", "87765C"]


func build() -> void:
	facets()
	rng.seed = 306
	unseen_out()
	noise.seed = 88
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -11.5
	out_x = 8.8
	grass_a = Color("3F7A38")
	grass_b = Color("306633")
	grass_c = Color("5C9440")
	litter = Color("7A5E3C")
	rock_a = Color("87927F")
	rock_b = Color("737E6D")
	wet_stone = Color("5E6B60")
	zones = [[-3.1, -0.95, 1.1], [2.45, -1.1, 0.35], [2.7, -2.5, 0.7], [-2.5, -2.6, 0.5], [3.3, 0.95, 0.4]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_stream()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0, 1.0], -8.0, 4.6)
	_giant_tree()
	_trees()
	_cover(210, -0.7, -6.5, 2.7)
	_cover(50, 0.72, 2.8, 2.3, 0.5, 0.85)
	_rafflesia(g(2.32, -0.95), 0.5)
	_rafflesia(g(2.62, -1.3), 0.42)
	_rafflesia(g(3.1, 0.85), 0.5)
	_walkway()
	_front()
	_far()
	_life()
	sunbeams([[Vector3(0.9, 2.3, -2.2), Vector3(1.7, -0.4, -2.6), 0.34], [Vector3(0.1, 2.3, -3.4), Vector3(1.0, -0.6, -3.8), 0.46], [Vector3(2.0, 2.3, -3.6), Vector3(2.9, 0.0, -4.0), 0.3], [Vector3(-1.5, 2.2, -4.6), Vector3(-0.5, -0.5, -5.0), 0.36]], Color("FFF0BC"), 0.2)


func _stone() -> Color:
	return pick(["87927F", "798471", "95A08B", "6E7967"])


func water_args() -> Array:
	return [Vector3(9.0, 0.02, 16.0), Vector3(0.2, water_y - 0.01, -3.2), Color("5C8F72")]


func centre(z: float) -> float:
	return 0.9 * sin(clampf(-z - 1.0, 0.0, 9.0) * 0.42) * smoothstep(1.0, 3.0, -z) + 0.1 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var w := half + 0.08 * sin(z * 2.0) * smoothstep(0.6, 1.2, absf(z)) - 0.65 * smoothstep(1.2, 5.0, -z)
	return lerpf(w, 0.2, smoothstep(-8.2, -9.6, z))


func level(z: float) -> float:
	# Two low steps over stones upstream.
	return water_y + (0.14 if z < -3.1 else 0.0) + (0.18 if z < -5.4 else 0.0)


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	return y + 0.5 * smoothstep(-3.0, -8.0, z) * smoothstep(0.6, 3.0, absf(xs - centre(z)) - cw(z))


func bank_run(_side: float, z: float) -> float:
	return 0.7 + 0.35 * smoothstep(-1.6, -4.0, z)


# ---------------------------------------------------------------- water

func _stream() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 16
	var still := []
	var bits := []
	# Water over the two steps, as flat faces sloping down.
	for step in [[-3.1, 0.14], [-5.4, 0.18]]:
		var z: float = step[0]
		var n := 9
		for k in n:
			var x0 := centre(z) + cw(z) * (-1.0 + 2.0 * k / n)
			var x1 := centre(z) + cw(z) * (-1.0 + 2.0 * (k + 1) / n)
			var w0 := 0.07 * sin(k * 1.9 + z)
			var w1 := 0.07 * sin((k + 1) * 1.9 + z)
			var hi := level(z - 0.3) - 0.001
			var lo := level(z + 0.3) + 0.006
			var col := Color(["CFE6DC", "B4D4C8", "DDEFE8"][k % 3])
			still.append([Vector3(x0, hi, z - 0.14), Vector3(x1, hi, z - 0.14), Vector3(x1, lo, z + 0.1 + w1), col])
			still.append([Vector3(x0, hi, z - 0.14), Vector3(x1, lo, z + 0.1 + w1), Vector3(x0, lo, z + 0.1 + w0), tint(col, 1.04)])
			for j in 3:
				var x := lerpf(x0, x1, rw.randf())
				bits.append([Vector3(x, hi + 0.004, z - 0.14), Vector3(x, lo + 0.006, z + 0.14), rw.randf_range(0.5, 0.8), [Vector3(-0.014, 0, 0), Vector3(0, 0, -0.06), Vector3(0.014, 0, 0), Vector3(0, 0, 0.09)], Vector3.UP, Color("FFFFFF")])
	# The water's own flat faces on the steps above the bridge's.
	for j in 14:
		var z0 := -3.2 - j * 0.42
		var z1 := z0 - 0.42
		if level(z0 - 0.04) != level(z1 - 0.04) and z0 < -5.35:
			z0 = -5.5
		elif level(z0 - 0.04) != level(z1 - 0.04):
			z1 = -5.4
		var y := level(z1 - 0.02) - 0.002
		for k in 7:
			var C := func(kk: int, zz: float, jj: int) -> Vector3:
				var off := 0.07 * sin(kk * 3.7 + jj * 2.9) if kk > 0 and kk < 7 else 0.0
				return Vector3(centre(zz) + (cw(zz) + 0.1) * (-1.0 + 2.0 * kk / 7.0) + off, y, zz + (off if jj > 0 else 0.0))
			var sh := [Color("6FA285"), Color("7DAD8E"), Color("689A7E"), Color("88B596")]
			still.append([C.call(k, z0, j), C.call(k + 1, z0, j), C.call(k + 1, z1, j + 1), sh[(k + j * 2) % 4]])
			still.append([C.call(k, z0, j), C.call(k + 1, z1, j + 1), C.call(k, z1, j + 1), sh[(k * 3 + j + 1) % 4]])
	glints(still, -8.0, 2.4, 90, ["A9CDAE", "C8DFBA", "94BE9F"], rw, 0.007)
	for k in 46:
		var z := rw.randf_range(-7.0, 1.2)
		var u := rw.randf_range(-0.8, 0.8)
		var z1 := z + rw.randf_range(0.8, 1.5)
		if absf(level(z) - level(z1)) > 0.01:
			continue
		drift(bits, Vector3(centre(z) + u * cw(z), level(z) + 0.008, z), Vector3(centre(z1) + u * cw(z1), level(z) + 0.008, z1), rw.randf_range(3.5, 6.5), rw, "EAF3E2", 0.85)
	run_water(still, bits)
	start()
	for z: float in [-3.1, -5.4]:
		for k in 7:
			var x := centre(z) + cw(z) * (-0.95 + 1.9 * (k + rng.randf() * 0.5) / 7.0)
			var s := rng.randf_range(0.14, 0.3)
			mossy(Vector3(x, level(z + 0.3) + 0.04, z + rng.randf_range(-0.08, 0.1)), Vector3(s * 1.3, s * 0.8, s), 0.55, level(z + 0.3) + 0.06)
	for q in [[-1.0, 1.7, 0.42], [0.9, 2.1, 0.5], [0.2, -1.9, 0.3], [0.95, -1.5, 0.36]]:
		mossy(Vector3(q[0], water_y + 0.02, q[1]), Vector3(q[2] * 1.3, q[2] * 0.6, q[2]), 0.55, water_y + 0.05)
	done(true).cast_shadow = SHADOW


# ---------------------------------------------------------------- the giant

## The trunk's line: from its tilted foot behind the road on the left, over the
## road, and on up to the right behind the bridge. [point, radius]
const TRUNK := [[Vector3(-1.75, -0.12, -1.35), 0.4], [Vector3(-1.5, 0.32, -0.95), 0.36], [Vector3(-1.12, 0.66, -0.5), 0.325], [Vector3(-0.62, 0.8, -0.14), 0.295],
	[Vector3(0.1, 0.83, 0.06), 0.275], [Vector3(0.85, 0.84, 0.1), 0.265], [Vector3(1.42, 0.88, 0.02), 0.25]]


func _giant_tree() -> void:
	# From the road's left end: a point at x 0 stands 60 px before the gap.
	var o := Vector3(-half - 0.32, TOP, 0.0)
	var pts := TRUNK.map(func(q): return o + q[0])
	var rr := TRUNK.map(func(q): return q[1])
	start()
	tube(pts, rr, Transform3D.IDENTITY, [Color(OLD_BARK[0]), Color(OLD_BARK[2]), Color(OLD_BARK[1])], 12)
	# Ridges of bark running along it.
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var p := []
		var w := []
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var sd := d.cross(Vector3.BACK).normalized()
			var up := d.cross(sd)
			var b := a + i * 0.1
			p.append((pts[i] as Vector3) + (sd * cos(b) + up * sin(b)) * float(rr[i]) * 0.9)
			w.append(float(rr[i]) * (0.2 + 0.05 * sin(k * 3.0 + i)))
		tube(p, w, Transform3D.IDENTITY, [Color(OLD_BARK[k % 4]), Color(OLD_BARK[(k + 1) % 4])], 5)
	# The torn-up plate of roots at its foot, some still holding on.
	var foot: Vector3 = pts[0]
	for k in 15:
		var a := TAU * k / 15.0
		var d := Vector3(cos(a) * 0.7 - 0.35, sin(a) * 0.85, -0.55 + 0.25 * sin(a * 2.0))
		var l := 0.75 + 0.2 * sin(k * 2.3)
		var q0 := foot + Vector3(cos(a) * 0.2, sin(a) * 0.2, 0)
		var q1 := q0 + d * l * 0.5 + Vector3(0, 0.05, 0.1)
		var q2 := q0 + d * l + Vector3(-0.08, -0.08, 0.0)
		q2.y = maxf(q2.y, h(q2.x, q2.z) - 0.08) if sin(a) < 0.3 else q2.y
		tube([q0, q1, q2], [0.13, 0.085, 0.03], Transform3D.IDENTITY, [Color(OLD_BARK[k % 4]), tint(Color(OLD_BARK[k % 4]), 0.9)], 6)
	# Great surface roots to the front, holding the bank.
	for q in [[-0.4, -0.62, 0.95, -0.66], [-0.1, -1.0, 1.3, -1.35], [-1.0, -0.5, -0.9, -0.62]]:
		var p := []
		var w := []
		for k in 6:
			var t := k / 5.0
			var x: float = foot.x + lerpf(0.0, q[2], t)
			var z: float = lerpf(-1.1, q[3], t) + 0.04 * sin(t * 9.0)
			p.append(Vector3(x, h(x, z) + 0.06 * (1.0 - t), z))
			w.append(0.1 * (1.0 - 0.75 * t))
		tube(p, w, Transform3D.IDENTITY, [Color(OLD_BARK[0]), Color(OLD_BARK[2])], 6)
	solid()
	# Two props of timber under it, beside the road on the bank, as people put
	# under an old tree they want to keep; a cloth tied round the trunk.
	start()
	for s in [-1.0, 1.0]:
		var base := Vector3(-half - 0.42, TOP - 0.05, 0.36 * s)
		var head := o + Vector3(-0.5 + 0.35, 0.62, 0.0) + Vector3(0.0, 0.0, 0.24 * s - 0.04)
		tube([base, head], [0.045, 0.04], Transform3D.IDENTITY, [Color("8A6A48")], 7)
		tube([base.lerp(head, 0.8), base.lerp(head, 0.92)], [0.055, 0.055], Transform3D.IDENTITY, [Color("D3B67C")], 7)
		lump(Vector3(0.2, 0.1, 0.18), at(base + Vector3(0, 0.05, 0)), Color("8F9A86"), 7, 4)
	bb(Vector3(0.13, 0.07, 0.74), at(o + Vector3(-0.13, 0.555, -0.02)), Color("7A5C3E"), 0.015)
	solid()
	start()
	for k in 2:
		var c := o + Vector3(0.0 + k * 0.075, 0.822, 0.032)
		var r := 0.35
		for j in 14:
			var a0 := TAU * j / 14.0
			var a1 := TAU * (j + 1) / 14.0
			var u0 := c + Vector3(0, cos(a0) * r, sin(a0) * r)
			var u1 := c + Vector3(0, cos(a1) * r, sin(a1) * r)
			var w := Vector3(0.033, 0, 0)
			var n := Vector3(0, cos(a0 + 0.2), sin(a0 + 0.2))
			var col := tint(Color(["F2A531", "E8443C"][k]), 0.95 + 0.07 * (j % 2))
			tri3(u0 - w, u1 - w, u1 + w, n, col)
			tri3(u0 - w, u1 + w, u0 + w, n, col)
	solid()
	_crown_and_guests(o, pts)


## Beyond the road the trunk forks and goes up, behind the bridge: limbs, its
## crown out of the picture, ferns and orchids along its back, moss, lianas.
func _crown_and_guests(o: Vector3, pts: Array) -> void:
	plants()
	var fork: Vector3 = pts[6]
	for q in [[0.55, 1.0, -0.75, 0.17], [0.15, 1.35, 0.3, 0.15], [0.95, 0.75, -1.5, 0.14], [-0.5, 1.4, -0.6, 0.13]]:
		var tip := fork + Vector3(q[0], q[1], q[2])
		tube([fork - Vector3(0.08, 0.02, 0), fork.lerp(tip, 0.5) + Vector3(0.03, 0.1, 0), tip], [q[3] * 1.25, q[3] * 0.8, q[3] * 0.45], Transform3D.IDENTITY, [Color(OLD_BARK[0]), Color(OLD_BARK[1])], 7)
		crown(tip + Vector3(0.1, 0.12, 0), Vector3(1.15, 0.45, 0.95), LEAF + ["4A8A3C"], 4, 8)
		for j in 4:
			var u := fork.lerp(tip, 0.55 + 0.13 * j) + Vector3(0, 0, rng.randf_range(-0.1, 0.0))
			if u.z > fork.z - 0.45:
				continue
			liana(u, u - Vector3(0.05, rng.randf_range(0.5, 1.1), 0.0), 0.0, 0.009)
	# Its limbs on the near side of the trunk grow up from its back.
	for q in [[-0.5, 0.0, -0.5, 1.35, -0.6], [0.35, 0.1, -0.1, 1.5, 0.2]]:
		var b := o + Vector3(q[0], 1.02, q[1])
		var tip := o + Vector3(q[2], 0.8 + q[3], q[4])
		tube([b, b.lerp(tip, 0.5) + Vector3(0.05, 0, 0), tip], [0.11, 0.075, 0.04], Transform3D.IDENTITY, [Color(OLD_BARK[2]), Color(OLD_BARK[0])], 6)
		crown(tip, Vector3(1.0, 0.42, 0.85), LEAF + ["4A8A3C"], 4, 8)
	for k in 9:
		var t := 0.22 + k * 0.083
		var i := mini(int(t * 6.0), 5)
		var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], t * 6.0 - i)
		var r := 0.29
		lump(Vector3(0.3, 0.1, 0.24), at(p + Vector3(0, r * 0.95, 0.06 * sin(k * 2.0)), k * 0.8), Color(MOSS), 7, 4)
		var q := p + Vector3(0.05, r * (0.9 if k % 2 else 0.6), 0.2 if k % 2 == 0 else -0.05)
		if k % 3 == 2:
			# An orchid: a few straps and a spray of flowers.
			for j in 5:
				leaf(q, dir_of(0.5 + j * 0.55), 0.17, 0.02, 0.8, 1.0, pick(LEAF_LIGHT), 3)
			for j in 5:
				var e := q + Vector3(0.02 * j, 0.13 - 0.018 * j, 0.06 + 0.02 * j)
				for f in 4:
					two(e, e + dir_of(f * 1.6) * 0.026 + Vector3(0, 0.01, 0.006), e + dir_of(f * 1.6 + 0.9) * 0.026 + Vector3(0, 0.01, 0.006), Color("E58BC0" if k < 4 else "F4D24C"))
		else:
			# A bird's nest fern.
			for j in 8:
				leaf(q, dir_of(j * 0.8 + k), 0.25, 0.036, 1.0, 0.95, pick(LEAF_LIGHT + LEAF), 3, 0.25)
	plants_done(true)
	plants(true)
	# Creepers hang from it away from the bridge: over the bank, and behind.
	creepers(o + Vector3(-1.2, 0.35, -0.55), o + Vector3(-0.75, 0.55, -0.35), 6, 0.2, 0.55)
	plants_done()


# ---------------------------------------------------------------- forest

func _trees() -> void:
	plants()
	for t in [[-4.2, -2.6, 1.2, 3.4], [3.5, -2.0, 1.15, 3.3], [4.6, -4.0, 1.25, 3.5], [-2.9, -4.6, 1.1, 3.2], [2.9, -5.2, 1.15, 3.3], [-5.4, -4.8, 1.2, 3.5], [5.6, -2.0, 1.1, 3.4]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 5)
	for t in [[2.3, -1.9, 0.9], [-2.3, -2.2, 0.95], [3.0, -3.4, 1.05], [-3.6, -1.6, 1.0], [4.3, -1.2, 0.95]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[2.9, -0.95, 0.8], [-4.0, -0.95, 0.9], [3.9, -3.0, 0.9]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[2.2, -0.85, 0.75, "E8443C"], [3.5, -0.85, 0.8, "E65C93"], [-2.5, -1.75, 0.75, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	for t in [[2.6, -3.0, 1.1, -0.2], [-3.4, -3.5, 1.2, 0.2], [5.0, -3.0, 1.3, -0.2]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.06))
	plants_done(true)
	plants()
	var placed := 0
	var tries := 0
	while placed < 28 and tries < 900:
		tries += 1
		var z := rng.randf_range(-8.5, -2.4)
		var x := rng.randf_range(-1.0, 1.0) * (3.4 - z * 0.5)
		if _shut(x, z, 0.55):
			continue
		jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.9, 1.5), LEAF + LEAF_LIGHT)
		placed += 1
	plants_done()


## The biggest flower there is: five thick red petals with pale warts round a
## deep bowl, straight on the ground; a bud like a cabbage beside it.
func _rafflesia(p: Vector3, s: float) -> void:
	start()
	var red := Color("C4402F")
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var d := dir_of(a)
		var sd := Vector3(-d.z, 0, d.x)
		var rows := [[0.07, 0.07, 0.05], [0.16, 0.115, 0.085], [0.26, 0.1, 0.07], [0.32, 0.04, 0.02]]
		for i in 3:
			var u: Array = rows[i]
			var v: Array = rows[i + 1]
			var a0: Vector3 = p + (d * u[0] - sd * u[1] + Vector3(0, u[2] - 0.02, 0)) * s
			var b0: Vector3 = p + (d * u[0] + Vector3(0, u[2] + 0.015, 0)) * s
			var c0: Vector3 = p + (d * u[0] + sd * u[1] + Vector3(0, u[2] - 0.02, 0)) * s
			var a1: Vector3 = p + (d * v[0] - sd * v[1] + Vector3(0, v[2] - 0.02, 0)) * s
			var b1: Vector3 = p + (d * v[0] + Vector3(0, v[2] + 0.015, 0)) * s
			var c1: Vector3 = p + (d * v[0] + sd * v[1] + Vector3(0, v[2] - 0.02, 0)) * s
			for t in [[a0, b0, b1, 0.95], [a0, b1, a1, 1.0], [b0, c0, c1, 1.06], [b0, c1, b1, 1.1]]:
				two(t[0], t[1], t[2], tint(red, t[3]))
		for w in [[0.13, 0.03], [0.19, -0.045], [0.23, 0.035], [0.28, -0.01]]:
			lump(Vector3(0.034, 0.014, 0.03) * s, at(p + (d * w[0] + sd * w[1] + Vector3(0, 0.094, 0)) * s), Color("F0CDB4"), 5, 3)
	var bowl := at(p).scaled_local(Vector3.ONE * s)
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		for q in [[0.09, 0.05, 0.105, 0.12, "B23A2B"], [0.105, 0.12, 0.06, 0.135, "D9644E"], [0.06, 0.135, 0.02, 0.07, "7A211C"]]:
			var u0: Vector3 = bowl * (dir_of(a0) * q[0] + Vector3(0, q[1], 0))
			var u1: Vector3 = bowl * (dir_of(a1) * q[0] + Vector3(0, q[1], 0))
			var v0: Vector3 = bowl * (dir_of(a0) * q[2] + Vector3(0, q[3], 0))
			var v1: Vector3 = bowl * (dir_of(a1) * q[2] + Vector3(0, q[3], 0))
			two(u0, u1, v1, tint(Color(q[4]), 1.0 + 0.05 * (k % 2)))
			two(u0, v1, v0, tint(Color(q[4]), 1.0 + 0.05 * (k % 2)))
	lump(Vector3(0.16, 0.15, 0.16) * s, at(p + Vector3(0.36, 0.05, 0.1) * s), Color("A85A42"), 8, 5)
	solid()


## High between two far trees, a rope walkway for visitors, someone on it.
func _walkway() -> void:
	var a := Vector3(-2.9, 0.95, -4.35)
	var b := Vector3(2.9, 0.95, -4.95)
	start()
	var n := 30
	var P := func(t: float) -> Vector3:
		return a.lerp(b, t) - Vector3(0, 0.34 * 4.0 * t * (1.0 - t), 0)
	var rope := Color("C9B68A")
	for s in [-1.0, 1.0]:
		for y in [0.0, 0.17]:
			var p := []
			for k in 11:
				p.append(P.call(k / 10.0) + Vector3(0, y, 0.07 * s))
			tube(p, _same(0.008, 11), Transform3D.IDENTITY, [rope], 4)
		for k in range(1, n):
			var q: Vector3 = P.call(float(k) / n) + Vector3(0, 0, 0.07 * s)
			tube([q, q + Vector3(0, 0.17, 0)], [0.004, 0.004], Transform3D.IDENTITY, [rope], 3)
	for k in n:
		bb(Vector3(0.12, 0.012, 0.15), at(P.call((k + 0.5) / n), 0.1), pick(["A98A5E", "9A7C52"]), 0.003)
	# A platform round each trunk.
	for q in [a, b]:
		for k in 8:
			var d := dir_of(TAU * k / 8.0)
			bb(Vector3(0.2, 0.025, 0.17), at(q + d * 0.2 - Vector3(0, 0.02, 0), -TAU * k / 8.0), pick(["A98A5E", "9A7C52"]), 0.004)
	solid()
	folk(P.call(0.66) + Vector3(0, 0.008, 0), -1.3, "E8963C", "5A6450", {hat = "brim", skin = "C08A62", pack = "3F7A6A"})


func _front() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for q in [[0.06, 0.86, -0.3, 0.4], [0.02, 1.04, -0.75, 0.46], [0.16, 1.15, -0.46, 0.42], [-0.02, 1.22, -1.0, 0.46], [0.12, 0.82, -0.82, 0.36]]:
			mossy(Vector3(side * (half + q[0] + 0.1), TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.65, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	for side: float in [-1.0, 1.0]:
		creepers(Vector3(side * (half + 0.02), TOP, 0.66), Vector3(side * (half + 0.12), TOP, 1.05), 7, 0.2, 0.6)
		for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.42], [0.35, 1.2, 0.0]]:
			fern_at(Vector3(side * (half + q[0]), TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.3, 1.2, 1.0], [4.5, 1.25, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-3.2, 1.0, 0.7, "F0792E"], [2.6, 0.9, 0.65, "E8443C"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done()


func _far() -> void:
	plants(true)
	for row in [[-9.4, 30, 0.95, ["5F9A52", "6EA85C", "528C4A"]], [-10.8, 26, 1.35, ["86B878", "93C284", "7AAE6E"]]]:
		for k in int(row[1]):
			var x := -9.0 + 18.0 * (k + rng.randf()) / float(row[1])
			var z: float = row[0] + rng.randf_range(-0.35, 0.35)
			var s: float = row[2] * rng.randf_range(0.8, 1.2)
			crown(Vector3(x, _floor_h(x, z) + s * 0.45, z), Vector3(1.25, 1.1, 1.0) * s, row[3], 5, 8)
	# Straight pale trunks of the great trees among them, going up out of sight.
	for k in 14:
		var x := -8.0 + 16.0 * (k + rng.randf() * 0.7) / 14.0
		var z := rng.randf_range(-10.2, -8.4)
		if absf(x - centre(z)) < 0.5:
			continue
		var r := rng.randf_range(0.11, 0.2)
		var y := _floor_h(x, z) - 0.1
		tube([Vector3(x, y, z), Vector3(x, y + 0.5, z), Vector3(x + 0.05, y + 4.0, z)], [r * 1.25, r, r * 0.8], Transform3D.IDENTITY, [Color("A8B596"), Color("B4C0A2")], 8)
		crown(Vector3(x, y + 3.6, z), Vector3(2.0, 0.8, 1.4), ["6FA862", "7DB56E"], 3, 8)
	plants_done()


# ---------------------------------------------------------------- life

func _life() -> void:
	var z := -1.75
	tapir(Vector3(water_edge(1.0, z) - 0.12, water_y - 0.03, z), 2.75, 1.0)
	tapir(Vector3(water_edge(1.0, -2.35) - 0.2, water_y - 0.04, -2.3), 3.5, 0.6, true)
	sun_bear(g(-2.5, -2.6), -0.5, 1.0)
	# A liana from the fork's far limb, and the gibbon on it.
	plants()
	liana(Vector3(0.2, 1.9, -1.6), Vector3(0.95, 0.62, -1.45), 0.12, 0.013)
	liana(Vector3(0.95, 0.62, -1.45), Vector3(1.9, 1.9, -1.8), 0.2, 0.013)
	plants_done(true)
	gibbon(Vector3(0.95, 0.6, -1.44), 0.2, 1.0)
	hornbill(Vector3(-half + 0.05, TOP + 1.1, 0.12), 0.3, 1.05)
	frog(Vector3(half + 0.55, TOP + 0.13, 0.315), 2.8, 1.1)
	villager(g(3.1, -0.72), 2.6, "3C7A66", 0.0, 0)
	var before: int = m.get_child_count()
	for q in [[1.4, 1.0, -5.6], [1.75, 1.12, -5.9], [1.95, 0.95, -5.5]]:
		parakeet(Vector3(q[0], q[1], q[2]), PI - 0.1, 1.15, 0.3)
	group(before, Vector3(1.4, 1.0, -5.6), "glide", Vector4(-0.46, 0.02, 0.0, 14.0))
	for q in [[2.35, 0.42, -0.72, "3FA3E8", 1.4], [-2.1, 0.36, 0.8, "F2A531", -1.5], [0.5, -0.35, -1.2, "F4D24C", 1.2]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.85)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])


## A Malayan tapir, heading along +x before turning: black, a white saddle from
## the shoulders back, a short trunk of a nose; its young striped and spotted.
func tapir(p: Vector3, yaw: float, s := 1.0, young := false) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var dark := Color("3B3A3E") if not young else Color("6A4C36")
	var pale := Color("EFEDE4") if not young else Color("8A6748")
	start()
	tube([Vector3(-0.24, 0.215, 0), Vector3(-0.17, 0.235, 0), Vector3(-0.04, 0.24, 0), Vector3(0.06, 0.235, 0), Vector3(0.15, 0.235, 0)], [0.075, 0.112, 0.118, 0.104, 0.08], xf, [pale, pale, pale, dark], 9)
	tube([Vector3(0.13, 0.245, 0), Vector3(0.22, 0.29, 0)], [0.075, 0.054], xf, [dark], 8)
	tube([Vector3(0.2, 0.305, 0), Vector3(0.27, 0.29, 0), Vector3(0.335, 0.262, 0), Vector3(0.36, 0.215, 0)], [0.052, 0.046, 0.028, 0.016], xf, [tint(dark, 1.12), dark, tint(dark, 1.2)], 8)
	for sg in [-1.0, 1.0]:
		lump(Vector3(0.028, 0.058, 0.04), Transform3D(xf.basis, xf * Vector3(0.185, 0.362, 0.036 * sg)), dark, 6, 4)
		lump(Vector3(0.014, 0.016, 0.026), Transform3D(xf.basis, xf * Vector3(0.185, 0.388, 0.036 * sg)), Color("F4F1E6"), 5, 3)
		lump(Vector3.ONE * 0.013, Transform3D(xf.basis, xf * Vector3(0.262, 0.312, 0.04 * sg)), Color("121216"), 5, 3)
		for x in [-0.18, 0.1]:
			tube([Vector3(x, 0.17, 0.058 * sg), Vector3(x + 0.01, 0.085, 0.06 * sg), Vector3(x + 0.012, 0.0, 0.06 * sg)], [0.046, 0.03, 0.03], xf, [dark, tint(dark, 1.1)], 7)
		if young:
			for r in 3:
				for k in 6:
					lump(Vector3(0.04, 0.014, 0.012), Transform3D(xf.basis, xf * Vector3(-0.2 + k * 0.062, 0.19 + r * 0.045, (0.112 - 0.018 * r) * sg)), Color("EBDDBE"), 5, 3)
	solid()


## A sun bear standing up to sniff: short black fur, a tan muzzle, the orange
## crescent on its chest.
func sun_bear(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("34322F")
	var tan := Color("D9A566")
	start()
	tube([Vector3(-0.02, 0.08, 0), Vector3(-0.025, 0.16, 0), Vector3(-0.005, 0.27, 0), Vector3(0.01, 0.335, 0)], [0.082, 0.1, 0.085, 0.056], xf, [c, tint(c, 1.15), c], 9)
	lump(Vector3(0.125, 0.118, 0.13), Transform3D(xf.basis, xf * Vector3(0.025, 0.4, 0)), tint(c, 1.12), 9, 6)
	lump(Vector3(0.078, 0.056, 0.068), Transform3D(xf.basis, xf * Vector3(0.086, 0.386, 0)), tan, 7, 4)
	lump(Vector3(0.024, 0.02, 0.03), Transform3D(xf.basis, xf * Vector3(0.124, 0.394, 0)), Color("1E1B1B"), 6, 3)
	# The crescent: a bow of pale orange flat on the chest.
	for k in 6:
		var a := lerpf(-1.1, 1.1, k / 5.0)
		lump(Vector3(0.022, 0.03, 0.034), Transform3D(xf.basis, xf * Vector3(0.076 + 0.006 * cos(a), 0.275 - 0.045 * cos(a), 0.056 * sin(a))), Color("F0AC4C"), 5, 3)
	for sg in [-1.0, 1.0]:
		lump(Vector3(0.022, 0.034, 0.036), Transform3D(xf.basis, xf * Vector3(0.0, 0.452, 0.052 * sg)), c, 6, 4)
		lump(Vector3.ONE * 0.013, Transform3D(xf.basis, xf * Vector3(0.078, 0.42, 0.032 * sg)), Color("17161A"), 5, 3)
		tube([Vector3(0.0, 0.3, 0.075 * sg), Vector3(0.055, 0.215, 0.1 * sg), Vector3(0.1, 0.2, 0.07 * sg)], [0.036, 0.03, 0.026], xf, [c, tint(c, 1.15)], 7)
		tube([Vector3(-0.015, 0.11, 0.055 * sg), Vector3(0.01, 0.05, 0.065 * sg), Vector3(0.005, 0.015, 0.065 * sg)], [0.05, 0.036, 0.034], xf, [c], 7)
		lump(Vector3(0.09, 0.034, 0.056), Transform3D(xf.basis, xf * Vector3(0.028, 0.016, 0.066 * sg)), tint(c, 1.2), 7, 4)
	solid()
