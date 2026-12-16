## Great fig tree, the Mountain jungle's second place: a slow green river in
## the late afternoon. On the soft left bank stands a strangler fig so old that
## the road goes in between its roots, as at Bunut Bolong on Bali; ropes tie to
## two bands round its trunk (the scenario's hooks). On the right, mossy rock
## and a little spirit house by the road. Behind: a village on stilts under
## coconut palms, lotus, buffalo wallowing, egrets, a boatman going by.
extends "res://world/jungle_river.gd"

const BARK_FIG := ["9C8868", "8C7859", "AA9674", "806D50"]
const CLOTH := ["F2A531", "E8443C", "F4D24C", "4FA98A"]
## The trunk's middle, back from the gap's edge, and where its legs join.
const BACK_X := 0.44
const FORK := 0.66


func build() -> void:
	facets()
	rng.seed = 77
	unseen_out()
	noise.seed = 33
	noise.frequency = 0.25
	near_z = 5.0
	soft[-1.0] = true
	back_z = -13.5
	out_x = 9.6
	mud = Color("735540")
	rock_a = Color("8D9787")
	rock_b = Color("7A8577")
	wet_stone = Color("667266")
	grass_a = Color("4F7A33")
	grass_b = Color("3B6A30")
	grass_c = Color("6A8F3A")
	litter = Color("7C6238")
	zones = [[2.08, -0.92, 0.36], [2.75, -4.3, 0.75], [3.9, -5.4, 0.75], [2.75, -6.6, 0.75], [4.9, -3.6, 0.75], [4.9, -7.2, 0.7], [-2.25, -0.4, 0.9], [-2.05, -2.0, 0.4]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_river()
	dirt_road()
	_posts()
	_edge_rocks([1.0], -8.4, 4.6)
	_fig()
	_spirit_house()
	_village()
	_trees_behind()
	_cover(190, -0.7, -6.5)
	_cover(52, 0.72, 2.8, 2.9, 0.5, 0.85)
	_front()
	_far()
	_life()
	sunbeams([[Vector3(-1.2, 2.2, -2.2), Vector3(-0.3, 0.0, -2.6), 0.3], [Vector3(-2.2, 2.2, -3.2), Vector3(-1.3, 0.0, -3.6), 0.42], [Vector3(-3.2, 2.2, -4.4), Vector3(-2.2, 0.0, -4.8), 0.3]], Color("FFE9AE"), 0.2)


func _stone() -> Color:
	return pick(ROCKS).lightened(0.24)


func water_args() -> Array:
	return [Vector3(11.0, 0.02, 17.0), Vector3(-0.6, water_y - 0.01, -3.6), Color("5E8C6C")]


func centre(z: float) -> float:
	return -1.15 * smoothstep(1.0, 8.5, -z) + 0.12 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var w := half + 0.35 * smoothstep(1.2, 5.0, -z) + 0.06 * sin(z * 2.3) * smoothstep(0.6, 1.2, absf(z))
	# It bends away behind the far trees.
	return lerpf(w, 0.05, smoothstep(-9.0, -10.4, z))


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	# Low land: the village's ground a little over the water.
	y = lerpf(y, water_y + 0.42 + 0.06 * noise.get_noise_2d(xs, z), smoothstep(-1.2, -3.8, z))
	return y + smoothstep(-10.5, -13.0, z) * 0.5


func bank_run(_side: float, z: float) -> float:
	return 0.8 + 0.3 * smoothstep(-2.0, -5.0, z)


# ---------------------------------------------------------------- water

func _river() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 5
	var still := []
	var bits := []
	glints(still, -8.8, -0.9, 84, ["9DB98A", "B9C88F", "86AC88", "D6D59C"], rw, 0.006)
	for k in 46:
		var z := rw.randf_range(-8.0, 1.0)
		var u := rw.randf_range(-0.85, 0.85)
		var z1 := z + rw.randf_range(1.0, 1.9)
		drift(bits, Vector3(centre(z) + u * cw(z), water_y + 0.008, z), Vector3(centre(z1) + u * cw(z1), water_y + 0.008, z1), rw.randf_range(5.0, 9.0), rw, "E6E6BE", 0.8)
	run_water(still, bits)
	# Lotus along the left side, where the water hardly moves.
	plants(true)
	for q in [[-0.55, -1.7, 13], [-0.75, -3.2, 16], [-1.0, -4.8, 16], [0.75, -2.9, 10], [0.6, -5.6, 12], [-1.0, 1.7, 8]]:
		for k in int(q[2]):
			var c := Vector3(q[0] + centre(q[1]) + rng.randf_range(-0.42, 0.42), water_y + rng.randf_range(0.004, 0.016), q[1] + rng.randf_range(-0.42, 0.42))
			_pad(c, rng.randf_range(0.055, 0.115))
			if k % 4 == 0:
				_lotus(c + Vector3(0.05, 0.0, 0.03), rng.randf_range(0.8, 1.2), ["F2A0BE", "F7C6D4", "FBF3EC"][rng.randi() % 3])
	plants_done()


## A lotus leaf lying on the water: a flat eight-sided plate with its notch.
func _pad(c: Vector3, r: float) -> void:
	var a0 := rng.randf() * TAU
	var col := pick(["4E9048", "62A04E", "3F8246", "79AD53"])
	for k in 8:
		var p0 := c + dir_of(a0 + k * 0.74) * r
		var p1 := c + dir_of(a0 + (k + 1) * 0.74) * r
		tri3(c + Vector3(0, 0.004, 0), p0, p1, Vector3.UP, tint(col, 0.92 + 0.05 * (k % 4)))


func _lotus(p: Vector3, s: float, key: String) -> void:
	tube([p, p + Vector3(0.01, 0.1, 0) * s], [0.006 * s, 0.005 * s], Transform3D.IDENTITY, [Color("5E8F48")], 4)
	var q := p + Vector3(0.01, 0.1, 0) * s
	for ring_ in 2:
		for k in 6:
			var d := dir_of(k * TAU / 6.0 + ring_ * 0.5)
			var e := Vector3(-d.z, 0, d.x)
			var r := (0.05 - 0.02 * ring_) * s
			two(q - e * 0.012 * s, q + e * 0.012 * s, q + d * r + Vector3(0, (0.028 + 0.026 * ring_) * s, 0), tint(Color(key), 1.0 - 0.07 * (k % 2)))
	lump(Vector3(0.02, 0.018, 0.02) * s, at(q + Vector3(0, 0.014 * s, 0)), Color("F0C84A"), 6, 3)


# ---------------------------------------------------------------- the fig

## Rope rails by the road on the right only; on the left the tree stands there.
func _posts() -> void:
	var before: int = m.get_child_count()
	rope_posts()
	# The left pair goes: its meshes are one, so it is built again without it.
	for c in m.get_children().slice(before):
		m.remove_child(c)
		c.free()
	start()
	for z: float in [-0.315, 0.315]:
		var tops := []
		for x: float in [half + 0.1, half + 0.55, half + 1.0]:
			var q := Vector3(x, TOP - 0.03, z)
			var hh := 0.21 if x < half + 0.2 else 0.16
			tube([q, q + Vector3(0.006, hh, 0)], [0.024, 0.02], Transform3D.IDENTITY, [Color("8A6642")], 6)
			tube([q + Vector3(0.006, hh - 0.045, 0), q + Vector3(0.006, hh - 0.02, 0)], [0.028, 0.028], Transform3D.IDENTITY, [Color("DCC48E")], 6)
			tops.append(q + Vector3(0.006, hh - 0.032, 0))
		for k in 2:
			var a: Vector3 = tops[k]
			var b: Vector3 = tops[k + 1]
			var mid := (a + b) / 2.0 - Vector3(0, 0.04, 0)
			tube([a, a.lerp(mid, 0.6) - Vector3(0, 0.008, 0), mid, b.lerp(mid, 0.6) - Vector3(0, 0.008, 0), b], [0.007, 0.007, 0.007, 0.007, 0.007], Transform3D.IDENTITY, [Color("CDB27A"), Color("BFA36B")], 5)
	solid()


## The trunk's skin at height y and angle a (0: toward the gap): about its
## middle, wider where the legs spread.
func _trunk_r(y: float) -> float:
	return 0.37 + 0.1 * smoothstep(1.05, FORK, y) + 0.07 * smoothstep(1.5, 2.3, y)


func _fig() -> void:
	var c := Vector3(-half - BACK_X, TOP, 0)
	start()
	# The old trunk over the road: a thick faceted core.
	var pts := []
	var rr := []
	for k in 8:
		var y := FORK + 0.08 + k * 0.26
		pts.append(c + Vector3(0.01 * sin(k * 2.0), y, 0.012 * cos(k * 1.7)))
		rr.append(_trunk_r(y) * 0.93)
	tube(pts, rr, Transform3D.IDENTITY, [Color(BARK_FIG[1]), Color(BARK_FIG[0]), Color(BARK_FIG[3])], 12)
	# Roots, grown together: from the ground on both sides of the road, up the
	# legs, in over the arch and on up the trunk.
	for sg: float in [-1.0, 1.0]:
		for k in 13:
			var u := k / 12.0
			var fx := lerpf(0.4, -0.52, u)               # along the road, about the middle
			var a := lerpf(0.16, PI - 0.16, u)           # its place round the trunk
			var r := 0.052 + 0.026 * absf(sin(k * 2.3))
			var out := 0.46 + 0.07 * sin(k * 1.9) + 0.06 * (k % 2)
			var foot := c + Vector3(fx * 1.28, -0.06, sg * (out + 0.14))
			if foot.x > -half - 0.03:
				foot.x = -half - 0.03
			var knee := c + Vector3(fx * 1.06, 0.2 + 0.05 * (k % 3), sg * (out - 0.02))
			var hip := c + Vector3(fx * 1.0, 0.47, sg * (0.39 + 0.015 * (k % 2)))
			var t0 := c + Vector3(cos(a) * _trunk_r(0.74), 0.76, sg * sin(a) * _trunk_r(0.74) * 0.92)
			var t1 := c + Vector3(cos(a + 0.08) * _trunk_r(1.15), 1.15, sg * sin(a + 0.08) * _trunk_r(1.15))
			var t2 := c + Vector3(cos(a - 0.06) * _trunk_r(1.7), 1.75, sg * sin(a - 0.06) * _trunk_r(1.7))
			var t3 := c + Vector3(cos(a) * _trunk_r(2.5), 2.5, sg * sin(a) * _trunk_r(2.5))
			foot.y = minf(foot.y, h(foot.x, foot.z) - 0.2)
			var col := Color(BARK_FIG[(k * 3 + int(sg + 1.0)) % 4])
			tube([foot, knee, hip, t0, t1, t2, t3], [r * 0.95, r * 1.1, r * 1.05, r * 1.12, r * 0.95, r * 0.85, r * 0.7], Transform3D.IDENTITY, [col, tint(col, 1.05), tint(col, 0.95)], 7)
		# Surface roots snaking off, some down the mud toward the water.
		for q in [[-0.5, 0.62, -0.95, 1.05], [-0.1, 0.66, -0.2, 1.3], [0.28, 0.62, 0.62, 0.98], [0.34, 0.6, 0.84, 0.72]]:
			var p := []
			var w := []
			for k in 6:
				var t := k / 5.0
				var x: float = c.x + lerpf(q[0], q[2], t) + 0.03 * sin(t * 9.0 + sg)
				var z: float = sg * lerpf(q[1], q[3], t) + 0.03 * cos(t * 8.0)
				p.append(Vector3(x, h(x, z) + 0.02 - 0.03 * t, z))
				w.append(0.055 * (1.0 - 0.7 * t))
			tube(p, w, Transform3D.IDENTITY, [Color(BARK_FIG[0]), Color(BARK_FIG[2])], 6)
	solid()
	# Great limbs, and the crown going out of the picture.
	plants()
	for q in [[0.95, 2.35, 0.35, 0.16], [-1.1, 2.2, 0.5, 0.17], [0.5, 2.5, -0.95, 0.15], [-0.9, 2.45, -0.9, 0.15], [0.2, 2.9, 0.1, 0.18], [-1.75, 1.75, -0.35, 0.12], [1.15, 1.95, -0.5, 0.1]]:
		var tip := c + Vector3(q[0], q[1], q[2])
		var from := c + Vector3(q[0] * 0.22, 1.5 + 0.12 * absf(q[2]), q[2] * 0.22)
		tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.1, 0), tip], [q[3], q[3] * 0.7, q[3] * 0.4], Transform3D.IDENTITY, [Color(BARK_FIG[0]), Color(BARK_FIG[1])], 7)
		crown(tip + Vector3(0, 0.08, 0), Vector3(1.15, 0.5, 0.95), LEAF + ["4A8A3C"], 4, 8)
		for j in 12:
			leaf(tip + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.16, 0.0), rng.randf_range(-0.35, 0.4)), dir_of(rng.randf() * TAU), 0.17, 0.045, 0.05, 0.8, pick(LEAF + LEAF_LIGHT), 3)
		# Roots let down into the air from the limbs.
		for j in 4:
			var u := from.lerp(tip, 0.45 + 0.16 * j) + Vector3(0, 0.0, rng.randf_range(-0.08, 0.08))
			var l := rng.randf_range(0.35, 0.95)
			tube([u, u - Vector3(0.015, l * 0.5, 0), u - Vector3(-0.01, l, 0.01)], [0.011, 0.009, 0.004], Transform3D.IDENTITY, [Color("A8966F"), Color("93805C")], 4)
	# Ferns and orchids in the forks.
	for q in [[0.2, 0.82, 0.42, 1.2], [-0.32, 1.2, 0.36, 1.8], [0.36, 1.46, 0.2, 0.6], [-0.1, 0.72, 0.5, 1.5]]:
		var p := c + Vector3(q[0], q[1], q[2])
		for j in 6:
			frond(p, dir_of(q[3] + (j - 2.5) * 0.42), 0.21, 0.042, 0.55, 1.15, pick(LEAF_LIGHT), 5)
		if q[1] > 0.8:
			for j in 5:
				var e := p + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.02, 0.09), 0.05)
				for i in 4:
					two(e, e + dir_of(i * 1.6) * 0.024 + Vector3(0, 0.01, 0.006), e + dir_of(i * 1.6 + 0.9) * 0.024 + Vector3(0, 0.01, 0.006), Color("E58BC0"))
	plants_done(true)
	_hooks(c)


