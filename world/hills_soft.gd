## Soft banks, the ninth place: a lowland river in October. Both banks are
## soft red earth: by the bridge they slope down to the water as the
## simulation's earth banks do (48 out over the full depth), crumbling, with
## turf slumped into the river, sand martins' holes under the grass and a
## willow that has fallen in. Red and white barriers keep people off the
## edge. On the left an apple orchard being picked (ladders, bins, a tractor
## and trailer); on the right an oast house with its white cowl, a
## weatherboarded barn and a brick cottage; ploughed fields, stubble and
## autumn hedges behind, trees in orange and gold. A golden October afternoon
## (the scenario's `light`). Built on hills_mill.gd's helpers.
extends "res://world/hills_mill.gd"

const A_GRASS_A := Color("9DBA5C")
const A_GRASS_B := Color("88A84C")
const A_DRY := Color("BDB873")
const LITTER := Color("C98A3A")
const RED_EARTH := Color("94664A")
const RED_EARTH_DARK := Color("6E4A36")
const CLAY_LIGHT := Color("AE8A6A")
const AUTUMN := ["D9822B", "E0A13A", "C4572E", "B8402C", "E6B84A", "9AA83C"]
const A_HEDGE := ["7E8F34", "9A8A34", "6F8A35", "A8702E"]
const SOFT_FIELDS := ["", "8C6648", "D8C68A", "9CC25E", "7E5A40", "", "CDBB7C", "A4C766"]
const BRICK := "B0563C"
const TILE := "9A4A32"
const WEATHERBOARD := "F1EEE6"
const TARRED := "3A3532"

## The earth bank by the bridge: how far it runs out at the bottom (the
## simulation's toe, 48), and the bank's slope in model units.
const TOE := 0.48

