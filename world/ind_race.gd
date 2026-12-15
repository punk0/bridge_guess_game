## Mill race, Industrial's first place: a cotton mill's yard, about 1860. The
## race runs fast and straight between brick quay walls; it comes out from
## under a big mill at the far end, through sluice gates, and turns the iron
## wheel of Albion Mill on the left bank before it passes under the bridge.
## On the right a goods yard: a hand crane, cotton bales, a tramway with coal
## tubs, the weighing office, a street of workers' houses, a weaving shed with
## a sawtooth roof, a boiler house and its chimney. Terraces climb the hill
## behind in the smoke.
## The wheel turns and the foam runs while a card runs a test (LevelView "spin"
## and "flow"). Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const MILL_X := -1.37               # Albion Mill's wall on the race
const MILL_Z := [-4.9, -1.55]       # and its ends along it
const MILL_D := 1.65
const FH := 0.37                    # a mill floor's height
const IRON_WHEEL_R := 0.6
const WHEEL_AT := Vector3(-0.93, 0.0, -3.15)    # y is set from the water
const WHEEL_W := 0.5
const FAR_Z := -6.7                 # the face of the mill across the race
const SLUICE_Z := -5.55
const STEP := 0.17                  # the water's drop at the sluices
const FOAM_LOOP := 2.2              # the foam is the same again this far along
const FOAM_SPEED := 0.75


func build() -> void:
	m.flat_shapes = true
	rng.seed = 71
	noise.seed = 12
	noise.frequency = 0.25
	near_z = 6.2
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z)
	_quay_iron()
	_road()
	_bridge_ends()
	_roadside()
	_yard_paving()
	_albion_mill()
	_iron_wheel()
	_sluices()
	_far_mill()
	_foam()
	_goods_yard()
	_tramway()
	_weigh_office()
	_street()
	_boiler_house()
	_weaving_shed()
	_gasholder()
	_pub()
	_left_yard()
	_hill_town()
	_front_left()
	_front_right()
	_hands()
	_weeds()
	_trees()
	_clouds()
	_terrain()    # last: not under the paving


func water_args() -> Array:
	var far := FAR_Z - 0.3
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - far), Vector3(0, water_y - 0.01, (near_z + far) / 2.0), Color("5E9492")]


# ---------------------------------------------------------------- the race