## The two anchors: heavy rope bands round the trunk with a wooden peg on each
## side, just where the simulation holds the ropes; cloths tied between them,
## as people do for a tree with a spirit in it.
func _hooks(c: Vector3) -> void:
	start()
	for y: float in [0.55, 1.1]:
		for turn in 3:
			var yy := TOP + y - 0.035 + turn * 0.034
			if y < FORK:
				# Below the fork: a band round each leg's inner root.
				for sg in [-1.0, 1.0]:
					var p := []
					for k in 9:
						var a := TAU * k / 8.0
						p.append(Vector3(-half - 0.075 + cos(a) * 0.085, yy, sg * 0.325 + sin(a) * 0.1))
					tube(p, _same(0.018, 9), Transform3D.IDENTITY, [Color("D3B67C"), Color("BE9F66")], 5)
			else:
				var p := []
				var r := _trunk_r(y) + 0.1
				for k in 15:
					var a := TAU * k / 14.0
					p.append(Vector3(c.x + cos(a) * r, yy, sin(a) * r))
				tube(p, _same(0.019, 15), Transform3D.IDENTITY, [Color("D3B67C"), Color("BE9F66")], 5)
		for sg in [-1.0, 1.0]:
			tube([Vector3(-half - 0.2, TOP + y, sg * 0.28), Vector3(-half - 0.05, TOP + y, sg * 0.262), Vector3(-half + 0.015, TOP + y, sg * 0.25)], [0.036, 0.034, 0.027], Transform3D.IDENTITY, [Color("6E4E32"), Color("8A6642")], 7)
	solid()
	start()
	for k in 3:
		var y := 0.84 + k * 0.062
		var r := _trunk_r(y) + 0.115 + 0.006 * k
		var p := []
		for j in 15:
			var a := TAU * j / 14.0
			p.append(Vector3(c.x + cos(a) * r, TOP + y, sin(a) * r * 0.97))
		for j in 14:
			var up := Vector3(0, 0.03, 0)
			var n: Vector3 = ((p[j] + p[j + 1]) / 2.0 - Vector3(c.x, TOP + y, 0)).normalized()
			var col := tint(Color(CLOTH[k]), 0.95 + 0.07 * (j % 2))
			tri3(p[j] - up, p[j + 1] - up, p[j + 1] + up, n, col)
			tri3(p[j] - up, p[j + 1] + up, p[j] + up, n, col)
		# The knot and its ends, toward the camera.
		var a0 := 1.15 + k * 0.28
		var q := Vector3(c.x + cos(a0) * (r + 0.012), TOP + y, sin(a0) * (r + 0.012))
		lump(Vector3(0.05, 0.05, 0.035), at(q), Color(CLOTH[k]), 6, 4)
		for sg in [-1.0, 1.0]:
			var d := Vector3(0.03 * sg, -0.16 - 0.03 * k, 0.012)
			two(q + Vector3(-0.014, 0, 0.006), q + Vector3(0.014, 0, 0.006), q + d + Vector3(0.012, 0, 0.006), tint(Color(CLOTH[k]), 0.95))
			two(q + Vector3(-0.014, 0, 0.006), q + d + Vector3(0.012, 0, 0.006), q + d + Vector3(-0.016, 0.01, 0.006), tint(Color(CLOTH[k]), 0.88))
	solid()


