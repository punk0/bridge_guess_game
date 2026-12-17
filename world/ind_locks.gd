## Lock flight, Industrial's fifth place: a paired flight of locks among the
## potteries, about 1860. The canal climbs the hill behind the bridge in three
## steps, two chambers side by side, their gates with long white-tipped beams;
## the road comes down the hill and drops one bay across the canal. Bottle
## kilns smoke on both banks, with the pot works' yard on the left, the
## lock-keeper's cottage on the right, and a flint mill turning on the hill.
## While a card runs a test, a boat that has come down the locks drifts on
## under the span, and the mill's sails turn (LevelView "glide", "spin").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -11.0
const GATES := [-1.95, -4.75, -7.55]    # where the water steps up
const RISE := 0.4
const ISLAND := 0.34
const UP_Z := -7.2                      # the right bank climbs here
const UP := 0.46
const OAK := ["6A746E", "737D76", "616B66"]    # weathered, so timber bridges show before it
const BLUES := ["5F5862", "6A626A", "544E58", "745A56", "7E5E54", "665A60"]
const WARE := ["E9EDF0", "4A72A8", "E8D9A0", "B8684A", "F4F1E8"]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 127
	noise.seed = 16
	noise.frequency = 0.25
	near_z = 6.2
	yard_back = -9.6
	quay_shades = BLUES
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z, [-1.0])
	_quays(UP_Z, near_z, [1.0])
	_quays(FAR_Z, UP_Z, [1.0], UP)
	_wall_iron()
	_road()
	_bridge_ends()
	_roadside()
	_lock_paving()
	_locks()
	_boats()
	water_end([], _level(2) - 0.1)
	_pot_works()
	_ware_yard()
	_cottage_by_locks()
	_lower_potbank()
	_flint_mill()
	_front_left()
	_front_right()
	terrace(Vector3(-9.4, TOP, -1.6), 0.0, 7)
	terrace(Vector3(5.6, top_at(1.0), -1.6), 0.0, 8)
	hill_town([[-8.0, -11.8, 0.08, 9], [-2.9, -12.4, -0.04, 10], [2.8, -13.0, 0.05, 9], [-5.8, -14.4, 0.1, 9], [0.4, -15.0, 0.0, 10], [5.8, -14.4, -0.08, 8]],
		[[-9.2, -12.6, 2.5, 0.15], [7.4, -13.4, 2.4, 0.14]])
	for q in [[-5.6, -11.4, 1.5], [-6.7, -11.0, 1.3], [1.9, -12.0, 1.4], [6.6, -11.6, 1.5], [7.8, -11.0, 1.3], [-1.2, -13.8, 1.5]]:
		bottle_kiln(g(q[0], q[1]) - Vector3(0, 0.05, 0), q[2], int(q[2] * 10.0) % 2 == 1)
	_people()
	still_water(GATES[0] + 0.2, near_z, 50)
	for k in 30:
		var side := -1.0 if k % 2 else 1.0
		fern(side, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-1.7, -0.8), rng.randf_range(-0.85, -0.2) if side < 0.0 else rng.randf_range(-1.1, -0.65))
	for k in 40:
		var side := -1.0 if k % 2 else 1.0
		weeds(Vector3(side * rng.randf_range(half + 0.16, 4.6), top_at(side), rng.randf_range(0.5, 4.5)), rng.randf_range(0.7, 1.2))
	trees([[4.3, -6.6, 1.1], [3.4, -8.4, 1.2], [5.4, -7.6, 1.0], [-5.6, 1.6, 1.0], [-7.0, 2.4, 1.1], [5.6, 1.8, 1.0], [7.0, 2.6, 1.1], [2.6, -9.4, 1.1], [-2.8, -9.6, 1.2], [-3.7, -10.2, 1.0]], 50, 4.2)
	_clouds()
	_terrain()


func water_args() -> Array:
	var far: float = GATES[0] - 0.3
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - far), Vector3(0, water_y - 0.01, (near_z + far) / 2.0), Color("5E8C88")]


