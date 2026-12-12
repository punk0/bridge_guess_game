## The moon in the smooth style: soft grey ground with real craters, a dry
## canyon, a small base, a lander, a rover track with marker lights, and
## Earth in a starry sky. Reuses the smooth hills builder's terrain and helpers.
extends "res://world/hills_smooth.gd"

const DEPTH := 1.5            # how far the canyon floor is below the track
const REGOLITH := Color("A9ACB8")
const REGOLITH_2 := Color("9A9DAA")
const RAY := Color("CBCED8")
const CRATER_IN := Color("8F93A1")
const WALL := Color("8A8E9E")
const FLOOR := Color("737789")

var craters := []             # [x, z, radius]


func _init(model) -> void:
	super(model)
	x_start = 0.0
	z_start = -14.0


func build() -> void:
	rng.seed = 41
	noise.seed = 12
	noise.frequency = 0.25
	_place_craters()
	_terrain()
	_track()
	_track_side()
	_base()
	_lander()
	_near_bridge_moon()
	_scatter_rocks()
	_canyon_floor()
	_sky()


# ---------------------------------------------------------------- ground

## The ground curves away towards the back, so the horizon and the sky sit
## inside the view.
func drop(z: float) -> float:
	var d := minf(0.0, z + 0.8)
	return 0.035 * d * d


func edge(xs: float, z: float) -> float:
	var phase := 0.7 if xs > 0.0 else 3.6
	return 1.5 + 0.32 * sin(z * 0.5 + phase) * smoothstep(1.0, 3.5, absf(z))


func _place_craters() -> void:
	# Placed by hand near the bridge, where the strip looks.
	craters = [[-2.1, -1.5, 0.32], [-2.05, 1.35, 0.3], [2.2, 1.3, 0.3], [2.2, -1.95, 0.32],
		[-2.6, 2.6, 0.5], [2.6, 2.9, 0.42], [-3.0, -2.2, 0.35],
		# On the canyon floor.
		[0.05, 1.7, 0.38], [-0.45, -1.25, 0.26], [0.45, 2.9, 0.45], [0.15, -2.7, 0.32], [-0.3, 4.2, 0.5]]
	var tries := 0
	while craters.size() < 46 and tries < 2000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var r := rng.randf_range(0.2, 1.0) if rng.randf() < 0.85 else rng.randf_range(1.0, 1.8)
		var z := rng.randf_range(-12.0, 4.5)
		var xs := side * rng.randf_range(1.9 + r, 8.5)
		if absf(z) < 0.7 + r * 1.3:
			continue
		if absf(xs) < edge(xs, z) + r * 1.4:
			continue
		if Vector2(xs, z).distance_to(Vector2(-3.6, -3.4)) < 1.6 + r or Vector2(xs, z).distance_to(Vector2(2.0, -4.6)) < 0.9 + r:
			continue
		craters.append([xs, z, r])


## Height a crater adds at (xs, z): a bowl with a raised rim.
func _craters_h(xs: float, z: float) -> float:
	var y := 0.0
	for c in craters:
		var r: float = c[2]
		var d := Vector2(xs - c[0], z - c[1]).length() / r
		if d > 2.2:
			continue
		if d < 1.0:
			y += r * (-0.42 * (1.0 - d * d) + 0.13 * pow(d, 4.0))
		else:
			y += r * 0.13 * exp(-pow((d - 1.0) / 0.35, 2.0))
	return y


func _surface(xs: float, z: float) -> float:
	var x := absf(xs)
	var n1 := noise.get_noise_2d(xs * 0.45, z * 0.45)
	var n2 := noise.get_noise_2d(xs * 1.8 + 30.0, z * 1.8)
	var e := edge(xs, z)
	var away := smoothstep(0.5, 1.6, absf(z)) * smoothstep(e + 0.05, e + 0.7, x)
	var hills := smoothstep(-2.0, -8.0, z) * (0.5 + 0.5 * n1)
	return TOP - 0.004 + away * (0.08 + 0.1 * n1 + 0.04 * n2 + hills) + _craters_h(xs, z) * smoothstep(0.35, 0.7, absf(z)) - drop(z)


func h(xs: float, z: float) -> float:
	var x := across(xs, z)
	var floor_y := TOP - DEPTH - drop(z) + 0.06 * noise.get_noise_2d(xs * 2.0, z * 2.0) + _craters_h(xs, z)
	if x >= 1.5:
		return _surface(xs, z)
	# Canyon wall: steep near the top, easing out onto the floor.
	var t := smoothstep(0.95, 1.5, x)
	t = 1.0 - pow(1.0 - t, 1.6)
	return lerpf(floor_y, _surface(signf(xs) * edge(xs, z), z), t)


