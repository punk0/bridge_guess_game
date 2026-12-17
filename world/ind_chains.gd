## Chain gorge, Industrial's tenth and last place: a deep tidal gorge between
## slate hills, about 1826, the first great chain bridge about to be hung. Two
## stone towers stand at the edges with an arch for the road (the scenario's
## `towers`; the chains' saddles on their tops are its hooks), their back
## chains already anchored in the rock. Rock walls fall straight to the water
## on both sides (never into the gap). Left: a slate quarry in steps, its
## incline, sheds and tips. Right: an inn, a chapel, cottages. A waterfall
## comes down at the far end.
## While a card runs a test a ketch sails out under the span, the waterfall's
## foam slides and the quarry's wheel turns (LevelView "glide", "spin").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -9.6
const ROCK := ["7C7A84", "6C6A76", "8A8690", "5E5E6A", "757084"]
const SLATES := ["5E6674", "6A7284", "525A68", "747C8C"]
const ASHLAR := ["B8AE98", "A89E88", "C4BAA4", "9A907C", "B0A48C"]
const TOWER_TOP := 0.9        # the scenario's towers, -90
const TOWER_W := 0.16


func build() -> void:
	m.flat_shapes = true
	rng.seed = 601
	noise.seed = 68
	noise.frequency = 0.25
	near_z = 6.4
	yard_back = -9.2
	if not no_water:
		m.callv("_water", water_args())
	_walls()
	_abutments()
	_road()
	_roadside()
	_towers()
	_fall()
	_quarry()
	_incline()
	_village()
	_ships()
	_landing()
	_edge()
	_front_left()
	_front_right()
	_people()
	_growth()
	still_water(FAR_Z, near_z, 80, ["8FB4B4", "A8C4BE", "7CA0A4"])
	trees([[5.0, 2.3, 1.0], [-6.4, 2.4, 1.1], [6.8, -4.6, 1.1], [3.1, -6.6, 1.1], [7.8, -2.4, 1.2]], 70, 4.2)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.7, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("3F7C86")]


# ---------------------------------------------------------------- ground

## Slate hills: higher than the other places', stepped where they are quarried.
func _ground(xs: float, z: float) -> float:
	var y := super(xs, z)
	var n := noise.get_noise_2d(xs * 0.5 + 12.0, z * 0.5)
	y += smoothstep(yard_back - 0.5, yard_back - 9.0, z) * (2.2 + 2.4 * n)
	if xs < 0.0:
		y += _steps(xs, z)
	else:
		y += smoothstep(-5.6, -9.5, z) * smoothstep(half + 0.4, half + 2.4, xs) * 0.8
	return y


## The quarry's floors behind the left bank: three steps up, away from us.
func _steps(xs: float, z: float) -> float:
	var n := noise.get_noise_2d(xs * 1.8, z * 1.8)
	var d := -3.9 - z + 0.22 * n
	var y := 0.0
	for k in 3:
		y += 0.62 * smoothstep(k * 1.35, k * 1.35 + 0.22, d)
	return y * smoothstep(half + 0.25, half + 0.75, -xs)


func _colour(xs: float, z: float) -> Color:
	var n := noise.get_noise_2d(xs * 1.5 + 9.0, z * 1.5)
	var n2 := noise.get_noise_2d(xs * 3.0 + 40.0, z * 3.0)
	var grass := Color("8A9A5C").lerp(Color("74884E"), clampf(0.5 + n * 1.6, 0.0, 1.0)).lerp(Color("9C8A68"), smoothstep(0.15, 0.4, n2) * 0.7)
	var c := grass.lerp(Color("7C7A84"), smoothstep(0.24, 0.36, n2) * 0.7)
	# Heather on the far hills.
	c = c.lerp(Color("86708A"), smoothstep(yard_back - 2.0, yard_back - 5.0, z) * smoothstep(0.02, 0.25, n) * 0.6)
	if xs < -half and z > yard_back - 1.0:
		c = c.lerp(Color(SLATES[absi(int(n2 * 20.0)) % 4]), smoothstep(-3.2, -3.9, z + 0.3 * n))
	if xs < -half and z > -3.6 and z < -0.5:
		c = c.lerp(Color("7A7680"), 0.75 * smoothstep(-0.2, 0.15, n + 0.1))
	return c


