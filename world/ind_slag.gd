## Slag bank, Industrial's eighth place: copper works at dusk, about 1875. On
## the left a firm brick quay under a row of smelting halls with fire in their
## doors; on the right the tip: a black bank of loose slag that slopes into the
## river (the simulation's earth bank), and behind it the tip itself, terraces
## of old slag with fresh runs glowing down it and a little engine pushing the
## ladle wagons out along the top. One stone stump of an older bridge stands
## nearer the weak side (`piers`).
## While a card runs a test a ketch drifts out under the span and the engine
## moves along the tip (LevelView "glide").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -9.6
const SLAG := ["4A4550", "554E5A", "3F3B45", "5E5560", "4E4448"]
const SLAG_RED := ["6A4A48", "5C4246", "74504A"]
const GLOW := ["FF7A2E", "FF9A3C", "FFB84E", "F2581E"]
const FIRE := "FFB04A"
const TIP_X := 2.9            # where the tip's foot starts, right of the road
const COPPER_WALL := ["8A5A4A", "7C4E40", "966452", "70463A", "A06E58"]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 401
	noise.seed = 44
	noise.frequency = 0.25
	near_z = 6.4
	stump_shades = ["9A7E66", "8A705C", "7C6454", "A68A70"]
	yard_back = -9.2
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z, [-1.0])
	_slag_slope()
	_wall_iron()
	_road()
	_bridge_ends()
	_roadside()
	_paving()
	for p: Dictionary in piers:
		stump(p.x, p.top, p.hw)
	_smelters()
	_quay_goods()
	_tip()
	_tip_railway()
	_far_works()
	water_end([[-1.05, 1.1], [1.05, 1.1]])
	_boats()
	_front_left()
	_front_right()
	terrace(Vector3(-9.8, TOP, -2.0), 0.0, 7)
	hill_town([[-7.0, -12.6, 0.08, 9], [-2.6, -12.2, -0.04, 9], [1.8, -13.2, 0.05, 9], [-5.0, -15.0, 0.1, 9]],
		[[-4.8, -11.2, 3.0, 0.17], [-3.4, -11.6, 2.6, 0.15], [0.9, -11.6, 2.8, 0.16], [2.2, -11.2, 2.5, 0.14], [-8.6, -13.0, 2.6, 0.15]])
	_people()
	still_water(FAR_Z, near_z, 90, ["C98E72", "A88890", "8E8C98"])
	for k in 16:
		fern(-1.0, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-5.0, -0.8), rng.randf_range(-0.65, -0.12))
	for k in 22:
		weeds(Vector3(-rng.randf_range(half + 0.16, 4.8), TOP, rng.randf_range(0.6, 4.5)), rng.randf_range(0.7, 1.2))
	trees([[-5.8, 2.2, 0.9], [-7.4, 2.6, 1.0]], 16, 5.4)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("6E7C88")]


# ---------------------------------------------------------------- ground

## The right side: level by the road, the tip rising in two terraces behind.
func _ground(xs: float, z: float) -> float:
	var y := super(xs, z)
	if xs <= 0.0:
		return y
	return y + _tip_h(xs, z)


func _tip_h(xs: float, z: float) -> float:
	var n := noise.get_noise_2d(xs * 1.6, z * 1.6)
	# Distance in from the tip's foot: away from the road and from the river.
	var d := minf(-1.15 - z + 0.25 * n, (xs - half) * 1.3 - 0.35 + 0.3 * n)
	if d <= 0.0:
		return 0.0
	return 0.95 * smoothstep(0.0, 1.15, d) + 0.85 * smoothstep(1.9, 3.0, d)


func _colour(xs: float, z: float) -> Color:
	if xs < half - 0.3:
		return super(xs, z)
	var n := noise.get_noise_2d(xs * 2.4, z * 2.4)
	var c := Color("544C56").lerp(Color("403B46"), clampf(0.5 + n * 1.6, 0.0, 1.0))
	c = c.lerp(Color("6E4E4A"), smoothstep(0.15, 0.4, noise.get_noise_2d(xs * 1.1 + 30.0, z * 1.1)) * 0.6)
	# Thin grass takes hold a long way from the fresh tip.
	return c.lerp(Color("74745A"), smoothstep(6.4, 8.0, xs) * 0.8 * smoothstep(-2.0, 0.5, z))


