## Gorge, the tenth place: a limestone gorge on a frosty December morning.
## The road crosses high over the river between pale cliffs in horizontal
## beds, streaked dark where water runs, moss and ivy on the ledges, wet at
## the foot. A side stream falls into the gorge upstream on the right, ice on
## the rock beside it. On the left rim a ruined stone tower and a viewing
## platform with walkers; on the right an old stone inn with lit windows and
## smoke from its chimneys. Frost on the grass, snow on the high ground,
## pines with snow on them, bare birches, holly; red deer on the hill, a
## yellow grit bin by the road. A low sun from the right (the scenario's
## `light`). Built on hills_mill.gd's helpers.
extends "res://world/hills_mill.gd"

const G_GRASS_A := Color("8DB06A")
const G_GRASS_B := Color("7A9E5C")
const FROST := Color("D8E4E2")
const SNOW := Color("F2F5F7")
const SNOW_K := "F2F5F7"
const FROST_K := "D8E4E2"
const LIME := [Color("C9C2B2"), Color("BDB6A6"), Color("D3CCBC")]
const LIME_DARK := Color("8E887C")
const MOSS := Color("6F8E44")
const STONE_G := ["B9B2A2", "ABA494", "C4BDAE", "A09989"]
const GLOW := "FFCF73"
const ICE := "DDEEF4"
const FALL := "EAF4F7"

