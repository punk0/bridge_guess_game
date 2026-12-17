## Temple steps, the Mountain jungle's eighth place: the moat of an old Khmer
## temple, its banks built in long steps of pale sandstone. The causeway has
## fallen in; what is left of two flights of stairs stands out from the banks
## on both sides (the scenario's `ledges`). Across the pool the temple's five
## towers stand over their own reflection; a tree has grown over a gate, its
## roots down the doorway; monks with umbrellas, macaques, lotus in flower.
extends "res://world/jungle_life.gd"

const SAND := ["D9CFB2", "CBBF9F", "E3DABF", "BFB496"]
const OLD_SAND := ["AFA98F", "A29C84", "98A084"]
const LATERITE := ["B98562", "AC7756", "C29470"]
## The far things' colour, toward which they go; then the banks' steps: how far
## each runs back, and how many.
const MIST := Color("B4CFC2")
const RUN := 0.17
const STEPS := 6


func build() -> void:
	facets()
	rng.seed = 307
	unseen_out()
	noise.seed = 93
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -7.9
	out_x = 9.4
	grass_a = Color("67984A")
	grass_b = Color("548640")
	grass_c = Color("8FAF55")
	litter = Color("A48A5C")
	rock_a = Color("B4AB90")
	rock_b = Color("A29A80")
	wet_stone = Color("7C8168")
	zones = [[-3.75, -2.2, 1.05], [3.7, -3.0, 1.2], [3.16, -1.0, 0.3], [3.42, -1.0, 0.3], [3.68, -1.0, 0.3], [-3.3, -0.9, 0.3]]
	_land()
	_moat_steps()
	_stairs()
	if not no_water:
		m.callv("_water", water_args())
	_moat()
	_causeway()
	_naga_rails()
	_gate(Vector3(-3.75, 0, -2.2))
	_library(Vector3(3.7, 0, -3.0))
	_trees()
	_cover(90, -0.95, -6.5, 2.8)
	_cover(44, 0.8, 2.8, 2.4, 0.5, 0.85)
	_lilies()
	_front()
	_far()
	_life()


func _stone() -> Color:
	return pick(SAND + OLD_SAND)


func water_args() -> Array:
	return [Vector3(22.0, 0.02, 15.0), Vector3(0.0, water_y - 0.01, -2.9), Color("6FA08A")]


## Straight as it was dug; behind the bridge it opens into a wide pool.
func cw(z: float) -> float:
	return half + 2.6 * smoothstep(-3.3, -3.7, z)


func bank_run(_side: float, _z: float) -> float:
	return RUN * STEPS


func h(xs: float, z: float) -> float:
	var v := absf(xs) - cw(z)
	var low := bed_y
	if v <= 0.0:
		return low
	if absf(z) < 0.56:
		return _floor_h(xs, z)
	# Under the steps' stones, which lie on it.
	var t := clampf(v / (RUN * STEPS), 0.0, 1.0)
	return lerpf(water_y - 0.12, _floor_h(xs, z) - 0.09, t) if t < 0.99 else _floor_h(xs, z)


## Nothing grows on the steps.
func _shut(x: float, z: float, room: float) -> bool:
	return absf(x) < cw(z) + RUN * STEPS + 0.05 or super(x, z, room)


# ---------------------------------------------------------------- the moat's banks

## A long stone, its edges worn, one in a few dark with moss or missing a bit.
func _slab(size: Vector3, p: Vector3, yaw := 0.0, old := 0.3) -> void:
	var c := pick(SAND) if rng.randf() > old else pick(OLD_SAND)
	if rng.randf() < 0.12:
		c = c.lerp(Color(MOSS), 0.55)
	bb(size, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)), p), tint(c, rng.randf_range(0.95, 1.05)), 0.012)


func _moat_steps() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var z := -7.8
		while z < near_z - 0.2:
			var l := rng.randf_range(0.36, 0.62)
			if z < -0.56 and z + l > -0.56:
				l = -0.56 - z
			if z >= -0.561 and z < 0.56:
				z = 0.56
				continue
			var mid := z + l / 2.0
			var top := _floor_h(side * (cw(mid) + RUN * STEPS), mid)
			for k in STEPS:
				if rng.randf() < 0.045 and k > 1:
					continue
				var y := lerpf(water_y - 0.04, top, (k + 1.0) / STEPS)
				var x := side * (cw(mid) + RUN * (k + 0.5) + 0.03)
				var sh := 0.0 if rng.randf() < 0.85 else rng.randf_range(0.01, 0.03)
				_slab(Vector3(RUN + 0.09, (top - water_y) / STEPS + 0.05, l - 0.012), Vector3(x + side * sh, y - (top - water_y) / STEPS / 2.0 - 0.02 - sh, mid), 0.0, 0.2 + 0.1 * (STEPS - k))
			z += l
	done(true).cast_shadow = SHADOW


