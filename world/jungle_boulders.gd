## Three boulders, the Mountain jungle's third place: a wide, shallow, clear
## river at noon among limestone towers, as in Thailand, Laos or Vietnam. Three
## flat rocks stand in it at uneven distances (the scenario's `piers`), white
## water round them. Behind: the towers, sheer and grey with forest on their
## heads, rising straight from the river; bamboo, a sandbank with elephants
## bathing, a raft with a fisherman and his lamp, a painted temple roof.
extends "res://world/jungle_river.gd"

const LIME := ["D5D3C4", "C4C4B6", "E2DFD0", "B4B7AB"]
const LIME_STAIN := ["A08F78", "8C948C", "BBA88A"]


func build() -> void:
	facets()
	rng.seed = 131
	unseen_out()
	noise.seed = 52
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -13.0
	out_x = 9.0
	grass_a = Color("5C9440")
	grass_b = Color("4A803C")
	grass_c = Color("7FAE4A")
	litter = Color("A98F5E")
	rock_a = Color("A3A99B")
	rock_b = Color("8F978B")
	wet_stone = Color("75837B")
	zones = [[3.35, -4.4, 1.5], [-4.2, -5.6, 1.2], [-3.75, -4.1, 0.95], [-3.5, -3.1, 0.6], [-3.1, -1.15, 0.35]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_river()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0, 1.0], -9.0, 4.6)
	for p: Dictionary in piers:
		_boulder(p.x, p.top, p.hw)
	_rapids()
	_towers()
	_sandbank()
	_pavilion()
	_trees()
	_cover(170, -0.7, -6.0, 2.6)
	_cover(46, 0.72, 2.8, 2.3, 0.5, 0.85)
	_front()
	_life()


func _stone() -> Color:
	return pick(["A0A698", "90978A", "B0B4A6", "878F83"])


func water_args() -> Array:
	return [Vector3(13.0, 0.02, 17.5), Vector3(0.0, water_y - 0.01, -3.8), Color("3FA398")]


func centre(z: float) -> float:
	return -0.95 * smoothstep(1.0, 8.0, -z) + 0.1 * sin(z * 0.8) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var w := half + 0.08 * sin(z * 1.9) * smoothstep(0.6, 1.2, absf(z)) + 0.25 * smoothstep(1.5, 5.0, -z)
	return lerpf(w, 0.1, smoothstep(-9.2, -10.6, z))


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	y = lerpf(y, water_y + 0.5 + 0.08 * noise.get_noise_2d(xs, z), smoothstep(-1.2, -3.6, z))
	return y


func bank_run(side: float, z: float) -> float:
	return 0.7 + (0.5 if side > 0.0 else 0.2) * smoothstep(-2.0, -4.5, z)


# ---------------------------------------------------------------- water

func _river() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 9
	var still := []
	var bits := []
	glints(still, -9.0, -0.8, 110, ["8FD3C5", "B5E6DA", "6FC0B4", "D5F2EA"], rw, 0.006)
	for k in 70:
		var z := rw.randf_range(-8.0, 1.4)
		var u := rw.randf_range(-0.9, 0.9)
		var z1 := z + rw.randf_range(1.1, 2.0)
		var x0 := centre(z) + u * cw(z)
		# Not through a rock.
		if piers.any(func(p): return absf(p.x - x0) < p.hw + 0.1) and z1 > -1.0:
			continue
		drift(bits, Vector3(x0, water_y + 0.009, z), Vector3(centre(z1) + u * cw(z1), water_y + 0.009, z1), rw.randf_range(2.4, 4.2), rw)
	# White water splitting round each rock and closing behind it.
	for p: Dictionary in piers:
		for sg: float in [-1.0, 1.0]:
			for k in 9:
				var a := Vector3(p.x + sg * 0.03, water_y + 0.014, -1.02 + 0.05 * (k % 3))
				var b := Vector3(p.x + sg * (p.hw + 0.1 + 0.02 * (k % 3)), water_y + 0.014, -0.42)
				var c := Vector3(p.x + sg * (p.hw + 0.07), water_y + 0.014, 0.75)
				var d := Vector3(p.x + sg * 0.08, water_y + 0.014, 1.9)
				for q in [[a, b, 0.75], [b, c, 1.15], [c, d, 1.5]]:
					drift(bits, q[0], q[1], q[2] * rw.randf_range(0.85, 1.15), rw, "F6FCFA", 1.15)
	run_water(still, bits)


