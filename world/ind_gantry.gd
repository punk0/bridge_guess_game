## Under the gantry, Industrial's seventh place: a stone and timber yard on a
## canal basin, about 1880. A steam crane travels over the basin on two lattice
## girders, parked right over the road its hook down: the scenario's
## `gantry`, the reason nothing tall fits in the middle. On the left masons cut
## stone in open sheds, on the right a sawmill with its saw turning, log rafts
## in the water and stacks of planks. A second crane works further up.
## While a card runs a test a barge drifts out under the span and the saw turns
## (LevelView "glide", "spin").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -9.0
const RAIL_Y := 0.88          # the scenario's gantry, -88
const LEG_X := 0.55           # the crane's legs, past the gap's edges
const CRANE := "3E5E8A"       # painted works blue
const CRANE_DARK := "2E4668"
const PALE := ["D8CDB4", "CFC2A6", "E2D8C2", "C6B898"]
const PLANK := ["C89B62", "B98A54", "D6AC74", "A97C4A"]
const LOG := ["8A6444", "7C583C", "96704E"]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 307
	noise.seed = 31
	noise.frequency = 0.25
	near_z = 6.2
	yard_back = -8.6
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z)
	_wall_iron()
	_road()
	_bridge_ends()
	_roadside()
	_yard_paving()
	_crane(0.0, 0.46, RAIL_Y, true)
	_crane(-5.4, 0.4, 1.15, false)
	_stone_yard()
	_mason_sheds()
	_saw_mill()
	_timber_yard()
	_logs()
	_barges()
	water_end([[0.0, 1.7]])
	_front_left()
	_front_right()
	terrace(Vector3(-9.0, TOP, -2.2), 0.0, 7)
	terrace(Vector3(6.2, TOP, -1.8), 0.0, 7)
	hill_town([[-7.4, -11.0, 0.08, 9], [-2.8, -11.6, -0.04, 10], [2.6, -11.2, 0.05, 9], [-5.0, -13.6, 0.1, 9], [0.6, -14.2, 0.0, 10], [5.8, -13.4, -0.08, 8]],
		[[-4.4, -10.4, 2.6, 0.15], [5.2, -10.8, 2.5, 0.15], [-8.8, -12.4, 2.4, 0.14], [2.0, -13.0, 2.3, 0.13]])
	_people()
	still_water(FAR_Z, near_z, 70, ["8FB0A8", "A2BDB2", "7FA09A"])
	for k in 28:
		var side := -1.0 if k % 2 else 1.0
		fern(side, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-4.5, -0.8), rng.randf_range(-0.75, -0.15))
	for k in 40:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.16, 4.8), TOP, rng.randf_range(0.6, 4.6)), rng.randf_range(0.7, 1.2))
	trees([[6.8, 1.8, 1.0], [-7.2, 1.8, 1.1], [-5.8, 2.8, 1.0], [7.8, -3.6, 1.1], [-8.4, -5.2, 1.1], [4.9, -8.0, 1.1], [-4.8, -8.2, 1.2]], 46, 4.4)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("5C8C84")]


func _wall_iron() -> void:
	for side in [-1.0, 1.0]:
		for z in [-4.6, -3.2, 1.5, 2.9, 4.3]:
			buttress(side, z, 0.98)
		for z in [-3.9, -1.6, 1.0, 2.2, 3.6]:
			tie_plate(side, z, -0.32)
		for z in [-2.4, 0.8, 2.5, 3.9]:
			mooring_ring(side, z, -0.62)
		chained_bollards(side, 0.75, 8)
		quay_ladder(side, 1.9 if side < 0.0 else -1.9)
		drain(side, -2.8 if side > 0.0 else 2.5, -0.5)
	for side in [-1.0, 1.0]:
		railings(Vector3(side * (half + 0.1), TOP, -0.62), Vector3(side * (half + 0.1), TOP, -1.6), 0.16)


