## Railway cutting, Industrial's ninth place: a main line dug through a town's
## edge, about 1880, seen on a fresh morning. No water: four tracks on ballast
## between two banks of earth that slope down to them (the simulation's earth
## banks). Behind, a station: an island platform under a canopy, a lattice
## footbridge from bank to bank, the town's two tunnels beyond; a signal box and
## allotments on the right, the railway hotel and cabs on the left.
## While a card runs a test a train comes out from the platform and passes under
## the span (LevelView "glide").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -9.4
const TRACKS := [-0.92, -0.46, 0.46, 0.92]    # inside the scenario's keep-clear
const BALLAST := ["8E877C", "7E776D", "9A9388", "746D64"]
const CREAM := "E9DDBB"
const GREEN := "2E5E50"


func build() -> void:
	m.flat_shapes = true
	rng.seed = 503
	noise.seed = 57
	noise.frequency = 0.25
	near_z = 6.4
	yard_back = -9.0
	_banks()
	_floor()
	_road()
	_bridge_ends()
	_roadside()
	_fences()
	_tunnels()
	_station()
	_foot_bridge(-6.6)
	_signals()
	_signal_box(Vector3(half + 0.75, TOP, -2.0))
	_hotel()
	_allotments()
	_trains()
	_telegraph()
	_front_left()
	_front_right()
	terrace(Vector3(-9.4, TOP, -4.4), 0.0, 7)
	terrace(Vector3(4.4, TOP, -5.4), 0.0, 8)
	hill_town([[-7.4, -11.4, 0.08, 9], [-2.8, -11.2, -0.04, 9], [1.8, -11.6, 0.05, 9], [6.0, -12.2, -0.05, 9], [-5.0, -14.0, 0.1, 9], [0.6, -14.4, 0.0, 10]],
		[[-5.6, -12.6, 2.6, 0.15], [4.4, -13.4, 2.7, 0.16], [7.8, -11.6, 2.4, 0.14]])
	_people()
	_growth()
	trees([[-6.6, 1.9, 1.1], [6.6, 1.8, 1.0], [-5.2, 3.0, 1.0], [5.4, -3.4, 1.0], [-4.8, -6.2, 1.1], [7.2, -2.6, 1.2], [3.2, -7.2, 1.1], [-3.2, -7.8, 1.2]], 60, 3.8)
	_clouds()
	_terrain()


## No water here (LevelView then only notes where the floor is).
func water_args() -> Array:
	return []


func _colour(xs: float, z: float) -> Color:
	var c := super(xs, z)
	# Grass to the fences along both tops, and over most of the ground.
	var n := noise.get_noise_2d(xs * 1.5 + 9.0, z * 1.5)
	var grass := Color("8FA25E").lerp(Color("7A9052"), clampf(0.5 + n * 1.6, 0.0, 1.0))
	return c.lerp(grass, maxf(smoothstep(half + 0.9, half + 0.5, absf(xs)), 0.85 * smoothstep(-0.1, 0.2, n)))


# ---------------------------------------------------------------- the cutting

func _banks() -> void:
	var col := func(t: float, z: float) -> Color:
		var n := noise.get_noise_2d(z * 1.4, t * 3.0)
		var n2 := noise.get_noise_2d(z * 3.2 + 50.0, t * 6.0)
		var grass := Color("8CA25A").lerp(Color("6F8A48"), clampf(0.5 + n * 1.7, 0.0, 1.0)).lerp(Color("A8AC68"), smoothstep(0.18, 0.4, n2))
		var earth := Color("A0714C").lerp(Color("86603F"), clampf(0.5 + n2 * 1.6, 0.0, 1.0))
		# Slips of bare earth, a worn patch under the bridge, cinders at the foot.
		var bare := maxf(smoothstep(0.1, 0.24, n), smoothstep(0.75, 0.45, absf(z) + n2 * 0.3))
		return grass.lerp(earth, bare).lerp(Color("6E665C"), smoothstep(0.82, 0.96, t) * 0.8)
	for side in [-1.0, 1.0]:
		slope(side, FAR_Z, near_z, col, 0.06, 0.2, 8)
		# Stones worked loose, rolled to the foot.
		for k in 46:
			var z := rng.randf_range(FAR_Z + 0.3, near_z - 0.3)
			var t := rng.randf_range(0.12, 0.97) if k % 2 else rng.randf_range(0.86, 0.99)
			if absf(z) < 0.45 and t < 0.8:
				continue
			var s := rng.randf_range(0.03, 0.09)
			_bit(Vector3(s, s * 0.7, s * 0.9), Vector3(side * (half - 0.48 * t + 0.01), lerpf(TOP, bed_y, t), z), ["9A7C5E", "8A6E54", "A89070"][k % 3], Basis(Vector3.UP, rng.randf() * TAU))
		# A dry-stone toe wall keeps the foot of the bank off the rails.
		start()
		var toe := half - 0.48 - 0.02
		for part in [[FAR_Z, -0.6], [0.6, near_z]]:
			bricks(Vector3(side * (toe - 0.02), bed_y, part[0]), Vector3.BACK, Vector3(-side, 0, 0), part[1] - part[0], 0.11, 1.0, Vector2(0.12, 0.05), ["9C907A", "8E8270", "A89C86", "7E7362"], "6E6454")
			quad(Vector3(side * (toe - 0.02), bed_y + 0.11, part[0]), Vector3(side * 0.09, 0, 0), Vector3(0, 0, part[1] - part[0]), Vector3.UP, Color("A89C86"))
		done()