## The loose bank down into the river: crusts and clinker in bands.
func _slag_slope() -> void:
	var col := func(t: float, z: float) -> Color:
		var n := noise.get_noise_2d(z * 2.0, t * 5.0)
		var c := Color(SLAG[absi(int((t * 9.0 + z * 3.0 + n * 4.0))) % SLAG.size()])
		c = c.lerp(Color("74504A"), smoothstep(0.1, 0.35, noise.get_noise_2d(z * 1.2 + 40.0, t * 8.0)) * 0.7)
		return c.lerp(Color("2E2C34"), smoothstep(0.55, 0.8, t) * 0.6)
	slope(1.0, FAR_Z, near_z, col, 0.07, 0.17, 8)
	# Lumps that rolled down it, and more in the shallows at its foot.
	for k in 120:
		var z := rng.randf_range(FAR_Z + 0.2, near_z - 0.3)
		var t := rng.randf_range(0.1, 0.78)
		if absf(z) < 0.5 and t < 0.75:
			continue
		var s := rng.randf_range(0.05, 0.14)
		var x := half - 0.48 * t + 0.03
		m._box(Vector3(s, s * 0.8, s * 0.9), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU), Vector3(x, lerpf(TOP, bed_y, t), z)), SLAG[k % 5] if k % 4 else SLAG_RED[k % 3], true, s > 0.09)
	for k in 36:
		var z := rng.randf_range(-6.0, 5.0)
		var s := rng.randf_range(0.08, 0.2)
		if absf(z) < 0.4:
			continue
		m._box(Vector3(s, s * 0.7, s * 0.9), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU), Vector3(half - rng.randf_range(0.38, 0.62), water_y + 0.005, z)), SLAG[k % 5])
	# Boards and stakes somebody drove in to hold the road's end.
	for z in [-0.62, 0.62]:
		for k in 3:
			var t := 0.14 + k * 0.17
			var y := lerpf(TOP, bed_y, t)
			box(Vector3(0.025, 0.13, 0.5), Vector3(half - 0.48 * t - 0.01, y, z + signf(z) * 0.12), ["6E5A44", "7C664C", "5E4C3A"][k])
			for dz in [-0.18, 0.18]:
				box(Vector3(0.03, 0.3, 0.03), Vector3(half - 0.48 * t - 0.03, y - 0.01, z + signf(z) * 0.12 + dz), "4A3A2E")


func _wall_iron() -> void:
	for z in [-5.2, -3.6, 1.6, 3.0, 4.4]:
		buttress(-1.0, z, 0.92)
	for z in [-4.4, -2.0, 1.0, 2.3, 3.7]:
		tie_plate(-1.0, z, -0.3)
	for z in [-2.8, 0.8, 2.6, 4.0]:
		mooring_ring(-1.0, z, -0.56)
	chained_bollards(-1.0, 0.62, 8)
	quay_ladder(-1.0, 2.0)
	drain(-1.0, -1.5, -0.45)
	drain(-1.0, 3.4, -0.45)
	railings(Vector3(-half - 0.1, TOP, -0.55), Vector3(-half - 0.1, TOP, -1.4), 0.16)
	# On the weak side only a rope between posts.
	for part in [[0.5, 4.6], [-1.1, -0.5]]:
		var prev := Vector3.ZERO
		var z: float = part[0]
		while z <= part[1] + 0.01:
			var p := Vector3(half + 0.14, TOP, z)
			beam(p, p + Vector3(0.015 * sin(z * 5.0), 0.2, 0), 0.014, "5E4C3A", 5)
			if prev != Vector3.ZERO:
				var mid := (prev + p) / 2.0 + Vector3(0, 0.1, 0)
				beam(prev + Vector3(0, 0.16, 0), mid, 0.005, "A88A5E", 4)
				beam(mid, p + Vector3(0, 0.16, 0), 0.005, "A88A5E", 4)
			prev = p
			z += 0.58


func _paving() -> void:
	start()
	paving(Rect2(-half - 4.4, -6.4, 4.27, 5.92), TOP + 0.002, Vector2(0.11, 0.075), SETT, "5C5750", 0.06)
	paving(Rect2(-half - 3.2, 0.47, 3.07, 2.3), TOP + 0.002, Vector2(0.11, 0.075), SETT, "5C5750", 0.07)
	done(true)