## The right bank climbs beside the top lock.
func _ground(xs: float, z: float) -> float:
	var y := super(xs, z)
	if xs > 0.0:
		y += UP * smoothstep(UP_Z + 0.5, UP_Z - 0.1, z)
	return y


## On the ground at (x, z).
func on(x: float, z: float) -> Vector3:
	return Vector3(x, h(x, z) + 0.004, z)


# ---------------------------------------------------------------- the locks

func _wall_iron() -> void:
	for side in [-1.0, 1.0]:
		for z in [1.5, 2.9, 4.3]:
			buttress(side, z, 1.28 if side < 0.0 else 0.78)
		for z in [-1.4, 1.0, 2.2, 3.6]:
			tie_plate(side, z, -0.3)
		for z in [0.8, 2.5, 3.9]:
			mooring_ring(side, z, -0.5)
		chained_bollards(side, 0.62, 8)
		quay_ladder(side, 1.9)
		drain(side, 2.6 if side > 0.0 else 3.3, -0.4)
	for q in [[-1.0, -0.55, -1.75]]:
		railings(Vector3(q[0] * (half + 0.1), top_at(q[0]), q[1]), Vector3(q[0] * (half + 0.1), top_at(q[0]), q[2]), 0.16)
	railings(Vector3(half + 0.1, top_at(1.0), -0.55), Vector3(half + 0.1, top_at(1.0), -1.2), 0.16)


## The pounds' level above gate k (0: the lowest).
func _level(k: int) -> float:
	return water_y + RISE * (k + 1)


func _locks() -> void:
	var zs := GATES + [FAR_Z]
	for k in 3:
		var z0: float = zs[k + 1]
		var z1: float = zs[k]
		# The pound's water, lighter lines on it.
		box(Vector3(2.0 * half, 0.02, z1 - z0 - 0.1), Vector3(0, _level(k), (z0 + z1 - 0.1) / 2.0), ["5A8884", "5F8E89", "66958F"][k], 0.0, false)
		start()
		for j in 26:
			var c := Vector3(rng.randf_range(-half + 0.2, half - 0.2), _level(k) + 0.0125, rng.randf_range(z0 + 0.1, z1 - 0.1))
			var l := rng.randf_range(0.08, 0.26)
			tri3(c - Vector3(l, 0, 0), c + Vector3(l, 0, 0), c + Vector3(0, 0, 0.008), Vector3.UP, Color("86ADA7"))
		done(false, 2)
		# The wall between the two chambers.
		var top := _level(k) + 0.13
		var foot := water_y - 0.05 + (RISE * k - 0.02 if k > 0 else 0.0)
		var nose := z1 + (0.32 if k == 0 else 0.06)
		box(Vector3(ISLAND, top - foot, nose - z0), Vector3(0, (top + foot) / 2.0, (nose + z0) / 2.0), "5F5862")
		start()
		bricks(Vector3(-ISLAND / 2.0, foot, nose + 0.002), Vector3.RIGHT, Vector3.BACK, ISLAND, top - foot, 1.0, Vector2(0.11, 0.05), BLUES)
		for s in [-1.0, 1.0]:
			bricks(Vector3(s * (ISLAND / 2.0 + 0.002), foot, z0), Vector3.BACK, Vector3(s, 0, 0), nose - z0, top - foot, 1.0, Vector2(0.13, 0.05), BLUES)
		done(true)
		var z := z0
		while z < nose - 0.02:
			var l := minf(rng.randf_range(0.3, 0.42), nose - z)
			box(Vector3(ISLAND + 0.06, 0.05, l - 0.008), Vector3(0, top + 0.01, z + l / 2.0), SANDSTONE[rng.randi() % 4])
			z += l
		cyl(0.03, 0.1, Vector3(0, top + 0.08, z0 + 1.2), IRON, 8)
		cyl(0.038, 0.016, Vector3(0, top + 0.13, z0 + 1.2), IRON, 8)
		for s in [-1.0, 1.0]:
			_gate(k, s, z1, top)
	# Steps up the right bank beside the top lock.
	for k in 7:
		box(Vector3(0.4, 0.07, 0.1), Vector3(half + 0.42, top_at(1.0) + 0.03 + k * 0.066, UP_Z + 0.42 - k * 0.095), SANDSTONE[k % 4])