func _rock(t: float, z: float) -> Color:
	var n := noise.get_noise_2d(z * 1.6, t * 7.0)
	var n2 := noise.get_noise_2d(z * 4.0 + 30.0, t * 3.0)
	# Slate lies in leaning beds: bands that climb along the wall.
	var band := absi(int(floorf(t * 9.0 + z * 0.8 + n * 1.5))) % ROCK.size()
	var c := Color(ROCK[band])
	c = c.lerp(Color("A08C78"), smoothstep(0.16, 0.4, n2) * 0.55)
	c = c.lerp(Color("74864E"), smoothstep(0.2, 0.02, t) * smoothstep(-0.1, 0.2, n2) * 0.8)
	var wet := smoothstep(0.72, 0.84, t)
	return c.lerp(Color("3E4640"), wet * 0.6).lerp(Color("5E6A3A"), wet * smoothstep(0.0, 0.3, n) * 0.5)


func _walls() -> void:
	for side in [-1.0, 1.0]:
		slope(side, FAR_Z, near_z, _rock, 0.2, 0.26, 13, 0.0)
		# Ledges with grass, blocks fallen in the water at the foot.
		for k in 30:
			var z := rng.randf_range(-8.5, 5.6)
			if absf(z) < 0.75:
				continue
			var t := rng.randf_range(0.1, 0.72)
			var p := Vector3(side * (half + 0.16), lerpf(TOP, bed_y, t), z)
			m._box(Vector3(0.26, 0.09, rng.randf_range(0.25, 0.6)), Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), p), ROCK[k % 5])
			if k % 2:
				box(Vector3(0.2, 0.02, 0.24), p + Vector3(0, 0.05, 0), "7E9450", 0.0, false)
				weeds(p + Vector3(-side * 0.05, 0.05, 0.04), 0.9)
		for k in 22:
			var z := rng.randf_range(-8.0, 5.6)
			if absf(z) < 0.5:
				continue
			var s := rng.randf_range(0.12, 0.3)
			m._box(Vector3(s, s * 0.8, s), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU), Vector3(side * (half + rng.randf_range(-0.12, 0.05)), water_y, z)), ROCK[k % 5])


## Dressed stone under each end of the road, stepped out of the rock, with
## ledges where an arch or a strut can stand (the scenario's faces).
func _abutments() -> void:
	for side in [-1.0, 1.0]:
		start()
		var w := 1.2
		bricks(Vector3(side * (half - 0.003), -1.62, -w / 2.0), Vector3.BACK, Vector3(-side, 0, 0), w, 1.62 + TOP - 0.06, 1.0, Vector2(0.2, 0.085), ASHLAR, "8E846E")
		for s in [-1.0, 1.0]:
			bricks(Vector3(side * half + (0.0 if side > 0.0 else -0.5), -1.62, s * w / 2.0), Vector3.RIGHT, Vector3(0, 0, s), 0.5, 1.62 + TOP - 0.06, 1.0, Vector2(0.2, 0.085), ASHLAR, "8E846E")
		done(true)
		box(Vector3(0.5, 0.07, w + 0.06), Vector3(side * (half + 0.25), TOP - 0.032, 0), "C4BAA4")
		box(Vector3(0.4, 0.12, w + 0.12), Vector3(side * (half + 0.2), -1.62, 0), "9A907C")
		# Sockets for an arch's feet, iron-shod.
		for y in [-0.6, -1.4]:
			for z in [-0.2, 0.2]:
				box(Vector3(0.012, 0.14, 0.12), Vector3(side * (half - 0.004), y, z), "3A3640", 0.0, false)
				box(Vector3(0.016, 0.03, 0.16), Vector3(side * (half - 0.006), y - 0.085, z), IRON, 0.0, false)


# ---------------------------------------------------------------- the towers