# ---------------------------------------------------------------- the works

## Three smelting halls in a row, their gables to the river: fire in the
## doors, vents along the ridges, a row of conical stacks behind.
func _smelters() -> void:
	for k in 3:
		var z := -1.75 - k * 1.65
		var c := Vector3(-half - 2.35, TOP, z)
		var w := 2.5
		var d := 1.35
		gable(Vector2(c.x, c.z), w, d, 0.78, 0.42, 0.0, "7C4E40", "4E4A52", "", TOP - 0.02)
		start()
		# The long side toward the camera: arched openings full of fire light.
		bricks(c + Vector3(-w / 2.0, 0, d / 2.0 + 0.004), Vector3.RIGHT, Vector3.BACK, w, 0.78, 0.5, Vector2(0.12, 0.05), COPPER_WALL, "7C4E40")
		bricks(c + Vector3(w / 2.0 + 0.004, 0, d / 2.0), Vector3.FORWARD, Vector3.RIGHT, d, 0.78, 0.5, Vector2(0.12, 0.05), COPPER_WALL, "7C4E40")
		for j in 4:
			var x := -w / 2.0 + (j + 0.5) * w / 4.0
			arch_hole(c + Vector3(x, 0, d / 2.0 + 0.008), 0.4, 0.5, Vector3.BACK)
			_fire(c + Vector3(x, 0, d / 2.0 + 0.026), Vector3.RIGHT, Vector3.BACK, 0.3, 0.3)
		arch_hole(c + Vector3(w / 2.0 + 0.008, 0, 0), 0.62, 0.6, Vector3.RIGHT)
		_fire(c + Vector3(w / 2.0 + 0.026, 0, 0), Vector3.FORWARD, Vector3.RIGHT, 0.48, 0.4)
		# A round vent in the gable.
		for j in 8:
			var a0 := TAU * j / 8.0
			var a1 := TAU * (j + 1) / 8.0
			var o := c + Vector3(w / 2.0 + 0.012, 0.9, 0)
			tri3(o, o + Vector3(0, sin(a0), cos(a0)) * 0.09, o + Vector3(0, sin(a1), cos(a1)) * 0.09, Vector3.RIGHT, Color(FIRE))
		done()
		box(Vector3(w * 0.8, 0.12, 0.2), c + Vector3(0, 1.22, 0), "3F3B45")
		prism([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0, 0.09)], w * 0.84, Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 1.28, 0)), "4E4A52")
		# The glow on the stones before the big door.
		start()
		for j in 4:
			var r := 0.5 - j * 0.11
			quad(Vector3(c.x + w / 2.0 + 0.01, TOP + 0.007 + j * 0.0008, z - r * 0.7), Vector3(r, 0, 0), Vector3(0, 0, r * 1.4), Vector3.UP, Color(["9A6A50", "B87A50", "D48A4C", "F0A04E"][j]))
		done()
	for k in 4:
		_cone_stack(Vector3(-half - 4.15, TOP, -1.4 - k * 1.5), 2.2 - 0.12 * (k % 2))
	name_band("HAFOD  COPPER  WORKS", Vector3(-half - 2.35, TOP + 0.7, -1.75 + 0.69), Vector3.BACK, 1.9, 56, 0.12)
	stack(Vector3(-half - 5.2, TOP, -4.6), 3.2, 0.2)


## Fire seen through an opening: bands of orange to white heat, low down.
func _fire(c: Vector3, along: Vector3, out: Vector3, w: float, hh: float) -> void:
	for j in 4:
		var f := 1.0 - j * 0.22
		quad(c - along * w * f / 2.0 + out * 0.001 * j, along * w * f, Vector3.UP * hh * f, out, Color(["B8401E", "F2581E", "FF9A3C", "FFE08A"][j]))


## A squat furnace stack like a cone, hooped with iron, smoke at its mouth.
func _cone_stack(p: Vector3, hh: float) -> void:
	box(Vector3(0.8, 0.5, 0.8), p + Vector3(0, 0.25, 0), "7C4E40")
	box(Vector3(0.86, 0.04, 0.86), p + Vector3(0, 0.51, 0), "8E8270")
	cyl(0.38, hh - 0.5, p + Vector3(0, 0.5 + (hh - 0.5) / 2.0, 0), "8A5A4A", 10, 0.16)
	for k in 5:
		var t := (k + 0.5) / 5.0
		cyl(lerpf(0.39, 0.17, t) + 0.004, 0.024, p + Vector3(0, 0.5 + (hh - 0.5) * t, 0), IRON, 10)
	cyl(0.185, 0.06, p + Vector3(0, hh + 0.01, 0), "5E3E34", 10)
	cyl(0.14, 0.02, p + Vector3(0, hh + 0.035, 0), "FF9A3C", 10)
	_smoke_plume(p + Vector3(0, hh + 0.05, 0), 0.12)


