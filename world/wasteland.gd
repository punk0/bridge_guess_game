## The canyon after the end of the world: a wasteland. The same cliffs, mesas,
## arch and hoodoos, bleached by the sun; the river is dry, cracked mud with a
## few stagnant puddles and wrecks; the road is broken and half buried in sand;
## the diner is a scrap fort selling fuel. Bridges are built from salvage.
extends "res://world/canyon.gd"

const DUST := Color("DDB27C")
const DUST_2 := Color("D2A56F")
const MUD := Color("8E7458")
const MUD_2 := Color("7E6650")
const BLEACHED := [Color("C8774A"), Color("D99462"), Color("E8B98A"), Color("BC6A42"),
	Color("EDC79C"), Color("CF8556"), Color("B0603D"), Color("E0A574")]
const RUSTS := ["8A4B2A", "7A3F24", "9A5A34", "6E3A22", "A06A3E"]
const SHEET := ["8A4B2A", "9A8A78", "6E6A62", "A06A3E", "5F7C86", "7A3F24", "B0A28A"]
const TYRE := "2A2B2E"


func _init(model) -> void:
	super(model)
	signpost_labels = ["FUEL", "NO WATER"]
	x_start = 0.0    # no river to cover the middle: the ground runs right across


func build() -> void:
	m.flat_shapes = true
	rng.seed = 31
	noise.seed = 17
	noise.frequency = 0.25
	_terrain()
	_riverbed()
	_road()
	_abutments()
	_bridge_ends()
	_wasteland_roadside()
	_scrap_fort()
	_rust_tank(Vector3(-3.4, 0, -3.95))
	_broken_windmill(Vector3(2.0, 0, -2.6))
	_arch(Vector3(-2.95, 0, -6.1))
	_hoodoos()
	_wrecks()
	_near_bridge_wasteland()
	_scatter_wasteland()
	_birds()


# ---------------------------------------------------------------- ground

## Dry: the riverbed is cracked mud, the rock bleached and dusty.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var wobble := noise.get_noise_2d(mid.x * 2.0 + 30.0, mid.z * 2.0)
	if n.y > 0.8:
		if across(mid.x, mid.z) < 1.2 and mid.y < WATER_Y:
			return MUD.lerp(MUD_2, clampf(0.5 + wobble * 2.0, 0.0, 1.0))
		return DUST.lerp(DUST_2, clampf(0.5 + wobble * 1.5, 0.0, 1.0))
	var band := int(floor((mid.y + 0.8 + 0.05 * wobble) / 0.13))
	var c: Color = BLEACHED[posmod(band, BLEACHED.size())]
	if n.y > 0.55:
		c = c.lerp(DUST, 0.5)
	return c


## Cracks across the dry riverbed and a few stagnant puddles.
func _riverbed() -> void:
	var y := FLOOR_Y + 0.003
	for k in 70:
		var p := Vector3(rng.randf_range(-0.95, 0.95), y, rng.randf_range(-9.0, 4.8))
		var dir := rng.randf() * TAU
		for s in rng.randi_range(2, 4):
			dir += rng.randf_range(-0.9, 0.9)
			var q := p + Vector3(cos(dir), 0, sin(dir)) * rng.randf_range(0.12, 0.28)
			q.x = clampf(q.x, -1.0, 1.0)
			beam(p, q, 0.004, "7E6448", 4)
			p = q
	# Sand drifted against the walls, and fallen rocks.
	for k in 26:
		var sd := -1.0 if k % 2 == 0 else 1.0
		var z := rng.randf_range(-9.0, 4.8)
		var p := Vector3(water_edge(sd, z) - sd * rng.randf_range(0.0, 0.15), y, z)
		sph(Vector3(rng.randf_range(0.35, 0.6), 0.07, rng.randf_range(0.7, 1.4)), p, DUST.to_html(false), 7)
	# Low ripples of blown sand across the bed.
	for k in 9:
		var p := Vector3(rng.randf_range(-0.6, 0.6), y, rng.randf_range(-9.0, 4.8))
		sph(Vector3(rng.randf_range(0.5, 0.9), 0.02, rng.randf_range(0.14, 0.24)), p, MUD.lerp(DUST, 0.4).to_html(false), 7)
	for k in 18:
		var z := rng.randf_range(-9.0, 4.8)
		var sd := -1.0 if rng.randf() < 0.5 else 1.0
		boulder(Vector3(water_edge(sd, z) - sd * rng.randf_range(0.0, 0.3), y + 0.02, z), rng.randf_range(0.06, 0.18), "B0603D")
	for pd in [[0.3, 1.4, 0.32], [-0.4, -2.4, 0.4], [0.2, -6.5, 0.5], [-0.3, 3.6, 0.28]]:
		sph(Vector3(pd[2] * 2.2, 0.006, pd[2] * 1.2), Vector3(pd[0], y, pd[1]), "6E5A44", 14)
		sph(Vector3(pd[2] * 1.8, 0.008, pd[2]), Vector3(pd[0], y, pd[1]), "47534E", 14)