const OAST := Vector2(3.7, -3.7)
const BARN_S := Vector2(5.0, -4.5)
const COTTAGE_S := Vector2(5.5, -2.4)
## The orchard on the left (x from, x to, z from, z to).
const ORCHARD_AREA := [-5.6, -2.7, -4.6, -1.5]
const S_ZONES := [
	[3.7, -3.7, 0.75],               # the oast house
	[5.0, -4.5, 0.75],               # the barn
	[5.5, -2.4, 0.6],                # the cottage
	[-2.35, -1.25, 0.4],             # the tractor and trailer
]
const PHEASANTS := [[2.6, -5.2, 0.4], [-6.3, -3.4, 2.0], [6.8, -5.8, 4.1]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 97
	noise.seed = 29
	noise.frequency = 0.25
	fence_rails = false
	phone_poles = false
	signpost_labels = ["Pippin Lane", "Oast Farm"]
	angler_z = -4.6
	_terrain()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_bridge_ends()
	_roadside()
	_barriers()
	_bank_details()
	_fallen_willow()
	_orchard_s()
	_oast()
	_cottage_s()
	_hedges_s()
	_pheasants()
	_river_s()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()


func water_args() -> Array:
	var a := super.water_args()
	# A slow lowland river, a little clouded by the earth it carries.
	a[2] = Color("5FA39A")
	return a


# ---------------------------------------------------------------- ground

## The banks by the bridge slope straight from the road's end down to the
## river bed, TOE out at the bottom: the simulation's earth bank. Away from
## the bridge they turn into the valley's own soft banks.
func _h_open(xs: float, z: float) -> float:
	var y: float = super(xs, z)
	var x := across(xs, z)
	if x >= half:
		return y
	var wt := 1.0 - smoothstep(0.5, 1.3, absf(z))
	if wt <= 0.0:
		return y
	var top := _ground(signf(xs) * edge(xs, z), z)
	var t := clampf((x - (half - TOE)) / TOE, 0.0, 1.0)
	var slope := lerpf(bed_y, top, t)
	# Crumbled a little, never by more than a hair off the simulation's line.
	slope += 0.012 * noise.get_noise_2d(z * 7.0, xs * 7.0) * t * (1.0 - t) * 4.0
	return maxf(y, lerpf(y, slope, wt))


func _straight_water_edge(xs: float, z: float) -> float:
	# The sloping bank meets the water this far in from the road's end.
	var at_water := TOE * (TOP - water_y) / (TOP - bed_y)
	var reach := lerpf(at_water, 0.52, smoothstep(0.5, 1.3, absf(z)))
	return signf(xs) * (edge(xs, z) - reach)


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return SOFT_FIELDS[_cell_hash(floori(uv.x), floori(uv.y)) % SOFT_FIELDS.size()]


## Autumn grass, drier in patches, fallen leaves under the trees; ploughed
## fields, stubble and new green wheat on the hills behind.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := A_GRASS_A.lerp(A_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(A_DRY, smoothstep(0.15, 0.45, n3) * 0.6)
	var n4 := noise.get_noise_2d(wx * 3.0 + 120.0, z * 3.0)
	g = g.lerp(LITTER, smoothstep(0.32, 0.5, n4) * 0.35)
	if _in_orchard(wx, z):
		g = g.lerp(Color("A4B85A"), 0.5)
	var back := _field_mask(xs, z)
	if back > 0.0:
		var f := _field(wx, z)
		if f != "":
			var fc := Color(f)
			# Furrows on the ploughed fields.
			if fc.r > fc.g:
				var uv := _field_uv(wx, z)
				fc = fc.darkened(0.12 * (0.5 + 0.5 * sin(uv.x * 60.0)))
			g = g.lerp(fc, back)
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := Color("9C7A5A").lerp(RED_EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _in_orchard(xs: float, z: float) -> bool:
	return xs > ORCHARD_AREA[0] and xs < ORCHARD_AREA[1] and z > ORCHARD_AREA[2] and z < ORCHARD_AREA[3]


## Steep ground: the river's banks are bare red earth in layers, darker where
## wet near the water, grass and roots hanging over the top; other steep
## hillsides stay grassy.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var steep := smoothstep(0.8, 0.45, n.y)
	if steep <= 0.0:
		return c
	var bank := smoothstep(TOP + 0.03, TOP - 0.03, mid.y) * smoothstep(-6.0, -4.5, mid.z)
	if bank <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 4.0 + mid.z * 2.0, mid.y * 9.0)
	var layer := 0.5 + 0.5 * sin(mid.y * 70.0 + k * 2.0)
	var earth := RED_EARTH.lerp(CLAY_LIGHT, layer * 0.45)
	earth = earth.lerp(RED_EARTH_DARK, smoothstep(water_y + 0.12, water_y, mid.y) * 0.7)
	earth = earth.lerp(Color("7E9A48"), smoothstep(TOP - 0.12, TOP - 0.01, mid.y) * 0.75)
	return c.lerp(earth, steep * bank * 0.92)


# ---------------------------------------------------------------- the banks

## Red and white barriers along the crumbling edge beside each road end, and
## a "bank slip" sign.
func _barriers() -> void:
	for side in [-1.0, 1.0]:
		for zr in [[0.48, 1.05], [-1.05, -0.48]]:
			var x: float = side * (half + 0.16)
			var a := g(x, zr[0])
			var b := g(x, zr[1])
			for p in [a, b]:
				box(Vector3(0.022, 0.15, 0.022), p + Vector3(0, 0.075, 0), "E8E6E0")
			var mid := (a + b) / 2.0
			var length := absf(zr[1] - zr[0])
			var segs := 6
			for k in segs:
				var q := Vector3(x, mid.y + 0.115, lerpf(zr[0], zr[1], (k + 0.5) / segs))
				box(Vector3(0.012, 0.035, length / segs), q, "D23C2E" if k % 2 == 0 else "F4F4EE", 0.0, false)
	# The warning sign, facing traffic from the right.
	var sp := g(half + 0.55, -0.55)
	var f := Vector3(-0.3, 0, 0.95).normalized()
	var b := upright_basis(f)
	var c := sp + Vector3(0, 0.46, 0) + f * 0.02
	_sign_post(sp, 0.5)
	var tri := [Vector2(-0.13, -0.075), Vector2(0.13, -0.075), Vector2(0, 0.15)]
	prism(tri, 0.008, Transform3D(b, c), "9AA0A5")
	prism(tri, 0.006, Transform3D(b, c + f * 0.006), "D23C2E")
	var inner := []
	for v in tri:
		inner.append(v * 0.68)
	prism(inner, 0.006, Transform3D(b, c + f * 0.008), "FAFAF5")
	# A bank slipping into water: a slope and a wavy line.
	beam(c + f * 0.012 + b.x * -0.045 + Vector3(0, 0.03, 0), c + f * 0.012 + b.x * 0.01 + Vector3(0, -0.035, 0), 0.006, "1E2326", 4)
	beam(c + f * 0.012 + b.x * 0.0 + Vector3(0, -0.045, 0), c + f * 0.012 + b.x * 0.05 + Vector3(0, -0.04, 0), 0.005, "3D7BC4", 4)
	box(Vector3(0.2, 0.05, 0.008), c + Vector3(0, -0.14, 0) + f * 0.004, "FAFAF5", atan2(f.x, f.z), false)
	label("Bank slip", c + Vector3(0, -0.14, 0) + f * 0.01, f, 22)


## Along the earth banks: turf slumped down to the water, the sand martins'
## holes under the overhanging grass by the bridge, roots showing.
func _bank_details() -> void:
	var drop := TOP - bed_y
	for side in [-1.0, 1.0]:
		# Sand martin holes, a row of small dark burrows near the top.
		for z in [-1.05, -0.95, -0.85, -0.74, -0.62, 0.62, 0.72, 0.84]:
			var dy := rng.randf_range(0.07, 0.13)
			var x: float = side * (edge(side, z) - TOE * dy / drop - 0.004)
			var p := Vector3(x, TOP - dy, z)
			var r := Basis(Vector3.UP, PI / 2.0 if side < 0.0 else -PI / 2.0) * Basis(Vector3.RIGHT, -0.4)
			cyl(0.014, 0.012, p, "2A1E18", 8, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		# Clods of turf fallen down the bank to the water's edge.
		for k in 7:
			var z := rng.randf_range(-4.5, 1.8)
			if absf(z) < 0.45:
				continue
			var we := water_edge(side, z)
			var p := Vector3(we + side * rng.randf_range(-0.03, 0.05), water_y + 0.01, z)
			var s := rng.randf_range(0.07, 0.12)
			var yaw := rng.randf_range(0.0, TAU)
			box(Vector3(s, s * 0.45, s * 0.8), p + Vector3(0, s * 0.18, 0), "8E5636", yaw)
			box(Vector3(s * 1.05, s * 0.16, s * 0.85), p + Vector3(0, s * 0.45, 0), "7E9A48", yaw + 0.1)
		# Roots hanging out under the grass at the bank's lip.
		for k in 6:
			var z := rng.randf_range(-1.15, -0.5) if k < 4 else rng.randf_range(0.5, 1.0)
			var x0: float = side * (edge(side, z) - 0.005)
			beam(Vector3(x0, TOP - 0.01, z), Vector3(x0 - side * 0.03, TOP - rng.randf_range(0.07, 0.13), z + rng.randf_range(-0.02, 0.02)), 0.003, "5A3E2A", 3)


## A crack willow that has fallen from the right bank into the river
## upstream, its roots torn out of the soft earth and still in leaf.
func _fallen_willow() -> void:
	var z := -3.3
	var root := Vector3(water_edge(1.0, z) + 0.14, water_y + 0.08, z)
	var tip := root + Vector3(-0.95, -0.04, 0.35)
	beam(root, tip, 0.045, "6B5644", 7)
	# The root plate standing up out of the bank.
	sph(Vector3(0.1, 0.24, 0.26), root + Vector3(0.05, 0.08, 0), "7E4A32", 8)
	for k in 5:
		var a := rng.randf_range(-1.2, 1.2)
		beam(root + Vector3(0.04, 0.05, 0), root + Vector3(0.07, 0.05 + sin(a) * 0.2, cos(a) * 0.22), 0.006, "5A3E2A", 3)
	for k in 6:
		var t := 0.35 + k * 0.11
		var q := root.lerp(tip, t)
		var up := Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.12, 0.26), rng.randf_range(-0.12, 0.12))
		beam(q, q + up, 0.01, "6B5644", 4)
		sph(Vector3(0.18, 0.1, 0.16), q + up + Vector3(0, 0.03, 0), ["9FAE52", "B5B45A", "8FA048"][k % 3], 7)
	# Foam and leaves caught against it.
	for k in 5:
		_bit(Vector3(0.035, 0.004, 0.02), Vector3(0, water_y + 0.004, 0) + Vector3(1, 0, 1) * root.lerp(tip, 0.25 + k * 0.15) + Vector3(0.0, 0.0, -0.05), "E6ECE6")