## Ingots and cakes of copper in stacks, ore in heaps, barrows.
func _quay_goods() -> void:
	for q in [[-2.55, -0.98], [-2.85, -0.95], [-2.4, -2.55], [-2.35, -4.2]]:
		for k in 4:
			for j in 4 - k / 2:
				box(Vector3(0.14, 0.035, 0.06), Vector3(q[0] + (k % 2) * 0.02, TOP + 0.02 + k * 0.037, q[1] - 0.1 + j * 0.068 + (k / 2) * 0.03), ["D07A48", "C06C3C", "DE8A56"][(j + k) % 3])
	for q in [[-2.5, -3.35, 0.4], [-2.45, -5.1, 0.45], [-5.0, -0.95, 0.4]]:
		for k in 34:
			var a := rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * q[2] * 0.75
			m._box(Vector3(0.09, 0.07, 0.08) * rng.randf_range(0.7, 1.3), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), a), Vector3(q[0] + cos(a) * r, TOP + maxf(0.02, (q[2] * 0.6 - r) * 0.6), q[1] + sin(a) * r)), ["5E7A64", "7A6A4C", "4E6E6A", "8A7248"][k % 4], true, k % 3 == 0)
	hand_crane(Vector3(-half - 0.4, TOP, -2.25), Vector3(0.62, 0.6, 0.15), "crate")
	for q in [[-2.75, -1.25, 0.4], [-3.4, -0.8, 1.7]]:
		_barrow(Vector3(q[0], TOP, q[1]), q[2])


func _barrow(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	m._box(Vector3(0.2, 0.07, 0.13), Transform3D(r * Basis(Vector3.BACK, 0.12), p + Vector3(0, 0.1, 0)), "5A6064")
	m._cyl(0.04, 0.02, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(0.14, 0.04, 0)), IRON, 9)
	for s in [-0.055, 0.055]:
		beam(p + r * Vector3(0.14, 0.04, s * 0.5), p + r * Vector3(-0.24, 0.13, s), 0.008, "7A5A3E", 4)
		beam(p + r * Vector3(-0.08, 0.1, s), p + r * Vector3(-0.1, 0.0, s), 0.007, "7A5A3E", 4)
	for k in 6:
		_bit(Vector3(0.06, 0.04, 0.05), p + r * Vector3(rng.randf_range(-0.07, 0.07), 0.15, rng.randf_range(-0.04, 0.04)), ["5E7A64", "7A6A4C"][k % 2])


# ---------------------------------------------------------------- the tip

## Fresh slag: runs of fire down both terraces, crusting over from the edges,
## and glowing lumps at their feet.
func _tip() -> void:
	for q in [[2.95, -2.7, 0.15, 1.0], [4.0, -2.9, 0.16, 1.0], [5.2, -3.1, 0.12, 0.8], [3.35, -3.6, 0.1, 0.6], [4.7, -5.2, 0.18, 1.0], [6.3, -5.1, 0.12, 0.8]]:
		_glow_run(q[0], q[1], q[2], q[3])
	# Clinker all over it.
	for k in 230:
		var x := rng.randf_range(half + 0.4, 8.6)
		var z := rng.randf_range(-9.0, -1.1)
		var p := g(x, z)
		var s := rng.randf_range(0.06, 0.2)
		m._box(Vector3(s, s * 0.7, s * 0.9), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU), p), SLAG[k % 5] if k % 5 else SLAG_RED[k % 3], true, s > 0.12)
	# And the odd whole cast, a bowl's shape in slag.
	for q in [[2.75, -1.35, 0.2], [3.2, -1.2, 0.24], [2.9, 1.5, 0.22], [4.2, 1.9, 0.2]]:
		var p := g(q[0], q[1])
		m._cyl(q[2], q[2] * 0.8, Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.4), p + Vector3(0, q[2] * 0.3, 0)), SLAG[int(q[2] * 100.0) % 5], 10, q[2] * 0.7)