func _road() -> void:
	for side in [-1.0, 1.0]:
		var cx: float = side * 5.35
		box(Vector3(7.7, 0.012, 0.5), Vector3(cx, TOP - 0.002, 0), "6A6560", 0.0, false)
		# Faded, broken centre line.
		var dx := 1.75
		while dx < 9.0:
			if rng.randf() < 0.55:
				box(Vector3(0.18, 0.003, 0.018), Vector3(side * dx, TOP + 0.005, 0), "B8B09A", 0.0, false)
			dx += 0.4
		# Cracks, potholes and sand blown across the road.
		for k in 9:
			var p := Vector3(side * rng.randf_range(1.6, 8.5), TOP + 0.0045, rng.randf_range(-0.2, 0.2))
			var q := p + Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.12, 0.12))
			beam(p, q, 0.004, "3E3A36", 4)
		for k in 5:
			var p := Vector3(side * rng.randf_range(1.7, 8.0), TOP + 0.004, rng.randf_range(-0.16, 0.16))
			cyl(rng.randf_range(0.03, 0.06), 0.003, p, "3A3632", 7)
		for k in 6:
			var z := -0.26 if rng.randf() < 0.5 else 0.26
			var p := Vector3(side * rng.randf_range(1.7, 8.5), TOP, z * rng.randf_range(0.5, 1.0))
			sph(Vector3(rng.randf_range(0.3, 0.6), 0.025, rng.randf_range(0.14, 0.24)), p, DUST.to_html(false), 8)


# ---------------------------------------------------------------- bridge ends

func _abutment_kind() -> String:
	if m._style.get("deck", "") == "old_concrete":
		return "full"
	if m._style.get("member", "") == "scrap_wood":
		return "sleepers"
	return "drums"