## One gate: oak planks in a black frame across the chamber on side s, a plank
## walk and rail on top, and its balance beam out over the bank.
func _gate(k: int, s: float, z: float, island_top: float) -> void:
	var low := water_y + RISE * k
	var w := half - ISLAND / 2.0
	var hinge := s * half
	var foot := low - 0.06
	var top := _level(k) + 0.1
	var hh := top - foot
	var yaw := s * 0.1
	var b := Basis(Vector3.UP, yaw)
	var c := Vector3(s * (ISLAND / 2.0 + w / 2.0), foot, z)
	var n := 11
	for j in n:
		m._box(Vector3(w / n - 0.004, hh, 0.045), Transform3D(b, c + b * Vector3((j + 0.5) * w / n - w / 2.0, hh / 2.0, 0)), OAK[(j + k) % 3])
	for y in [0.06, hh * 0.5, hh - 0.03]:
		m._box(Vector3(w, 0.055, 0.07), Transform3D(b, c + b * Vector3(0, y, 0.004)), "3A4243")
	for x in [-w / 2.0 + 0.04, 0.0, w / 2.0 - 0.04]:
		m._box(Vector3(0.07, hh + 0.03, 0.075), Transform3D(b, c + b * Vector3(x, hh / 2.0, 0.004)), "3A4243")
	# The walk along it, on brackets, with a white handrail.
	m._box(Vector3(w, 0.02, 0.12), Transform3D(b, c + b * Vector3(0, hh + 0.02, 0.06)), "8A7458")
	for j in 5:
		m._box(Vector3(0.014, 0.17, 0.014), Transform3D(b, c + b * Vector3(lerpf(-w / 2.0 + 0.06, w / 2.0 - 0.06, j / 4.0), hh + 0.1, 0.1)), "F2EDE0")
	m._box(Vector3(w - 0.1, 0.014, 0.016), Transform3D(b, c + b * Vector3(0, hh + 0.185, 0.1)), "F2EDE0")
	# The heel post up to the bank's level, and the beam.
	var bank := h(s * (half + 0.4), z) + 0.02
	var by := maxf(top + 0.06, bank + 0.17)
	box(Vector3(0.1, by - foot + 0.04, 0.1), Vector3(hinge - s * 0.05, (by + foot) / 2.0, z), "3A4243")
	var out := (Vector3(s, 0, 0.12)).normalized()
	var l := 1.15
	var at := Vector3(hinge, by, z)
	var bb := Basis(Vector3.UP, atan2(-out.z, out.x))
	m._box(Vector3(l + 0.4, 0.085, 0.09), Transform3D(bb, at + out * (l / 2.0 - 0.2)), "26231F")
	m._box(Vector3(0.2, 0.09, 0.095), Transform3D(bb, at + out * (l - 0.1)), "F4F1E8")
	# The paddle's rack and gear on the gate.
	m._box(Vector3(0.03, 0.34, 0.03), Transform3D(b, c + b * Vector3(-s * 0.2, hh + 0.14, -0.03)), IRON)
	m._box(Vector3(0.1, 0.09, 0.07), Transform3D(b, c + b * Vector3(-s * 0.2, hh + 0.12, -0.03)), "3A3F44")
	# Water through the joints: thin jets, and from one gate of each pair the
	# open paddle's white rush.
	var rush := (s > 0.0) == (k % 2 == 0)
	for j in 5:
		var x := rng.randf_range(-w / 2.0 + 0.1, w / 2.0 - 0.1)
		var y := rng.randf_range(0.2, 0.36)
		m._box(Vector3(0.012, y, 0.01), Transform3D(b, c + b * Vector3(x, 0.06 + y / 2.0, 0.05)), ["CFE3E2", "B5D6D4"][j % 2], true, false)
	if rush:
		# An arc of water out of the paddle hole, in strands that spread.
		for j in 11:
			var off := (j - 5) * 0.021
			var reach := 0.3 + 0.07 * (1.5 - absf(j - 5) * 0.3)
			var from := c + b * Vector3(-s * 0.2 + off, 0.26, 0.04)
			for i in 4:
				var t0 := i / 4.0
				var t1 := (i + 1) / 4.0
				var p0 := from + b * Vector3(off * t0 * 0.9, -0.22 * t0 * t0, reach * t0)
				var p1 := from + b * Vector3(off * t1 * 0.9, -0.22 * t1 * t1, reach * t1)
				beam(p0, p1, 0.015 + 0.006 * t1, ["BFDAD7", "E6F1EF", "A9CBC8", "F3F8F6"][(i + j * 3) % 4], 4)
		falling(range(5).map(func(i): return c + b * Vector3(-s * 0.2, 0.26 - 0.22 * (i / 4.0) * (i / 4.0), 0.04 + 0.4 * i / 4.0)), b * Vector3.RIGHT, 0.3, 10, 1.0, 0.03)
		m._box(Vector3(0.28, 0.13, 0.02), Transform3D(b, c + b * Vector3(-s * 0.2, 0.26, 0.03)), "1C1B1E", true, false)
	for j in (26 if rush else 9):
		var reach := 0.75 if rush else 0.2
		_bit(Vector3(rng.randf_range(0.07, 0.16), rng.randf_range(0.02, 0.06), rng.randf_range(0.06, 0.13)),
			Vector3(c.x + (rng.randf_range(-0.36, 0.2) * s if rush else rng.randf_range(-w / 2.2, w / 2.2)), low + 0.012, z + 0.1 + rng.randf() * reach), "F3F8F6" if j % 3 else "CFE3E2")
	# The number on the bank by the bottom gate.
	if s > 0.0:
		var np := on(half + 0.28, z + 0.34)
		box(Vector3(0.03, 0.2, 0.03), np + Vector3(0, 0.1, 0), "3A4243")
		box(Vector3(0.17, 0.11, 0.014), np + Vector3(0, 0.21, 0.016), "F4F1E8", 0.0, false)
		label(str(34 - k), np + Vector3(0, 0.21, 0.025), Vector3.BACK, 44)


