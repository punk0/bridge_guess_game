## The ground of the Mountain jungle's river places: banks that follow a river
## (rock walls or a soft slope where the bridge stands), a forest floor, rocks
## along the water and the plants scattered over it all. A place gives the
## river's line (centre, cw), its floor (_floor_h) and what stands on it.
## Jungle stream, the first, has its own copy of this (jungle_stream.gd).
extends "res://world/jungle_base.gd"

## The simulation's earth bank: this far out at the river bed.
const TOE := 0.48

## Which banks are soft earth ("earth") or rock: left, right.
var soft := {-1.0: false, 1.0: false}
## The ground's far edge, and how far out it goes to the sides.
var back_z := -12.0
var out_x := 8.8
## Places scattered plants keep out of: [x, z, radius].
var zones := []
var grass_a := Color("2C5F2B")
var grass_b := Color("21502C")
var grass_c := Color("42762F")
var litter := Color("5C4630")
var rock_a := Color("667062")
var rock_b := Color("535D52")
var mud := Color("7A5638")
var mud_wet := Color("4F3B2C")
var wet_stone := Color("454F46")


func centre(_z: float) -> float:
	return 0.0


func cw(_z: float) -> float:
	return half


func level(_z: float) -> float:
	return water_y


func _floor_h(xs: float, z: float) -> float:
	var n1 := noise.get_noise_2d(xs * 0.6, z * 0.6)
	var n2 := noise.get_noise_2d(xs * 1.9 + 50.0, z * 1.9)
	var off := smoothstep(0.42, 1.5, absf(z))
	var y := top_at(xs) - 0.006 + off * (0.07 + 0.1 * n1 + 0.06 * n2)
	if z > 0.0:
		y -= off * 0.12 * smoothstep(1.0, 4.0, z)
	return y


## How wide the bank's slope is at z, away from the bridge.
func bank_run(_side: float, _z: float) -> float:
	return 0.62


## The bank at z: [where its foot is, from the river's edge (cw); its run].
func _bank(side: float, z: float) -> Array:
	var away := smoothstep(0.5, 1.25, absf(z))
	if soft[side]:
		return [lerpf(-TOE, -0.3, away), lerpf(TOE, 0.3 + bank_run(side, z), away)]
	return [0.0, lerpf(0.004, bank_run(side, z), away)]


func h(xs: float, z: float) -> float:
	var side := -1.0 if xs < centre(z) else 1.0
	var v := absf(xs - centre(z)) - cw(z)
	var b := _bank(side, z)
	var low := level(z) - (water_y - bed_y)
	if v <= b[0]:
		return low
	var t := clampf((v - b[0]) / b[1], 0.0, 1.0)
	# A steep foot, then easing over into the floor; straight where the
	# simulation's soft bank is.
	var eased := 1.0 - pow(1.0 - t, 1.8)
	if soft[side]:
		eased = lerpf(t, eased, smoothstep(0.5, 1.25, absf(z)))
	return lerpf(low, _floor_h(xs, z), eased)


func water_edge(xs: float, z: float) -> float:
	var side := signf(xs)
	var inward := 0.0
	if soft[side]:
		var b := _bank(side, z)
		inward = -b[0] - b[1] * 0.12
	return centre(z) + side * (cw(z) - inward)