func _colour(xs: float, z: float) -> Color:
	var n2 := noise.get_noise_2d(xs * 1.2 + 50.0, z * 1.2)
	var col := REGOLITH.lerp(REGOLITH_2, clampf(0.5 + n2 * 1.5, 0.0, 1.0))
	var a := across(xs, z)
	if a < 1.5:
		var wall := FLOOR.lerp(WALL, smoothstep(0.95, 1.25, a))
		col = wall.lerp(col, smoothstep(1.4, 1.5, a))
	for c in craters:
		var r: float = c[2]
		var d := Vector2(xs - c[0], z - c[1]).length() / r
		if d < 1.0:
			col = col.lerp(col.darkened(0.28), smoothstep(0.95, 0.55, d))
		elif d < 2.0 and r > 0.4:
			col = col.lerp(RAY, (1.0 - (d - 1.0)) * 0.55)
	return col


# ---------------------------------------------------------------- track

## The rover track: a smoothed strip with wheel ruts and marker lights.
func _track() -> void:
	for side in [-1.0, 1.0]:
		var cx: float = side * 5.25
		box(Vector3(7.5, 0.01, 0.5), Vector3(cx, TOP - 0.003, 0), "C6C9D2", 0.0, false)
		for z in [-0.12, 0.12]:
			box(Vector3(7.5, 0.003, 0.05), Vector3(cx, TOP + 0.003, z), "999DAA", 0.0, false)


func _track_side() -> void:
	for side in [-1.0, 1.0]:
		var px := 1.75
		while px < 8.6:
			for z in [-0.32, 0.32]:
				var p := g(side * px, z)
				cyl(0.012, 0.11, p + Vector3(0, 0.055, 0), "5D6170", 8)
				sph(Vector3.ONE * 0.03, p + Vector3(0, 0.12, 0), "glow:FF9A3C", 10)
			px += 0.7
	# Weight limit for the bridge, and a warning on the far side.
	_round_sign(Vector3(1.98, 0, 0.5), Vector3(0.3, 0, 0.95), "5t")
	_triangle_sign(Vector3(-2.2, 0, -0.5), Vector3(-0.2, 0, 0.98))


# ---------------------------------------------------------------- base

func _base() -> void:
	var c := Vector3(-3.6, 0, -3.4)
	_dome(c, 0.6)
	_dome(c + Vector3(-1.2, 0, -0.7), 0.45)
	_dome(c + Vector3(0.9, 0, -1.2), 0.38)
	var a := g(c.x, c.z) + Vector3(0, 0.12, 0)
	var b := g(c.x - 1.2, c.z - 0.7) + Vector3(0, 0.1, 0)
	var d := g(c.x + 0.9, c.z - 1.2) + Vector3(0, 0.1, 0)
	beam(a, b, 0.09, "DADDE3", 14)
	beam(a, d, 0.08, "DADDE3", 14)
	# Airlock facing the track.
	var al := g(c.x + 0.15, c.z + 0.65)
	box(Vector3(0.32, 0.3, 0.3), al + Vector3(0, 0.15, 0), "DADDE3")
	box(Vector3(0.16, 0.22, 0.02), al + Vector3(0, 0.13, 0.155), "F08A2C")
	box(Vector3(0.02, 0.02, 0.02), al + Vector3(0.12, 0.26, 0.155), "glow:5CE07A", 0.0, false)
	# Solar panel field.
	for i in 3:
		for j in 2:
			var p := g(-5.0 + i * 0.62, -1.9 - j * 0.6)
			cyl(0.015, 0.25, p + Vector3(0, 0.125, 0), "8A8F9C", 8)
			m._box(Vector3(0.52, 0.015, 0.34), Transform3D(Basis(Vector3.RIGHT, 0.5), p + Vector3(0, 0.27, 0)), "2B4A8C")
			for k in 3:
				m._box(Vector3(0.006, 0.017, 0.34), Transform3D(Basis(Vector3.RIGHT, 0.5), p + Vector3(-0.17 + k * 0.17, 0.27, 0)), "6F8BC4", true, false)
	# Radio mast with a red light.
	var mp := g(-2.5, -4.6)
	cyl(0.025, 1.7, mp + Vector3(0, 0.85, 0), "C9CCD3", 8)
	for k in 4:
		box(Vector3(0.22 - k * 0.04, 0.012, 0.012), mp + Vector3(0, 0.45 + k * 0.35, 0), "C9CCD3")
	sph(Vector3.ONE * 0.06, mp + Vector3(0, 1.73, 0), "glow:FF3B2A", 10)
	# Dish.
	var dp := g(-5.3, -3.6)
	cyl(0.03, 0.4, dp + Vector3(0, 0.2, 0), "8A8F9C", 8)
	sph(Vector3(0.6, 0.16, 0.6), dp + Vector3(0, 0.5, 0), "E8EAEE", 20, Basis(Vector3.RIGHT, -0.7))
	cyl(0.008, 0.3, dp + Vector3(0, 0.58, 0.1), "8A8F9C", 6, -1.0, Basis(Vector3.RIGHT, -0.7))
	# Supply crates and tanks.
	for t in [[-2.75, -2.45, 0.0], [-2.5, -2.6, 0.6], [-2.65, -2.75, 0.3]]:
		box(Vector3(0.18, 0.15, 0.18), g(t[0], t[1]) + Vector3(0, 0.075, 0), "E0E3E8", t[2])
	for t in [[-5.0, -4.6], [-4.7, -4.8]]:
		cyl(0.12, 0.42, g(t[0], t[1]) + Vector3(0, 0.21, 0), "F2C230", 16)
		sph(Vector3.ONE * 0.24, g(t[0], t[1]) + Vector3(0, 0.42, 0), "F2C230", 16)


