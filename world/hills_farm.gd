## Wide river, the third place: a farm on the river. Upstream of the bridge the
## left bank comes down to a low water meadow, and the farm stands on it, in
## view behind the bridge: a red-brick farmhouse, a big black timber barn with
## its threshing doors open, an open hay barn full of bales, a tractor in the
## yard, hens, pigs, horses, a washing line and a windpump whose fan turns
## during a test. A farm lane comes down from the road through a gate.
## Weeping willows by the water, a rowing boat at the landing. On the
## high right bank: beehives, an egg stall by the road, a tractor ploughing with
## gulls behind it, a scarecrow. On the hills: yellow rapeseed, ploughed and
## green fields, an oast house; a hot-air balloon over the valley. A spring
## morning: the sun low from the left (the scenario's `light`).
## Built as the Mill river's valley is (world/hills_mill.gd), whose helpers
## (fields, hedges, cows' and swans' shapes) it shares.
extends "res://world/hills_mill.gd"

const BRICK := "A8553E"
const BRICK_DARK := "8E4632"
const ROOF_SLATE := "4E5862"
const TILE := "B5583A"
const BARN_ROOF := "5F6B72"     # grey, so red bridges stand out against it
const TAR := "34302C"           # the barn's tarred weatherboard
const TAR_LINE := "26231F"
const BALE := ["E2C46A", "D6B65A", "EBCF7A"]
const WILLOW := ["9CC26A", "8DB85C", "A6CC72"]
const GRAVEL := Color("C9B99A")
const F_GRASS_A := Color("7CC55A")
const F_GRASS_B := Color("68B24C")
const F_MEADOW := Color("A2D66E")
const BUTTERCUP := Color("DCDD5C")
## Fields on the hills: rapeseed, young wheat, ploughed earth, hay, barley
## ("": grass).
const F_FIELDS := ["", "E3C21E", "8FC45A", "92694A", "", "B7D46E", "E3C21E", "C9D98A", "7E5A40"]
const F_ANGLE := -0.22
const F_SIZE := Vector2(1.9, 1.45)

## The farm lane, from the road down to the yard.
const LANE := [Vector2(-4.75, -0.6), Vector2(-4.5, -1.35), Vector2(-4.05, -2.2), Vector2(-3.75, -2.85)]
const YARD := Vector2(-3.55, -4.0)
const YARD_R := Vector2(0.95, 0.45)
const HOUSE := Vector2(-3.85, -3.25)
const BARN := Vector2(-2.95, -4.9)
const HAY := Vector2(-4.85, -4.65)
const PUMP := Vector2(-2.3, -2.9)
const PIGS := Vector2(-5.15, -3.3)
const PADDOCK := Rect2(-6.9, -6.4, 1.3, 1.0)
## Places scenery keeps out of: [x, z, radius].
const F_ZONES := [
	[-3.85, -3.25, 0.75],            # the farmhouse
	[-2.95, -4.9, 1.0],              # the barn
	[-4.85, -4.65, 0.72],            # the hay barn
	[-3.55, -4.0, 0.7],              # the yard
	[-2.3, -2.9, 0.4],               # the windpump
	[-5.15, -3.3, 0.5],              # the pigs
	[-5.6, -4.0, 0.4],               # the silage bales
	[-4.6, -2.9, 0.45],              # the washing line
	[2.95, -0.85, 0.32],             # the egg stall
	[3.2, -1.75, 0.45],              # the beehives
	[5.0, -3.5, 0.75],               # the plough
	[4.1, -4.5, 0.25],               # the scarecrow
	[3.2, -9.2, 0.9],                # the oast house
	[2.5, 1.0, 0.25],                # the lifebuoy
]

var meadow_y := 0.0


func build() -> void:
	m.flat_shapes = true
	rng.seed = 57
	noise.seed = 29
	noise.frequency = 0.25
	meadow_y = water_y + 0.17
	fence_rails = false
	signpost_labels = ["Long Acre", "Market"]
	_terrain()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_fences()
	_lane_end()
	_farmhouse()
	_barn()
	_hay_barn()
	_yard()
	_windpump()
	_pigs()
	_paddock()
	_willows()
	_right_bank()
	_oast()
	_balloon()
	_hedges()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()


func water_args() -> Array:
	var a := super.water_args()
	a[2] = Color("4CAEC8")
	return a


# ---------------------------------------------------------------- ground

## How much of the low meadow there is at (xs, z), in river coordinates: on
## the left bank, from a little upstream of the road.
func _low(xs: float, z: float) -> float:
	if xs > 0.0:
		return 0.0
	return smoothstep(-1.0, -2.5, z)


## The left bank upstream: down from the road to a meadow just above the
## water, which a grass bank meets; further out the hills rise again.
func _h_open(xs: float, z: float) -> float:
	var base := super._h_open(xs, z)
	var l := _low(xs, z)
	if l <= 0.0:
		return base
	var x := across(xs, z)
	var low: float
	if x < half:
		low = lerpf(bed_y, meadow_y, smoothstep(half - 0.85, half - 0.2, x))
	else:
		var n := noise.get_noise_2d(xs * 0.7 + 20.0, z * 0.7)
		low = lerpf(meadow_y + 0.04 * n + 0.03 * (x - half), _ground(xs, z), smoothstep(half + 3.4, half + 6.2, x))
	return lerpf(base, low, l)