## On the quay walls: buttresses, tie plates, mooring rings, ladders, drains.
func _quay_iron() -> void:
	for side in [-1.0, 1.0]:
		var face: float = side * half
		for z in [-5.0, -3.9, 1.5, 2.9, 4.3]:
			if side < 0.0 and z < -1.0:
				continue
			brick_box(Vector3(face - side * 0.03, water_y - 0.03, z), Vector3(0.07, 0.56, 0.2), Vector2(0.1, 0.05))
			box(Vector3(0.08, 0.03, 0.22), Vector3(face - side * 0.032, water_y + 0.54, z), "BCA886")
		# Iron tie plates: crosses bolted through the wall.
		for z in [-3.35, -1.7, 1.0, 2.2, 3.6]:
			if side < 0.0 and z < -1.0 and z > -4.9 and z != -1.7:
				continue
			for a in [PI / 4.0, -PI / 4.0]:
				m._box(Vector3(0.012, 0.17, 0.022), Transform3D(Basis(Vector3.RIGHT, a), Vector3(face - side * 0.008, -0.25, z)), IRON)
			sph(Vector3(0.02, 0.035, 0.035), Vector3(face - side * 0.014, -0.25, z), IRON, 6)
		for z in [-2.6, 0.78, 3.2]:
			if side < 0.0 and z < 0.0:
				continue
			cyl(0.03, 0.008, Vector3(face - side * 0.01, -0.33, z), "3A3F44", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	# An iron ladder down the right wall.
	for dz in [-0.05, 0.05]:
		box(Vector3(0.01, 0.62, 0.01), Vector3(half - 0.025, -0.3, -1.25 + dz), IRON)
	for k in 9:
		box(Vector3(0.008, 0.007, 0.1), Vector3(half - 0.025, -0.58 + k * 0.07, -1.25), IRON, 0.0, false)
	# Drains in the right wall: stone-ringed pipes, spilling down it.
	for d in [[1.0, -2.05], [1.0, 2.6]]:
		var x: float = d[0] * half
		cyl(0.075, 0.03, Vector3(x - d[0] * 0.01, -0.3, d[1]), "BCA886", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		cyl(0.05, 0.05, Vector3(x - d[0] * 0.015, -0.3, d[1]), "1C1B1E", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		box(Vector3(0.008, 0.31, 0.045), Vector3(x - d[0] * 0.045, -0.49, d[1]), "CFE3E2", 0.0, false)
		box(Vector3(0.03, 0.01, 0.04), Vector3(x - d[0] * 0.03, -0.338, d[1]), "DDEBEA", 0.0, false)
		for k in 5:
			_bit(Vector3(0.07, 0.03, 0.06), Vector3(x - d[0] * (0.05 + rng.randf() * 0.06), water_y + 0.01, d[1] + rng.randf_range(-0.06, 0.06)), "F0F6F4")
	# Railings along the quays behind the bridge, chained bollards in front.
	railings(Vector3(half + 0.1, TOP, -0.55), Vector3(half + 0.1, TOP, -1.12), 0.16)
	railings(Vector3(half + 0.1, TOP, -1.4), Vector3(half + 0.1, TOP, -1.95), 0.16)
	railings(Vector3(half + 0.1, TOP, -3.1), Vector3(half + 0.1, TOP, -5.4), 0.16)
	railings(Vector3(-half - 0.1, TOP, -0.55), Vector3(-half - 0.1, TOP, -1.5), 0.16)
	for side in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		for k in 8:
			var p := Vector3(side * (half + 0.09), TOP, 0.62 + k * 0.62)
			cyl(0.028, 0.02, p + Vector3(0, 0.01, 0), IRON, 8)
			cyl(0.02, 0.11, p + Vector3(0, 0.055, 0), IRON, 8, 0.016)
			sph(Vector3(0.05, 0.03, 0.05), p + Vector3(0, 0.118, 0), IRON, 6)
			if prev != Vector3.ZERO:
				var sag := (prev + p) / 2.0 + Vector3(0, 0.045, 0)
				beam(prev + Vector3(0, 0.09, 0), sag, 0.005, "3A3F44", 4)
				beam(sag, p + Vector3(0, 0.09, 0), 0.005, "3A3F44", 4)
			prev = p


## The fast water: streaks and flecks of foam on the surface, the same again
## every FOAM_LOOP along the race, so they can run on for ever ("flow").
func _foam() -> void:
	var node := Node3D.new()
	node.name = "Foam"
	node.set_meta("flow", Vector4(0, 0, FOAM_SPEED, FOAM_LOOP / FOAM_SPEED))
	m.add_child(node)
	start()
	var y := water_y + 0.004
	var one := []
	for k in 120:
		var x := rng.randf_range(-half + 0.04, half - 0.04)
		one.append([x, rng.randf() * FOAM_LOOP, rng.randf_range(0.004, 0.013), rng.randf_range(0.35, 1.2),
			["7DABA8", "74A29F", "8AB5B1", "6C9A98", "A4C6C1"][rng.randi() % 5]])
	for k in 34:
		# Flecks, most by the walls and in the wheel's wake.
		var x: float = [rng.randf_range(-half + 0.03, -half + 0.5), rng.randf_range(half - 0.25, half - 0.03), rng.randf_range(-half, half)][rng.randi() % 3]
		one.append([x, rng.randf() * FOAM_LOOP, rng.randf_range(0.007, 0.014), rng.randf_range(0.1, 0.24), "B9D2CE"])
	var z0 := FAR_Z - FOAM_LOOP + 1.0
	var loops := ceili((near_z - z0) / FOAM_LOOP)
	for l in loops:
		for s in one:
			var at: float = z0 + l * FOAM_LOOP + s[1]
			if at > near_z - s[3] - FOAM_LOOP * 0.0:
				continue
			# A thin diamond, longest down the stream.
			var c := Vector3(s[0], y + 0.0006 * (int(s[1] * 100.0) % 5), at)
			var col := Color(s[4])
			var a := c + Vector3(0, 0, s[3] / 2.0)
			var b := c - Vector3(0, 0, s[3] / 2.0)
			tri3(a, b, c + Vector3(s[2], 0, 0), Vector3.UP, col)
			tri3(a, b, c - Vector3(s[2], 0, 0), Vector3.UP, col)
	done(false, 2, node)


## Albion Mill: four floors of windows on the race, its gable end to the
## bridge with a loading door on every floor under a hoist, a stair tower.
func _albion_mill() -> void:
	var z0: float = MILL_Z[0]
	var z1: float = MILL_Z[1]
	var w := z1 - z0
	var x1 := MILL_X
	var x0 := MILL_X - MILL_D
	var wh := 4.0 * FH + 0.1
	gable(Vector2((x0 + x1) / 2.0, (z0 + z1) / 2.0), w, MILL_D, wh, 0.5, PI / 2.0, "7C4436", ROOF, "", TOP - 0.02)
	start()
	facade(Vector3(x1 + 0.004, TOP, z1), Vector3(0, 0, -1), Vector3.RIGHT, w, 11, 4, FH)
	facade(Vector3(x0, TOP, z1 + 0.004), Vector3.RIGHT, Vector3.BACK, MILL_D, 5, 4, FH, Vector2(0.17, 0.21),
		[[2, 0], [2, 1], [2, 2], [2, 3]])
	facade(Vector3(x0 - 0.004, TOP, z0), Vector3(0, 0, 1), Vector3.LEFT, w, 11, 4, FH)
	# The gable: odd bricks and a round window.
	var gy := TOP + wh
	var gc := Vector3((x0 + x1) / 2.0, gy, z1 + 0.006)
	for k in 70:
		var yy := rng.randf_range(0.02, 0.42)
		var reach := MILL_D / 2.0 * (1.0 - yy / 0.5) - 0.12
		quad(gc + Vector3(rng.randf_range(-reach, reach), yy, 0), Vector3(0.1, 0, 0), Vector3(0, 0.038, 0), Vector3.BACK, tint(Color(BRICK[rng.randi() % BRICK.size()]), 0.85))
	# The loading doors, one above another.
	for f in 4:
		var c := Vector3((x0 + x1) / 2.0, TOP + f * FH, z1 + 0.022)
		quad(c + Vector3(-0.13, 0.0, 0), Vector3(0.26, 0, 0), Vector3(0, 0.3, 0), Vector3.BACK, Color("C2AE8A"))
		var open := f == 1
		quad(c + Vector3(-0.105, 0.01, 0.003), Vector3(0.21, 0, 0), Vector3(0, 0.265, 0), Vector3.BACK, Color("26221F" if open else "234638"))
		if not open:
			for k in 5:
				quad(c + Vector3(-0.1 + k * 0.042, 0.015, 0.006), Vector3(0.034, 0, 0), Vector3(0, 0.255, 0), Vector3.BACK, tint(Color("2F5A48"), 1.0 - 0.06 * (k % 2)))
	done()
	var dx := (x0 + x1) / 2.0
	for f in range(1, 4):
		box(Vector3(0.3, 0.02, 0.11), Vector3(dx, TOP + f * FH - 0.008, z1 + 0.055), "7A5A3E")
	for s in [-1.0, 1.0]:
		m._box(Vector3(0.1, 0.25, 0.012), Transform3D(Basis(Vector3.UP, s * 1.15), Vector3(dx + s * 0.135, TOP + FH + 0.14, z1 + 0.06)), "234638")
	# The hoist: a covered beam in the gable, a bale on its chain.
	box(Vector3(0.22, 0.2, 0.3), Vector3(dx, gy + 0.1, z1 + 0.13), "6E4E34")
	var lb := Basis(Vector3.UP, PI / 2.0)
	prism([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0, 0.12)], 0.36, Transform3D(Basis(), Vector3(dx, gy + 0.2, z1 + 0.14)), ROOF)
	beam(Vector3(dx, gy + 0.0, z1 + 0.22), Vector3(dx, TOP + 0.98, z1 + 0.22), 0.005, IRON, 4)
	cyl(0.028, 0.014, Vector3(dx, gy - 0.03, z1 + 0.22), IRON, 8, -1.0, lb * Basis(Vector3.RIGHT, PI / 2.0))
	bale(Vector3(dx, TOP + 0.83, z1 + 0.22), 0.1)
	# The name across the gable end, painted on a white band.
	box(Vector3(MILL_D - 0.06, 0.1, 0.014), Vector3(dx, gy - 0.04, z1 + 0.012), "E6DCC2", 0.0, false)
	label("ALBION", Vector3(dx - 0.45, gy - 0.04, z1 + 0.022), Vector3.BACK, 66, Color("2A2A2C"))
	label("MILL", Vector3(dx + 0.45, gy - 0.04, z1 + 0.022), Vector3.BACK, 66, Color("2A2A2C"))
	# Rain pipes, with hoppers, at the corners the bridge sees.
	for p in [Vector3(x1 - 0.03, 0, z1 + 0.02), Vector3(x0 + 0.03, 0, z1 + 0.02), Vector3(x1 + 0.02, 0, z1 - 0.32)]:
		cyl(0.013, wh - 0.05, Vector3(p.x, TOP + wh / 2.0, p.z), IRON, 6)
		box(Vector3(0.05, 0.045, 0.035), Vector3(p.x, TOP + wh - 0.04, p.z), IRON)
	# Roof lights along the slope over the race.
	var n := Vector3(0.5, MILL_D / 2.0, 0).normalized()
	for k in 7:
		var z := z1 - 0.35 - k * 0.43
		var at := Vector3(x1 - MILL_D * 0.2, TOP + wh + 0.22, z) + n * 0.045
		m._box(Vector3(0.28, 0.012, 0.2), Transform3D(Basis(Vector3(n.y, -n.x, 0), n, Vector3.BACK), at), "9FB6BE", true, false)
	# The stair tower on the yard side.
	var tx := x0 - 0.2
	var tz := z1 - 0.5
	var th := wh + 0.75
	box(Vector3(0.5, th, 0.5), Vector3(tx, TOP + th / 2.0, tz), "7F463A")
	start()
	for f in [[Vector3(tx - 0.25, TOP, tz + 0.254), Vector3.RIGHT, Vector3.BACK], [Vector3(tx - 0.254, TOP, tz - 0.25), Vector3.BACK, Vector3.LEFT], [Vector3(tx + 0.254, TOP, tz + 0.25), Vector3.FORWARD, Vector3.RIGHT]]:
		bricks(f[0], f[1], f[2], 0.5, th, 0.3, Vector2(0.1, 0.045), BRICK, "84483A")
		for k in 5:
			mill_window(f[0] + f[1] * 0.25 + Vector3(0, 0.3 + k * 0.4, 0), f[1], f[2], Vector2(0.11, 0.18), Vector2i(2, 3))
	done()
	box(Vector3(0.58, 0.05, 0.58), Vector3(tx, TOP + th, tz), "C2AE8A")
	m._cyl(0.4, 0.42, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(tx, TOP + th + 0.23, tz)), ROOF, 4, 0.02)
	cyl(0.008, 0.28, Vector3(tx, TOP + th + 0.56, tz), IRON, 5)
	box(Vector3(0.14, 0.03, 0.006), Vector3(tx + 0.02, TOP + th + 0.62, tz), "C9A24A")


## The wheel: iron rims and spokes, timber floats, on an axle from the mill's
## wall to a brick pier in the race. It faces across the stream, as a wheel
## must, so the cards see its floats come round.
func _iron_wheel() -> void:
	var c := Vector3(WHEEL_AT.x, water_y + 0.5, WHEEL_AT.z)
	var before: int = m.get_child_count()
	var n := 20
	var hw := WHEEL_W / 2.0
	for side in [-hw, 0.0, hw]:
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			for r in ([IRON_WHEEL_R - 0.02, IRON_WHEEL_R - 0.13] if side != 0.0 else [IRON_WHEEL_R - 0.13]):
				beam(c + Vector3(side, sin(a0) * r, cos(a0) * r), c + Vector3(side, sin(a1) * r, cos(a1) * r), 0.016 if r > 0.5 else 0.011, "5A3A2A", 4)
		for k in 10:
			var a := TAU * k / 10.0
			beam(c + Vector3(side * 0.8, sin(a) * 0.06, cos(a) * 0.06), c + Vector3(side, sin(a) * (IRON_WHEEL_R - 0.03), cos(a) * (IRON_WHEEL_R - 0.03)), 0.011, "3A3F44", 4)
	for k in n:
		var a := TAU * (k + 0.5) / n
		var r := IRON_WHEEL_R - 0.065
		m._box(Vector3(WHEEL_W - 0.02, 0.018, 0.14), Transform3D(Basis(Vector3.RIGHT, -a), c + Vector3(0, sin(a) * r, cos(a) * r)),
			["7A5A3A", "6B4C30", "84643F"][k % 3])
	for s in [-hw * 0.85, 0.0, hw * 0.85]:
		cyl(0.075, 0.05, c + Vector3(s, 0, 0), IRON, 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	cyl(0.035, WHEEL_W + 0.3, c, "4A4E52", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	var spinner := Node3D.new()
	spinner.name = "IronWheel"
	spinner.position = c
	spinner.set_meta("spin", Vector4(1, 0, 0, -FOAM_SPEED / IRON_WHEEL_R))
	m.add_child(spinner)
	for q: Node in m.get_children().slice(before, m.get_child_count() - 1):
		var mi := q as Node3D
		var xf := mi.transform
		m.remove_child(mi)
		spinner.add_child(mi)
		mi.transform = Transform3D(Basis(), -c) * xf
	# The pier for the axle's outer end, and the bearing on it; the bearing box
	# in the mill's wall.
	var px := c.x + hw + 0.12
	box(Vector3(0.13, 0.52, 0.3), Vector3(px, water_y + 0.2, c.z), "7E4437")
	start()
	bricks(Vector3(px - 0.065, water_y - 0.04, c.z + 0.154), Vector3.RIGHT, Vector3.BACK, 0.13, 0.48, 1.0, Vector2(0.065, 0.045))
	bricks(Vector3(px + 0.069, water_y - 0.04, c.z + 0.15), Vector3.FORWARD, Vector3.RIGHT, 0.3, 0.48, 1.0, Vector2(0.1, 0.045))
	done()
	box(Vector3(0.16, 0.035, 0.33), Vector3(px, water_y + 0.46, c.z), "C2AE8A")
	box(Vector3(0.07, 0.06, 0.12), Vector3(px, water_y + 0.5, c.z), IRON)
	box(Vector3(0.05, 0.16, 0.2), Vector3(-half - 0.0, c.y, c.z), "C2AE8A")
	# White water where the floats strike, and the wake.
	for k in 26:
		_bit(Vector3(rng.randf_range(0.06, 0.14), rng.randf_range(0.02, 0.045), rng.randf_range(0.08, 0.2)),
			Vector3(c.x + rng.randf_range(-hw, hw), water_y + 0.012, c.z + rng.randf_range(0.18, 0.62)), "F3F8F6" if k % 4 else "CFE3E2")
	for k in 8:
		_bit(Vector3(0.1, 0.04, 0.07), Vector3(c.x + rng.randf_range(-hw, hw), water_y + 0.01, c.z - rng.randf_range(0.38, 0.5)), "E6F0EE")


## The sluices: three timber gates in an iron frame across the race, the far
## water standing higher, white water pouring under; a plank walk with the
## winding gear over them.
func _sluices() -> void:
	var z := SLUICE_Z
	# The higher water behind.
	box(Vector3(2.0 * half, 0.02, z - FAR_Z + 0.2), Vector3(0, water_y + STEP, (z + FAR_Z) / 2.0), "4E807E", 0.0, false)
	for k in 5:
		var x := lerpf(-half, half, k / 4.0)
		if k == 0 or k == 4:
			x -= signf(x) * 0.06
		box(Vector3(0.13, 0.78, 0.34), Vector3(x, water_y + 0.34, z), "7E4437")
		box(Vector3(0.16, 0.04, 0.38), Vector3(x, water_y + 0.75, z), "C2AE8A")
		for y in [0.2, 0.5]:
			box(Vector3(0.14, 0.02, 0.35), Vector3(x, water_y + y, z), "4A4650", 0.0, false)
	for k in 4:
		var x := lerpf(-half, half, (k + 0.5) / 4.0)
		var up: float = [0.2, 0.13, 0.22, 0.1][k]
		var w := 2.0 * half / 4.0 - 0.13
		for p in 5:
			box(Vector3(w, 0.082, 0.035), Vector3(x, water_y + STEP * 0.4 + up * 0.5 + p * 0.088, z), ["6B4C30", "7A5A3A"][p % 2])
		for s in [-0.12, 0.12]:
			box(Vector3(0.022, 0.46, 0.045), Vector3(x + s, water_y + 0.28 + up * 0.5, z + 0.004), IRON, 0.0, false)
		# The rack and winding gear.
		box(Vector3(0.022, 0.5, 0.022), Vector3(x, water_y + 0.8 + up * 0.5, z), IRON)
		box(Vector3(0.11, 0.1, 0.07), Vector3(x, water_y + 0.98, z), IRON_GREEN)
		cyl(0.065, 0.012, Vector3(x + 0.07, water_y + 0.99, z), IRON, 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		# The water under the gate: a smooth tongue, then foam.
		var tongue := Transform3D(Basis(Vector3.RIGHT, 0.38), Vector3(x, water_y + 0.075, z + 0.2))
		m._box(Vector3(w, 0.03, 0.44), tongue, "B5D6D4", true, false)
		for s in 3:
			m._box(Vector3(0.03, 0.032, 0.42), tongue * Transform3D(Basis(), Vector3((s - 1) * w * 0.32, 0.003, 0)), "E9F3F1", true, false)
		for j in 13:
			_bit(Vector3(rng.randf_range(0.09, 0.17), rng.randf_range(0.04, 0.09), rng.randf_range(0.08, 0.14)),
				Vector3(x + rng.randf_range(-w / 2.0, w / 2.0), water_y + 0.015, z + rng.randf_range(0.34, 0.68)), "F3F8F6" if j % 3 else "DCEBE9")
	# The walk over the gates.
	box(Vector3(2.0 * half + 0.3, 0.03, 0.22), Vector3(0, water_y + 0.8, z - 0.16), "7A5A3A")
	railings(Vector3(-half, water_y + 0.81, z - 0.26), Vector3(half, water_y + 0.81, z - 0.26), 0.17, 0.09)


## Victoria Mill, across the race at the far end: the water comes through its
## arch. Five floors, a clock tower over the arch, a chimney each side.
func _far_mill() -> void:
	var z := FAR_Z
	var w := 6.0
	var d := 1.3
	var fh := 0.35
	var wh := 5.0 * fh + 0.12
	var x0 := -w / 2.0
	box(Vector3(w, wh, d), Vector3(0, TOP + wh / 2.0, z - d / 2.0), "7C4436")
	# Down to the water over the race.
	box(Vector3(2.0 * half, -water_y + 0.1, d), Vector3(0, (water_y + TOP) / 2.0, z - d / 2.0), "7C4436")
	start()
	bricks(Vector3(-half, water_y, z + 0.003), Vector3.RIGHT, Vector3.BACK, 2.0 * half, -water_y + TOP, 0.4, Vector2(0.12, 0.05), BRICK, "7E3F2E")
	var skip := []
	for k in [5, 6]:
		skip.append([k, 0])
	facade(Vector3(x0, TOP, z + 0.004), Vector3.RIGHT, Vector3.BACK, w, 18, 5, fh, Vector2(0.17, 0.21), [[8, 0], [9, 0], [8, 4], [9, 4]], 0.22)
	arch_hole(Vector3(0, water_y + STEP, z + 0.006), 1.35, 0.86, Vector3.BACK)
	for s in [-1.0, 1.0]:
		facade(Vector3(s * w / 2.0 + s * 0.004, TOP, z if s > 0.0 else z - d), Vector3(0, 0, -s), Vector3(s, 0, 0), d, 4, 5, fh, Vector2(0.17, 0.21), [], 0.2)
	done(true)
	# The parapet, pilasters, and the tower with its clock.
	box(Vector3(w + 0.08, 0.06, 0.1), Vector3(0, TOP + wh, z), "C2AE8A")
	for s in [-1.0, 1.0]:
		box(Vector3(0.1, 0.06, d + 0.08), Vector3(s * w / 2.0, TOP + wh, z - d / 2.0), "C2AE8A")
	for k in [0, 1, 2, 4, 5, 6]:
		box(Vector3(0.09, wh, 0.05), Vector3(lerpf(x0 + 0.04, -x0 - 0.04, k / 6.0) * 1.0, TOP + wh / 2.0, z + 0.015), "84483A")
	m._box(Vector3(w - 0.1, 0.04, 0.8), Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, TOP + wh + 0.1, z - 0.34)), ROOF)
	m._box(Vector3(w - 0.1, 0.04, 0.8), Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(0, TOP + wh + 0.1, z - d + 0.34)), ROOF)
	var ty := TOP + wh
	box(Vector3(0.86, 0.95, 0.5), Vector3(0, ty + 0.2, z - 0.18), "84483A")
	box(Vector3(0.94, 0.05, 0.58), Vector3(0, ty + 0.69, z - 0.18), "C2AE8A")
	cyl(0.2, 0.02, Vector3(0, ty + 0.36, z + 0.075), "C2AE8A", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.165, 0.02, Vector3(0, ty + 0.36, z + 0.083), "F2EBD6", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.014, 0.12, 0.008), Vector3(0, ty + 0.41, z + 0.097), IRON, 0.0, false)
	m._box(Vector3(0.012, 0.09, 0.008), Transform3D(Basis(Vector3.BACK, -1.9), Vector3(0.035, ty + 0.35, z + 0.097)), IRON, true, false)
	m._cyl(0.5, 0.4, Transform3D(Basis(Vector3.UP, PI / 4.0).scaled(Vector3(1.0, 1.0, 1.0)), Vector3(0, ty + 0.9, z - 0.18)), ROOF, 4, 0.06)
	cyl(0.008, 0.36, Vector3(0, ty + 1.25, z - 0.18), IRON, 5)
	box(Vector3(2.3, 0.15, 0.016), Vector3(0, TOP + 4.0 * fh + 0.14, z + 0.045), "E6DCC2", 0.0, false)
	label("VICTORIA  MILL", Vector3(0, TOP + 4.0 * fh + 0.14, z + 0.056), Vector3.BACK, 100, Color("2A2A2C"))
	stack(Vector3(-2.1, TOP, z - 1.75), 3.3, 0.17)