## Rows along the river, columns counted from its edge, so the banks follow it
## and stand right under the bridge's ends.
func _land(sides := [-1.0, 1.0]) -> void:
	var zs := []
	var z := back_z
	while z < near_z:
		zs.append(z)
		z += 0.34 if z < -7.5 else (0.17 if absf(z) < 2.0 else 0.24)
	for e in [-0.5, 0.5, -0.36, 0.36]:
		zs = zs.filter(func(q): return absf(q - e) > 0.06)
		zs.append(e)
	zs.sort()
	start()
	for side: float in sides:
		var vs := [-0.4, 0.0, 0.005, 0.12, 0.26, 0.42, 0.6, 0.8, 1.02, 1.26, 1.52, 1.8, 2.1, 2.45, 2.85, 3.3, 3.8, 4.4, 5.1, 6.0, 7.2, out_x]
		var keep := 2
		if soft[side]:
			vs = [-0.6, -0.48, -0.4, -0.3, -0.2, -0.1, 0.0, 0.1] + vs.slice(4)
			keep = 6
		var grid := []
		for j in zs.size():
			var row := []
			for i in vs.size():
				var zz: float = zs[j]
				var v: float = vs[i]
				if i > keep and j > 0 and j < zs.size() - 1 and absf(zz) > 0.55:
					zz += rng.randf_range(-0.05, 0.05)
					v += rng.randf_range(-0.16, 0.16) * (vs[i] - vs[i - 1])
				var x := centre(zz) + side * (cw(zz) + v)
				var y := h(x, zz)
				if not soft[side] and i == 1:
					y = level(zz) - (water_y - bed_y)
				elif soft[side] and i > 1 and i < 6:
					y += 0.014 * sin(i * 7.0 + j * 3.0)
				row.append(Vector3(x, y, zz))
			grid.append(row)
		for j in zs.size() - 1:
			for i in vs.size() - 1:
				var a: Vector3 = grid[j][i]
				var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]
				var d: Vector3 = grid[j + 1][i]
				# The wall under the bridge's end has courses of its own.
				if not soft[side] and i == 1 and absf((zs[j] + zs[j + 1]) / 2.0) < 0.6:
					continue
				if (i + j) % 2 == 0:
					_ground_face(a, b, c)
					_ground_face(a, c, d)
				else:
					_ground_face(a, b, d)
					_ground_face(b, c, d)
	done(true).cast_shadow = SHADOW
	for side: float in sides:
		if not soft[side]:
			_wall_by_bridge(side)


func _ground_face(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	# Up, and where it stands straight, toward the river.
	if n.dot(Vector3(signf(centre(a.z) - a.x) * 0.5, 1.0, 0.0)) < 0.0:
		n = -n
	tri3(a, b, c, n, _ground_colour((a + b + c) / 3.0, n))


func _ground_colour(p: Vector3, n: Vector3) -> Color:
	var n2 := noise.get_noise_2d(p.x * 1.7 + 50.0, p.z * 1.7)
	var n3 := noise.get_noise_2d(p.x * 3.1 - 20.0, p.z * 3.1)
	var g := grass_a.lerp(grass_b, clampf(0.5 + n2 * 1.8, 0.0, 1.0))
	g = g.lerp(grass_c, smoothstep(0.12, 0.35, n3) * 0.6)
	g = g.lerp(litter, smoothstep(0.05, 0.3, -n3) * 0.65)
	var side := -1.0 if p.x < centre(p.z) else 1.0
	if soft[side]:
		# Bare earth down to the water, dark where it is wet.
		var v := absf(p.x - centre(p.z)) - cw(p.z)
		var b := _bank(side, p.z)
		var t: float = (v - b[0]) / b[1]
		var m := mud.lerp(mud.darkened(0.16), clampf(0.5 + 2.0 * noise.get_noise_2d(p.x * 5.0, p.z * 4.0 + p.y * 6.0), 0.0, 1.0))
		m = m.lerp(mud_wet, smoothstep(0.2, 0.02, p.y - level(p.z)))
		g = m.lerp(g, smoothstep(0.8, 1.02, t + 0.25 * n3))
	elif n.y < 0.72:
		var rock := rock_a.lerp(rock_b, clampf(0.5 + 2.2 * noise.get_noise_2d(p.x * 4.0 + p.y * 3.0, p.z * 4.0 - p.y * 5.0), 0.0, 1.0))
		rock = rock.lerp(Color(MOSS), smoothstep(0.05, 0.3, noise.get_noise_2d(p.x * 3.0 + 90.0, p.z * 3.0 + p.y * 4.0)) * 0.8)
		g = rock.lerp(g, smoothstep(0.5, 0.72, n.y))
	if not soft[side] and p.y < level(p.z) + 0.05:
		g = wet_stone
	return tint(g, rng.randf_range(0.95, 1.05))


## The rock wall the bridge stands against: straight down at the gap's edge
## (the simulation's bank), in mossy blocks of flat faces.
func _wall_by_bridge(side: float) -> void:
	start()
	var ys := [top_at(side) - 0.006]
	var y0: float = ys[0]
	while y0 > bed_y:
		y0 -= 0.12 if ys.size() > 1 else 0.065
		ys.append(y0)
	var P := func(i: int, j: int) -> Vector3:
		var z0 := -0.74 + i * 1.48 / 14.0
		var zz: float = z0 + (0.03 * sin(i * 5.0 + j * 2.3) if i > 0 and i < 14 else 0.0)
		# Never out past the edge: only into the bank.
		var dent := 0.03 * absf(sin(i * 3.1 + j * 1.9)) if j > 0 else 0.0
		# Where the bank beside it starts to slope, its top goes down too.
		return Vector3(side * (half + dent), minf(ys[j], h(side * (half + 0.03), zz) - 0.004) if absf(zz) > 0.5 else ys[j], zz)
	for i in 14:
		for j in ys.size() - 1:
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]
			for t in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector3 = q[t[0]]
				var b: Vector3 = q[t[1]]
				var c: Vector3 = q[t[2]]
				var n := (b - a).cross(c - a)
				if n.length_squared() < 1e-12:
					continue
				n = n.normalized()
				if n.x * side > 0.0:
					n = -n
				var mid := (a + b + c) / 3.0
				var col := _stone()
				var mn := noise.get_noise_2d(mid.z * 4.0 + side * 30.0, mid.y * 5.0)
				if mn > 0.02 or mid.y > top_at(side) - 0.06:
					col = Color(MOSS).lerp(Color("3B7036"), rng.randf())
				if mid.y < water_y + 0.07:
					col = wet_stone
				tri3(a, b, c, n, tint(col, rng.randf_range(0.94, 1.06)))
	solid()