## Ballast from bank to bank, the four tracks, drains and cinder paths.
func _floor() -> void:
	start()
	var nx := 14
	var z := FAR_Z
	var w := 2.0 * (half - 0.44)
	while z < near_z:
		for i in nx:
			var x := -w / 2.0 + i * w / nx
			var mid := x + w / nx / 2.0
			var c := Color(BALLAST[rng.randi() % 4])
			var on := false
			for t in TRACKS:
				on = on or absf(mid - t) < 0.2
			if not on:
				c = c.lerp(Color("6A645A"), 0.55)
			c = c.lerp(Color("55504A"), smoothstep(0.1, 0.4, noise.get_noise_2d(x * 2.0, z * 1.2)) * 0.5)
			quad(Vector3(x, bed_y + 0.004, z), Vector3(w / nx, 0, 0), Vector3(0, 0, 0.16), Vector3.UP, c)
		z += 0.16
	done(true)
	for t in TRACKS:
		box(Vector3(0.42, 0.016, near_z - FAR_Z), Vector3(t, bed_y + 0.012, (near_z + FAR_Z) / 2.0), "8A8378", 0.0, false)
		track(Vector3(t, bed_y + 0.02, FAR_Z), Vector3(t, bed_y + 0.02, near_z))
	for k in 260:
		var p := Vector3(rng.randf_range(-1.2, 1.2), bed_y + 0.02, rng.randf_range(-4.0, near_z - 0.2))
		_bit(Vector3(0.035, 0.022, 0.03) * rng.randf_range(0.7, 1.5), p, BALLAST[k % 4], Basis(Vector3.UP, rng.randf() * TAU))
	# A covered drain down the middle, its grids.
	for k in 14:
		box(Vector3(0.14, 0.02, 0.2), Vector3(0, bed_y + 0.014, -2.4 + k * 0.62), "5C5750", 0.0, false)
		for j in 3:
			box(Vector3(0.1, 0.004, 0.02), Vector3(0, bed_y + 0.026, -2.45 + k * 0.62 + j * 0.05), "26221F", 0.0, false)


## Post-and-rail fences along the tops.
func _fences() -> void:
	for side in [-1.0, 1.0]:
		for part in [[-8.6, -0.5], [0.5, 5.6]]:
			var x: float = side * (half + 0.16)
			var z: float = part[0]
			while z < part[1]:
				var z2 := minf(z + 0.5, part[1])
				box(Vector3(0.026, 0.2, 0.026), Vector3(x, TOP + 0.1, z), "E4DCC8")
				for y in [0.08, 0.16]:
					box(Vector3(0.012, 0.022, z2 - z), Vector3(x, TOP + y, (z + z2) / 2.0), "EDE6D4")
				z = z2


## Two tunnel mouths under the town, in a wall of dressed stone.
func _tunnels() -> void:
	water_end([[-0.69, 1.06], [0.69, 1.06]], bed_y)
	var z := yard_back - 0.24
	for side in [-1.0, 1.0]:
		box(Vector3(0.22, 1.28, 0.16), Vector3(side * (half - 0.14), bed_y + 0.64, z), "A8997E")
		box(Vector3(0.28, 0.06, 0.2), Vector3(side * (half - 0.14), bed_y + 1.3, z), "C9B996")
	box(Vector3(0.2, 1.2, 0.12), Vector3(0, bed_y + 0.6, z), "A8997E")
	box(Vector3(0.5, 0.18, 0.04), Vector3(0, TOP - 0.06, z + 0.07), "E6DCC2", 0.0, false)
	label("1846", Vector3(0, TOP - 0.06, z + 0.095), Vector3.BACK, 60)
	# (Steam drifted out of the right tunnel here: from the card, white balls over
	# the footbridge with nothing under them. Taken out 2026-12-16; the random
	# numbers it drew stay, so the rest of the place does not move.)
	for k in 5:
		rng.randf()


