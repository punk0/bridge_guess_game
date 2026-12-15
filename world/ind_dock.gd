## Full dock, Industrial's fourth place: a tidal dock at the top of the tide,
## about 1860. The water stands just under the road, so nothing fits below it.
## A three-master unloads on the left by the transit shed and its cranes; on
## the right a bonded warehouse stands on red iron columns over the quay. The
## harbour tower keeps the time at the far end, before a wood of masts.
## While a card runs a test, a paddle tug steams away up the dock (LevelView
## "glide"). Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -11.5
const FH := 0.42
const RED_IRON := "A8402E"


func build() -> void:
	m.flat_shapes = true
	rng.seed = 113
	noise.seed = 15
	noise.frequency = 0.25
	near_z = 6.2
	yard_back = -11.0
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z)
	_quay_edge()
	_road()
	_bridge_ends()
	_roadside()
	_dock_paving()
	_ship()
	_transit_shed()
	_left_goods()
	_bonded()
	_right_goods()
	_tower()
	_far_ships()
	water_end()
	_custom_house()
	_tug()
	_front_left()
	_front_right()
	terrace(Vector3(5.2, TOP, -1.6), 0.0, 8)
	terrace(Vector3(-9.2, TOP, -1.8), 0.0, 8)
	hill_town([[-8.4, -13.0, 0.08, 10], [2.6, -13.4, 0.05, 11], [-2.4, -14.6, -0.04, 10], [5.6, -15.0, -0.08, 9], [-6.4, -15.8, 0.1, 9]],
		[[-5.4, -12.4, 2.2, 0.15], [5.8, -13.0, 2.6, 0.15], [8.2, -12.4, 2.4, 0.14], [-9.0, -14.0, 2.5, 0.15]])
	_people()
	still_water(FAR_Z, near_z, 120, ["9DBEC4", "B4D0D2", "86ABB4"])
	for k in 40:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.16, 4.8), TOP, rng.randf_range(0.5, 4.5)), rng.randf_range(0.6, 1.0))
	trees([[6.8, 1.6, 1.0], [7.8, 2.6, 1.1], [-5.8, 1.8, 1.0], [-7.2, 2.6, 1.1]], 30, 4.4)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("5A93A0")]


# ---------------------------------------------------------------- the dock