func _stone() -> Color:
	return pick(ROCKS)


func _shut(x: float, z: float, room: float) -> bool:
	if absf(z) < 0.62 or absf(x - centre(z)) < cw(z) + room:
		return true
	for q in zones:
		if Vector2(x, z).distance_to(Vector2(q[0], q[1])) < q[2]:
			return true
	return false


## Mossy stones along both edges of the water.
func _edge_rocks(sides: Array, z0: float, z1: float, lo := 0.16, hi := 0.36, every := 0.31) -> void:
	start()
	for side: float in sides:
		var z := z0
		while z < z1:
			if absf(z) > 0.78:
				var s := rng.randf_range(lo, hi)
				mossy(Vector3(water_edge(side, z) + side * rng.randf_range(0.0, 0.14), level(z) + 0.03, z), Vector3(s * 1.2, s, s), 0.6, level(z) + 0.05)
			z += rng.randf_range(0.65, 1.35) * every
	done(true).cast_shadow = SHADOW


## The low cover: ferns, broad leaves and a few flowers, thick behind the road
## (z0 to z1, to the sides as far as the picture goes).
func _cover(count: int, z0: float, z1: float, reach := 3.1, lo := 0.65, hi := 1.15) -> void:
	plants(true)
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var z := z0 + (z1 - z0) * pow(rng.randf(), 1.3)
		var x := rng.randf_range(-1.0, 1.0) * (half + reach - 1.25 + absf(z) * 0.55)
		if _shut(x, z, 0.22):
			continue
		var p := g(x, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(lo, hi)
		if absf(z) < 1.1:
			s = minf(s, 0.7)
		var k := rng.randf()
		if k < 0.5:
			fern_at(p, s)
		elif k < 0.88:
			broadleaf(p, s)
		else:
			blossoms(p, s)
		placed += 1
	plants_done()


## Foam drifting along the water between two places, for run_water.
func drift(bits: Array, from: Vector3, to: Vector3, seconds: float, rw: RandomNumberGenerator, key := "E4F6F2", size := 1.0) -> void:
	var d := (to - from).normalized()
	var s := Vector3(-d.z, 0, d.x)
	var l := rw.randf_range(0.12, 0.26) * size
	var w := rw.randf_range(0.01, 0.018) * size
	bits.append([from, to, seconds, [s * -w, d * -l * 0.5, s * w, d * l * 0.6], Vector3.UP, Color(key)])


## The river's own glints: faces that stay where they are and shimmer.
func glints(still: Array, z0: float, z1: float, n: int, cols: Array, rw: RandomNumberGenerator, lift_ := 0.012) -> void:
	for k in n:
		var z := lerpf(z0, z1, rw.randf())
		var x := centre(z) + rw.randf_range(-0.9, 0.9) * cw(z)
		var l := rw.randf_range(0.16, 0.5)
		var d := rw.randf_range(0.012, 0.03)
		var y := level(z) + lift_
		var col := Color(cols[rw.randi() % cols.size()])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x, y, z - d), Vector3(x + l * 0.5, y, z), col])
		still.append([Vector3(x - l * 0.5, y, z), Vector3(x + l * 0.5, y, z), Vector3(x, y, z + d), col])