func _boats() -> void:
	var cols := [["2E6E4E", "C8302A", "E8C860"], ["27507E", "D9A23A", "E6DCC2"], ["8E2A22", "2E6E4E", "E8C860"]]
	narrowboat(Vector3(-0.95, _level(0) + 0.01, -3.35), 0.0, cols[1], "crates", "ENDEAVOUR")
	narrowboat(Vector3(0.95, _level(1) + 0.01, -6.15), 0.0, cols[2], "coal", "TRENT")
	narrowboat(Vector3(half - 0.24, water_y, 3.1), 0.0, cols[2], "sheet", "JESSIE")
	var before: int = m.get_child_count()
	var at := Vector3(-0.75, 0, -0.35)
	narrowboat(Vector3(at.x, water_y, at.z), 0.0, cols[0], "crates", "PRIDE")
	worker(Vector3(at.x, water_y + 0.07, at.z - 1.16), 0.0, "5C4A3A")
	worker(Vector3(at.x + 0.06, water_y + 0.07, at.z + 1.02), 0.4, "7A4A52", true)
	group(before, at, "glide", Vector4(0, 0, 0.2, 40.0))
	for d in [[0.6, 1.2, 0.6, true], [0.8, 1.4, 1.1, false], [0.5, 1.6, 0.2, false]]:
		duck(Vector3(d[0], water_y, d[1]), d[2], d[3])


# ---------------------------------------------------------------- the left bank