func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := F_GRASS_A.lerp(F_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(F_MEADOW, smoothstep(0.15, 0.4, n3))
	var back := _field_mask(xs, z)
	if back > 0.0:
		var f := _field(wx, z)
		if f != "":
			g = g.lerp(Color(f), back)
	# Buttercups in the water meadow.
	var meadow := _low(xs, z) * smoothstep(half + 0.3, half + 0.6, across(xs, z))
	if meadow > 0.0:
		var n4 := noise.get_noise_2d(wx * 5.0 + 11.0, z * 5.0)
		g = g.lerp(BUTTERCUP, meadow * smoothstep(0.2, 0.42, n4) * 0.65)
	# The lane and the yard: gravel.
	var p := Vector2(wx, z)
	var lane := 1.0 - smoothstep(0.1, 0.17, _lane_dist(p))
	var q := (p - YARD) / YARD_R
	var yard := 1.0 - smoothstep(0.85, 1.1, q.length())
	g = g.lerp(GRAVEL, maxf(lane, yard))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := PEBBLE.lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _lane_dist(p: Vector2) -> float:
	var best := INF
	for i in LANE.size() - 1:
		var a: Vector2 = LANE[i]
		var b: Vector2 = LANE[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best


## Fields on the hills at the back, on both sides, but not on the meadow.
func _field_mask(xs: float, z: float) -> float:
	var x := across(xs, z)
	var m0 := smoothstep(-2.6, -3.6, z) * smoothstep(half + 0.9, half + 1.6, x)
	return m0 * (1.0 - _low(xs, z) * (1.0 - smoothstep(half + 4.2, half + 5.2, x)))


func _field_uv(xs: float, z: float) -> Vector2:
	var c := cos(F_ANGLE)
	var s := sin(F_ANGLE)
	return Vector2((xs * c + z * s) / F_SIZE.x, (-xs * s + z * c) / F_SIZE.y)


func _from_field_uv(uv: Vector2) -> Vector2:
	var c := cos(F_ANGLE)
	var s := sin(F_ANGLE)
	var u := uv.x * F_SIZE.x
	var v := uv.y * F_SIZE.y
	return Vector2(u * c - v * s, u * s + v * c)


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return F_FIELDS[_cell_hash(floori(uv.x) + 3, floori(uv.y) - 5) % F_FIELDS.size()]


# ---------------------------------------------------------------- road

## Post-and-rail fences behind the road, with a five-bar gate on the left
## where the farm lane comes down; the gate stands open.
func _fences() -> void:
	for side in [-1.0, 1.0]:
		var fx := 2.9
		var prev := Vector3.ZERO
		while fx < 8.9:
			var x: float = side * fx
			var gap: bool = side < 0.0 and absf(x - LANE[0].x) < 0.3
			if gap:
				prev = Vector3.ZERO
				fx += 0.15
				continue
			var p := g(x, -0.58)
			box(Vector3(0.03, 0.18, 0.03), p + Vector3(0, 0.09, 0), "8B6A48")
			if prev != Vector3.ZERO:
				for y in [0.07, 0.14]:
					beam(prev + Vector3(0, y, 0), p + Vector3(0, y, 0), 0.009, "A07D58")
			prev = p
			fx += 0.45
	# The gate, swung open into the field.
	var hinge := g(LANE[0].x + 0.28, -0.58)
	box(Vector3(0.04, 0.2, 0.04), hinge + Vector3(0, 0.1, 0), "7A5A3E")
	box(Vector3(0.04, 0.2, 0.04), g(LANE[0].x - 0.28, -0.58) + Vector3(0, 0.1, 0), "7A5A3E")
	var r := Basis(Vector3.UP, 1.25)
	for k in 5:
		var y := 0.035 + k * 0.032
		m._box(Vector3(0.5, 0.012, 0.012), Transform3D(r, hinge + r * Vector3(-0.26, y, 0)), "E8E2D2", true, false)
	m._box(Vector3(0.012, 0.17, 0.012), Transform3D(r, hinge + r * Vector3(-0.5, 0.1, 0)), "E8E2D2", true, false)
	m._box(Vector3(0.012, 0.17, 0.012), Transform3D(r, hinge + r * Vector3(-0.02, 0.1, 0)), "E8E2D2", true, false)
	m._box(Vector3(0.52, 0.012, 0.012), Transform3D(r * Basis(Vector3.BACK, 0.29), hinge + r * Vector3(-0.26, 0.1, 0)), "E8E2D2", true, false)


## At the top of the lane: the farm's name board and a milk churn stand.
func _lane_end() -> void:
	var sb := g(LANE[0].x + 0.42, -0.72)
	for dx in [-0.1, 0.1]:
		box(Vector3(0.02, 0.24, 0.02), sb + Vector3(dx, 0.12, 0), "7A5A3E")
	box(Vector3(0.3, 0.1, 0.014), sb + Vector3(0, 0.2, 0.012), "2F5A3A")
	label("LONG ACRE FARM", sb + Vector3(0, 0.2, 0.021), Vector3.BACK, 16, Color("F4EBD0"))
	var cs := g(LANE[0].x - 0.45, -0.75)
	box(Vector3(0.3, 0.025, 0.16), cs + Vector3(0, 0.12, 0), "A07D58")
	for dx in [-0.12, 0.12]:
		for dz in [-0.06, 0.06]:
			box(Vector3(0.02, 0.12, 0.02), cs + Vector3(dx, 0.06, dz), "7A5A3E", 0.0, false)
	for k in 3:
		var c := cs + Vector3(-0.09 + k * 0.09, 0.13, 0.0)
		cyl(0.032, 0.09, c + Vector3(0, 0.045, 0), "C9CED2", 10, 0.026)
		cyl(0.02, 0.03, c + Vector3(0, 0.1, 0), "B4BBC0", 8)


# ---------------------------------------------------------------- farm

## The farmhouse: red brick, two storeys, a slate roof with a chimney at
## each end, sash windows, a door with a fanlight under a little porch, a
## climbing rose. It faces the bridge.
func _farmhouse() -> void:
	var yaw := 0.08
	var w := 1.0
	var d := 0.62
	var fr := gable(HOUSE, w, d, 0.54, 0.3, yaw, BRICK, ROOF_SLATE, "8E8A80")
	var front := Vector3(0, 0, 1)
	var fz := d / 2.0
	# A band of darker brick between the floors, and white eaves.
	box(Vector3(w + 0.012, 0.02, d + 0.012), fr * Vector3(0, 0.29, 0), BRICK_DARK, yaw)
	box(Vector3(w + 0.04, 0.025, d + 0.04), fr * Vector3(0, 0.535, 0), "F4F1E8", yaw, false)
	for wx in [-0.3, 0.3]:
		window(fr, Vector3(wx, 0.15, fz), front, Vector2(0.12, 0.15))
		window(fr, Vector3(wx, 0.41, fz), front, Vector2(0.12, 0.13))
	window(fr, Vector3(0.0, 0.41, fz), front, Vector2(0.1, 0.12))
	for wz in [-0.12, 0.12]:
		window(fr, Vector3(w / 2.0, 0.41, wz), Vector3(1, 0, 0), Vector2(0.1, 0.12))
	window(fr, Vector3(w / 2.0, 0.15, 0.0), Vector3(1, 0, 0), Vector2(0.12, 0.14))
	# The door, its fanlight, the porch roof on brackets.
	box(Vector3(0.15, 0.27, 0.014), fr * Vector3(0, 0.135, fz + 0.005), "F4F1E8", yaw, false)
	box(Vector3(0.11, 0.22, 0.016), fr * Vector3(0, 0.11, fz + 0.008), "2F5A3A", yaw, false)
	box(Vector3(0.11, 0.035, 0.016), fr * Vector3(0, 0.245, fz + 0.008), "86B4CF", yaw, false)
	sph(Vector3.ONE * 0.012, fr * Vector3(0.035, 0.11, fz + 0.018), "E2C46A", 6)
	m._box(Vector3(0.26, 0.02, 0.12), Transform3D(fr.basis * Basis(Vector3.RIGHT, 0.3), fr * Vector3(0, 0.3, fz + 0.055)), ROOF_SLATE)
	box(Vector3(0.22, 0.025, 0.08), fr * Vector3(0, -0.005, fz + 0.045), "B8AFA3", yaw)
	# A climbing rose up the wall beside the door.
	for k in 9:
		var at := Vector3(rng.randf_range(-0.16, -0.1), rng.randf_range(0.03, 0.3), fz + 0.015)
		sph(Vector3.ONE * rng.randf_range(0.025, 0.04), fr * at, "4F8A3A" if k % 3 else "E06A8A", 6)
	# Chimneys on the gable ends.
	for cx in [-w / 2.0 + 0.06, w / 2.0 - 0.06]:
		box(Vector3(0.12, 0.4, 0.16), fr * Vector3(cx, 0.78, 0.0), BRICK_DARK, yaw)
		box(Vector3(0.14, 0.025, 0.18), fr * Vector3(cx, 0.98, 0.0), "7A3E2C", yaw)
		for pz in [-0.04, 0.04]:
			cyl(0.016, 0.05, fr * Vector3(cx, 1.01, pz), "B5653F", 6)
	# A bench by the door, and a dog asleep on the step.
	box(Vector3(0.22, 0.02, 0.06), fr * Vector3(0.18, 0.06, fz + 0.06), "8B6A48", yaw)
	for bx in [0.09, 0.27]:
		box(Vector3(0.02, 0.06, 0.05), fr * Vector3(bx, 0.03, fz + 0.06), "6E4A2E", yaw, false)
	var dog := fr * Vector3(-0.12, 0.0, fz + 0.1)
	sph(Vector3(0.07, 0.035, 0.04), dog + Vector3(0, 0.03, 0), "2E2A28", 8, fr.basis)
	sph(Vector3(0.03, 0.026, 0.028), dog + fr.basis * Vector3(0.06, 0.035, 0.01), "F4F1E8", 6, fr.basis)
	# The washing line beside the house.
	var a := g(-4.85, -2.9)
	var b := g(-4.3, -2.95)
	for p in [a, b]:
		cyl(0.01, 0.34, p + Vector3(0, 0.17, 0), "8B6A48", 6)
	var ta := a + Vector3(0, 0.32, 0)
	var tb := b + Vector3(0, 0.32, 0)
	beam(ta, tb, 0.0025, "E8E8E8", 3)
	var cols := ["F4F1E8", "4E7BB5", "E05A5A", "F2C230", "F4F1E8", "7AB86A"]
	for k in cols.size():
		var t := (k + 0.7) / (cols.size() + 0.4)
		var at := ta.lerp(tb, t) - Vector3(0, 0.04 + 0.03 * sin(t * PI) * 0.4, 0)
		var size := Vector3(0.06, 0.07 if k % 2 else 0.1, 0.006)
		var dir := (tb - ta).normalized()
		box(size, at, cols[k], -atan2(dir.z, dir.x), false)


## The big barn: tarred black weatherboard on a brick plinth, a steep tiled
## roof, tall threshing doors open on the front with hay inside, a weather
## vane on the ridge, owl holes in the gables.
func _barn() -> void:
	var yaw := 0.05
	var w := 1.65
	var d := 0.84
	var wall_h := 0.5
	var pitch := 0.5
	var fr := gable(BARN, w, d, wall_h, pitch, yaw, TAR, BARN_ROOF, BRICK)
	var fz := d / 2.0
	box(Vector3(w + 0.02, 0.09, d + 0.02), fr * Vector3(0, 0.045, 0), BRICK, yaw)
	# Weatherboard lines on the front and the ends.
	var y := 0.13
	while y < wall_h - 0.01:
		box(Vector3(w + 0.008, 0.006, 0.008), fr * Vector3(0, y, fz + 0.002), TAR_LINE, yaw, false)
		for ex in [-w / 2.0, w / 2.0]:
			box(Vector3(0.008, 0.006, d + 0.008), fr * Vector3(ex, y, 0), TAR_LINE, yaw, false)
		y += 0.065
	# The threshing doors: the dark way in, the leaves open back against the
	# wall, hay and a cart wheel inside.
	var dw := 0.44
	var dh := 0.46
	box(Vector3(dw, dh, 0.014), fr * Vector3(0, dh / 2.0 + 0.02, fz + 0.004), "1C1A18", yaw, false)
	box(Vector3(dw + 0.04, 0.03, 0.02), fr * Vector3(0, dh + 0.035, fz + 0.008), "4A3B2E", yaw)
	for sg in [-1.0, 1.0]:
		var leaf := fr * Vector3(sg * (dw / 2.0 + 0.11), dh / 2.0 + 0.02, fz + 0.012)
		box(Vector3(0.22, dh, 0.014), leaf, "3E3833", yaw)
		beam(leaf + fr.basis * Vector3(-0.1, -dh / 2.0 + 0.03, 0.01), leaf + fr.basis * Vector3(0.1, dh / 2.0 - 0.03, 0.01), 0.008, "4A3B2E", 4)
	box(Vector3(dw - 0.08, 0.12, 0.03), fr * Vector3(-0.03, 0.08, fz + 0.02), BALE[0], yaw, false)
	box(Vector3(0.16, 0.08, 0.03), fr * Vector3(0.08, 0.18, fz + 0.022), BALE[1], yaw, false)
	# Small doors and a window.
	box(Vector3(0.13, 0.24, 0.012), fr * Vector3(-0.58, 0.14, fz + 0.004), "4A3B2E", yaw, false)
	window(fr, Vector3(0.55, 0.3, fz), Vector3(0, 0, 1), Vector2(0.1, 0.08))
	# Owl holes in the gable ends.
	for ex in [-w / 2.0 - 0.004, w / 2.0 + 0.004]:
		cyl(0.03, 0.008, fr * Vector3(ex, wall_h + 0.24, 0), "1C1A18", 10, -1.0, fr.basis * Basis(Vector3.BACK, PI / 2.0))
	# The weather vane: a cockerel over the arrows.
	var top := fr * Vector3(0.3, wall_h + pitch + 0.03, 0)
	cyl(0.006, 0.26, top + Vector3(0, 0.13, 0), "2E2A28", 4)
	box(Vector3(0.16, 0.005, 0.005), top + Vector3(0, 0.16, 0), "2E2A28", 0.4, false)
	box(Vector3(0.005, 0.005, 0.12), top + Vector3(0, 0.16, 0), "2E2A28", 0.4, false)
	prism([Vector2(-0.05, 0), Vector2(0.04, 0), Vector2(0.05, 0.04), Vector2(0.02, 0.07), Vector2(-0.04, 0.05)], 0.006,
		Transform3D(Basis(Vector3.UP, 0.4), top + Vector3(0, 0.22, 0)), "2E2A28", false)


## The open hay barn: posts and a curved roof over stacked bales.
func _hay_barn() -> void:
	var yaw := -0.12
	var p0 := g(HAY.x, HAY.y)
	var fr := Transform3D(Basis(Vector3.UP, yaw), p0 - Vector3(0, 0.02, 0))
	var w := 1.0
	var d := 0.7
	var ph := 0.6
	for px in [-w / 2.0, 0.0, w / 2.0]:
		for pz in [-d / 2.0, d / 2.0]:
			box(Vector3(0.03, ph, 0.03), fr * Vector3(px, ph / 2.0, pz), "5E6468", yaw)
	var r := 0.42
	var y0 := ph - r * cos(1.0)
	for k in 6:
		var a := lerpf(-1.0, 1.0, (k + 0.5) / 6.0)
		var chord := 2.0 * r * sin(1.0 / 6.0) + 0.01
		m._box(Vector3(w + 0.08, 0.014, chord), Transform3D(fr.basis * Basis(Vector3.RIGHT, a),
			fr * Vector3(0, y0 + r * cos(a), r * sin(a))), "5E7A5A")
	# The stack of bales, one row short at the front top.
	for j in 3:
		for i in 5:
			for k in 3:
				if j == 2 and k == 2:
					continue
				box(Vector3(0.18, 0.11, 0.2), fr * Vector3(-0.38 + i * 0.19, 0.055 + j * 0.115, -0.22 + k * 0.215),
					BALE[(i + j + k) % 3], yaw, j == 0)
	# Wrapped silage bales stacked beside it.
	var sb := g(-5.6, -4.0)
	for b in [[-0.13, 0.0, 0.11], [0.13, 0.0, 0.11], [0.0, 0.2, 0.11]]:
		cyl(0.1, 0.17, sb + Vector3(b[0], b[2] + b[1], 0), "2A2C2E", 12, -1.0, Basis(Vector3.RIGHT, PI / 2.0))


## The yard: a tractor with a trailer of bales, a hen house and hens, a
## water trough.
func _yard() -> void:
	_tractor(Vector3(-3.45, 0, -4.05), 2.6, "C8302A")
	# The trailer behind it.
	var tp := g(-3.95, -3.85)
	var tr := Basis(Vector3.UP, 2.6)
	m._box(Vector3(0.42, 0.03, 0.24), Transform3D(tr, tp + Vector3(0, 0.12, 0)), "8B6A48")
	for dz in [-0.13, 0.13]:
		cyl(0.06, 0.03, tp + tr * Vector3(0, 0.06, dz), "2E2A28", 10, -1.0, tr * Basis(Vector3.RIGHT, PI / 2.0))
	beam(tp + tr * Vector3(0.21, 0.1, 0), tp + tr * Vector3(0.36, 0.08, 0), 0.01, "3A3F44", 4)
	for i in 3:
		for k in 2:
			m._box(Vector3(0.12, 0.08, 0.1), Transform3D(tr, tp + tr * Vector3(-0.13 + i * 0.13, 0.18, -0.055 + k * 0.11)), BALE[(i + k) % 3])
	m._box(Vector3(0.12, 0.08, 0.1), Transform3D(tr, tp + tr * Vector3(-0.065, 0.26, 0.0)), BALE[2])
	# The hen house on legs, and its hens.
	var hh := g(-2.55, -3.55)
	var hr := 0.5
	box(Vector3(0.24, 0.13, 0.18), hh + Vector3(0, 0.15, 0), "C9A46A", hr)
	for dx in [-0.1, 0.1]:
		for dz in [-0.07, 0.07]:
			box(Vector3(0.015, 0.09, 0.015), hh + Basis(Vector3.UP, hr) * Vector3(dx, 0.045, dz), "7A5A3E", hr, false)
	prism([Vector2(-0.11, 0), Vector2(0.11, 0), Vector2(0, 0.08)], 0.28,
		Transform3D(Basis(Vector3.UP, hr + PI / 2.0), hh + Vector3(0, 0.215, 0)), "5E6468")
	beam(hh + Basis(Vector3.UP, hr) * Vector3(0, 0.1, 0.09), g(-2.5, -3.35) + Vector3(0, 0.005, 0), 0.02, "A07D58", 4)
	for k in 9:
		var at := g(rng.randf_range(-3.2, -2.45), rng.randf_range(-3.7, -3.25))
		_hen(at, rng.randf() * TAU, k % 3 == 0)
	# A stone trough.
	var tg := g(-4.2, -4.25)
	box(Vector3(0.26, 0.07, 0.1), tg + Vector3(0, 0.035, 0), "A8A49B", 0.3)
	box(Vector3(0.22, 0.005, 0.07), tg + Vector3(0, 0.068, 0), "6FA8C0", 0.3, false)


func _hen(p: Vector3, yaw: float, brown: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	var col := "B5652E" if brown else "F4F1E8"
	_bit(Vector3(0.06, 0.045, 0.04), p + Vector3(0, 0.035, 0), col, r)
	_bit(Vector3(0.028, 0.03, 0.025), p + r * Vector3(0.03, 0.065, 0), col, r)
	_bit(Vector3(0.012, 0.014, 0.008), p + r * Vector3(0.032, 0.085, 0), "D2382C", r)
	_bit(Vector3(0.03, 0.03, 0.02), p + r * Vector3(-0.035, 0.06, 0), "6E4A2E" if brown else "D8D4CA", r)


## A small old tractor: bonnet, big back wheels, a cab frame with a roof.
func _tractor(at: Vector3, yaw: float, col: String) -> void:
	var p := g(at.x, at.z)
	var r := Basis(Vector3.UP, yaw)
	m._box(Vector3(0.24, 0.08, 0.09), Transform3D(r, p + r * Vector3(0.06, 0.13, 0)), col)
	m._box(Vector3(0.1, 0.06, 0.13), Transform3D(r, p + r * Vector3(-0.08, 0.13, 0)), col)
	m._box(Vector3(0.04, 0.05, 0.08), Transform3D(r, p + r * Vector3(0.18, 0.13, 0)), "3A3F44")
	cyl(0.008, 0.09, p + r * Vector3(0.1, 0.21, 0.03), "3A3F44", 4)
	for dz in [-0.08, 0.08]:
		cyl(0.085, 0.045, p + r * Vector3(-0.08, 0.085, dz), "2E2A28", 12, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.04, 0.05, p + r * Vector3(-0.08, 0.085, dz), "E2C46A", 8, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.045, 0.03, p + r * Vector3(0.14, 0.045, dz * 0.75), "2E2A28", 10, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
	for dx in [-0.14, -0.02]:
		for dz in [-0.06, 0.06]:
			m._box(Vector3(0.01, 0.17, 0.01), Transform3D(r, p + r * Vector3(dx, 0.245, dz)), "3A3F44", true, false)
	m._box(Vector3(0.15, 0.012, 0.15), Transform3D(r, p + r * Vector3(-0.08, 0.335, 0)), col)
	m._box(Vector3(0.035, 0.05, 0.035), Transform3D(r, p + r * Vector3(-0.11, 0.18, 0)), "3A3F44", true, false)


## The windpump by the water: a lattice tower, its fan facing the valley,
## the tail vane behind; the fan turns during a test (LevelView "spin").
func _windpump() -> void:
	var p := g(PUMP.x, PUMP.y) - Vector3(0, 0.02, 0)
	var top_h := 0.78
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			beam(p + Vector3(cx * 0.1, 0, cz * 0.1), p + Vector3(cx * 0.025, top_h, cz * 0.025), 0.007, "8A9196", 4)
	for k in 4:
		var y := 0.2 + k * 0.25
		var s := lerpf(0.1, 0.025, y / top_h)
		for sg in [-1.0, 1.0]:
			beam(p + Vector3(-s, y, sg * s), p + Vector3(s, y + 0.12, sg * s), 0.0035, "8A9196", 3)
			beam(p + Vector3(sg * s, y, -s), p + Vector3(sg * s, y + 0.12, s), 0.0035, "8A9196", 3)
	var face := Vector3(0.35, 0, 1).normalized()
	var c := p + Vector3(0, top_h + 0.03, 0) + face * 0.05
	box(Vector3(0.05, 0.05, 0.08), p + Vector3(0, top_h + 0.03, 0), "6E7478", atan2(face.x, face.z))
	m._box(Vector3(0.008, 0.09, 0.15), Transform3D(upright_basis(face), p + Vector3(0, top_h + 0.06, 0) - face * 0.18), "C8302A")
	beam(p + Vector3(0, top_h + 0.03, 0), p + Vector3(0, top_h + 0.05, 0) - face * 0.12, 0.004, "6E7478", 4)
	# The fan, on a node of its own.
	var before: int = m.get_child_count()
	var side := face.cross(Vector3.UP).normalized()
	var n := 14
	for k in n:
		var a := TAU * k / n
		var dir := (side * cos(a) + Vector3.UP * sin(a))
		var bb := Basis(dir, face, dir.cross(face)).orthonormalized()
		m._box(Vector3(0.13, 0.005, 0.03), Transform3D(bb * Basis(Vector3.RIGHT, 0.35), c + dir * 0.1), "E8E8E2", true, false)
	for k in 12:
		var a0 := TAU * k / 12.0
		var a1 := TAU * (k + 1) / 12.0
		beam(c + (side * cos(a0) + Vector3.UP * sin(a0)) * 0.14, c + (side * cos(a1) + Vector3.UP * sin(a1)) * 0.14, 0.003, "8A9196", 3)
	sph(Vector3.ONE * 0.025, c, "6E7478", 6)
	var spinner := Node3D.new()
	spinner.name = "Windpump"
	spinner.position = c
	spinner.set_meta("spin", Vector4(face.x, face.y, face.z, -2.2))
	m.add_child(spinner)
	for nd: Node in m.get_children().slice(before, m.get_child_count() - 1):
		var mi := nd as Node3D
		var xf := mi.transform
		m.remove_child(mi)
		spinner.add_child(mi)
		mi.transform = Transform3D(Basis(), -c) * xf
	# The tank beside it.
	var tk := g(PUMP.x - 0.26, PUMP.y - 0.1)
	cyl(0.09, 0.14, tk + Vector3(0, 0.07, 0), "8A9196", 12)


## Pigs in a pen with a tin ark.
func _pigs() -> void:
	var c := g(PIGS.x, PIGS.y)
	var w := 0.62
	var d := 0.46
	var corners := [Vector2(-w / 2.0, -d / 2.0), Vector2(w / 2.0, -d / 2.0), Vector2(w / 2.0, d / 2.0), Vector2(-w / 2.0, d / 2.0)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var pa := g(PIGS.x + a.x, PIGS.y + a.y)
		var pb := g(PIGS.x + b.x, PIGS.y + b.y)
		box(Vector3(0.02, 0.1, 0.02), pa + Vector3(0, 0.05, 0), "7A5A3E", 0.0, false)
		for y in [0.04, 0.08]:
			beam(pa + Vector3(0, y, 0), pb + Vector3(0, y, 0), 0.006, "A07D58", 3)
	cyl(0.11, 0.24, c + Vector3(-0.12, 0.0, -0.08), "8A9196", 10, -1.0, Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, PI / 2.0))
	for pg in [[0.12, 0.05, 0.6], [0.05, -0.12, 2.4], [-0.15, 0.13, 4.0]]:
		var pp := g(PIGS.x + pg[0], PIGS.y + pg[1])
		var r := Basis(Vector3.UP, pg[2])
		sph(Vector3(0.11, 0.065, 0.065), pp + Vector3(0, 0.06, 0), "F2B5B0", 8, r)
		sph(Vector3(0.045, 0.045, 0.045), pp + r * Vector3(0.09, 0.065, 0), "F2B5B0", 6, r)
		_bit(Vector3(0.02, 0.022, 0.026), pp + r * Vector3(0.13, 0.06, 0), "E89A96", r)
	# A puddle of mud.
	box(Vector3(0.22, 0.004, 0.16), c + Vector3(0.1, 0.004, 0.1), "7A5A40", 0.2, false)


## A paddock with white rails, two horses grazing.
func _paddock() -> void:
	var r := PADDOCK
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 4]
		var steps := ceili(a.distance_to(b) / 0.35)
		var prev := Vector3.ZERO
		for k in steps + 1:
			var q := a.lerp(b, float(k) / steps)
			var p := g(q.x, q.y)
			box(Vector3(0.022, 0.15, 0.022), p + Vector3(0, 0.075, 0), "F4F1E8", 0.0, false)
			if prev != Vector3.ZERO:
				for y in [0.07, 0.13]:
					beam(prev + Vector3(0, y, 0), p + Vector3(0, y, 0), 0.006, "F4F1E8", 3)
			prev = p
	_horse(g(-6.4, -5.75), 0.5, "7A4A2E")
	_horse(g(-6.05, -6.05), 2.9, "3A2E28")


func _horse(p: Vector3, yaw: float, col: String) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.22, 0.1, 0.09), p + Vector3(0, 0.2, 0), col, 10, r)
	beam(p + fwd * 0.12 + Vector3(0, 0.22, 0), p + fwd * 0.24 + Vector3(0, 0.1, 0), 0.035, col, 5)
	sph(Vector3(0.08, 0.04, 0.04), p + fwd * 0.27 + Vector3(0, 0.06, 0), col, 6, r * Basis(Vector3.BACK, -0.9))
	for lx in [-0.12, 0.12]:
		for lz in [-0.04, 0.04]:
			cyl(0.013, 0.17, p + r * Vector3(lx, 0.085, lz), col, 5)
	beam(p - fwd * 0.2 + Vector3(0, 0.22, 0), p - fwd * 0.25 + Vector3(0, 0.08, 0), 0.012, "2E2A28", 4)


# ---------------------------------------------------------------- trees

## A weeping willow: a round crown, long hanging fronds all round.
func willow(p: Vector3, s: float) -> void:
	cyl(0.05 * s, 0.5 * s, p + Vector3(0, 0.25 * s, 0), "6B5A44", 8, 0.035 * s)
	sph(Vector3(0.42, 0.3, 0.42) * s, p + Vector3(0, 0.62 * s, 0), WILLOW[0], 10)
	var n := 9
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		sph(Vector3(0.1, 0.3, 0.1) * s, p + out * 0.34 * s + Vector3(0, 0.42 * s, 0), WILLOW[1 + k % 2], 6,
			Basis(out.cross(Vector3.UP).normalized(), -0.15))


## A big oak: a broad, lumpy crown.
func oak(p: Vector3, s: float) -> void:
	cyl(0.07 * s, 0.4 * s, p + Vector3(0, 0.2 * s, 0), "5E4A3E", 8, 0.05 * s)
	sph(Vector3(0.55, 0.4, 0.55) * s, p + Vector3(0, 0.62 * s, 0), "4E8F3A")
	sph(Vector3(0.36, 0.3, 0.36) * s, p + Vector3(0.28 * s, 0.55 * s, 0.1 * s), "5A9C42")
	sph(Vector3(0.34, 0.28, 0.34) * s, p + Vector3(-0.27 * s, 0.56 * s, -0.08 * s), "467F33")
	sph(Vector3(0.3, 0.24, 0.3) * s, p + Vector3(0.05 * s, 0.86 * s, 0.0), "5A9C42")


func _willows() -> void:
	for wz in [-5.9, -7.4]:
		var xs: float = water_edge(-1.0, wz) - 0.35
		willow(g(xs, wz) - Vector3(0, 0.02, 0), rng.randf_range(0.95, 1.1))
	willow(g(water_edge(1.0, -6.6) + 0.5, -6.6), 0.9)
	# The landing stage on the meadow, a rowing boat tied to it.
	var jz := -3.75
	var land := water_edge(-1.0, jz)
	var top := water_y + 0.08
	box(Vector3(0.5, 0.02, 0.22), Vector3(land + 0.12, top, jz), "A07D58")
	for k in 5:
		box(Vector3(0.004, 0.022, 0.22), Vector3(land - 0.08 + k * 0.1, top + 0.001, jz), "7A5A3E", 0.0, false)
	for px in [-0.08, 0.32]:
		for pz in [-0.09, 0.09]:
			cyl(0.014, 0.2, Vector3(land + px, top - 0.08, jz + pz), "7A5A3E", 6)
	var bp := Vector3(land + 0.5, water_y, jz - 0.3)
	var by := Basis(Vector3.UP, -1.2)
	sph(Vector3(0.4, 0.13, 0.15), bp + Vector3(0, 0.01, 0), "2F5A7A", 14, by)
	sph(Vector3(0.35, 0.05, 0.12), bp + Vector3(0, 0.06, 0), "C29A6B", 12, by)
	m._box(Vector3(0.03, 0.01, 0.12), Transform3D(by, bp + Vector3(0, 0.07, 0)), "8B5A3A")
	beam(bp + by * Vector3(0.3, 0.06, 0), Vector3(land + 0.3, top + 0.02, jz - 0.08), 0.003, "D9CBA3", 3)


# ---------------------------------------------------------------- right bank

func _right_bank() -> void:
	# The egg stall by the road: a table under a little roof, boxes of eggs,
	# an honesty box and a sign.
	var es := g(2.95, -0.85)
	box(Vector3(0.28, 0.02, 0.14), es + Vector3(0, 0.14, 0), "A07D58")
	for dx in [-0.12, 0.12]:
		box(Vector3(0.02, 0.28, 0.02), es + Vector3(dx, 0.14, -0.06), "7A5A3E", 0.0, false)
		box(Vector3(0.02, 0.14, 0.02), es + Vector3(dx, 0.07, 0.06), "7A5A3E", 0.0, false)
	m._box(Vector3(0.34, 0.015, 0.2), Transform3D(Basis(Vector3.RIGHT, 0.35), es + Vector3(0, 0.3, 0.0)), "2F5A3A")
	for k in 3:
		var eb := es + Vector3(-0.08 + k * 0.08, 0.16, 0.01)
		box(Vector3(0.06, 0.02, 0.05), eb, "C9B896", 0.0, false)
		for e in 3:
			_bit(Vector3.ONE * 0.016, eb + Vector3(-0.018 + e * 0.018, 0.012, 0), "F2E9D8" if k != 1 else "D9A876")
	box(Vector3(0.18, 0.06, 0.01), es + Vector3(0, 0.23, 0.075), "F4F1E8", 0.0, false)
	label("EGGS", es + Vector3(0, 0.23, 0.081), Vector3.BACK, 22, Color("C8302A"))
	# Beehives along the field edge.
	for k in 4:
		var hp := g(2.85 + k * 0.2, -1.7 - 0.04 * k)
		box(Vector3(0.1, 0.11, 0.1), hp + Vector3(0, 0.075, 0), "F4F1E8" if k % 2 == 0 else "EADFC4", 0.1)
		box(Vector3(0.13, 0.02, 0.13), hp + Vector3(0, 0.14, 0), "8A9196", 0.1)
		box(Vector3(0.11, 0.02, 0.11), hp + Vector3(0, 0.012, 0), "7A5A3E", 0.1, false)
	# A tractor ploughing, gulls after it.
	_tractor(Vector3(5.0, 0, -3.45), 0.25, "2F6AA8")
	var pl := g(4.68, -3.37)
	for k in 3:
		m._box(Vector3(0.05, 0.03, 0.03), Transform3D(Basis(Vector3.UP, 0.25 + 0.6), pl + Vector3(-0.03 * k, 0.03, 0.05 * k - 0.05)), "8A9196")
	beam(pl + Vector3(0, 0.05, 0), g(4.86, -3.4) + Vector3(0, 0.06, 0), 0.008, "3A3F44", 4)
	for k in 7:
		var gp := g(rng.randf_range(4.1, 4.7), rng.randf_range(-3.6, -3.1)) + Vector3(0, rng.randf_range(0.15, 0.45), 0)
		var wing := Basis(Vector3.UP, rng.randf() * TAU)
		_bit(Vector3(0.11, 0.008, 0.025), gp, "FAFAF7", wing)
		_bit(Vector3(0.035, 0.02, 0.02), gp + Vector3(0, -0.005, 0), "FAFAF7", wing)
	# The scarecrow.
	var sc := g(4.1, -4.5)
	cyl(0.01, 0.42, sc + Vector3(0, 0.21, 0), "7A5A3E", 4)
	box(Vector3(0.26, 0.015, 0.015), sc + Vector3(0, 0.3, 0), "7A5A3E", 0.3, false)
	box(Vector3(0.12, 0.13, 0.06), sc + Vector3(0, 0.25, 0), "B5402E", 0.3)
	sph(Vector3.ONE * 0.04, sc + Vector3(0, 0.36, 0), "E2C46A", 6)
	cyl(0.07, 0.012, sc + Vector3(0, 0.39, 0), "C9A050", 10)
	cyl(0.035, 0.04, sc + Vector3(0, 0.41, 0), "C9A050", 8)
	# Straw round bales in a mown field, and big oaks along the edges.
	for b in [[5.9, -2.1, 0.3], [6.4, -2.5, 1.7], [6.1, -2.9, 0.9], [6.8, -2.05, 2.4]]:
		var bp := g(b[0], b[1])
		cyl(0.11, 0.17, bp + Vector3(0, 0.1, 0), BALE[0], 12, -1.0, Basis(Vector3.UP, b[2]) * Basis(Vector3.BACK, PI / 2.0))
	for o in [[2.6, -2.75, 1.2], [6.9, -1.4, 1.35], [3.8, -6.2, 1.25], [-6.4, -2.6, 1.3], [-7.6, -4.8, 1.2]]:
		oak(g(o[0], o[1]) - Vector3(0, 0.02, 0), o[2])


## An oast house on the hill at the back: a round brick kiln with a white
## cowl, beside its barn.
func _oast() -> void:
	var p := g(3.2, -9.3) - Vector3(0, 0.05, 0)
	cyl(0.24, 0.6, p + Vector3(0, 0.3, 0), BRICK, 12)
	cyl(0.25, 0.45, p + Vector3(0, 0.82, 0), TILE, 12, 0.03)
	box(Vector3(0.09, 0.12, 0.09), p + Vector3(0, 1.09, 0), "F4F1E8")
	box(Vector3(0.04, 0.06, 0.12), p + Vector3(0, 1.18, 0.04), "F4F1E8")
	var fr := gable(Vector2(3.85, -9.4), 0.9, 0.45, 0.4, 0.26, 0.1, "F2EEE4", TILE)
	window(fr, Vector3(-0.2, 0.25, 0.225), Vector3(0, 0, 1), Vector2(0.09, 0.09))
	window(fr, Vector3(0.2, 0.25, 0.225), Vector3(0, 0, 1), Vector2(0.09, 0.09))


## A hot-air balloon over the far end of the valley: striped panels.
func _balloon() -> void:
	var c := Vector3(-1.6, 3.4, -13.5)
	var cols := ["E05A3A", "F2C230", "4E7BB5", "F4F1E8", "E05A3A", "7AB86A"]
	for k in cols.size():
		var a := TAU * k / cols.size()
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 8
		mesh.rings = 6
		mi.mesh = m._flat(mesh, false)
		mi.material_override = m._flat_mat(cols[k])
		mi.transform = Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.5, 0.95, 0.75)), c + Vector3(cos(a), 0, sin(a)) * 0.16)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(mi)
	box(Vector3(0.12, 0.08, 0.12), c + Vector3(0, -0.68, 0), "8B6A48", 0.3, false)
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		beam(c + Vector3(cos(a) * 0.055, -0.64, sin(a) * 0.055), c + Vector3(cos(a) * 0.22, -0.4, sin(a) * 0.22), 0.004, "3A3F44", 3)


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	bush(g(-2.6, -1.6), 1.0)
	bush(g(-2.35, -0.95), 0.9)
	flowers(g(-2.55, -1.2), 1.0)
	birch(g(2.55, -1.3), 1.0)
	rock(g(2.4, -0.95), 0.9)
	flowers(g(2.75, -1.0), 0.9)
	rock(g(-2.6, 0.95), 0.8)
	flowers(g(-3.0, 1.2), 1.0)
	bush(g(2.8, 1.05), 0.8)
	flowers(g(2.45, 1.4), 0.9)
	# A lifebuoy on a post by the river, in front.
	var lp := g(2.5, 1.0)
	box(Vector3(0.03, 0.34, 0.03), lp + Vector3(0, 0.17, 0), "7A5A3E")
	box(Vector3(0.1, 0.02, 0.03), lp + Vector3(0, 0.33, 0.0), "7A5A3E")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.075
	ring.rings = 12
	ring.ring_segments = 6
	m._add(ring, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), lp + Vector3(0, 0.24, 0.03)), "E8562E", true)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	for zone in F_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	if _lane_dist(p) < 0.3 or PADDOCK.grow(0.1).has_point(p):
		return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 105 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.25)
		var k := rng.randf()
		var on_meadow := _low(_rx(xs, z), z) > 0.5 and across(_rx(xs, z), z) < half + 3.5
		if z > 0.9:
			if absf(xs) < 3.4:
				k = maxf(k, 0.62)
			s *= 0.85
		elif on_meadow:
			# The meadow stays open, so the farm shows from the bridge:
			# flowers, bushes, the odd willow far back.
			k = maxf(k, 0.62) if z > -5.5 else maxf(k, 0.5)
		if k < 0.3:
			tree(p, s)
		elif k < 0.38:
			oak(p, s)
		elif k < 0.46:
			birch(p, s)
		elif k < 0.5:
			pine(p, s)
		elif k < 0.55:
			if on_meadow:
				willow(p, s * 0.9)
			else:
				poplar(p, s)
		elif k < 0.7:
			bush(p, s)
		elif k < 0.78:
			rock(p, s * 0.9)
		else:
			flowers(p, s)
		placed += 1