# ---------------------------------------------------------------- orchard

## Rows of apple trees being picked: ladders, pickers, wooden bins, a
## tractor with a trailer of bins by the gate.
func _orchard_s() -> void:
	var trees := []
	var x := ORCHARD_AREA[0] + 0.25
	while x < ORCHARD_AREA[1] - 0.15:
		var z := ORCHARD_AREA[2] + 0.25
		while z < ORCHARD_AREA[3] - 0.15:
			var p := g(x + rng.randf_range(-0.03, 0.03), z + rng.randf_range(-0.03, 0.03)) - Vector3(0, 0.01, 0)
			_autumn_apple(p, rng.randf_range(0.6, 0.72))
			trees.append(p)
			z += 0.5
		x += 0.55
	# Picked apples in big wooden bins between the rows.
	for k in 6:
		var t: Vector3 = trees[(k * 7 + 3) % trees.size()]
		var bp := t + Vector3(0.27, 0.0, 0.05)
		box(Vector3(0.16, 0.1, 0.16), bp + Vector3(0, 0.05, 0), "A98454")
		for j in 6:
			_bit(Vector3.ONE * 0.03, bp + Vector3(rng.randf_range(-0.05, 0.05), 0.105, rng.randf_range(-0.05, 0.05)), ["C93A2C", "D85A34", "B8C44A"][rng.randi() % 3])
	# Ladders up two trees, a picker on one, pickers with baskets.
	for k in [4, 15]:
		var t: Vector3 = trees[k % trees.size()]
		var lb := t + Vector3(0.22, 0.0, 0.1)
		var lt := t + Vector3(0.07, 0.46, 0.03)
		for dz in [-0.035, 0.035]:
			beam(lb + Vector3(0, 0, dz), lt + Vector3(0, 0, dz), 0.006, "A07D58", 4)
		for j in 5:
			box(Vector3(0.01, 0.008, 0.07), lb.lerp(lt, (j + 0.6) / 6.0), "A07D58", 0.0, false)
	_person(trees[4] + Vector3(0.17, 0.2, 0.08), PI, "C8302A", "3A4A5E", "")
	_person(trees[9] + Vector3(0.24, 0.0, -0.2), 0.8, "E2C46A", "3A3F44", "2F6A5C")
	_person(trees[20 % trees.size()] + Vector3(-0.25, 0.0, 0.2), -1.0, "5A7EB0", "3A3F44", "")
	# The tractor and a flat trailer with bins, by the road.
	var tp := Vector3(-2.35, 0, -1.25)
	_tractor_s(tp, 0.15, "C8302A")
	var tr := Basis(Vector3.UP, 0.15)
	var base := g(tp.x, tp.z)
	var tc := base + tr * Vector3(-0.45, 0.0, 0.0)
	m._box(Vector3(0.42, 0.025, 0.22), Transform3D(tr, tc + Vector3(0, 0.09, 0)), "6B6E70")
	for dz in [-0.09, 0.09]:
		cyl(0.045, 0.03, tc + tr * Vector3(0, 0.045, dz), "2E2A28", 10, -1.0, tr * Basis(Vector3.RIGHT, PI / 2.0))
	for k in 2:
		var bp := tc + tr * Vector3(-0.1 + k * 0.2, 0.16, 0)
		m._box(Vector3(0.16, 0.11, 0.16), Transform3D(tr, bp), "A98454")
		for j in 5:
			_bit(Vector3.ONE * 0.03, bp + Vector3(rng.randf_range(-0.05, 0.05), 0.058, rng.randf_range(-0.05, 0.05)), ["C93A2C", "D85A34"][j % 2])
	beam(base + tr * Vector3(-0.2, 0.09, 0), base + tr * Vector3(-0.1, 0.09, 0), 0.008, "3A3F44", 4)
	# Windfalls under the trees.
	for k in 24:
		var fa: Vector3 = trees[rng.randi() % trees.size()]
		_bit(Vector3.ONE * 0.022, fa + Vector3(rng.randf_range(-0.22, 0.22), 0.012, rng.randf_range(-0.22, 0.22)), ["C93A2C", "B8C44A", "D85A34"][k % 3])


