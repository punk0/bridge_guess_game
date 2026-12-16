## Between the mills, Industrial's sixth place: a lane of water between two
## cotton mills, about 1890. The road comes out of an archway in one mill and
## goes into another: the scenario's `crag` and `crag_right`, whose walls stand
## 40 from the gap on a ledge of quay. Iron wall plates over each archway are
## its hooks. Behind: a glazed footbridge from mill to mill, hoists with bales
## over a barge, and the engine house with its clock across the lane's end.
## While a card runs a test a barge drifts out under the span and the engine
## house's fan turns (LevelView "glide", "spin").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -8.0
const LEDGE := 0.4            # from the gap's edge to the mills' walls
const FRONT_Z := 0.62         # the mills' fronts, toward the cards' camera
const BACK_Z := -7.1
const FLOOR_H := 0.43
const FLOORS := 5
const MILL_W := 6.4
const MOUTH := Vector2(0.74, 0.66)


func build() -> void:
	m.flat_shapes = true
	rng.seed = 211
	noise.seed = 21
	noise.frequency = 0.25
	near_z = 6.2
	yard_back = -8.0
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z - 0.2, near_z)
	_wall_iron()
	_ledges()
	_cotton_mill(-1.0, "PHOENIX MILL", BRICK, "85483A")
	_cotton_mill(1.0, "ALBION MILL", ["7E4A40", "744238", "8A5548", "6C3C34", "945F50"], "75443A")
	_footbridge(-4.9, 0.62, true)
	_footbridge(-2.7, 1.62, false)
	_pipes()
	_hoists()
	_engine_house()
	water_end([[0.0, 1.5]])
	_barges()
	_front_left()
	_front_right()
	_people()
	still_water(FAR_Z, near_z, 60, ["8C9C98", "7C8E8A", "9AA8A2"])
	for k in 26:
		var side := -1.0 if k % 2 else 1.0
		fern(side, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-5.0, -0.8), rng.randf_range(-0.55, -0.15))
	for k in 30:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.16, 4.8), TOP, rng.randf_range(1.0, 4.6)), rng.randf_range(0.6, 1.1))
	hill_town([[-7.0, -11.6, 0.06, 9], [-2.4, -12.4, 0.0, 10], [3.0, -11.8, -0.05, 9]], [[-4.6, -10.6, 2.9, 0.16], [3.4, -10.4, 3.1, 0.17], [6.2, -12.2, 2.8, 0.15], [-7.6, -12.6, 2.7, 0.15]])
	trees([[5.8, 2.6, 1.0], [-6.4, 2.8, 1.0]], 26, 4.6)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z + 0.4), Vector3(0, water_y - 0.01, (near_z + FAR_Z - 0.4) / 2.0), Color("56787A")]


# ---------------------------------------------------------------- the water's edge

func _wall_iron() -> void:
	for side in [-1.0, 1.0]:
		for z in [-5.6, -4.2, -2.8, 1.7, 3.1, 4.5]:
			buttress(side, z, 0.7)
		for z in [-3.5, -1.7, 1.0, 2.4, 3.8]:
			tie_plate(side, z, -0.28)
		for z in [-2.2, 0.8, 2.7, 4.0]:
			mooring_ring(side, z, -0.5)
		chained_bollards(side, 1.0, 7)
		drain(side, -1.35, -0.42)
		drain(side, 2.05, -0.36)
		# The sockets of the beams of an old bridge, bricked up but for a gap.
		for z in [-0.2, 0.2]:
			box(Vector3(0.012, 0.14, 0.13), Vector3(side * (half - 0.003), -0.42, z), "2A2624", 0.0, false)
			box(Vector3(0.02, 0.03, 0.17), Vector3(side * (half - 0.006), -0.335, z), "BCA886", 0.0, false)
	quay_ladder(-1.0, 2.9)
	quay_ladder(1.0, 1.35)


