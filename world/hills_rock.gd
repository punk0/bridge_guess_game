## Rock in the river, the fourth place: a Highland glen. A rock stands in the
## river under the bridge (the scenario's pier, drawn by hills_smooth's
## _rock_stack) with white water round it and more rocks upstream; a waterfall
## comes down the right bank from a burn on the hill; a ruined castle stands on
## the left bank; Scots pines, birches and rowans, heather and bracken on the
## hills, grey outcrops. Highland cattle, a stag on the skyline, an eagle; a
## whitewashed croft with a peat stack and smoke from its chimney; a walker;
## a kayaker below the bridge. A cool, misty light (the scenario's `light`).
## Built on hills_mill.gd's helpers (its dry-stone walls among them).
extends "res://world/hills_mill.gd"

const G_GRASS_A := Color("7FAE55")
const G_GRASS_B := Color("6A9A48")
const G_MEADOW := Color("94B862")
const HEATHER := Color("7E5A8C")
const BRACKEN := Color("A8743E")
const CASTLE_STONE := ["A49E92", "958F84", "B0AA9E", "8C877C"]
const PINE_LEAF := ["2F5A3A", "36673F", "2A5234"]
const FOAM := "F2FAFC"

const CASTLE := Vector2(-3.0, -3.3)
const CROFT := Vector2(3.6, -4.2)
const FALL_Z := -1.95
const FALL_SIDE := -1.0         # the left bank: in the sun
## Places scenery keeps out of: [x, z, radius].
const R_ZONES := [
	[-3.0, -3.3, 1.05],              # the castle
	[3.6, -4.2, 0.75],               # the croft
	[4.25, -3.85, 0.3],              # the peat stack
	[-2.7, -2.0, 0.35], [-3.4, -2.2, 0.35], [-4.3, -2.35, 0.35], [-5.2, -2.7, 0.35],    # the burn
	[5.0, -1.8, 0.3],                # the walker
	[3.05, 1.5, 0.3],                # the rowan in front
]
const COWS_H := [[5.7, -2.7, 0.6], [6.4, -3.2, 2.2], [5.2, -3.15, 4.0], [5.9, -5.6, 1.4], [6.6, -6.1, 3.2]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 71
	noise.seed = 43
	noise.frequency = 0.25
	fence_rails = false
	signpost_labels = ["Glen Road", "Falls"]
	_terrain()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_walls()
	_piers()
	_rapids()
	_waterfall()
	_castle()
	_croft()
	_highland_cows()
	_stag()
	_walker()
	_near_bridge()
	_pinewood()
	_scatter()
	_foreground()
	_shore()
	_kayak()
	_eagle()
	_clouds()
	_outcrops()
	_crags()


func water_args() -> Array:
	var a := super.water_args()
	a[2] = Color("3F8EA3")
	return a


# ---------------------------------------------------------------- ground

## Muted hill grass, with heather and bracken on the slopes away from the
## river, and grey scree.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := G_GRASS_A.lerp(G_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(G_MEADOW, smoothstep(0.15, 0.4, n3))
	var away := smoothstep(half + 0.6, half + 1.4, across(xs, z)) * smoothstep(-1.4, -2.4, z)
	if away > 0.0:
		var n5 := noise.get_noise_2d(wx * 0.55 + 200.0, z * 0.55)
		var n6 := noise.get_noise_2d(wx * 2.4 - 30.0, z * 2.4)
		g = g.lerp(HEATHER, away * smoothstep(0.12, 0.22, n5 + 0.08 * n6))
		g = g.lerp(BRACKEN, away * smoothstep(-0.2, -0.3, n5 + 0.08 * n6))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := Color("A9A595").lerp(Color("7E7468"), smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


## The abutments in dressed stone: concrete was the colour of the crag around
## it, and its seams looked like scratches in the rock.
func _flush_abutments() -> void:
	var bottom := bed_y - 0.05
	for side in [-1.0, 1.0]:
		var top := top_at(side) - 0.012
		box(Vector3(0.45, top - bottom, 0.74), Vector3(side * (half + 0.225), (top + bottom) / 2.0, 0), "9E9687")
		box(Vector3(0.05, 0.03, 0.78), Vector3(side * (half + 0.02), top - 0.01, 0), "CFC8B6")
		_stone_face(Vector3(side * half, bottom, -0.37), Vector3(0, 0, 1), 0.74, top - bottom - 0.025, Vector3(-side, 0, 0))
		for z in [-0.37, 0.37]:
			box(Vector3(0.6, top - bottom + 0.03, 0.06), Vector3(side * (half + 0.3), bottom + (top - bottom + 0.03) / 2.0, z), "9E9687")
			box(Vector3(0.62, 0.02, 0.08), Vector3(side * (half + 0.3), top + 0.025, z), "CFC8B6")
		# The near wing wall's outer face, which the cards see.
		_stone_face(Vector3(side * half, bottom, 0.4), Vector3(side, 0, 0), 0.6, top - bottom + 0.015, Vector3(0, 0, 1))


## Steep ground is bare grey crag, the steeper the more.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var crag := smoothstep(0.72, 0.42, n.y)
	if crag <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 3.0 + 9.0, mid.y * 3.0 + mid.z * 3.0)
	return c.lerp(Color("7C807B").lerp(Color("96968C"), 0.5 + k), crag * 0.85)


# ---------------------------------------------------------------- river

## White water: round the rock under the bridge, and over rocks upstream.
func _rapids() -> void:
	for p: Dictionary in piers:
		# A cushion of foam on the upstream end, a wake trailing downstream.
		for k in 16:
			var a := rng.randf_range(-PI * 0.9, -PI * 0.1)
			var r := rng.randf_range(0.28, 0.42)
			_bit(Vector3(rng.randf_range(0.08, 0.16), 0.025, rng.randf_range(0.05, 0.09)),
				Vector3(p.x + cos(a) * r * 0.9, water_y + 0.012, -0.6 + sin(a) * r * 0.5), FOAM)
		for sg in [-1.0, 1.0]:
			for k in 9:
				var t := k / 8.0
				_bit(Vector3(0.12, 0.02, 0.06), Vector3(p.x + sg * (0.3 + t * 0.55), water_y + 0.01, 0.5 + t * 1.1 + rng.randf_range(-0.05, 0.05)),
					FOAM if k % 2 == 0 else "CDEBF2", Basis(Vector3.UP, sg * 0.5))
		for sg in [-1.0, 1.0]:
			for k in 8:
				_bit(Vector3(rng.randf_range(0.07, 0.13), 0.02, rng.randf_range(0.05, 0.08)),
					Vector3(p.x + sg * rng.randf_range(0.3, 0.42), water_y + 0.012, rng.randf_range(-0.55, 0.45)), FOAM)
	# Rocks across the river upstream, white water over and below them.
	for r in [[-0.9, -3.6, 0.22], [-0.35, -3.9, 0.16], [0.55, -3.5, 0.2], [1.05, -3.8, 0.15], [0.2, -5.6, 0.24], [-0.7, -6.2, 0.18], [0.9, -6.4, 0.2]]:
		var p := Vector3(centre(r[1]) + r[0], water_y, r[1])
		boulder(p, r[2], ["8F9390", "A3A6A2", "7E8280"][rng.randi() % 3])
		for k in 5:
			_bit(Vector3(rng.randf_range(0.08, 0.15), 0.02, rng.randf_range(0.05, 0.08)),
				p + Vector3(rng.randf_range(-0.2, 0.2), 0.012, rng.randf_range(0.05, 0.3)), FOAM)


## A burn comes off the hill on the left and falls down the bank into the
## river: a sheet of water down the face, broken white water over it, spray
## and foam at the foot.
func _waterfall() -> void:
	var sd := FALL_SIDE
	var e := sd * edge(sd, FALL_Z)
	var we := water_edge(sd, FALL_Z)
	var prev := Vector3.ZERO
	var steps := 12
	for s in steps + 1:
		var x := lerpf(e - sd * 0.06, we + sd * 0.02, float(s) / steps)
		var p := Vector3(x - sd * 0.03, maxf(h(x, FALL_Z), water_y) + 0.02, FALL_Z)
		if prev != Vector3.ZERO:
			var bx := (p - prev).normalized()
			var by := Vector3.BACK.cross(bx).normalized()
			if by.x * sd < 0.0:
				by = -by
			var bs := Basis(bx, by, bx.cross(by).normalized())
			var mid := (p + prev) / 2.0
			var length := p.distance_to(prev) + 0.012
			m._box(Vector3(length, 0.012, 0.24), Transform3D(bs, mid), "DFF2F7", true, false)
			for k in 4:
				var off := rng.randf_range(-0.1, 0.1)
				_bit(Vector3(length * rng.randf_range(0.8, 1.3), 0.03, rng.randf_range(0.04, 0.08)),
					mid + by * 0.012 + Vector3(0, 0, off), FOAM, bs)
		prev = p
	for k in 18:
		_bit(Vector3(rng.randf_range(0.08, 0.16), rng.randf_range(0.03, 0.07), rng.randf_range(0.06, 0.12)),
			Vector3(we - sd * rng.randf_range(0.0, 0.35), water_y + 0.02, FALL_Z + rng.randf_range(-0.2, 0.2)), FOAM)
	_bit(Vector3(0.6, 0.02, 0.45), Vector3(we - sd * 0.25, water_y + 0.008, FALL_Z), "CDEBF2")
	# The burn above the fall, back up the hill between stones.
	var pts := [Vector2(e - sd * 0.02, FALL_Z), Vector2(e + sd * 0.6, FALL_Z - 0.05), Vector2(e + sd * 1.3, FALL_Z - 0.25),
		Vector2(e + sd * 2.2, FALL_Z - 0.4), Vector2(e + sd * 3.1, FALL_Z - 0.75), Vector2(e + sd * 3.9, FALL_Z - 1.2)]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n_seg := ceili(a.distance_to(b) / 0.12)
		for s in n_seg:
			var q := a.lerp(b, (s + 0.5) / n_seg)
			var gp := g(q.x, q.y)
			var dir := (b - a).normalized()
			box(Vector3(0.14, 0.012, 0.09), gp + Vector3(0, 0.008, 0), "6FB2C8", -atan2(dir.y, dir.x), false)
			if rng.randf() < 0.35:
				_bit(Vector3(0.05, 0.03, 0.04), gp + Vector3(dir.y, 0, -dir.x) * rng.randf_range(-0.07, 0.07) + Vector3(0, 0.015, 0), "9EA2A0")


## Fewer reeds than a lowland river; stones and a dipper's rock.
func _shore() -> void:
	for side in [-1.0, 1.0]:
		var z := -9.0
		while z < 4.8:
			if absf(z) > 0.7 and rng.randf() < 0.22 and absf(z - FALL_Z) > 0.6:
				var we := water_edge(side, z)
				reeds(Vector3(we + side * rng.randf_range(-0.04, 0.03), water_y - 0.02, z), rng.randf_range(0.7, 1.0))
			z += rng.randf_range(0.35, 0.8)


## A kayaker in a red kayak below the bridge, paddling up into the eddy
## behind the rock.
func _kayak() -> void:
	var p := Vector3(0.75, water_y, 1.7)
	var r := Basis(Vector3.UP, 2.0)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.34, 0.05, 0.065), p + Vector3(0, 0.02, 0), "D8382C", 12, r)
	sph(Vector3(0.05, 0.02, 0.045), p + Vector3(0, 0.05, 0), "2E2A28", 8, r)
	sph(Vector3(0.05, 0.07, 0.045), p + Vector3(0, 0.1, 0), "2F6AA8", 8, r)
	sph(Vector3.ONE * 0.036, p + Vector3(0, 0.17, 0), "E8B98F", 8)
	sph(Vector3(0.042, 0.026, 0.042), p + Vector3(0, 0.19, 0), "F2C230", 8)
	var side := fwd.cross(Vector3.UP)
	var a := p + Vector3(0, 0.12, 0) + side * 0.2 + fwd * 0.03
	var b := p + Vector3(0, 0.08, 0) - side * 0.2 - fwd * 0.03
	beam(a, b, 0.005, "2E2A28", 4)
	_bit(Vector3(0.05, 0.01, 0.025), b - side * 0.02 - Vector3(0, 0.03, 0), "F2C230", r)
	_bit(Vector3(0.05, 0.01, 0.025), a + side * 0.02, "F2C230", r)
	for k in 4:
		_bit(Vector3(0.1, 0.015, 0.04), p - fwd * (0.3 + k * 0.12) + side * (0.05 * (k % 2 * 2 - 1)) + Vector3(0, 0.008, 0), FOAM, r)