## What is left of the stairs: a block of old stones, its top a ledge for the
## bridge's struts, worn steps beside it on the far side, fallen stones below.
func _stairs() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var x1 := side * half
		# The block's own walls in courses, nothing past the ledge's edge.
		for row in 6:
			var y := TOP - 0.75 - 0.068 - row * 0.135
			if y < bed_y + 0.05:
				break
			for k in 3:
				var z := -0.333 + k * 0.333 + (0.0 if row % 2 else 0.02)
				_slab(Vector3(0.485, 0.128, 0.325), Vector3(x1 - side * 0.257, y, z), 0.0, 0.25 + 0.12 * row)
		# Steps that came down along the bank, behind the bridge.
		for k in 5:
			var y := TOP - 0.06 - k * 0.15
			for j in 2:
				_slab(Vector3(0.14, 0.145 + 0.1 * (k % 2), 0.26), Vector3(x1 - side * (0.05 + k * 0.1), y - 0.07, -0.72 - j * 0.27), 0.0)
			bb(Vector3(0.11, 1.4 - k * 0.15, 0.5), at(Vector3(x1 - side * (0.05 + k * 0.1), y - 0.14 - (1.4 - k * 0.15) / 2.0, -0.85)), Color(OLD_SAND[k % 3]), 0.01)
	solid()
	# Fallen stones in the shallows, off to the sides of the bridge.
	start()
	for q in [[-1.2, -1.0, 0.24, 0.5], [-0.75, -1.45, 0.2, 1.1], [1.25, -1.15, 0.26, -0.4], [0.85, -1.6, 0.18, 0.9], [-1.35, 1.0, 0.24, 0.3], [1.5, 1.05, 0.22, -0.7], [0.5, -2.3, 0.2, 0.2]]:
		var b := Basis(Vector3.UP, q[3]) * Basis(Vector3.BACK, 0.3 * sin(q[3] * 5.0)) * Basis(Vector3.RIGHT, 0.22)
		var c := pick(SAND)
		bb(Vector3(q[2] * 1.7, q[2], q[2] * 1.15), Transform3D(b, Vector3(q[0], water_y + 0.01, q[1])), c, 0.015)
		lump(Vector3(q[2] * 0.8, 0.05, q[2] * 0.6), Transform3D(b, Vector3(q[0], water_y + 0.01, q[1]) + b.y * q[2] * 0.5), Color(MOSS), 6, 3)
	done(true).cast_shadow = SHADOW


## The wall under the bridge's end: courses of dressed stones.
func _wall_by_bridge(side: float) -> void:
	start()
	var y := top_at(side) - 0.004
	var row := 0
	while y > bed_y:
		var hh := 0.125
		var z := -0.57 - 0.12 * (row % 2)
		while z < 0.57:
			var l := rng.randf_range(0.24, 0.36)
			var z0 := maxf(z, -0.57)
			var z1 := minf(z + l, 0.57)
			if z1 - z0 > 0.04:
				_slab(Vector3(0.12, hh - 0.006, z1 - z0 - 0.006), Vector3(side * (half + 0.062), y - hh / 2.0, (z0 + z1) / 2.0), 0.0, 0.3 + 0.08 * row)
			z += l
		# Its returns, front and back, down to the long steps beside it.
		for sg: float in [-1.0, 1.0]:
			var reach := RUN * STEPS * clampf((y - hh * 0.5 - water_y + 0.1) / (TOP - water_y), 0.0, 1.0)
			var v := 0.06 * (row % 2)
			while v < reach:
				var l := minf(rng.randf_range(0.26, 0.38), reach - v + 0.05)
				_slab(Vector3(l - 0.006, hh - 0.006, 0.12), Vector3(side * (half + v + l / 2.0 + 0.004), y - hh / 2.0, 0.6 * sg), 0.0, 0.3 + 0.08 * row)
				v += l
		y -= hh
		row += 1
	solid()


# ---------------------------------------------------------------- water

func _moat() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 17
	var still := []
	var bits := []
	glints(still, -7.6, 2.6, 150, ["A9CDB0", "C6DDBC", "93BCA0", "DCE7C4"], rw, 0.007)
	for k in 26:
		var z := rw.randf_range(-7.0, 1.4)
		var x := rw.randf_range(-0.8, 0.5) * cw(z)
		drift(bits, Vector3(x, water_y + 0.008, z), Vector3(x + 0.6, water_y + 0.008, z + 0.05), rw.randf_range(7.0, 11.0), rw, "EEF4DC", 0.7)
	run_water(still, bits)


func _lilies() -> void:
	start()
	for q in [[-0.75, -0.95, 4], [-1.5, -1.9, 6], [1.35, -2.1, 7], [0.2, -2.9, 5], [-2.6, -4.6, 6], [2.5, -4.4, 7], [0.95, 1.25, 4], [-0.55, 1.7, 5], [-3.6, -5.6, 5], [3.9, -5.9, 5]]:
		for k in int(q[2]):
			var a := k * 2.4
			var p := Vector3(q[0] + cos(a) * 0.13 * sqrt(k + 0.3), water_y + 0.008 + 0.002 * k, q[1] + sin(a) * 0.13 * sqrt(k + 0.3))
			_pad(p, rng.randf_range(0.07, 0.11))
			if k % 3 == 1:
				_lotus(p + Vector3(0.04, 0, 0.03), 0.85, ["F08AB4", "F4A9C6", "F8F1EC"][rng.randi() % 3])
	solid()