const TOWER := Vector2(-3.4, -3.1)
const INN := Vector2(4.1, -2.6)
const FALL_Z := -6.6
const PLATFORM := Vector2(-2.35, -1.35)
const G_ZONES := [
	[-3.4, -3.1, 0.85],              # the tower
	[4.1, -2.6, 0.8],                # the inn
	[-2.35, -1.35, 0.45],            # the viewing platform
	[3.2, -6.8, 0.9],                # the stream above the fall
]
const DEER := [[-5.2, -4.6, 0.5, true], [-5.7, -4.2, 2.2, false], [-4.8, -5.3, 3.9, false], [6.0, -5.6, 1.4, true],
	[6.5, -5.1, 3.0, false]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 131
	noise.seed = 53
	noise.frequency = 0.25
	fence_rails = false
	phone_poles = false
	signpost_labels = ["Castle Path", "Gorge Inn"]
	angler_z = -4.8
	_terrain()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_bridge_ends()
	_roadside()
	_grit_bin()
	_snowbanks()
	_waterfall()
	_tower()
	_platform()
	_inn()
	_walls_g()
	_deer()
	_ice()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()


## Cold, clear water, dark green in the gorge's shade.
func water_args() -> Array:
	var a := super.water_args()
	a[2] = Color("3F8A8E")
	return a


# ---------------------------------------------------------------- ground

## Winter grass, rimed with frost where the noise says; snow lying on the
## high ground and the far hills.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := G_GRASS_A.lerp(G_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(FROST, smoothstep(0.05, 0.4, n3) * 0.55)
	var y := h(wx, z)
	var sn := noise.get_noise_2d(wx * 1.3 + 300.0, z * 1.3)
	g = g.lerp(SNOW, smoothstep(1.4, 2.4, y + 0.6 * sn) * 0.92)
	# Lying snow in drifts and patches, not on the road's verges.
	var drift := noise.get_noise_2d(wx * 1.4 - 210.0, z * 1.4 + 40.0)
	var off_road := smoothstep(0.55, 0.85, absf(z))
	g = g.lerp(SNOW, smoothstep(0.0, 0.25, drift) * 0.88 * off_road)
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := Color("9E988A").lerp(Color("B5AE9E"), smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


## No fields at the back: open winter hill.
func _field_mask(_xs: float, _z: float) -> float:
	return 0.0


## The gorge's walls: pale limestone in horizontal beds, dark streaks where
## water runs down, moss and ivy on the ledges, dark and wet at the foot.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var face := smoothstep(0.78, 0.5, n.y)
	if face <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 2.0 + mid.z * 2.0, mid.y * 1.5)
	var bed := posmod(floori((mid.y + 0.04 * k) * 9.0), 3)
	var stone: Color = LIME[bed]
	var streak := noise.get_noise_2d(mid.z * 8.0 + mid.x * 8.0, mid.y * 0.6)
	stone = stone.lerp(LIME_DARK, smoothstep(0.2, 0.45, streak) * 0.55)
	var moss := noise.get_noise_2d(mid.x * 4.0 - 30.0, mid.z * 4.0 + mid.y * 2.0)
	if moss > 0.3:
		stone = stone.lerp(MOSS, smoothstep(0.3, 0.45, moss) * 0.6)
	var wet := smoothstep(water_y + 0.3, water_y + 0.04, mid.y)
	stone = stone.lerp(Color("4A4C48"), wet * 0.65)
	# Snow on the faces only right at the top.
	stone = stone.lerp(SNOW, smoothstep(TOP - 0.14, TOP - 0.02, mid.y) * 0.7)
	# Snow caught on the ledges, where the face is less steep.
	var ledge := smoothstep(0.35, 0.6, n.y) * smoothstep(water_y + 0.4, water_y + 0.8, mid.y)
	stone = stone.lerp(SNOW, ledge * 0.75)
	# Snow clinging to the face in patches and runs.
	var dust := noise.get_noise_2d(mid.x * 5.0 + mid.z * 5.0 + 90.0, mid.y * 3.5)
	stone = stone.lerp(SNOW, smoothstep(0.28, 0.42, dust) * 0.7 * smoothstep(water_y + 0.35, water_y + 0.7, mid.y))
	return c.lerp(stone, face * 0.94)


## No built abutments: the bridge ends sit on the limestone.
func _flush_abutments() -> void:
	pass


# ---------------------------------------------------------------- the road

## A yellow grit bin by the road on the right, for the icy mornings.
func _snowbanks() -> void:
	# Ploughed snow along the verges, outside the rails.
	for side in [-1.0, 1.0]:
		var x := half + 0.25
		while x < 8.8:
			for z in [-0.45, 0.45]:
				var l := rng.randf_range(0.18, 0.3)
				var p := g(side * x, z * rng.randf_range(0.97, 1.08))
				sph(Vector3(l, rng.randf_range(0.04, 0.06), 0.09), p + Vector3(0, 0.01, 0), SNOW_K, 8)
			x += 0.22
	# A snowman by the inn, with a carrot nose and a scarf.
	var sm := g(INN.x - 0.75, INN.y + 0.55)
	sph(Vector3.ONE * 0.11, sm + Vector3(0, 0.09, 0), SNOW_K, 12)
	sph(Vector3.ONE * 0.075, sm + Vector3(0, 0.25, 0), SNOW_K, 12)
	cyl(0.06, 0.02, sm + Vector3(0, 0.2, 0), "C8302A", 10)
	cyl(0.008, 0.04, sm + Vector3(0, 0.26, 0.085), "E07A1E", 5, 0.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.04, 0.05, sm + Vector3(0, 0.34, 0), "2E2A28", 8)


func _grit_bin() -> void:
	var p := g(half + 1.25, -0.5)
	box(Vector3(0.14, 0.1, 0.1), p + Vector3(0, 0.05, 0), "E8C21E")
	box(Vector3(0.15, 0.02, 0.11), p + Vector3(0, 0.11, 0), "D6B014", 0.0, false)
	box(Vector3(0.12, 0.012, 0.09), p + Vector3(0, 0.125, 0), SNOW_K, 0.0, false)


# ---------------------------------------------------------------- the gorge

## A side stream on the right drops over the rim into the gorge: a white
## fall down the face, foam where it lands, ice either side.
func _waterfall() -> void:
	var z := FALL_Z
	# Up the face from the water's edge to the rim, where the ground stops
	# rising.
	var pts := []
	var x := water_edge(1.0, z) - 0.03
	var last := -INF
	while x < water_edge(1.0, z) + 1.6:
		var y := maxf(h(x, z), water_y)
		if y < last + 0.002 and y > water_y + 0.3:
			break
		pts.append(Vector3(x, y + 0.02, z))
		last = y
		x += 0.05
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var d := b - a
		var tilt := atan2(d.y, d.x)
		var basis := Basis(Vector3.BACK, tilt)
		var mid := (a + b) / 2.0
		m._box(Vector3(d.length() + 0.02, 0.03, 0.42), Transform3D(basis, mid), FALL, false)
		m._box(Vector3(d.length() + 0.02, 0.034, 0.14), Transform3D(basis, mid + Vector3(0, 0.004, 0.09)), "CFE6EE", false)
		if k % 3 == 0:
			for side in [-1.0, 1.0]:
				cyl(0.014, 0.11, mid + Vector3(0.0, -0.03, side * 0.25), ICE, 5, 0.0)
	var foot: Vector3 = pts[0]
	for k in 14:
		sph(Vector3(0.13, 0.05, 0.13) * rng.randf_range(0.7, 1.2), Vector3(foot.x - rng.randf_range(0.0, 0.35), water_y + 0.01, z + rng.randf_range(-0.25, 0.25)), "F2F6F7", 8)
	# The stream across the top, between frosted banks, to the rim.
	var rim: Vector3 = pts[pts.size() - 1]
	var a2 := g(rim.x + 1.6, z - 0.5)
	var d2 := rim - a2
	m._box(Vector3(d2.length(), 0.012, 0.16), Transform3D(Basis(Vector3.UP, -atan2(d2.z, d2.x)), (a2 + rim) / 2.0 + Vector3(0, 0.004, 0)), "5FA0A8", false)
	for k in 5:
		boulder(a2.lerp(rim, rng.randf()) + Vector3(0, 0, rng.randf_range(-0.18, 0.18)), rng.randf_range(0.08, 0.14), STONE_G[k % 4])


## Ice along the water's edges in the shade, and icicles under the rim by
## the bridge.
func _ice() -> void:
	for side in [-1.0, 1.0]:
		var z := -5.0
		while z < 2.0:
			if rng.randf() < 0.85:
				var we := water_edge(side, z)
				var w := rng.randf_range(0.16, 0.32)
				box(Vector3(w, 0.008, rng.randf_range(0.22, 0.4)), Vector3(we - side * (w / 2.0 - 0.04), water_y + 0.004, z), ICE, rng.randf_range(-0.15, 0.15), false)
				box(Vector3(w * 0.6, 0.009, 0.15), Vector3(we - side * 0.03, water_y + 0.005, z + 0.05), "F2F8FA", 0.1, false)
			z += 0.25
		for k in 34:
			var zz := rng.randf_range(-1.3, -0.4) if k < 22 else rng.randf_range(0.4, 1.1)
			var x: float = side * (edge(side, zz) - 0.006)
			cyl(0.01, rng.randf_range(0.06, 0.2), Vector3(x, TOP - 0.06, zz), ICE, 5, 0.0, Basis(Vector3.RIGHT, PI))
		# Frozen seeps down the face: long ice columns.
		for zz in [-1.25, -0.7, 0.75]:
			var x: float = side * (edge(side, zz) - 0.012)
			cyl(0.022, 0.5, Vector3(x, TOP - 0.3, zz), "E6F2F6", 6, 0.008, Basis(Vector3.RIGHT, PI))
	# Floes drifting on the river.
	for k in 18:
		var lz := rng.randf_range(-5.5, 2.5)
		var lx := centre(lz) + rng.randf_range(-0.8, 0.8)
		box(Vector3(rng.randf_range(0.05, 0.12), 0.008, rng.randf_range(0.04, 0.1)), Vector3(lx, water_y + 0.005, lz), ["F2F8FA", ICE][k % 2], rng.randf_range(0.0, PI), false)


## A ruined stone tower on the left rim: thick walls broken off at
## different heights, arrow slits, a stretch of curtain wall.
func _tower() -> void:
	var base := g(TOWER.x, TOWER.y)
	var w := 0.5
	var t := 0.09
	var walls := [[Vector3(0, 0, -w / 2.0), Vector3(w, 1, t), 1.15], [Vector3(0, 0, w / 2.0), Vector3(w, 1, t), 0.8],
		[Vector3(-w / 2.0, 0, 0), Vector3(t, 1, w), 1.0], [Vector3(w / 2.0, 0, 0), Vector3(t, 1, w), 0.6]]
	for wl in walls:
		var top: float = wl[2]
		var size: Vector3 = wl[1]
		var y := 0.0
		var course := 0
		while y < top:
			var hh := minf(0.08, top - y)
			box(Vector3(size.x, hh - 0.004, size.z), base + wl[0] + Vector3(0, y + hh / 2.0, 0), STONE_G[(course + int(top * 10)) % 4])
			y += hh
			course += 1
		# A ragged broken top.
		for k in 3:
			var off := Vector3(size.x, 0, size.z) * ((k - 1) * 0.3)
			box(Vector3(maxf(size.x * 0.28, t), 0.06 + k * 0.03, maxf(size.z * 0.28, t)), base + wl[0] + off + Vector3(0, top + 0.03, 0), STONE_G[k % 4])
		box(Vector3(size.x, 0.012, size.z), base + wl[0] + Vector3(0, top + 0.003, 0), SNOW_K, 0.0, false)
	# Arrow slits on the faces toward the river and the camera.
	for y in [0.35, 0.7]:
		box(Vector3(0.012, 0.1, 0.02), base + Vector3(w / 2.0 + 0.046, y, 0), "2A2622", 0.0, false)
		box(Vector3(0.02, 0.1, 0.012), base + Vector3(0, y - 0.1, w / 2.0 + 0.046), "2A2622", 0.0, false)
	# The curtain wall running off toward the rim, broken.
	var x := 0.0
	while x < 0.9:
		var hh := 0.32 - x * 0.25 + rng.randf_range(-0.05, 0.05)
		var p := g(TOWER.x + w / 2.0 + 0.05 + x, TOWER.y + 0.15 + x * 0.4)
		box(Vector3(0.13, hh, 0.08), p + Vector3(0, hh / 2.0, 0), STONE_G[rng.randi() % 4], -0.38)
		x += 0.12
	for k in 6:
		boulder(base + Vector3(rng.randf_range(-0.6, 0.7), 0.0, rng.randf_range(-0.2, 0.6)), rng.randf_range(0.05, 0.09), STONE_G[k % 4])


## A railed viewing platform on the left rim, walkers in winter coats.
func _platform() -> void:
	var c := g(PLATFORM.x, PLATFORM.y)
	box(Vector3(0.5, 0.03, 0.4), c + Vector3(0, 0.015, 0), "8B6A48")
	for k in 6:
		var a := Vector3(-0.25 + k * 0.1, 0, -0.2)
		cyl(0.008, 0.12, c + a + Vector3(0, 0.06, 0), "3A3F44", 5)
		cyl(0.008, 0.12, c + Vector3(-0.25, 0.06, -0.2 + k * 0.08), "3A3F44", 5)
	box(Vector3(0.5, 0.01, 0.01), c + Vector3(0, 0.12, -0.2), "3A3F44", 0.0, false)
	box(Vector3(0.01, 0.01, 0.4), c + Vector3(-0.25, 0.12, 0), "3A3F44", 0.0, false)
	_person(c + Vector3(-0.12, 0.03, -0.08), 2.4, "C8302A", "2E3338", "2F6A9C")
	_person(c + Vector3(0.0, 0.03, -0.1), 2.0, "2F5A3E", "3A3F44", "E2C46A")
	# A dog and a walker on the path toward the tower.
	_person(g(PLATFORM.x - 0.6, PLATFORM.y - 0.7), 2.6, "6B4A30", "2E3338", "C8302A")
	var dog := g(PLATFORM.x - 0.5, PLATFORM.y - 0.6)
	sph(Vector3(0.08, 0.045, 0.04), dog + Vector3(0, 0.05, 0), "3A2A22", 8, Basis(Vector3.UP, 0.5))


func _person(p: Vector3, yaw: float, top: String, legs: String, hat: String) -> void:
	var r := Basis(Vector3.UP, yaw)
	for dz in [-0.012, 0.012]:
		cyl(0.009, 0.07, p + r * Vector3(0, 0.035, dz), legs, 6)
	cyl(0.024, 0.08, p + Vector3(0, 0.105, 0), top, 8)
	sph(Vector3.ONE * 0.034, p + Vector3(0, 0.165, 0), "E8C4A0", 8)
	if hat != "":
		sph(Vector3(0.036, 0.024, 0.036), p + Vector3(0, 0.183, 0), hat, 8)


## An old stone inn on the right: a long range with a tiled porch, lit
## windows, smoke from both chimneys, a hanging sign, benches outside.
func _inn() -> void:
	var fr := gable(INN, 1.1, 0.5, 0.42, 0.28, -0.2, "B3AC9C", "4E565E")
	var front := Vector3(0, 0, 1)
	for wx in [-0.38, -0.14, 0.14, 0.38]:
		_lit(fr, Vector3(wx, 0.3, 0.255), Vector2(0.08, 0.08))
	for wx in [-0.38, 0.38]:
		_lit(fr, Vector3(wx, 0.11, 0.255), Vector2(0.09, 0.09))
	box(Vector3(0.1, 0.2, 0.012), fr * Vector3(0.0, 0.1, 0.257), "5A2A22", -0.2, false)
	box(Vector3(0.22, 0.02, 0.14), fr * Vector3(0.0, 0.22, 0.3), "4E565E", -0.2)
	# Snow lying on both roof slopes.
	for sgn in [-1.0, 1.0]:
		var nrm := Vector3(0, 0.25, sgn * 0.28).normalized()
		var centre := Vector3(0, 0.56, sgn * 0.125) + nrm * 0.014
		m._box(Vector3(1.14, 0.022, 0.39), Transform3D(fr.basis * Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)), fr * centre), SNOW_K, false)
	for cx in [-0.5, 0.5]:
		var ch := fr * Vector3(cx, 0.72, 0)
		box(Vector3(0.09, 0.18, 0.09), ch, "A39C8C", -0.2)
		for k in 3:
			sph(Vector3.ONE * (0.04 + k * 0.02), ch + Vector3(-0.03 * k, 0.12 + k * 0.09, -0.01 * k), "E4E6E8", 6)
	# The hanging sign on a bracket.
	var sp := fr * Vector3(0.62, 0.0, 0.45)
	cyl(0.012, 0.42, sp + Vector3(0, 0.21, 0), "3A3F44", 6)
	box(Vector3(0.12, 0.01, 0.01), sp + Vector3(-0.05, 0.4, 0), "3A3F44", -0.2, false)
	box(Vector3(0.11, 0.08, 0.012), sp + Vector3(-0.07, 0.33, 0), "2F5A3E", -0.2)
	label("Gorge Inn", sp + Vector3(-0.07, 0.33, 0.008), Basis(Vector3.UP, -0.2) * Vector3.BACK, 14, Color("F2E6C4"))
	for bx in [-0.25, 0.25]:
		var bp := fr * Vector3(bx, 0.0, 0.5)
		box(Vector3(0.22, 0.02, 0.07), bp + Vector3(0, 0.07, 0), "8B6A48", -0.2)
		box(Vector3(0.22, 0.02, 0.05), bp + Vector3(0, 0.035, 0.0), "6B5040", -0.2)
	_person(fr * Vector3(0.12, 0.0, 0.48), 0.4, "9A3A4A", "2E3338", "E8E6E0")