# ---------------------------------------------------------------- buildings

## A ruined tower house on the left bank: four walls standing to broken
## tops, dark windows and slits, a stretch of curtain wall, rubble and ivy.
func _castle() -> void:
	var p := g(CASTLE.x, CASTLE.y) - Vector3(0, 0.04, 0)
	var yaw := 0.25
	var r := Basis(Vector3.UP, yaw)
	var w := 0.6
	var th := 1.15
	var t := 0.08
	for f in 4:
		var fb := r * Basis(Vector3.UP, f * PI / 2.0)
		var strips := 6
		for s in strips:
			var u := -w / 2.0 + (s + 0.5) * w / strips
			var hh := th
			if f == 1 or f == 2:
				# The back corner is broken down.
				hh = th * (1.0 - 0.45 * smoothstep(0.0, 1.0, (u + w / 2.0) / w) * (0.6 + 0.4 * rng.randf()))
			else:
				hh = th - (0.12 * rng.randf() if s % 2 else 0.0)
			m._box(Vector3(w / strips + 0.004, hh, t), Transform3D(fb, p + fb * Vector3(u, hh / 2.0, w / 2.0 - t / 2.0)),
				CASTLE_STONE[(f + s) % 4])
		# Windows and slits on each face.
		var out := fb * Vector3(0, 0, 1)
		for wy in [0.35, 0.7]:
			if f != 2:
				m._box(Vector3(0.06 if wy > 0.5 else 0.03, 0.12, 0.012), Transform3D(fb, p + fb * Vector3(0.0, wy, w / 2.0 + 0.002)), "2A2826", true, false)
	# Corbels along the top of the standing front.
	for k in 7:
		m._box(Vector3(0.05, 0.04, 0.04), Transform3D(r, p + r * Vector3(-0.27 + k * 0.09, th - 0.03, w / 2.0 + 0.015)), "B0AA9E")
	# A stretch of curtain wall to the river side, broken off, and rubble.
	for k in 5:
		var hh := 0.42 - 0.07 * k + rng.randf_range(-0.03, 0.03)
		var at := p + r * Vector3(w / 2.0 + 0.1 + k * 0.17, 0, 0.1)
		var gy := g(at.x, at.z).y
		m._box(Vector3(0.18, hh + 0.08, 0.07), Transform3D(r, Vector3(at.x, gy + hh / 2.0 - 0.02, at.z)), CASTLE_STONE[k % 4])
	for k in 10:
		var at := p + r * Vector3(rng.randf_range(-0.2, 0.6), 0, rng.randf_range(-0.55, -0.32))
		boulder(g(at.x, at.z), rng.randf_range(0.05, 0.12), CASTLE_STONE[k % 4])
	# Ivy on the walls.
	for k in 12:
		var at := Vector3(rng.randf_range(-0.28, 0.28), rng.randf_range(0.05, 0.6), w / 2.0 + 0.01)
		_bit(Vector3(0.09, 0.12, 0.03), p + r * at, ["3F6E34", "4C7E3C"][k % 2], r)
	# A rowan beside it.
	rowan(g(CASTLE.x + 0.75, CASTLE.y + 0.55), 0.9)