## A tower at each edge, its gap-side face exactly at the gap: two legs, the
## road's arch between them, a cornice, the chains' iron saddles on top.
func _towers() -> void:
	for side in [-1.0, 1.0]:
		var cx: float = side * (half + TOWER_W / 2.0 + 0.002)
		var gate := 0.31
		var leg := 0.21
		var spring := 0.46
		var top := TOWER_TOP - 0.06
		start()
		for s in [-1.0, 1.0]:
			var z0: float = gate if s > 0.0 else -gate - leg
			for f in [[side, 1.0], [-side, 1.0]]:
				bricks(Vector3(cx + f[0] * TOWER_W / 2.0, TOP, z0), Vector3.BACK, Vector3(f[0], 0, 0), leg, top, 1.0, Vector2(0.11, 0.07), ASHLAR, "9A907C")
			for zz in [z0, z0 + leg]:
				bricks(Vector3(cx - TOWER_W / 2.0, TOP, zz), Vector3.RIGHT, Vector3(0, 0, 1.0 if zz > z0 else -1.0), TOWER_W, top, 1.0, Vector2(0.09, 0.07), ASHLAR, "9A907C")
		# Over the arch: the wall above, its ring of long stones, the soffit.
		var n := 12
		for k in n:
			var a0 := PI * k / n
			var a1 := PI * (k + 1) / n
			var p0 := Vector3(cx, TOP + spring + sin(a0) * 0.2, cos(a0) * gate)
			var p1 := Vector3(cx, TOP + spring + sin(a1) * 0.2, cos(a1) * gate)
			var col := tint(Color(ASHLAR[k % 5]), 0.97 + 0.06 * (k % 2))
			for f in [-1.0, 1.0]:
				var o := Vector3(f * TOWER_W / 2.0, 0, 0)
				var out := Vector3(f, 0, 0)
				tri3(p0 + o, p1 + o, Vector3(cx, TOP + top, p1.z) + o, out, col)
				tri3(p0 + o, Vector3(cx, TOP + top, p1.z) + o, Vector3(cx, TOP + top, p0.z) + o, out, col)
				var e := out * 0.004
				var q0 := Vector3(cx, TOP + spring + sin(a0) * 0.27, cos(a0) * (gate + 0.07))
				var q1 := Vector3(cx, TOP + spring + sin(a1) * 0.27, cos(a1) * (gate + 0.07))
				var ring := Color("CFC5AE") if k % 2 else Color("BDB29A")
				tri3(p0 + o + e, p1 + o + e, q1 + o + e, out, ring)
				tri3(p0 + o + e, q1 + o + e, q0 + o + e, out, ring)
			quad(p0 - Vector3(TOWER_W / 2.0, 0, 0), Vector3(TOWER_W, 0, 0), p1 - p0, -Vector3(0, sin((a0 + a1) / 2.0), cos((a0 + a1) / 2.0)), Color("857B68"))
		done()
		# Plinth, string course, cornice; nothing over the gap's side.
		var bx: float = cx + side * 0.015
		var full := 2.0 * (gate + leg)
		for s in [-1.0, 1.0]:
			box(Vector3(TOWER_W + 0.03, 0.09, leg + 0.04), Vector3(bx, TOP + 0.045, s * (gate + leg / 2.0)), "9A907C")
		box(Vector3(TOWER_W + 0.04, 0.03, full + 0.05), Vector3(bx + side * 0.005, TOP + 0.76, 0), "CFC5AE")
		box(Vector3(TOWER_W + 0.05, 0.05, full + 0.07), Vector3(bx + side * 0.01, TOP + top + 0.015, 0), "CFC5AE")
		for z in [-0.2, 0.2]:
			box(Vector3(0.13, 0.04, 0.1), Vector3(cx, TOWER_TOP - 0.02 + TOP, z), IRON)
			cyl(0.035, 0.07, Vector3(cx - side * 0.04, TOWER_TOP + 0.015, z), "4A4E55", 12, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
			_back_chain(Vector3(cx + side * 0.04, TOWER_TOP + 0.02, z), Vector3(side * (half + 1.75), TOP + 0.06, signf(z) * 0.56))
		for s in [-1.0, 1.0]:
			box(Vector3(0.1, 0.05, 0.1), Vector3(cx, TOWER_TOP + 0.03, s * (gate + leg / 2.0 + 0.02)), "BDB29A")
			sph(Vector3.ONE * 0.09, Vector3(cx, TOWER_TOP + 0.09, s * (gate + leg / 2.0 + 0.02)), "CFC5AE", 8)
			# The stone block the back chain goes into.
			var a := Vector3(side * (half + 1.85), TOP, s * 0.57)
			box(Vector3(0.36, 0.16, 0.2), a + Vector3(0, 0.08, 0), "A89E88")
			box(Vector3(0.4, 0.03, 0.24), a + Vector3(0, 0.17, 0), "C4BAA4")
			box(Vector3(0.012, 0.08, 0.08), a + Vector3(-side * 0.184, 0.08, 0), IRON)


## Flat eye-bar links, pinned, from a to b.
func _back_chain(a: Vector3, b: Vector3) -> void:
	var n := 9
	for k in n:
		var p := a.lerp(b, float(k) / n) - Vector3(0, sin(PI * k / n) * 0.05, 0)
		var q := a.lerp(b, float(k + 1) / n) - Vector3(0, sin(PI * (k + 1) / n) * 0.05, 0)
		var off := Vector3(0, 0, 0.012)
		beam(p + off, q + off, 0.009, "3A3F44", 4)
		beam(p - off, q - off, 0.009, "3A3F44", 4)
		cyl(0.018, 0.045, p, "4A4E55", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))


# ---------------------------------------------------------------- the far end