## A clump of bamboo: tall jointed canes leaning out, narrow leaves in sprays.
func bamboo(p: Vector3, s: float, n := 9, top := 2.2) -> void:
	var leafc := pick(["7FB24A", "6EA443", "8DBB55"])
	for k in n:
		var a := rng.randf() * TAU
		var q := p + dir_of(a) * rng.randf_range(0.02, 0.17) * s
		var lean := dir_of(a) * rng.randf_range(0.12, 0.42) * s
		var hh := top * s * rng.randf_range(0.7, 1.05)
		var cane := pick(["9DB253", "B2B95C", "8AA64B", "C0BE68"])
		var pts := []
		var rr := []
		for j in 6:
			var t := j / 5.0
			pts.append(q + lean * t * t + Vector3(0, hh * t - 0.03, 0))
			rr.append((0.021 - 0.012 * t) * s * (1.0 if j % 2 else 1.12))
		tube(pts, rr, Transform3D.IDENTITY, [cane, tint(cane, 0.92)], 5)
		for j in range(2, 6):
			for i in 3:
				var d := dir_of(rng.randf() * TAU)
				var b: Vector3 = pts[j] + Vector3(0, rng.randf_range(-0.12, 0.06) * s, 0)
				for u in 3:
					leaf(b + d * 0.05 * s * u, (d + dir_of(u * 2.1 + i) * 0.7).normalized(), s * rng.randf_range(0.16, 0.25), s * 0.024, 0.2, 0.95, tint(leafc, rng.randf_range(0.88, 1.12)), 2)