# ---------------------------------------------------------------- the station

## An island platform with a glazed canopy on iron columns, lamps, seats,
## enamel signs; the booking hall on the left bank.
func _station() -> void:
	var z0 := -8.2
	var z1 := -2.9
	var y := bed_y + 0.13
	var w := 0.5
	box(Vector3(w, 0.13, z1 - z0), Vector3(0, bed_y + 0.065, (z0 + z1) / 2.0), "8A5446")
	box(Vector3(w + 0.04, 0.022, z1 - z0), Vector3(0, y, (z0 + z1) / 2.0), "B8AC94")
	for s in [-1.0, 1.0]:
		box(Vector3(0.035, 0.004, z1 - z0), Vector3(s * (w / 2.0 - 0.01), y + 0.013, (z0 + z1) / 2.0), "F2EEDF", 0.0, false)
	# The ramp down at the near end.
	prism([Vector2(0, 0), Vector2(0.55, 0), Vector2(0, 0.135)], w, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0, bed_y, z1)), "A89C86")
	# Canopy: columns in pairs, ridge roof of glass and zinc, a saw-tooth valance.
	for k in 7:
		var z := -3.5 - k * 0.68
		cyl(0.018, 0.5, Vector3(0, y + 0.25, z), GREEN, 8)
		cyl(0.032, 0.05, Vector3(0, y + 0.03, z), GREEN, 8)
		for s in [-1.0, 1.0]:
			beam(Vector3(0, y + 0.38, z), Vector3(s * 0.25, y + 0.52, z), 0.01, GREEN, 5)
	start()
	var n := 18
	for k in n:
		var za := -7.75 + k * 4.4 / n
		for s in [-1.0, 1.0]:
			var a := Vector3(0, y + 0.64, za)
			var e := Vector3(s * 0.36, y + 0.53, za)
			var nn := Vector3(s * 0.11, 0.36, 0).normalized()
			quad(a, e - a, Vector3(0, 0, 4.4 / n - 0.015), nn, Color("9FB4B8") if k % 3 else Color("8E9496"))
			for j in 3:
				var zz := za + j * 4.4 / n / 3.0
				var ww := 4.4 / n / 3.0
				quad(Vector3(s * 0.362, y + 0.49, zz), Vector3(0, 0, ww), Vector3(0, 0.045, 0), Vector3(s, 0, 0), Color(CREAM if (k * 3 + j) % 2 else GREEN))
				tri3(Vector3(s * 0.362, y + 0.49, zz), Vector3(s * 0.362, y + 0.49, zz + ww), Vector3(s * 0.362, y + 0.46, zz + ww / 2.0), Vector3(s, 0, 0), Color(CREAM if (k * 3 + j) % 2 else GREEN))
	done()
	# The canopy's end toward the bridge: a half-sun in painted boards.
	start()
	for k in 9:
		var a0 := PI * k / 9.0
		var a1 := PI * (k + 1) / 9.0
		var o := Vector3(0, y + 0.5, -3.34)
		tri3(o, o + Vector3(cos(a0) * 0.34, sin(a0) * 0.14, 0), o + Vector3(cos(a1) * 0.34, sin(a1) * 0.14, 0), Vector3.BACK, Color(CREAM if k % 2 else GREEN))
	done()
	box(Vector3(0.72, 0.02, 0.03), Vector3(0, y + 0.5, -3.34), GREEN)
	# The name, seats, trunks, a trolley, two lamps.
	for x in [-0.16, 0.16]:
		box(Vector3(0.016, 0.3, 0.016), Vector3(x, y + 0.15, -3.06), "E4DCC8")
	box(Vector3(0.46, 0.1, 0.016), Vector3(0, y + 0.28, -3.05), "27507E")
	label("HIGHGATE ROAD", Vector3(0, y + 0.28, -3.038), Vector3.BACK, 28, Color("F2EEDF"))
	for z in [-3.9, -5.2]:
		box(Vector3(0.08, 0.014, 0.4), Vector3(0.0, y + 0.1, z), "8A6238")
		box(Vector3(0.012, 0.12, 0.4), Vector3(0.0, y + 0.16, z), "8A6238")
	for q in [[-0.12, -3.5, 0.1, "6E4A30"], [-0.1, -3.48, 0.07, "8A3A30"], [0.14, -4.5, 0.11, "4A5A6A"]]:
		box(Vector3(0.13, q[2], 0.09), Vector3(q[0], y + 0.01 + q[2] / 2.0 + (0.1 if q[2] < 0.08 else 0.0), q[1]), q[3], 0.2)
	gas_lamp(Vector3(0.0, y + 0.01, -2.97), 0.42)
	# The booking hall on the left bank, its back to the line.
	var b := Vector3(-half - 1.25, TOP, -6.5)
	block(b, 1.9, 1.5, 2, 0.46, 0.0, 5, 3, "fr", 0.45, [2])
	name_band("STATION", b + Vector3(0, 0.49, 0.78), Vector3.BACK, 0.9, 60, 0.12)
	box(Vector3(2.1, 0.03, 0.4), b + Vector3(0, 0.4, 0.95), "8E9496")
	for x in [-0.95, -0.32, 0.32, 0.95]:
		cyl(0.016, 0.39, b + Vector3(x, 0.2, 1.12), GREEN, 7)