func _yard_paving() -> void:
	start()
	paving(Rect2(-half - 4.2, -6.6, 4.07, 6.12), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.07)
	paving(Rect2(half + 0.13, -6.6, 4.07, 6.12), TOP + 0.002, Vector2(0.1, 0.07), SETT, "5C5750", 0.08)
	for side in [-1.0, 1.0]:
		paving(Rect2(half + 0.13 if side > 0.0 else -half - 2.63, 0.47, 2.5, 3.2), TOP + 0.002, Vector2(0.1, 0.07), SETT, "5C5750", 0.08)
	done(true)
	# The crane's rails along both sides, let into the paving but for the road.
	for side in [-1.0, 1.0]:
		var x: float = side * (half + LEG_X)
		for part in [[-6.6, -0.46], [0.46, 3.6]]:
			box(Vector3(0.026, 0.022, part[1] - part[0]), Vector3(x, TOP + 0.012, (part[0] + part[1]) / 2.0), "9A9C9A", 0.0, false)
			box(Vector3(0.12, 0.012, part[1] - part[0]), Vector3(x, TOP + 0.004, (part[0] + part[1]) / 2.0), "5A4434", 0.0, false)


# ---------------------------------------------------------------- the cranes

## A travelling crane over the basin at z: legs on wheels either side, two
## lattice girders dz before and behind the middle with their feet at `y`, a
## steam crab on top and a block (the far one) on its chain.
func _crane(z: float, dz: float, y: float, near: bool) -> void:
	var x := half + LEG_X
	var hh := 0.2 if near else 0.24
	for s in [-1.0, 1.0]:
		lattice(Vector3(-x - 0.16, TOP + y, z + s * dz), Vector3(x + 0.16, TOP + y, z + s * dz), hh, CRANE, 22, 0.009)
		# The walk along each girder, its handrail.
		box(Vector3(2.0 * x + 0.3, 0.014, 0.1), Vector3(0, TOP + y + hh + 0.02, z + s * (dz + 0.04)), "8A6A48", 0.0, false)
		if not near or s < 0.0:
			for k in 12:
				box(Vector3(0.008, 0.13, 0.008), Vector3(lerpf(-x, x, k / 11.0), TOP + y + hh + 0.09, z + s * (dz + 0.085)), IRON, 0.0, false)
			box(Vector3(2.0 * x, 0.008, 0.008), Vector3(0, TOP + y + hh + 0.15, z + s * (dz + 0.085)), IRON, 0.0, false)
		box(Vector3(2.0 * x + 0.2, 0.016, 0.02), Vector3(0, TOP + y + hh + 0.036, z + s * dz), "A8AAAC", 0.0, false)
	for side in [-1.0, 1.0]:
		var foot := Vector3(side * x, TOP, z)
		# The legs: two posts braced to a long bogie on the rail.
		for s in [-1.0, 1.0]:
			beam(foot + Vector3(0, 0.1, s * (dz + 0.12)), foot + Vector3(0, y + 0.02, s * dz), 0.026, CRANE, 6)
			beam(foot + Vector3(side * 0.0, y * 0.62, s * (dz + 0.045)), foot + Vector3(-side * 0.3, y + 0.01, s * dz), 0.014, CRANE, 5)
			box(Vector3(0.08, 0.07, 0.34), foot + Vector3(0, 0.085, s * (dz + 0.12)), CRANE_DARK)
			for w in [-0.1, 0.1]:
				cyl(0.045, 0.03, foot + Vector3(0, 0.05, s * (dz + 0.12) + w), "3A3F44", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		beam(foot + Vector3(0, y - 0.04, -dz), foot + Vector3(0, y - 0.04, dz), 0.018, CRANE, 5)
		if near:
			# Above the vehicles' chimneys.
			beam(foot + Vector3(0, y * 0.72, -dz - 0.03), foot + Vector3(0, y - 0.04, 0), 0.011, CRANE, 4)
			beam(foot + Vector3(0, y * 0.72, dz + 0.03), foot + Vector3(0, y - 0.04, 0), 0.011, CRANE, 4)
		else:
			beam(foot + Vector3(0, 0.12, -dz - 0.1), foot + Vector3(0, y - 0.06, dz), 0.011, CRANE, 4)
			beam(foot + Vector3(0, 0.12, dz + 0.1), foot + Vector3(0, y - 0.06, -dz), 0.011, CRANE, 4)
	# The crab: a trolley with boiler, winding drum, engine and its driver.
	var cx := 0.12 if near else -0.5
	var c := Vector3(cx, TOP + y + hh + 0.05, z)
	box(Vector3(0.62, 0.04, 2.0 * dz + 0.1), c + Vector3(0, 0.03, 0), CRANE_DARK)
	for sx in [-0.22, 0.22]:
		for s in [-1.0, 1.0]:
			cyl(0.035, 0.03, c + Vector3(sx, 0.0, s * dz), "3A3F44", 9, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.1, 0.3, c + Vector3(0.2, 0.2, -dz * 0.45), "2B2D31", 10)
	for yy in [0.1, 0.2, 0.3]:
		cyl(0.104, 0.012, c + Vector3(0.2, yy, -dz * 0.45), "D9A73E", 10)
	cyl(0.03, 0.2, c + Vector3(0.2, 0.43, -dz * 0.45), "2B2D31", 8, 0.036)
	steam(c + Vector3(0.2, 0.58, -dz * 0.45), 0.08)
	cyl(0.075, 0.34, c + Vector3(-0.06, 0.13, 0.0), "8A6A48", 12, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	for s in [-0.18, 0.18]:
		cyl(0.11, 0.02, c + Vector3(-0.06, 0.13, s), CRANE, 14, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	worker(c + Vector3(-0.22, 0.05, dz * 0.4), 1.2, "3F4A5C")
	# The hook and its block: high enough for the traffic below.
	var low := TOP + (0.8 if near else 0.62)
	var top := c.y + 0.06
	for s in [-0.03, 0.03]:
		beam(Vector3(cx - 0.06 + s, top, z), Vector3(cx - 0.06 + s * 0.5, low + 0.08, z), 0.006, IRON, 4)
	cyl(0.045, 0.03, Vector3(cx - 0.06, low + 0.06, z), "D9A73E", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	if near:
		# Only its hook: the block waits on the quay.
		var h0 := Vector3(cx - 0.06, low, z)
		for k in 6:
			var a0 := lerpf(PI * 0.5, -PI * 0.75, k / 6.0)
			var a1 := lerpf(PI * 0.5, -PI * 0.75, (k + 1) / 6.0)
			beam(h0 + Vector3(cos(a0), sin(a0), 0) * 0.045 - Vector3(0, 0.05, 0), h0 + Vector3(cos(a1), sin(a1), 0) * 0.045 - Vector3(0, 0.05, 0), 0.011, IRON, 5)
	else:
		_block(Vector3(cx - 0.06, low - 0.36, z), Vector3(0.5, 0.26, 0.34), 0.2)
		for s in [-1.0, 1.0]:
			beam(Vector3(cx - 0.06 + s * 0.2, low - 0.1, z), Vector3(cx - 0.06, low + 0.02, z), 0.006, IRON, 4)


## A block of fresh stone, its corners a little chipped.
func _block(p: Vector3, size: Vector3, yaw := 0.0) -> void:
	box(size, p + Vector3(0, size.y / 2.0, 0), PALE[rng.randi() % 4], yaw)
	if rng.randf() < 0.5:
		box(size * Vector3(0.6, 0.02, 0.7), p + Vector3(0, size.y + 0.004, 0), PALE[rng.randi() % 4], yaw, false)


# ---------------------------------------------------------------- left: stone

func _stone_yard() -> void:
	# Blocks in rows on sleepers, two and three high.
	for q in [[-2.95, -1.15, 2], [-3.5, -1.2, 3], [-2.9, -1.8, 1], [-3.45, -1.85, 2], [-4.1, -1.25, 2], [-4.1, -1.9, 1], [-2.95, -4.7, 2], [-3.5, -4.75, 1], [-2.9, -5.4, 2]]:
		var y := TOP
		for k in q[2]:
			var s := Vector3(rng.randf_range(0.36, 0.46), rng.randf_range(0.16, 0.2), rng.randf_range(0.3, 0.38))
			for e in [-0.12, 0.12]:
				box(Vector3(0.05, 0.025, 0.4), Vector3(q[0] + e, y + 0.012, q[1]), "7A5A3E")
			_block(Vector3(q[0] + rng.randf_range(-0.02, 0.02), y + 0.025, q[1]), s, rng.randf_range(-0.06, 0.06))
			y += s.y + 0.025
	# Finished work waiting for its carts: column drums, capitals, a lion.
	for k in 4:
		var p := Vector3(-2.15, TOP, -2.5 - k * 0.34)
		cyl(0.12, 0.2 + 0.1 * (k % 2), p + Vector3(0, 0.1 + 0.05 * (k % 2), 0), PALE[k], 14)
	for k in 3:
		var p := Vector3(-2.2, TOP, -4.0 - k * 0.42)
		cyl(0.1, 0.06, p + Vector3(0, 0.03, 0), PALE[0], 12)
		cyl(0.09, 0.1, p + Vector3(0, 0.11, 0), PALE[2], 12, 0.14)
		box(Vector3(0.3, 0.04, 0.3), p + Vector3(0, 0.18, 0), PALE[1])
	_lion(Vector3(-2.35, TOP, -1.35), -0.6)
	# Chips of stone everywhere.
	for k in 90:
		_bit(Vector3(0.05, 0.025, 0.04) * rng.randf_range(0.6, 1.5), Vector3(rng.randf_range(-5.4, -2.0), TOP + 0.01, rng.randf_range(-5.8, -0.7)), PALE[k % 4], Basis(Vector3.UP, rng.randf() * TAU))


## A carved lion on its plinth, ready for some town hall.
func _lion(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var c := PALE[2]
	m._box(Vector3(0.52, 0.1, 0.24), Transform3D(r, p + Vector3(0, 0.05, 0)), PALE[1])
	var b := func(size: Vector3, at: Vector3) -> void: sph(size, p + r * at, c, 8, r)
	b.call(Vector3(0.36, 0.14, 0.15), Vector3(-0.03, 0.18, 0))
	b.call(Vector3(0.15, 0.17, 0.15), Vector3(-0.14, 0.19, 0))
	b.call(Vector3(0.2, 0.22, 0.2), Vector3(0.13, 0.28, 0))
	b.call(Vector3(0.12, 0.12, 0.11), Vector3(0.2, 0.29, 0))
	b.call(Vector3(0.07, 0.05, 0.07), Vector3(0.255, 0.27, 0))
	for s in [-0.05, 0.05]:
		m._box(Vector3(0.2, 0.04, 0.05), Transform3D(r, p + r * Vector3(0.14, 0.12, s)), c)
		b.call(Vector3(0.04, 0.05, 0.03), Vector3(0.14, 0.38, s * 1.3))
	for k in 4:
		beam(p + r * Vector3(-0.2 - 0.02 * k, 0.14 + 0.02 * k * k * 0.5, 0.07), p + r * Vector3(-0.22 - 0.02 * k, 0.15 + 0.02 * (k + 1) * (k + 1) * 0.5, 0.07), 0.014, c, 5)


## Open sheds where masons work at their bankers, a saw frame, the works' name.
func _mason_sheds() -> void:
	for q in [[-4.5, -3.3, 2.6], [-5.8, -5.6, 2.4]]:
		var w: float = q[2]
		var c := Vector3(q[0], TOP, q[1])
		for k in 5:
			for s in [-0.5, 0.5]:
				box(Vector3(0.05, 0.56, 0.05), c + Vector3(-w / 2.0 + k * w / 4.0, 0.28, s), "5E4A38")
		prism([Vector2(-0.66, 0), Vector2(0.66, 0), Vector2(0, 0.3)], w + 0.2, Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 0.56, 0)), "8A4A3A")
		box(Vector3(w + 0.1, 0.05, 0.04), c + Vector3(0, 0.54, 0.53), "5E4A38")
		box(Vector3(w, 0.5, 0.02), c + Vector3(0, 0.25, -0.52), "7A624A")
		for k in 4:
			var p := c + Vector3(-w * 0.38 + k * w * 0.25, 0, 0.1)
			box(Vector3(0.24, 0.16, 0.22), p + Vector3(0, 0.08, 0), "6E5A44")
			_block(p + Vector3(0, 0.16, 0), Vector3(0.24, 0.14, 0.18), 0.1 * k)
			worker(p + Vector3(0.03, 0, 0.26), PI + 0.3 * (k - 1.5), ["EDE4CC", "8A8074", "C9BC9C", "5C4A3A"][k])
	name_band("JOSIAH TURNER  STONE", Vector3(-4.5, TOP + 0.66, -2.74), Vector3.BACK, 1.7, 52, 0.12)
	stack(Vector3(-5.2, TOP, -7.0), 2.5, 0.15)


# ---------------------------------------------------------------- right: timber

## The sawmill: open-fronted, a log on the bench going through the round saw,
## its engine house and chimney beside it.
func _saw_mill() -> void:
	var c := Vector3(3.9, TOP, -3.2)
	var w := 2.6
	for k in 5:
		box(Vector3(0.06, 0.72, 0.06), c + Vector3(-w / 2.0 + k * w / 4.0, 0.36, 0.6), "6E4E34")
	box(Vector3(w, 0.72, 0.04), c + Vector3(0, 0.36, -0.6), "8A6A48")
	for s in [-1.0, 1.0]:
		box(Vector3(0.04, 0.72, 1.2), c + Vector3(s * w / 2.0, 0.36, 0), "8A6A48")
	for k in 17:
		box(Vector3(w / 17.0 - 0.012, 0.28, 0.02), c + Vector3(-w / 2.0 + (k + 0.5) * w / 17.0, 0.86, 0.61), PLANK[(k * 3) % 4])
	prism([Vector2(-0.74, 0), Vector2(0.74, 0), Vector2(0, 0.4)], w + 0.2, Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 0.98, 0)), ROOF)
	name_band("BALTIC SAW MILLS", c + Vector3(0, 0.86, 0.62), Vector3.BACK, 1.6, 60, 0.15, "2E4668", "F2EAD2")
	# The bench, the log, the saw.
	box(Vector3(1.9, 0.05, 0.3), c + Vector3(-0.1, 0.24, 0.25), "7A5A3E")
	for x in [-0.95, -0.35, 0.25, 0.75]:
		box(Vector3(0.05, 0.22, 0.26), c + Vector3(x, 0.11, 0.25), "5A4030")
	beam(c + Vector3(-1.0, 0.35, 0.22), c + Vector3(0.1, 0.35, 0.22), 0.085, LOG[0], 9)
	cyl(0.086, 0.01, c + Vector3(-1.0, 0.35, 0.22), "D6B484", 9, -1.0, Basis(Vector3.BACK, PI / 2.0))
	for s in [-0.05, 0.05]:
		box(Vector3(0.7, 0.15, 0.06), c + Vector3(0.5, 0.35, 0.22 + s), PLANK[0])
	var hub := c + Vector3(0.14, 0.33, 0.35)
	var before: int = m.get_child_count()
	cyl(0.2, 0.012, hub, "C4C8CA", 18, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	for k in 18:
		var a := k * TAU / 18.0
		m._box(Vector3(0.03, 0.03, 0.012), Transform3D(Basis(Vector3.BACK, a + 0.5), hub + Vector3(cos(a), sin(a), 0) * 0.2), "D8DCDE", true, false)
	for k in 3:
		m._box(Vector3(0.3, 0.02, 0.014), Transform3D(Basis(Vector3.BACK, k * PI / 3.0), hub), "9A9EA0", true, false)
	group(before, hub, "spin", Vector4(0, 0, 1, -7.0))
	for k in 30:
		_bit(Vector3(0.07, 0.03, 0.06), c + Vector3(0.1 + rng.randf_range(-0.3, 0.3), 0.015 + 0.02 * rng.randf(), 0.5 + rng.randf_range(-0.1, 0.16)), ["E2C58E", "D8B87C"][k % 2])
	worker(c + Vector3(-0.5, 0, 0.5), PI, "5C4A3A")
	worker(c + Vector3(0.85, 0, 0.48), PI, "6E7A8C")
	block(Vector3(5.75, TOP, -3.4), 0.95, 0.9, 2, 0.42, 0.0, 3, 2, "fl", 0.35)
	stack(Vector3(6.6, TOP, -4.2), 2.6, 0.16)


## Planks in open stacks, square balks, a carter loading.
func _timber_yard() -> void:
	for q in [[2.5, -1.3, 0.9, 9], [2.45, -2.2, 0.8, 12], [3.65, -1.15, 1.0, 7], [4.85, -1.25, 1.0, 11], [2.5, -4.9, 0.9, 12], [3.7, -5.2, 1.1, 9], [5.1, -5.4, 1.0, 13]]:
		_planks(Vector3(q[0], TOP, q[1]), q[2], q[3])
	for q in [[2.35, -3.3], [2.35, -3.85]]:
		for k in 5:
			box(Vector3(0.7, 0.085, 0.085), Vector3(q[0], TOP + 0.045 + 0.09 * (k / 3), q[1] + 0.095 * (k % 3) + 0.04 * (k / 3)), PLANK[(k + 1) % 4])


func _planks(p: Vector3, l: float, rows: int) -> void:
	for k in rows:
		var y := p.y + 0.02 + k * 0.034
		for j in 4:
			box(Vector3(l + rng.randf_range(-0.04, 0.04), 0.02, 0.1), Vector3(p.x + rng.randf_range(-0.015, 0.015), y, p.z - 0.17 + j * 0.112), PLANK[rng.randi() % 4], 0.0, k == rows - 1)
		for x in [-l * 0.36, 0.0, l * 0.36]:
			box(Vector3(0.03, 0.012, 0.44), Vector3(p.x + x, y + 0.017, p.z), "8A6A48", 0.0, false)
	if rows > 10:
		# A roof of boards over the tall ones.
		m._box(Vector3(l + 0.12, 0.014, 0.56), Transform3D(Basis(Vector3.RIGHT, 0.14), p + Vector3(0, rows * 0.034 + 0.06, 0)), "7A6A58")


## Log rafts in a boom along the right wall, a man with a pike on them.
func _logs() -> void:
	for raft in [[half - 0.42, -2.9, 7, 1.5], [half - 0.36, 2.6, 6, 1.3], [half - 0.45, -5.4, 7, 1.4]]:
		for k in raft[2]:
			var x: float = raft[0] - 0.36 + k * 0.115
			var z: float = raft[1] + rng.randf_range(-0.08, 0.08)
			var l: float = raft[3] * rng.randf_range(0.88, 1.06)
			var r := rng.randf_range(0.046, 0.06)
			beam(Vector3(x, water_y + 0.012, z - l / 2.0), Vector3(x, water_y + 0.012, z + l / 2.0), r, LOG[k % 3], 8)
			cyl(r * 0.9, 0.006, Vector3(x, water_y + 0.012, z + l / 2.0 + 0.002), "D0AC7C", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		for dz in [-0.5, 0.5]:
			box(Vector3(0.82, 0.012, 0.04), Vector3(raft[0] - 0.02, water_y + 0.07, raft[1] + dz), "6E6A62", 0.0, false)
	var p := Vector3(half - 0.45, water_y + 0.065, -2.5)
	worker(p, -0.6, "4E6A5A")
	beam(p + Vector3(-0.08, 0.14, 0.02), p + Vector3(-0.42, -0.06, 0.5), 0.007, "B08A58", 4)
	for q in [[half - 1.15, -1.5, 0.5], [half - 1.3, 1.5, 2.2]]:
		var d := Vector3(cos(q[2]), 0, sin(q[2])) * 0.4
		beam(Vector3(q[0], water_y + 0.008, q[1]) - d, Vector3(q[0], water_y + 0.008, q[1]) + d, 0.045, LOG[1], 8)


func _barges() -> void:
	# A stone barge by the left wall, blocks amidships.
	narrowboat(Vector3(-half + 0.28, water_y, -3.2), 0.0, ["8E2A22", "2E6E4E", "E8C860"], "crates", "PORTLAND")
	narrowboat(Vector3(-half + 0.28, water_y, 3.3), 0.0, ["2E6E4E", "C8302A", "E8C860"], "sheet", "ASHLAR")
	var before: int = m.get_child_count()
	var at := Vector3(-0.35, 0, -1.4)
	narrowboat(Vector3(at.x, water_y, at.z), 0.0, ["27507E", "D9A23A", "E6DCC2"], "coal", "GRANITE")
	worker(Vector3(at.x, water_y + 0.07, at.z - 1.16), 0.0, "5C4A3A")
	group(before, at, "glide", Vector4(0, 0, 0.2, 40.0))
	for d in [[0.1, 1.6, 0.6, true], [0.3, 1.8, 1.1, false]]:
		duck(Vector3(d[0], water_y, d[1]), d[2], d[3])


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	_block(Vector3(-2.75, TOP + 0.02, 1.25), Vector3(0.5, 0.24, 0.34), 0.15)
	_block(Vector3(-3.35, TOP, 1.35), Vector3(0.44, 0.2, 0.36), -0.1)
	_block(Vector3(-2.85, TOP + 0.26, 1.27), Vector3(0.4, 0.17, 0.3), 0.05)
	for k in 3:
		cyl(0.13, 0.22, Vector3(-2.35 - 0.3 * k, TOP + 0.11, 2.05), PALE[k], 14)
	_cart(Vector3(-4.3, 0, 1.3), 2.9)
	gas_lamp(Vector3(-3.9, TOP, 0.7))
	for k in 30:
		_bit(Vector3(0.05, 0.025, 0.04) * rng.randf_range(0.6, 1.5), Vector3(rng.randf_range(-3.9, -2.0), TOP + 0.01, rng.randf_range(0.9, 2.3)), PALE[k % 4])


func _front_right() -> void:
	_planks(Vector3(3.5, TOP, 1.35), 0.95, 8)
	for k in 7:
		beam(Vector3(2.55, TOP + 0.06 + 0.1 * (k / 4), 1.9 + 0.12 * (k % 4) + 0.06 * (k / 4)), Vector3(3.9, TOP + 0.06 + 0.1 * (k / 4), 1.95 + 0.12 * (k % 4) + 0.06 * (k / 4)), 0.056, LOG[k % 3], 8)
		cyl(0.05, 0.008, Vector3(2.548, TOP + 0.06 + 0.1 * (k / 4), 1.9 + 0.12 * (k % 4) + 0.06 * (k / 4)), "D0AC7C", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	horse(Vector3(2.7, TOP, 1.2), 1.7, "4A3426")
	gas_lamp(Vector3(4.3, TOP, 0.7))


func _people() -> void:
	for w in [[-2.6, -0.85, 1.0, "5C4A3A", false, false], [-3.8, -2.3, 0.4, "EDE4CC", false, false], [-2.55, -3.2, -1.4, "8A8074", false, false], [2.2, -0.9, -0.5, "3C4238", false, false],
			[3.1, -1.75, 1.2, "5C4A3A", false, true], [4.3, -1.75, -1.0, "6E7A8C", false, false], [3.1, -4.4, 0.6, "8A8074", false, false], [-4.4, -0.65, 1.4, "7A4A52", true, false],
			[4.4, -0.65, -0.4, "7A4A52", true, false], [-2.4, 1.5, 2.2, "EDE4CC", false, false], [2.35, 1.5, 0.4, "5C4A3A", false, false], [-3.1, 0.9, 0.5, "8A8074", false, false]]:
		worker(Vector3(w[0], TOP + 0.006, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(2.9, TOP, 0.95), 0.4, "8A5E3A")
	for p in [[2.1, 1.1], [2.2, 1.16], [-2.1, 1.6], [-2.2, -0.75]]:
		pigeon(Vector3(p[0], TOP, p[1]))