## An apple tree in October: leaves yellowing at the edges, red apples.
func _autumn_apple(p: Vector3, s: float) -> void:
	cyl(0.045 * s, 0.32 * s, p + Vector3(0, 0.16 * s, 0), "6B4A33", 8, 0.032 * s)
	sph(Vector3(0.6, 0.44, 0.6) * s, p + Vector3(0, 0.48 * s, 0), ["7FA040", "8DA644", "76983C"][rng.randi() % 3], 12)
	sph(Vector3(0.36, 0.28, 0.36) * s, p + Vector3(0.12 * s, 0.62 * s, 0.05 * s), ["B5A848", "C9A43E"][rng.randi() % 2], 10)
	for k in 6:
		var a := rng.randf_range(0.0, TAU)
		var up := rng.randf_range(-0.2, 0.5)
		var dir := Vector3(cos(a) * 0.3, up * 0.22, sin(a) * 0.3)
		_bit(Vector3.ONE * 0.045 * s, p + Vector3(0, 0.48 * s, 0) + dir * s * 0.95, ["D2382C", "E5553A", "C52E26"][k % 3])


func _tractor_s(at: Vector3, yaw: float, col: String) -> void:
	var p := g(at.x, at.z)
	var r := Basis(Vector3.UP, yaw)
	m._box(Vector3(0.24, 0.08, 0.09), Transform3D(r, p + r * Vector3(0.06, 0.13, 0)), col)
	m._box(Vector3(0.1, 0.06, 0.13), Transform3D(r, p + r * Vector3(-0.08, 0.13, 0)), col)
	m._box(Vector3(0.04, 0.05, 0.08), Transform3D(r, p + r * Vector3(0.18, 0.13, 0)), "3A3F44")
	cyl(0.008, 0.09, p + r * Vector3(0.1, 0.21, 0.03), "3A3F44", 4)
	for dz in [-0.08, 0.08]:
		cyl(0.085, 0.045, p + r * Vector3(-0.08, 0.085, dz), "2E2A28", 12, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.04, 0.05, p + r * Vector3(-0.08, 0.085, dz), "E8E6E0", 8, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.045, 0.03, p + r * Vector3(0.14, 0.045, dz * 0.75), "2E2A28", 10, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
	for dx in [-0.14, -0.02]:
		for dz in [-0.06, 0.06]:
			m._box(Vector3(0.01, 0.17, 0.01), Transform3D(r, p + r * Vector3(dx, 0.245, dz)), "3A3F44", true, false)
	m._box(Vector3(0.15, 0.012, 0.15), Transform3D(r, p + r * Vector3(-0.08, 0.335, 0)), col)


func _person(p: Vector3, yaw: float, top: String, legs: String, hat: String) -> void:
	var r := Basis(Vector3.UP, yaw)
	for dz in [-0.012, 0.012]:
		cyl(0.009, 0.07, p + r * Vector3(0, 0.035, dz), legs, 6)
	cyl(0.022, 0.07, p + Vector3(0, 0.1, 0), top, 8)
	sph(Vector3.ONE * 0.034, p + Vector3(0, 0.155, 0), "E8C4A0", 8)
	if hat != "":
		cyl(0.02, 0.016, p + Vector3(0, 0.175, 0), hat, 8)


# ---------------------------------------------------------------- the farm

## An oast house: a round brick kiln with a conical tiled roof and a white
## wooden cowl, joined to a weatherboarded stowage barn.
func _oast() -> void:
	var p := g(OAST.x, OAST.y)
	var r := 0.24
	cyl(r, 0.5, p + Vector3(0, 0.25, 0), BRICK, 18)
	cyl(0.01, 0.48, p + Vector3(0, 0.71, 0), TILE, 18, 0.0)
	cyl(r + 0.02, 0.38, p + Vector3(0, 0.69, 0), TILE, 18, 0.03)
	# The cowl: a white box with its vane, leaning from the cone's top.
	box(Vector3(0.09, 0.12, 0.09), p + Vector3(0, 0.94, 0), WEATHERBOARD, 0.6)
	prism([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0, 0.05)], 0.1, Transform3D(Basis(Vector3.UP, 0.6), p + Vector3(0, 1.0, 0)), WEATHERBOARD)
	beam(p + Vector3(0, 1.04, 0), p + Vector3(0.12, 1.06, 0.08), 0.004, WEATHERBOARD, 4)
	box(Vector3(0.05, 0.05, 0.012), p + Vector3(0.0, 0.94, 0.046), "2E2A28", 0.6, false)
	# The stowage barn beside it, weatherboarded on a brick base.
	var fr := gable(OAST + Vector2(0.62, 0.05), 0.8, 0.42, 0.36, 0.24, 0.0, WEATHERBOARD, TILE, BRICK)
	for k in 6:
		box(Vector3(0.8, 0.006, 0.43), fr * Vector3(0, 0.12 + k * 0.045, 0), "E2DED4", 0.0, false)
	box(Vector3(0.16, 0.2, 0.012), fr * Vector3(0.12, 0.1, 0.215), "6E4A32", 0.0, false)
	window(fr, Vector3(-0.22, 0.24, 0.21), Vector3(0, 0, 1), Vector2(0.08, 0.07), "")
	# Hop pockets (long sacks) stacked by the door.
	for k in 3:
		cyl(0.035, 0.12, fr * Vector3(0.34 + (k % 2) * 0.05, 0.06 + (k / 2) * 0.07, 0.3), "D8CFB4", 8)