## A lattice footbridge high over the tracks, stairs down to the platform.
func _foot_bridge(z: float) -> void:
	var y := TOP + 0.02
	var x := half + 0.2
	box(Vector3(2.0 * x, 0.03, 0.34), Vector3(0, y, z), "8A6A48")
	for s in [-1.0, 1.0]:
		lattice(Vector3(-x, y + 0.02, z + s * 0.17), Vector3(x, y + 0.02, z + s * 0.17), 0.18, GREEN, 18, 0.008)
		for q in [-0.72, 0.72]:
			cyl(0.026, TOP - bed_y, Vector3(q, (bed_y + TOP) / 2.0, z + s * 0.13), GREEN, 8)
	var n := 12
	for k in n:
		box(Vector3(0.3, 0.016, 0.1), Vector3(0, lerpf(bed_y + 0.15, y, (k + 1.0) / n), z + 0.2 + (n - k) * 0.085), "8A6A48")
	for s in [-1.0, 1.0]:
		beam(Vector3(s * 0.16, y + 0.12, z + 0.2), Vector3(s * 0.16, bed_y + 0.3, z + 0.2 + n * 0.085), 0.009, GREEN, 5)
		beam(Vector3(s * 0.16, y - 0.01, z + 0.2), Vector3(s * 0.16, bed_y + 0.16, z + 0.2 + n * 0.085), 0.016, GREEN, 5)


# ---------------------------------------------------------------- signals

func _signals() -> void:
	# Between the tracks this side of the platform, low enough to see over.
	_signal(Vector3(-0.69, bed_y, -2.1), 0.86, [[0.0, "B5302A"], [-0.17, "D9A23A"]])
	_signal(Vector3(0.69, bed_y, -2.3), 0.94, [[0.5, "B5302A"]])
	_signal(Vector3(-0.69, bed_y, 3.4), 0.7, [[0.5, "B5302A"]])
	# Ground signals and a point lever by the near tracks.
	for q in [[0.22, 1.7], [-0.22, 2.4]]:
		box(Vector3(0.05, 0.07, 0.05), Vector3(q[0], bed_y + 0.04, q[1]), "E4DCC8")
		cyl(0.035, 0.012, Vector3(q[0], bed_y + 0.1, q[1] + 0.03), "B5302A", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))