## A thatched house on stilts, its gable to +z before turning.
func stilt_house(p: Vector3, yaw: float, s := 1.0, legs := 0.28, wall := "B78E5A") -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var put := func(size: Vector3, c: Vector3, col: Color) -> void:
		bb(size * s, Transform3D(xf.basis.orthonormalized(), xf * c), col, 0.006)
	start()
	for x in [-0.3, 0.0, 0.3]:
		for z in [-0.34, 0.0, 0.34]:
			put.call(Vector3(0.035, legs + 0.4, 0.035), Vector3(x, legs / 2.0 - 0.2, z), Color("6E5238"))
	put.call(Vector3(0.74, 0.035, 1.08), Vector3(0, legs, 0.1), Color("9A7850"))
	# Woven walls in panels.
	var w := Color(wall)
	for sg in [-1.0, 1.0]:
		for k in 5:
			put.call(Vector3(0.02, 0.3, 0.145), Vector3(0.3 * sg, legs + 0.165, -0.3 + k * 0.15), tint(w, 1.0 if k % 2 else 0.9))
		for k in 4:
			if not (sg > 0.0 and k == 1):
				put.call(Vector3(0.145, 0.3, 0.02), Vector3(-0.225 + k * 0.15, legs + 0.165, 0.37 * sg), tint(w, 1.0 if k % 2 else 0.9))
	put.call(Vector3(0.13, 0.27, 0.012), Vector3(-0.075, legs + 0.15, 0.362), Color("463426"))
	put.call(Vector3(0.012, 0.1, 0.12), Vector3(0.306, legs + 0.2, 0.0), Color("463426"))
	# The gables and a steep roof in layers of thatch.
	var y0 := legs + 0.28
	for sg in [-1.0, 1.0]:
		tri3(xf * Vector3(-0.3, legs + 0.31, 0.375 * sg), xf * Vector3(0.3, legs + 0.31, 0.375 * sg), xf * Vector3(0, legs + 0.62, 0.375 * sg), (xf.basis * Vector3(0, 0, sg)).normalized(), tint(w, 0.94))
		for k in 4:
			var t0 := k / 4.0
			var t1 := (k + 1) / 4.0
			var col := Color(["9C7F4C", "AD8F58", "8E7245", "B89A62"][k])
			var a := Vector3(sg * lerpf(0.46, 0.0, t0), lerpf(y0, legs + 0.7, t0) + 0.012 * (k % 2 + 1), 0.0)
			var b := Vector3(sg * lerpf(0.46, 0.0, t1), lerpf(y0, legs + 0.7, t1) + 0.03, 0.0)
			var n := (xf.basis * Vector3(sg * 0.42, 0.46, 0)).normalized()
			for j in 4:
				var z0 := -0.5 + j * 0.275
				var z1 := z0 + 0.275
				var e0 := 0.018 * sin(j * 9.0 + k * 4.0 + sg)
				var lo0 := a + Vector3(sg * 0.02, -0.015 + e0, 0)
				tri3(xf * (lo0 + Vector3(0, 0, z0)), xf * (lo0 + Vector3(0, 0, z1)), xf * (b + Vector3(0, 0, z1)), n, tint(col, 0.95 + 0.05 * ((j + k) % 3)))
				tri3(xf * (lo0 + Vector3(0, 0, z0)), xf * (b + Vector3(0, 0, z1)), xf * (b + Vector3(0, 0, z0)), n, tint(col, 0.97 + 0.05 * ((j + k) % 3)))
			# Under the bundles, so no light comes through between them.
			var u := Vector3(0, -0.012, 0)
			var low := a + u - Vector3(0, 0.015, 0)
			tri3(xf * (low + Vector3(0, 0, -0.5)), xf * (low + Vector3(0, 0, 0.6)), xf * (b + u + Vector3(0, 0, 0.6)), n, tint(col, 0.86))
			tri3(xf * (low + Vector3(0, 0, -0.5)), xf * (b + u + Vector3(0, 0, 0.6)), xf * (b + u + Vector3(0, 0, -0.5)), n, tint(col, 0.86))
			# The thatch's cut edge, front and back.
			for z in [-0.5, 0.6]:
				tri3(xf * (a + Vector3(0, -0.04, z)), xf * (a + Vector3(0, 0.0, z)), xf * (b + Vector3(0, 0.0, z)), (xf.basis * Vector3(0, 0, signf(z))).normalized(), Color("7C6238"))
				tri3(xf * (a + Vector3(0, -0.04, z)), xf * (b + Vector3(0, 0.0, z)), xf * (b + Vector3(0, -0.045, z)), (xf.basis * Vector3(0, 0, signf(z))).normalized(), Color("7C6238"))
	# A ladder up to the porch, and its rail.
	for sg in [-1.0, 1.0]:
		tube([xf * Vector3(-0.08 + 0.06 * sg, -0.06, 0.86), xf * Vector3(-0.08 + 0.05 * sg, legs + 0.02, 0.64)], [0.01 * s, 0.01 * s], Transform3D.IDENTITY, [Color("7A5C3E")], 4)
	for k in 4:
		var c := Vector3(-0.08, lerpf(0.03, legs - 0.03, k / 3.0), lerpf(0.83, 0.67, k / 3.0))
		tube([xf * (c - Vector3(0.06, 0, 0)), xf * (c + Vector3(0.06, 0, 0))], [0.008 * s, 0.008 * s], Transform3D.IDENTITY, [Color("8C6C48")], 4)
	solid()