func _lock_paving() -> void:
	var rt := top_at(1.0)
	start()
	paving(Rect2(-half - 3.2, -5.9, 3.07, 5.42), TOP + 0.002, Vector2(0.13, 0.09), ["7A6E66", "857870", "6E645E", "8A7A6A"], "564E48", 0.05)
	paving(Rect2(half + 0.13, -6.5, 1.5, 6.02), rt + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.05)
	paving(Rect2(half + 0.13, 0.46, 1.9, 2.1), rt + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.08)
	paving(Rect2(-half - 2.03, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.06)
	done(true)


## The pot works: a long three-floor range with an arched gateway, bottle kilns
## rising behind and beside it.
func _pot_works() -> void:
	var fr := block(Vector3(-4.2, TOP, -4.3), 3.0, 0.85, 3, 0.38, 0.0, 10, 3, "fr", 0.34, [2], 0.4, Vector2(0.15, 0.2))
	var wh := 3.0 * 0.38 + 0.1
	start()
	arch_hole(fr * Vector3(0.45, 0, 0.436), 0.42, 0.5, Vector3.BACK)
	# A window in three over the gate, as the pottery towns have.
	quad(fr * Vector3(0.2, 0.5, 0.44), Vector3(0.5, 0, 0), Vector3(0, 0.3, 0), Vector3.BACK, Color("E6DCC2"))
	for k in 3:
		quad(fr * Vector3(0.225 + k * 0.155, 0.53, 0.445), Vector3(0.13, 0, 0), Vector3(0, 0.24 if k != 1 else 0.25, 0), Vector3.BACK, Color(GLASS[k]))
	done()
	name_band("ADAMS & SONS  POTTERS", fr * Vector3(0.0, wh - 0.05, 0.43), Vector3.BACK, 2.1, 62, 0.11)
	# A cupola with the works' bell.
	box(Vector3(0.2, 0.2, 0.2), fr * Vector3(0.45, wh + 0.4, 0), "EDE4CC")
	m._cyl(0.18, 0.16, Transform3D(Basis(Vector3.UP, PI / 4.0), fr * Vector3(0.45, wh + 0.58, 0)), "5E8A80", 4, 0.02)
	bottle_kiln(Vector3(-3.05, TOP, -2.35), 1.15)
	bottle_kiln(Vector3(-4.15, TOP, -2.6), 1.0, false)
	bottle_kiln(Vector3(-3.5, TOP, -5.6), 1.45)
	bottle_kiln(Vector3(-4.9, TOP, -5.8), 1.5, false)
	bottle_kiln(Vector3(-6.4, TOP, -5.2), 1.4)
	bottle_kiln(Vector3(-5.6, TOP, -2.7), 1.1)
	stack(Vector3(-2.5, TOP, -6.5), 2.8, 0.15)
	block(Vector3(-7.4, TOP, -3.7), 2.0, 0.8, 2, 0.4, 0.0, 6, 2, "fr", 0.32, [], 0.35)


## The yard before the kilns: saggars in stacks, crates of ware in straw, clay
## weathering, a placer with a board of pots.
func _ware_yard() -> void:
	for q in [[-2.15, -1.95, 5], [-2.33, -1.97, 4], [-2.2, -2.15, 6], [-2.4, -2.2, 3], [-3.75, -1.6, 5], [-3.92, -1.65, 4], [-3.8, -1.82, 3], [-2.1, -3.3, 5], [-2.28, -3.35, 6], [-2.18, -3.52, 4]]:
		for k in q[2]:
			cyl(0.08, 0.058, Vector3(q[0] + rng.randf_range(-0.005, 0.005), TOP + 0.03 + k * 0.062, q[1]), ["C9A27A", "BC936A", "D2AE88"][(k + int(q[2])) % 3], 10)
	for q in [[-2.1, -1.05], [-2.33, -0.95], [-2.2, -1.28], [-2.75, -1.05]]:
		var p := Vector3(q[0], TOP, q[1])
		crate(p, 0.19, rng.randf_range(-0.2, 0.2))
		for k in 7:
			_bit(Vector3(0.05, 0.035, 0.05), p + Vector3(rng.randf_range(-0.065, 0.065), 0.165, rng.randf_range(-0.065, 0.065)), WARE[k % 5])
		for k in 5:
			beam(p + Vector3(rng.randf_range(-0.08, 0.08), 0.15, 0.09), p + Vector3(rng.randf_range(-0.1, 0.1), 0.11, 0.12), 0.005, "E2C878", 3)
	# Clay in grey heaps, a bench of finished jugs and plates.
	for q in [[-4.55, -1.2, 0.55], [-5.05, -1.3, 0.45]]:
		m._cyl(q[2] * 0.5, q[2] * 0.42, Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], TOP + q[2] * 0.2, q[1])), "A8A49A", 8, q[2] * 0.12)
		for k in 8:
			_bit(Vector3(0.1, 0.06, 0.08), Vector3(q[0] + rng.randf_range(-0.28, 0.28), TOP + 0.03, q[1] + rng.randf_range(-0.2, 0.25)), ["B4B0A4", "9C988E"][k % 2])
	box(Vector3(0.75, 0.018, 0.16), Vector3(-3.15, TOP + 0.17, -0.95), "8A6540")
	for s in [-0.3, 0.3]:
		box(Vector3(0.02, 0.17, 0.14), Vector3(-3.15 + s, TOP + 0.085, -0.95), "6E5038")
	for k in 9:
		var p := Vector3(-3.48 + k * 0.082, TOP + 0.18, -0.95 + 0.03 * (k % 2))
		cyl(0.022, 0.045, p + Vector3(0, 0.022, 0), WARE[k % 5], 8, 0.028)
		if k % 3 == 0:
			cyl(0.012, 0.03, p + Vector3(0, 0.058, 0), WARE[k % 5], 6, 0.018)
	# The placer.
	var w := Vector3(-2.6, TOP, -1.55)
	worker(w, 0.5, "EDE4CC")
	m._box(Vector3(0.5, 0.012, 0.09), Transform3D(Basis(Vector3.UP, 0.5), w + Vector3(0, 0.275, 0)), "A87B4C")
	for k in 6:
		cyl(0.02, 0.035, w + Basis(Vector3.UP, 0.5) * Vector3(-0.2 + k * 0.08, 0.3, 0), WARE[k % 5], 7, 0.026)
	_cart(Vector3(-4.2, 0, -0.85), 2.9)