## Where the gorge closes: a wall of rock, a fall from the stream above in two
## leaps, foam and spray at its foot.
func _fall() -> void:
	var z := yard_back - 0.3
	var rows := 12
	var cols := 18
	var w := 2.0 * half + 0.6
	var grid := []
	for j in rows + 1:
		var row := []
		for i in cols + 1:
			var x := -w / 2.0 + w * i / cols
			var top := h(x, z - 0.1) + 0.01
			var t := float(j) / rows
			var bulge := rng.randf_range(0.0, 0.34) * (0.0 if j == 0 else 1.0) + 0.55 * t * t
			if absf(x - 0.5) < 0.42:
				bulge = 0.02 if t < 0.45 else 0.42
			var y := lerpf(top, bed_y, t)
			if j > 0 and j < rows and i > 0 and i < cols and absf(x - 0.5) > 0.5:
				x += rng.randf_range(-0.11, 0.11)
				y += rng.randf_range(-0.09, 0.09)
			row.append(Vector3(x, y, z + bulge))
		grid.append(row)
	start()
	for j in rows:
		for i in cols:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			for f in ([[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]):
				var n: Vector3 = (f[1] - f[0]).cross(f[2] - f[0]).normalized()
				if n.z < 0.0:
					n = -n
				tri3(f[0], f[1], f[2], n, tint(_rock(float(j) / rows, f[0].x * 1.3), rng.randf_range(0.92, 1.07)))
	done(true)
	var brink := h(0.5, z - 0.1)
	var mid := lerpf(brink, bed_y, 0.45)
	start()
	# The stream above, then strands of water.
	for k in 9:
		var zz := z - 0.1 - k * 0.45
		var x := 0.5 + 0.25 * sin(k * 0.7)
		var x2 := 0.5 + 0.25 * sin((k + 1) * 0.7)
		var a := Vector3(x - 0.2, h(x, zz) + 0.03, zz)
		var b := Vector3(x2 - 0.2, h(x2, zz - 0.45) + 0.03, zz - 0.45)
		tri3(a, a + Vector3(0.4, 0, 0), b + Vector3(0.4, 0, 0), Vector3.UP, Color("8CC0CC"))
		tri3(a, b + Vector3(0.4, 0, 0), b, Vector3.UP, Color("9ACAD4"))
	for k in 12:
		var x := 0.5 - 0.3 + k * 0.05
		var c := Color(["F2FAFC", "CFE8EE", "E2F2F6", "B4D8E2"][(k * 7) % 4])
		quad(Vector3(x, mid, z + 0.16 + 0.03 * (k % 3)), Vector3(0.052, 0, 0), Vector3(0, brink - mid + 0.02, -0.1 - 0.03 * (k % 3)), Vector3(0, 0.1, 1).normalized(), c)
		quad(Vector3(x - 0.05 + (k - 6) * 0.012, water_y, z + 0.66 + 0.03 * (k % 2)), Vector3(0.066, 0, 0), Vector3(0.02, mid - water_y, -0.14), Vector3(0, 0.1, 1).normalized(), c)
	quad(Vector3(0.14, mid + 0.005, z + 0.14), Vector3(0.72, 0, 0), Vector3(0, 0, 0.42), Vector3.UP, Color("E8F6F8"))
	done()
	falling([Vector3(0.48, brink + 0.02, z + 0.1), Vector3(0.48, mid, z + 0.25)], Vector3.RIGHT, 0.6, 18, 0.5, 0.05)
	falling([Vector3(0.48, mid, z + 0.56), Vector3(0.5, water_y, z + 0.72)], Vector3.RIGHT, 0.7, 20, 0.9, 0.05)
	for k in 26:
		_bit(Vector3(0.22, 0.1, 0.18) * rng.randf_range(0.5, 1.2), Vector3(0.5 + rng.randf_range(-0.6, 0.6), water_y + 0.02, z + 0.8 + rng.randf_range(0.0, 0.45)), ["F2FAFC", "DCEFF4"][k % 2])


# ---------------------------------------------------------------- left: slate

func _quarry() -> void:
	# Faces of split slate on each step: slabs standing proud of it.
	for k in 120:
		var x := -rng.randf_range(half + 0.5, 8.2)
		var step := k % 3
		var z := -3.95 - step * 1.35 + rng.randf_range(-0.16, 0.1)
		var p := g(x, z)
		var s := rng.randf_range(0.2, 0.42)
		m._box(Vector3(s, rng.randf_range(0.25, 0.5), 0.1), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), p + Vector3(0, 0.02, 0)), SLATES[k % 4], true, s > 0.3)
	# Dressing sheds in a row on the first floor, their roofs half finished.
	for k in 2:
		var c := Vector3(-3.7 - k * 2.2, TOP, -2.3)
		for j in 5:
			box(Vector3(0.08, 0.46, 0.08), c + Vector3(-0.85 + j * 0.425, 0.23, 0.4), "6E6A74")
		box(Vector3(1.85, 0.46, 0.06), c + Vector3(0, 0.23, -0.38), "7A7680")
		for s in [-1.0, 1.0]:
			box(Vector3(0.06, 0.46, 0.8), c + Vector3(s * 0.9, 0.23, 0), "7A7680")
		prism([Vector2(-0.52, 0), Vector2(0.52, 0), Vector2(0, 0.3)], 2.0, Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 0.46, 0)), "4E5664")
		for j in 4:
			var p := c + Vector3(-0.64 + j * 0.425, 0, 0.25)
			if j != 1:
				worker(p, PI * (0.1 if j % 2 else 0.9), ["8A8074", "5C4A3A", "3F4A5C", "C9BC9C"][j])
			box(Vector3(0.2, 0.12, 0.12), p + Vector3(0.14, 0.06, 0.06), "5E4A38")
	# Finished slates stacked on edge, in their sizes, ready for the ships.
	for q in [[-2.75, -0.95, 12, 0.16], [-3.4, -1.0, 14, 0.13], [-4.2, -0.95, 12, 0.18], [-2.75, -1.5, 14, 0.13], [-3.3, -1.55, 10, 0.16]]:
		for k in q[2]:
			box(Vector3(0.018, q[3] * rng.randf_range(0.94, 1.06), 0.22), Vector3(q[0] - 0.14 + k * 0.026, TOP + q[3] / 2.0, q[1]), SLATES[k % 4], rng.randf_range(-0.04, 0.04), k % 3 == 0)
	# Waste down the lower step.
	for k in 150:
		var p := g(-rng.randf_range(half + 0.35, 7.5), rng.randf_range(-5.8, -2.8))
		_bit(Vector3(0.13, 0.025, 0.09) * rng.randf_range(0.6, 1.5), p + Vector3(0, 0.015, 0), SLATES[k % 4], Basis(Vector3(rng.randf() - 0.5, 2, rng.randf() - 0.5).normalized(), rng.randf() * TAU))
	block(Vector3(-5.2, g(-5.2, -7.6).y, -7.7), 1.3, 0.8, 2, 0.4, 0.0, 4, 2, "f", 0.3, [], 0.5, Vector2(0.16, 0.2), "77737E")