# ---------------------------------------------------------------- river

## Reeds, a family of ducks, geese on the meadow's edge, a heron.
func _shore() -> void:
	for side in [-1.0, 1.0]:
		var z := -9.0
		while z < 4.8:
			if absf(z) > 0.7 and rng.randf() < 0.5 and not (side < 0.0 and z > -4.1 and z < -3.4):
				var we := water_edge(side, z)
				reeds(Vector3(we + side * rng.randf_range(-0.04, 0.03), water_y - 0.02, z), rng.randf_range(0.8, 1.2))
			z += rng.randf_range(0.35, 0.8)
	for dk in [[0.6, 2.3, 0.4, 1.0], [0.75, 2.5, 0.2, 0.7], [0.5, 2.6, 0.6, 0.7], [0.85, 2.15, 0.9, 0.7], [-0.4, -2.6, 2.8, 1.0]]:
		var p := Vector3(dk[0] * half / 1.5, water_y + 0.01, dk[1])
		var r := Basis(Vector3.UP, dk[2])
		var s: float = dk[3]
		sph(Vector3(0.11, 0.07, 0.07) * s, p + Vector3(0, 0.02, 0) * s, "8A6A4A" if s < 1.0 else "F4F1E8", 10, r)
		sph(Vector3.ONE * 0.05 * s, p + r * Vector3(0.05, 0.07, 0) * s, "6E5A3A" if s < 1.0 else "2F7A4C", 8)
		_bit(Vector3(0.03, 0.012, 0.02) * s, p + r * Vector3(0.085, 0.065, 0) * s, "F2A33A", r)
	# Geese on the meadow by the water.
	for gs in [[-0.55, -4.6, 0.8], [-0.4, -4.85, 2.0], [-0.6, -5.05, 1.2]]:
		var we := water_edge(-1.0, gs[1])
		var p := g(we + gs[0], gs[1])
		var r := Basis(Vector3.UP, gs[2])
		var fwd := r * Vector3(1, 0, 0)
		sph(Vector3(0.1, 0.06, 0.06), p + Vector3(0, 0.07, 0), "F4F1E8", 8, r)
		beam(p + fwd * 0.06 + Vector3(0, 0.08, 0), p + fwd * 0.09 + Vector3(0, 0.17, 0), 0.012, "F4F1E8", 4)
		_bit(Vector3(0.04, 0.012, 0.015), p + fwd * 0.12 + Vector3(0, 0.17, 0), "F2A33A", r)
		for lz in [-0.02, 0.02]:
			cyl(0.006, 0.05, p + r * Vector3(0, 0.025, lz), "F2A33A", 4)
	# A heron standing in the shallows under the right bank.
	var hz := -2.9
	var hp := Vector3(water_edge(1.0, hz) - 0.12, water_y, hz)
	for lx in [-0.012, 0.012]:
		cyl(0.004, 0.14, hp + Vector3(lx, 0.07, 0), "C9A050", 4)
	sph(Vector3(0.09, 0.05, 0.045), hp + Vector3(0, 0.16, 0), "B4BBC0", 8, Basis(Vector3.UP, 2.6))
	beam(hp + Vector3(-0.05, 0.17, 0.02), hp + Vector3(-0.06, 0.27, 0.03), 0.01, "D8DCE0", 4)
	_bit(Vector3(0.06, 0.012, 0.012), hp + Vector3(-0.09, 0.27, 0.045), "E2B23A", Basis(Vector3.UP, 2.6))
