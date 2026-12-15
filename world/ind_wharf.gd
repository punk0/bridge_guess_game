## Canal wharf, Industrial's second place: a canal company's wharf about 1860.
## Narrowboats lie along the left wall and under the bridge, which is why
## nothing may hang down there. On the left the company's buff-brick warehouse
## with its iron-pillared canopy over the wharf, a crane, crates of pottery,
## the stable for the boat horses; on the right a boatyard with a hull on the
## stocks, the toll house, lime kilns. An old humped bridge crosses behind, and
## houses climb the hill in the smoke.
## While a card runs a test, a boat drifts down and under the span (LevelView
## "glide"). Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const HUMP_Z := -5.6
const FAR_Z := -8.6
const STORE := Rect2(-4.75, -4.55, 1.75, 3.3)    # the warehouse: x, z, deep, long
const FH := 0.4
const BOATS := [["2E6E4E", "C8302A", "E8C860"], ["27507E", "D9A23A", "E6DCC2"], ["8E2A22", "2E6E4E", "E8C860"], ["3B3F78", "B5302A", "F2E6C4"]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 83
	noise.seed = 12
	noise.frequency = 0.25
	near_z = 6.2
	yard_back = -8.4
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z)
	_wall_iron()
	_road()
	_bridge_ends()
	_roadside()
	_wharf_paving()
	_warehouse()
	_canopy()
	_wharf_goods()
	_boats()
	hump_bridge(HUMP_Z, 0.8)
	water_end([[0.0, 1.9]])    # the canal's tunnel under the hill
	_hump_traffic()
	_stable()
	_boatyard()
	_toll_house()
	_lime_kilns()
	_right_back()
	_front_left()
	_front_right()
	hill_town([[-7.0, -9.8, 0.08, 9], [-2.6, -10.6, -0.04, 9], [2.8, -10.0, 0.05, 10], [0.4, -12.2, 0.0, 10], [-6.0, -12.8, 0.1, 9], [5.0, -12.2, -0.08, 9], [-1.8, -14.2, 0.0, 10]],
		[[-5.2, -9.4, 2.3, 0.14], [5.4, -10.4, 2.6, 0.15], [1.7, -13.2, 2.2, 0.13], [-8.0, -11.4, 2.5, 0.15]])
	_people()
	still_water(FAR_Z, near_z)
	for k in 26:
		fern(-1.0 if k % 2 else 1.0, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-5.0, -0.8), rng.randf_range(-0.6, -0.12))
	for k in 40:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.16, 4.4), TOP, rng.randf_range(0.5, 4.5)), rng.randf_range(0.7, 1.2))
	trees([[-5.6, -1.2, 1.0], [-7.2, -1.5, 1.1], [6.8, -1.2, 1.1], [5.2, 1.6, 0.95], [6.4, 2.6, 1.05], [-4.8, 1.8, 1.0], [-6.2, 2.5, 1.1], [2.75, -6.4, 1.15], [-2.7, -6.5, 1.2], [3.5, -7.0, 1.0], [-3.6, -7.2, 1.05]])
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("5F8F86")]


# ---------------------------------------------------------------- the canal

func _wall_iron() -> void:
	for side in [-1.0, 1.0]:
		for z in [-4.6, -3.3, 1.5, 2.9, 4.3]:
			buttress(side, z, 0.88)
		for z in [-3.9, -2.6, 1.0, 2.2, 3.6]:
			tie_plate(side, z, -0.3)
		for z in [-4.2, -2.9, 0.8, 2.5, 3.9]:
			mooring_ring(side, z, -0.55)
		chained_bollards(side, 0.62, 8)
	quay_ladder(1.0, -1.35)
	quay_ladder(-1.0, 1.9)
	drain(1.0, -2.0, -0.45)
	drain(1.0, 2.6, -0.45)
	railings(Vector3(half + 0.1, TOP, -0.55), Vector3(half + 0.1, TOP, -1.2), 0.16)
	railings(Vector3(half + 0.1, TOP, -1.5), Vector3(half + 0.1, TOP, -2.2), 0.16)
	railings(Vector3(half + 0.1, TOP, -3.9), Vector3(half + 0.1, TOP, -5.4), 0.16)
	# The wharf's bollards, boats' lines over them.
	for z in [-4.9, -3.95, -3.05, -2.1, -1.15]:
		cyl(0.034, 0.1, Vector3(-half - 0.1, TOP + 0.05, z), IRON, 8, 0.028)
		cyl(0.042, 0.018, Vector3(-half - 0.1, TOP + 0.105, z), IRON, 8)