## A water buffalo, heading along +x before turning; `deep` hides its legs
## (wallowing). Grey, with the wide swept-back horns.
func buffalo(p: Vector3, yaw: float, s := 1.0, deep := false, key := "5C5A60") -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color(key)
	start()
	tube([Vector3(-0.17, 0.2, 0), Vector3(-0.1, 0.205, 0), Vector3(0.04, 0.21, 0), Vector3(0.14, 0.215, 0)], [0.07, 0.096, 0.1, 0.066], xf, [c, tint(c, 1.07), c], 8)
	tube([Vector3(0.12, 0.225, 0), Vector3(0.2, 0.25, 0)], [0.052, 0.04], xf, [c], 7)
	tube([Vector3(0.19, 0.27, 0), Vector3(0.25, 0.25, 0), Vector3(0.315, 0.21, 0)], [0.041, 0.037, 0.027], xf, [tint(c, 1.05), tint(c, 0.95)], 7)
	lump(Vector3(0.03, 0.036, 0.05), Transform3D(xf.basis, xf * Vector3(0.325, 0.206, 0)), Color("3E3C42"), 6, 4)
	for sg in [-1.0, 1.0]:
		tube([Vector3(0.2, 0.3, 0.022 * sg), Vector3(0.185, 0.315, 0.08 * sg), Vector3(0.135, 0.33, 0.115 * sg), Vector3(0.08, 0.345, 0.1 * sg)], [0.015, 0.013, 0.009, 0.004], xf, [Color("8B8378"), Color("A39A8C")], 5)
		two(xf * Vector3(0.19, 0.275, 0.035 * sg), xf * Vector3(0.165, 0.27, 0.085 * sg), xf * Vector3(0.195, 0.25, 0.065 * sg), tint(c, 0.9))
		lump(Vector3.ONE * 0.011, Transform3D(xf.basis, xf * Vector3(0.25, 0.268, 0.034 * sg)), Color("1E1C20"), 5, 3)
		if not deep:
			for x in [-0.12, 0.1]:
				tube([Vector3(x, 0.17, 0.05 * sg), Vector3(x + 0.008, 0.08, 0.052 * sg), Vector3(x, 0.0, 0.052 * sg)], [0.034, 0.02, 0.018], xf, [c, tint(c, 0.85)], 6)
	tube([Vector3(-0.185, 0.23, 0), Vector3(-0.225, 0.15, 0.01), Vector3(-0.22, 0.08, 0.015)], [0.01, 0.007, 0.012], xf, [tint(c, 0.9)], 5)
	solid()