func _same(r: float, n: int) -> Array:
	var out := []
	for k in n:
		out.append(r)
	return out


# ---------------------------------------------------------------- the right bank

## A spirit house on its post: a tiny gilded temple, marigolds, incense, cups.
func _spirit_house() -> void:
	var p := g(2.08, -0.92)
	var xf := at(p, -0.25).scaled_local(Vector3.ONE * 1.12)
	var put := func(size: Vector3, c: Vector3, key: String) -> void:
		bb(size * 1.12, Transform3D(xf.basis.orthonormalized(), xf * c), Color(key), 0.005)
	start()
	put.call(Vector3(0.2, 0.04, 0.2), Vector3(0, 0.02, 0), "D8D2C2")
	put.call(Vector3(0.07, 0.26, 0.07), Vector3(0, 0.16, 0), "EDE7D8")
	put.call(Vector3(0.3, 0.03, 0.26), Vector3(0, 0.3, 0), "E2B64A")
	put.call(Vector3(0.26, 0.02, 0.22), Vector3(0, 0.325, 0), "C8453A")
	put.call(Vector3(0.15, 0.12, 0.11), Vector3(0, 0.39, -0.02), "F4EEDF")
	put.call(Vector3(0.05, 0.08, 0.01), Vector3(0, 0.375, 0.038), "7C2E2A")
	for x in [-0.09, 0.09]:
		for z in [-0.075, 0.075]:
			put.call(Vector3(0.014, 0.12, 0.014), Vector3(x, 0.39, z), "E2B64A")
	# Two roofs, one over the other, their ends turned up.
	for k in 2:
		var w := 0.15 - 0.045 * k
		var y := 0.445 + 0.055 * k
		for sg in [-1.0, 1.0]:
			var a := Vector3(sg * w, y, 0)
			var b := Vector3(0, y + 0.1, 0)
			var dz := 0.125 - 0.03 * k
			var n := (xf.basis * Vector3(sg * 0.55, 0.8, 0)).normalized()
			two(xf * (a + Vector3(0, 0, -dz)), xf * (a + Vector3(0, 0, dz)), xf * (b + Vector3(0, 0, dz)), Color("C8453A" if k == 0 else "D9564A"))
			two(xf * (a + Vector3(0, 0, -dz)), xf * (b + Vector3(0, 0, dz)), xf * (b + Vector3(0, 0, -dz)), Color("B93C33" if k == 0 else "C94A3F"))
			for z in [-dz, dz]:
				tube([xf * (a + Vector3(0.02 * sg, 0.012, z)), xf * (a.lerp(b, 0.5) + Vector3(0, -0.004, z)), xf * (b + Vector3(0, 0.012, z))], [0.008, 0.008, 0.008], Transform3D.IDENTITY, [Color("EBC255")], 4)
			if n == Vector3.ZERO:
				return
	tube([xf * Vector3(0, 0.6, 0), xf * Vector3(0, 0.71, 0)], [0.013, 0.003], Transform3D.IDENTITY, [Color("EBC255")], 5)
	# Garlands of marigolds along its front, flowers at its foot.
	for k in 13:
		var t := k / 12.0
		lump(Vector3.ONE * 0.026, at(xf * Vector3(lerpf(-0.14, 0.14, t), 0.31 - 0.045 * sin(PI * fposmod(t * 2.0, 1.0)), 0.135)), Color("F5A524" if k % 2 else "F7C53A"), 5, 3)
	for k in 8:
		lump(Vector3.ONE * 0.034, at(xf * Vector3(-0.11 + 0.032 * k, 0.055, 0.1 + 0.012 * (k % 2))), Color(["F5A524", "E65C93", "F7C53A", "FBF3EC"][k % 4]), 5, 3)
	for k in 3:
		tube([xf * Vector3(-0.02 + 0.02 * k, 0.335, 0.085), xf * Vector3(-0.026 + 0.026 * k, 0.4, 0.09)], [0.003, 0.002], Transform3D.IDENTITY, [Color("B8452F")], 3)
	solid()