## A whitewashed croft on the right, slate roof, smoke from the chimney, a
## peat stack and a few hens.
func _croft() -> void:
	_cottage(CROFT, -0.2, "F4F2EC", "4E5862", "2F5A7A")
	var fr := Transform3D(Basis(Vector3.UP, -0.2), g(CROFT.x, CROFT.y))
	var ch := fr * Vector3(0.28, 0.5, -0.05)
	for k in 5:
		sph(Vector3.ONE * (0.05 + k * 0.022), ch + Vector3(-0.04 * k, 0.22 + k * 0.1, 0.02 * k), "D8DCE0", 8)
	var ps := g(4.25, -3.85)
	for k in 3:
		for j in 3 - k:
			box(Vector3(0.1, 0.05, 0.08), ps + Vector3(-0.1 + j * 0.1 + k * 0.05, 0.025 + k * 0.05, 0), ["4A3B2E", "5A4636", "3F3228"][(j + k) % 3], 0.3)
	for k in 3:
		var at := g(CROFT.x + rng.randf_range(-0.4, 0.4), CROFT.y + rng.randf_range(0.45, 0.65))
		var rr := Basis(Vector3.UP, rng.randf() * TAU)
		_bit(Vector3(0.06, 0.045, 0.04), at + Vector3(0, 0.035, 0), "B5652E", rr)
		_bit(Vector3(0.028, 0.03, 0.025), at + rr * Vector3(0.03, 0.065, 0), "B5652E", rr)