func _lit(fr: Transform3D, at: Vector3, size: Vector2) -> void:
	box(Vector3(size.x + 0.02, size.y + 0.02, 0.01), fr * at, "E8E2D4", 0.0, false)
	m._box(Vector3(size.x, size.y, 0.012), Transform3D(fr.basis, fr * (at + Vector3(0, 0, 0.003))), GLOW, false)


## Frosted dry-stone walls behind the road on both sides.
func _walls_g() -> void:
	for side in [-1.0, 1.0]:
		var fx := 2.9
		while fx < 8.9:
			var l := rng.randf_range(0.17, 0.26)
			var p := g(side * (fx + l / 2.0), -0.63)
			if _blocked_wall(side * fx):
				fx += l
				continue
			var lean := rng.randf_range(-0.04, 0.04)
			box(Vector3(l, 0.07, 0.11), p + Vector3(0, 0.025, 0), STONE_G[rng.randi() % 4], lean)
			box(Vector3(l * 0.96, 0.05, 0.09), p + Vector3(0, 0.08, 0), STONE_G[rng.randi() % 4], -lean)
			box(Vector3(l * 0.96, 0.012, 0.1), p + Vector3(0, 0.11, 0), FROST_K, -lean, false)
			fx += l


func _blocked_wall(x: float) -> bool:
	return absf(x - 3.75) < 0.25