# ---------------------------------------------------------------- the right bank

## The lock-keeper's cottage, whitewashed, roses round its door, the paddle
## keys on their rack, a bench, cabbages.
func _cottage_by_locks() -> void:
	var y := top_at(1.0)
	var c := Vector3(3.25, y, -3.1)
	gable(Vector2(c.x, c.z), 1.15, 0.62, 0.5, 0.3, 0.0, "EAE2CE", ROOF, "34323A", y - 0.02)
	var o := c + Vector3(-0.575, 0, 0.314)
	start()
	quad(o, Vector3(1.15, 0, 0), Vector3(0, 0.07, 0), Vector3.BACK, Color("34323A"))
	quad(o + Vector3(0.49, 0, 0.004), Vector3(0.17, 0, 0), Vector3(0, 0.32, 0), Vector3.BACK, Color("C9B996"))
	quad(o + Vector3(0.515, 0, 0.007), Vector3(0.12, 0, 0), Vector3(0, 0.29, 0), Vector3.BACK, Color("27507E"))
	for x in [0.24, 0.92]:
		_sash(o + Vector3(x, 0.25, 0.004), Vector3.RIGHT, Vector3.BACK, Vector2(0.16, 0.18))
	_sash(c + Vector3(-0.578, 0.26, 0), Vector3.BACK, Vector3.LEFT, Vector2(0.14, 0.17))
	done()
	for s in [-1.0, 1.0]:
		box(Vector3(0.12, 0.24, 0.16), c + Vector3(s * 0.46, 0.85, 0), "7E4437")
		for j in 2:
			cyl(0.018, 0.07, c + Vector3(s * 0.46, 1.0, (j - 0.5) * 0.07), "B5734E", 6)
	for k in 26:
		var a := lerpf(-0.2, PI + 0.2, k / 25.0)
		var p := o + Vector3(0.575 + cos(a) * 0.12, 0.24 + maxf(-0.22, sin(a) * 0.13 - (0.2 * rng.randf() if absf(cos(a)) > 0.85 else 0.0)), 0.015)
		_bit(Vector3.ONE * rng.randf_range(0.035, 0.055), p, "D8586A" if k % 4 == 0 else ["5E7A3C", "6E8C46"][k % 2])
	box(Vector3(0.36, 0.015, 0.09), o + Vector3(0.95, 0.09, 0.1), "8A6540")
	for s in [-0.14, 0.14]:
		box(Vector3(0.02, 0.09, 0.08), o + Vector3(0.95 + s, 0.045, 0.1), "6E5038")
	# The garden in front: a picket fence, cabbages in rows, sunflowers.
	for k in 15:
		box(Vector3(0.026, 0.14, 0.01), Vector3(3.45 + k * 0.07, y + 0.07, -1.35), "F2EDE0", 0.0, false)
	box(Vector3(1.02, 0.014, 0.012), Vector3(3.94, y + 0.1, -1.36), "F2EDE0", 0.0, false)
	box(Vector3(1.0, 0.012, 1.0), Vector3(3.95, y + 0.004, -1.95), "6A5040", 0.0, false)
	for i in 5:
		for j in 4:
			var p := Vector3(3.56 + i * 0.19, y + 0.02, -1.6 - j * 0.22)
			_bit(Vector3(0.1, 0.07, 0.1), p, ["7FA858", "8FB868", "6E9A4C"][(i + j) % 3])
	for k in 5:
		var p := Vector3(4.62, y, -1.5 - k * 0.2)
		beam(p, p + Vector3(0, 0.3 + 0.04 * (k % 2), 0), 0.008, "5E7A3C", 4)
		cyl(0.045, 0.014, p + Vector3(0, 0.31 + 0.04 * (k % 2), 0.02), "F2C83A", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.022, 0.018, p + Vector3(0, 0.31 + 0.04 * (k % 2), 0.024), "5A3A24", 6, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	horse(Vector3(2.45, y, -1.15), 1.35, "B0A89C")
	for k in 2:
		barrel(Vector3(2.85, y, -2.62 - 0.13 * k), 1.0)


func _lower_potbank() -> void:
	var y := top_at(1.0)
	bottle_kiln(Vector3(5.3, y, -4.0), 1.3)
	bottle_kiln(Vector3(6.5, y, -4.4), 1.45, false)
	bottle_kiln(Vector3(5.9, y, -5.6), 1.5)
	block(Vector3(5.8, y, -2.9), 1.8, 0.7, 2, 0.4, 0.0, 6, 2, "fl", 0.3, [], 0.35)
	for q in [[4.55, -3.6, 5], [4.72, -3.65, 4], [4.6, -3.82, 3]]:
		for k in q[2]:
			cyl(0.08, 0.058, Vector3(q[0], y + 0.03 + k * 0.062, q[1]), ["C9A27A", "BC936A", "D2AE88"][k % 3], 10)
	stack(Vector3(7.8, y, -5.6), 2.7, 0.15)


## The flint mill on the hill: a tarred tower with white sails, turning.
func _flint_mill() -> void:
	var p := g(3.5, -10.6) - Vector3(0, 0.08, 0)
	cyl(0.42, 1.25, p + Vector3(0, 0.62, 0), "3E3A3E", 10, 0.27)
	cyl(0.29, 0.05, p + Vector3(0, 1.26, 0), "EDE4CC", 10)
	sph(Vector3(0.58, 0.42, 0.58), p + Vector3(0, 1.28, 0), "EDE4CC", 10)
	start()
	for y in [0.35, 0.75, 1.05]:
		_sash(p + Vector3(0, y, 0.42 - y * 0.12 + 0.005), Vector3.RIGHT, Vector3.BACK, Vector2(0.1, 0.13), true)
	done()
	var hub := p + Vector3(0, 1.36, 0.42)
	beam(p + Vector3(0, 1.36, 0.1), hub, 0.03, "4A4036", 6)
	var before: int = m.get_child_count()
	for k in 4:
		var b := Basis(Vector3.BACK, k * PI / 2.0 + 0.4)
		m._box(Vector3(0.026, 1.0, 0.02), Transform3D(b, hub + b * Vector3(0, 0.5, 0)), "6E5540")
		m._box(Vector3(0.17, 0.78, 0.008), Transform3D(b, hub + b * Vector3(0.1, 0.58, 0)), "F2EDE0")
		for j in 5:
			m._box(Vector3(0.18, 0.012, 0.014), Transform3D(b, hub + b * Vector3(0.1, 0.24 + j * 0.17, 0.004)), "6E5540", true, false)
	cyl(0.05, 0.06, hub, "3A3F44", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	group(before, hub, "spin", Vector4(0, 0, 1, -0.6))


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	for q in [[-2.2, 0.95], [-2.42, 1.0], [-2.3, 1.22], [-2.62, 1.2]]:
		var p := Vector3(q[0], TOP, q[1])
		crate(p, 0.19, rng.randf_range(-0.2, 0.2))
		for k in 6:
			_bit(Vector3(0.05, 0.035, 0.05), p + Vector3(rng.randf_range(-0.065, 0.065), 0.165, rng.randf_range(-0.065, 0.065)), WARE[k % 5])
	# Broken ware tipped in a heap.
	for k in 70:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.42
		m._box(Vector3(0.07, 0.012, 0.06) * rng.randf_range(0.7, 1.3), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), a), Vector3(-3.2 + cos(a) * r, TOP + maxf(0.01, 0.17 - r * 0.4), 1.75 + sin(a) * r)), WARE[k % 5], true, false)
	m._cyl(0.4, 0.14, Transform3D(Basis(), Vector3(-3.2, TOP + 0.06, 1.75)), "B8A890", 9, 0.06)
	gas_lamp(Vector3(-3.6, TOP, 0.68))
	for q in [[-2.1, 1.75, 4], [-2.28, 1.8, 5], [-2.2, 1.97, 3]]:
		for k in q[2]:
			cyl(0.08, 0.058, Vector3(q[0], TOP + 0.03 + k * 0.062, q[1]), ["C9A27A", "BC936A", "D2AE88"][k % 3], 10)