# ---------------------------------------------------------------- animals

func _highland_cows() -> void:
	for c in COWS_H:
		_highland(g(c[0], c[1]), c[2])


## Shaggy, ginger, with long horns.
func _highland(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	var coat := "B5652E"
	sph(Vector3(0.3, 0.17, 0.17), p + Vector3(0, 0.17, 0), coat, 10, r)
	sph(Vector3(0.2, 0.12, 0.18), p + r * Vector3(-0.05, 0.13, 0), "A85A28", 8, r)
	var head := p + fwd * 0.2 + Vector3(0, 0.16, 0)
	sph(Vector3(0.1, 0.09, 0.09), head, "A85A28", 8, r)
	sph(Vector3(0.05, 0.05, 0.08), head + Vector3(0, 0.05, 0), "C9783A", 6, r)
	for sz in [-1.0, 1.0]:
		var side := r * Vector3(0, 0, sz)
		beam(head + side * 0.05 + Vector3(0, 0.04, 0), head + side * 0.16 + Vector3(0, 0.1, 0) + fwd * 0.02, 0.008, "E8DCC0", 4)
	for lx in [-0.1, 0.1]:
		for lz in [-0.06, 0.06]:
			cyl(0.018, 0.1, p + r * Vector3(lx, 0.05, lz), "8E4A22", 5)


## A red deer stag on the skyline on the left.
func _stag() -> void:
	var p := g(-5.6, -7.6)
	var r := Basis(Vector3.UP, 0.4)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.2, 0.09, 0.08), p + Vector3(0, 0.22, 0), "7A4A2E", 8, r)
	beam(p + fwd * 0.12 + Vector3(0, 0.25, 0), p + fwd * 0.18 + Vector3(0, 0.38, 0), 0.03, "7A4A2E", 5)
	sph(Vector3(0.07, 0.04, 0.04), p + fwd * 0.22 + Vector3(0, 0.39, 0), "6E4228", 6, r)
	for sz in [-1.0, 1.0]:
		var side := r * Vector3(0, 0, sz)
		var base := p + fwd * 0.18 + Vector3(0, 0.42, 0) + side * 0.02
		var tip := base + Vector3(0, 0.15, 0) + side * 0.08 - fwd * 0.03
		beam(base, tip, 0.006, "D8C8A8", 3)
		beam(base.lerp(tip, 0.5), base.lerp(tip, 0.5) + fwd * 0.05 + Vector3(0, 0.04, 0), 0.004, "D8C8A8", 3)
	for lx in [-0.12, 0.12]:
		for lz in [-0.035, 0.035]:
			cyl(0.012, 0.18, p + r * Vector3(lx, 0.09, lz), "6E4228", 5)