## Old cracked concrete abutments, patched with whatever was to hand: a seat
## for the trusses with oil drums or railway sleepers to sit on, or full
## height for the aged concrete arch, with broken slabs leaning against it.
func _abutments() -> void:
	var kind := _abutment_kind()
	var top := TOP - 0.012
	var bottom := WATER_Y - 0.15
	var seat := top if kind == "full" else -0.085
	var body := "A39C8E"
	for side in [-1.0, 1.0]:
		box(Vector3(0.4, seat - bottom, 0.7), Vector3(side * 1.36, (seat + bottom) / 2.0, 0), body)
		if seat < top:
			box(Vector3(0.06, top - seat, 0.7), Vector3(side * 1.57, (top + seat) / 2.0, 0), body)
		for z in [-0.36, 0.36]:
			box(Vector3(0.5, top - bottom + 0.02, 0.06), Vector3(side * 1.42, bottom + (top - bottom + 0.02) / 2.0, z), "988F80")
		# Cracks and stains down the river face.
		for k in 4:
			var p := Vector3(side * 1.158, seat - rng.randf_range(0.02, 0.1), rng.randf_range(-0.3, 0.3))
			var q := p + Vector3(0, -rng.randf_range(0.08, 0.2), rng.randf_range(-0.06, 0.06))
			beam(p, q, 0.004, "5E574C", 4)
		box(Vector3(0.006, 0.18, 0.12), Vector3(side * 1.158, seat - 0.12, rng.randf_range(-0.2, 0.2)), "8C7A62", 0.0, false)
		# Rubble at the foot.
		for k in 4:
			boulder(Vector3(side * rng.randf_range(1.0, 1.15), FLOOR_Y + 0.02, rng.randf_range(-0.4, 0.4)), rng.randf_range(0.06, 0.12), "A39C8E")
		match kind:
			"drums":
				for z in [-0.2, 0.2]:
					_drum(Vector3(side * 1.47, seat, z), 0.075)
			"sleepers":
				for k in 3:
					box(Vector3(0.09, 0.022, 0.54), Vector3(side * 1.47, seat + 0.011 + k * 0.024, 0), "4E4034", rng.randf_range(-0.05, 0.05))
			"full":
				for k in 2:
					var at := Vector3(side * 1.1, FLOOR_Y + 0.08, -0.2 + k * 0.4)
					m._box(Vector3(0.03, 0.2, 0.16), Transform3D(Basis(Vector3.BACK, side * 0.45) * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), at), "9E988B")
	# The rest of the scene must not change with the bridge, so start the
	# shared random numbers again from a fixed point.
	rng.seed = 4242


## Stacks of tyres at the corners of the bridge, one with an oil drum.
func _bridge_ends() -> void:
	for side in [-1.0, 1.0]:
		for z in [-0.31, 0.31]:
			var p := Vector3(side * 1.62, TOP, z)
			for k in rng.randi_range(2, 3):
				_tyre_flat(p + Vector3(rng.randf_range(-0.006, 0.006), k * 0.028, 0))
	_drum(Vector3(1.75, TOP, -0.38), 0.11, true)


# ---------------------------------------------------------------- props

func _drum(p: Vector3, hgt := 0.11, rusty := false) -> void:
	var col: String = RUSTS[rng.randi() % RUSTS.size()] if rusty or rng.randf() < 0.6 else ["3E6E8E", "B8402E", "C9A24A", "4E6A4A"][rng.randi() % 4]
	cyl(0.04, hgt, p + Vector3(0, hgt / 2.0, 0), col, 10)
	for y in [0.3, 0.7]:
		cyl(0.042, 0.006, p + Vector3(0, hgt * y, 0), "4A3A30", 10)


func _drum_lying(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0)
	cyl(0.04, 0.11, p + Vector3(0, 0.04, 0), RUSTS[rng.randi() % RUSTS.size()], 10, -1.0, b)


func _tyre_flat(p: Vector3) -> void:
	cyl(0.036, 0.026, p + Vector3(0, 0.013, 0), TYRE, 8)
	cyl(0.018, 0.028, p + Vector3(0, 0.013, 0), "18191B", 6)


func _tyre_pile(p: Vector3, count: int) -> void:
	for k in count:
		var q := p + Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
		var lvl := k / 4
		if rng.randf() < 0.6:
			_tyre_flat(q + Vector3(0, lvl * 0.028, 0))
		else:
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0 + rng.randf_range(-0.3, 0.3))
			cyl(0.036, 0.026, q + Vector3(0, 0.03 + lvl * 0.028, 0), TYRE, 8, -1.0, b)