# ---------------------------------------------------------------- road

## The causeway: big slabs, three across, grass in their joints.
func _causeway() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var top := top_at(side)
		bb(Vector3(7.7, 0.02, 0.6), at(Vector3(side * (half + 3.85 + 0.004), top - 0.018, 0)), Color("7E9A55"), 0.0)
		for lane in 3:
			var x := half + 0.004
			while x < half + 7.6:
				var l := minf(rng.randf_range(0.2, 0.4), half + 7.65 - x)
				var c := pick(SAND + ["C9B795"])
				bb(Vector3(l - 0.014, 0.024, 0.178), at(Vector3(side * (x + l / 2.0), top - 0.0105 + rng.randf_range(-0.002, 0.0015), (lane - 1) * 0.187)), tint(c, rng.randf_range(0.93, 1.05)), 0.005)
				x += l
	done(true)
	plants(true)
	for side: float in [-1.0, 1.0]:
		var x := half + 0.2
		while x < half + 5.0:
			for sg in [-1.0, 1.0]:
				if rng.randf() < 0.75:
					tuft(Vector3(side * x, top_at(side) - 0.005, sg * rng.randf_range(0.29, 0.34)), rng.randf_range(0.6, 1.0))
			if rng.randf() < 0.4:
				tuft(Vector3(side * x, top_at(side), 0.094 * (1.0 if rng.randf() < 0.5 else -1.0)), 0.4)
			x += rng.randf_range(0.14, 0.26)
	plants_done()


## Rails of stone along the causeway: a long serpent's body on squat posts,
## rearing at the bridge in a fan of seven heads.
func _naga_rails() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.37, 0.37]:
			var y := top_at(side)
			var x0 := half + 0.2
			var x1 := half + (1.55 if z > 0.0 else 2.6)
			start()
			var c := pick(SAND)
			var x := x0 + 0.04
			while x < x1:
				bb(Vector3(0.075, 0.1, 0.075), at(Vector3(side * x, y + 0.045, z)), pick(SAND), 0.01)
				bb(Vector3(0.1, 0.022, 0.1), at(Vector3(side * x, y + 0.008, z)), pick(OLD_SAND), 0.006)
				x += 0.36
			tube([Vector3(side * x1, y + 0.125, z), Vector3(side * (x0 + 0.1), y + 0.125, z), Vector3(side * (x0 - 0.01), y + 0.16, z), Vector3(side * (x0 - 0.03), y + 0.235, z)],
				[0.037, 0.04, 0.042, 0.036], Transform3D.IDENTITY, [c, tint(c, 0.93)], 8)
			# The hood: seven heads, the middle one highest, facing the bridge.
			var o := Vector3(side * (x0 - 0.035), y + 0.2, z)
			for k in 7:
				var a := (k - 3) * 0.36
				var r := 0.15 - 0.011 * absf(k - 3)
				var tip := o + Vector3(-side * 0.03, cos(a) * r, sin(a) * r * 0.82)
				var col := tint(c, 1.04 if k % 2 else 0.95)
				tube([o, o.lerp(tip, 0.6) + Vector3(side * 0.012, 0, 0), tip, tip + Vector3(-side * 0.022, -0.004, 0)], [0.018, 0.021, 0.019, 0.006], Transform3D.IDENTITY, [col], 6)
				lump(Vector3(0.012, 0.026, 0.014), at(tip + Vector3(side * 0.004, 0.022, 0)), tint(col, 0.92), 5, 3)
			lump(Vector3(0.03, 0.17, 0.2), at(o + Vector3(side * 0.012, 0.06, 0)), tint(c, 0.88), 8, 5)
			solid()


# ---------------------------------------------------------------- ruins