## A golden eagle high over the glen.
func _eagle() -> void:
	var c := Vector3(1.2, 2.6, -9.0)
	for sg in [-1.0, 1.0]:
		m._box(Vector3(0.38, 0.012, 0.09), Transform3D(Basis(Vector3.BACK, sg * 0.12), c + Vector3(sg * 0.19, 0.02, 0)), "4A3B2E", true, false)
	_bit(Vector3(0.12, 0.04, 0.05), c, "5A4636")


## A walker with a red jacket and a rucksack, on the hill on the right, by
## a marker post.
func _walker() -> void:
	var p := g(5.0, -1.8)
	var face := Vector3(-0.6, 0, -1).normalized()
	var r := upright_basis(face)
	for lx in [-0.025, 0.025]:
		cyl(0.014, 0.12, p + r * Vector3(lx, 0.06, 0), "3A4A5A", 5)
	sph(Vector3(0.05, 0.08, 0.04), p + Vector3(0, 0.18, 0), "C8302A", 8, r)
	box(Vector3(0.07, 0.09, 0.05), p + r * Vector3(0, 0.19, -0.04), "2F5A3A", atan2(face.x, face.z))
	sph(Vector3.ONE * 0.032, p + Vector3(0, 0.28, 0), "E8B98F", 6)
	beam(p + r * Vector3(0.05, 0.2, 0.0), p + r * Vector3(0.08, 0.0, 0.05), 0.004, "8A9196", 3)
	var mp := g(5.3, -1.6)
	box(Vector3(0.03, 0.2, 0.03), mp + Vector3(0, 0.1, 0), "7A5A3E")
	box(Vector3(0.032, 0.03, 0.032), mp + Vector3(0, 0.18, 0), "F2C230", 0.0, false)


# ---------------------------------------------------------------- plants