## A burnt-out car: body, cabin, no glass, maybe on its roof or missing wheels.
func _car_wreck(p: Vector3, yaw: float, s := 1.0, upside := false) -> void:
	var col: String = ["7A4A2E", "6E3A22", "5F6A70", "8A5A3A", "4E5A52", "9A6A48"][rng.randi() % 6]
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08))
	if upside:
		b = b * Basis(Vector3.RIGHT, PI)
	var lift := 0.05 * s
	m._box(Vector3(0.34, 0.06, 0.17) * s, Transform3D(b, p + Vector3(0, lift, 0)), col)
	m._box(Vector3(0.17, 0.055, 0.15) * s, Transform3D(b, p + Vector3(0, lift, 0) + b * Vector3(-0.02, 0.055, 0) * s), col)
	m._box(Vector3(0.12, 0.035, 0.152) * s, Transform3D(b, p + Vector3(0, lift, 0) + b * Vector3(-0.02, 0.058, 0) * s), "2A2624")
	var wheels := [[-0.11, -0.085], [0.11, -0.085], [-0.11, 0.085], [0.11, 0.085]]
	for w in wheels:
		if rng.randf() < 0.55:
			var wb := b * Basis(Vector3.RIGHT, PI / 2.0)
			m._cyl(0.034 * s, 0.024 * s, Transform3D(wb, p + Vector3(0, lift, 0) + b * Vector3(w[0], -0.03, w[1]) * s), TYRE, 8)