## Boats two and three long on the left wall, under the bridge and beyond; one
## on the move.
func _boats() -> void:
	var x := -half + 0.22
	narrowboat(Vector3(x, water_y, -0.35), 0.0, BOATS[0], "sheet", "ROSE")
	narrowboat(Vector3(x, water_y, -3.15), 0.0, BOATS[1], "crates", "PERSEVERE")
	narrowboat(Vector3(x + 0.36, water_y, -3.45), 0.0, BOATS[2], "coal", "HOPE")
	narrowboat(Vector3(x + 0.02, water_y, 2.75), 0.0, BOATS[3], "bales", "ALICE")
	for q in [[-1.5, -1.15], [0.72, 0.62], [-4.3, -3.95], [-1.9, -2.1]]:
		var a := Vector3(x, water_y + 0.12, q[0])
		var b := Vector3(-half - 0.1, TOP + 0.08, q[1])
		var sag := (a + b) / 2.0 - Vector3(-0.03, 0.12, 0)
		beam(a, sag, 0.005, "C9B27E", 4)
		beam(sag, b, 0.005, "C9B27E", 4)
	# The one under way, its boatman at the tiller.
	var before: int = m.get_child_count()
	var at := Vector3(0.05, 0, -3.0)
	narrowboat(Vector3(at.x, water_y, at.z), 0.0, BOATS[3], "coal", "SWIFT")
	worker(Vector3(at.x, water_y + 0.07, at.z - 1.16), 0.0, "3F4A5C")
	for k in 5:
		for s in [-1.0, 1.0]:
			box(Vector3(0.012, 0.004, 0.2), Vector3(at.x + s * (0.2 + k * 0.035), water_y + 0.006, at.z + 1.0 - k * 0.24), "A9C8C2", s * 0.16, false)
	group(before, at, "glide", Vector4(0, 0, 0.26, 36.0))
	for d in [[0.75, 1.1, 0.6, true], [0.92, 1.3, 1.1, false], [0.62, 1.45, 0.2, false], [0.85, -1.9, 2.2, true]]:
		duck(Vector3(d[0], water_y, d[1]), d[2], d[3])


func _hump_traffic() -> void:
	# A boat horse led over, and the driver.
	horse(Vector3(0.1, TOP + 0.28, HUMP_Z - 0.4), PI, "7A5236")
	worker(Vector3(-0.32, TOP + 0.28, HUMP_Z - 0.35), -PI / 2.0, "5C4A3A")


# ---------------------------------------------------------------- the left bank