func _village() -> void:
	# [x, z, turned, size].
	for q in [[2.75, -4.3, -0.5, 1.05], [3.9, -5.4, -0.2, 1.1], [2.75, -6.6, -0.75, 1.0], [4.9, -3.6, 0.1, 1.1], [4.9, -7.2, -0.3, 1.05]]:
		stilt_house(g(q[0], q[1]) - Vector3(0, 0.02, 0), q[2], q[3], 0.3, ["B78E5A", "A67C4C", "C49C66"][rng.randi() % 3])
	# A landing of bamboo at the water, a boat tied to it.
	var x0 := water_edge(1.0, -4.0)
	start()
	for k in 9:
		bb(Vector3(0.07, 0.02, 0.34), at(Vector3(x0 + 0.3 - k * 0.076, water_y + 0.13, -4.0)), tint(Color("B9925C"), 0.9 + 0.06 * (k % 3)), 0.003)
	for k in 3:
		for z in [-0.15, 0.15]:
			tube([Vector3(x0 + 0.24 - k * 0.26, water_y - 0.12, -4.0 + z), Vector3(x0 + 0.24 - k * 0.26, water_y + 0.22, -4.0 + z)], [0.014, 0.012], Transform3D.IDENTITY, [Color("7C5E40")], 5)
	solid()
	longboat(Vector3(x0 - 0.55, water_y + 0.015, -4.5), 2.9, 0.75, "6E8A5A", "E8B93C")
	# Fish drying, jars, a line of washing.
	start()
	for q in [[2.35, -3.95], [3.35, -4.9], [3.2, -4.15]]:
		var p := g(q[0], q[1])
		lump(Vector3(0.11, 0.15, 0.11), at(p + Vector3(0, 0.06, 0)), Color("8E5A3C"), 8, 5)
		lump(Vector3(0.09, 0.12, 0.09), at(p + Vector3(0.12, 0.05, 0.03)), Color("A36A46"), 8, 5)
	solid()
	start()
	var a := g(3.35, -3.55)
	var b := g(4.2, -3.75)
	for p in [a, b]:
		tube([p, p + Vector3(0, 0.42, 0)], [0.012, 0.01], Transform3D.IDENTITY, [Color("7C5E40")], 5)
	a.y += 0.4
	b.y += 0.4
	tube([a, b], [0.004, 0.004], Transform3D.IDENTITY, [Color("DCD2B8")], 3)
	for k in 5:
		var q := a.lerp(b, 0.12 + 0.17 * k)
		var d := (b - a) * 0.11
		var l := Vector3(0.01, -0.15 - 0.04 * (k % 2), 0)
		two(q, q + d, q + d + l, Color(["E8D9B8", "C8453A", "4F8FB0", "F2B630", "7C9E5A"][k]))
		two(q, q + d + l, q + l, tint(Color(["E8D9B8", "C8453A", "4F8FB0", "F2B630", "7C9E5A"][k]), 0.94))
	solid()