## A semaphore: a lattice post with a ball and spike, its arms red or yellow
## with a white band. arms: [drop in radians, or a height below the top; colour].
func _signal(p: Vector3, hh: float, arms: Array) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			beam(p + Vector3(sx * 0.026, 0, sz * 0.026), p + Vector3(sx * 0.014, hh, sz * 0.014), 0.006, "E9E4D6", 4)
	for k in 8:
		var y0 := hh * k / 8.0
		var y1 := hh * (k + 1) / 8.0
		var w := lerpf(0.026, 0.014, k / 8.0)
		beam(p + Vector3(-w, y0, w), p + Vector3(w, y1, w), 0.004, "E9E4D6", 4)
		beam(p + Vector3(w, y0, -w), p + Vector3(w, y1, w), 0.004, "E9E4D6", 4)
	box(Vector3(0.05, 0.012, 0.05), p + Vector3(0, hh, 0), "E9E4D6")
	sph(Vector3.ONE * 0.034, p + Vector3(0, hh + 0.025, 0), "B5302A", 7)
	m._cyl(0.01, 0.06, Transform3D(Basis(), p + Vector3(0, hh + 0.065, 0)), "B5302A", 5, 0.001)
	for a in arms:
		var drop: float = maxf(a[0], 0.0)
		var at := p + Vector3(0, hh - 0.06 + minf(a[0], 0.0), 0.03)
		var r := Basis(Vector3.BACK, -drop)
		m._box(Vector3(0.22, 0.045, 0.01), Transform3D(r, at + r * Vector3(-0.12, 0, 0)), a[1])
		m._box(Vector3(0.028, 0.046, 0.012), Transform3D(r, at + r * Vector3(-0.185, 0, 0)), "F4F1E8", true, false)
		sph(Vector3.ONE * 0.026, at + r * Vector3(0.03, 0, 0), "3E8A6A" if drop > 0.0 else "D8503A", 6)
		box(Vector3(0.03, 0.04, 0.03), at + Vector3(0.03, 0.0, -0.03), "26282C")


## A signal box on the right bank: brick below, all windows above, steps,
## levers behind the glass, its name board.
func _signal_box(p: Vector3) -> void:
	var w := 0.62
	var d := 1.1
	box(Vector3(w, 0.34, d), p + Vector3(0, 0.17, 0), "8A5446")
	start()
	bricks(p + Vector3(-w / 2.0 - 0.003, 0, -d / 2.0), Vector3.BACK, Vector3.LEFT, d, 0.34, 0.6, Vector2(0.1, 0.04))
	bricks(p + Vector3(-w / 2.0, 0, d / 2.0 + 0.003), Vector3.RIGHT, Vector3.BACK, w, 0.34, 0.6, Vector2(0.1, 0.04))
	done()
	box(Vector3(w + 0.06, 0.03, d + 0.06), p + Vector3(0, 0.35, 0), GREEN)
	box(Vector3(w - 0.02, 0.3, d - 0.02), p + Vector3(0, 0.51, 0), CREAM)
	start()
	for k in 7:
		var z := -d / 2.0 + 0.04 + k * (d - 0.06) / 7.0
		quad(p + Vector3(-w / 2.0 + 0.004, 0.42, z), Vector3(0, 0, (d - 0.06) / 7.0 - 0.02), Vector3(0, 0.2, 0), Vector3.LEFT, Color(GLASS[k % 4]))
	for k in 4:
		var x := -w / 2.0 + 0.04 + k * (w - 0.06) / 4.0
		quad(p + Vector3(x, 0.42, d / 2.0 - 0.004), Vector3((w - 0.06) / 4.0 - 0.02, 0, 0), Vector3(0, 0.2, 0), Vector3.BACK, Color(GLASS[(k + 1) % 4]))
	done()
	prism([Vector2(-w / 2.0 - 0.08, 0), Vector2(w / 2.0 + 0.08, 0), Vector2(0, 0.22)], d + 0.16, Transform3D(Basis(), p + Vector3(0, 0.66, 0)), ROOF)
	for s in [-1.0, 1.0]:
		beam(p + Vector3(s * (w / 2.0 + 0.08), 0.66, d / 2.0 + 0.085), p + Vector3(0, 0.89, d / 2.0 + 0.085), 0.013, CREAM, 4)
	cyl(0.03, 0.2, p + Vector3(0.1, 0.9, -0.3), "8A5446", 6)
	name_band("HIGHGATE ROAD BOX", p + Vector3(0, 0.3, d / 2.0 + 0.012), Vector3.BACK, 0.56, 28, 0.07, "27507E", "F2EEDF")
	for k in 6:
		box(Vector3(0.1, 0.014, 0.2), p + Vector3(w / 2.0 + 0.06 + 0.075 * k, 0.34 - 0.055 * k, d / 2.0 - 0.12), "8A6A48")
	worker(p + Vector3(w / 2.0 + 0.12, 0.31, d / 2.0 - 0.12), 1.2, "27405E")