## A scrap fort where the diner was: corrugated sheet walls, spikes along the
## top, a fuel tank on stilts, a canopy over two pumps, and a fire in a drum.
func _scrap_fort() -> void:
	var at := Vector2(-3.05, -2.4)
	var y := h(at.x, at.y)
	var base := Vector3(at.x, y, at.y)
	# Walls of mismatched sheets, slightly askew.
	for wall in [[Vector3(0, 0, 0.3), 0.0, 1.0], [Vector3(0, 0, -0.3), 0.0, 1.0], [Vector3(-0.5, 0, 0), PI / 2.0, 0.6], [Vector3(0.5, 0, 0), PI / 2.0, 0.6]]:
		var w: float = wall[2]
		var count := int(w / 0.14)
		for k in count:
			var off := -w / 2.0 + (k + 0.5) * w / count
			var dirv := Basis(Vector3.UP, wall[1]) * Vector3(off, 0, 0)
			var hh := rng.randf_range(0.36, 0.46)
			box(Vector3(w / count + 0.01, hh, 0.012), base + wall[0] + dirv + Vector3(0, hh / 2.0, 0), SHEET[rng.randi() % SHEET.size()], wall[1] + rng.randf_range(-0.04, 0.04))
			# A spike on top of every other sheet.
			if k % 2 == 0:
				cyl(0.012, 0.08, base + wall[0] + dirv + Vector3(0, hh + 0.04, 0), "4A3A30", 5, 0.0)
	# A roof of sheets.
	for k in 4:
		box(Vector3(0.28, 0.012, 0.66), base + Vector3(-0.38 + k * 0.25, 0.47 + rng.randf_range(-0.01, 0.01), 0), SHEET[rng.randi() % SHEET.size()], rng.randf_range(-0.05, 0.05))
	# FUEL painted big across the roof, to read from above.
	var roof := Label3D.new()
	roof.text = "FUEL"
	roof.font_size = 190
	roof.outline_size = 0
	roof.pixel_size = 0.0012
	roof.modulate = Color("EADFC4")
	roof.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, 0.04), base + Vector3(-0.05, 0.5, 0.02))
	m.add_child(roof)
	# A door gap and a hand-painted sign.
	box(Vector3(0.13, 0.25, 0.016), base + Vector3(0.05, 0.125, 0.305), "1E1A18", 0.0, false)
	box(Vector3(0.46, 0.11, 0.02), base + Vector3(-0.15, 0.4, 0.33), "8E8578", 0.06)
	label("FUEL", base + Vector3(-0.15, 0.4, 0.36), Vector3.BACK, 64, Color("B8402E"))
	# Fuel tank on stilts behind.
	var tp := base + Vector3(-0.2, 0, -0.6)
	for lx in [-0.15, 0.15]:
		beam(tp + Vector3(lx, 0, -0.06), tp + Vector3(lx, 0.32, 0), 0.012, "4A3A30", 4)
		beam(tp + Vector3(lx, 0, 0.06), tp + Vector3(lx, 0.32, 0), 0.012, "4A3A30", 4)
	cyl(0.12, 0.5, tp + Vector3(0, 0.43, 0), "9A5A34", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	cyl(0.123, 0.01, tp + Vector3(0.12, 0.43, 0), "6E3A22", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	# Canopy on poles over two pumps, by the road.
	var cp := g(-3.45, -1.4)
	for px in [-0.3, 0.3]:
		for pz in [-0.13, 0.13]:
			beam(cp + Vector3(px, 0, pz), cp + Vector3(px + rng.randf_range(-0.02, 0.02), 0.4, pz), 0.012, "5A4A3E", 4)
	for k in 3:
		box(Vector3(0.3, 0.01, 0.42), cp + Vector3(-0.26 + k * 0.26, 0.41 + k * 0.008, 0), SHEET[rng.randi() % SHEET.size()], rng.randf_range(-0.06, 0.06))
	for px in [-0.15, 0.15]:
		box(Vector3(0.07, 0.16, 0.06), cp + Vector3(px, 0.08, 0), RUSTS[rng.randi() % RUSTS.size()], rng.randf_range(-0.1, 0.1))
		box(Vector3(0.04, 0.03, 0.01), cp + Vector3(px, 0.13, 0.031), "1E1A18", 0.0, false)
	# A fire in a drum, with smoke.
	var fp := g(-2.45, -2.0)
	_drum(fp, 0.1, true)
	sph(Vector3(0.06, 0.07, 0.06), fp + Vector3(0, 0.13, 0), "glow:FF8A2A", 6)
	sph(Vector3(0.035, 0.05, 0.035), fp + Vector3(0.01, 0.17, 0), "glow:FFD060", 6)
	for k in 4:
		sph(Vector3.ONE * (0.07 + k * 0.03), fp + Vector3(0.03 * k, 0.26 + k * 0.1, -0.02 * k), "6E6A66" if k < 2 else "8E8A86", 6)
	_tyre_pile(base + Vector3(0.75, 0, 0.1), 7)
	for k in 4:
		_drum(base + Vector3(0.65 + rng.randf_range(-0.1, 0.1), 0, -0.35 + k * 0.09), 0.1)


## A rusted water tank on a steel frame, patched, leaning a little.
func _rust_tank(at: Vector3) -> void:
	var p := g(at.x, at.z)
	var lean := Basis(Vector3.BACK, 0.06)
	var top := 0.6
	for lx in [-0.16, 0.16]:
		for lz in [-0.16, 0.16]:
			beam(p + Vector3(lx * 1.25, 0, lz * 1.25), p + lean * Vector3(lx, top, lz), 0.014, "4A3A30", 4)
	cyl(0.2, 0.3, p + lean * Vector3(0, top + 0.16, 0), "8A4B2A", 10, -1.0, lean)
	cyl(0.205, 0.08, p + lean * Vector3(0.0, top + 0.1, 0), "5F7C86", 10, -1.0, lean)
	cyl(0.21, 0.1, p + lean * Vector3(0, top + 0.36, 0), "6E3A22", 10, 0.04, lean)


## A windmill with most of its blades gone, no longer turning.
func _broken_windmill(at: Vector3) -> void:
	var p := g(at.x, at.z)
	var hgt := 1.05
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c in corners:
		beam(p + Vector3(c.x * 0.13, 0, c.y * 0.13), p + Vector3(c.x * 0.03, hgt, c.y * 0.03), 0.009, "6E5A4A", 4)
	for k in 3:
		var y := 0.2 + k * 0.28
		var w := lerpf(0.13, 0.03, y / hgt)
		for i in 4:
			if rng.randf() < 0.75:
				var a: Vector2 = corners[i] * w
				var b: Vector2 = corners[(i + 1) % 4] * w
				beam(p + Vector3(a.x, y, a.y), p + Vector3(b.x, y, b.y), 0.005, "6E5A4A", 4)
	var hub := p + Vector3(0, hgt + 0.02, 0.06)
	box(Vector3(0.05, 0.05, 0.14), p + Vector3(0, hgt + 0.02, -0.02), "6E5A4A")
	for k in [0, 1, 2, 5, 6, 9]:
		var bb := Basis(Vector3.BACK, TAU * k / 14.0 + 0.3)
		m._box(Vector3(0.035, 0.16, 0.006), Transform3D(bb * Basis(Vector3.UP, 0.35), hub + bb * Vector3(0, 0.12, 0)), "A89A86")


## Wrecks: cars on the bench and in the riverbed, a bus hulk half buried.
func _wrecks() -> void:
	_car_wreck(Vector3(-0.35, FLOOR_Y, 2.4), 0.5, 1.2, true)
	_car_wreck(Vector3(0.45, FLOOR_Y, -3.4), -0.3, 1.2)
	_car_wreck(Vector3(-0.2, FLOOR_Y, -7.5), 1.2, 1.2)
	_car_wreck(g(2.35, 1.3), 0.4, 1.1)
	_car_wreck(g(-2.3, 1.35), -0.2, 1.1, true)
	_car_wreck(g(3.1, -2.1), 1.1, 1.0)
	# A bus, nose down into the sand by the arch.
	var bp := g(-1.9, -4.9)
	var bb := Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, -0.12)
	m._box(Vector3(0.62, 0.15, 0.17), Transform3D(bb, bp + Vector3(0, 0.05, 0)), "C9A24A")
	for k in 5:
		m._box(Vector3(0.07, 0.045, 0.172), Transform3D(bb, bp + Vector3(0, 0.05, 0) + bb * Vector3(-0.22 + k * 0.1, 0.035, 0)), "2A2624")
	for side in [-1.0, 1.0]:
		_tyre_pile(g(side * 1.95, 1.0), 4)
		_tyre_pile(g(side * 2.9, -1.5), 5)


func _near_bridge_wasteland() -> void:
	dead_tree(g(-1.95, -1.25), 1.1)
	dead_tree(g(2.6, 1.4), 1.2)
	_tumbleweed(g(-1.8, 0.75), 1.0)
	_tumbleweed(g(1.85, -0.8), 0.9)
	grass_tuft(g(-1.75, 0.7), 1.0)
	_drum_lying(g(2.1, 0.75), 0.6)
	_drum(g(-2.05, -0.95), 0.11)


func _tumbleweed(p: Vector3, s: float) -> void:
	sph(Vector3(0.14, 0.12, 0.14) * s, p + Vector3(0, 0.055 * s, 0), "A68B5B", 6)
	sph(Vector3(0.1, 0.09, 0.1) * s, p + Vector3(0.03, 0.07, 0.02) * s, "8E7448", 5)


func _blocked(xs: float, z: float) -> bool:
	if absf(z) < 0.85 or absf(xs) < edge(xs, z) + 0.22:
		return true
	for zone in [[-3.05, -2.2, 1.05], [-3.4, -3.95, 0.4], [2.0, -2.6, 0.3], [-2.95, -6.1, 0.8], [-1.9, -4.9, 0.45], [3.1, -2.1, 0.3]]:
		if Vector2(xs, z).distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	return false


func _scatter_wasteland() -> void:
	var placed := 0
	var tries := 0
	while placed < 160 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.6, 9.0)
		var z := rng.randf_range(-15.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z)
		if absf(h(xs + 0.06, z) - p.y) > 0.04 or absf(h(xs, z + 0.06) - p.y) > 0.04:
			continue
		p -= Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.75, 1.25)
		var k := rng.randf()
		if k < 0.22:
			_tumbleweed(p, s)
		elif k < 0.42:
			grass_tuft(p, s)
		elif k < 0.55:
			dead_tree(p, s)
		elif k < 0.7:
			desert_rock(p, s)
		elif k < 0.78:
			_drum(p, 0.11)
		elif k < 0.84:
			_drum_lying(p, rng.randf() * TAU)
		elif k < 0.9:
			_tyre_pile(p, rng.randi_range(1, 3))
		elif k < 0.95:
			saguaro(p, s * 0.9)
		else:
			_car_wreck(p, rng.randf() * TAU, s, rng.randf() < 0.3)
		placed += 1