## The ledge between the water and each mill: flags, the road's setts across
## it, railings along the edge, a lamp on each wall.
func _ledges() -> void:
	start()
	for side in [-1.0, 1.0]:
		var x0: float = half if side > 0.0 else -half - LEDGE
		var flags := Rect2(x0 + (0.13 if side > 0.0 else 0.0), BACK_Z, LEDGE - 0.13, -0.3 - BACK_Z)
		paving(flags, TOP + 0.002, Vector2(0.14, 0.18), FLAG, "857B69", 0.03)
		paving(Rect2(flags.position.x, 0.3, flags.size.x, FRONT_Z - 0.3), TOP + 0.002, Vector2(0.14, 0.16), FLAG, "857B69", 0.0)
		paving(Rect2(x0, -0.3, LEDGE, 0.6), TOP + 0.001, Vector2(0.075, 0.05))
	done(true)
	for side in [-1.0, 1.0]:
		for z in [-0.29, 0.29]:
			box(Vector3(LEDGE - 0.02, 0.03, 0.035), Vector3(side * (half + LEDGE / 2.0), TOP + 0.006, z), "A8A297")
		railings(Vector3(side * (half + 0.1), TOP, -0.4), Vector3(side * (half + 0.1), TOP, -6.8), 0.16)
		railings(Vector3(side * (half + 0.1), TOP, 0.4), Vector3(side * (half + 0.1), TOP, 0.92), 0.16)
		for z in [-0.36, 0.36]:
			cyl(0.03, 0.2, Vector3(side * (half + 0.1), TOP + 0.1, z), IRON, 8, 0.024)
			sph(Vector3.ONE * 0.06, Vector3(side * (half + 0.1), TOP + 0.22, z), IRON, 7)
		# Wall lamps on curled brackets.
		for z in [-0.62, -2.5, -4.3]:
			var p := Vector3(side * (half + LEDGE), TOP + 0.62, z)
			beam(p, p + Vector3(-side * 0.13, 0.07, 0), 0.007, IRON, 4)
			var l := p + Vector3(-side * 0.13, -0.02, 0)
			m._cyl(0.028, 0.07, Transform3D(Basis(), l), "F7E3A0", 6, 0.04)
			m._cyl(0.05, 0.03, Transform3D(Basis(), l + Vector3(0, 0.05, 0)), IRON_GREEN, 6, 0.012)


# ---------------------------------------------------------------- the mills