# ---------------------------------------------------------------- the right bank

func _yard_paving() -> void:
	start()
	# The goods yard, and aprons by the mill's doors and in front.
	paving(Rect2(half + 0.13, -3.2, 2.35, 2.72), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.04)
	paving(Rect2(-3.6, MILL_Z[1], 3.6 - half - 0.13, 0.98 + 0.09), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.04)
	paving(Rect2(half + 0.13, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.08)
	paving(Rect2(-half - 2.03, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.06)
	paving(Rect2(half + 2.48, -3.26, 2.2, 2.78), TOP + 0.001, Vector2(0.13, 0.09), SETT, "5C5750", 0.12)
	# The street in front of the houses.
	paving(Rect2(2.45, -3.72, 3.5, 0.46), TOP + 0.003, Vector2(0.17, 0.14), FLAG, "857B69")
	done(true)


func _goods_yard() -> void:
	# A hand crane on the quay: post, jib, stay, gear, a bale in its slings.
	var c := Vector3(1.72, TOP, -2.45)
	cyl(0.12, 0.05, c + Vector3(0, 0.025, 0), "9C968B", 10)
	cyl(0.05, 0.1, c + Vector3(0, 0.09, 0), IRON_GREEN, 10, 0.035)
	cyl(0.032, 0.7, c + Vector3(0, 0.4, 0), IRON_GREEN, 8, 0.024)
	var tip := c + Vector3(0.52, 0.86, 0.16)
	beam(c + Vector3(0, 0.22, 0), tip, 0.02, IRON_GREEN, 6)
	beam(c + Vector3(0, 0.74, 0), tip, 0.008, IRON, 4)
	cyl(0.032, 0.016, tip, IRON, 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.08, 0.016, c + Vector3(-0.07, 0.3, 0.05), IRON, 12, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.035, 0.07, c + Vector3(0.0, 0.3, 0.05), IRON, 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	beam(c + Vector3(-0.07, 0.3, 0.07), c + Vector3(-0.15, 0.36, 0.07), 0.007, "B08A4A", 4)
	beam(tip, tip - Vector3(0, 0.42, 0), 0.005, IRON, 4)
	var bp := tip - Vector3(0, 0.63, 0)
	bale(bp, 0.4)
	for s in [-1.0, 1.0]:
		beam(bp + Vector3(s * 0.08, 0.13, 0), tip - Vector3(0, 0.42, 0), 0.004, "8B7A5A", 4)
	# Stacks of bales, some under a sheet.
	for q in [[2.75, -2.75, 3, 3], [3.15, -1.75, 2, 2]]:
		for i in q[2]:
			for lv in q[3]:
				if lv == q[3] - 1 and i == q[2] - 1:
					continue
				bale(Vector3(q[0] + i * 0.215 + lv * 0.02, TOP + lv * 0.132, q[1] + rng.randf_range(-0.012, 0.012)), rng.randf_range(-0.05, 0.05), ["E2D6B8", "D8CAA8", "E8DDC2"][(i + lv) % 3])
				bale(Vector3(q[0] + i * 0.215, TOP + lv * 0.132, q[1] - 0.15), rng.randf_range(-0.05, 0.05), ["D8CAA8", "E2D6B8"][(i + lv) % 2])
	# A handcart, barrels of oil, crates, a trough with a pump.
	_cart(Vector3(2.35, 0, -1.95), -0.35)
	for b in [[1.62, -3.35, 1.0, false], [1.75, -3.45, 1.0, false], [1.66, -3.56, 1.05, false], [1.9, -3.36, 0.95, true]]:
		barrel(Vector3(b[0], TOP, b[1]), b[2], b[3], 0.6)
	crate(Vector3(2.28, TOP, -2.75), 0.17, 0.2)
	crate(Vector3(2.46, TOP, -2.83), 0.15, -0.3)
	crate(Vector3(2.33, TOP + 0.136, -2.78), 0.13, 0.5)
	var tr := Vector3(3.0, TOP, -0.78)
	box(Vector3(0.36, 0.09, 0.14), tr + Vector3(0, 0.045, 0), "9C968B")
	box(Vector3(0.32, 0.01, 0.1), tr + Vector3(0, 0.088, 0), "6FA0A4", 0.0, false)
	cyl(0.02, 0.26, tr + Vector3(0.22, 0.13, -0.02), IRON_GREEN, 8)
	sph(Vector3.ONE * 0.05, tr + Vector3(0.22, 0.27, -0.02), IRON_GREEN, 8)
	beam(tr + Vector3(0.22, 0.21, -0.02), tr + Vector3(0.13, 0.2, -0.02), 0.009, IRON_GREEN, 5)
	beam(tr + Vector3(0.22, 0.25, -0.02), tr + Vector3(0.3, 0.16, -0.02), 0.007, IRON, 4)


## A narrow tramway from the boiler house to the road, with coal tubs.
func _tramway() -> void:
	var x := 2.02
	var z := -5.0
	while z < -0.6:
		box(Vector3(0.24, 0.014, 0.05), Vector3(x, TOP + 0.005, z), "5A4434", 0.0, false)
		z += 0.13
	for s in [-0.07, 0.07]:
		box(Vector3(0.012, 0.022, 4.45), Vector3(x + s, TOP + 0.02, -2.8), "8A8C8C", 0.0, false)
	for t in [[-1.75, true], [-2.08, true], [-3.9, false], [-4.22, true]]:
		_tub(Vector3(x, TOP + 0.03, t[0]), t[1])


func _tub(p: Vector3, full: bool) -> void:
	box(Vector3(0.17, 0.02, 0.25), p + Vector3(0, 0.05, 0), IRON)
	box(Vector3(0.18, 0.11, 0.24), p + Vector3(0, 0.115, 0), "6E3A2C")
	for dz in [-0.08, 0.0, 0.08]:
		box(Vector3(0.188, 0.11, 0.014), p + Vector3(0, 0.115, dz), IRON, 0.0, false)
	box(Vector3(0.196, 0.014, 0.256), p + Vector3(0, 0.172, 0), IRON)
	for sx in [-0.07, 0.07]:
		for dz in [-0.07, 0.07]:
			cyl(0.034, 0.014, p + Vector3(sx, 0.03, dz), "3A3F44", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	if full:
		for k in 11:
			_bit(Vector3(0.07, 0.05, 0.06), p + Vector3(rng.randf_range(-0.06, 0.06), 0.185 + rng.randf() * 0.02, rng.randf_range(-0.09, 0.09)), COAL[k % 3])
	else:
		box(Vector3(0.15, 0.006, 0.21), p + Vector3(0, 0.178, 0), "1C1B1E", 0.0, false)


## The weighing office by the road: a brick box with a hipped slate roof, a
## bay window to the road, a clock, the iron plate of the weighbridge.
func _weigh_office() -> void:
	var c := Vector3(2.62, TOP, -1.05)
	var w := 0.5
	var d := 0.38
	var wh := 0.36
	box(Vector3(w, wh, d), c + Vector3(0, wh / 2.0, 0), BRICK_BASE)
	start()
	for f in [[Vector3(-w / 2.0, 0, d / 2.0 + 0.004), Vector3.RIGHT, Vector3.BACK, w], [Vector3(-w / 2.0 - 0.004, 0, -d / 2.0), Vector3.BACK, Vector3.LEFT, d], [Vector3(w / 2.0 + 0.004, 0, d / 2.0), Vector3.FORWARD, Vector3.RIGHT, d]]:
		bricks(c + f[0], f[1], f[2], f[3], wh, 1.0, Vector2(0.075, 0.032))
		bricks(c + f[0] + f[2] * 0.006, f[1], f[2], f[3], 0.06, 1.0, Vector2(0.075, 0.03), BLUE_BRICK, "34323A")
	_sash(c + Vector3(0.12, 0.2, d / 2.0 + 0.01), Vector3.RIGHT, Vector3.BACK, Vector2(0.17, 0.15))
	_sash(c + Vector3(-w / 2.0 - 0.01, 0.2, 0.0), Vector3.BACK, Vector3.LEFT, Vector2(0.15, 0.15))
	var dp := c + Vector3(-0.13, 0, d / 2.0 + 0.008)
	quad(dp + Vector3(-0.06, 0, 0), Vector3(0.12, 0, 0), Vector3(0, 0.27, 0), Vector3.BACK, Color("C9B996"))
	quad(dp + Vector3(-0.045, 0, 0.003), Vector3(0.09, 0, 0), Vector3(0, 0.25, 0), Vector3.BACK, Color("234638"))
	quad(dp + Vector3(-0.03, 0.14, 0.005), Vector3(0.06, 0, 0), Vector3(0, 0.08, 0), Vector3.BACK, Color(LIT))
	done()
	box(Vector3(w + 0.08, 0.025, d + 0.08), c + Vector3(0, wh + 0.01, 0), "C2AE8A")
	m._cyl(0.42, 0.2, Transform3D(Basis(Vector3.UP, PI / 4.0).scaled(Vector3(1.0, 1.0, 0.82)), c + Vector3(0, wh + 0.12, 0)), ROOF, 4, 0.05)
	box(Vector3(0.08, 0.2, 0.08), c + Vector3(0.16, wh + 0.17, -0.06), "7E4437")
	cyl(0.018, 0.06, c + Vector3(0.16, wh + 0.3, -0.06), "B5734E", 6)
	box(Vector3(0.4, 0.06, 0.01), c + Vector3(0, wh - 0.03, d / 2.0 + 0.012), "234638", 0.0, false)
	label("WEIGH OFFICE", c + Vector3(0, wh - 0.03, d / 2.0 + 0.019), Vector3.BACK, 34, Color("F2E6C4"))
	# The weighbridge's plate in the setts.
	box(Vector3(0.62, 0.008, 0.26), Vector3(2.62, TOP + 0.008, -0.63), "4A4E52", 0.0, false)
	for k in 5:
		box(Vector3(0.012, 0.01, 0.24), Vector3(2.38 + k * 0.12, TOP + 0.008, -0.63), "6A6E70", 0.0, false)


## A street of workers' houses behind the yard, washing across it.
func _street() -> void:
	terrace(Vector3(2.5, TOP, -3.75), 0.0, 8)
	terrace(Vector3(6.6, TOP, -4.6), -PI / 2.0 - 0.0, 3, false)
	var a := Vector3(3.5, TOP, -3.35)
	var b := Vector3(4.9, TOP, -3.3)
	for p in [a, b]:
		cyl(0.012, 0.42, p + Vector3(0, 0.21, 0), "6B4C30", 6)
	var t0 := a + Vector3(0, 0.41, 0)
	var t1 := b + Vector3(0, 0.41, 0)
	var sag := (t0 + t1) / 2.0 - Vector3(0, 0.05, 0)
	beam(t0, sag, 0.003, "D9CBA3", 3)
	beam(sag, t1, 0.003, "D9CBA3", 3)
	var x := 0.1
	var k := 0
	while x < 0.9:
		var p := t0.lerp(t1, x) - Vector3(0, 0.05 * (1.0 - absf(x - 0.5) * 2.0), 0)
		var w: float = [0.16, 0.08, 0.07, 0.18, 0.09][k % 5]
		var hh: float = [0.17, 0.12, 0.14, 0.18, 0.11][k % 5]
		box(Vector3(w, hh, 0.006), p - Vector3(-w / 2.0, hh / 2.0, 0), ["F2EDE0", "C9D4DC", "B86A5A", "EDE6D4", "8FA3B4"][k % 5], rng.randf_range(-0.1, 0.1))
		x += (w + 0.035) / 1.4
		k += 1


## The boiler house: arched iron windows, a coal heap, and the tall chimney.
func _boiler_house() -> void:
	var fr := gable(Vector2(2.5, -5.15), 1.3, 0.85, 0.62, 0.3, 0.0, "7E4437", ROOF, "", TOP - 0.02)
	start()
	var o := Vector3(2.5 - 0.65, TOP, -5.15 + 0.429)
	bricks(o, Vector3.RIGHT, Vector3.BACK, 1.3, 0.6, 0.35)
	bricks(Vector3(2.5 - 0.654, TOP, -5.575), Vector3.BACK, Vector3.LEFT, 0.85, 0.6, 0.35)
	for k in 4:
		mill_window(o + Vector3(0.2 + k * 0.3, 0.36, 0), Vector3.RIGHT, Vector3.BACK, Vector2(0.17, 0.3), Vector2i(3, 5))
	arch_hole(Vector3(2.5 - 0.654, TOP, -5.15), 0.36, 0.42, Vector3.LEFT)
	done()
	box(Vector3(0.6, 0.08, 0.16), fr * Vector3(0, 0.96, 0), "5A4434")
	stack(Vector3(3.5, TOP, -5.5), 3.1, 0.16)
	coal_heap(Vector3(1.75, TOP, -4.62), 0.5)


## The weaving shed: a low hall under a sawtooth roof, glass on the steep
## sides toward the light.
func _weaving_shed() -> void:
	var x0 := 4.1
	var z0 := -6.5
	var n := 6
	var tw := 0.42
	var d := 1.45
	var wh := 0.42
	box(Vector3(n * tw, wh, d), Vector3(x0 + n * tw / 2.0, TOP + wh / 2.0, z0 + d / 2.0), "7C4436")
	start()
	bricks(Vector3(x0, TOP, z0 + d + 0.004), Vector3.RIGHT, Vector3.BACK, n * tw, wh, 0.35)
	bricks(Vector3(x0 - 0.004, TOP, z0), Vector3.BACK, Vector3.LEFT, d, wh, 0.35)
	for k in n:
		mill_window(Vector3(x0 + (k + 0.5) * tw, TOP + 0.22, z0 + d + 0.006), Vector3.RIGHT, Vector3.BACK, Vector2(0.2, 0.2), Vector2i(4, 3))
		# The saw's teeth: the glazed steep side faces left.
		var ax := x0 + k * tw
		for j in 8:
			quad(Vector3(ax + 0.062, TOP + wh + 0.04, z0 + 0.03 + j * d / 8.0), Vector3(0, 0, d / 8.0 - 0.02), Vector3(0.04, 0.17, 0), Vector3(-0.97, 0.23, 0), Color(GLASS[(j + k) % 4]))
	done()
	for k in n:
		var ax := x0 + k * tw
		prism([Vector2(0.06, 0), Vector2(tw, 0), Vector2(0.11, 0.24)], d, Transform3D(Basis(), Vector3(ax, TOP + wh, z0 + d / 2.0)), ROOF)


## A gasholder: the iron bell in its ring of columns.
func _gasholder() -> void:
	var c := Vector3(6.5, TOP, -2.3)
	cyl(0.66, 0.1, c + Vector3(0, 0.05, 0), "7E4437", 10)
	cyl(0.6, 0.55, c + Vector3(0, 0.36, 0), "7C8C86", 10)
	cyl(0.6, 0.07, c + Vector3(0, 0.67, 0), "6E7E78", 10, 0.1)
	for y in [0.2, 0.42]:
		cyl(0.607, 0.018, c + Vector3(0, y, 0), "5A6A64", 10)
	var n := 10
	for k in n:
		var a := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p := c + Vector3(cos(a) * 0.74, 0, sin(a) * 0.74)
		var q := c + Vector3(cos(a1) * 0.74, 0, sin(a1) * 0.74)
		cyl(0.026, 1.0, p + Vector3(0, 0.5, 0), IRON_GREEN, 6, 0.02)
		sph(Vector3.ONE * 0.05, p + Vector3(0, 1.03, 0), IRON_GREEN, 6)
		for y in [0.55, 0.98]:
			beam(p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.012, IRON_GREEN, 4)
		beam(p + Vector3(0, 0.57, 0), q + Vector3(0, 0.96, 0), 0.005, IRON, 3)


## The Shuttle, the mill hands' pub on the road.
func _pub() -> void:
	var at := Vector2(4.7, -1.2)
	var fr := gable(at, 0.95, 0.6, 0.58, 0.26, 0.0, "B7653F", ROOF, "", TOP - 0.02)
	var o := Vector3(at.x - 0.475, TOP, at.y + 0.304)
	start()
	bricks(o, Vector3.RIGHT, Vector3.BACK, 0.95, 0.57, 0.35, Vector2(0.1, 0.042), BRICK, "A85A3C")
	bricks(Vector3(at.x - 0.479, TOP, at.y - 0.3), Vector3.BACK, Vector3.LEFT, 0.6, 0.57, 0.3, Vector2(0.1, 0.042), BRICK, "A85A3C")
	# The ground floor front: glazed green tile, etched windows, two doors.
	quad(o + Vector3(0, 0, 0.004), Vector3(0.95, 0, 0), Vector3(0, 0.29, 0), Vector3.BACK, Color("1F5A48"))
	for k in 9:
		quad(o + Vector3(k * 0.1055, 0, 0.007), Vector3(0.012, 0, 0), Vector3(0, 0.29, 0), Vector3.BACK, Color("C9A24A"))
	for wx in [0.2, 0.75]:
		quad(o + Vector3(wx - 0.09, 0.08, 0.009), Vector3(0.18, 0, 0), Vector3(0, 0.17, 0), Vector3.BACK, Color(LIT))
		for s in 3:
			quad(o + Vector3(wx - 0.092 + s * 0.087, 0.08, 0.011), Vector3(0.01, 0, 0), Vector3(0, 0.17, 0), Vector3.BACK, Color("3B2A1E"))
	quad(o + Vector3(0.425, 0, 0.009), Vector3(0.1, 0, 0), Vector3(0, 0.24, 0), Vector3.BACK, Color("5E2420"))
	quad(o + Vector3(0.44, 0.12, 0.011), Vector3(0.07, 0, 0), Vector3(0, 0.1, 0), Vector3.BACK, Color(GLASS[0]))
	for wx in [0.16, 0.475, 0.79]:
		_sash(o + Vector3(wx, 0.44, 0.004), Vector3.RIGHT, Vector3.BACK)
	done()
	box(Vector3(0.98, 0.075, 0.03), Vector3(at.x, TOP + 0.32, at.y + 0.315), "14382C")
	label("THE SHUTTLE", Vector3(at.x, TOP + 0.32, at.y + 0.332), Vector3.BACK, 46, Color("E8C860"))
	for s in [-1.0, 1.0]:
		var c := fr * Vector3(s * 0.4, 0.86, 0)
		box(Vector3(0.11, 0.2, 0.15), c, "7E4437")
		for j in 2:
			cyl(0.016, 0.06, c + Vector3(0, 0.13, (j - 0.5) * 0.06), "B5734E", 6)
	# The sign on its bracket, barrels by the cellar flap, a bench.
	beam(Vector3(at.x - 0.48, TOP + 0.47, at.y + 0.31), Vector3(at.x - 0.48, TOP + 0.47, at.y + 0.52), 0.008, IRON, 4)
	box(Vector3(0.012, 0.15, 0.13), Vector3(at.x - 0.48, TOP + 0.38, at.y + 0.45), "14382C")
	box(Vector3(0.014, 0.025, 0.09), Vector3(at.x - 0.48, TOP + 0.38, at.y + 0.45), "E8C860", 0.0, false)
	for k in 3:
		barrel(Vector3(at.x + 0.6 + k * 0.11, TOP, at.y + 0.22 - k * 0.05), 0.95)
	box(Vector3(0.28, 0.015, 0.07), Vector3(at.x + 0.23, TOP + 0.08, at.y + 0.39), "7A5A3A")
	for s in [-0.11, 0.11]:
		box(Vector3(0.02, 0.08, 0.06), Vector3(at.x + 0.23 + s, TOP + 0.04, at.y + 0.39), "5A4434")


# ---------------------------------------------------------------- the left bank

## Behind Albion Mill: its gate, the yard wall with a painted advertisement,
## the engine house and chimney, houses.
func _left_yard() -> void:
	# The gate: brick piers with lamps, iron gates standing open.
	for gx in [-3.95, -3.35]:
		brick_box(Vector3(gx, TOP, -0.72), Vector3(0.14, 0.52, 0.14))
		box(Vector3(0.18, 0.035, 0.18), Vector3(gx, TOP + 0.53, -0.72), "C2AE8A")
		sph(Vector3.ONE * 0.1, Vector3(gx, TOP + 0.6, -0.72), "C2AE8A", 8)
	railings(Vector3(-3.87, TOP, -0.76), Vector3(-3.8, TOP, -1.06), 0.36, 0.045)
	railings(Vector3(-3.43, TOP, -0.76), Vector3(-3.5, TOP, -1.06), 0.36, 0.045)
	box(Vector3(0.74, 0.1, 0.02), Vector3(-3.65, TOP + 0.75, -0.72), IRON_GREEN)
	for s in [-0.3, 0.3]:
		beam(Vector3(-3.65 + s, TOP + 0.55, -0.72), Vector3(-3.65 + s, TOP + 0.72, -0.72), 0.01, IRON, 4)
	label("ALBION MILL", Vector3(-3.65, TOP + 0.75, -0.708), Vector3.BACK, 56, Color("E8C860"))
	# The wall along the road.
	var x0 := -8.9
	var x1 := -4.03
	box(Vector3(x1 - x0, 0.34, 0.07), Vector3((x0 + x1) / 2.0, TOP + 0.17, -0.72), "7E4437")
	start()
	bricks(Vector3(x0, TOP, -0.681), Vector3.RIGHT, Vector3.BACK, x1 - x0, 0.34, 0.5)
	# The advertisement, painted on the bricks and flaking.
	quad(Vector3(-6.1, TOP + 0.05, -0.676), Vector3(1.5, 0, 0), Vector3(0, 0.25, 0), Vector3.BACK, Color("2E4A6A"))
	for k in 24:
		quad(Vector3(rng.randf_range(-6.1, -4.7), TOP + 0.05 + 0.048 * (rng.randi() % 5), -0.674), Vector3(0.09, 0, 0), Vector3(0, 0.04, 0), Vector3.BACK, Color("3A5878"))
	done(true)
	label("CARTER'S  SOAP", Vector3(-5.35, TOP + 0.175, -0.67), Vector3.BACK, 120, Color("F0E6CC"))
	var cx := x0
	while cx < x1 - 0.1:
		box(Vector3(0.23, 0.03, 0.11), Vector3(cx + 0.12, TOP + 0.355, -0.72), ["4A4650", "55505A"][rng.randi() % 2])
		cx += 0.24
	# The engine house, tall arched windows, beside its chimney.
	gable(Vector2(-4.4, -4.4), 1.1, 0.8, 0.8, 0.3, 0.0, "7F463A", ROOF, "", TOP - 0.02)
	start()
	bricks(Vector3(-4.95, TOP, -3.996), Vector3.RIGHT, Vector3.BACK, 1.1, 0.78, 0.35)
	for k in 3:
		mill_window(Vector3(-4.75 + k * 0.35, TOP + 0.42, -3.994), Vector3.RIGHT, Vector3.BACK, Vector2(0.19, 0.5), Vector2i(3, 7))
	done()
	stack(Vector3(-3.6, TOP, -5.5), 3.6, 0.18)
	coal_heap(Vector3(-3.6, TOP, -3.6), 0.75)
	terrace(Vector3(-7.6, TOP, -2.3), 0.0, 7)
	terrace(Vector3(-8.2, TOP, -4.2), 0.0, 7, false)
	# Barrels, skips and a broken wheel by the mill's doors.
	for b in [[-3.2, -1.2, false], [-3.32, -1.28, false], [-3.12, -1.34, true]]:
		barrel(Vector3(b[0], TOP, b[1]), 1.0, b[2], 1.2)
	for k in 4:
		bale(Vector3(-2.86 + (k % 2) * 0.22, TOP + (k / 2) * 0.132, -1.3), rng.randf_range(-0.06, 0.06))
	for k in 3:
		_skip(Vector3(-1.75 + k * 0.17, TOP, -1.38 + 0.02 * k), k != 1)


## A wicker skip of bobbins.
func _skip(p: Vector3, full: bool) -> void:
	cyl(0.06, 0.1, p + Vector3(0, 0.05, 0), "B08A58", 8, 0.075)
	for y in [0.03, 0.065, 0.1]:
		cyl(0.067 + y * 0.12, 0.01, p + Vector3(0, y, 0), "8B6A40", 8)
	if full:
		for k in 7:
			var a := TAU * k / 6.0
			var r := 0.0 if k == 6 else 0.04
			cyl(0.015, 0.035, p + Vector3(cos(a) * r, 0.112, sin(a) * r), ["F2EDE0", "C8584A", "E8E0CC", "5A7A9A"][k % 4], 6)


# ---------------------------------------------------------------- behind

## Rows of houses up the hill in the smoke, a chapel, more chimneys.
func _hill_town() -> void:
	for t in [[-7.4, -9.2, 0.08, 8], [-3.6, -10.4, -0.06, 9], [3.4, -9.0, 0.05, 10], [1.0, -11.6, 0.0, 9], [-6.2, -12.6, 0.1, 9], [5.6, -11.4, -0.08, 8],
			[-1.6, -13.6, 0.0, 9], [3.8, -13.9, 0.05, 8]]:
		var p := g(t[0], t[1])
		var e := g(t[0] + t[3] * 0.46, t[1])
		p.y = minf(p.y, e.y) - 0.02
		terrace(p, t[2], t[3], false, 0.46, ["8C4D3E", "7F463A", "93574A"][absi(int(t[0] * 7.0)) % 3], true)
	for c in [[-5.4, -8.6, 2.5, 0.13], [6.4, -9.6, 2.9, 0.15], [2.2, -12.6, 2.4, 0.14], [-8.2, -10.8, 2.6, 0.15]]:
		stack(g(c[0], c[1]) - Vector3(0, 0.1, 0), c[2], c[3], true, 7)


func _trees() -> void:
	# A few sooty planes and thorns; nothing grows well here.
	for t in [[-4.9, -1.35, 0.9], [-6.6, -1.4, 1.0], [5.9, -1.0, 0.95], [7.6, -1.2, 1.1], [4.2, 1.5, 0.95], [5.6, 2.2, 1.05], [-4.4, 1.6, 0.95], [-5.8, 2.4, 1.1], [7.2, 3.0, 1.0], [-7.6, 1.5, 1.05]]:
		_plane(g(t[0], t[1]), t[2])
	var placed := 0
	var tries := 0
	while placed < 60 and tries < 1500:
		tries += 1
		var xs := rng.randf_range(-9.0, 9.0)
		var z := rng.randf_range(-16.0, -8.4) if rng.randf() < 0.6 else rng.randf_range(0.9, 5.4)
		if z > 0.0 and absf(xs) < 3.5 or z < -8.0 and absf(noise.get_noise_2d(xs * 2.0, z * 2.0)) < 0.06:
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var k := rng.randf()
		if k < 0.3:
			_plane(p, rng.randf_range(0.6, 0.9))
		elif k < 0.75:
			bush(p, rng.randf_range(0.7, 1.1))
		else:
			boulder(p, rng.randf_range(0.12, 0.25), "8F8A80")
		placed += 1


func _plane(p: Vector3, s: float) -> void:
	cyl(0.04 * s, 0.42 * s, p + Vector3(0, 0.21 * s, 0), "5E5248", 8, 0.026 * s)
	var n := 6 if p.z < -8.0 else 8    # far off, fewer sides
	var a: String = ["6C8446", "77904C", "5F7740"][rng.randi() % 3]
	sph(Vector3(0.44, 0.4, 0.44) * s, p + Vector3(0, 0.56 * s, 0), a, n)
	sph(Vector3(0.32, 0.28, 0.32) * s, p + Vector3(0.15 * s, 0.46 * s, 0.07 * s), "7F9650", n)
	sph(Vector3(0.3, 0.28, 0.3) * s, p + Vector3(-0.14 * s, 0.5 * s, -0.06 * s), "66803F", n)
	sph(Vector3(0.26, 0.22, 0.26) * s, p + Vector3(0.02 * s, 0.75 * s, 0.02 * s), "869C56", n)


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	# Timber seasoning in stacks, spacers between the boards.
	for q in [[-2.75, 1.05, 0.06], [-2.8, 1.7, -0.04]]:
		for lv in 5:
			for b in 4:
				var r := Basis(Vector3.UP, q[2])
				box(Vector3(0.95 + rng.randf_range(-0.05, 0.05), 0.025, 0.075), Vector3(q[0], TOP + 0.03 + lv * 0.042, q[1]) + r * Vector3(rng.randf_range(-0.02, 0.02), 0, (b - 1.5) * 0.085),
					["B48A58", "A57C4C", "C09A68"][rng.randi() % 3], q[2])
			for s in [-0.36, 0.36]:
				box(Vector3(0.03, 0.017, 0.34), Vector3(q[0] + s, TOP + 0.009 + lv * 0.042, q[1]), "7A5A3A", q[2], false)
	# Iron pipes in a heap, a millstone, a coil of rope, crates.
	for k in 6:
		var row := 0 if k < 3 else (1 if k < 5 else 2)
		var i: int = [0, 1, 2, 0, 1, 0][k]
		var pc := Vector3(-1.95, TOP + 0.045 + row * 0.075, 1.85 + (i + row * 0.5) * 0.088)
		cyl(0.043, 0.62, pc, "5A4640", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
		cyl(0.028, 0.625, pc, "1C1B1E", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	cyl(0.17, 0.06, Vector3(-2.5, TOP + 0.12, 2.35), "B4AB98", 10, -1.0, Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2.0 - 0.5))
	cyl(0.04, 0.065, Vector3(-2.5, TOP + 0.12, 2.35), "3A3430", 8, -1.0, Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2.0 - 0.5))
	for y in 3:
		cyl(0.085 - 0.006 * y, 0.022, Vector3(-1.62, TOP + 0.012 + y * 0.022, 2.35), ["C9B27E", "B89F6A", "C9B27E"][y], 10)
	cyl(0.035, 0.012, Vector3(-1.62, TOP + 0.074, 2.35), "5C5750", 8)
	crate(Vector3(-2.15, TOP, 0.72), 0.16, 0.15)
	crate(Vector3(-2.33, TOP, 0.74), 0.14, -0.1)
	gas_lamp(Vector3(-3.35, TOP, 0.68))


func _front_right() -> void:
	coal_heap(Vector3(2.75, TOP, 1.55), 0.8)
	# A shovel in it, sacks beside, a barrow.
	beam(Vector3(2.5, TOP + 0.12, 1.72), Vector3(2.4, TOP + 0.42, 1.86), 0.009, "A37C4E", 5)
	for s in [[2.18, 1.3, 0.2], [2.08, 1.42, 0.8], [2.2, 1.45, 1.6]]:
		sph(Vector3(0.1, 0.15, 0.085), Vector3(s[0], TOP + 0.065, s[1]), "4A4238", 8, Basis(Vector3.UP, s[2]))
		cyl(0.016, 0.03, Vector3(s[0], TOP + 0.148, s[1]), "4A4238", 6, 0.026)
	var b := Vector3(1.88, TOP, 2.1)
	var r := Basis(Vector3.UP, 0.7)
	m._box(Vector3(0.2, 0.07, 0.15), Transform3D(r * Basis(Vector3.BACK, 0.12), b + Vector3(0, 0.11, 0)), "6E3A2C")
	cyl(0.045, 0.02, b + r * Vector3(0.16, 0.045, 0), IRON, 10, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
	for s in [-0.06, 0.06]:
		beam(b + r * Vector3(0.16, 0.045, s * 0.4), b + r * Vector3(-0.28, 0.13, s), 0.009, "A37C4E", 4)
		beam(b + r * Vector3(-0.08, 0.1, s), b + r * Vector3(-0.1, 0.0, s), 0.008, IRON, 4)
	for k in 6:
		_bit(Vector3(0.07, 0.05, 0.06), b + r * Vector3(rng.randf_range(-0.06, 0.06), 0.155, rng.randf_range(-0.04, 0.04)), COAL[k % 3])
	for k in 3:
		barrel(Vector3(1.72 + k * 0.125, TOP, 0.75 + 0.02 * k), 1.0)
	barrel(Vector3(1.79, TOP + 0.14, 0.76), 0.95)
	gas_lamp(Vector3(2.35, TOP, 0.68))
	crate(Vector3(2.85, TOP, 0.72), 0.17, 0.2)
	crate(Vector3(3.05, TOP, 0.76), 0.15, -0.2)


## Mill hands about the yards, a dog, and pigeons.
func _hands() -> void:
	for w in [[1.98, -2.62, -1.2, "4A4038", false, false], [2.2, -1.45, 2.4, "5C4A3A", false, true], [-2.55, -1.2, 0.6, "6E3B36", true, false],
			[-2.42, -1.14, -2.2, "3F4A5C", true, false], [3.75, -0.62, 0.3, "3C4238", false, false], [4.32, -0.72, 1.4, "5C4A3A", false, false],
			[3.2, -3.45, 0.0, "7A4A52", true, false], [1.55, -5.0, 1.5, "4A4038", false, false], [-3.65, -0.95, 0.2, "4A4038", false, false],
			[2.55, 1.05, 2.6, "3C4238", false, false], [-2.0, 1.35, 0.5, "5C4A3A", false, true]]:
		worker(Vector3(w[0], TOP, w[1]), w[2], w[3], w[4], w[5])
	for p in [[2.05, -0.72], [2.16, -0.68], [2.1, -0.8], [-1.9, -0.72], [-2.0, -0.78], [-1.6, 1.6], [1.6, 1.4], [1.68, 1.48]]:
		var q := Vector3(p[0], TOP + 0.012, p[1])
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		_bit(Vector3(0.05, 0.026, 0.028), q + Vector3(0, 0.012, 0), "7E8894", yaw)
		_bit(Vector3.ONE * 0.018, q + yaw * Vector3(0.024, 0.03, 0), "4E6A64")
	var d := Vector3(4.05, TOP, -0.66)
	sph(Vector3(0.1, 0.045, 0.04), d + Vector3(0, 0.06, 0), "8A5E3A", 8)
	sph(Vector3(0.045, 0.035, 0.032), d + Vector3(0.06, 0.085, 0), "8A5E3A", 8)
	for lx in [-0.035, 0.035]:
		for lz in [-0.012, 0.012]:
			cyl(0.006, 0.05, d + Vector3(lx, 0.025, lz), "6E4A2E", 5)


## Weeds where the paving ends, ferns and buddleia in the quay walls.
func _weeds() -> void:
	for k in 46:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var front := rng.randf() < 0.6
		var p := Vector3(side * rng.randf_range(half + 0.16, 4.2), TOP, rng.randf_range(0.5, 4.5) if front else rng.randf_range(-3.3, -0.5))
		if not front and side < 0.0 and p.z < -1.4:
			continue
		weeds(p, rng.randf_range(0.7, 1.2))
	for k in 22:
		var side := -1.0 if k % 2 == 0 else 1.0
		var z := rng.randf_range(0.7, 4.8) if k % 3 else rng.randf_range(-5.0, -0.8)
		if side < 0.0 and z < -1.4 and z > -4.0:
			continue
		# A tuft of fern: fronds fanned out of a crack, drooping.
		var p := Vector3(side * (half - 0.005), rng.randf_range(-0.4, -0.1), z)
		for j in 6:
			var a := lerpf(-1.25, 1.25, j / 5.0)
			var mid := p + Vector3(-side * 0.035, 0.035 * cos(a) + 0.012, sin(a) * 0.05)
			var col: String = ["6E8C46", "5E7A3C", "7C9A50"][j % 3]
			beam(p, mid, 0.007, col, 3)
			beam(mid, mid + Vector3(-side * 0.02, -0.05, sin(a) * 0.035), 0.006, col, 3)