## A brick and tile cottage with a garden, smoke from the chimney; the
## farm's black weatherboarded barn behind.
func _cottage_s() -> void:
	_cottage(COTTAGE_S, -0.25, BRICK, TILE, "2F5A3E")
	var ch := Vector3(COTTAGE_S.x + 0.27, 0, COTTAGE_S.y - 0.1)
	var top := g(ch.x, ch.z) + Vector3(0, 0.66, 0)
	for k in 3:
		sph(Vector3.ONE * (0.04 + k * 0.02), top + Vector3(0.03 * k, 0.06 + k * 0.08, -0.02 * k), "E4E6E8", 6)
	var barn := gable(BARN_S, 1.1, 0.55, 0.4, 0.3, 0.15, TARRED, TILE, "5A504A")
	box(Vector3(0.3, 0.3, 0.012), barn * Vector3(0.0, 0.15, 0.28), "2A2522", 0.15, false)
	# Pumpkins by the cottage gate, a wheelbarrow.
	for k in 5:
		var q := g(COTTAGE_S.x - 0.45 + k * 0.07, COTTAGE_S.y + 0.48 + (k % 2) * 0.05)
		sph(Vector3(0.05, 0.035, 0.05), q + Vector3(0, 0.02, 0), "E07A1E", 8)
	var wb := g(COTTAGE_S.x + 0.5, COTTAGE_S.y + 0.4)
	box(Vector3(0.12, 0.05, 0.08), wb + Vector3(0, 0.05, 0), "3F7A4C", 0.4)
	cyl(0.02, 0.012, wb + Vector3(0.07, 0.02, 0.03), "2E2A28", 8, -1.0, Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, PI / 2.0))