## A cotton mill on one side (-1 the left): its river wall with the archway the
## road goes through, its front toward the camera, five floors of windows.
func _cotton_mill(side: float, mill_name: String, shades: Array, base: String) -> void:
	var fx := side * (half + LEDGE)
	var hh := FLOORS * FLOOR_H + 0.14
	var depth := FRONT_Z - BACK_Z
	var mid := Vector3(fx + side * MILL_W / 2.0, TOP + hh / 2.0, (FRONT_Z + BACK_Z) / 2.0)
	box(Vector3(MILL_W, hh, depth), mid, base)
	var was: Array = wall_shades
	wall_shades = shades
	wall_base = base
	start()
	# The river wall: no windows about the archway and its hooks.
	var cols := 18
	var step := depth / cols
	var skip := []
	for i in cols:
		var z := BACK_Z + (i + 0.5) * step
		if absf(z) < 0.62:
			for f in 3:
				skip.append([i, f])
		if i in [4, 11]:
			for f in FLOORS:
				skip.append([i, f])    # the loading doors
	facade(Vector3(fx - side * 0.004, TOP, BACK_Z), Vector3.BACK, Vector3(-side, 0, 0), depth, cols, FLOORS, FLOOR_H, Vector2(0.2, 0.25), skip, 0.3, Vector2i(3, 4), 0.14)
	for i in [4, 11]:
		for f in FLOORS:
			var p := Vector3(fx - side * 0.012, TOP + f * FLOOR_H + 0.03, BACK_Z + (i + 0.5) * step)
			var out := Vector3(-side, 0, 0)
			quad(p - Vector3(0, 0, 0.13), Vector3(0, 0, 0.26), Vector3(0, 0.36, 0), out, Color("C2AE8A"))
			quad(p - Vector3(0, 0, 0.105) + out * 0.003, Vector3(0, 0, 0.21), Vector3(0, 0.33, 0), out, Color("26221F") if (f + i) % 3 == 1 else Color("5E2420"))
			if (f + i) % 3 != 1:
				for k in 4:
					quad(p + Vector3(0, 0.01, -0.1 + k * 0.052) + out * 0.005, Vector3(0, 0, 0.043), Vector3(0, 0.3, 0), out, tint(Color("7A3228"), 1.0 - 0.07 * (k % 2)))
	arch_hole(Vector3(fx - side * 0.004, TOP, 0), MOUTH.x, MOUTH.y, Vector3(-side, 0, 0), "CDBB98")
	# The front.
	var fcols := 13
	var fskip := []
	for f in FLOORS:
		fskip.append([3 if side < 0.0 else 9, f])
	var x0: float = minf(fx, fx + side * MILL_W)
	facade(Vector3(x0, TOP, FRONT_Z + 0.004), Vector3.RIGHT, Vector3.BACK, MILL_W, fcols, FLOORS, FLOOR_H, Vector2(0.24, 0.26), fskip, 0.3, Vector2i(4, 4), 0.14)
	done(true)
	wall_shades = was
	wall_base = ""
	# The hooks: iron plates over the archway, where the stays are pinned.
	for hy in [0.7, 1.2]:
		box(Vector3(0.016, 0.1, 0.62), Vector3(fx - side * 0.01, TOP + hy, 0), IRON)
		for z in [-0.2, 0.2]:
			var c := Vector3(fx - side * 0.016, TOP + hy, z)
			box(Vector3(0.02, 0.15, 0.12), c, "3A3F44")
			for by in [-0.05, 0.05]:
				for bz in [-0.038, 0.038]:
					sph(Vector3.ONE * 0.018, c + Vector3(-side * 0.012, by, bz), "6A7076", 6)
	# The tower at the front corner: the stairs, a copper roof and a flag.
	var t := Vector3(fx + side * 0.46, TOP, FRONT_Z + 0.02)
	box(Vector3(0.92, hh + 0.5, 0.2), t + Vector3(0, (hh + 0.5) / 2.0, 0), base)
	start()
	wall_shades = shades
	wall_base = base
	bricks(t + Vector3(-0.46, 0, 0.104), Vector3.RIGHT, Vector3.BACK, 0.92, hh + 0.5, 0.35, Vector2(0.11, 0.045), shades, base)
	for s in [-1.0, 1.0]:
		bricks(t + Vector3(s * 0.464, 0, -0.1), Vector3.BACK, Vector3(s, 0, 0), 0.2, hh + 0.5, 0.35, Vector2(0.1, 0.045), shades, base)
		quad(t + Vector3(s * 0.4 - 0.06, 0, 0.11), Vector3(0.12, 0, 0), Vector3(0, hh + 0.42, 0), Vector3.BACK, Color("B5A07C"))
	for f in FLOORS + 1:
		mill_window(t + Vector3(0, 0.36 + f * FLOOR_H if f > 0 else 0.5, 0.106), Vector3.RIGHT, Vector3.BACK, Vector2(0.3, 0.27) if f > 0 else Vector2(0.3, 0.1), Vector2i(4, 4) if f > 0 else Vector2i(4, 1))
	quad(t + Vector3(-0.15, 0, 0.112), Vector3(0.3, 0, 0), Vector3(0, 0.4, 0), Vector3.BACK, Color("C9B996"))
	quad(t + Vector3(-0.115, 0, 0.116), Vector3(0.23, 0, 0), Vector3(0, 0.35, 0), Vector3.BACK, Color("234638"))
	done()
	wall_shades = was
	wall_base = ""
	box(Vector3(1.0, 0.06, 0.32), t + Vector3(0, hh + 0.5, 0), "BCA886")
	m._cyl(0.62, 0.42, Transform3D(Basis(Vector3.UP, PI / 4.0).scaled(Vector3(1, 1, 1)), t + Vector3(0, hh + 0.74, -0.2)), "5E8A80", 4, 0.06)
	cyl(0.008, 0.5, t + Vector3(0, hh + 1.15, -0.2), IRON, 5)
	# Cornice and roofs: rows of glazed ridges.
	box(Vector3(MILL_W + 0.06, 0.05, 0.1), Vector3(mid.x, TOP + hh, FRONT_Z), "BCA886")
	box(Vector3(0.1, 0.05, depth + 0.05), Vector3(fx, TOP + hh, mid.z), "BCA886")
	var n := 7
	for k in n:
		var z := BACK_Z + (k + 0.5) * (depth - 0.2) / n
		prism([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(-0.28, 0.3)], MILL_W - 0.3,
			Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(mid.x, TOP + hh, z)), ROOF if k % 2 else "525A64")
		# Glass up the steep side of each ridge.
		start()
		var up := Vector3(0, 0.3, -0.22)
		var nn := Vector3(0, 0.22, 0.3).normalized()
		for i in 16:
			var x := mid.x - (MILL_W - 0.3) / 2.0 + 0.06 + i * (MILL_W - 0.42) / 16.0
			quad(Vector3(x, TOP + hh, z + 0.5) + up * 0.12 + nn * 0.006, Vector3((MILL_W - 0.42) / 16.0 - 0.03, 0, 0), up * 0.76, nn, Color(GLASS[(i * 3 + k) % 4]))
		done()
	name_band(mill_name, Vector3(fx + side * (2.1 if side < 0.0 else 2.2), TOP + 2.0 * FLOOR_H + 0.015, FRONT_Z + 0.02), Vector3.BACK, 1.7, 74, 0.13)
	# The front's loading doors and their hoist.
	var dx := x0 + (3.5 if side < 0.0 else 9.5) * MILL_W / fcols
	for f in FLOORS:
		var p := Vector3(dx, TOP + f * FLOOR_H + 0.18, FRONT_Z + 0.014)
		box(Vector3(0.27, 0.36, 0.01), p, "C2AE8A", 0.0, false)
		box(Vector3(0.22, 0.33, 0.014), p + Vector3(0, -0.01, 0), "26221F" if f % 3 == 1 else "5E2420", 0.0, false)
		if f > 0:
			box(Vector3(0.3, 0.018, 0.1), p + Vector3(0, -0.185, 0.04), "7A5A3E")
	var top := Vector3(dx, TOP + hh + 0.02, FRONT_Z + 0.14)
	box(Vector3(0.24, 0.22, 0.34), top, "6E4E34")
	prism([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0, 0.12)], 0.38, Transform3D(Basis(), top + Vector3(0, 0.11, 0)), ROOF)
	beam(top + Vector3(0, -0.1, 0.12), Vector3(dx, TOP + 0.62, FRONT_Z + 0.26), 0.005, IRON, 4)
	bale(Vector3(dx, TOP + 0.42, FRONT_Z + 0.26), 0.3)