func _telegraph() -> void:
	var wires := []
	for k in 6:
		var p := Vector3(-half - 0.42, TOP, 4.4 - k * 2.3)
		if absf(p.z) < 0.5:
			p.z -= 0.3
		cyl(0.02, 1.35, p + Vector3(0, 0.675, 0), "6E5A44", 6, 0.014)
		for j in 3:
			box(Vector3(0.36, 0.02, 0.02), p + Vector3(0, 1.28 - j * 0.1, 0.02), "7A664E")
			for x in [-0.15, -0.07, 0.07, 0.15]:
				_bit(Vector3(0.016, 0.03, 0.016), p + Vector3(x, 1.305 - j * 0.1, 0.02), "EDEDE6")
		wires.append(p)
	for k in wires.size() - 1:
		for j in 2:
			for x in [-0.15, 0.15]:
				var a: Vector3 = wires[k] + Vector3(x, 1.32 - j * 0.1, 0.02)
				var b: Vector3 = wires[k + 1] + Vector3(x, 1.32 - j * 0.1, 0.02)
				var mid := (a + b) / 2.0 - Vector3(0, 0.06, 0)
				beam(a, mid, 0.0025, "3A3F44", 3)
				beam(mid, b, 0.0025, "3A3F44", 3)


# ---------------------------------------------------------------- trains

func _trains() -> void:
	var y := bed_y + 0.032
	# Waiting at the platform: a stopping train with its engine at the far end.
	for k in 3:
		carriage(Vector3(0.46, y, -3.9 - k * 1.22), PI / 2.0, "3E5E46")
	# Coal wagons on the far right track, coming toward us.
	for k in 5:
		wagon(Vector3(0.92, y, 1.5 + k * 0.58), PI / 2.0, "coal" if k % 4 < 3 else "empty", ["8A4A38", "4A5A6A", "7A7266"][k % 3])
	# The train that comes through: long, its last carriage still in the tunnel
	# at the start, and gone by under the bridge before it slows.
	var before: int = m.get_child_count()
	var at := Vector3(-0.46, 0, -1.5)
	tank_engine(Vector3(at.x, y, at.z), -PI / 2.0, "7A2E30")
	for k in 6:
		carriage(Vector3(at.x, y, at.z - 1.08 - k * 1.22), -PI / 2.0, "7A2E30")
	group(before, at, "glide", Vector4(0, 0, 0.34, 44.0))
	# And the near end of a goods train on the other track behind.
	for k in 4:
		wagon(Vector3(-0.92, y, -3.2 - k * 0.58), PI / 2.0, "coal", ["7A7266", "8A4A38"][k % 2])


# ---------------------------------------------------------------- on the banks

func _hotel() -> void:
	var c := Vector3(-half - 2.35, TOP, -2.25)
	block(c, 2.3, 1.5, 3, 0.44, 0.0, 6, 4, "fr", 0.45, [2], 0.4, Vector2(0.17, 0.24), "8A5446")
	name_band("RAILWAY HOTEL", c + Vector3(0, 0.46, 0.78), Vector3.BACK, 1.5, 70, 0.14, "2E4668", "F2EAD2")
	# A bay of striped blinds over the ground floor.
	start()
	for k in 24:
		var x := -1.1 + k * 2.2 / 24.0
		if k / 4 == 2:
			continue
		quad(c + Vector3(x, 0.37, 0.765), Vector3(2.2 / 24.0, 0, 0), Vector3(0, -0.09, 0.2), Vector3(0, 0.9, 0.4).normalized(), Color("C8503A") if k % 2 else Color("F2EAD2"))
	done()
	for k in 3:
		var p := c + Vector3(0.45 + 0.28 * k, 0, 1.12)
		cyl(0.05, 0.01, p + Vector3(0, 0.12, 0), "EDE4CC", 10)
		cyl(0.007, 0.12, p + Vector3(0, 0.06, 0), IRON, 5)