func _dome(at: Vector3, r: float) -> void:
	var p := g(at.x, at.z)
	sph(Vector3.ONE * r * 2.0, p - Vector3(0, r * 0.15, 0), "E8EAEE", 24)
	# A ring of windows round the dome.
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var n := Vector3(sin(a), 0.45, cos(a)).normalized()
		var wp := p - Vector3(0, r * 0.15, 0) + n * r * 0.99
		m._box(Vector3(r * 0.22, r * 0.12, 0.012), Transform3D(Basis.looking_at(-n), wp), "2C4C7A", true, false)
	cyl(r * 1.02, 0.05, p + Vector3(0, 0.0, 0), "B9BDC7", 24)


# ---------------------------------------------------------------- lander

func _lander() -> void:
	var c := Vector3(2.0, 0, -4.6)
	var p := g(c.x, c.z)
	# Landing pad.
	cyl(0.66, 0.02, p + Vector3(0, 0.005, 0), "9EA2AE", 32)
	cyl(0.58, 0.024, p + Vector3(0, 0.006, 0), "8C909C", 32)
	for k in 8:
		var a := TAU * k / 8.0
		sph(Vector3.ONE * 0.035, p + Vector3(sin(a) * 0.62, 0.03, cos(a) * 0.62), "glow:F2C230", 8)
	# Descent stage, legs and ascent stage.
	cyl(0.3, 0.26, p + Vector3(0, 0.45, 0), "D9A93A", 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var foot := p + Vector3(sin(a) * 0.55, 0.03, cos(a) * 0.55)
		beam(p + Vector3(sin(a) * 0.24, 0.5, cos(a) * 0.24), foot, 0.014, "B9BDC7")
		cyl(0.07, 0.02, foot, "B9BDC7", 12)
	box(Vector3(0.42, 0.3, 0.36), p + Vector3(0, 0.73, 0), "D4D7DE")
	box(Vector3(0.1, 0.1, 0.02), p + Vector3(0, 0.78, 0.18), "2C4C7A")
	cyl(0.012, 0.3, p + Vector3(0.12, 1.0, -0.05), "B9BDC7", 6)
	sph(Vector3(0.18, 0.05, 0.18), p + Vector3(0.12, 1.15, -0.05), "E8EAEE", 14)
	# Rover tracks curving from the track out to the pad.
	var a := Vector2(2.3, -0.38)
	var ctl := Vector2(2.6, -1.6)
	var b := Vector2(2.0, -4.0)
	for k in 16:
		var t := float(k) / 15.0
		var q := a.lerp(ctl, t).lerp(ctl.lerp(b, t), t)
		var dir := (ctl - a).lerp(b - ctl, t).normalized()
		var side := Vector2(-dir.y, dir.x)
		var yaw := -dir.angle()
		for o in [-0.075, 0.075]:
			var r: Vector2 = q + side * o
			box(Vector3(0.13, 0.003, 0.035), g(r.x, r.y) + Vector3(0, 0.002, 0), "8F93A1", yaw, false)


# ---------------------------------------------------------------- props

func astronaut(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	for lx in [-0.035, 0.035]:
		cyl(0.028, 0.14, p + r * Vector3(lx, 0.07, 0), "EEF0F3", 10)
	sph(Vector3(0.13, 0.17, 0.1), p + Vector3(0, 0.22, 0), "EEF0F3", 14, r)
	box(Vector3(0.11, 0.13, 0.06), p + r * Vector3(0, 0.23, -0.07), "D4D7DE", yaw)
	sph(Vector3.ONE * 0.11, p + Vector3(0, 0.36, 0), "EEF0F3", 16)
	sph(Vector3(0.08, 0.06, 0.05), p + r * Vector3(0, 0.365, 0.03), "D9A93A", 14, r)
	beam(p + r * Vector3(0.06, 0.28, 0), p + r * Vector3(0.12, 0.42, 0.02), 0.022, "EEF0F3", 8)
	beam(p + r * Vector3(-0.06, 0.28, 0), p + r * Vector3(-0.09, 0.15, 0.03), 0.022, "EEF0F3", 8)


func moon_rock(p: Vector3, s: float) -> void:
	var yaw := Basis(Vector3.UP, rng.randf() * TAU)
	sph(Vector3(0.3, 0.2, 0.24) * s, p + Vector3(0, 0.04 * s, 0), "8F93A1", 14, yaw)
	if rng.randf() < 0.6:
		sph(Vector3(0.14, 0.1, 0.12) * s, p + yaw * Vector3(0.16 * s, 0.01, 0.07 * s), "A3A6B2", 12, yaw)


func _near_bridge_moon() -> void:
	# Flag by the far end of the bridge.
	var fp := g(2.0, -0.85)
	cyl(0.008, 0.6, fp + Vector3(0, 0.3, 0), "E8EAF0", 6)
	box(Vector3(0.22, 0.13, 0.006), fp + Vector3(0.11, 0.53, 0), "F08A2C")
	box(Vector3(0.006, 0.006, 0.22), fp + Vector3(0.11, 0.6, 0), "E8EAF0", PI / 2.0)
	astronaut(g(2.55, -1.15), -0.5)
	moon_rock(g(-1.95, -0.9), 0.9)
	moon_rock(g(-2.0, 0.95), 0.7)
	moon_rock(g(1.95, 0.95), 0.6)
	moon_rock(g(2.4, 1.6), 1.0)
	# Footprints from the astronaut to the flag.
	for k in 6:
		var t := float(k) / 5.0
		var fx := lerpf(2.4, 2.05, t) + (0.025 if k % 2 == 0 else -0.025)
		var fz := lerpf(-1.1, -0.9, t)
		box(Vector3(0.05, 0.002, 0.03), g(fx, fz) + Vector3(0, 0.002, 0), "8F93A1", 0.3, false)


func _scatter_rocks() -> void:
	var placed := 0
	var tries := 0
	while placed < 130 and tries < 2500:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.5)
		var z := rng.randf_range(-11.0, 4.5)
		if absf(z) < 0.6 or absf(xs) < edge(xs, z) + 0.2:
			continue
		if Vector2(xs, z).distance_to(Vector2(-3.7, -3.5)) < 1.6 or Vector2(xs, z).distance_to(Vector2(2.0, -4.6)) < 0.8:
			continue
		moon_rock(g(xs, z) - Vector3(0, 0.02, 0), rng.randf_range(0.4, 1.3))
		placed += 1
	# Boulders on the canyon floor.
	for b in [[-0.6, -1.8, 1.4], [0.5, -3.2, 1.8], [0.2, 1.2, 1.2], [-0.8, 0.8, 0.9], [0.7, -0.5, 1.0], [-0.3, -5.0, 2.0]]:
		moon_rock(g(b[0], b[1]) - Vector3(0, 0.03, 0), b[2])


# ---------------------------------------------------------------- sky

func _sky() -> void:
	# Stars: one mesh of small unlit quads.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 520:
		var c := Vector3(rng.randf_range(-16, 16), rng.randf_range(-11, 5), rng.randf_range(-20, -12))
		var r := rng.randf_range(0.015, 0.045)
		var col := Color(1, 1, 1).lerp(Color("A9C4FF"), rng.randf())
		for v in [Vector3(-r, 0, 0), Vector3(0, r, 0), Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(r, 0, 0), Vector3(0, -r, 0)]:
			st.set_color(col)
			st.add_vertex(c + v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mi)
	# Earth: ocean, land and clouds.
	var ep := Vector3(-0.1, -2.9, -16.0)
	var er := 0.85
	sph(Vector3.ONE * er * 2.0, ep, "3D7FD9", 32)
	for l in [[0.3, 0.4, 0.45], [-0.45, -0.1, 0.38], [0.1, -0.5, 0.3], [-0.2, 0.55, 0.25]]:
		var n := Vector3(l[0], l[1], 1.0).normalized()
		sph(Vector3(l[2], l[2], 0.05) * 2.0 * er, ep + n * er * 0.985, "4FA35A", 16, Basis.looking_at(-n))
	for cl in [[0.0, 0.2, 0.5], [0.5, -0.2, 0.32], [-0.5, 0.35, 0.3], [0.2, -0.6, 0.35]]:
		var n := Vector3(cl[0], cl[1], 1.0).normalized()
		sph(Vector3(cl[2], cl[2] * 0.35, 0.04) * 2.0 * er, ep + n * er * 1.0, "F4F6FA", 16, Basis.looking_at(-n))


# ---------------------------------------------------------------- canyon floor

## The floor is most of the near view, so it gets its own small story:
## a robot rover sampling rocks, a ladder down the wall, and marker flags.
func _canyon_floor() -> void:
	# Robot rover with its wheel tracks.
	var rp := g(0.35, 1.15)
	var r := Basis(Vector3.UP, 0.5)
	box(Vector3(0.3, 0.09, 0.2), rp + Vector3(0, 0.11, 0), "E6E8EC", 0.5)
	box(Vector3(0.24, 0.015, 0.16), rp + Vector3(0, 0.16, 0), "2B4A8C", 0.5)
	for wx in [-0.11, 0.0, 0.11]:
		for wz in [-0.115, 0.115]:
			cyl(0.045, 0.03, rp + r * Vector3(wx, 0.045, wz), "4A4E5A", 12, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.008, 0.18, rp + r * Vector3(-0.1, 0.25, 0.05), "B9BDC7", 6)
	sph(Vector3.ONE * 0.05, rp + r * Vector3(-0.1, 0.34, 0.05), "E6E8EC", 10)
	sph(Vector3.ONE * 0.02, rp + r * Vector3(-0.1, 0.36, 0.08), "glow:5CC8FF", 8)
	beam(rp + r * Vector3(0.15, 0.12, 0), rp + r * Vector3(0.27, 0.06, 0.03), 0.01, "B9BDC7", 6)
	for k in 10:
		var t := float(k)
		var q := Vector2(0.35, 1.15) + Vector2(-cos(0.5), sin(0.5)) * (0.2 + t * 0.13) + Vector2(0.0, 0.02 * t * t * 0.1)
		for o in [-0.115, 0.115]:
			var w: Vector2 = q + Vector2(sin(0.5), cos(0.5)) * o
			box(Vector3(0.11, 0.003, 0.03), g(w.x, w.y) + Vector3(0, 0.002, 0), "5E6272", 0.5, false)
	# Sample flags.
	for f in [[-0.35, 0.45], [0.7, 0.2], [-0.15, 1.75], [0.55, -0.9]]:
		var fp := g(f[0], f[1])
		cyl(0.005, 0.16, fp + Vector3(0, 0.08, 0), "E8EAF0", 6)
		box(Vector3(0.06, 0.035, 0.004), fp + Vector3(0.03, 0.14, 0), "F08A2C")
	# Ladder down the left wall, from the track to the floor.
	var top := g(-1.42, 0.55) + Vector3(0, 0.02, 0)
	var bottom := g(-0.82, 0.55) + Vector3(0, 0.02, 0)
	for o in [-0.06, 0.06]:
		beam(top + Vector3(0, 0.15, o), bottom + Vector3(0, 0, o), 0.009, "F2C230", 6)
	for k in 10:
		var t := (float(k) + 0.5) / 10.0
		var at := top.lerp(bottom, t) + Vector3(0, 0.15 * (1.0 - t), 0)
		box(Vector3(0.01, 0.01, 0.12), at, "F2C230", 0.0, false)
	sph(Vector3.ONE * 0.035, top + Vector3(0, 0.2, 0.09), "glow:FF9A3C", 8)
	# More boulders, kept off the rover's path.
	for b in [[-0.7, 1.6, 0.7], [0.85, 1.7, 0.55], [-0.2, -0.3, 0.6], [0.95, -1.6, 0.8]]:
		moon_rock(g(b[0], b[1]) - Vector3(0, 0.03, 0), b[2])