## Autumn hedges along the fields' edges, with an oak in them now and then.
func _hedges_s() -> void:
	for dir in [0, 1]:
		for line in range(-7, 7):
			for cell in range(-11, 4):
				if _cell_hash(line * 3 + dir, cell) % 4 == 0:
					continue
				var t := 0.0
				while t < 1.0:
					var uv := Vector2(line, cell + t) if dir == 0 else Vector2(cell + t, line)
					var p2 := _from_field_uv(uv)
					t += 0.21 / (FIELD_SIZE.y if dir == 0 else FIELD_SIZE.x)
					var xs := p2.x
					var z := p2.y
					if z < -8.8 or absf(xs) > 8.2 or _field_mask(_rx(xs, z), z) < 0.9 or _blocked(xs, z):
						continue
					var p := g(xs, z)
					var along := _from_field_uv(uv + (Vector2(0, 1) if dir == 0 else Vector2(1, 0))) - p2
					var yaw := -atan2(along.y, along.x)
					if rng.randf() < 0.06:
						_autumn_tree(p - Vector3(0, 0.01, 0), rng.randf_range(0.75, 0.95))
						continue
					sph(Vector3(0.36, rng.randf_range(0.19, 0.24), 0.19), p + Vector3(0, 0.07, 0),
						A_HEDGE[rng.randi() % A_HEDGE.size()], 6, Basis(Vector3.UP, yaw))