## Red deer on the snowy hill: stags with antlers, hinds.
func _deer() -> void:
	for d in DEER:
		var p := g(d[0], d[1])
		var r := Basis(Vector3.UP, d[2])
		var fwd := r * Vector3(1, 0, 0)
		sph(Vector3(0.2, 0.1, 0.09), p + Vector3(0, 0.17, 0), "8A5232", 10, r)
		beam(p + fwd * 0.08 + Vector3(0, 0.2, 0), p + fwd * 0.13 + Vector3(0, 0.29, 0), 0.02, "8A5232", 6)
		sph(Vector3(0.06, 0.04, 0.04), p + fwd * 0.16 + Vector3(0, 0.3, 0), "7A4A2E", 8, r)
		for lx in [-0.07, 0.07]:
			for lz in [-0.03, 0.03]:
				cyl(0.009, 0.13, p + r * Vector3(lx, 0.065, lz), "5A3A26", 5)
		if d[3]:
			for lz in [-0.02, 0.02]:
				var root := p + fwd * 0.14 + Vector3(0, 0.33, 0) + r * Vector3(0, 0, lz)
				var tip := root + r * Vector3(-0.03, 0.09, lz * 3.0)
				beam(root, tip, 0.005, "D8C9A8", 3)
				beam(root.lerp(tip, 0.5), root.lerp(tip, 0.5) + r * Vector3(0.04, 0.03, lz), 0.004, "D8C9A8", 3)