## A temple tower: tiers drawing in to a bud, each with a lip and small
## leaf-shaped stones round it. pale: how far it goes toward the mist.
func _prasat(p: Vector3, w: float, hh: float, pale := 0.0, sides := 12) -> void:
	var mist := MIST
	var C := func(k: int, f := 1.0) -> Color:
		return tint(Color((SAND + OLD_SAND)[k % 7]), f).lerp(mist, pale)
	start()
	bb(Vector3(w * 1.18, hh * 0.04, w * 1.18), at(p + Vector3(0, hh * 0.02, 0)), C.call(1, 0.95), 0.01)
	bb(Vector3(w, hh * 0.3, w), at(p + Vector3(0, hh * 0.19, 0)), C.call(0), 0.012)
	for k in 4:
		# A porch on each side, with a dark door and a pointed gable.
		var d := dir_of(k * PI / 2.0)
		var yaw := -k * PI / 2.0
		bb(Vector3(w * 0.3, hh * 0.24, w * 0.52), at(p + d * w * 0.55 + Vector3(0, hh * 0.16, 0), yaw), C.call(2, 0.97), 0.01)
		bb(Vector3(w * 0.03, hh * 0.17, w * 0.24), at(p + d * w * 0.71 + Vector3(0, hh * 0.125, 0), yaw), Color("4F4A3C").lerp(mist, pale * 0.8), 0.004)
		var s := Vector3(-d.z, 0, d.x)
		var a := p + d * w * 0.715 + Vector3(0, hh * 0.28, 0)
		tri3(a - s * w * 0.3, a + s * w * 0.3, a + Vector3(0, hh * 0.11, 0), d, C.call(5, 1.05))
		for sg in [-1.0, 1.0]:
			var b: Vector3 = a + s * w * 0.3 * sg
			var t: Vector3 = a + Vector3(0, hh * 0.11, 0)
			var back := -d * w * 0.4
			var n: Vector3 = (s * sg + Vector3.UP).normalized()
			tri3(b, t, t + back, n, C.call(3))
			tri3(b, t + back, b + back, n, C.call(3, 0.96))
	var y := hh * 0.34
	var prof := [1.0, 0.96, 0.87, 0.74, 0.58, 0.4, 0.2]
	for k in 6:
		var r0: float = prof[k] * w * 0.53
		var r1: float = prof[k + 1] * w * 0.53
		var dy := hh * (0.115 - 0.008 * k)
		tube([p + Vector3(0, y, 0), p + Vector3(0, y + dy * 0.2, 0), p + Vector3(0, y + dy * 0.24, 0), p + Vector3(0, y + dy, 0)], [r0 * 1.08, r0 * 1.08, r0 * 0.94, r1 * 1.02], Transform3D.IDENTITY, [C.call(k, 1.04), C.call(k + 2), C.call(k + 1, 0.96)], sides)
		if k < 5:
			for j in 8:
				var d := dir_of(TAU * (j + 0.5) / 8.0)
				var b := p + d * r0 * 1.02 + Vector3(0, y + dy * 0.2, 0)
				var s := Vector3(-d.z, 0, d.x) * r0 * 0.17
				two(b - s, b + s, b + d * 0.01 + Vector3(0, dy * 0.75, 0), C.call(j + k, 1.08))
		y += dy
	lump(Vector3(w * 0.16, hh * 0.07, w * 0.16), at(p + Vector3(0, y + hh * 0.015, 0)), C.call(2), 8, 4)
	solid()


## A small gate in the woods on the left, a great tree seated on its roof, its
## pale roots run down over the walls and round the door.
func _gate(c: Vector3) -> void:
	c.y = h(c.x, c.z) - 0.03
	var xf := at(c, 0.42)
	start()
	for side: float in [-1.0, 1.0]:
		for row in 6:
			for k in 2:
				var sz := Vector3(0.33, 0.145, 0.5)
				_slab2(sz, xf * Vector3(side * (0.34 + 0.31 * k + 0.02 * (row % 2)), 0.07 + row * 0.15, 0.0), xf.basis)
	_slab2(Vector3(1.02, 0.14, 0.56), xf * Vector3(0, 0.98, 0), xf.basis)
	_slab2(Vector3(0.44, 0.1, 0.06), xf * Vector3(0, 0.865, 0.24), xf.basis)
	bb(Vector3(0.36, 0.8, 0.04), Transform3D(xf.basis, xf * Vector3(0, 0.42, -0.16)), Color("463F33"), 0.0)
	for k in 3:
		_slab2(Vector3(0.95 - 0.24 * k, 0.13, 0.46 - 0.08 * k), xf * Vector3(0, 1.11 + 0.13 * k, 0), xf.basis)
	# Dancers in relief beside the door, as pale figures on a darker panel.
	for side: float in [-1.0, 1.0]:
		bb(Vector3(0.17, 0.46, 0.02), Transform3D(xf.basis, xf * Vector3(side * 0.37, 0.4, 0.256)), Color("8F876E"), 0.004)
		var q := func(v: Vector3) -> Vector3: return xf * (Vector3(side * 0.37, 0.2, 0.272) + v)
		tube([q.call(Vector3(0, 0, 0)), q.call(Vector3(0, 0.14, 0)), q.call(Vector3(0, 0.18, 0)), q.call(Vector3(0, 0.26, 0))], [0.04, 0.032, 0.018, 0.03], Transform3D.IDENTITY, [Color("DDD3B6")], 6)
		lump(Vector3(0.045, 0.055, 0.03), at(q.call(Vector3(0, 0.305, 0))), Color("E4DBC0"), 6, 4)
		lump(Vector3(0.025, 0.05, 0.02), at(q.call(Vector3(0, 0.345, 0))), Color("D5CAAC"), 5, 3)
		tube([q.call(Vector3(0.03 * side, 0.24, 0)), q.call(Vector3(0.065 * side, 0.2, 0)), q.call(Vector3(0.05 * side, 0.27, 0))], [0.01, 0.009, 0.007], Transform3D.IDENTITY, [Color("DDD3B6")], 5)
	solid()
	plants()
	var bark := ["D9CBB0", "C9BA9D", "E4D8C0"]
	var seat := xf * Vector3(0.1, 1.42, -0.05)
	tube([seat - Vector3(0, 0.1, 0), seat + Vector3(0.02, 0.25, 0), seat + Vector3(0.06, 0.9, -0.05), seat + Vector3(0.1, 2.2, -0.1)], [0.27, 0.19, 0.16, 0.13], Transform3D.IDENTITY, [Color(bark[0]), Color(bark[1])], 10)
	for k in 4:
		var tip := seat + Vector3(cos(k * 1.7) * 0.9, 2.2 + 0.1 * k, sin(k * 1.7) * 0.6 - 0.2)
		tube([seat + Vector3(0.08, 1.6, -0.07), tip], [0.07, 0.03], Transform3D.IDENTITY, [Color(bark[1])], 6)
		crown(tip, Vector3(1.2, 0.5, 0.9), ["5E9A42", "6DAA4A", "4D883C"], 3, 8)
	# The roots: [x at the roof, x half way down, x at the ground, front].
	for r in [[-0.25, -0.6, -0.75, 0.3, 0.075], [-0.12, -0.27, -0.3, 0.33, 0.06], [0.02, -0.2, -0.16, 0.34, 0.035], [0.15, 0.24, 0.22, 0.33, 0.055], [0.28, 0.5, 0.46, 0.31, 0.07], [0.36, 0.78, 0.95, 0.28, 0.06], [0.3, 0.64, 0.72, 0.3, 0.04], [-0.3, -0.78, -1.05, 0.24, 0.05]]:
		var pts := [seat + Vector3(0.0, 0.1, 0.05), xf * Vector3(r[0], 1.4, 0.16), xf * Vector3(lerpf(r[0], r[1], 0.6), 1.12, r[3] * 0.95), xf * Vector3(r[1], 0.7, r[3]), xf * Vector3(lerpf(r[1], r[2], 0.7), 0.3, r[3] + 0.02), xf * Vector3(r[2], -0.03, r[3] + 0.12)]
		var w: float = r[4]
		tube(pts, [w * 1.3, w * 1.15, w, w * 0.85, w * 0.8, w * 0.9], Transform3D.IDENTITY, [Color(bark[rng.randi() % 3]), Color(bark[rng.randi() % 3])], 7)
	for k in 3:
		fern_at(xf * Vector3(-0.4 + 0.38 * k, 1.2 + 0.1 * (k % 2), 0.2), 0.45)
	plants_done(true)