func _wharf_paving() -> void:
	start()
	paving(Rect2(-half - 3.1, -4.9, 2.97, 4.42), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.03)
	paving(Rect2(-half - 2.03, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.06)
	paving(Rect2(half + 0.13, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.08)
	# The boatyard's floor: old planks, gaps where they have gone.
	paving(Rect2(half + 0.13, -5.4, 1.0, 3.88), TOP + 0.002, Vector2(0.34, 0.085), ["8A7458", "7D684E", "957F62", "71604A"], "5A4C3C", 0.07)
	paving(Rect2(half + 1.14, -5.4, 2.0, 3.88), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.2)
	paving(Rect2(half + 0.13, -1.5, 2.4, 1.02), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.05)
	done(true)


## The company's warehouse: four floors of buff brick, its long side on the
## wharf with two columns of loading doors, its gable to the road.
func _warehouse() -> void:
	wall_shades = BUFF
	wall_base = BUFF_BASE
	var c := Vector3(STORE.position.x + STORE.size.x / 2.0, TOP, STORE.position.y + STORE.size.y / 2.0)
	var fr := block(c, STORE.size.y, STORE.size.x, 4, FH, PI / 2.0, 11, 5, "fl", 0.52, [2, 8], 0.35, Vector2(0.16, 0.22), BUFF_BASE)
	# The gable to the road is the frame's +z turned to face the bridge: the
	# "l" end faces -x of the frame, which is +z of the world.
	wall_shades = BRICK
	wall_base = ""
	var wh := 4.0 * FH + 0.1
	var gz := STORE.end.y
	start()
	for k in 60:
		var yy := rng.randf_range(0.02, 0.42)
		var reach := STORE.size.x / 2.0 * (1.0 - yy / 0.52) - 0.12
		quad(Vector3(c.x + rng.randf_range(-reach, reach), TOP + wh + yy, gz + 0.006), Vector3(0.1, 0, 0), Vector3(0, 0.038, 0), Vector3.BACK, tint(Color(BUFF[k % 5]), 0.84))
	done()
	cyl(0.14, 0.02, Vector3(c.x, TOP + wh + 0.2, gz + 0.01), "C2AE8A", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.11, 0.02, Vector3(c.x, TOP + wh + 0.2, gz + 0.018), "5E7078", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	for a in [0.0, PI / 2.0]:
		m._box(Vector3(0.22, 0.012, 0.01), Transform3D(Basis(Vector3.BACK, a), Vector3(c.x, TOP + wh + 0.2, gz + 0.03)), "C2AE8A", true, false)
	name_band("JUNCTION CANAL Co.", Vector3(c.x, TOP + 3.0 * FH + 0.0, gz + 0.016), Vector3.BACK, 1.66, 62, 0.11)
	name_band("CARRIERS  TO  ALL  PORTS", Vector3(STORE.end.x + 0.012, TOP + wh - 0.05, c.z), Vector3.RIGHT, 2.7, 74, 0.11)
	for q in [Vector3(STORE.end.x + 0.02, 0, gz - 0.03), Vector3(STORE.end.x - 0.03, 0, gz + 0.02), Vector3(STORE.position.x + 0.03, 0, gz + 0.02)]:
		cyl(0.013, wh - 0.05, Vector3(q.x, TOP + wh / 2.0, q.z), IRON, 6)
		box(Vector3(0.045, 0.045, 0.045), Vector3(q.x, TOP + wh - 0.04, q.z), IRON)
	for sz in [-1.25, 0.0, 1.25]:
		box(Vector3(0.14, 0.34, 0.2), fr * Vector3(sz, wh + 0.5, 0), "A58557")
		box(Vector3(0.17, 0.03, 0.23), fr * Vector3(sz, wh + 0.67, 0), "C2AE8A")


## A glazed canopy on iron pillars from the warehouse to over the moored
## boats, with a white valance.
func _canopy() -> void:
	var z0 := STORE.position.y + 0.15
	var z1 := STORE.end.y - 0.25
	var xa := STORE.end.x
	var xb := -half - 0.02
	var ya := TOP + 0.80
	var yb := TOP + 0.62
	var n := 7
	var zs := []
	for k in n + 1:
		zs.append(lerpf(z0, z1, float(k) / n))
	for k in n + 1:
		var z: float = zs[k]
		beam(Vector3(xa, ya, z), Vector3(xb, yb, z), 0.014, IRON_GREEN, 4)
		if k % 2 == 1 or k == 0 or k == n:
			var px := xb - 0.22
			var py := lerpf(ya, yb, (px - xa) / (xb - xa))
			cyl(0.02, py - TOP, Vector3(px, (TOP + py) / 2.0, z), IRON_GREEN, 8, 0.016)
			cyl(0.036, 0.05, Vector3(px, TOP + 0.025, z), IRON_GREEN, 8)
			cyl(0.016, 0.04, Vector3(px, py - 0.03, z), "E6DCC2", 8, 0.036)
			for s in [-1.0, 1.0]:
				beam(Vector3(px, py - 0.14, z), Vector3(px, py - 0.02, z + s * 0.13), 0.007, IRON_GREEN, 4)
	start()
	for k in n:
		for j in 8:
			var t0 := j / 8.0
			var t1 := (j + 1) / 8.0
			var a := Vector3(lerpf(xa, xb, t0), lerpf(ya, yb, t0) + 0.02, zs[k] + 0.012)
			var b := Vector3(lerpf(xa, xb, t1) - 0.012, lerpf(ya, yb, t1) + 0.02, zs[k] + 0.012)
			quad(a, b - a, Vector3(0, 0, zs[k + 1] - zs[k] - 0.024), Vector3(0.13, 1, 0).normalized(), Color("59616B") if j < 4 else tint(Color(GLASS[(k + j) % 4]), 1.12))
	done().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# The valance: pointed white boards along the edge.
	start()
	var z := z0
	var i := 0
	while z < z1 - 0.02:
		var o := Vector3(xb + 0.004, yb - 0.075, z)
		var col := Color("EDE4CC") if i % 2 == 0 else Color("DDD2B6")
		quad(o + Vector3(0, 0.02, 0), Vector3(0, 0, 0.046), Vector3(0, 0.075, 0), Vector3.RIGHT, col)
		tri3(o + Vector3(0, 0.02, 0), o + Vector3(0, 0.02, 0.046), o + Vector3(0, -0.012, 0.023), Vector3.RIGHT, col)
		z += 0.05
		i += 1
	done()
	i = 0
	start()
	var x := xa
	while x < xb - 0.03:
		var t := (x - xa) / (xb - xa)
		var o := Vector3(x, lerpf(ya, yb, t) - 0.07, z1 + 0.012)
		var col := Color("EDE4CC") if i % 2 == 0 else Color("DDD2B6")
		quad(o + Vector3(0, 0.02, 0), Vector3(0.046, 0, 0), Vector3(0, 0.075, 0), Vector3.BACK, col)
		tri3(o + Vector3(0, 0.02, 0), o + Vector3(0.046, 0.02, 0), o + Vector3(0.023, -0.012, 0), Vector3.BACK, col)
		x += 0.05
		i += 1
	done()


func _wharf_goods() -> void:
	for q in [[-2.7, -1.75, 3, 2], [-2.75, -2.6, 2, 2], [-2.6, -3.6, 3, 3]]:
		for i in q[2]:
			for lv in q[3] - (i % 2):
				crate(Vector3(q[0] + i * 0.19, TOP + lv * 0.136, q[1] + rng.randf_range(-0.02, 0.02)), 0.17, rng.randf_range(-0.12, 0.12))
	for k in 5:
		barrel(Vector3(-1.95 - 0.12 * (k % 3), TOP, -2.3 - 0.13 * (k / 3)), 1.0)
	barrel(Vector3(-2.05, TOP + 0.14, -2.32), 0.95)
	barrel(Vector3(-1.82, TOP, -1.68), 1.05, true, 0.4)
	# Pottery packed in straw: open crates with blue and white ware.
	for q in [[-1.95, -1.35], [-2.2, -1.2], [-1.9, -3.5]]:
		var p := Vector3(q[0], TOP, q[1])
		crate(p, 0.19, 0.15)
		for k in 6:
			_bit(Vector3(0.05, 0.035, 0.05), p + Vector3(rng.randf_range(-0.06, 0.06), 0.165, rng.randf_range(-0.06, 0.06)), ["E9EDF0", "4A72A8", "E8D9A0"][k % 3])
	for k in 5:
		sph(Vector3(0.14, 0.07, 0.09), Vector3(-2.2 + 0.1 * (k % 2), TOP + 0.03 + 0.055 * (k / 2), -2.95), ["D9C9A0", "CDBB90"][k % 2], 8)
	# The wharf's crane, a crate over the boats.
	hand_crane(Vector3(-1.78, TOP, -0.95), Vector3(0.62, 0.92, -0.12), "crate")
	box(Vector3(0.3, 0.02, 0.2), Vector3(-2.75, TOP + 0.16, -0.85), "7A5A3A")
	for s in [-0.12, 0.12]:
		box(Vector3(0.02, 0.15, 0.17), Vector3(-2.75 + s, TOP + 0.08, -0.85), "5A4434")
	_cart(Vector3(-3.35, 0, -0.85), 2.9)


## The boat horses' stable, half doors open, hay in the loft.
func _stable() -> void:
	var fr := block(Vector3(-6.0, TOP, -2.9), 1.9, 0.8, 1, 0.5, 0.0, 6, 2, "fr", 0.34, [], 0.5, Vector2(0.12, 0.14), "7C4436")
	start()
	for k in 3:
		var o := Vector3(-6.75 + k * 0.62, TOP, -2.49)
		quad(o, Vector3(0.22, 0, 0), Vector3(0, 0.36, 0), Vector3.BACK, Color("C9B996"))
		quad(o + Vector3(0.02, 0.17, 0.003), Vector3(0.18, 0, 0), Vector3(0, 0.17, 0), Vector3.BACK, Color("26221F"))
		quad(o + Vector3(0.02, 0, 0.005), Vector3(0.18, 0, 0), Vector3(0, 0.17, 0), Vector3.BACK, Color("27507E"))
	done()
	for k in [0, 2]:
		sph(Vector3(0.06, 0.1, 0.1), Vector3(-6.64 + k * 0.62, TOP + 0.26, -2.46), ["6A4630", "B8B0A4"][k / 2], 8)
		beam(Vector3(-6.64 + k * 0.62, TOP + 0.27, -2.45), Vector3(-6.64 + k * 0.62, TOP + 0.21, -2.36), 0.024, ["6A4630", "B8B0A4"][k / 2], 6)
	horse(Vector3(-5.1, TOP, -1.7), 0.3, "B0A89C")
	box(Vector3(0.3, 0.2, 0.2), fr * Vector3(0, 0.75, 0.28), "6E4E34")
	for k in 5:
		box(Vector3(0.18, 0.11, 0.12), Vector3(-5.2 + 0.2 * (k % 3), TOP + 0.055 + 0.11 * (k / 3), -3.2), "D9BE72", rng.randf_range(-0.1, 0.1))
	terrace(Vector3(-8.6, TOP, -4.3), 0.0, 7, false)


# ---------------------------------------------------------------- the right bank

## The boatyard: a narrowboat's hull on the stocks, half planked, under an
## open shed; planks, a steam box, paint pots.
func _boatyard() -> void:
	var c := Vector3(3.15, TOP, -3.0)
	var l := 2.5
	# Stocks, then the hull at a slant to the water.
	var yaw := 0.32
	var b := Basis(Vector3.UP, yaw)
	for k in 6:
		box(Vector3(0.5, 0.07, 0.06), c + b * Vector3(0, 0.035, lerpf(-l / 2.0 + 0.25, l / 2.0 - 0.35, k / 5.0)), "7A5A3A", yaw)
	var xf := Transform3D(b, c + Vector3(0, 0.17, 0))
	hull(xf, l, 0.42, 0.2, "A87B4C", [[0.35, "B98A58"], [0.6, "9C7044"]], 0.8, 0.55, 0.06)
	deck_in(xf, l, 0.42, 0.06, "8A6540", 0.8, 0.55, 0.3)
	for k in 9:
		var z := lerpf(-0.9, 0.95, k / 8.0)
		for s in [-1.0, 1.0]:
			beam(xf * Vector3(s * 0.2, 0.0, z), xf * Vector3(s * 0.205, 0.31, z), 0.013, "C09A68", 4)
	for s in [-1.0, 1.0]:
		for z in [-0.6, 0.3]:
			beam(xf * Vector3(s * 0.2, 0.12, z), xf * Vector3(s * 0.42, -0.16, z), 0.012, "7A5A3A", 4)
	# The open shed over its stern: posts and a slate roof.
	var sc := Vector3(3.5, TOP, -4.1)
	for sx in [-0.75, 0.75]:
		for sz in [-0.6, 0.0, 0.6]:
			box(Vector3(0.05, 0.75, 0.05), sc + Vector3(sx, 0.375, sz), "5A4434")
	for s in [-1.0, 1.0]:
		m._box(Vector3(0.95, 0.03, 1.5), Transform3D(Basis(Vector3.BACK, -s * 0.45), sc + Vector3(s * 0.41, 0.93, 0)), ROOF)
	prism([Vector2(-0.78, 0), Vector2(0.78, 0), Vector2(0, 0.37)], 0.03, Transform3D(Basis(), sc + Vector3(0, 0.74, 0.62)), "86623A")
	name_band("J. TAYLOR  BOAT BUILDER", sc + Vector3(0, 0.83, 0.64), Vector3.BACK, 1.02, 34, 0.085, "27507E", "F2E6C4")
	# Shavings and offcuts about it.
	for k in 46:
		var sp := c + Vector3(rng.randf_range(-0.9, 0.9), 0.012, rng.randf_range(-1.2, 1.3))
		_bit(Vector3(0.05, 0.012, 0.02), sp, ["E2C592", "D2AE74", "EBD3A6"][k % 3], Basis(Vector3.UP, rng.randf() * TAU))
	for k in 7:
		box(Vector3(0.05, 0.03, rng.randf_range(0.12, 0.3)), c + Vector3(rng.randf_range(-0.85, 0.7), 0.02, rng.randf_range(-1.0, 1.35)), "B48A58", rng.randf() * TAU)
	# Planks stacked to season, the steam box, trestles with a plank.
	for lv in 5:
		for k in 4:
			box(Vector3(0.07, 0.022, 1.0), Vector3(4.5 + k * 0.08, TOP + 0.03 + lv * 0.04, -2.4), ["B48A58", "A57C4C", "C09A68"][(lv + k) % 3], 0.02 * lv)
		for s in [-0.35, 0.35]:
			box(Vector3(0.34, 0.016, 0.03), Vector3(4.62, TOP + 0.01 + lv * 0.04, -2.4 + s), "7A5A3A", 0.0, false)
	box(Vector3(0.13, 0.12, 1.1), Vector3(2.2, TOP + 0.24, -3.95), "86623A")
	for s in [-0.4, 0.4]:
		box(Vector3(0.1, 0.18, 0.06), Vector3(2.2, TOP + 0.09, -3.95 + s), "5A4434")
	cyl(0.1, 0.22, Vector3(2.2, TOP + 0.11, -4.7), "3A3F44", 8)
	cyl(0.025, 0.35, Vector3(2.2, TOP + 0.38, -4.75), IRON, 6)
	for k in 5:
		var t := float(k)
		_bit(Vector3.ONE * (0.06 + 0.03 * t), Vector3(2.2 + 0.03 * t, TOP + 0.6 + 0.08 * t, -4.78), ["D8D6D0", "E2E0DA"][k % 2])
	for s in [-0.25, 0.25]:
		for q in [-1.0, 1.0]:
			beam(Vector3(2.15 + s, TOP + 0.17, -2.45), Vector3(2.15 + s, TOP, -2.45 + q * 0.07), 0.01, "7A5A3A", 4)
	box(Vector3(0.9, 0.018, 0.09), Vector3(2.2, TOP + 0.18, -2.45), "C09A68", 0.04)
	for q in [["C8302A", 2.0], ["E8C860", 2.09], ["2E6E4E", 2.18]]:
		cyl(0.028, 0.05, Vector3(q[1], TOP + 0.025, -2.2), "8A8C8C", 8)
		cyl(0.024, 0.006, Vector3(q[1], TOP + 0.05, -2.2), q[0], 8)


## The toll house: eight-sided, whitewashed, its windows up and down the canal,
## the board of tolls by its door.
func _toll_house() -> void:
	var c := Vector3(2.35, TOP, -1.1)
	var r := 0.3
	var wh := 0.46
	m._cyl(r, wh, Transform3D(Basis(Vector3.UP, PI / 8.0), c + Vector3(0, wh / 2.0, 0)), "EAE2CE", 8)
	m._cyl(r + 0.012, 0.07, Transform3D(Basis(Vector3.UP, PI / 8.0), c + Vector3(0, 0.035, 0)), "34323A", 8)
	m._cyl(r + 0.06, 0.03, Transform3D(Basis(Vector3.UP, PI / 8.0), c + Vector3(0, wh + 0.01, 0)), "C2AE8A", 8)
	m._cyl(r + 0.07, 0.26, Transform3D(Basis(Vector3.UP, PI / 8.0), c + Vector3(0, wh + 0.15, 0)), ROOF, 8, 0.04)
	box(Vector3(0.09, 0.22, 0.09), c + Vector3(0.02, wh + 0.3, -0.02), "7E4437")
	for j in 2:
		cyl(0.016, 0.06, c + Vector3(0.02 + (j - 0.5) * 0.04, wh + 0.43, -0.02), "B5734E", 6)
	start()
	for k in 8:
		var a := k * PI / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		var al := Vector3.UP.cross(out)
		var ap := r * cos(PI / 8.0)
		if k == 0:
			var o := c + out * (ap + 0.004)
			quad(o - al * 0.06, al * 0.12, Vector3(0, 0.3, 0), out, Color("C9B996"))
			quad(o - al * 0.045 + out * 0.003, al * 0.09, Vector3(0, 0.27, 0), out, Color("27507E"))
			quad(o - al * 0.03 + out * 0.005 + Vector3(0, 0.15, 0), al * 0.06, Vector3(0, 0.09, 0), out, Color(LIT))
		else:
			_sash(c + out * (ap + 0.003) + Vector3(0, 0.25, 0), al, out, Vector2(0.11, 0.17))
	done()
	var bp := Vector3(2.85, TOP, -0.6)
	for s in [-0.13, 0.13]:
		cyl(0.01, 0.42, bp + Vector3(s, 0.21, 0), "EAE2CE", 5)
	box(Vector3(0.32, 0.22, 0.014), bp + Vector3(0, 0.34, 0.004), "1E2326")
	label("CANAL TOLLS", bp + Vector3(0, 0.42, 0.013), Vector3.BACK, 26, Color("F2E6C4"))
	label("Coal 1d  Lime 1/2d", bp + Vector3(0, 0.36, 0.013), Vector3.BACK, 18, Color("F2E6C4"))
	label("Pots 2d  Horse 1d", bp + Vector3(0, 0.305, 0.013), Vector3.BACK, 18, Color("F2E6C4"))
	# Its scrap of garden: a picket fence, hollyhocks.
	for k in 9:
		box(Vector3(0.022, 0.13, 0.008), Vector3(2.75 + k * 0.05, TOP + 0.065, -1.45), "F2EDE0", 0.0, false)
	for k in 7:
		var p := Vector3(2.78 + k * 0.06, TOP, -1.38 + rng.randf() * 0.05)
		beam(p, p + Vector3(0, 0.2 + 0.05 * (k % 3), 0), 0.006, "5E7A3C", 4)
		for j in 3:
			_bit(Vector3.ONE * 0.034, p + Vector3(0.01, 0.1 + j * 0.05, 0.01), ["D8586A", "F0E0E4", "E8C860"][k % 3])


## Lime kilns in a stone bank, their draw arches glowing.
func _lime_kilns() -> void:
	var c := Vector3(5.6, TOP, -4.6)
	box(Vector3(2.3, 0.85, 1.1), c + Vector3(0, 0.425, 0), "A99D85")
	start()
	bricks(c + Vector3(-1.15, 0, 0.554), Vector3.RIGHT, Vector3.BACK, 2.3, 0.85, 1.0, Vector2(0.16, 0.085), SANDSTONE, "8A7E68")
	bricks(c + Vector3(-1.154, 0, -0.55), Vector3.BACK, Vector3.LEFT, 1.1, 0.85, 1.0, Vector2(0.16, 0.085), SANDSTONE, "8A7E68")
	for k in 3:
		arch_hole(c + Vector3(-0.72 + k * 0.72, 0, 0.556), 0.4, 0.5, Vector3.BACK)
		quad(c + Vector3(-0.82 + k * 0.72, 0.0, 0.572), Vector3(0.2, 0, 0), Vector3(0, 0.12, 0), Vector3.BACK, Color("F08A3A"))
		quad(c + Vector3(-0.77 + k * 0.72, 0.0, 0.575), Vector3(0.1, 0, 0), Vector3(0, 0.07, 0), Vector3.BACK, Color("FBD06A"))
	done()
	box(Vector3(2.4, 0.05, 1.2), c + Vector3(0, 0.87, 0), "BDB29A")
	for k in 3:
		cyl(0.2, 0.1, c + Vector3(-0.72 + k * 0.72, 0.93, 0), "7E4437", 10)
		cyl(0.15, 0.02, c + Vector3(-0.72 + k * 0.72, 0.98, 0), "3A3430", 10)
		for j in 5:
			var t := float(j)
			_bit(Vector3(1.3, 0.9, 1.1) * (0.12 + 0.06 * t), c + Vector3(-0.72 + k * 0.72 + 0.05 * t * t * 0.4, 1.05 + 0.13 * t, -0.02 * t * t), ["B8B4AC", "C2BEB4", "CBC6BA", "D2CCBE", "D8D1C2"][j])
	for q in [[4.6, -3.7], [5.2, -3.6], [6.1, -3.75]]:
		m._cyl(0.2, 0.17, Transform3D(Basis(), Vector3(q[0], TOP + 0.08, q[1])), "E6E1D2", 8, 0.03)


func _right_back() -> void:
	terrace(Vector3(4.6, TOP, -1.9), 0.0, 8)
	stack(Vector3(7.4, TOP, -5.4), 3.0, 0.17)
	gasholder(Vector3(8.0, TOP, -3.4))
	for k in 2:
		tub(Vector3(4.25, TOP, -3.35 + k * 0.34), k == 0)


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	# Lock gates waiting to be hung: black and white oak, and their irons.
	for q in [[-2.7, 1.15, 0.05, 0.0], [-2.7, 1.3, 0.02, 0.012]]:
		for k in 6:
			box(Vector3(0.95, 0.08, 0.035), Vector3(q[0], TOP + 0.05 + k * 0.083, q[1]), ["4A4036", "524638"][k % 2], q[2])
		for s in [-0.44, 0.0, 0.44]:
			box(Vector3(0.06, 0.54, 0.05), Vector3(q[0] + s, TOP + 0.27, q[1]), "3A322A", q[2])
		box(Vector3(1.35, 0.06, 0.07), Vector3(q[0] + 0.15, TOP + 0.55, q[1]), "2A2826", q[2])
		box(Vector3(0.2, 0.064, 0.074), Vector3(q[0] + 0.76, TOP + 0.55, q[1]), "F2EDE0", q[2])
	for y in 3:
		cyl(0.09 - 0.006 * y, 0.022, Vector3(-1.75, TOP + 0.012 + y * 0.022, 0.9), ["C9B27E", "B89F6A", "C9B27E"][y], 10)
	for k in 5:
		crate(Vector3(-2.0 - 0.19 * (k % 3), TOP + 0.136 * (k / 3), 2.1), 0.17, rng.randf_range(-0.1, 0.1))
	for k in 4:
		barrel(Vector3(-1.75 - 0.12 * (k % 2), TOP, 1.5 + 0.12 * (k / 2)), 1.0)
	gas_lamp(Vector3(-3.35, TOP, 0.68))
	gull(Vector3(-2.7, TOP + 0.58, 1.15), 0.6)


func _front_right() -> void:
	coal_heap(Vector3(2.75, TOP, 1.5), 0.75)
	gas_lamp(Vector3(2.35, TOP, 0.68))
	# Sandstone blocks landed for the masons, a boat's anchor and a spare rudder.
	for q in [[1.85, 0.95, 0.0], [2.05, 1.25, 0.0], [1.95, 1.1, 0.13]]:
		box(Vector3(0.26, 0.13, 0.18), Vector3(q[0], TOP + 0.065 + q[2], q[1]), SANDSTONE[int(q[0] * 10.0) % 4], q[1])
	beam(Vector3(1.85, TOP + 0.02, 1.95), Vector3(2.15, TOP + 0.05, 2.05), 0.013, IRON, 5)
	beam(Vector3(1.85, TOP + 0.02, 1.85), Vector3(1.83, TOP + 0.02, 2.05), 0.013, IRON, 5)
	horse(Vector3(3.6, TOP, 0.95), 2.7, "5E3E2A")
	_cart(Vector3(4.1, 0, 0.8), 2.7)


func _people() -> void:
	for w in [[-2.05, -0.72, 1.2, "4A4038", false, false], [-2.35, -1.55, -1.0, "5C4A3A", false, true], [-1.8, -2.75, 1.5, "3C4238", false, false], [-2.2, -3.2, 0.4, "6E3B36", true, false],
			[2.5, -2.75, 1.2, "5C4A3A", false, false], [2.75, -3.45, 2.0, "4A4038", false, false], [2.05, -0.72, -0.5, "3F4A5C", false, false], [3.25, -0.65, -0.4, "7A4A52", true, false],
			[5.2, -3.6, 0.2, "8A8074", false, true], [-3.3, -0.62, 1.4, "5C4A3A", false, false], [2.3, 1.75, 2.4, "3C4238", false, false], [-2.2, 1.7, 0.6, "4A4038", false, true]]:
		worker(Vector3(w[0], TOP, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(-1.75, TOP, -0.62), 0.5)
	for p in [[2.0, 0.6], [2.1, 0.66], [-2.2, 0.75], [-2.3, 0.82], [-2.9, -0.6]]:
		pigeon(Vector3(p[0], TOP, p[1]))