## A broadleaf tree turning: two or three autumn colours in its crown.
func _autumn_tree(p: Vector3, s: float) -> void:
	var a: String = AUTUMN[rng.randi() % AUTUMN.size()]
	var b: String = AUTUMN[rng.randi() % AUTUMN.size()]
	cyl(0.045 * s, 0.45 * s, p + Vector3(0, 0.225 * s, 0), "5E4A3E", 10, 0.028 * s)
	sph(Vector3.ONE * 0.44 * s, p + Vector3(0, 0.55 * s, 0), a)
	sph(Vector3.ONE * 0.32 * s, p + Vector3(0.14 * s, 0.44 * s, 0.07 * s), b)
	sph(Vector3.ONE * 0.3 * s, p + Vector3(-0.13 * s, 0.47 * s, -0.06 * s), b)
	sph(Vector3.ONE * 0.26 * s, p + Vector3(0.02 * s, 0.76 * s, 0.02 * s), a)


## A weeping willow, still green-gold, its fronds hanging to the ground.
func _willow(p: Vector3, s: float) -> void:
	cyl(0.05 * s, 0.4 * s, p + Vector3(0, 0.2 * s, 0), "6B5644", 8, 0.035 * s)
	sph(Vector3(0.42, 0.3, 0.42) * s, p + Vector3(0, 0.5 * s, 0), "A9B45A", 10)
	for k in 7:
		var a := TAU * k / 7.0
		var q := p + Vector3(cos(a) * 0.3 * s, 0.3 * s, sin(a) * 0.3 * s)
		sph(Vector3(0.1, 0.26, 0.1) * s, q, ["B5B45A", "9FAE52"][k % 2], 6)


func _pheasants() -> void:
	for ph in PHEASANTS:
		var p := g(ph[0], ph[1])
		var r := Basis(Vector3.UP, ph[2])
		sph(Vector3(0.07, 0.04, 0.04), p + Vector3(0, 0.04, 0), "A8542A", 8, r)
		sph(Vector3.ONE * 0.022, p + r * Vector3(0.05, 0.07, 0), "2F6A4C", 6)
		box(Vector3(0.012, 0.012, 0.012), p + r * Vector3(0.055, 0.07, 0.012), "C8302A", 0.0, false)
		beam(p + r * Vector3(-0.05, 0.045, 0), p + r * Vector3(-0.14, 0.07, 0), 0.006, "8A4A26", 3)


# ---------------------------------------------------------------- the river