## One run of molten slag from (x, z) at the terrace's edge down its face.
func _glow_run(x: float, z: float, w: float, l: float) -> void:
	start()
	var prev := []
	var n := 16
	var pz := z
	var px := x
	for k in n + 1:
		var t := float(k) / n
		var p := g(px, pz)
		var ww := w * (0.7 + 0.5 * t) * (1.0 if k < n else 0.3)
		var row := []
		for j in 5:
			var xx := px + (j - 2) * ww * 0.5
			var q := g(xx, pz)
			row.append(q + Vector3(0, 0.02 + (0.012 if j in [1, 2, 3] else 0.0), 0.02))
		if not prev.is_empty():
			for j in 4:
				# White hot where it leaves the ladle, crusting toward the foot and the edges.
				var c := Color("FFD27A").lerp(Color("FF8A34"), smoothstep(0.0, 0.5, t)).lerp(Color("C23E1E"), smoothstep(0.45, 1.0, t))
				if j == 0 or j == 3:
					c = c.lerp(Color("7A2A20"), 0.45 + 0.3 * t)
				elif rng.randf() < t * 0.3:
					c = c.lerp(Color("5A2E2C"), 0.5)
				var nn: Vector3 = (row[j] - prev[j]).cross(prev[j + 1] - prev[j]).normalized()
				if nn.y < 0.0:
					nn = -nn
				tri3(prev[j], prev[j + 1], row[j + 1], nn, c)
				tri3(prev[j], row[j + 1], row[j], nn, tint(c, 0.94))
		prev = row
		pz += 1.55 * l / n
		px += 0.05 * sin(k * 1.3 + x)
	done()
	for k in 9:
		var p := g(px + rng.randf_range(-0.3, 0.3), pz + rng.randf_range(-0.1, 0.15))
		_bit(Vector3(0.09, 0.06, 0.08) * rng.randf_range(0.6, 1.3), p + Vector3(0, 0.01, 0), GLOW[k % 4] if k % 3 else "5A2E2C")


## The line along the top: an engine pushing ladle wagons, one tipping.
func _tip_railway() -> void:
	var z := -4.35
	var y := g(5.0, z).y + 0.03
	# A level bench cut for it.
	box(Vector3(4.9, 0.3, 0.7), Vector3(7.1, y - 0.14, z), "4A4550")
	track(Vector3(4.75, y + 0.015, z), Vector3(9.2, y + 0.015, z))
	var before: int = m.get_child_count()
	var at := Vector3(7.1, 0, z)
	tank_engine(Vector3(at.x, y + 0.02, z), PI, "7A2E30")
	for k in 2:
		_ladle(Vector3(at.x - 0.72 - k * 0.42, y + 0.02, z), k == 1)
	group(before, at, "glide", Vector4(-0.12, 0, 0, 8.0))
	worker(Vector3(4.8, y, z + 0.2), -0.6, "5C4A3A")