## Allotments on the right bank: beds in rows, bean poles, sheds of old doors.
func _allotments() -> void:
	for i in 3:
		for j in 3:
			var c := Vector3(3.75 + i * 1.15, TOP + 0.008, -1.15 - j * 1.0)
			box(Vector3(0.95, 0.012, 0.78), c, "6E523C", 0.0, false)
			var kind := (i + j * 2) % 4
			for r in 4:
				for k in 7:
					var p := c + Vector3(-0.4 + k * 0.133, 0.01, -0.29 + r * 0.19)
					match kind:
						0:
							_bit(Vector3(0.09, 0.07, 0.09), p + Vector3(0, 0.03, 0), ["8FB06A", "A4C07A"][k % 2], Basis(Vector3.UP, k * 1.3))
						1:
							_bit(Vector3(0.03, 0.1, 0.04), p + Vector3(0, 0.05, 0), "6E9248", Basis(Vector3.UP, k * 1.1))
						2:
							_bit(Vector3(0.06, 0.05, 0.06), p + Vector3(0, 0.025, 0), ["7E9E4E", "C8503A", "E8B83C"][(k + r) % 3])
						_:
							if k % 2 == 0 and r < 3:
								beam(p, p + Vector3(0.05 * (1 if r % 2 else -1), 0.3, 0.06), 0.006, "B08A58", 4)
								_bit(Vector3(0.07, 0.2, 0.07), p + Vector3(0, 0.14, 0.02), "6E9248", Basis(Vector3.UP, k * 0.8))
	for q in [[3.15, -3.0, "7A664E"], [6.95, -1.3, "5E7A6A"]]:
		gable(Vector2(q[0], q[1]), 0.4, 0.34, 0.34, 0.5, 0.1, q[2], "4A4E55", "", TOP)
	_scarecrow(Vector3(4.35, TOP, -1.6))


func _scarecrow(p: Vector3) -> void:
	box(Vector3(0.018, 0.4, 0.018), p + Vector3(0, 0.2, 0), "7A664E")
	box(Vector3(0.3, 0.018, 0.018), p + Vector3(0, 0.28, 0), "7A664E")
	box(Vector3(0.11, 0.15, 0.06), p + Vector3(0, 0.23, 0), "4E6A8A")
	for s in [-1.0, 1.0]:
		box(Vector3(0.1, 0.045, 0.05), p + Vector3(s * 0.1, 0.275, 0), "4E6A8A")
	sph(Vector3.ONE * 0.08, p + Vector3(0, 0.36, 0), "E0C48E", 7)
	cyl(0.07, 0.01, p + Vector3(0, 0.39, 0), "5A4434", 9)
	cyl(0.035, 0.05, p + Vector3(0, 0.415, 0), "5A4434", 9)


## Growth on the banks: brambles, foxgloves, tufts of grass, ivy at the top.
func _growth() -> void:
	for k in 190:
		var side := -1.0 if k % 2 else 1.0
		var z := rng.randf_range(-7.0, 5.6)
		var t := rng.randf_range(0.08, 0.88)
		if absf(z) < 0.5:
			continue
		var p := Vector3(side * (half - 0.48 * t + 0.02), lerpf(TOP, bed_y, t), z)
		if k % 9 == 0:
			for j in 4:
				sph(Vector3(0.16, 0.11, 0.17) * rng.randf_range(0.7, 1.2), p + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.0, 0.06), rng.randf_range(-0.13, 0.13)), ["5E7A3E", "6E8A46", "547038"][j % 3], 6)
		elif k % 9 == 4:
			beam(p, p + Vector3(-side * 0.02, 0.17, 0), 0.005, "6E8A46", 4)
			for j in 4:
				_bit(Vector3(0.024, 0.02, 0.024), p + Vector3(-side * 0.02, 0.08 + j * 0.025, 0.006), ["C86A9A", "D88AB0"][j % 2])
		else:
			weeds(p, rng.randf_range(0.4, 0.8))
	for k in 40:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.2, 4.6), TOP, rng.randf_range(0.6, 4.8)), rng.randf_range(0.7, 1.2))


func _front_left() -> void:
	# The cab rank.
	start()
	paving(Rect2(-half - 3.6, 0.47, 3.2, 1.5), TOP + 0.002, Vector2(0.1, 0.07), SETT, "5C5750", 0.06)
	done(true)
	_cab(Vector3(-2.95, TOP, 1.05), 0.1)
	_cab(Vector3(-4.35, TOP, 1.1), 0.05)
	gas_lamp(Vector3(-half - 0.62, TOP, 1.55))
	for k in 4:
		barrel(Vector3(-2.5 - 0.15 * (k % 2), TOP, 1.75 + 0.15 * (k / 2)), 1.0)