# ---------------------------------------------------------------- roadside

## Instead of guard rails: half-buried tyres along the edges, leaning poles
## with sagging wires, a rusted weight sign and a hand-painted signpost.
func _wasteland_roadside() -> void:
	for side in [-1.0, 1.0]:
		for z in [-0.31, 0.31]:
			var px := 1.75
			while px < 2.9:
				var p := g(side * px, z)
				var b := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
				cyl(0.04, 0.026, p + Vector3(0, 0.02, 0), TYRE, 8, -1.0, b)
				px += 0.09 if px < 2.3 else rng.randf_range(0.1, 0.3)
		var tops := []
		for tx in [3.1, 5.3, 7.5]:
			var p := g(side * tx, -0.85)
			var lean := Basis(Vector3.BACK, rng.randf_range(-0.18, 0.18)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
			var hgt := 1.15 if tx != 5.3 else 0.55
			cyl(0.022, hgt, p + lean * Vector3(0, hgt / 2.0, 0), "6A5240", 6, -1.0, lean)
			if hgt > 1.0:
				box(Vector3(0.03, 0.025, 0.32), p + lean * Vector3(0, 1.08, 0), "6A5240")
				tops.append(p + lean * Vector3(0, 1.08, 0))
		if tops.size() == 2:
			for dz in [-0.13, 0.13]:
				var a: Vector3 = tops[0] + Vector3(0, 0.02, dz)
				var e: Vector3 = tops[1] + Vector3(0, 0.02, dz)
				var sag := (a + e) / 2.0 - Vector3(0, 0.35, 0)
				beam(a, sag, 0.004, "2E2A26", 4)
				beam(sag, e, 0.004, "2E2A26", 4)
	# The weight limit sign, rusted and full of holes.
	var sb := g(1.98, 0.47)
	var f := Vector3(0.3, 0, 0.95).normalized()
	var ub := upright_basis(f) * Basis(Vector3.BACK, 0.12)
	cyl(0.013, 0.54, sb + Vector3(0, 0.27, 0), "6E5A4A", 6)
	var c := sb + Vector3(0, 0.5, 0) + f * 0.02
	var disc := ub * Basis(Vector3.RIGHT, PI / 2.0)
	cyl(0.1, 0.008, c, "8A4B2A", 12, -1.0, disc)
	cyl(0.074, 0.006, c + f * 0.005, "C9BFA8", 12, -1.0, disc)
	for k in 5:
		sph(Vector3.ONE * 0.012, c + f * 0.009 + ub.x * rng.randf_range(-0.07, 0.07) + Vector3(0, rng.randf_range(-0.07, 0.07), 0), "2A2624", 5)
	label("5t", c + f * 0.0095, f, 60, Color("3A2A20"))
	# A crooked signpost of planks, painted by hand.
	var sp := g(-2.62, -0.8)
	box(Vector3(0.035, 0.74, 0.035), sp + Vector3(0, 0.37, 0), "6E5A4A", 0.08)
	var boards := [[signpost_labels[0], 0.64, -1.0, 0.3, 0.08], [signpost_labels[1], 0.52, 1.0, 0.38, -0.1]]
	for bd in boards:
		var length: float = bd[3]
		var dir: float = bd[2]
		var bb := Basis(Vector3.UP, 0.0 if dir > 0.0 else PI) * Basis(Vector3.BACK, bd[4])
		var cpos := sp + Vector3(dir * (length / 2.0 - 0.03), bd[1], 0.03)
		m._box(Vector3(length, 0.075, 0.016), Transform3D(bb, cpos), "9A8A78")
		label(bd[0], cpos + Vector3(0, 0, 0.0095), Vector3.BACK, 40, Color("8E2A1E"))