## The incline: rails from the top floor down to the yard, a wagon on each, the
## drum house at its head with its wheel turning.
func _incline() -> void:
	var a := Vector3(-3.1, g(-3.1, -7.1).y + 0.1, -7.1)
	var b := Vector3(-3.1, TOP + 0.02, -3.0)
	var d := b - a
	var pitch := Basis(Vector3.RIGHT, atan2(-d.y, d.z))
	m._box(Vector3(0.75, 0.16, d.length()), Transform3D(pitch, (a + b) / 2.0 - Vector3(0, 0.1, 0)), "6A6672")
	for x in [-0.18, 0.18]:
		for r in [-0.07, 0.07]:
			beam(a + Vector3(x + r, 0.0, 0), b + Vector3(x + r, 0.0, 0), 0.009, "9A9C9A", 4)
		beam(a + Vector3(x, 0.02, 0), a.lerp(b, 0.3 if x < 0.0 else 0.75) + Vector3(x, 0.05, 0), 0.004, "8B7A5A", 4)
		var p := a.lerp(b, 0.3 if x < 0.0 else 0.75) + Vector3(x, 0, 0)
		m._box(Vector3(0.18, 0.03, 0.26), Transform3D(pitch, p + Vector3(0, 0.07, 0)), "5E4A38")
		for k in 7:
			m._box(Vector3(0.15, 0.12, 0.02), Transform3D(pitch, p + pitch * Vector3(0, 0.14, -0.1 + k * 0.032)), SLATES[k % 4], true, k % 3 == 0)
	for k in 22:
		m._box(Vector3(0.3, 0.014, 0.05), Transform3D(pitch, a.lerp(b, (k + 0.5) / 22.0) + Vector3(-0.18 if k % 2 else 0.18, -0.012, 0)), "5A4434", true, false)
	var hub := a + Vector3(0, 0.34, -0.1)
	for s in [-0.32, 0.32]:
		box(Vector3(0.14, 0.55, 0.4), a + Vector3(s, 0.2, -0.15), "77737E")
	box(Vector3(0.9, 0.04, 0.56), a + Vector3(0, 0.5, -0.15), "4E5664")
	var before: int = m.get_child_count()
	cyl(0.14, 0.4, hub, "8A6A48", 14, -1.0, Basis(Vector3.BACK, PI / 2.0))
	for k in 4:
		m._box(Vector3(0.42, 0.3, 0.02), Transform3D(Basis(Vector3.RIGHT, k * PI / 4.0), hub), "5E4A38", true, false)
	group(before, hub, "spin", Vector4(1, 0, 0, 1.2))