## A Scots pine: a tall bare orange trunk, flat dark crowns up top.
func scots_pine(p: Vector3, s: float) -> void:
	cyl(0.035 * s, 0.85 * s, p + Vector3(0, 0.425 * s, 0), "A05A36", 6, 0.024 * s)
	var n := 3 + rng.randi() % 2
	for k in n:
		var at := p + Vector3(rng.randf_range(-0.12, 0.12) * s, (0.72 + 0.12 * k) * s, rng.randf_range(-0.1, 0.1) * s)
		sph(Vector3(rng.randf_range(0.22, 0.32), 0.1, rng.randf_range(0.2, 0.28)) * s, at, PINE_LEAF[k % 3], 7)


## A rowan: a small round tree with red berries.
func rowan(p: Vector3, s: float) -> void:
	cyl(0.03 * s, 0.35 * s, p + Vector3(0, 0.175 * s, 0), "6E6058", 6)
	sph(Vector3(0.28, 0.26, 0.28) * s, p + Vector3(0, 0.48 * s, 0), "6DA046", 8)
	sph(Vector3(0.2, 0.18, 0.2) * s, p + Vector3(0.1 * s, 0.58 * s, 0.04 * s), "7AAE4E", 8)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		_bit(Vector3.ONE * 0.045 * s, p + Vector3(cos(a) * 0.24 * s, 0.45 * s, sin(a) * 0.24 * s), "D8382C")


## Gorse: a dark bush covered in yellow.
func gorse(p: Vector3, s: float) -> void:
	sph(Vector3(0.22, 0.15, 0.2) * s, p + Vector3(0, 0.07 * s, 0), "3F6E34", 7)
	for k in 5:
		_bit(Vector3.ONE * 0.05 * s, p + Vector3(rng.randf_range(-0.15, 0.15) * s, (0.1 + rng.randf() * 0.08) * s, rng.randf_range(-0.13, 0.13) * s), "F2C230")


## Pine woods on the left hills behind the castle and on the right far back.
func _pinewood() -> void:
	for wood in [[-6.0, -5.6, 1.6, 26], [5.2, -8.6, 1.7, 22], [-2.6, -9.6, 1.2, 14]]:
		var placed := 0
		var tries := 0
		while placed < wood[3] and tries < 300:
			tries += 1
			var a := rng.randf() * TAU
			var rr: float = sqrt(rng.randf()) * wood[2]
			var xs: float = wood[0] + cos(a) * rr
			var z: float = wood[1] + sin(a) * rr * 0.8
			if _blocked(xs, z):
				continue
			scots_pine(g(xs, z) - Vector3(0, 0.02, 0), rng.randf_range(0.85, 1.2))
			placed += 1


func _crags() -> void:
	# Bigger grey crags on the hillsides.
	for c in [[-4.4, -6.6, 0.5], [6.2, -4.6, 0.45], [-6.8, -3.6, 0.4], [3.0, -7.2, 0.4]]:
		var p := g(c[0], c[1]) - Vector3(0, 0.05, 0)
		var s: float = c[2]
		boulder(p, s)
		boulder(p + Vector3(s * 0.5, -0.05, s * 0.15), s * 0.7, "8F9390")
		boulder(p + Vector3(-s * 0.4, -0.04, -s * 0.3), s * 0.6, "B0B3AE")


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	scots_pine(g(-2.5, -1.45), 1.05)
	gorse(g(-2.35, -0.95), 0.9)
	rock(g(-2.7, -1.15), 1.0)
	birch(g(2.55, -1.35), 1.0)
	rock(g(2.4, -0.95), 0.9)
	gorse(g(2.8, -1.05), 0.9)
	rock(g(-2.6, 0.95), 0.8)
	gorse(g(-3.0, 1.2), 1.0)
	gorse(g(2.8, 1.05), 0.8)
	rowan(g(3.05, 1.5), 1.0)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	for zone in R_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for c in COWS_H:
		if p.distance_to(Vector2(c[0], c[1])) < 0.3:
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
		if z > 0.9:
			if absf(xs) < 3.4:
				k = maxf(k, 0.55)
			s *= 0.85
		if k < 0.22:
			scots_pine(p, s)
		elif k < 0.36:
			birch(p, s)
		elif k < 0.44:
			rowan(p, s)
		elif k < 0.6:
			gorse(p, s)
		elif k < 0.78:
			rock(p, s * 0.9)
		elif k < 0.86:
			boulder(p, s * 0.18)
		else:
			flowers(p, s * 0.8)
		placed += 1