## A ladle wagon: an iron bowl of molten slag on a truck.
func _ladle(p: Vector3, tipped: bool) -> void:
	box(Vector3(0.34, 0.03, 0.2), p + Vector3(0, 0.1, 0), IRON)
	for s in [-1.0, 1.0]:
		for x in [-0.1, 0.1]:
			cyl(0.05, 0.02, p + Vector3(x, 0.05, s * 0.09), "3A3F44", 9, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		box(Vector3(0.03, 0.14, 0.03), p + Vector3(0, 0.18, s * 0.12), IRON)
	var r := Basis(Vector3.RIGHT, 0.5 if tipped else 0.0)
	m._cyl(0.07, 0.16, Transform3D(r, p + Vector3(0, 0.22, 0)), "4A4E55", 10, 0.125)
	m._cyl(0.128, 0.02, Transform3D(r, p + Vector3(0, 0.22, 0) + r * Vector3(0, 0.08, 0)), "3A3F44", 10)
	m._cyl(0.108, 0.012, Transform3D(r, p + Vector3(0, 0.22, 0) + r * Vector3(0, 0.09, 0)), "FFC86A", 10)


## More works in the haze where the river turns away.
func _far_works() -> void:
	block(Vector3(-0.4, h(0, -10.2), -10.6), 2.6, 0.9, 2, 0.42, 0.0, 7, 2, "f", 0.4)
	for x in [-1.6, 1.4]:
		_cone_stack(g(x, -10.9) - Vector3(0, 0.05, 0), 2.0)


func _boats() -> void:
	narrowboat(Vector3(-half + 0.3, water_y, -2.9), 0.0, ["8E2A22", "2E6E4E", "E8C860"], "coal", "SWANSEA")
	narrowboat(Vector3(-half + 0.3, water_y, 3.3), 0.0, ["2E6E4E", "C8302A", "E8C860"], "crates", "TAWE")
	sailing_ship(Transform3D(Basis(Vector3.UP, 0.06), Vector3(-0.2, water_y, -6.4)), 2.2, 2, "3A2E2A", "C8A05A")
	var before: int = m.get_child_count()
	var at := Vector3(-0.55, 0, -1.3)
	narrowboat(Vector3(at.x, water_y, at.z), 0.0, ["27507E", "D9A23A", "E6DCC2"], "coal", "ANGLESEY")
	worker(Vector3(at.x, water_y + 0.07, at.z - 1.16), 0.0, "5C4A3A")
	group(before, at, "glide", Vector4(0, 0, 0.2, 40.0))


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	for q in [[-2.7, 1.2], [-2.95, 1.2], [-2.8, 1.5]]:
		for k in 5:
			for j in 3:
				box(Vector3(0.15, 0.035, 0.065), Vector3(q[0] + (k % 2) * 0.02, TOP + 0.02 + k * 0.037, q[1] - 0.08 + j * 0.075), ["D07A48", "C06C3C", "DE8A56"][(j + k) % 3])
	_cart(Vector3(-3.9, 0, 1.45), 2.8)
	horse(Vector3(-3.3, TOP, 1.85), 1.2, "B0A89C")
	gas_lamp(Vector3(-half - 0.45, TOP, 1.7))
	for k in 3:
		barrel(Vector3(-2.35 - 0.13 * k, TOP, 2.25), 1.0)


func _front_right() -> void:
	# The warning at the edge of the loose ground.
	var sp := Vector3(half + 0.62, TOP, 0.62)
	for x in [-0.13, 0.13]:
		box(Vector3(0.022, 0.34, 0.022), sp + Vector3(x, 0.17, 0), "5E4C3A")
	box(Vector3(0.36, 0.19, 0.016), sp + Vector3(0, 0.31, 0.014), "E9E2CC")
	label("DANGER", sp + Vector3(0, 0.35, 0.025), Vector3.BACK, 40, Color("B5302A"))
	label("LOOSE GROUND", sp + Vector3(0, 0.275, 0.025), Vector3.BACK, 24)
	for k in 46:
		var x := rng.randf_range(half + 0.25, 6.0)
		var z := rng.randf_range(0.7, 4.8)
		var s := rng.randf_range(0.04, 0.15)
		m._box(Vector3(s, s * 0.6, s * 0.9), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU), Vector3(x, TOP + s * 0.1, z)), SLAG[k % 5], true, s > 0.1)
	# A tipped-out tub and a length of old track.
	track(Vector3(3.2, TOP + 0.005, 1.35), Vector3(5.6, TOP + 0.005, 1.6))
	tub(Vector3(3.9, TOP, 1.44), true)
	m._box(Vector3(0.2, 0.13, 0.26), Transform3D(Basis(Vector3.BACK, 1.2), Vector3(3.15, TOP + 0.08, 2.0)), "6E3A2C")


func _people() -> void:
	for w in [[-2.6, -1.35, 1.4, "8A8074", false, false], [-3.4, -1.0, -2.4, "5C4A3A", false, true], [-2.3, -3.0, 1.2, "6E5A4A", false, false], [-2.2, -4.8, 0.4, "8A8074", false, false],
			[-2.45, 0.95, 0.6, "3F4A5C", false, false], [-4.6, -0.65, 1.4, "7A4A52", true, false], [-3.0, 1.95, 2.2, "5C4A3A", false, false], [4.4, 1.15, -1.2, "5C4A3A", false, false],
			[5.2, -0.66, -0.4, "7A4A52", true, false], [2.9, -0.75, 0.8, "8A8074", false, false]]:
		worker(Vector3(w[0], TOP + 0.006, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(-2.75, TOP, 0.85), 0.4, "3A342E")