# ---------------------------------------------------------------- trees

## A pine with snow on its tiers.
func _snow_pine(p: Vector3, s: float) -> void:
	cyl(0.035 * s, 0.25 * s, p + Vector3(0, 0.125 * s, 0), "6B4A33", 8)
	for j in 3:
		var r := (0.24 - 0.05 * j) * s
		var y := (0.22 + 0.18 * j) * s
		cyl(r, 0.32 * s, p + Vector3(0, y + 0.16 * s, 0), "2E6A50" if j % 2 == 0 else "36795A", 14, 0.0)
		cyl(r * 0.75, 0.1 * s, p + Vector3(0, y + 0.2 * s, 0), SNOW_K, 14, r * 0.45)


## A bare winter tree: trunk and a few forks.
func _bare(p: Vector3, s: float, birch_bark := false) -> void:
	var bark := "E8E4DA" if birch_bark else "6B5A4C"
	var top := p + Vector3(0, 0.45 * s, 0)
	beam(p, top, 0.03 * s, bark, 6)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf_range(-0.3, 0.3)
		var from := p.lerp(top, rng.randf_range(0.45, 0.9))
		var to := from + Vector3(cos(a) * 0.18, rng.randf_range(0.14, 0.24), sin(a) * 0.18) * s
		beam(from, to, 0.01 * s, bark, 4)
		beam(to, to + Vector3(cos(a + 0.6) * 0.07, 0.08, sin(a + 0.6) * 0.07) * s, 0.005 * s, bark, 3)