# ---------------------------------------------------------------- right: village

func _village() -> void:
	# The inn, white, over the gorge's edge.
	var c := Vector3(half + 1.75, TOP, -2.2)
	var was: Array = wall_shades
	wall_shades = ["EDE7D8", "E6DFCE", "F2ECDE", "E0D9C8"]
	wall_base = "DCD4C2"
	var fr := block(c, 1.7, 1.0, 2, 0.4, 0.0, 5, 3, "fl", 0.35, [2], 0.5, Vector2(0.15, 0.18), "E8E2D2")
	wall_shades = was
	wall_base = ""
	name_band("THE CHAIN BRIDGE INN", c + Vector3(0, 0.45, 0.53), Vector3.BACK, 1.25, 46, 0.1, "27405E", "F2EAD2")
	for x in [-0.72, 0.72]:
		box(Vector3(0.16, 0.36, 0.2), fr * Vector3(x, 1.1, 0), "D8D0BC")
		for k in 2:
			cyl(0.025, 0.08, fr * Vector3(x, 1.32, -0.05 + 0.1 * k), "8A5446", 6)
	for k in 2:
		var p := c + Vector3(-0.55 + 1.1 * k, 0, 0.78)
		box(Vector3(0.34, 0.016, 0.13), p + Vector3(0, 0.13, 0), "8A6238")
		for s in [-0.12, 0.12]:
			box(Vector3(0.34, 0.012, 0.05), p + Vector3(0, 0.075, s), "8A6238")
			box(Vector3(0.02, 0.13, 0.02), p + Vector3(s, 0.065, 0), "6E4E34")
	# The chapel behind: round window, porch, a bellcote.
	var q := g(4.6, -5.4)
	gable(Vector2(q.x, q.z), 0.95, 1.6, 0.75, 0.62, 0.0, "8C8894", "4E5664", "", q.y - 0.03)
	var f := q + Vector3(0, 0, 0.81)
	start()
	for s in [-0.27, 0.27]:
		arch_hole(f + Vector3(s, 0.28, 0), 0.15, 0.4, Vector3.BACK, "D8D0BC")
	arch_hole(f, 0.24, 0.42, Vector3.BACK, "D8D0BC")
	for j in 10:
		var a0 := TAU * j / 10.0
		var a1 := TAU * (j + 1) / 10.0
		var o := f + Vector3(0, 0.86, 0.01)
		tri3(o, o + Vector3(cos(a0), sin(a0), 0) * 0.13, o + Vector3(cos(a1), sin(a1), 0) * 0.13, Vector3.BACK, Color("D8D0BC"))
		tri3(o + Vector3(0, 0, 0.004), o + Vector3(cos(a0), sin(a0), 0.04) * 0.1, o + Vector3(cos(a1), sin(a1), 0.04) * 0.1, Vector3.BACK, Color(["5E7A9A", "C8A85A", "8A5A6A"][j % 3]))
	done()
	for s in [-0.08, 0.08]:
		box(Vector3(0.04, 0.24, 0.08), q + Vector3(s, 1.36, 0.72), "8C8894")
	prism([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0, 0.14)], 0.12, Transform3D(Basis(), q + Vector3(0, 1.47, 0.72)), "4E5664")
	cyl(0.05, 0.07, q + Vector3(0, 1.36, 0.72), "C8A85A", 8, 0.025)
	for k in 9:
		var p := g(5.35 + 0.24 * (k % 3), -4.6 - 0.36 * (k / 3))
		box(Vector3(0.1, 0.17, 0.025), p + Vector3(0, 0.08, 0), SLATES[k % 4], rng.randf_range(-0.1, 0.1))
	terrace(Vector3(5.2, TOP, -2.4), 0.0, 7, true, 0.46, "8C8894")
	for r in [[-2.0, -11.4, 0.05, 5], [2.6, -11.8, -0.06, 6], [6.0, -11.2, 0.1, 5]]:
		var p := g(r[0], r[1])
		terrace(p - Vector3(0, 0.03, 0), r[2], r[3], false, 0.46, "8C8894", true)


func _ships() -> void:
	# A ketch loading slates under the left wall, another sailing through.
	sailing_ship(Transform3D(Basis(Vector3.UP, -0.04), Vector3(-half + 0.5, water_y, -4.6)), 2.0, 2, "3A2E2A", "C8A05A")
	var before: int = m.get_child_count()
	var at := Vector3(0.35, 0, -2.0)
	_ketch(Vector3(at.x, water_y, at.z))
	group(before, at, "glide", Vector4(0, 0, 0.2, 40.0))
	for q in [[1.2, -5.4, 0.4], [-0.9, 1.6, 2.2]]:
		gull(Vector3(q[0], -0.75, q[1]), q[2], true)
	for q in [[-0.4, -3.0, 1.0], [1.4, 0.9, 2.6], [-1.5, 2.6, 0.3]]:
		gull(Vector3(q[0], -0.3 - 0.2 * q[2], q[1]), q[2], true)