func _slab2(size: Vector3, p: Vector3, b: Basis) -> void:
	var c := pick(SAND + OLD_SAND)
	if rng.randf() < 0.22:
		c = c.lerp(Color(MOSS), 0.5)
	bb(size, Transform3D(b * Basis(Vector3.BACK, rng.randf_range(-0.015, 0.015)), p), tint(c, rng.randf_range(0.94, 1.05)), 0.014)


## On the right a low ruined library: a base of steps, walls with turned
## stone bars in the windows, half its roof fallen in.
func _library(c: Vector3) -> void:
	c.y = h(c.x, c.z) - 0.03
	var xf := at(c, -0.36)
	start()
	for k in 3:
		_slab2(Vector3(2.0 - 0.2 * k, 0.11, 1.2 - 0.16 * k), xf * Vector3(0, 0.05 + 0.1 * k, 0), xf.basis)
	for row in 5:
		for k in 6:
			var x := -0.62 + k * 0.25
			if row in [1, 2, 3] and k in [1, 4]:
				continue      # the windows
			if row > 3 and k > 3 or row > 2 and k > 4:
				continue      # fallen
			if row < 4 and k in [2, 3] and x > -0.2 and x < 0.2:
				continue      # the door
			_slab2(Vector3(0.246, 0.126, 0.26), xf * Vector3(x, 0.36 + row * 0.13, 0.3), xf.basis)
	for k: int in [1, 4]:
		for j in 3:
			var x := -0.62 + k * 0.25 - 0.07 + j * 0.07
			tube([xf * Vector3(x, 0.42, 0.34), xf * Vector3(x, 0.52, 0.34), xf * Vector3(x, 0.57, 0.34), xf * Vector3(x, 0.62, 0.34), xf * Vector3(x, 0.8, 0.34)], [0.02, 0.027, 0.018, 0.027, 0.02], Transform3D.IDENTITY, [Color(SAND[2])], 6)
	bb(Vector3(1.45, 0.64, 0.06), Transform3D(xf.basis, xf * Vector3(0, 0.6, 0.1)), Color("575141"), 0.0)
	_slab2(Vector3(1.0, 0.09, 0.36), xf * Vector3(-0.22, 0.98, 0.28), xf.basis)
	for k in 4:
		_slab2(Vector3(0.24, 0.1, 0.5 - 0.06 * k), xf * Vector3(-0.56 + 0.22 * k, 1.07 + 0.02 * (k % 2), 0.22), xf.basis)
	# Its gable, carved, over the door; stones on the ground.
	var a := xf * Vector3(0, 0.96, 0.46)
	var s := xf.basis.x
	tri3(a - s * 0.3, a + s * 0.3, a + Vector3(0, 0.34, 0), xf.basis.z, Color("E6DCBF"))
	tri3(a - s * 0.2 + xf.basis.z * 0.008 + Vector3(0, 0.035, 0), a + s * 0.2 + xf.basis.z * 0.008 + Vector3(0, 0.035, 0), a + Vector3(0, 0.26, 0) + xf.basis.z * 0.008, xf.basis.z, Color("BFB08C"))
	for q in [[0.75, 0.85, 0.4], [1.05, 0.7, -0.3], [0.5, 1.0, 1.2]]:
		_slab2(Vector3(0.24, 0.15, 0.17), xf * Vector3(q[0], 0.06, q[1]), xf.basis * Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, 0.25))
	solid()