## Bollards, fenders and ladders along the quays.
func _quay_edge() -> void:
	for side in [-1.0, 1.0]:
		chained_bollards(side, 0.62, 8)
		for z in [-5.4, -4.3, -3.2, -2.1, -1.1]:
			var p := Vector3(side * (half + 0.12), TOP, z)
			cyl(0.045, 0.12, p + Vector3(0, 0.06, 0), IRON, 8, 0.034)
			cyl(0.056, 0.024, p + Vector3(0, 0.125, 0), IRON, 8)
		# Timber fenders hung on chains, old tarred piles.
		for z in [-4.8, -3.6, -2.5, -1.4, 1.2, 2.3, 3.5, 4.6]:
			cyl(0.035, 0.3, Vector3(side * (half - 0.05), water_y + 0.1, z), "5A4434", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
			for s in [-0.1, 0.1]:
				beam(Vector3(side * (half - 0.04), water_y + 0.12, z + s), Vector3(side * (half - 0.0), TOP - 0.02, z + s), 0.005, IRON, 4)
		for z in [-5.0, -0.8, 1.8, 3.0]:
			var x: float = side * (half - 0.03)
			for s in [-0.05, 0.05]:
				box(Vector3(0.012, 0.27, 0.012), Vector3(x, water_y + 0.13, z + s), IRON)
			for k in 3:
				box(Vector3(0.01, 0.008, 0.1), Vector3(x, water_y + 0.04 + k * 0.08, z), IRON, 0.0, false)
	# Lifebelts on posts.
	for q in [[-half - 0.42, -0.62], [half + 0.42, 0.75]]:
		cyl(0.012, 0.3, Vector3(q[0], TOP + 0.15, q[1]), "F2EDE0", 6)
		_ring(Vector3(q[0], TOP + 0.27, q[1] + 0.015), 0.055)
	for d in [[0.7, 1.3, 0.6], [0.3, 2.2, 2.0], [-0.6, 1.7, 4.0], [1.1, -1.7, 1.0]]:
		gull(Vector3(d[0], water_y - 0.015, d[1]), d[2])
	for d in [[-0.3, 1.35, -4.4], [0.7, 1.6, -5.2], [1.2, 1.2, -6.0], [-0.9, 1.9, -6.6]]:
		gull(Vector3(d[0], d[1], d[2]), rng.randf() * TAU, true)


func _ring(c: Vector3, r: float) -> void:
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		beam(c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, 0.016, "F2EDE0" if k % 2 else "C8302A", 5)


func _ship() -> void:
	var p := Vector3(-half + 0.5, water_y, -4.75)
	var xf := Transform3D(Basis(Vector3.UP, 0.0), p)
	sailing_ship(xf, 3.4, 3)
	label("NORTHERN STAR", xf * Vector3(0.0, 0.27, -1.715), Vector3.FORWARD, 30, Color("F2E6C4"))
	# Mooring lines and the gangway.
	for q in [[1.45, -2.1], [1.3, -3.2], [-1.4, -5.4], [-1.5, -6.7]]:
		var a := xf * Vector3(-0.2, 0.42, q[0])
		var b := Vector3(-half - 0.12, TOP + 0.08, q[1])
		var sag := (a + b) / 2.0 - Vector3(0, 0.06, 0)
		beam(a, sag, 0.006, "C9B27E", 4)
		beam(sag, b, 0.006, "C9B27E", 4)
	cyl(0.045, 0.12, Vector3(-half - 0.12, TOP + 0.06, -6.7), IRON, 8, 0.034)
	var ga := xf * Vector3(-0.3, 0.42, 0.3)
	var gb := Vector3(-half - 0.38, TOP + 0.02, p.z + 0.3)
	var gd := gb - ga
	m._box(Vector3(gd.length(), 0.014, 0.13), Transform3D(Basis(Vector3.BACK, atan2(-gd.y, -gd.x)), (ga + gb) / 2.0), "B89868")
	for s in [-0.06, 0.06]:
		beam(ga + Vector3(0, 0.1, s), gb + Vector3(0, 0.1, s), 0.005, "8A6238", 4)
	worker(xf * Vector3(0.1, 0.37, 0.75), 2.2, "2E3A50")
	worker(xf * Vector3(-0.1, 0.37, -0.65), -1.0, "B0A48C")
	worker(xf * Vector3(0.05, 0.53, -1.4), 0.4, "2E3A50")


func _tug() -> void:
	var before: int = m.get_child_count()
	var at := Vector3(0.75, 0, -2.6)
	tug(Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, water_y, at.z)), "BUSY BEE")
	for s in [-1.0, 1.0]:
		for k in 9:
			_bit(Vector3(0.08, 0.02, 0.07) * rng.randf_range(0.7, 1.2), Vector3(at.x + s * (0.24 + rng.randf() * 0.06), water_y + 0.006, at.z + 0.12 + k * 0.09), "F0F6F6")
	for k in 10:
		box(Vector3(0.02, 0.004, 0.16), Vector3(at.x + (0.1 + k * 0.016) * (-1.0 if k % 2 else 1.0), water_y + 0.005, at.z + 0.85 + k * 0.1), "C6DEE0", 0.12 * (-1.0 if k % 2 else 1.0), false)
	group(before, at, "glide", Vector4(0, 0, -0.14, 30.0))


## More ships at the far end, only their masts and hulls.
func _far_ships() -> void:
	sailing_ship(Transform3D(Basis(Vector3.UP, 0.1), Vector3(half - 0.5, water_y, -9.4)), 2.8, 3, "3A3430", "E6DCC2", true)
	sailing_ship(Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.1), Vector3(-0.35, water_y, -10.6)), 2.6, 2, "2E5E46", "E6DCC2", true)
	for q in [[-3.4, -10.2], [-4.8, -10.8], [3.6, -10.4], [5.0, -11.0]]:
		# Ships in the next docks: masts over the sheds.
		for k in 3:
			var x: float = q[0] + k * 0.34
			beam(Vector3(x, TOP, q[1]), Vector3(x, TOP + 2.3 + 0.2 * (k % 2), q[1]), 0.014, "B08A58", 4)
			for y in [1.2, 1.7, 2.1]:
				beam(Vector3(x - 0.2, TOP + y, q[1] + 0.1), Vector3(x + 0.2, TOP + y, q[1] - 0.1), 0.012, "E4DCC6", 4)