## A bridge for the workers from mill to mill: glazed under a slate roof, or an
## open lattice walk.
func _footbridge(z: float, y: float, glazed: bool) -> void:
	var fx := half + LEDGE
	var w := 2.0 * fx
	var col := "2E5E50" if glazed else "4A4E55"
	box(Vector3(w, 0.035, 0.36), Vector3(0, TOP + y, z), col)
	var hh := 0.3 if glazed else 0.15
	for s in [-1.0, 1.0]:
		lattice(Vector3(-fx, TOP + y + 0.01, z + s * 0.18), Vector3(fx, TOP + y + 0.01, z + s * 0.18), 0.13, col, 14, 0.008)
		# Cast brackets from the walls.
		for e in [-1.0, 1.0]:
			beam(Vector3(e * fx, TOP + y - 0.32, z + s * 0.15), Vector3(e * (fx - 0.42), TOP + y - 0.01, z + s * 0.15), 0.014, col, 5)
	if not glazed:
		return
	start()
	var n := 14
	for k in n:
		for s in [-1.0, 1.0]:
			var x := -fx + k * w / n
			quad(Vector3(x + 0.015, TOP + y + 0.15, z + s * 0.185), Vector3(w / n - 0.03, 0, 0), Vector3(0, hh - 0.13, 0), Vector3(0, 0, s), Color([GLASS[0], GLASS[2], LIT, GLASS[1]][(k * 3) % 4 if k % 5 else 2]))
	done()
	for k in n + 1:
		for s in [-1.0, 1.0]:
			box(Vector3(0.02, hh + 0.02, 0.02), Vector3(-fx + k * w / n, TOP + y + hh / 2.0, z + s * 0.185), col)
	prism([Vector2(-0.25, 0), Vector2(0.25, 0), Vector2(0, 0.13)], w, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, TOP + y + hh + 0.01, z)), ROOF)