# ---------------------------------------------------------------- plants

func _trees_behind() -> void:
	plants()
	# Left: the forest's edge behind the fig.
	for t in [[-3.3, -2.5, 1.0, 3.1], [-4.8, -4.4, 1.15, 3.3], [-4.4, -1.4, 1.0, 3.2]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 4)
	for t in [[-2.75, -1.5, 0.95], [-3.9, -3.3, 1.1], [3.15, -1.35, 0.85]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[-3.2, -1.0, 0.95], [-2.9, -3.6, 1.0], [3.5, -2.3, 1.0], [2.15, -3.2, 0.8], [4.2, -4.4, 0.95], [3.3, -5.9, 0.9], [4.0, -1.2, 0.95]]:
		banana(g(t[0], t[1]), t[2])
	# Coconut palms over the village and the far bend.
	for t in [[2.2, -5.2, 1.5, 0.35], [3.3, -3.6, 1.35, -0.3], [4.4, -6.2, 1.7, -0.25], [2.3, -7.7, 1.6, 0.4], [5.5, -4.8, 1.6, -0.3], [3.4, -7.9, 1.75, 0.2], [-3.3, -5.4, 1.5, 0.35], [-4.0, -6.8, 1.7, 0.3], [2.05, -2.1, 1.15, -0.28], [-3.5, -8.2, 1.6, 0.3]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.06))
	for t in [[2.0, -1.5, 0.8, "E8443C"], [-2.55, -1.15, 0.8, "F0792E"], [3.0, -0.85, 0.8, "F0792E"], [-3.6, -0.85, 0.8, "E8443C"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done(true)
	plants()
	var placed := 0
	var tries := 0
	while placed < 30 and tries < 900:
		tries += 1
		var z := rng.randf_range(-9.4, -2.2)
		var x := rng.randf_range(-1.0, 1.0) * (3.2 - z * 0.55)
		if _shut(x, z, 0.55) or (x > 0.0 and z > -7.4 and x < 5.4):
			continue
		var p := g(x, z) - Vector3(0, 0.03, 0)
		if rng.randi() % 4 == 0:
			bamboo(p, rng.randf_range(0.7, 0.95), 7, 2.0)
		else:
			jungle_tree(p, rng.randf_range(1.0, 1.6), LEAF)
		placed += 1
	plants_done(true)
	# Reeds at the water's edge.
	plants(true)
	for side: float in [-1.0, 1.0]:
		var z := -8.6
		while z < 4.0:
			if absf(z) > 0.85 and rng.randf() < 0.8:
				var x := water_edge(side, z) + side * rng.randf_range(-0.06, 0.1)
				var p := Vector3(x, level(z) - 0.02, z)
				var c := pick(["8FAE4A", "7DA044", "A3B656"])
				for k in 7:
					leaf(p + dir_of(k * 1.9) * 0.03, dir_of(k * 1.9 + rng.randf()), rng.randf_range(0.2, 0.34), 0.011, 1.5, 0.75, tint(c, rng.randf_range(0.88, 1.1)), 3)
			z += rng.randf_range(0.16, 0.34)
	plants_done()


func _front() -> void:
	# The rock bank's near corner: stones, ferns and creepers over it.
	start()
	for q in [[0.06, 0.84, -0.28, 0.4], [0.02, 1.02, -0.66, 0.46], [0.16, 1.15, -0.42, 0.42], [-0.04, 1.2, -0.92, 0.44], [0.12, 0.8, -0.7, 0.34], [0.36, 1.3, -0.5, 0.5], [0.4, 1.42, -0.85, 0.56], [0.22, 1.4, -1.1, 0.5]]:
		mossy(Vector3(half + q[0] + 0.1, TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.65, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	creepers(Vector3(half + 0.02, TOP, 0.66), Vector3(half + 0.12, TOP, 1.05), 7, 0.2, 0.6)
	for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.35], [0.3, 1.3, -0.1]]:
		fern_at(Vector3(half + q[0], TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.2, 1.2, 1.0], [4.4, 1.15, 1.0], [-5.3, 2.3, 1.2], [5.4, 2.3, 1.15]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[3.3, 0.95, 0.7, "E8443C"], [-3.5, 1.0, 0.7, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done()


## The far bend's trees in rows, and long low hills behind them in the haze.
func _far() -> void:
	plants(true)
	for row in [[-10.6, 34, 0.75, ["6C9A52", "7BA658", "5E8D4E"]], [-11.8, 30, 1.0, ["86AC66", "92B36C", "7AA262"]]]:
		for k in int(row[1]):
			var x := -10.0 + 20.0 * (k + rng.randf()) / float(row[1])
			var z: float = row[0] + rng.randf_range(-0.4, 0.4)
			var s: float = row[2] * rng.randf_range(0.8, 1.25)
			crown(Vector3(x, _floor_h(x, z) + s * 0.3, z), Vector3(1.25, 0.8, 1.0) * s, row[3], 5, 8)
	for q in [[-2.2, -10.4], [-0.6, -10.8], [0.9, -10.3], [2.6, -10.6], [-4.2, -10.2], [4.4, -10.8]]:
		palm(Vector3(q[0], _floor_h(q[0], q[1]), q[1]), 1.7, Vector3(rng.randf_range(-0.35, 0.35), 0, 0.1), Color("7AA257"))
	# Hills.
	for q in [[-7.0, 3.0, 7.0, "A9BE8C"], [-1.0, 2.2, 8.0, "B6C796"], [5.5, 3.3, 7.5, "AEC291"], [1.8, 2.6, 5.0, "BFCD9E"]]:
		lump(Vector3(q[2], q[1], 2.4), at(Vector3(q[0], water_y + 0.3, -15.5), 0.2), Color(q[3]), 11, 7)
	plants_done()


# ---------------------------------------------------------------- life

func _life() -> void:
	# Buffalo in the shallows behind the fig's bank: one lying, its calf, an
	# egret on its back.
	var w := water_y
	buffalo(Vector3(-1.12, w - 0.1, -1.75), 0.25, 1.15, true)
	buffalo(Vector3(-0.72, w - 0.13, -2.4), -0.4, 0.9, true, "6A6468")
	egret(Vector3(-1.2, w + 0.22, -1.78), 2.6, 0.9)
	egret(Vector3(water_edge(1.0, -2.2) - 0.1, w, -2.2), 2.8, 1.15)
	egret(Vector3(water_edge(1.0, -3.0) - 0.3, w, -3.0), 0.4, 1.05)
	# The boatman goes by upstream, slowly.
	var before: int = m.get_child_count()
	var b := Vector3(0.02, w + 0.015, -3.1)
	longboat(b, 0.0, 1.0, "8A5A38", "D8443C")
	villager(b + Vector3(-0.4, 0.06, 0.0), 0.0, 1.15, "3F6FB0")
	start()
	tube([b + Vector3(-0.24, 0.42, 0.04), b + Vector3(-0.42, -0.06, 0.12)], [0.008, 0.008], Transform3D.IDENTITY, [Color("C9AE6C")], 4)
	for k in 3:
		lump(Vector3(0.1, 0.07, 0.09), at(b + Vector3(0.02 + 0.13 * k, 0.07, 0.0)), Color(["F2B630", "6FA544", "E8443C"][k]), 7, 4)
	solid()
	group(before, b, "glide", Vector4(0.05, 0.0, 0.0, 14.0))
	# Hornbill in the fig, a gecko-green frog on the rock, butterflies.
	hornbill(Vector3(half + 1.06, TOP + 0.135, -0.315), 0.35, 0.85)
	before = m.get_child_count()
	for q in [[-2.0, 1.15, -5.2], [-2.35, 1.28, -5.5], [-1.85, 1.34, -5.6]]:
		egret_flying(Vector3(q[0], q[1], q[2]), 0.12, 1.0)
	group(before, Vector3(-2.0, 1.15, -5.2), "glide", Vector4(0.42, 0.02, -0.03, 14.0))
	for q in [[2.1, 0.42, -0.75, "F2A531", 1.4], [-1.1, 0.35, -0.9, "3FA3E8", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])


## An egret on the wing, its neck drawn in and its legs behind.
func egret_flying(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("F8F8F2")
	start()
	tube([Vector3(-0.06, 0, 0), Vector3(0.0, 0.005, 0), Vector3(0.05, 0.01, 0)], [0.008, 0.022, 0.014], xf, [c], 6)
	tube([Vector3(0.05, 0.01, 0), Vector3(0.085, 0.015, 0)], [0.01, 0.002], xf, [Color("E9B93C")], 4)
	tube([Vector3(-0.06, 0, 0), Vector3(-0.125, -0.006, 0)], [0.004, 0.003], xf, [Color("3C3A38")], 3)
	for sg in [-1.0, 1.0]:
		var q := []
		for v in [[0.035, 0.0, 0.0], [-0.035, 0.0, 0.0], [0.035, 0.09, 0.045], [-0.03, 0.09, 0.045], [-0.005, 0.19, 0.03]]:
			q.append(xf * Vector3(v[0], 0.01 + v[2], sg * (0.014 + v[1])))
		for t in [[0, 1, 2], [1, 3, 2], [2, 3, 4]]:
			two(q[t[0]], q[t[1]], q[t[2]], c)
	solid()