# ---------------------------------------------------------------- plants

func _trees() -> void:
	plants()
	for t in [[-5.1, -3.6, 1.15, 3.3], [5.3, -2.2, 1.15, 3.4], [-5.6, -1.6, 1.1, 3.3], [5.9, -4.6, 1.2, 3.4]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "B5A88C", 4)
	for t in [[4.75, -1.4, 0.9], [-4.8, -0.95, 0.9], [3.3, -1.9, 0.75]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[3.2, -1.5, 0.8], [-3.2, -3.1, 0.9], [5.0, -3.4, 1.0]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[-3.15, -1.3, 0.75, "E65C93"], [4.1, -1.05, 0.8, "E8443C"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	for t in [[3.15, -2.75, 1.5], [-3.35, -3.3, 1.6], [4.7, -2.5, 1.7]]:
		_sugar_palm(g(t[0], t[1]), t[2])
	for t in [[-5.2, -5.6, 1.4], [5.1, -5.6, 1.35], [-6.4, -4.8, 1.5], [6.6, -3.2, 1.4], [-6.5, -2.6, 1.4], [6.8, -1.6, 1.3]]:
		jungle_tree(g(t[0], t[1]) - Vector3(0, 0.03, 0), t[2], LEAF + LEAF_LIGHT)
	plants_done(true)


## A sugar palm: a straight dark trunk, a round head of stiff fans.
func _sugar_palm(p: Vector3, hh: float, pale := 0.0) -> void:
	var mist := MIST
	tube([p - Vector3(0, 0.05, 0), p + Vector3(0.01, hh * 0.5, 0), p + Vector3(0.02, hh, 0)], [0.055, 0.04, 0.036], Transform3D.IDENTITY, [Color("7A6A54").lerp(mist, pale), Color("8A7860").lerp(mist, pale)], 7)
	var c := p + Vector3(0.02, hh + 0.03, 0)
	for k in 16:
		var a := k * 2.4
		var el := lerpf(-0.7, 1.2, k / 15.0)
		var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
		var s := d.cross(Vector3.UP).normalized()
		var b := c + d * 0.2
		var col := Color(pick(["6E9E46", "7FAE50", "5E8C40"])).lerp(mist, pale)
		tube([c, b], [0.008, 0.006], Transform3D.IDENTITY, [col], 3)
		var up := s.cross(d)
		for j in 5:
			var u := (j - 2) * 0.5
			var e: Vector3 = (d * cos(u) + s * sin(u)) * 0.2
			var w := (s * cos(u) - d * sin(u)) * 0.035
			two(b, b + e * 0.6 - w + up * 0.01, b + e, tint(col, 0.94 + 0.05 * j))
			two(b, b + e, b + e * 0.6 + w + up * 0.01, tint(col, 1.02 - 0.03 * j))


func _front() -> void:
	plants(true)
	for side: float in [-1.0, 1.0]:
		creepers(Vector3(side * (half + 0.06), TOP, 0.6), Vector3(side * (half + 0.5), TOP, 0.85), 5, 0.12, 0.4)
		for q in [[0.35, 0.95, 0.0], [0.7, 1.15, 0.0], [0.5, 1.5, 0.0]]:
			fern_at(Vector3(side * (half + q[0]), h(side * (half + q[0]), q[1]) + 0.18, q[1]), 0.7)
	for t in [[-4.6, 1.2, 1.0], [4.7, 1.25, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-3.5, 0.95, 0.65, "F2B630"], [3.4, 0.9, 0.65, "E65C93"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	plants_done()
	# A lion of stone sits by the road on the right, as at every stair.
	_lion(g(half + 1.95, 0.5), -PI / 2.0 - 0.3, 1.0)
	_lion(g(-half - 1.95, 0.5), -PI / 2.0 + 0.3, 1.0)


## A guardian lion of sandstone, sitting up, facing +x before turning.
func _lion(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("CFC4A4")
	start()
	bb(Vector3(0.24, 0.07, 0.17) * s, Transform3D(xf.basis.orthonormalized(), xf * Vector3(0, 0.025, 0)), Color("B4AB90"), 0.01)
	tube([Vector3(-0.07, 0.08, 0), Vector3(-0.04, 0.15, 0), Vector3(0.02, 0.24, 0), Vector3(0.035, 0.29, 0)], [0.058, 0.062, 0.056, 0.045], xf, [c, tint(c, 1.06)], 8)
	lump(Vector3(0.1, 0.105, 0.11), Transform3D(xf.basis, xf * Vector3(0.045, 0.325, 0)), tint(c, 0.95), 8, 5)
	lump(Vector3(0.06, 0.05, 0.06), Transform3D(xf.basis, xf * Vector3(0.095, 0.312, 0)), tint(c, 1.08), 6, 4)
	for sg in [-1.0, 1.0]:
		tube([Vector3(0.05, 0.22, 0.04 * sg), Vector3(0.075, 0.06, 0.042 * sg)], [0.024, 0.02], xf, [c], 6)
		lump(Vector3(0.1, 0.085, 0.05), Transform3D(xf.basis, xf * Vector3(-0.035, 0.095, 0.052 * sg)), tint(c, 1.04), 7, 4)
		lump(Vector3.ONE * 0.014, Transform3D(xf.basis, xf * Vector3(0.092, 0.345, 0.028 * sg)), Color("7C745C"), 5, 3)
		lump(Vector3(0.02, 0.03, 0.02), Transform3D(xf.basis, xf * Vector3(0.03, 0.378, 0.04 * sg)), c, 5, 3)
	tube([Vector3(-0.085, 0.09, 0), Vector3(-0.1, 0.18, 0), Vector3(-0.085, 0.25, 0)], [0.014, 0.012, 0.018], xf, [c], 5)
	solid()


# ---------------------------------------------------------------- across the pool

func _far() -> void:
	# The far bank: steps of stone, a lawn, the causeway up to the gate.
	start()
	for k in 2:
		var n := 26
		for j in n:
			var l := 22.0 / n
			var c := pick(SAND + OLD_SAND).lerp(Color("8FB49A"), 0.5)
			bb(Vector3(l - 0.02, 0.17, 0.26), at(Vector3(-11.0 + l * (j + 0.5) + 0.2 * (k % 2), water_y + 0.03 + 0.15 * k, -7.75 - 0.24 * k)), tint(c, rng.randf_range(0.95, 1.05)), 0.012)
	done(true)
	var ground := water_y + 0.34
	start()
	for j in 9:
		for i in 30:
			var P := func(a: int, b: int) -> Vector3:
				return Vector3(-12.0 + a * 0.8 + 0.12 * sin(a * 3.0 + b * 5.0), ground + 0.03 * sin(a * 2.0 + b), -8.1 - b * 0.8)
			var c := pick(["7DAE70", "88B678", "72A468", "90BC80"])
			tri3(P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), Vector3.UP, tint(c, rng.randf_range(0.97, 1.03)))
			tri3(P.call(i, j), P.call(i + 1, j + 1), P.call(i, j + 1), Vector3.UP, tint(c, rng.randf_range(0.97, 1.03)))
	done(true)
	# The temple, far off: a long low gallery, pillars, a ridged roof, and the
	# five towers over it on a high terrace.
	var o := Vector3(0.1, ground, -12.6)
	var sc := 0.37
	var put := func(size: Vector3, c: Vector3, col: String, pale: float) -> void:
		bb(size * sc, at(o + c * sc), Color(col).lerp(MIST, pale), 0.006)
	start()
	put.call(Vector3(7.4, 0.14, 1.5), Vector3(0, 0.07, 0), "CFC5A8", 0.25)
	put.call(Vector3(7.0, 0.14, 1.2), Vector3(0, 0.2, 0), "DACFB2", 0.25)
	put.call(Vector3(6.7, 0.42, 0.3), Vector3(0, 0.46, 0.1), "6E6A58", 0.35)
	for k in 27:
		bb(Vector3(0.07, 0.4, 0.07) * sc, at(o + Vector3(-3.25 + k * 0.25, 0.45, 0.4) * sc), Color(SAND[k % 4]).lerp(MIST, 0.25), 0.0)
	put.call(Vector3(6.75, 0.05, 0.5), Vector3(0, 0.67, 0.24), "D8CDB0", 0.25)
	for k in 24:
		var c := Color(SAND[k % 4]).lerp(MIST, 0.4)
		var a := o + Vector3(-3.36 + k * 0.28, 0.7, 0.48) * sc
		var b := a + Vector3(0.28, 0, 0) * sc
		var u := Vector3(0, 0.15, -0.2) * sc
		var v := Vector3(0, 0.2, -0.42) * sc
		tri3(a, b, b + u, Vector3(0, 0.6, 0.8), tint(c, 0.9))
		tri3(a, b + u, a + u, Vector3(0, 0.6, 0.8), tint(c, 0.94))
		tri3(a + u, b + u, b + v, Vector3(0, 0.9, 0.4), tint(c, 0.98))
		tri3(a + u, b + v, a + v, Vector3(0, 0.9, 0.4), tint(c, 1.02))
	for k in 3:
		put.call(Vector3(3.6 - 0.35 * k, 0.4, 1.8 - 0.3 * k), Vector3(0, 0.5 + 0.34 * k, -1.6), SAND[k], 0.4)
	done(true)
	for q in [[0.0, 0.25, 0.3, 0.62, 1.3, 0.2, 9], [-3.2, 0.2, 0.2, 0.5, 0.98, 0.25, 8], [3.2, 0.2, 0.2, 0.5, 0.98, 0.25, 8], [0.0, 1.28, -1.7, 0.88, 2.1, 0.36, 11],
			[-1.15, 1.2, -1.2, 0.62, 1.4, 0.32, 9], [1.15, 1.2, -1.2, 0.62, 1.4, 0.32, 9], [-1.45, 1.15, -2.1, 0.58, 1.3, 0.45, 8], [1.45, 1.15, -2.1, 0.58, 1.3, 0.45, 8]]:
		_prasat(o + Vector3(q[0], q[1], q[2]) * sc, q[3] * sc, q[4] * sc, q[5], q[6])
	# The causeway to it across the lawn.
	start()
	for k in 14:
		bb(Vector3(0.34, 0.03, 0.26), at(Vector3(0.1, ground + 0.03, -8.4 - k * 0.3)), Color(SAND[k % 4]).lerp(MIST, 0.3), 0.004)
	done(true)
	plants(true)
	for q in [[-4.6, 0.85], [-3.5, 1.0], [-5.6, 0.9], [4.9, 1.0], [5.5, 0.8], [3.6, 0.9], [-1.2, 0.7], [1.35, 0.75], [-2.4, 0.8], [2.5, 0.7]]:
		_sugar_palm(Vector3(q[0], ground - 0.05, -9.4 - 0.3 * absf(sin(q[0] * 3.0))), q[1], 0.15)
	for row in [[-14.2, 34, 0.8, ["7DAF78", "8BBB82", "70A26C"]], [-15.4, 26, 1.3, ["9CC6A0", "A9D0AA", "90BC96"]]]:
		for k in int(row[1]):
			var x := -11.0 + 22.0 * (k + rng.randf()) / float(row[1])
			var s: float = row[2] * rng.randf_range(0.8, 1.2)
			crown(Vector3(x, ground + 0.3 + s * 0.35, row[0] + rng.randf_range(-0.3, 0.3)), Vector3(1.25, 0.95, 1.0) * s, row[3], 4, 8)
	plants_done()


# ---------------------------------------------------------------- life

## A monk in saffron: a robe to the shins, one shoulder bare, a big umbrella.
func _monk(p: Vector3, yaw: float, robe := "EE8A2A", shade := "F2A531") -> void:
	folk(p, yaw, robe, robe, {hat = "hair", hat_col = "8E6446", skin = "B07A50", bare = true, pose = "pole" if shade != "" else "walk"})
	start()
	tube([p + Vector3(0, 0.03, 0), p + Vector3(0, 0.1, 0), p + Vector3(0, 0.15, 0)], [0.04, 0.034, 0.03], Transform3D.IDENTITY, [Color(robe), tint(Color(robe), 0.92)], 8)
	if shade != "":
		var d := Vector3(sin(yaw), 0, cos(yaw)) * 0.07
		var top := p + d + Vector3(0, 0.355, 0)
		tube([p + d + Vector3(0, 0.15, 0), top], [0.004, 0.004], Transform3D.IDENTITY, [Color("7A5C3E")], 4)
		for k in 8:
			var a := dir_of(TAU * k / 8.0) * 0.115 - Vector3(0, 0.05, 0)
			var b := dir_of(TAU * (k + 1) / 8.0) * 0.115 - Vector3(0, 0.05, 0)
			two(top, top + a, top + b, tint(Color(shade), 1.04 if k % 2 else 0.9))
	solid()


func _life() -> void:
	_monk(g(3.16, -1.0), -0.9)
	_monk(g(3.42, -1.06), -0.9, "E67E22", "E8B93C")
	_monk(g(3.68, -1.0), -0.9, "F29A3C", "")
	macaque(Vector3(-half - 0.62, TOP + 0.165, -0.37), -0.5, 1.05, true)
	macaque(g(-3.25, -0.9), 0.4, 1.0, false)
	folk(g(-3.25, 0.85), 0.5, "3F8FB0", "5A6450", {hat = "brim", skin = "E0B08C", pack = "C8553A", pose = "stand"})
	monitor(Vector3(half + 0.5, h(half + 0.5, -1.55) + 0.2, -1.55), 2.6, 0.85)
	egret(Vector3(-1.2, water_y + 0.13, -1.0), -0.4, 1.0)
	egret(Vector3(0.5, water_y + 0.11, -2.3), 2.6, 1.05)
	kingfisher(Vector3(half + 0.75, TOP + 0.165, 0.37), 2.7, 1.1)
	var before: int = m.get_child_count()
	for q in [[-1.6, 0.85, -5.4], [-1.95, 0.98, -5.7], [-1.45, 1.06, -5.8]]:
		egret_flying(Vector3(q[0], q[1], q[2]), 0.12, 0.95)
	group(before, Vector3(-1.6, 0.85, -5.4), "glide", Vector4(0.4, 0.02, -0.02, 14.0))
	for q in [[-2.55, 0.38, -0.85, "3FA3E8", 1.4], [2.35, 0.36, 0.9, "F2A531", -1.5], [0.9, -0.8, -1.6, "F4D24C", 1.2]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])