## Steam and water pipes over the lane and down the walls, one leaking.
func _pipes() -> void:
	var fx := half + LEDGE
	for q in [[-6.1, 0.95, 0.035, "8C8E90"], [-6.22, 1.05, 0.022, "7A4632"]]:
		beam(Vector3(-fx, TOP + q[1], q[0]), Vector3(fx, TOP + q[1], q[0]), q[2], q[3], 7)
		for k in 5:
			cyl(q[2] + 0.012, 0.03, Vector3(-1.6 + k * 0.8, TOP + q[1], q[0]), "5A6064", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	for side in [-1.0, 1.0]:
		for z in [-1.12, -3.95, -5.6]:
			beam(Vector3(side * (fx - 0.03), TOP, z), Vector3(side * (fx - 0.03), TOP + 2.2, z), 0.018, "3A3F44", 6)
			for y in [0.4, 1.0, 1.6]:
				box(Vector3(0.02, 0.02, 0.07), Vector3(side * (fx - 0.02), TOP + y, z), IRON, 0.0, false)
	# (Waste steam blew out of a small pipe in the left wall here: at card size only
	# white balls by the wall could be seen. Taken out 2026-12-16; the random numbers
	# it drew stay, so the rest of the place does not move.)
	for k in 5:
		rng.randf()


## The hoists over the water: covered beams out of the top floors, bales on
## their chains.
func _hoists() -> void:
	var step := (FRONT_Z - BACK_Z) / 18.0
	for q in [[-1.0, 11, 0.12, "bale"], [-1.0, 4, 0.8, "bale"], [1.0, 11, 0.55, "crate"], [1.0, 4, 1.3, "bale"]]:
		var side: float = q[0]
		var z: float = BACK_Z + (float(q[1]) + 0.5) * step
		var x: float = side * (half + LEDGE)
		var top := TOP + FLOORS * FLOOR_H
		var out := 0.75
		box(Vector3(0.5, 0.26, 0.3), Vector3(x - side * 0.25, top - 0.06, z), "6E4E34")
		prism([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, 0.15)], 0.54, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x - side * 0.25, top + 0.07, z)), ROOF)
		box(Vector3(out, 0.05, 0.05), Vector3(x - side * out / 2.0, top - 0.12, z), "4A3426")
		beam(Vector3(x - side * 0.1, top - 0.6, z), Vector3(x - side * 0.5, top - 0.18, z), 0.018, "6E4E34", 5)
		var tip := Vector3(x - side * (out - 0.07), top - 0.16, z)
		cyl(0.035, 0.02, tip, IRON, 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		var y: float = TOP + float(q[2])
		beam(tip, Vector3(tip.x, y + 0.3, z), 0.006, IRON, 4)
		if q[3] == "bale":
			bale(Vector3(tip.x, y, z), 0.5)
		else:
			crate(Vector3(tip.x, y, z), 0.18, 0.3)
		for s in [-0.08, 0.08]:
			beam(Vector3(tip.x + s, y + 0.14, z), Vector3(tip.x, y + 0.3, z), 0.004, "8B7A5A", 4)


# ---------------------------------------------------------------- behind

## The engine house across the lane's end: tall round-headed windows with the
## beam engine's wheel in one, a clock tower, the great chimney.
func _engine_house() -> void:
	var y := h(0, yard_back - 1.2) - 0.02
	var z := yard_back - 1.5
	var w := 3.6
	gable(Vector2(0, z), w, 1.1, 1.15, 0.45, 0.0, "85483A", ROOF, "", y)
	start()
	var f := Vector3(-w / 2.0, y, z + 0.554)
	bricks(f, Vector3.RIGHT, Vector3.BACK, w, 1.15, 0.35, Vector2(0.12, 0.05), BRICK, "85483A")
	quad(f + Vector3(0, 1.08, 0.006), Vector3(w, 0, 0), Vector3(0, 0.05, 0), Vector3.BACK, Color("BCA886"))
	for k in 6:
		var x := -w / 2.0 + (k + 0.5) * w / 6.0
		if k in [2, 3]:
			continue
		arch_hole(Vector3(x, y + 0.22, z + 0.556), 0.34, 0.72, Vector3.BACK, "CDBB98")
		for i in 3:
			for j in 5:
				quad(Vector3(x - 0.145 + i * 0.1, y + 0.25 + j * 0.115, z + 0.574), Vector3(0.088, 0, 0), Vector3(0, 0.1, 0), Vector3.BACK, Color(LIT if (i + j + k) % 4 else "E8B85A"))
	done()
	# The tower with the clock.
	var t := Vector3(0, y, z + 0.5)
	box(Vector3(0.8, 1.75, 0.5), t + Vector3(0, 0.875, 0), "7E4437")
	start()
	bricks(t + Vector3(-0.4, 0, 0.254), Vector3.RIGHT, Vector3.BACK, 0.8, 1.75, 0.4, Vector2(0.11, 0.045), BRICK, "7E4437")
	arch_hole(t + Vector3(0, 0, 0.256), 0.36, 0.5, Vector3.BACK)
	done()
	name_band("ENGINE HOUSE", t + Vector3(0, 0.78, 0.256), Vector3.BACK, 0.7, 40, 0.1)
	for y2 in [1.0, 1.72]:
		box(Vector3(0.88, 0.05, 0.58), t + Vector3(0, y2, 0), "BCA886")
	cyl(0.24, 0.03, t + Vector3(0, 1.36, 0.26), "BCA886", 18, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.205, 0.034, t + Vector3(0, 1.36, 0.262), "F4F1E8", 18, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	for k in 12:
		var a := TAU * k / 12.0
		m._box(Vector3(0.012, 0.035, 0.006), Transform3D(Basis(Vector3.BACK, -a), t + Vector3(sin(a) * 0.17, 1.36 + cos(a) * 0.17, 0.282)), "1E2326", true, false)
	beam(t + Vector3(0, 1.36, 0.285), t + Vector3(0.1, 1.42, 0.285), 0.008, "1E2326", 4)
	beam(t + Vector3(0, 1.36, 0.287), t + Vector3(-0.02, 1.51, 0.287), 0.006, "1E2326", 4)
	m._cyl(0.56, 0.5, Transform3D(Basis(Vector3.UP, PI / 4.0), t + Vector3(0, 2.0, 0)), "5E8A80", 4, 0.05)
	stack(Vector3(-2.6, y, z - 0.2), 3.3, 0.22)
	# The fan that draws the boilers: turning in its ring on the gable.
	var hub := Vector3(1.35, y + 1.32, z + 0.6)
	cyl(0.2, 0.04, hub - Vector3(0, 0, 0.02), "3A3F44", 14, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	var before: int = m.get_child_count()
	for k in 6:
		var b := Basis(Vector3.BACK, k * TAU / 6.0)
		m._box(Vector3(0.05, 0.15, 0.008), Transform3D(b * Basis(Vector3.UP, 0.5), hub + b * Vector3(0, 0.09, 0.015)), "9AA0A5")
	cyl(0.025, 0.03, hub + Vector3(0, 0, 0.02), "D9A73E", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	group(before, hub, "spin", Vector4(0, 0, 1, -3.0))


func _barges() -> void:
	narrowboat(Vector3(-half + 0.28, water_y, -2.3), 0.0, ["2E6E4E", "C8302A", "E8C860"], "sheet", "COTTON QUEEN")
	narrowboat(Vector3(half - 0.28, water_y, -4.6), PI, ["8E2A22", "2E6E4E", "E8C860"], "coal", "VULCAN")
	narrowboat(Vector3(-half + 0.28, water_y, 3.4), 0.0, ["27507E", "D9A23A", "E6DCC2"], "coal", "ANNIE")
	var before: int = m.get_child_count()
	var at := Vector3(0.45, 0, -1.6)
	narrowboat(Vector3(at.x, water_y, at.z), 0.0, ["27507E", "C8302A", "E6DCC2"], "crates", "PERSEVERE")
	worker(Vector3(at.x, water_y + 0.07, at.z - 1.16), 0.0, "5C4A3A")
	group(before, at, "glide", Vector4(0, 0, 0.2, 40.0))


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	start()
	paving(Rect2(-half - 4.6, FRONT_Z + 0.06, 4.47, 1.5), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.05)
	done(true)
	for q in [[-2.5, 1.25], [-2.66, 1.42], [-2.42, 1.5], [-2.58, 1.3, 0.13]]:
		bale(Vector3(q[0], TOP + (q[2] if q.size() > 2 else 0.0), q[1]), q[1] * 2.0)
	_cart(Vector3(-3.7, 0, 1.35), 2.7)
	horse(Vector3(-3.1, TOP, 1.72), 1.2, "5A3E2C")
	for k in 4:
		skip(Vector3(-2.15 - 0.17 * (k % 2), TOP, 1.75 + 0.18 * (k / 2)), k != 2)
	gas_lamp(Vector3(-half - 0.35, TOP, 1.15))
	for q in [[-4.6, 1.2], [-4.78, 1.32], [-4.65, 1.45]]:
		barrel(Vector3(q[0], TOP, q[1]), 1.0)


func _front_right() -> void:
	start()
	paving(Rect2(half + 0.13, FRONT_Z + 0.06, 4.47, 1.5), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.05)
	done(true)
	coal_heap(Vector3(3.9, TOP, 1.5), 0.7)
	for k in 3:
		tub(Vector3(2.95 + 0.0 * k, TOP, 1.05 + k * 0.29), k != 1)
	gas_lamp(Vector3(half + 0.35, TOP, 1.15))
	for q in [[2.35, 1.3, 0.0], [2.52, 1.36, 0.0], [2.42, 1.33, 0.15]]:
		crate(Vector3(q[0], TOP + q[2], q[1]), 0.15, q[0] * 3.0)
	for k in 3:
		skip(Vector3(2.3 + 0.17 * k, TOP, 1.8), k != 1)
	_scrap(1.0)


## Old iron past the yard: a worn-out boiler, line-shaft pulleys, pipes.
func _scrap(side: float) -> void:
	var p := Vector3(side * 3.1, TOP, 2.75)
	var r := Basis(Vector3.UP, 0.35)
	m._cyl(0.26, 1.1, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + Vector3(0, 0.26, 0)), "7A4632", 12)
	for x in [-0.5, -0.17, 0.17, 0.5]:
		m._cyl(0.268, 0.025, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(x, 0.26, 0)), "5A3428", 12)
	m._cyl(0.09, 0.012, Transform3D(r * Basis(Vector3.BACK, PI / 2.0), p + r * Vector3(-0.555, 0.28, 0)), "1C1B1E", 10)
	for x in [-0.35, 0.35]:
		m._box(Vector3(0.12, 0.1, 0.5), Transform3D(r, p + r * Vector3(x, 0.03, 0)), "6E4E34")
	for q in [[side * 2.2, 2.45, 0.17], [side * 2.3, 2.6, 0.13], [side * 2.15, 3.2, 0.2]]:
		var c := Vector3(q[0], TOP + 0.03, q[1])
		cyl(q[2], 0.05, c, "5A6064", 14)
		cyl(q[2] - 0.03, 0.054, c, "3A3430", 14)
		cyl(0.04, 0.07, c, "5A6064", 8)
		for k in 3:
			box(Vector3(q[2] * 1.9, 0.056, 0.022), c, "5A6064", k * PI / 3.0, false)
	for k in 6:
		beam(Vector3(side * 2.1, TOP + 0.035 + 0.06 * (k / 4), 3.7 + 0.075 * (k % 4)), Vector3(side * 3.5, TOP + 0.035 + 0.06 * (k / 4), 3.75 + 0.075 * (k % 4)), 0.034, ["7A4632", "8A5238", "6E4434"][k % 3], 7)


func _people() -> void:
	for w in [[-1.95, -1.2, 0.2, "7A4A52", true, false], [-1.96, -1.42, 3.0, "3F4A5C", true, false], [1.96, -1.6, 0.1, "5C4A3A", false, true], [-1.94, -3.0, 1.2, "8A8074", false, false],
			[1.95, -3.6, -0.4, "6E7A8C", true, false], [-2.3, 0.95, 0.5, "7A4A52", true, false], [-2.45, 0.98, -0.8, "4E6A5A", true, false], [-2.9, 1.2, 2.2, "8A8074", false, true],
			[-3.4, 1.05, 1.1, "5C4A3A", false, false], [2.2, 0.95, -0.5, "6E7A8C", true, false], [2.7, 1.5, 2.2, "3C4238", false, false], [3.3, 1.15, -1.4, "5C4A3A", false, false], [4.5, 1.0, -0.6, "7A4A52", true, false],
			[-4.1, 1.0, 0.3, "3F4A5C", true, false], [1.94, 0.5, 2.6, "3F4A5C", false, false]]:
		worker(Vector3(w[0], TOP + 0.006, w[1]), w[2], w[3], w[4], w[5])
	for x in [-0.9, 0.3, 1.2]:
		worker(Vector3(x, TOP + 1.65, -2.7), PI / 2.0 if x > 0.0 else -PI / 2.0, "6E7A8C" if x > 0.5 else "7A4A52", x < 1.0)
	dog(Vector3(-2.85, TOP, 0.95), 0.6, "3A342E")
	for p in [[-2.05, 1.5], [-2.12, 1.4], [2.1, 1.6], [1.92, -0.8]]:
		pigeon(Vector3(p[0], TOP, p[1]))