## A white egret, standing.
func egret(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("F8F8F2")
	start()
	tube([Vector3(-0.075, 0.1, 0), Vector3(-0.02, 0.125, 0), Vector3(0.03, 0.135, 0)], [0.008, 0.028, 0.018], xf, [c, tint(c, 0.95)], 6)
	tube([Vector3(0.03, 0.135, 0), Vector3(0.055, 0.17, 0), Vector3(0.035, 0.205, 0), Vector3(0.055, 0.235, 0)], [0.013, 0.009, 0.008, 0.011], xf, [c], 5)
	tube([Vector3(0.062, 0.236, 0), Vector3(0.115, 0.228, 0)], [0.007, 0.002], xf, [Color("E9B93C")], 4)
	for sg in [-1.0, 1.0]:
		tube([Vector3(-0.005, 0.11, 0.01 * sg), Vector3(-0.002, 0.0, 0.012 * sg)], [0.004, 0.004], xf, [Color("3C3A38")], 4)
	solid()


## A farmer or a boatman: loose shirt, rolled trousers, a wide conical hat.
## stoop: bent forward over the rice; arms: 0 down, 1 forward (a pole, reins).
func villager(p: Vector3, yaw: float, s := 1.0, shirt := "3F6FB0", stoop := 0.0, arms := 1) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var skin := Color("B07A50")
	var hip := Vector3(0, 0.15, 0)
	var up := Vector3(sin(stoop), cos(stoop), 0)
	start()
	for sg in [-1.0, 1.0]:
		tube([hip + Vector3(0, 0.0, 0.022 * sg), Vector3(0.006, 0.075, 0.026 * sg)], [0.022, 0.019], xf, [Color("3A3E4C")], 5)
		tube([Vector3(0.006, 0.075, 0.026 * sg), Vector3(0, 0.0, 0.026 * sg)], [0.011, 0.009], xf, [skin], 5)
	tube([hip - up * 0.01, hip + up * 0.07, hip + up * 0.125], [0.036, 0.038, 0.026], xf, [Color(shirt), tint(Color(shirt), 1.08)], 7)
	var sh := hip + up * 0.11
	for sg in [-1.0, 1.0]:
		var hand := sh + (Vector3(0.1, -0.05, 0) if arms == 1 else Vector3(0.02, -0.11, 0.012 * sg)) + Vector3(0, 0, 0.03 * sg)
		if stoop > 0.6:
			hand = sh + Vector3(0.02, -0.12, 0.02 * sg)
		var elbow := sh.lerp(hand, 0.5) + Vector3(0, -0.015, 0.016 * sg)
		tube([sh + Vector3(0, 0, 0.032 * sg), elbow], [0.015, 0.013], xf, [Color(shirt)], 5)
		tube([elbow, hand], [0.01, 0.009], xf, [skin], 5)
	var head := hip + up * 0.165
	lump(Vector3(0.05, 0.056, 0.05), Transform3D(xf.basis, xf * head), skin, 7, 5)
	# The hat: a cone of eight faces.
	var tip := head + up * 0.062
	var rim := head + up * 0.012
	var f := Vector3(up.y, -up.x, 0)
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		var q0 := rim + (f * cos(a0) + Vector3(0, 0, sin(a0))) * 0.075
		var q1 := rim + (f * cos(a1) + Vector3(0, 0, sin(a1))) * 0.075
		two(xf * tip, xf * q0, xf * q1, tint(Color("E6CD8C"), 0.92 + 0.1 * (k % 2)))
	solid()


## A long narrow wooden boat, its bow swept up, along +x before turning.
func longboat(p: Vector3, yaw: float, s := 1.0, key := "8A5A38", band := "D8443C") -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var n := 9
	var rows := []
	for k in n + 1:
		var t := float(k) / n
		var x := lerpf(-0.62, 0.72, t)
		var w := 0.1 * pow(maxf(0.0, sin(PI * clampf(t * 0.88 + 0.1, 0.0, 1.0))), 0.55)
		var sheer := 0.06 + 0.02 * pow(1.0 - t, 2.0) + 0.2 * pow(t, 4.0)
		var keel := -0.035 + 0.16 * pow(t, 5.0)
		rows.append([Vector3(x, sheer, -w), Vector3(x, keel, -w * 0.55), Vector3(x, keel, w * 0.55), Vector3(x, sheer, w), Vector3(x, sheer - 0.02, -w * 0.82), Vector3(x, maxf(keel + 0.02, 0.0), 0.0), Vector3(x, sheer - 0.02, w * 0.82)])
	start()
	for k in n:
		for q in [[0, 1, 1.0], [1, 2, 0.8], [2, 3, 1.0], [4, 5, 0.72], [5, 6, 0.8], [0, 4, 1.25], [6, 3, 1.25]]:
			var a: Vector3 = rows[k][q[0]]
			var b: Vector3 = rows[k][q[1]]
			var c: Vector3 = rows[k + 1][q[1]]
			var d: Vector3 = rows[k + 1][q[0]]
			var col := tint(Color(band) if q[2] > 1.2 and k > 5 else Color(key), q[2] * (1.0 + 0.04 * (k % 2)))
			two(xf * a, xf * b, xf * c, col)
			two(xf * a, xf * c, xf * d, col)
	for x in [-0.36, -0.1, 0.2]:
		bb(Vector3(0.05, 0.012, 0.16) * s, Transform3D(xf.basis.orthonormalized(), xf * Vector3(x, 0.052, 0)), Color("B58A58"), 0.003)
	solid()