func _holly(p: Vector3, s: float) -> void:
	sph(Vector3(0.2, 0.26, 0.2) * s, p + Vector3(0, 0.18 * s, 0), "2F5A34", 8)
	for k in 5:
		_bit(Vector3.ONE * 0.025 * s, p + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.12, 0.3), rng.randf_range(-0.1, 0.1)) * Vector3(s, s, s) + Vector3(0, 0, 0.0), "C8302A")


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	_snow_pine(g(-2.7, -2.0), 1.0)
	_bare(g(2.2, -1.2), 1.0, true)
	_holly(g(-2.0, 1.1), 0.9)
	rock(g(2.1, 1.0), 0.8)
	_snow_pine(g(2.9, 1.3), 0.95)
	_bare(g(-2.6, 1.4), 0.9)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	for zone in G_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for dd in DEER:
		if p.distance_to(Vector2(dd[0], dd[1])) < 0.3:
			return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 120 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.2)
		var k := rng.randf()
		if k < 0.42:
			_snow_pine(p, s)
		elif k < 0.6:
			_bare(p, s, rng.randf() < 0.5)
		elif k < 0.72:
			_holly(p, s * 0.8)
		elif k < 0.88:
			boulder(p, s * 0.15, STONE_G[rng.randi() % 4])
			sph(Vector3(0.13, 0.04, 0.12) * s, p + Vector3(0, 0.09 * s, 0), SNOW_K, 8)
		else:
			bush(p, s * 0.7)
		placed += 1


## The shared scenery's broadleaf trees and bushes, in winter: a snowy pine
## or a bare tree, and holly.
func tree(p: Vector3, s: float) -> void:
	if rng.randf() < 0.55:
		_snow_pine(p, s)
	else:
		_bare(p, s, rng.randf() < 0.4)


func bush(p: Vector3, s: float) -> void:
	_holly(p, s * 0.9)


## No flowers in December: tufts of frosted grass with a little snow.
func flowers(p: Vector3, s: float) -> void:
	for k in 3:
		var q := p + Vector3(rng.randf_range(-0.05, 0.05), 0.0, rng.randf_range(-0.05, 0.05)) * s
		sph(Vector3(0.05, 0.03, 0.05) * s, q + Vector3(0, 0.015, 0), ["A8B48C", "C8D2C0"][k % 2], 6)
	sph(Vector3(0.06, 0.02, 0.05) * s, p + Vector3(0, 0.03 * s, 0), SNOW_K, 6)