# ---------------------------------------------------------------- the left bank

func _dock_paving() -> void:
	start()
	paving(Rect2(-half - 3.1, -7.6, 2.97, 7.12), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.03)
	paving(Rect2(half + 0.13, -7.6, 3.0, 7.12), TOP + 0.002, Vector2(0.13, 0.09), SETT, "5C5750", 0.04)
	paving(Rect2(half + 0.13, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.08)
	paving(Rect2(-half - 2.03, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.06)
	done(true)


## The transit shed: one tall floor, sliding doors all along, a saw of gables
## to the dock, each with its number.
func _transit_shed() -> void:
	var x1 := -3.0
	var x0 := -4.9
	var z := -1.35
	var bay := 1.15
	wall_shades = BUFF
	for k in 5:
		var zc := z - bay * (k + 0.5)
		var fr := gable(Vector2((x0 + x1) / 2.0, zc), x1 - x0, bay, 0.78, 0.4, 0.0, BUFF_BASE, ROOF, "", TOP - 0.02)
		start()
		# The side to the dock: the roof's end.
		var o := Vector3(x1 + 0.004, TOP, zc + bay / 2.0)
		bricks(o, Vector3.FORWARD, Vector3.RIGHT, bay, 0.78, 0.5, Vector2(0.11, 0.045), BUFF, BUFF_BASE)
		quad(o + Vector3(0.004, 0, -0.2), Vector3(0, 0, -bay + 0.4), Vector3(0, 0.6, 0), Vector3.RIGHT, Color("3E3833"))
		var open := 0.32 if k % 2 == 0 else 0.0
		for j in 7:
			quad(o + Vector3(0.01, 0, -0.2 - open - j * 0.107), Vector3(0, 0, -0.1), Vector3(0, 0.58, 0), Vector3.RIGHT, tint(Color("27507E"), 1.0 - 0.07 * (j % 2)))
		quad(o + Vector3(0.012, 0.6, -0.1), Vector3(0, 0, -bay + 0.2), Vector3(0, 0.035, 0), Vector3.RIGHT, Color("3A3F44"))
		done()
		cyl(0.13, 0.02, Vector3(x1 + 0.014, TOP + 0.93, zc), "F2EDE0", 12, -1.0, Basis(Vector3.BACK, PI / 2.0))
		label(str(k + 1), Vector3(x1 + 0.03, TOP + 0.93, zc), Vector3.RIGHT, 72, Color("27507E"))
		# A glazed strip along the ridge.
		box(Vector3(x1 - x0 - 0.3, 0.07, 0.16), fr * Vector3(0, 1.18, 0), "9FB6BE")
	# The end wall to the road.
	start()
	bricks(Vector3(x0, TOP, z + 0.004), Vector3.RIGHT, Vector3.BACK, x1 - x0, 0.78, 0.5, Vector2(0.11, 0.045), BUFF, BUFF_BASE)
	bricks(Vector3(x0, TOP, z + 0.01), Vector3.RIGHT, Vector3.BACK, x1 - x0, 0.1, 1.0, Vector2(0.11, 0.045), BLUE_BRICK, "34323A")
	for k in 4:
		mill_window(Vector3(x0 + 0.3 + k * 0.43, TOP + 0.36, z + 0.006), Vector3.RIGHT, Vector3.BACK, Vector2(0.2, 0.3), Vector2i(4, 5))
	done()
	wall_shades = BRICK
	name_band("NORTH QUAY", Vector3((x0 + x1) / 2.0, TOP + 0.64, z + 0.01), Vector3.BACK, 1.3, 66, 0.12, "27507E", "F2E6C4")


func _left_goods() -> void:
	hand_crane(Vector3(-2.1, TOP, -2.6), Vector3(0.72, 1.12, -0.1), "crate")
	hand_crane(Vector3(-2.1, TOP, -5.6), Vector3(0.72, 1.12, 0.12))
	# Tea chests, sugar hogsheads, timber baulks, sacks.
	for q in [[-2.75, -1.75, 2, 3], [-2.7, -3.5, 2, 2], [-2.75, -4.6, 2, 3]]:
		for i in q[2]:
			for lv in q[3] - (i % 2):
				crate(Vector3(q[0] + i * 0.19, TOP + lv * 0.136, q[1]), 0.17, rng.randf_range(-0.1, 0.1))
				crate(Vector3(q[0] + i * 0.19, TOP + lv * 0.136, q[1] - 0.2), 0.17, rng.randf_range(-0.1, 0.1))
	for k in 7:
		barrel(Vector3(-2.15 - 0.15 * (k % 4), TOP, -1.2 - 0.15 * (k / 4)), 1.25)
	for k in 3:
		barrel(Vector3(-2.22 - 0.15 * k, TOP + 0.175, -1.24), 1.2)
	for k in 3:
		barrel(Vector3(-2.0, TOP, -3.4 - k * 0.17), 1.25, true, PI / 2.0)
	for k in 9:
		sph(Vector3(0.15, 0.08, 0.1), Vector3(-2.2 + 0.12 * (k % 3), TOP + 0.035 + 0.06 * (k / 3), -4.4 + 0.03 * (k / 3)), ["D9C9A0", "CDBB90", "E2D4AE"][k % 3], 8)
	for y in 3:
		cyl(0.12 - 0.008 * y, 0.03, Vector3(-2.05, TOP + 0.015 + y * 0.03, -1.85), ["C9B27E", "B89F6A", "C9B27E"][y], 12)
	_cart(Vector3(-3.5, 0, -0.85), 2.9)


# ---------------------------------------------------------------- the right bank

## The bonded warehouse: five floors of brick on fat red iron columns, the
## quay running in under it.
func _bonded() -> void:
	var xf_x := half + 0.75       # its front's line
	var d := 1.7
	var z0 := -6.4
	var z1 := -1.4
	var gh := 0.56
	var c := Vector3(xf_x + d / 2.0, TOP + gh, (z0 + z1) / 2.0)
	var fr := block(c, z1 - z0, d, 4, FH, -PI / 2.0, 13, 4, "fr", 0.45, [3, 9], 0.35, Vector2(0.17, 0.23))
	var wh := 4.0 * FH + 0.1
	# The walk under it: a back wall with doors, dark; a floor over it.
	box(Vector3(0.05, gh, z1 - z0), Vector3(xf_x + 0.75, TOP + gh / 2.0, c.z), "5A3A30")
	box(Vector3(d - 0.75, gh, 0.05), Vector3(xf_x + 0.75 + (d - 0.75) / 2.0, TOP + gh / 2.0, z1 - 0.03), BRICK_BASE)
	start()
	bricks(Vector3(xf_x + 0.75, TOP, z1), Vector3.RIGHT, Vector3.BACK, d - 0.75, gh, 0.6, Vector2(0.11, 0.045))
	arch_hole(Vector3(xf_x + 1.22, TOP, z1 + 0.004), 0.36, 0.44, Vector3.BACK)
	for k in 6:
		quad(Vector3(xf_x + 0.72, TOP, z1 - 0.5 - k * 0.8), Vector3(0, 0, -0.34), Vector3(0, 0.42, 0), Vector3.LEFT, Color(["2F5A48", "27507E", "2F5A48"][k % 3]))
		quad(Vector3(xf_x + 0.717, TOP + 0.3, z1 - 0.54 - k * 0.8), Vector3(0, 0, -0.26), Vector3(0, 0.07, 0), Vector3.LEFT, Color(LIT))
	done()
	box(Vector3(0.14, 0.1, z1 - z0), Vector3(xf_x + 0.06, TOP + gh - 0.03, c.z), "BCA886")
	box(Vector3(d, 0.1, 0.14), Vector3(c.x, TOP + gh - 0.03, z1 - 0.06), "BCA886")
	var n := 9
	for k in n:
		var z := lerpf(z1 - 0.1, z0 + 0.1, k / float(n - 1))
		_column(Vector3(xf_x + 0.07, TOP, z), gh - 0.08)
	_column(Vector3(xf_x + 0.66, TOP, z1 - 0.08), gh - 0.08)
	name_band("BONDED  WAREHOUSE  No 2", Vector3(xf_x - 0.006, TOP + gh + wh - 0.05, c.z), Vector3.LEFT, 3.4, 84, 0.12)
	name_band("H. M. CUSTOMS", Vector3(c.x, TOP + gh + 3.0 * FH + 0.01, z1 + 0.012), Vector3.BACK, 1.3, 62, 0.11)
	for q in [Vector3(xf_x - 0.02, 0, z1 - 0.03), Vector3(xf_x + 0.03, 0, z1 + 0.02), Vector3(xf_x + d - 0.03, 0, z1 + 0.02)]:
		cyl(0.013, wh, Vector3(q.x, TOP + gh + wh / 2.0, q.z), IRON, 6)
	for s in [-1.8, 0.0, 1.8]:
		box(Vector3(0.14, 0.32, 0.2), fr * Vector3(s, wh + 0.42, 0), "7E4437")
		box(Vector3(0.17, 0.03, 0.23), fr * Vector3(s, wh + 0.58, 0), "BCA886")


func _column(p: Vector3, hh: float) -> void:
	cyl(0.085, 0.05, p + Vector3(0, 0.025, 0), RED_IRON, 10)
	cyl(0.065, hh, p + Vector3(0, hh / 2.0, 0), RED_IRON, 10, 0.056)
	cyl(0.06, 0.05, p + Vector3(0, hh - 0.02, 0), RED_IRON, 10, 0.085)


func _right_goods() -> void:
	# Along the quay before the colonnade: rum casks, bales, a set of scales.
	for k in 6:
		barrel(Vector3(half + 0.36 + 0.15 * (k % 2), TOP, -2.55 - 0.15 * (k / 2)), 1.25)
	for k in 5:
		bale(Vector3(half + 0.42 + 0.22 * (k % 2), TOP + 0.132 * (k / 2), -3.9), rng.randf_range(-0.06, 0.06), ["E2D6B8", "D8CAA8"][k % 2])
	for k in 4:
		crate(Vector3(half + 0.4 + 0.19 * (k % 2), TOP + 0.136 * (k / 2), -5.0), 0.17, rng.randf_range(-0.1, 0.1))
	var sc := Vector3(half + 0.5, TOP, -1.75)
	for s in [-1.0, 1.0]:
		beam(sc + Vector3(0, 0.5, 0), sc + Vector3(0, 0, s * 0.2), 0.012, IRON, 4)
		beam(sc + Vector3(0, 0.5, 0), sc + Vector3(s * 0.12, 0, 0), 0.012, IRON, 4)
		beam(sc + Vector3(0, 0.44, 0), sc + Vector3(0, 0.44 + s * 0.02, s * 0.2), 0.01, "C9A24A", 4)
		for x in [-0.05, 0.05]:
			beam(sc + Vector3(0, 0.44 + s * 0.02, s * 0.2), sc + Vector3(x, 0.15 + s * 0.02, s * 0.2), 0.003, IRON, 3)
		box(Vector3(0.14, 0.012, 0.14), sc + Vector3(0, 0.15 + s * 0.02, s * 0.2), "C9A24A")
	crate(sc + Vector3(0, 0.135, -0.2), 0.09, 0.2)
	for k in 2:
		cyl(0.024, 0.05, sc + Vector3(0, 0.2, 0.17 + k * 0.05), "3A3F44", 8)
	horse(Vector3(3.3, TOP, -0.82), PI, "5E3E2A")
	_cart(Vector3(3.8, 0, -0.85), PI)


## The harbour tower at the dock's far corner: a clock, the time ball on its
## mast.
func _tower() -> void:
	var p := Vector3(half + 1.1, TOP, -8.2)
	brick_box(p, Vector3(0.8, 1.9, 0.8), Vector2(0.11, 0.05))
	box(Vector3(0.9, 0.07, 0.9), p + Vector3(0, 0.5, 0), "BCA886")
	box(Vector3(0.94, 0.08, 0.94), p + Vector3(0, 1.92, 0), "BCA886")
	box(Vector3(0.62, 0.5, 0.62), p + Vector3(0, 2.2, 0), "EDE4CC")
	m._cyl(0.52, 0.4, Transform3D(Basis(Vector3.UP, PI / 4.0), p + Vector3(0, 2.65, 0)), "5E8A80", 4, 0.06)
	for q in [[Vector3(0, 1.55, 0.405), 0.0], [Vector3(-0.405, 1.55, 0), PI / 2.0]]:
		var b := Basis(Vector3.UP, -q[1]) * Basis(Vector3.RIGHT, PI / 2.0)
		cyl(0.25, 0.03, p + q[0], "BCA886", 14, -1.0, b)
		cyl(0.21, 0.045, p + q[0], "F6F0DE", 14, -1.0, b)
		m._box(Vector3(0.016, 0.16, 0.012), Transform3D(Basis(Vector3.UP, -q[1]), p + q[0] * 1.0 + Basis(Vector3.UP, -q[1]) * Vector3(0, 0.07, 0.027)), IRON, true, false)
		m._box(Vector3(0.11, 0.018, 0.012), Transform3D(Basis(Vector3.UP, -q[1]), p + q[0] + Basis(Vector3.UP, -q[1]) * Vector3(0.05, 0.0, 0.027)), IRON, true, false)
	start()
	for y in [0.75, 1.1]:
		mill_window(p + Vector3(0, y, 0.406), Vector3.RIGHT, Vector3.BACK, Vector2(0.16, 0.24))
	arch_hole(p + Vector3(0, 0, 0.406), 0.28, 0.4, Vector3.BACK)
	for s in [-0.15, 0.15]:
		mill_window(p + Vector3(s, 2.2, 0.312), Vector3.RIGHT, Vector3.BACK, Vector2(0.16, 0.28))
	done()
	cyl(0.014, 0.9, p + Vector3(0, 3.2, 0), "F2EDE0", 6)
	sph(Vector3.ONE * 0.2, p + Vector3(0, 3.3, 0), "C8302A", 10)


## The custom house: pale stone, columns, a green copper dome.
func _custom_house() -> void:
	var c := Vector3(-4.2, TOP, -9.0)
	box(Vector3(2.6, 0.95, 0.9), c + Vector3(0, 0.47, 0), "D6CBB0")
	box(Vector3(2.7, 0.08, 1.0), c + Vector3(0, 0.96, 0), "E4DAC0")
	prism([Vector2(-0.55, 0), Vector2(0.55, 0), Vector2(0, 0.25)], 0.2, Transform3D(Basis(), c + Vector3(0, 1.0, 0.5)), "E4DAC0")
	for k in 6:
		cyl(0.045, 0.8, c + Vector3(-0.5 + k * 0.2, 0.48, 0.55), "EDE4CC", 8, 0.038)
	start()
	for s in [-1.0, 1.0]:
		for k in 3:
			for y in [0.28, 0.66]:
				_sash(c + Vector3(s * (0.75 + k * 0.23), y, 0.454), Vector3.RIGHT, Vector3.BACK, Vector2(0.11, 0.19), true)
	done()
	cyl(0.42, 0.3, c + Vector3(0, 1.15, 0), "E4DAC0", 12)
	for k in 12:
		var a := TAU * k / 12.0
		cyl(0.025, 0.28, c + Vector3(cos(a) * 0.44, 1.16, sin(a) * 0.44), "EDE4CC", 5)
	sph(Vector3(0.86, 0.8, 0.86), c + Vector3(0, 1.32, 0), "6A9A8C", 12)
	cyl(0.08, 0.16, c + Vector3(0, 1.78, 0), "E4DAC0", 8)
	sph(Vector3.ONE * 0.1, c + Vector3(0, 1.9, 0), "C9A24A", 8)


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	# An anchor and its chain, buoys on their sides, a net drying, spars.
	var c := Vector3(-2.55, TOP, 1.2)
	beam(c + Vector3(-0.34, 0.06, 0), c + Vector3(0.34, 0.14, 0.05), 0.03, IRON, 6)
	for s in [-1.0, 1.0]:
		beam(c + Vector3(-0.34, 0.06, 0), c + Vector3(-0.16, 0.06, s * 0.23), 0.028, IRON, 5)
		beam(c + Vector3(0.3, 0.13, 0.04), c + Vector3(0.3, 0.13 + 0.08 * s, 0.04 + 0.18 * s), 0.018, "5A4434", 5)
	for k in 14:
		m._box(Vector3(0.06, 0.02, 0.036), Transform3D(Basis(Vector3.UP, k * 0.5) * Basis(Vector3.RIGHT, (k % 2) * 0.8), c + Vector3(0.4 + 0.035 * k, 0.016, 0.06 + 0.08 * sin(k * 0.7))), "3A3F44")
	for q in [[-2.2, 0.82, "C8302A"], [-2.45, 0.78, "2E5E46"], [-2.3, 1.95, "C8302A"]]:
		m._cyl(0.1, 0.16, Transform3D(Basis(), Vector3(q[0], TOP + 0.08, q[1])), q[2], 10, 0.07)
		m._cyl(0.07, 0.12, Transform3D(Basis(), Vector3(q[0], TOP + 0.22, q[1])), "F2EDE0", 10, 0.015)
	for k in 5:
		cyl(0.035, 1.5, Vector3(-3.2, TOP + 0.035 + 0.06 * (k / 3), 1.9 + 0.075 * (k % 3) + 0.037 * (k / 3)), ["B08A58", "A57C4C", "C09A68"][k % 3], 7, 0.026, Basis(Vector3.UP, 0.06) * Basis(Vector3.BACK, PI / 2.0))
	gas_lamp(Vector3(-3.6, TOP, 0.68))
	for k in 3:
		barrel(Vector3(-3.1 - k * 0.15, TOP, 0.78), 1.2)


func _front_right() -> void:
	gas_lamp(Vector3(2.6, TOP, 0.68))
	# Timber from the Baltic in square stacks, and lobster pots.
	for lv in 4:
		for k in 5:
			if lv % 2 == 0:
				box(Vector3(1.1, 0.07, 0.07), Vector3(3.1, TOP + 0.035 + lv * 0.073, 1.2 + k * 0.1), ["C09A68", "B48A58", "CDA878"][(lv + k) % 3])
			elif k < 4:
				box(Vector3(0.07, 0.07, 0.5), Vector3(2.66 + k * 0.29, TOP + 0.035 + lv * 0.073, 1.4), ["B48A58", "C09A68"][k % 2])
	for q in [[2.2, 0.95], [2.42, 1.0], [2.28, 1.2]]:
		var p := Vector3(q[0], TOP + 0.06, q[1])
		for k in 3:
			for j in 5:
				var a0 := PI * j / 5.0
				var a1 := PI * (j + 1) / 5.0
				beam(p + Vector3(cos(a0) * 0.06, sin(a0) * 0.09 - 0.05, (k - 1) * 0.07), p + Vector3(cos(a1) * 0.06, sin(a1) * 0.09 - 0.05, (k - 1) * 0.07), 0.006, "B08A58", 4)
		box(Vector3(0.14, 0.012, 0.17), p + Vector3(0, -0.05, 0), "8A6238", 0.0, false)
	for y in 3:
		cyl(0.1 - 0.007 * y, 0.026, Vector3(2.25, TOP + 0.013 + y * 0.026, 2.0), ["C9B27E", "B89F6A", "C9B27E"][y], 12)
	coal_heap(Vector3(3.2, TOP, 2.3), 0.6)


func _people() -> void:
	for w in [[-2.4, -2.3, 1.2, "2E3A50", false, false], [-2.45, -3.0, -1.0, "5C4A3A", false, true], [-2.25, -4.1, 1.5, "8A8074", false, true], [-2.75, -0.72, 0.4, "3F4A5C", false, false],
			[2.1, -2.1, 1.2, "2E3A50", false, false], [2.2, -3.3, 2.0, "8A8074", false, true], [2.9, -0.7, -0.5, "5C4A3A", false, false], [4.4, -0.65, -0.4, "7A4A52", true, false],
			[-4.2, -0.65, 1.4, "6E3B36", true, false], [2.75, 1.0, 2.4, "8A8074", false, false], [-2.9, 1.5, 0.6, "2E3A50", false, false], [2.15, -4.5, -1.5, "4A4038", false, false]]:
		worker(Vector3(w[0], TOP, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(2.3, TOP, -0.64), 0.4)
	for p in [[2.1, 0.6], [2.3, 0.66], [-2.1, 1.6], [-2.2, -0.62], [-2.0, -0.9]]:
		gull(Vector3(p[0], TOP, p[1]), rng.randf() * TAU)