## A rock in the river, flat on top; across the bridge it keeps inside the
## simulation's outline (hw wide at the bed, 0.8 of it at the top).
func _boulder(cx: float, top: float, hw: float) -> void:
	start()
	var sides := 14
	var rows := [[top, 0.8, 0.5], [top - 0.05, 0.9, 0.6], [water_y + 0.015, 0.94, 0.7], [bed_y, 1.0, 0.8]]
	var P := func(j: int, kk: int) -> Vector3:
		var k := posmod(kk, sides)
		var a := TAU * (k + 0.5 * (j % 2)) / sides
		var q: Array = rows[j]
		var dent := 1.0 - 0.1 * absf(sin(k * 2.7 + j * 1.3 + cx * 5.0))
		# Squarish: its sides run along the stream.
		var cx_ := signf(cos(a)) * pow(absf(cos(a)), 0.6)
		var cz := signf(sin(a)) * pow(absf(sin(a)), 0.8)
		return Vector3(cx + cx_ * hw * q[1] * (dent if absf(cz) > 0.55 else 1.0 - 0.25 * (1.0 - dent)), q[0] + (0.012 * sin(k * 3.3 + cx) - 0.012 if j < 2 else 0.0), cz * q[2] * dent)
	for j in 3:
		for k in sides:
			var o := j % 2
			for t in [[P.call(j, k), P.call(j, k + 1), P.call(j + 1, k + o)], [P.call(j + 1, k), P.call(j + 1, k + 1), P.call(j, k + 1 - o)]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				if n.dot(mid - Vector3(cx, mid.y - 0.05, 0)) < 0.0:
					n = -n
				var col := _stone()
				if mid.y < water_y + 0.03:
					col = wet_stone
				tri3(t[0], t[1], t[2], n, tint(col, rng.randf_range(0.94, 1.08)))
	# Its top, cut across into small faces: worn pale in the middle, moss at
	# the ends up and down the stream.
	var In := func(kk: int, f: float) -> Vector3:
		var k := posmod(kk, sides)
		var e: Vector3 = P.call(0, k)
		return Vector3(cx + (e.x - cx) * f, top + 0.006 * sin(k * 5.1 + f * 9.0) - 0.005, e.z * f)
	for k in sides:
		var ts := [[P.call(0, k), P.call(0, k + 1), In.call(k, 0.62)], [In.call(k, 0.62), In.call(k + 1, 0.62), P.call(0, k + 1)]]
		if k % 2 == 0:
			ts.append_array([[In.call(k, 0.62), In.call(k + 1, 0.62), In.call(k + 1, 0.2)], [In.call(k + 1, 0.62), In.call(k + 2, 0.62), In.call(k + 1, 0.2)],
				[In.call(k + 1, 0.2), In.call(k + 2, 0.62), In.call(k + 3, 0.2)], [In.call(k + 1, 0.2), In.call(k + 3, 0.2), Vector3(cx, top - 0.003, 0)]])
		for t in ts:
			var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			var col := _stone().lightened(0.1)
			if absf(mid.z) > 0.26 and noise.get_noise_2d(mid.x * 9.0, mid.z * 9.0) > -0.08:
				col = pick(["7C9A52", "6C8C48"])
			tri3(t[0], t[1], t[2], Vector3.UP, tint(col, rng.randf_range(0.95, 1.05)))
	done(true).cast_shadow = SHADOW
	# Smaller ones against it up and down the stream, ferns in the cracks.
	start()
	for q in [[-0.03, -0.86, 0.34], [0.12, -0.72, 0.24], [0.05, 0.84, 0.26], [-0.12, 0.74, 0.2]]:
		mossy(Vector3(cx + q[0], water_y + q[2] * 0.12, q[1]), Vector3(q[2] * 1.1, q[2] * 0.9, q[2]), 0.45, water_y + 0.035)
	done(true).cast_shadow = SHADOW
	plants(true)
	for q in [[0.06, -0.6, 0.5], [-0.1, 0.62, 0.42]]:
		fern_at(Vector3(cx + q[0], top - 0.02, q[1]), q[2], Color("6FA544"), 7)
	plants_done()


## Stones all across the river upstream, where it runs white.
func _rapids() -> void:
	start()
	for k in 34:
		var z := -2.5 - 0.5 * sin(k * 2.1) - 0.12 * (k % 4)
		var x := centre(z) + (-0.95 + 1.9 * (k + rng.randf()) / 34.0) * cw(z)
		var s := rng.randf_range(0.13, 0.36)
		if Vector2(x - 0.55, z + 3.2).length() < 0.62 or Vector2(x - 1.2, z + 3.55).length() < 0.42:
			continue
		mossy(Vector3(x, water_y + 0.01, z), Vector3(s * 1.25, s * 0.85, s), 0.35, water_y + 0.045)
	for q in [[-1.55, 1.7, 0.34], [0.85, 2.0, 0.3], [1.85, 1.5, 0.26], [-0.3, 2.7, 0.36]]:
		mossy(Vector3(q[0], water_y + 0.01, q[1]), Vector3(q[2] * 1.25, q[2] * 0.9, q[2]), 0.4, water_y + 0.045)
	done(true).cast_shadow = SHADOW
	start()
	for k in 60:
		var z := -2.42 - 0.5 * sin((k % 34) * 2.1) + rng.randf_range(0.02, 0.2)
		var x := centre(z) + rng.randf_range(-0.95, 0.95) * cw(z)
		var s := rng.randf_range(0.05, 0.12)
		lump(Vector3(s * 1.7, s * 0.4, s), at(Vector3(x, water_y + 0.008, z), rng.randf_range(-0.4, 0.4)), Color(FOAM if k % 3 else "D5EEEA"), 5, 3)
	done(true, 2)


# ---------------------------------------------------------------- the towers

## One limestone tower: sheer sides in tall faces, bands and stains, leaning a
## little, overhanging over its foot; forest on its head and on its ledges.
func _tower(c: Vector3, r: float, hh: float, pale := 0.0, sides := 15) -> void:
	var rows := 8
	var P := func(j: int, kk: int) -> Vector3:
		var k := posmod(kk, sides)
		var t := float(j) / rows
		var a := TAU * (k + 0.5 * (j % 2)) / sides
		var w := 1.0 + 0.1 * sin(t * 7.0 + c.x * 3.0) - 0.3 * t * t - 0.14 * pow(t, 8.0) - 0.12 * exp(-t * 14.0)
		w *= 0.86 + 0.22 * noise.get_noise_2d(k * 2.3 + c.x * 9.0, t * 3.0 + c.z * 5.0) + 0.1 * sin(k * 2.4 + c.x)
		if j == rows:
			w *= 0.5
		return c + Vector3(cos(a) * r * w + 0.1 * r * t * sin(c.x * 5.0), hh * (t + (0.03 * sin(k * 3.1 + j) if j > 0 and j < rows else 0.0)), sin(a) * r * w * 0.9)
	start()
	var fade := Color("C9DFDC")
	for j in rows:
		for k in sides:
			var o := j % 2
			for t in [[P.call(j, k), P.call(j, k + 1), P.call(j + 1, k + o)], [P.call(j + 1, k), P.call(j + 1, k + 1), P.call(j, k + 1 - o)]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if n.length_squared() < 1e-14:
					continue
				n = n.normalized()
				var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				if n.dot(mid - Vector3(c.x, mid.y, c.z)) < 0.0:
					n = -n
				var col := pick(LIME)
				var st := noise.get_noise_2d(k * 31.0 + c.x * 7.0, mid.y * 1.3)
				if st > 0.08:
					col = col.lerp(pick(LIME_STAIN), 0.75)
				if n.y > 0.35 or noise.get_noise_2d(mid.x * 4.0 + 70.0, mid.y * 5.0) > 0.2:
					col = pick(["6FA050", "5F9048", "80AE58"])
				tri3(t[0], t[1], t[2], n, tint(col, rng.randf_range(0.95, 1.05)).lerp(fade, pale))
	done(true, 2)
	plants(true)
	var greens := []
	for g_ in ["4E8A42", "5F9B49", "72AC52", "3F7A3E"]:
		greens.append(Color(g_).lerp(fade, pale).to_html(false))
	for k in 7:
		var a := k * 2.4
		var q := c + Vector3(cos(a) * r * 0.36 + 0.1 * r * sin(c.x * 5.0), hh * 0.985 + 0.05 * r * sin(k), sin(a) * r * 0.34)
		crown(q, Vector3(0.78, 0.55, 0.75) * r, greens, 3, 7)
	for k in 5:
		var a := rng.randf_range(0.1, 3.0)
		var t := rng.randf_range(0.15, 0.85)
		crown(c + Vector3(cos(a) * r * 0.7 * (1.0 - 0.34 * t * t), hh * t, sin(a) * r * 0.6 * (1.0 - 0.34 * t * t)), Vector3(0.28, 0.24, 0.26) * r, greens, 4, 6)
	for k in 12:
		var a := TAU * k / 12.0
		crown(c + Vector3(cos(a) * r * 1.05, 0.12 * r, sin(a) * r * 1.0), Vector3(0.6, 0.45, 0.5) * minf(r, 1.1), greens, 2, 7)
	plants_done()


func _towers() -> void:
	var y := water_y + 0.35
	# [x, z, radius, height, how far in the haze].
	for q in [[-4.5, -8.3, 1.15, 3.6, 0.0], [2.85, -9.2, 1.1, 3.3, 0.0], [5.4, -7.6, 1.2, 4.0, 0.0], [-1.95, -10.8, 1.0, 2.7, 0.12], [0.5, -12.4, 1.15, 3.1, 0.22],
			[-6.9, -11.5, 1.6, 4.6, 0.2], [7.8, -11.5, 1.7, 4.4, 0.2], [-3.6, -14.2, 1.3, 3.6, 0.42], [3.6, -14.0, 1.4, 4.2, 0.4], [-0.9, -16.5, 1.6, 4.0, 0.58], [6.0, -16.5, 1.8, 5.0, 0.6], [-7.5, -16.5, 1.9, 5.2, 0.6]]:
		_tower(Vector3(q[0], y - 0.25, q[1]), q[2], q[3], q[4])
	# Forest along the far shore at their feet.
	plants(true)
	for k in 44:
		var x := -9.0 + 18.0 * (k + rng.randf()) / 44.0
		var z := rng.randf_range(-11.4, -10.2)
		if absf(x - centre(z)) < cw(z) - 0.1:
			continue
		crown(Vector3(x, _floor_h(x, z) + 0.25, z), Vector3(1.05, 0.75, 0.9) * rng.randf_range(0.7, 1.1), ["5F9C4C", "6FAA55", "528F48"], 4, 7)
	plants_done()


# ---------------------------------------------------------------- the sides

## A sandbank at the right, elephants in the shallows off it.
func _sandbank() -> void:
	start()
	var c := Vector3(centre(-4.4) + cw(-4.4) - 0.1, water_y + 0.015, -4.4)
	var n := 16
	for ring_ in 3:
		var r0 := [0.0, 0.5, 0.85][ring_] as float
		var r1 := [0.5, 0.85, 1.15][ring_] as float
		var y0 := [0.09, 0.07, 0.035][ring_] as float
		var y1 := [0.07, 0.035, -0.04][ring_] as float
		for k in n:
			var E := func(kk: int, r: float, y: float) -> Vector3:
				var a := TAU * (kk % n) / n
				var w := 1.0 + 0.11 * sin((kk % n) * TAU / n * 3.0 + 0.7) + 0.04 * sin((kk % n) * 2.9)
				return c + Vector3(cos(a) * r * 1.25 * w, y, sin(a) * r * 0.95 * w)
			var col := Color(["EAD9A8", "E2CE9A", "F0E2B6"][(k + ring_) % 3]) if ring_ < 2 else Color("CDB98A")
			tri3(E.call(k, r0, y0), E.call(k, r1, y1), E.call(k + 1, r1, y1), Vector3.UP, tint(col, rng.randf_range(0.97, 1.03)))
			if ring_ > 0:
				tri3(E.call(k, r0, y0), E.call(k + 1, r1, y1), E.call(k + 1, r0, y0), Vector3.UP, col)
	done(true)
	var w := water_y
	elephant(Vector3(0.55, w - 0.15, -3.2), 2.85, 1.0, true)
	elephant(Vector3(1.2, w - 0.08, -3.55), 3.35, 0.62, false)
	elephant(Vector3(c.x + 0.35, w + 0.06, -4.55), 2.6, 1.08, false)


## An Asian elephant, heading along +x before turning: domed head, small ears,
## a humped back. `spray`: the trunk is up, water falling from it.
func elephant(p: Vector3, yaw: float, s := 1.0, spray := false) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("8D8A90")
	var pink := Color("C3A29C")
	start()
	tube([Vector3(-0.31, 0.36, 0), Vector3(-0.2, 0.4, 0), Vector3(-0.02, 0.43, 0), Vector3(0.16, 0.41, 0)], [0.12, 0.175, 0.19, 0.14], xf, [c, tint(c, 1.06), c], 9)
	lump(Vector3(0.25, 0.27, 0.23), Transform3D(xf.basis, xf * Vector3(0.29, 0.48, 0)), tint(c, 1.04), 9, 6)
	for sg in [-1.0, 1.0]:
		lump(Vector3(0.13, 0.13, 0.11), Transform3D(xf.basis, xf * Vector3(0.28, 0.575, 0.045 * sg)), tint(c, 1.07), 7, 4)
		# The ear, hanging, pink at its edge.
		var e := [Vector3(0.245, 0.55, 0.105 * sg), Vector3(0.14, 0.53, 0.17 * sg), Vector3(0.125, 0.41, 0.18 * sg), Vector3(0.2, 0.36, 0.14 * sg), Vector3(0.265, 0.44, 0.11 * sg)]
		for k in range(1, 4):
			two(xf * e[0], xf * e[k], xf * e[k + 1], tint(c.lerp(pink, 0.18 * k), 0.94))
		lump(Vector3.ONE * 0.018, Transform3D(xf.basis, xf * Vector3(0.375, 0.505, 0.075 * sg)), Color("26242A"), 5, 3)
		for x in [-0.22, 0.13]:
			tube([Vector3(x, 0.34, 0.095 * sg), Vector3(x + 0.012, 0.17, 0.1 * sg), Vector3(x, 0.0, 0.1 * sg)], [0.074, 0.054, 0.056], xf, [c, tint(c, 0.9)], 7)
		tube([Vector3(0.38, 0.42, 0.055 * sg), Vector3(0.44, 0.37, 0.065 * sg), Vector3(0.49, 0.385, 0.065 * sg)], [0.014, 0.011, 0.004], xf, [Color("F2EBDA")], 5)
	if spray:
		tube([Vector3(0.38, 0.47, 0), Vector3(0.48, 0.42, 0), Vector3(0.55, 0.5, 0), Vector3(0.53, 0.64, 0), Vector3(0.46, 0.7, 0)], [0.055, 0.042, 0.032, 0.026, 0.021], xf, [tint(c, 1.02), c.lerp(pink, 0.2)], 7)
		for k in 26:
			var t := float(k % 13) / 12.0
			var sd := 1.0 if k < 13 else 0.55
			var q := Vector3(0.45 - 0.42 * t * sd, 0.73 + 0.42 * t - 0.72 * t * t, (0.05 * sin(k * 2.0)))
			lump(Vector3.ONE * (0.03 - 0.012 * t), Transform3D(xf.basis, xf * q), Color("E8F6F4"), 5, 3)
	else:
		tube([Vector3(0.38, 0.47, 0), Vector3(0.455, 0.36, 0), Vector3(0.465, 0.2, 0), Vector3(0.5, 0.1, 0), Vector3(0.55, 0.09, 0)], [0.055, 0.043, 0.031, 0.024, 0.019], xf, [tint(c, 1.02), c.lerp(pink, 0.14)], 7)
	tube([Vector3(-0.36, 0.42, 0), Vector3(-0.4, 0.3, 0), Vector3(-0.395, 0.19, 0)], [0.016, 0.011, 0.018], xf, [tint(c, 0.9)], 5)
	solid()


## A small temple hall under the towers at the left: white walls, red and green
## roofs one over the other, gold along their edges.
func _pavilion() -> void:
	var p := g(-4.2, -5.6)
	var xf := at(p, 0.42).scaled_local(Vector3.ONE * 1.25)
	var put := func(size: Vector3, c: Vector3, key: String) -> void:
		bb(size * 1.25, Transform3D(xf.basis.orthonormalized(), xf * c), Color(key), 0.006)
	start()
	put.call(Vector3(0.95, 0.1, 1.35), Vector3(0, 0.03, 0), "D8D2C2")
	put.call(Vector3(0.6, 0.36, 0.95), Vector3(0, 0.26, -0.05), "F5F0E2")
	put.call(Vector3(0.16, 0.26, 0.02), Vector3(0, 0.21, 0.43), "8E2F2A")
	for x in [-0.36, 0.36]:
		for k in 5:
			put.call(Vector3(0.045, 0.36, 0.045), Vector3(x, 0.26, -0.56 + k * 0.28), "B8402F")
	for k in 3:
		var w := 0.5 - 0.13 * k
		var y := 0.43 + 0.12 * k
		var dz := 0.72 - 0.12 * k
		for sg in [-1.0, 1.0]:
			var a := Vector3(sg * w, y, 0)
			var b := Vector3(sg * maxf(0.0, w - 0.3), y + 0.25, 0)
			if k == 2:
				b = Vector3(0, y + 0.3, 0)
			var lip := a.lerp(b, 0.18)
			for q in [[a, lip, "E9B83F"], [lip, b, "C9472F" if k != 1 else "3F8A5A"]]:
				two(xf * (q[0] + Vector3(0, 0, -dz)), xf * (q[0] + Vector3(0, 0, dz)), xf * (q[1] + Vector3(0, 0, dz)), Color(q[2]))
				two(xf * (q[0] + Vector3(0, 0, -dz)), xf * (q[1] + Vector3(0, 0, dz)), xf * (q[1] + Vector3(0, 0, -dz)), tint(Color(q[2]), 0.95))
			for z in [-dz, dz]:
				tube([xf * (a + Vector3(0.05 * sg, 0.035, z)), xf * (a + Vector3(0, 0.005, z)), xf * (a.lerp(b, 0.5) + Vector3(0, -0.01, z)), xf * (b + Vector3(0, 0.02, z))], [0.008, 0.015, 0.015, 0.014], Transform3D.IDENTITY, [Color("EBC255")], 4)
	for z in [-0.48, 0.48]:
		tri3(xf * Vector3(-0.22, 0.68, z), xf * Vector3(0.22, 0.68, z), xf * Vector3(0, 0.96, z), (xf.basis * Vector3(0, 0, signf(z))).normalized(), Color("3F8A5A"))
		tube([xf * Vector3(0, 0.97, z), xf * Vector3(0, 1.06, z * 1.05), xf * Vector3(0, 1.17, z * 1.02)], [0.016, 0.013, 0.003], Transform3D.IDENTITY, [Color("EBC255")], 5)
	solid()


func _trees() -> void:
	plants()
	for t in [[-3.25, -1.6, 1.0], [3.2, -1.5, 1.0], [4.2, -2.5, 1.1], [-5.6, -4.0, 1.15], [5.0, -4.0, 1.15], [3.7, -6.3, 1.1], [-5.6, -6.6, 1.2], [-3.4, -7.0, 1.0]]:
		bamboo(g(t[0], t[1]), t[2], 10, 2.1)
	for t in [[-4.4, -1.4, 0.9, 0.2], [4.3, -1.3, 0.95, -0.25], [3.1, -7.4, 1.4, 0.2], [-5.6, -5.2, 1.4, 0.2], [4.4, -5.6, 1.4, -0.3]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.05))
	for t in [[-2.75, -0.95, 0.7], [2.75, -1.1, 0.75], [-3.7, -0.95, 0.85]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[2.95, -0.8, 0.75, "E8443C"], [-2.95, -2.2, 0.8, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	var placed := 0
	var tries := 0
	while placed < 22 and tries < 900:
		tries += 1
		var z := rng.randf_range(-9.6, -3.0)
		var x := rng.randf_range(-1.0, 1.0) * (3.6 - z * 0.5)
		if _shut(x, z, 0.7):
			continue
		jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.9, 1.35), ["3C7E3B", "4E8F42", "2E6F38", "5E9E40"])
		placed += 1
	plants_done(true)


func _front() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for q in [[0.06, 0.86, -0.3, 0.4], [0.02, 1.04, -0.7, 0.46], [0.16, 1.15, -0.46, 0.42], [-0.02, 1.22, -0.98, 0.44], [0.12, 0.82, -0.78, 0.34]]:
			mossy(Vector3(side * (half + q[0] + 0.1), TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.6, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	for side: float in [-1.0, 1.0]:
		creepers(Vector3(side * (half + 0.02), TOP, 0.66), Vector3(side * (half + 0.12), TOP, 1.05), 6, 0.2, 0.55)
		for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.4]]:
			fern_at(Vector3(side * (half + q[0]), TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.4, 1.2, 1.0], [4.6, 1.15, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	plants_done()


# ---------------------------------------------------------------- life

func _life() -> void:
	# A raft of bamboo with a fisherman, his basket and lamp, two cormorants.
	var before: int = m.get_child_count()
	var b := Vector3(-1.5, water_y + 0.02, -3.7)
	start()
	for k in 7:
		var z := -0.12 + k * 0.04
		tube([b + Vector3(-0.5, 0.0, z), b + Vector3(0.35, 0.0, z), b + Vector3(0.6, 0.05 + 0.005 * (k % 2), z)], [0.021, 0.021, 0.017], Transform3D.IDENTITY, [Color(["C2B45C", "B2A552", "CDBF6B"][k % 3])], 6)
	for x in [-0.36, 0.02, 0.36]:
		bb(Vector3(0.025, 0.014, 0.3), at(b + Vector3(x, 0.026, 0)), Color("8A6642"), 0.003)
	tube([b + Vector3(0.42, 0.03, 0), b + Vector3(0.44, 0.32, 0)], [0.009, 0.008], Transform3D.IDENTITY, [Color("7C5E40")], 5)
	lump(Vector3(0.075, 0.09, 0.075), at(b + Vector3(0.48, 0.29, 0)), Color("F2C14E"), 7, 4)
	lump(Vector3(0.13, 0.12, 0.13), at(b + Vector3(-0.36, 0.07, 0.0)), Color("C79A5A"), 8, 5)
	solid()
	villager(b + Vector3(0.0, 0.025, 0.0), 0.0, 1.2, "3C7A66")
	start()
	tube([b + Vector3(0.14, 0.46, 0.04), b + Vector3(0.02, -0.06, 0.16)], [0.008, 0.008], Transform3D.IDENTITY, [Color("C9AE6C")], 4)
	solid()
	_cormorant(b + Vector3(0.24, 0.035, 0.03), 0.3)
	_cormorant(b + Vector3(-0.2, 0.035, -0.05), 2.7)
	group(before, b, "glide", Vector4(0.06, 0.0, 0.0, 14.0))
	# A monitor lizard warming itself on the sand, a kingfisher.
	monitor(Vector3(centre(-4.4) + cw(-4.4) - 0.75, water_y + 0.085, -4.05), 2.9, 1.15)
	kingfisher(Vector3(half + 0.55, TOP + 0.128, 0.315), 2.9, 1.15)
	before = m.get_child_count()
	for q in [[1.6, 1.15, -6.0], [1.95, 1.28, -6.3], [2.1, 1.08, -5.9]]:
		parakeet(Vector3(q[0], q[1], q[2]), PI - 0.1, 1.15, 0.3)
	group(before, Vector3(1.6, 1.15, -6.0), "glide", Vector4(-0.5, 0.02, 0.0, 14.0))
	for q in [[-2.7, 0.42, -0.8, "3FA3E8", 1.4], [2.6, 0.4, 0.8, "F2A531", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])


func _cormorant(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	var c := Color("2C3438")
	start()
	tube([Vector3(-0.07, 0.01, 0), Vector3(-0.02, 0.045, 0), Vector3(0.015, 0.1, 0)], [0.01, 0.03, 0.02], xf, [c, tint(c, 1.3)], 6)
	tube([Vector3(0.015, 0.1, 0), Vector3(0.03, 0.14, 0), Vector3(0.02, 0.165, 0)], [0.013, 0.01, 0.013], xf, [c], 5)
	tube([Vector3(0.03, 0.167, 0), Vector3(0.075, 0.162, 0)], [0.008, 0.003], xf, [Color("E9B93C")], 4)
	solid()


## A water monitor: long and low, dark with yellow bands.
func monitor(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var a := Color("4F5A48")
	var b := Color("D9BE5E")
	start()
	tube([Vector3(-0.1, 0.028, 0), Vector3(-0.06, 0.034, 0), Vector3(0.0, 0.036, 0), Vector3(0.05, 0.036, 0), Vector3(0.09, 0.04, 0)], [0.02, 0.028, 0.032, 0.027, 0.018], xf, [a, b, a, b], 7)
	tube([Vector3(0.09, 0.045, 0), Vector3(0.135, 0.06, 0), Vector3(0.175, 0.052, 0)], [0.017, 0.018, 0.008], xf, [a], 6)
	tube([Vector3(-0.1, 0.028, 0), Vector3(-0.17, 0.015, 0.02), Vector3(-0.24, 0.01, 0.0), Vector3(-0.31, 0.008, -0.03)], [0.019, 0.013, 0.009, 0.003], xf, [b, a, b], 6)
	for sg in [-1.0, 1.0]:
		for x in [-0.06, 0.06]:
			tube([Vector3(x, 0.03, 0.02 * sg), Vector3(x + 0.012, 0.024, 0.055 * sg), Vector3(x + 0.025, 0.004, 0.062 * sg)], [0.011, 0.009, 0.008], xf, [a], 5)
	solid()


## A kingfisher: blue back, orange breast, a long red bill.
func kingfisher(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	start()
	tube([Vector3(-0.045, 0.0, 0), Vector3(-0.005, 0.035, 0), Vector3(0.012, 0.07, 0)], [0.01, 0.03, 0.024], xf, [Color("2F8FD0"), Color("3BA2E0")], 7)
	lump(Vector3(0.042, 0.062, 0.044), Transform3D(xf.basis, xf * Vector3(0.018, 0.04, 0)), Color("EE8B34"), 7, 4)
	lump(Vector3(0.052, 0.046, 0.046), Transform3D(xf.basis, xf * Vector3(0.018, 0.095, 0)), Color("2F8FD0"), 7, 4)
	lump(Vector3(0.03, 0.018, 0.03), Transform3D(xf.basis, xf * Vector3(0.03, 0.08, 0)), Color("F8F4E8"), 6, 3)
	tube([Vector3(0.04, 0.095, 0), Vector3(0.105, 0.088, 0)], [0.01, 0.002], xf, [Color("D8432F")], 5)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.009, Transform3D(xf.basis, xf * Vector3(0.034, 0.1, 0.018 * sg)), Color("1E1C20"), 5, 3)
	solid()