## A small sailing barge with tan sails, its bow toward us; low enough to pass
## well under the road.
func _ketch(p: Vector3) -> void:
	hull(Transform3D(Basis(), p), 1.3, 0.34, 0.2, "2E4A5E", [[0.2, "8A3A30"], [0.8, "E6DCC2"]], 0.5, 0.75, 0.05)
	deck_in(Transform3D(Basis(), p), 1.3, 0.34, 0.17, "B89868", 0.5, 0.75, 0.85)
	box(Vector3(0.16, 0.06, 0.26), p + Vector3(0, 0.2, 0.0), "8A6238")
	box(Vector3(0.14, 0.08, 0.16), p + Vector3(0, 0.21, -0.42), "EDE4CC")
	for q in [[0.24, 1.2], [-0.3, 0.9]]:
		beam(p + Vector3(0, 0.15, q[0]), p + Vector3(0, 0.15 + q[1], q[0]), 0.016, "9A7448", 6)
	start()
	for q in [[0.24, 1.1, 0.5], [-0.3, 0.8, 0.34]]:
		var foot := p + Vector3(0, 0.3, q[0] - 0.03)
		# Set out over one side, full of wind: three cloths, light to dark.
		for k in 3:
			var t0 := k / 3.0
			var t1 := (k + 1) / 3.0
			var pt := func(t: float, up: float) -> Vector3:
				return foot + Vector3(-t * q[2] * 0.8, up * q[1] * lerpf(0.8, 0.68, t), -t * q[2] * 0.45 + sin(t * PI) * 0.06)
			for out in [1.0, -1.0]:
				var n: Vector3 = Vector3(-0.45, 0.1, 0.85).normalized() * out
				var c := tint(Color("B8643C"), 1.06 - 0.07 * k)
				tri3(pt.call(t0, 0.0) + n * 0.002, pt.call(t1, 0.0) + n * 0.002, pt.call(t1, 1.0) + n * 0.002, n, c)
				tri3(pt.call(t0, 0.0) + n * 0.002, pt.call(t1, 1.0) + n * 0.002, pt.call(t0, 1.0) + n * 0.002, n, c)
	done()
	worker(p + Vector3(0.0, 0.17, -0.56), 0.0, "27405E")
	for k in 6:
		_bit(Vector3(0.08, 0.02, 0.1), p + Vector3(0.14 * (1 if k % 2 else -1), 0.005, 0.56 - 0.1 * k), "DCEFF4")


## A landing under the right wall: a timber stage, a hut, steps up the rock.
func _landing() -> void:
	var p := Vector3(half - 0.3, water_y + 0.13, -2.9)
	for k in 9:
		box(Vector3(0.6, 0.02, 0.1), p + Vector3(0, 0, -0.5 + k * 0.125), ["8A6A48", "7A5C3E", "967452"][k % 3])
	for x in [-0.26, 0.2]:
		for z in [-0.48, 0.0, 0.48]:
			cyl(0.025, 0.42, p + Vector3(x, -0.06, z), "5A4434", 7)
	worker(p + Vector3(-0.1, 0.01, 0.2), -1.4, "5C4A3A")
	for k in 3:
		crate(p + Vector3(0.14, 0.01 + 0.0 * k, -0.34 + 0.18 * k), 0.13, 0.2 * k)
	# Steps cut up the wall, a rope beside them.
	var n := 26
	var prev := Vector3.ZERO
	for k in n:
		var q := Vector3(half - 0.04, lerpf(p.y, TOP - 0.04, (k + 1.0) / n), -3.3 - k * 0.085)
		box(Vector3(0.22, 0.05, 0.1), q, "928E98")
		if k % 4 == 0:
			var post := q + Vector3(-0.09, 0.14, 0)
			beam(q + Vector3(-0.09, 0, 0), post, 0.008, IRON, 4)
			if prev != Vector3.ZERO:
				beam(prev, post, 0.005, "B89A6A", 4)
			prev = post


## Along both edges: a low stone wall, gapped for the road.
func _edge() -> void:
	for side in [-1.0, 1.0]:
		for part in [[-8.6, -0.72], [0.72, 5.4]]:
			var z: float = part[0]
			while z < part[1]:
				var l := rng.randf_range(0.12, 0.24)
				var hh := rng.randf_range(0.1, 0.14)
				box(Vector3(0.09, hh, l - 0.01), Vector3(side * (half + 0.3 + rng.randf_range(-0.01, 0.01)), TOP + hh / 2.0, z + l / 2.0), ROCK[rng.randi() % 5] if rng.randf() < 0.6 else ASHLAR[rng.randi() % 5], 0.0, true)
				z += l