func _front_right() -> void:
	var y := top_at(1.0)
	coal_heap(Vector3(3.1, y, 1.5), 0.75)
	gas_lamp(Vector3(2.6, y, 0.68))
	for q in [[2.15, 0.95, 0.0], [2.35, 1.25, 0.0], [2.25, 1.1, 0.13]]:
		box(Vector3(0.26, 0.13, 0.18), Vector3(q[0], y + 0.065 + q[2], q[1]), SANDSTONE[int(q[0] * 10.0) % 4], q[1])
	for k in 3:
		barrel(Vector3(2.15 + k * 0.125, y, 1.85), 1.0)
	for k in 6:
		box(Vector3(1.0, 0.04, 0.07), Vector3(3.2, y + 0.02 + 0.042 * (k / 3), 2.3 + 0.08 * (k % 3)), OAK[k % 3], 0.05)


func _people() -> void:
	for w in [[-2.1, -2.9, 1.2, "8A8074", false, false], [-3.4, -1.15, -2.6, "EDE4CC", true, false], [-2.95, -1.5, 1.5, "B0A48C", false, true], [-3.6, -3.4, 0.4, "8A8074", false, false],
			[2.2, -2.1, -1.4, "3F4A5C", false, false], [2.3, -4.95, -1.5, "5C4A3A", false, false], [3.0, -2.5, 0.2, "6E7A8C", true, false], [2.75, -1.3, -1.6, "5C4A3A", false, false],
			[4.2, -0.65, -0.4, "7A4A52", true, false], [-4.4, -0.65, 1.4, "5C4A3A", false, false], [2.7, 1.2, 2.4, "3C4238", false, false], [-2.75, 1.5, 0.6, "8A8074", false, true]]:
		worker(on(w[0], w[1]), w[2], w[3], w[4], w[5])
	dog(on(2.9, -2.2), 0.4, "EDE6D8")
	for p in [[2.4, 0.6], [2.5, 0.66], [-2.2, 0.7], [-2.3, -0.62]]:
		pigeon(Vector3(p[0], top_at(p[0]), p[1]))