## A hansom cab and its horse, facing +x before turning.
func _cab(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	m._box(Vector3(0.22, 0.2, 0.2), Transform3D(r, p + r * Vector3(-0.14, 0.23, 0)), "26282C")
	m._box(Vector3(0.18, 0.1, 0.205), Transform3D(r, p + r * Vector3(-0.13, 0.28, 0)), "3F535E", true, false)
	m._box(Vector3(0.27, 0.02, 0.23), Transform3D(r, p + r * Vector3(-0.13, 0.34, 0)), "1E2023")
	m._box(Vector3(0.1, 0.02, 0.18), Transform3D(r, p + r * Vector3(0.02, 0.12, 0)), "8A6238")
	for s in [-1.0, 1.0]:
		m._cyl(0.14, 0.016, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(-0.15, 0.14, s * 0.12)), "8E2A22", 16)
		m._cyl(0.115, 0.02, Transform3D(r * Basis(Vector3.RIGHT, PI / 2.0), p + r * Vector3(-0.15, 0.14, s * 0.12)), "4A4038", 16)
		for k in 4:
			m._box(Vector3(0.25, 0.01, 0.022), Transform3D(r * Basis(Vector3.BACK, k * PI / 4.0), p + r * Vector3(-0.15, 0.14, s * 0.12)), "8E2A22", true, false)
		beam(p + r * Vector3(-0.02, 0.16, s * 0.07), p + r * Vector3(0.42, 0.2, s * 0.06), 0.008, "6E4E34", 4)
	horse(p + r * Vector3(0.28, 0, 0), yaw, "5A3E2C")
	worker(p + r * Vector3(-0.3, 0.26, 0), yaw + PI / 2.0, "26282C")


func _front_right() -> void:
	# Platelayers' things: rails, sleepers, a trolley; a hoarding by the road.
	for k in 4:
		box(Vector3(1.5, 0.026, 0.02), Vector3(3.3, TOP + 0.02, 1.35 + k * 0.06), "7A5A48", 0.03)
	for k in 9:
		box(Vector3(0.34, 0.045, 0.08), Vector3(2.5, TOP + 0.024 + 0.048 * (k / 3), 1.7 + 0.1 * (k % 3)), ["5A4434", "63503E", "544030"][k % 3])
	var p := Vector3(3.35, TOP, 0.74)
	for x in [-0.6, 0.0, 0.6]:
		box(Vector3(0.03, 0.55, 0.03), p + Vector3(x, 0.275, -0.02), "6E5A44")
	box(Vector3(1.4, 0.4, 0.02), p + Vector3(0, 0.36, 0), "7A664E")
	for q in [[-0.46, "B5432E", "SOAP", "F2EAD2"], [0.0, "E8C860", "COCOA", "3A2E2A"], [0.46, "27507E", "TEA 2/-", "F2EAD2"]]:
		box(Vector3(0.4, 0.32, 0.01), p + Vector3(q[0], 0.36, 0.014), q[1], 0.0, false)
		label(q[2], p + Vector3(q[0], 0.36, 0.024), Vector3.BACK, 44, Color(q[3]))


func _people() -> void:
	for w in [[-2.6, -1.0, 0.6, "5C4A3A", false, false], [-3.1, -0.95, -0.4, "7A4A52", true, false], [-4.4, -0.65, 1.4, "3F4A5C", false, false], [-2.45, 1.4, 2.2, "8A8074", false, true],
			[2.6, -0.65, -0.6, "7A4A52", true, false], [4.4, -0.65, 0.5, "5C4A3A", false, false], [4.2, -2.1, 1.1, "8A8074", false, false], [5.4, -1.2, -0.7, "6E7A8C", false, false],
			[2.75, 1.2, 0.8, "5C4A3A", false, false]]:
		worker(Vector3(w[0], TOP + 0.006, w[1]), w[2], w[3], w[4], w[5])
	var y := bed_y + 0.145
	for w in [[-0.1, -3.25, 0.4, "7A4A52", true], [0.08, -3.3, -0.7, "3F4A5C", false], [0.16, -3.95, 1.4, "8A8074", false], [-0.15, -4.4, -1.2, "4E6A5A", true], [0.12, -4.9, 0.2, "5C4A3A", false], [-0.08, -5.3, 2.0, "7A4A52", true]]:
		worker(Vector3(w[0], y, w[1]), w[2], w[3], w[4])
	# A gang at work on the near line.
	for w in [[-0.69, 1.55, 0.6, "B86A3C"], [-0.68, 2.0, 2.4, "8A8074"], [0.2, 2.3, -1.4, "5C4A3A"]]:
		worker(Vector3(w[0], bed_y + 0.02, w[1]), w[2], w[3])
	for x in [-0.9, -0.2, 0.7]:
		worker(Vector3(x, TOP + 0.035, -6.6), PI / 2.0 if x > 0.0 else -PI / 2.0, "6E7A8C" if x > 0.5 else "7A4A52", x < 0.5)
	dog(Vector3(-2.75, TOP, -0.75), 0.4, "8A5E3A")