func _front_left() -> void:
	# Chain links laid out to be pinned, a forge, the engineer's table.
	for j in 2:
		for k in 8:
			var p := Vector3(-2.75 - k * 0.27, TOP + 0.02, 1.1 + j * 0.2)
			box(Vector3(0.25, 0.022, 0.035), p, "3A3F44")
			cyl(0.028, 0.03, p + Vector3(0.13, 0, 0), "4A4E55", 8)
	var t := Vector3(-3.3, TOP, 1.9)
	box(Vector3(0.5, 0.02, 0.3), t + Vector3(0, 0.2, 0), "8A6238")
	for x in [-0.2, 0.2]:
		for z in [-0.11, 0.11]:
			box(Vector3(0.02, 0.2, 0.02), t + Vector3(x, 0.1, z), "6E4E34")
	box(Vector3(0.34, 0.005, 0.22), t + Vector3(0.03, 0.213, 0), "F2EEDF", 0.1, false)
	worker(t + Vector3(0.05, 0, -0.28), 0.0, "26282C")
	worker(t + Vector3(-0.3, 0, -0.18), 0.9, "27405E")
	var f := Vector3(-4.5, TOP, 1.5)
	box(Vector3(0.3, 0.2, 0.3), f + Vector3(0, 0.1, 0), "6E6A74")
	for k in 7:
		_bit(Vector3(0.07, 0.04, 0.06), f + Vector3(rng.randf_range(-0.09, 0.09), 0.215, rng.randf_range(-0.09, 0.09)), ["FF9A3C", "F2581E", "2B2D31"][k % 3])
	steam(f + Vector3(0.02, 0.3, 0), 0.05, 5, 0.07)
	worker(f + Vector3(0.28, 0, 0.1), -1.5, "8A8074")
	box(Vector3(0.12, 0.07, 0.07), f + Vector3(0.5, 0.15, 0.1), IRON)
	cyl(0.06, 0.12, f + Vector3(0.5, 0.06, 0.1), "6E4E34", 9)


func _front_right() -> void:
	_cart(Vector3(3.9, 0, 1.4), 2.8)
	horse(Vector3(4.5, TOP, 1.6), 0.3, "5A3E2C")
	for k in 3:
		for j in 4 - k:
			beam(Vector3(2.9, TOP + 0.05 + k * 0.08, 1.2 + j * 0.1 + k * 0.05), Vector3(3.5, TOP + 0.05 + k * 0.08, 1.2 + j * 0.1 + k * 0.05), 0.045, ["8A6444", "7C583C", "96704E"][(j + k) % 3], 8)
	for q in [[3.0, 1.95, 0.0], [3.2, 2.0, 0.0], [3.1, 1.97, 0.15]]:
		crate(Vector3(q[0], TOP + q[2], q[1]), 0.15, q[0] * 3.0)


func _people() -> void:
	for w in [[-3.0, 0.85, 0.4, "8A8074", false, false], [-3.9, 0.9, -0.6, "5C4A3A", false, true], [-3.2, -0.7, 0.8, "8A8074", false, true], [3.0, 0.95, 1.2, "5C4A3A", false, false],
			[2.75, -1.3, 0.3, "7A4A52", true, false], [3.6, -1.15, -0.5, "3F4A5C", false, false], [4.6, -1.2, 0.9, "5C4A3A", false, false], [5.4, -0.7, -1.2, "7A4A52", true, false], [-4.9, -0.7, 1.3, "6E7A8C", false, false]]:
		worker(Vector3(w[0], TOP + 0.006, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(3.15, TOP, -1.05), 0.5, "3A342E")


func _growth() -> void:
	for side in [-1.0, 1.0]:
		for k in 16:
			var z := rng.randf_range(-7.5, 5.4)
			if absf(z) < 0.9 or side > 0.0 and z > -6.0 and z < -2.2:
				continue
			var t := rng.randf_range(0.04, 0.5)
			var p := Vector3(side * (half + 0.05), lerpf(TOP, bed_y, t), z)
			for j in 3:
				sph(Vector3(0.17, 0.13, 0.2) * rng.randf_range(0.7, 1.2), p + Vector3(side * rng.randf_range(-0.02, 0.06), rng.randf_range(-0.03, 0.06), rng.randf_range(-0.12, 0.12)), ["5E7A3E", "6E8A46", "8A6E86"][(j + k) % 3], 6)
	for k in 50:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.4, 5.0), TOP, rng.randf_range(0.7, 4.8)), rng.randf_range(0.6, 1.1))