## A rowing boat tied up under the left bank, a heron, ducks, leaves
## drifting on the slow water.
func _river_s() -> void:
	var z := -2.2
	var bp := Vector3(water_edge(-1.0, z) + 0.2, water_y + 0.012, z)
	var r := Basis(Vector3.UP, 0.15)
	m._box(Vector3(0.36, 0.05, 0.13), Transform3D(r, bp + Vector3(0, 0.02, 0)), "2F6A8C")
	m._box(Vector3(0.32, 0.012, 0.1), Transform3D(r, bp + Vector3(0, 0.046, 0)), "B08A5A")
	for k in 2:
		m._box(Vector3(0.02, 0.01, 0.12), Transform3D(r, bp + r * Vector3(-0.06 + k * 0.12, 0.05, 0)), "8B6A48")
	# Tied to a stake at the water's edge.
	var stake := Vector3(water_edge(-1.0, z - 0.25) + 0.02, water_y + 0.05, z - 0.25)
	cyl(0.01, 0.1, stake, "6B5644", 6)
	beam(bp + r * Vector3(-0.18, 0.04, 0), stake + Vector3(0, 0.03, 0), 0.003, "D8CFB4", 3)
	# A heron in the shallows on the right.
	var hp := Vector3(water_edge(1.0, -1.9) - 0.05, water_y, -1.9)
	for dz in [-0.01, 0.01]:
		cyl(0.004, 0.12, hp + Vector3(0, 0.06, dz), "B8A070", 4)
	sph(Vector3(0.05, 0.07, 0.04), hp + Vector3(0, 0.15, 0), "B5BCC2", 8)
	beam(hp + Vector3(0, 0.18, 0), hp + Vector3(-0.02, 0.25, 0), 0.008, "C9CED2", 4)
	beam(hp + Vector3(-0.02, 0.25, 0), hp + Vector3(-0.07, 0.24, 0), 0.004, "E0B040", 3)
	for d in [[-0.15, -4.2, 0.4], [0.05, -4.5, 2.0], [0.2, -4.0, 3.5]]:
		var dp := Vector3(centre(d[1]) + d[0], water_y + 0.008, d[1])
		var dr := Basis(Vector3.UP, d[2])
		sph(Vector3(0.05, 0.025, 0.03), dp + Vector3(0, 0.012, 0), "8A6A4A", 8, dr)
		sph(Vector3.ONE * 0.018, dp + dr * Vector3(0.035, 0.035, 0), "2F7A4C", 6)
	for k in 30:
		var lz := rng.randf_range(-6.0, 3.0)
		var lx := centre(lz) + rng.randf_range(-0.7, 0.7) * half / 1.5
		_bit(Vector3(0.03, 0.004, 0.022), Vector3(lx, water_y + 0.004, lz), AUTUMN[k % 4], Basis(Vector3.UP, rng.randf_range(0.0, TAU)))


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	_autumn_tree(g(-2.6, -1.9), 1.0)
	bush(g(2.05, -1.1), 0.8)
	flowers(g(2.3, 1.2), 0.8)
	_willow(g(2.3, -1.6), 1.0)
	bush(g(-2.0, 1.1), 0.8)
	_autumn_tree(g(2.8, 1.25), 0.9)
	# A bench looking over the river, leaves on it.
	var bp := g(-2.9, 1.35)
	box(Vector3(0.3, 0.02, 0.09), bp + Vector3(0, 0.1, 0), "8B6A48", 0.2)
	box(Vector3(0.3, 0.07, 0.015), bp + Vector3(0, 0.16, -0.04), "8B6A48", 0.2)
	for dx in [-0.12, 0.12]:
		box(Vector3(0.02, 0.1, 0.07), bp + Basis(Vector3.UP, 0.2) * Vector3(dx, 0.05, 0), "3A3F44", 0.2)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	if xs > ORCHARD_AREA[0] - 0.2 and xs < ORCHARD_AREA[1] + 0.2 and z > ORCHARD_AREA[2] - 0.2 and z < ORCHARD_AREA[3] + 0.2:
		return true
	for zone in S_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for ph in PHEASANTS:
		if p.distance_to(Vector2(ph[0], ph[1])) < 0.25:
			return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.2)
		var k := rng.randf()
		var by_river := absf(_rx(xs, z)) < half + 1.4
		if by_river and k < 0.25:
			_willow(p, s)
		elif k < 0.5:
			_autumn_tree(p, s)
		elif k < 0.6:
			_beech(p, s)
		elif k < 0.68:
			poplar(p, s)
		elif k < 0.85:
			bush(p, s * 0.8)
		else:
			flowers(p, s * 0.7)
		placed += 1
