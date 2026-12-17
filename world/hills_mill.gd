## Mill river, level 2's place: the Green hills valley again, but another
## stretch of it, so the first two levels don't look like the same spot. An
## old stone watermill on the left bank, built into it at the water, its wheel
## turning in the river; a weir across the river just above it; the miller's
## cottage; a village and a church on the hill behind the right bank;
## an apple orchard, cows, hedged fields and dry-stone walls; poplars by the
## water, swans and an angler. The river turns left upstream (Brook's turns
## right; see the scenario's `bend`), and the ground comes from other noise.
## Built as Brook's valley is (world/hills_faceted.gd, hills_smooth.gd): the
## road, its furniture and the abutments are theirs.
extends "res://world/hills_land.gd"

const STONE := ["BDB5A6", "AFA796", "C6BFB0", "A39C8D"]
const SLATE := "5A646E"
const TIMBER := "7A5A3E"
const WET_TIMBER := "5A4430"
const HEDGE := ["4C8F38", "58A043", "467F33"]
const POPLAR := ["4E8C3A", "5C9B42"]
const BEECH := ["7B3F45", "8C4A50", "6E3940"]
const MILL_WATER := "5AAFC6"
## Its grass: a touch more golden than Brook's (late summer, low sun).
const M_GRASS_A := Color("93C356")
const M_GRASS_B := Color("7DAE45")
const M_MEADOW := Color("BBD46A")
## Field colours of the patchwork on the hills ("": plain grass).
const FIELDS := ["", "A9D46B", "C9D36C", "DCC77C", "7FB34C", "", "B9CF6A", "E2CD86"]
const FIELD_ANGLE := 0.3
const FIELD_SIZE := Vector2(1.7, 1.35)

## The mill's middle along the river (its z), and its wheel's radius.
const MILL := Vector2(-1.55, -3.5)
const WHEEL_R := 0.32
## Places scenery keeps out of: [x, z, radius].
const ZONES := [
	[-1.9, -3.5, 0.6],             # the mill
	[-3.15, -3.75, 0.62],          # the miller's cottage
	[-2.3, -3.45, 0.42],           # the cart and sacks
	[3.55, -5.55, 0.62], [4.65, -6.15, 0.62], [5.85, -5.5, 0.62], [4.2, -7.1, 0.6],    # cottages
	[2.3, -9.3, 1.25],             # the church and its yard
	[3.05, 1.5, 0.55],             # the bench and lamp
	[-2.45, 0.6, 0.2],             # the milestone
]
const COWS := [[-4.4, -5.6, 0.4, 0], [-5.05, -6.2, 2.3, 0], [-3.9, -6.75, 4.1, 1], [-5.7, -5.35, 1.2, 0],
	[-4.85, -7.3, 5.6, 0], [-6.25, -6.7, 3.0, 1]]


## Stones standing in the river: [share of the half width, z, size].
const M_STREAM := [[0.32, -2.3, 0.2], [-0.35, -5.8, 0.28], [0.2, -7.0, 0.3], [-0.6, 1.6, 0.14], [0.58, -1.5, 0.13], [0.1, -3.2, 0.16]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 41
	noise.seed = 17
	noise.frequency = 0.25
	fence_rails = false
	signpost_labels = ["Mill Lane", "Village"]
	keep_out = ZONES
	cover_cols = ["8FC04C", "A0CB58", "7FB044", "BCD26A"]
	_rich_start(41, M_STREAM)
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_walls()
	_mill()
	_weir()
	_village()
	_church()
	_orchard()
	_cows()
	_hedges()
	_poplars()
	_river_details()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()
	_edge_stones(-9.0, 4.6)
	_far_wood(-9.0, 9.0, -17.0, -11.5, 60, ["B3D08A", "C2D998", "A6C680", "CCDDA2"])
	_cover_r(380, -8.5, 3.4)
	_cover_r(120, 0.5, 2.6, 0.75, 1.15)
	grow()


func _face_colour(mid: Vector3, n: Vector3) -> Color:
	if not rich:
		return super(mid, n)
	return _bank_face(_colour(mid.x, mid.z), mid, n, Color("E0CBA4"), Color("CCB088"), Color("D8D2BE"), Color("8CB84A"))


func _rock_depth(_side: float, _p: Vector3) -> float:
	return 0.085


## A small round thing that casts no shadow and has few faces: foam, apples.
func _bit(size: Vector3, pos: Vector3, key: String, rot := Basis()) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 3
	m._add(mesh, Transform3D(rot * Basis.from_scale(size), pos), key, false)


func water_args() -> Array:
	var a := super.water_args()
	a[2] = Color("46A8B2")
	return a


# ---------------------------------------------------------------- ground

## Brook's ground colours, but with a patchwork of hedged fields on the hills
## at the back instead of its wheat.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var x := absf(xs)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := M_GRASS_A.lerp(M_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(M_MEADOW, smoothstep(0.15, 0.4, n3))
	var back := _field_mask(xs, z)
	if back > 0.0:
		var f := _field(wx, z)
		if f != "":
			g = g.lerp(Color(f), back)
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := PEBBLE.lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


## How much of the field patchwork shows at (xs, z), in river coordinates:
## the hills at the back, away from the river.
func _field_mask(xs: float, z: float) -> float:
	return smoothstep(-2.6, -3.6, z) * smoothstep(half + 0.9, half + 1.6, across(xs, z))


## The fields' grid, turned a little off the road: (u, v) in field cells.
func _field_uv(xs: float, z: float) -> Vector2:
	var c := cos(FIELD_ANGLE)
	var s := sin(FIELD_ANGLE)
	return Vector2((xs * c + z * s) / FIELD_SIZE.x, (-xs * s + z * c) / FIELD_SIZE.y)


func _from_field_uv(uv: Vector2) -> Vector2:
	var c := cos(FIELD_ANGLE)
	var s := sin(FIELD_ANGLE)
	var u := uv.x * FIELD_SIZE.x
	var v := uv.y * FIELD_SIZE.y
	return Vector2(u * c - v * s, u * s + v * c)


static func _cell_hash(a: int, b: int) -> int:
	return posmod(a * 73856093 ^ b * 19349663, 1000003)


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return FIELDS[_cell_hash(floori(uv.x), floori(uv.y)) % FIELDS.size()]


## Hedges along the fields' edges, with now and then a tree in them; some
## edges are left open.
func _hedges() -> void:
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
						tree(p - Vector3(0, 0.01, 0), rng.randf_range(0.75, 0.95))
						continue
					if rich:
						var q2 := _from_field_uv(uv + (Vector2(0, 0.21 / FIELD_SIZE.y) if dir == 0 else Vector2(0.21 / FIELD_SIZE.x, 0)))
						_big.append(["_hedge_r", p, g(q2.x, q2.y), Color(_hedge_key())])
						continue
					sph(Vector3(0.36, rng.randf_range(0.19, 0.24), 0.19), p + Vector3(0, 0.07, 0),
						HEDGE[rng.randi() % HEDGE.size()], 6, Basis(Vector3.UP, yaw))


# ---------------------------------------------------------------- road

func _hedge_key() -> String:
	return ["57993F", "63A648", "4F8C3A"][rng.randi() % 3]


## Dry-stone walls behind the road, where Brook has a wooden fence.
func _walls() -> void:
	for side in [-1.0, 1.0]:
		var fx := 2.9
		while fx < 8.9:
			var l := rng.randf_range(0.17, 0.26)
			var p := g(side * (fx + l / 2.0), -0.63)
			var lean := rng.randf_range(-0.04, 0.04)
			box(Vector3(l, 0.07, 0.11), p + Vector3(0, 0.025, 0), STONE[rng.randi() % STONE.size()], lean)
			box(Vector3(l * 0.96, 0.05, 0.09), p + Vector3(0, 0.08, 0), STONE[rng.randi() % STONE.size()], -lean)
			# Cope stones on edge along the top.
			for c in [-l / 4.0, l / 4.0]:
				box(Vector3(l / 2.0 - 0.012, 0.045, 0.1), p + Vector3(c, 0.125, 0), "9A9386", rng.randf_range(-0.06, 0.06), false)
			fx += l
	# A red pillar box by the road on the right.
	var pb := g(4.25, -0.46)
	cyl(0.05, 0.2, pb + Vector3(0, 0.1, 0), "C8302A", 12)
	sph(Vector3(0.11, 0.06, 0.11), pb + Vector3(0, 0.2, 0), "C8302A", 12)
	cyl(0.058, 0.03, pb + Vector3(0, 0.015, 0), "2B2B2B", 12)
	box(Vector3(0.05, 0.008, 0.01), pb + Vector3(0, 0.16, 0.05), "1E1E1E", 0.0, false)


# ---------------------------------------------------------------- mill

## The mill stands on the left bank at the water, built into the bank: stone
## from the river to above the bank top, its ridge along the river, and its
## wheel on the downstream end, facing the bridge, turning in the river.
func _mill() -> void:
	var zc := MILL.y
	var d := 0.78                 # across: from its river face into the bank
	var w := 0.92                 # along the river
	var river_x := water_edge(-1.0, zc) + 0.1
	var base := water_y - 0.06
	var wall_h := TOP + 0.2 - base
	# yaw PI/2: the ridge (local x) runs upstream, the front (local +z) faces
	# the river, and the local -x end faces downstream, to the bridge.
	var fr := gable(Vector2(river_x - d / 2.0, zc), w, d, wall_h, 0.32, PI / 2.0, "C2BAAA", SLATE, "", base)
	var yaw := PI / 2.0
	var end := Vector3(-1, 0, 0)
	var river := Vector3(0, 0, 1)
	var ex := w / 2.0
	var fz := d / 2.0
	# Wet dark stone at the waterline, lighter string courses between the floors.
	box(Vector3(w + 0.03, 0.14, d + 0.03), fr * Vector3(0, 0.07, 0), "8C877B", yaw)
	for y in [0.5, 0.92]:
		box(Vector3(w + 0.02, 0.025, d + 0.02), fr * Vector3(0, y, 0), "D8D1C2", yaw)
	# Quoins on the corners the bridge sees.
	for cx in [-ex, ex]:
		var k := 0
		var y := 0.18
		while y < wall_h - 0.05:
			# Long and short stones in turn on the two faces of the corner.
			var long := k % 2 == 0
			box(Vector3(0.11 if long else 0.06, 0.06, 0.012), fr * Vector3(cx - signf(cx) * (0.055 if long else 0.03), y, fz + 0.005), "D8D1C2", yaw, false)
			box(Vector3(0.012, 0.06, 0.06 if long else 0.11), fr * Vector3(cx + signf(cx) * 0.005, y, fz - (0.03 if long else 0.055)), "D8D1C2", yaw, false)
			k += 1
			y += 0.14
	# Odd stones on the end and the river face.
	for k in 18:
		var on_end := k < 9
		var at := Vector3(-ex - 0.004, rng.randf_range(0.2, wall_h - 0.08), rng.randf_range(-0.33, 0.33)) if on_end \
			else Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.2, wall_h - 0.08), fz + 0.004)
		var size := Vector3(0.01, 0.05, rng.randf_range(0.08, 0.14)) if on_end else Vector3(rng.randf_range(0.08, 0.14), 0.05, 0.01)
		box(size, fr * at, STONE[rng.randi() % STONE.size()], yaw, false)
	# Windows: on the end above the wheel, along the river face on each floor,
	# a round one in the gable.
	for wz in [-0.2, 0.2]:
		window(fr, Vector3(-ex, 0.74, wz), end, Vector2(0.1, 0.12))
	window(fr, Vector3(-ex, 1.38, 0.0), end, Vector2(0.07, 0.07))
	for wx in [-0.24, 0.1]:
		for wy in [0.32, 0.74, 1.12]:
			window(fr, Vector3(wx, wy, fz), river, Vector2(0.1, 0.12))
	# The loading door at the top of the end, the hoist beam over it, a sack on
	# the rope.
	box(Vector3(0.014, 0.23, 0.17), fr * Vector3(-ex - 0.004, 1.1, 0.0), "D8D1C2", yaw, false)
	box(Vector3(0.016, 0.2, 0.13), fr * Vector3(-ex - 0.008, 1.09, 0.0), "6E4A2E", yaw, false)
	box(Vector3(0.28, 0.04, 0.04), fr * Vector3(-ex - 0.12, 1.3, 0.0), TIMBER, yaw)
	beam(fr * Vector3(-ex - 0.24, 1.29, 0.0), fr * Vector3(-ex - 0.24, 0.98, 0.0), 0.004, "D9CBA3", 4)
	sph(Vector3(0.08, 0.11, 0.07), fr * Vector3(-ex - 0.24, 0.92, 0.0), "E8DFC8", 10)
	# The name board, and a chimney at the upstream end.
	box(Vector3(0.012, 0.07, 0.34), fr * Vector3(-ex - 0.006, 0.95 + 0.06, 0.0), "2F4A3A", yaw, false)
	label("MILL", fr * Vector3(-ex - 0.014, 1.01, 0.0), Vector3.BACK, 30, Color("F4EBD0"))
	box(Vector3(0.1, 0.36, 0.1), fr * Vector3(ex - 0.12, wall_h + 0.22, -0.12), "A0715A", yaw)
	box(Vector3(0.12, 0.025, 0.12), fr * Vector3(ex - 0.12, wall_h + 0.41, -0.12), "8A5E4A", yaw)
	# The wheel outside the end, in the river: a darker wet patch on the wall
	# behind it, and white water where it dips in.
	var c: Vector3 = fr * Vector3(-ex - 0.1, water_y + 0.17 - base, 0.27)
	box(Vector3(0.012, 0.5, 0.5), fr * Vector3(-ex - 0.006, 0.3, 0.16), "7E786C", yaw, false)
	# The wheel on a node of its own, which the cards turn during a test
	# (LevelView: "spin" is its axis and speed in radians a second).
	var before: int = m.get_child_count()
	_wheel(c)
	var spinner := Node3D.new()
	spinner.name = "MillWheel"
	spinner.position = c
	spinner.set_meta("spin", Vector4(0, 0, 1, 0.9))
	m.add_child(spinner)
	for n: Node in m.get_children().slice(before, m.get_child_count() - 1):
		var mi := n as Node3D
		var xf := mi.transform
		m.remove_child(mi)
		spinner.add_child(mi)
		mi.transform = Transform3D(Basis(), -c) * xf
	for k in 9:
		_bit(Vector3(rng.randf_range(0.08, 0.15), 0.03, rng.randf_range(0.06, 0.1)),
			Vector3(c.x + rng.randf_range(-0.32, 0.32), water_y + 0.012, c.z + rng.randf_range(-0.05, 0.16)), "F2FAFC")
	_bit(Vector3(0.6, 0.02, 0.2), Vector3(c.x, water_y + 0.008, c.z + 0.3), "C8EAF2")
	# On the bank top behind: the cart and sacks.
	_cart(Vector3(-2.35, 0, -3.25), 0.3)
	for s in [[-2.15, -3.7, 0.0], [-2.25, -3.82, 0.7], [-2.08, -3.86, 1.3]]:
		var sp := g(s[0], s[1])
		sph(Vector3(0.09, 0.12, 0.075), sp + Vector3(0, 0.05, 0), "E8DFC8", 10, Basis(Vector3.UP, s[2]))


## A wheel facing +z: two rims, spokes, paddles between the rims, and the hub
## on its axle into the wall.
func _wheel(c: Vector3) -> void:
	var n := 16
	for side in [-0.06, 0.06]:
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			beam(c + Vector3(cos(a0) * WHEEL_R, sin(a0) * WHEEL_R, side), c + Vector3(cos(a1) * WHEEL_R, sin(a1) * WHEEL_R, side), 0.015, TIMBER, 4)
		for k in 8:
			var a := TAU * k / 8.0 + 0.2
			beam(c + Vector3(0, 0, side), c + Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, side), 0.009, TIMBER, 4)
	for k in n:
		var a := TAU * (k + 0.5) / n
		var r := WHEEL_R - 0.035
		m._box(Vector3(0.075, 0.016, 0.13), Transform3D(Basis(Vector3.BACK, a), c + Vector3(cos(a) * r, sin(a) * r, 0)), WET_TIMBER)
	cyl(0.05, 0.17, c, "4A3B2E", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	cyl(0.02, 0.2, c + Vector3(0, 0, -0.14), "3A3F44", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))


## A two-wheeled farm cart with sacks on it, its shafts down on the grass.
func _cart(at: Vector3, yaw: float) -> void:
	var p := g(at.x, at.z)
	var r := Basis(Vector3.UP, yaw)
	var bed := p + Vector3(0, 0.12, 0)
	m._box(Vector3(0.4, 0.025, 0.24), Transform3D(r, bed), "9C7650")
	for dz in [-0.12, 0.12]:
		m._box(Vector3(0.4, 0.06, 0.015), Transform3D(r, bed + r * Vector3(0, 0.04, dz)), "8B6A48")
	m._box(Vector3(0.015, 0.06, 0.24), Transform3D(r, bed + r * Vector3(-0.2, 0.04, 0)), "8B6A48")
	for dz in [-0.14, 0.14]:
		cyl(0.095, 0.025, p + r * Vector3(0.02, 0.095, dz), "5E4632", 12, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.025, 0.03, p + r * Vector3(0.02, 0.095, dz), "3A3F44", 8, -1.0, r * Basis(Vector3.RIGHT, PI / 2.0))
		beam(bed + r * Vector3(0.18, 0.0, dz * 0.6), p + r * Vector3(0.55, 0.012, dz * 0.45), 0.01, "8B6A48", 4)
	for s in [[-0.08, -0.05], [0.07, 0.04], [-0.02, 0.06]]:
		sph(Vector3(0.1, 0.09, 0.08), bed + r * Vector3(s[0], 0.06, s[1]), "E8DFC8", 10, r)


## A low stone weir slanting across the river above the mill, white water
## breaking over it.
func _weir() -> void:
	var a := Vector3(water_edge(-1.0, -4.1) - 0.2, water_y, -4.1)
	var b := Vector3(water_edge(1.0, -4.6) + 0.2, water_y, -4.6)
	var d := b - a
	var bx := d.normalized()
	var bs := Basis(bx, Vector3.UP, bx.cross(Vector3.UP))
	var mid := (a + b) / 2.0
	m._box(Vector3(d.length(), 0.08, 0.12), Transform3D(bs, mid + Vector3(0, -0.015, 0)), "B3AC9C")
	m._box(Vector3(d.length(), 0.018, 0.14), Transform3D(bs, mid + Vector3(0, 0.03, 0)), "C9C2B2")
	var down := bx.cross(Vector3.UP) * -1.0
	if down.z < 0.0:
		down = -down
	var t := 0.0
	while t < 1.0:
		var p := a.lerp(b, t)
		_bit(Vector3(rng.randf_range(0.1, 0.16), 0.03, rng.randf_range(0.07, 0.11)), p + down * rng.randf_range(0.08, 0.14) + Vector3(0, 0.012, 0), "F2FAFC")
		if rng.randf() < 0.5:
			_bit(Vector3(rng.randf_range(0.08, 0.12), 0.02, 0.06), p + down * rng.randf_range(0.2, 0.34) + Vector3(0, 0.008, 0), "D3EEF4")
		t += 0.09 / d.length()
	m._box(Vector3(d.length(), 0.006, 0.16), Transform3D(bs, mid + down * 0.24 + Vector3(0, 0.006, 0)), "8ECFDE", false)


# ---------------------------------------------------------------- village

func _village() -> void:
	_cottage(Vector2(-3.15, -3.75), 0.1, "EFE6D2", SLATE, "6E4A2E")     # the miller's
	_cottage(Vector2(3.55, -5.55), 0.15, "F2EEE4", SLATE, "3F6A8A")
	_cottage(Vector2(4.65, -6.15), -0.1, "EDE0C0", "A85A44", "2F7A4C")
	_cottage(Vector2(5.85, -5.5), 0.3, "C9C0AE", "C2A060", "8E2A22", true)
	_cottage(Vector2(4.2, -7.1), 0.05, "F4F1E8", SLATE, "6E4A2E")
	# A copper beech and a yew among them.
	_beech(g(5.2, -4.8), 1.05)
	_beech(g(3.1, -6.6), 0.85)


## A small cottage: whitewash, render or stone, with a slate, tile or thatch
## roof, a chimney with a pot, windows with painted shutters, a door and a
## garden of flowers out front behind a picket fence.
func _cottage(at: Vector2, yaw: float, wall: String, roof: String, door: String, thatch := false) -> void:
	var fr := gable(at, 0.72, 0.5, 0.36, 0.34 if thatch else 0.26, yaw, wall, roof)
	var front := Vector3(0, 0, 1)
	var fz := 0.25
	if thatch:
		# A thick thatch over the roof slabs, its ridge rolled.
		for sgn in [-1.0, 1.0]:
			var n := Vector3(0, 0.25, sgn * 0.34).normalized()
			var centre := Vector3(0, 0.36 + 0.17, sgn * 0.125) + n * 0.035
			m._box(Vector3(0.84, 0.05, 0.42), Transform3D(fr.basis * Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)), fr * centre), "B08C4E")
		cyl(0.045, 0.86, fr * Vector3(0, 0.36 + 0.34 + 0.02, 0), "A07C40", 8, -1.0, fr.basis * Basis(Vector3.BACK, PI / 2.0))
	window(fr, Vector3(-0.2, 0.2, fz), front, Vector2(0.1, 0.1), door)
	window(fr, Vector3(0.22, 0.2, fz), front, Vector2(0.1, 0.1), door)
	box(Vector3(0.11, 0.22, 0.014), fr * Vector3(0.0, 0.11, fz + 0.006), door, yaw, false)
	sph(Vector3.ONE * 0.012, fr * Vector3(0.035, 0.11, fz + 0.016), "E2C46A", 6)
	var ch := fr * Vector3(0.28, 0.5, -0.05)
	box(Vector3(0.08, 0.26, 0.08), ch, "A0715A", yaw)
	cyl(0.018, 0.05, ch + Vector3(0, 0.15, 0), "B5653F", 8)
	# The front garden.
	for fx in [-0.22, 0.24]:
		flowers(fr * Vector3(fx + rng.randf_range(-0.05, 0.05), 0.0, fz + rng.randf_range(0.14, 0.26)), rng.randf_range(0.6, 0.75))
	var px := -0.36
	while px <= 0.37:
		if absf(px) > 0.07:
			box(Vector3(0.014, 0.08, 0.01), fr * Vector3(px, 0.03, fz + 0.38), "FAF7F0", yaw, false)
		px += 0.06
	for sx in [-1.0, 1.0]:
		box(Vector3(0.29, 0.01, 0.01), fr * Vector3(sx * 0.215, 0.05, fz + 0.38), "FAF7F0", yaw, false)


func _church() -> void:
	var at := Vector2(2.3, -9.3)
	var yaw := 0.2
	var fr := gable(at, 1.15, 0.56, 0.52, 0.34, yaw, "C9C1AE", SLATE, "A39C8D")
	var front := Vector3(0, 0, 1)
	# Tall arched windows along the nave.
	for wx in [-0.32, 0.0, 0.32]:
		box(Vector3(0.09, 0.24, 0.014), fr * Vector3(wx, 0.27, 0.285), "D8D1C2", yaw, false)
		box(Vector3(0.065, 0.2, 0.016), fr * Vector3(wx, 0.26, 0.288), "4A5A6A", yaw, false)
		cyl(0.0325, 0.016, fr * Vector3(wx, 0.36, 0.288), "4A5A6A", 10, -1.0, fr.basis * Basis(Vector3.RIGHT, PI / 2.0))
	# The tower at the west end, with a belfry, a clock and a spire.
	var tw := fr * Vector3(-0.77, 0.0, 0.0)
	var th := 1.18
	box(Vector3(0.4, th + 0.1, 0.4), tw + Vector3(0, th / 2.0 - 0.05, 0), "C2BAA8", yaw)
	box(Vector3(0.44, 0.05, 0.44), tw + Vector3(0, th + 0.02, 0), "D8D1C2", yaw)
	for k in 4:
		var a := yaw + k * PI / 2.0
		var out := Vector3(sin(a), 0, cos(a))
		box(Vector3(0.1, 0.16, 0.02), tw + out * 0.2 + Vector3(0, th - 0.17, 0), "3A3F44", a, false)
	var spire_b := Basis(Vector3.UP, yaw + PI / 4.0)
	m._cyl(0.27, 0.9, Transform3D(spire_b, tw + Vector3(0, th + 0.49, 0)), SLATE, 4, 0.0)
	sph(Vector3.ONE * 0.035, tw + Vector3(0, th + 0.96, 0), "E2C46A", 8)
	var clock := tw + fr.basis * Vector3(0, th - 0.42, 0.205)
	cyl(0.075, 0.012, clock, "F4F1E8", 16, -1.0, fr.basis * Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.008, 0.055, 0.006), clock + fr.basis * Vector3(0, 0.022, 0.008), "1E2326", yaw, false)
	m._box(Vector3(0.006, 0.045, 0.006), Transform3D(fr.basis * Basis(Vector3.BACK, -1.2), clock + fr.basis * Vector3(0.018, 0.006, 0.008)), "1E2326", true, false)
	# A porch on the south side.
	var porch := gable(Vector2(fr.origin.x, fr.origin.z) + Vector2(fr.basis.z.x, fr.basis.z.z) * 0.38 + Vector2(fr.basis.x.x, fr.basis.x.z) * 0.3,
		0.2, 0.24, 0.22, 0.12, yaw + PI / 2.0, "C9C1AE", SLATE)
	box(Vector3(0.012, 0.15, 0.1), porch * Vector3(0.105, 0.075, 0), "4A3B2E", yaw + PI / 2.0, false)
	# Gravestones in the yard, and a yew.
	for k in 9:
		var gp := fr * Vector3(rng.randf_range(-0.5, 0.55), 0, rng.randf_range(0.52, 0.95))
		var gs := g(gp.x, gp.z)
		if k % 3 == 0:
			box(Vector3(0.025, 0.12, 0.012), gs + Vector3(0, 0.06, 0), "B7B3AA", yaw, false)
			box(Vector3(0.07, 0.025, 0.012), gs + Vector3(0, 0.09, 0), "B7B3AA", yaw, false)
		else:
			box(Vector3(0.07, 0.09, 0.02), gs + Vector3(0, 0.04, 0), ["B7B3AA", "A8A49B", "C4C0B6"][k % 3], yaw + rng.randf_range(-0.12, 0.12), false)
	var yew := g(at.x + 0.85, at.y + 0.55)
	cyl(0.04, 0.2, yew + Vector3(0, 0.1, 0), "6B4A33", 8)
	sph(Vector3(0.42, 0.5, 0.42), yew + Vector3(0, 0.38, 0), "2F5E33", 10)
	sph(Vector3(0.3, 0.36, 0.3), yew + Vector3(0.1, 0.58, 0.05), "386B3A", 10)


# ---------------------------------------------------------------- farm

## Rows of apple trees on the right, behind the road, a ladder against one
## and a basket of apples under it.
func _orchard() -> void:
	var trees := []
	for i in 5:
		for j in 4:
			var xs := 2.78 + i * 0.5 + rng.randf_range(-0.04, 0.04)
			var z := -1.55 - j * 0.55 + rng.randf_range(-0.04, 0.04)
			var p := g(xs, z) - Vector3(0, 0.01, 0)
			_apple_tree(p, rng.randf_range(0.62, 0.74))
			trees.append(p)
	var t: Vector3 = trees[6]
	var lb := t + Vector3(0.2, 0.0, 0.12)
	var lt := t + Vector3(0.06, 0.46, 0.04)
	for dz in [-0.04, 0.04]:
		beam(lb + Vector3(0, 0, dz), lt + Vector3(0, 0, dz), 0.007, "A07D58", 4)
	for k in 5:
		var q := lb.lerp(lt, (k + 0.6) / 6.0)
		box(Vector3(0.012, 0.01, 0.08), q, "A07D58", 0.0, false)
	var bk := t + Vector3(0.26, 0.0, -0.1)
	cyl(0.06, 0.07, bk + Vector3(0, 0.035, 0), "B08A58", 10, 0.075)
	for k in 5:
		_bit(Vector3.ONE * 0.03, bk + Vector3(rng.randf_range(-0.035, 0.035), 0.075, rng.randf_range(-0.035, 0.035)), "D2382C")
	for k in 10:
		var fa: Vector3 = trees[rng.randi() % trees.size()]
		_bit(Vector3.ONE * 0.025, fa + Vector3(rng.randf_range(-0.25, 0.25), 0.012, rng.randf_range(-0.25, 0.25)), "D2382C")


func _apple_tree(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_fruit_r", p, s, ["63A948", "72B550", "589E42"], ["D8402F", "E5553A"]])
		return
	cyl(0.045 * s, 0.32 * s, p + Vector3(0, 0.16 * s, 0), "6B4A33", 8, 0.032 * s)
	var leaf: String = ["5FA544", "6DB34A", "58A040"][rng.randi() % 3]
	sph(Vector3(0.6, 0.44, 0.6) * s, p + Vector3(0, 0.48 * s, 0), leaf, 12)
	sph(Vector3(0.38, 0.3, 0.38) * s, p + Vector3(0.12 * s, 0.62 * s, 0.05 * s), "6DB34A", 10)
	for k in 4:
		var a := rng.randf_range(0.0, TAU)
		var up := rng.randf_range(-0.2, 0.5)
		var dir := Vector3(cos(a) * 0.3, up * 0.22, sin(a) * 0.3)
		_bit(Vector3.ONE * 0.045 * s, p + Vector3(0, 0.48 * s, 0) + dir * s * 0.95, ["D2382C", "E5553A", "C52E26"][k % 3])


func _cows() -> void:
	for c in COWS:
		_cow(g(c[0], c[1]), c[2], c[3] == 1)


## A black-and-white cow (or a brown one), some grazing.
func _cow(p: Vector3, yaw: float, brown: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	var coat := "8B5A3C" if brown else "F4F1E8"
	var dark := "5E3B26" if brown else "2E2A28"
	sph(Vector3(0.32, 0.17, 0.16), p + Vector3(0, 0.17, 0), coat, 12, r)
	if not brown:
		sph(Vector3(0.13, 0.11, 0.165), p + r * Vector3(0.05, 0.19, 0.0), dark, 10, r)
		sph(Vector3(0.1, 0.09, 0.15), p + r * Vector3(-0.09, 0.18, 0.02), dark, 10, r)
	var grazing := fmod(yaw * 7.0, 2.0) < 1.0
	var head := p + fwd * 0.2 + Vector3(0, 0.11 if grazing else 0.21, 0)
	sph(Vector3(0.11, 0.09, 0.085), head, dark, 10, r * Basis(Vector3.BACK, -0.5 if grazing else 0.0))
	sph(Vector3(0.05, 0.045, 0.065), head + fwd * 0.05 + Vector3(0, -0.025, 0), "E8B4A8", 8, r)
	for sz in [-1.0, 1.0]:
		var side := r * Vector3(0, 0, sz)
		box(Vector3(0.012, 0.03, 0.012), head + side * 0.035 + Vector3(0, 0.045, 0), "E8E2D2")
		sph(Vector3(0.03, 0.015, 0.04), head + side * 0.05 + Vector3(-0.01, 0.025, 0), dark, 6, r)
	for lx in [-0.09, 0.09]:
		for lz in [-0.05, 0.05]:
			cyl(0.016, 0.12, p + r * Vector3(lx, 0.06, lz), coat if brown else "F4F1E8", 6)
	beam(p + r * Vector3(-0.16, 0.22, 0), p + r * Vector3(-0.19, 0.08, 0), 0.006, dark, 4)


## A person, the same size and detail in every world (user, 2026-12-17: as
## Industrial's workers): straight limbs, a rounded body, a round head, about
## 0.25 tall bare-headed. Faces +z before turning. p: where they stand, or
## with "sit" and "cycle" the seat. `o`, all optional:
## pose: stand, carry, walk, climb, pick (an arm up), sit, cycle, pole (both
## hands ahead); hat: cap, wool, brim, cone, hair; hat_col, skin, pack (a
## rucksack's colour); bend: stooping from the hips, in radians; bare: short
## sleeves and rolled trousers.
const HIP := 0.11


func folk(p: Vector3, yaw: float, coat: String, legs: String, o := {}) -> void:
	var r := Basis(Vector3.UP, yaw)
	var pose: String = o.get("pose", "stand")
	var skin: String = o.get("skin", "E0B08C")
	var bare: bool = o.get("bare", false)
	var seated := pose in ["sit", "cycle"]
	if pose == "climb":
		r = r * Basis(Vector3.RIGHT, -0.12)
	if seated:
		p -= Vector3(0, HIP - 0.015, 0)
	var lean: float = o.get("bend", 0.45 if pose == "cycle" else 0.0)
	var over := Basis(Vector3.RIGHT, lean)
	var hip := Vector3(0, HIP, 0)
	# A point of the upper body, stooped with it.
	var up := func(v: Vector3) -> Vector3: return p + r * (hip + over * (v - hip))
	for s in [-1.0, 1.0]:
		var top := Vector3(s * 0.013, HIP, 0)
		var foot := Vector3(s * 0.021, 0.0, 0.006 * s)
		match pose:
			"walk":
				foot = Vector3(s * 0.018, 0.0, 0.03 * s)
			"climb":
				foot = Vector3(s * 0.036, 0.012 + 0.016 * s, 0.012)
		if seated:
			var knee := Vector3(s * 0.02, HIP + (-0.012 if pose == "cycle" else 0.0), 0.066)
			beam(p + r * top, p + r * knee, 0.013, legs, 5)
			beam(p + r * knee, p + r * (knee + Vector3(0, -0.085, 0.006 if pose == "sit" else -0.02)), 0.011, legs, 5)
		elif bare:
			beam(p + r * top, p + r * foot.lerp(top, 0.45), 0.0145, legs, 5)
			beam(p + r * foot.lerp(top, 0.47), p + r * foot, 0.009, skin, 5)
		else:
			beam(p + r * foot, p + r * top, 0.013, legs, 5)
	sph(Vector3(0.076, 0.11, 0.055), up.call(Vector3(0, 0.155, 0)), coat, 8, r * over)
	sph(Vector3.ONE * 0.044, up.call(Vector3(0, 0.232, 0)), skin, 8)
	for s in [-1.0, 1.0]:
		var sh: Vector3 = up.call(Vector3(s * 0.036, 0.19, 0))
		var hand := Vector3(s * 0.05, 0.1, 0.008)
		match pose:
			"walk":
				hand = Vector3(s * 0.046, 0.105, -0.03 * s)
			"carry":
				hand = Vector3(s * 0.026, 0.15, 0.06)
			"pole":
				hand = Vector3(s * 0.014, 0.165 + 0.02 * s, 0.072)
			"climb":
				hand = Vector3(s * 0.042, 0.265 + 0.018 * s, 0.03)
			"pick":
				hand = Vector3(s * 0.046, 0.275 if s > 0.0 else 0.13, 0.03)
			"sit":
				hand = Vector3(s * 0.026, HIP + 0.012, 0.055)
			"cycle":
				hand = Vector3(s * 0.03, HIP + 0.03, 0.105)
		var at: Vector3 = p + r * hand
		if lean > 0.6:
			at = sh + Vector3(0, -0.09, 0) + r * Vector3(-s * 0.012, 0, 0.012)
		if bare:
			beam(sh, sh.lerp(at, 0.52), 0.0125, coat, 5)
			beam(sh.lerp(at, 0.5), at, 0.009, skin, 5)
		else:
			beam(sh, at, 0.011, coat, 5)
	if o.has("pack"):
		sph(Vector3(0.06, 0.085, 0.046), up.call(Vector3(0, 0.165, -0.036)), o.pack, 8, r * over)
	var hat: String = o.get("hat", "hair")
	var hc: String = o.get("hat_col", {cap = "5A5148", wool = "C8302A", brim = "C9AE78", cone = "E6CD8C", hair = "5A3A2A"}[hat])
	var b := r * over
	match hat:
		"cap":
			cyl(0.029, 0.014, up.call(Vector3(0, 0.254, 0)), hc, 8, -1.0, b)
			m._box(Vector3(0.036, 0.006, 0.024), Transform3D(b, up.call(Vector3(0, 0.25, 0.026))), hc, true, false)
		"wool":
			sph(Vector3(0.051, 0.036, 0.051), up.call(Vector3(0, 0.246, -0.002)), hc, 8, b)
		"brim":
			cyl(0.04, 0.007, up.call(Vector3(0, 0.248, 0)), hc, 8, -1.0, b)
			cyl(0.026, 0.022, up.call(Vector3(0, 0.261, 0)), hc, 8, 0.022, b)
		"cone":
			cyl(0.062, 0.042, up.call(Vector3(0, 0.263, 0)), hc, 8, 0.002, b)
		"hair":
			sph(Vector3(0.05, 0.04, 0.052), up.call(Vector3(0, 0.243, -0.006)), hc, 8, b)


# ---------------------------------------------------------------- plants

func poplar(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_poplar_r", p, s])
		return
	cyl(0.03 * s, 0.3 * s, p + Vector3(0, 0.15 * s, 0), "6B4A33", 8)
	var a: String = POPLAR[rng.randi() % POPLAR.size()]
	sph(Vector3(0.24, 1.0, 0.24) * s, p + Vector3(0, 0.72 * s, 0), a, 10)
	sph(Vector3(0.17, 0.62, 0.17) * s, p + Vector3(0.04 * s, 0.96 * s, 0.03 * s), POPLAR[0] if a != POPLAR[0] else POPLAR[1], 10)


## A copper beech: a big round tree with dark red-purple leaves.
func _beech(p: Vector3, s: float) -> void:
	if rich:
		_big.append(["_tree_r", p, s * 1.1, ["8A4A50", "7C4047", "99585D"], "6E5A4C"])
		return
	cyl(0.05 * s, 0.45 * s, p + Vector3(0, 0.225 * s, 0), "5E4A3E", 10, 0.032 * s)
	sph(Vector3.ONE * 0.48 * s, p + Vector3(0, 0.58 * s, 0), BEECH[0])
	sph(Vector3.ONE * 0.34 * s, p + Vector3(0.16 * s, 0.46 * s, 0.07 * s), BEECH[1])
	sph(Vector3.ONE * 0.32 * s, p + Vector3(-0.15 * s, 0.5 * s, -0.06 * s), BEECH[2])
	sph(Vector3.ONE * 0.27 * s, p + Vector3(0.02 * s, 0.8 * s, 0.02 * s), BEECH[1])


## Lines of poplars along the river upstream, on both banks.
func _poplars() -> void:
	for side in [-1.0, 1.0]:
		var z := -5.0
		while z > -11.0:
			var xs: float = water_edge(side, z) + side * rng.randf_range(1.05, 1.3)
			if not _blocked(xs, z):
				poplar(g(xs, z) - Vector3(0, 0.02, 0), rng.randf_range(0.9, 1.15))
			z -= rng.randf_range(0.55, 0.75)


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	poplar(g(-2.4, -1.5), 1.0)
	bush(g(-1.85, -0.95), 0.9)
	flowers(g(-2.05, -1.25), 1.0)
	birch(g(-2.9, -1.2), 0.95)
	rock(g(1.9, -0.95), 0.9)
	flowers(g(2.25, -0.95), 0.9)
	rock(g(-2.1, 0.95), 0.8)
	flowers(g(-2.5, 1.2), 1.0)
	bush(g(2.3, 1.05), 0.8)
	flowers(g(1.95, 1.4), 0.9)
	# A bench looking over the river, a litter bin and a lamp post.
	var bp := g(3.0, 1.5)
	var by := 0.5
	var r := Basis(Vector3.UP, by)
	m._box(Vector3(0.36, 0.02, 0.1), Transform3D(r, bp + Vector3(0, 0.1, 0)), "A07D58")
	m._box(Vector3(0.36, 0.08, 0.015), Transform3D(r * Basis(Vector3.RIGHT, -0.2), bp + r * Vector3(0, 0.17, -0.055)), "A07D58")
	for dx in [-0.15, 0.15]:
		m._box(Vector3(0.02, 0.1, 0.1), Transform3D(r, bp + r * Vector3(dx, 0.05, 0)), "3A3F44")
		m._box(Vector3(0.02, 0.12, 0.02), Transform3D(r, bp + r * Vector3(dx, 0.16, -0.055)), "3A3F44")
	var bin := g(3.3, 1.3)
	cyl(0.05, 0.13, bin + Vector3(0, 0.065, 0), "2F4A3A", 10, 0.055)
	var lamp := g(2.7, 1.25)
	cyl(0.018, 0.62, lamp + Vector3(0, 0.31, 0), "2F4A3A", 8)
	cyl(0.03, 0.04, lamp + Vector3(0, 0.02, 0), "2F4A3A", 8)
	box(Vector3(0.07, 0.08, 0.07), lamp + Vector3(0, 0.66, 0), "F2E6B0")
	m._cyl(0.06, 0.04, Transform3D(Basis(Vector3.UP, PI / 4.0), lamp + Vector3(0, 0.72, 0)), "2F4A3A", 4, 0.0)
	# An old milestone on the near verge.
	var ms := g(-2.45, 0.6)
	box(Vector3(0.09, 0.14, 0.06), ms + Vector3(0, 0.06, 0), "D9D4C8")
	cyl(0.045, 0.06, ms + Vector3(0, 0.13, 0), "D9D4C8", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.06, 0.006, 0.004), ms + Vector3(0, 0.1, 0.031), "3A3F44", 0.0, false)
	box(Vector3(0.04, 0.006, 0.004), ms + Vector3(0, 0.075, 0.031), "3A3F44", 0.0, false)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	for zone in ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for c in COWS:
		if p.distance_to(Vector2(c[0], c[1])) < 0.3:
			return true
	# The orchard.
	if xs > 2.5 and xs < 5.05 and z > -3.45 and z < -1.3:
		return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 115 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.25)
		var k := rng.randf()
		if z > 0.9:
			if absf(xs) < 2.9:
				k = maxf(k, 0.62)
			s *= 0.85
		if k < 0.3:
			tree(p, s)
		elif k < 0.36:
			pine(p, s)
		elif k < 0.48:
			birch(p, s)
		elif k < 0.52:
			poplar(p, s)
		elif k < 0.55:
			_beech(p, s)
		elif k < 0.7:
			bush(p, s)
		elif k < 0.8:
			rock(p, s * 0.9)
		else:
			flowers(p, s)
		placed += 1


# ---------------------------------------------------------------- river

func _river_details() -> void:
	# A red canoe tied up by the right bank in front.
	var bp := Vector3(water_edge(1.0, 1.75) - 0.22, water_y, 1.75)
	var yaw := Basis(Vector3.UP, 0.18)
	sph(Vector3(0.56, 0.11, 0.13), bp + Vector3(0, 0.01, 0), "C8432F", 16, yaw)
	sph(Vector3(0.46, 0.05, 0.09), bp + Vector3(0, 0.05, 0), "E8C9A0", 14, yaw)
	m._box(Vector3(0.03, 0.01, 0.12), Transform3D(yaw, bp + Vector3(0.06, 0.06, 0)), "8B5A3A")
	beam(bp + yaw * Vector3(-0.18, 0.07, -0.05), bp + yaw * Vector3(0.22, 0.08, 0.06), 0.006, "D9B26A", 4)
	var stake := g(edge(1.0, 1.6) - 0.3, 1.6)
	cyl(0.018, 0.2, stake + Vector3(0, 0.08, 0), "7A5A3E", 8)
	beam(bp + yaw * Vector3(0.25, 0.06, 0), stake + Vector3(0, 0.14, 0), 0.004, "D9CBA3", 4)
	# A few lily pads in the slack water above the weir.
	for lp in [[-1.15, -4.9, 1], [-1.05, -5.2, 0], [1.15, -5.0, 0], [1.2, -3.0, 1]]:
		var p := Vector3(water_edge(lp[0], lp[1]) - signf(lp[0]) * 0.12, water_y + 0.012, lp[1])
		cyl(0.05, 0.006, p, "5E9E48", 14)
		if lp[2] == 1:
			sph(Vector3(0.035, 0.025, 0.035), p + Vector3(0.01, 0.012, 0), "F6F0D8", 10)
	if not river_rocks:
		return
	# Rocks standing in the river.
	for r in [[0.45, -2.3, 0.2], [-0.5, -5.8, 0.3], [0.3, -7.2, 0.34], [-0.85, 1.6, 0.14], [0.85, -1.4, 0.12]]:
		sph(Vector3(r[2] * 1.3, r[2] * 0.7, r[2]), Vector3(centre(r[1]) + r[0] * half / 1.5, water_y, r[1]), "9EA3A6", 16)


## Where the swan above the bridge swims.
var swan_z := -3.0


## Reeds along the water's edge, swans and their cygnets, and an angler on
## the right bank in front.
func _shore() -> void:
	for side in [-1.0, 1.0]:
		var z := -9.0
		while z < 4.8:
			if absf(z) > 0.7 and rng.randf() < 0.5 and not (z > -4.8 and z < -3.9):
				var we := water_edge(side, z)
				reeds(Vector3(we + side * rng.randf_range(-0.04, 0.03), water_y - 0.02, z), rng.randf_range(0.8, 1.2))
			z += rng.randf_range(0.35, 0.8)
	_swan(Vector3(-0.45, water_y + 0.01, 2.25), 0.5, 1.0)
	_swan(Vector3(0.35, water_y + 0.01, swan_z), 2.9, 1.0)
	for c in [[-0.2, 2.5, 0.3], [-0.05, 2.35, 0.7], [-0.3, 2.65, 0.1]]:
		_cygnet(Vector3(c[0] * half / 1.5, water_y + 0.01, c[1]), c[2])
	_angler(angler_z)


func _swan(p: Vector3, yaw: float, s: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.16, 0.075, 0.085) * s, p + Vector3(0, 0.025, 0) * s, "FAFAF7", 12, r)
	sph(Vector3(0.07, 0.05, 0.06) * s, p - fwd * 0.07 * s + Vector3(0, 0.05, 0) * s, "FAFAF7", 8, r)
	beam(p + fwd * 0.05 * s + Vector3(0, 0.04, 0) * s, p + fwd * 0.075 * s + Vector3(0, 0.16, 0) * s, 0.012 * s, "FAFAF7", 6)
	sph(Vector3(0.045, 0.03, 0.03) * s, p + fwd * 0.095 * s + Vector3(0, 0.165, 0) * s, "FAFAF7", 8, r)
	sph(Vector3(0.035, 0.012, 0.016) * s, p + fwd * 0.125 * s + Vector3(0, 0.158, 0) * s, "F07A2A", 6, r)


func _cygnet(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.08, 0.045, 0.05), p + Vector3(0, 0.015, 0), "A9A49C", 10, r)
	sph(Vector3.ONE * 0.035, p + fwd * 0.04 + Vector3(0, 0.05, 0), "9C978F", 8)
	sph(Vector3(0.02, 0.008, 0.01), p + fwd * 0.06 + Vector3(0, 0.048, 0), "3A3F44", 6, r)


## Someone fishing from a stool on a little wooden platform at the water's
## edge under the right bank, rod out over the river.
## Where the angler sits along the river (negative: upstream of the bridge):
## well upstream, so nothing that falls from a bridge lands near him (at
## -2.3 he looked to be right under the deck on the cards). Here just below
## the weir.
var angler_z := -3.7


func _angler(z: float) -> void:
	var we := water_edge(1.0, z)
	var top := water_y + 0.07
	var x0 := we - 0.3
	var x1 := we + 0.14
	box(Vector3(x1 - x0, 0.02, 0.3), Vector3((x0 + x1) / 2.0, top, z), "A07D58")
	var px := x0 + 0.06
	while px < x1:
		box(Vector3(0.004, 0.022, 0.3), Vector3(px, top + 0.001, z), "7A5A3E", 0.0, false)
		px += 0.08
	for pz in [-0.13, 0.13]:
		cyl(0.016, 0.2, Vector3(x0 + 0.03, top - 0.09, z + pz), "7A5A3E", 8)
	var p := Vector3(we - 0.12, top + 0.01, z)
	var face := Vector3(-1, 0, -0.25).normalized()
	var r := upright_basis(face)
	for k in 3:
		var a := TAU * k / 3.0
		beam(p + r * Vector3(cos(a) * 0.036, 0.0, sin(a) * 0.036), p + Vector3(0, 0.07, 0), 0.006, "3A3F44", 4)
	cyl(0.042, 0.014, p + Vector3(0, 0.074, 0), "2F4A3A", 10)
	folk(p + Vector3(0, 0.08, 0), atan2(face.x, face.z), "4F6B3A", "3A4A5A", {pose = "sit", hat = "brim", hat_col = "6E5A3A"})
	var hand := p + Vector3(0, 0.1, 0) + face * 0.058
	var tip := hand + face * 0.36 + Vector3(0, 0.15, 0)
	beam(hand - face * 0.06 - Vector3(0, 0.03, 0), tip, 0.004, "7A5A3E", 4)
	var flt := Vector3(tip.x + face.x * 0.12, water_y + 0.012, tip.z + face.z * 0.12)
	beam(tip, flt + Vector3(0, 0.02, 0), 0.0015, "E8E8E8", 3)
	sph(Vector3(0.02, 0.03, 0.02), flt + Vector3(0, 0.012, 0), "E04A2E", 6)
	# A tackle box beside the stool.
	box(Vector3(0.09, 0.05, 0.06), p + r * Vector3(0.1, 0.025, -0.08), "3F7A5A")


# ---------------------------------------------------------------- what moves

## Every chimney's plume, moving boat's wake and waterfall's running foam,
## gathered for build_smoke.
var _plumes: Array = []
var _wakes: Array = []
var _falls: Array = []
var _fall_rng := RandomNumberGenerator.new()


## Pale smoke from a house's chimney, rising and leaning away on the wind.
func _smoke(at: Vector3, s := 1.0) -> void:
	_plume({at = at + Vector3(0, 0.02, 0), a = Vector3(0.03, 0.055, -0.012) * s, b = Vector3(0.006, 0.0, 0.0) * s,
		n = 7, size = 0.042 * s, grow = 0.4, every = 0.8, smoke = false, idle = 1.0})


func _plume(d: Dictionary) -> void:
	d.moves = false
	d.child = m.get_child_count()
	_plumes.append(d)


## All the smoke as one mesh, which world/smoke.gdshader moves by the test's
## clock: meta "smoke", the velocity and time of the place's moving chimney
## (LevelView "glide"; one a place). Called by LevelView once the place is built.
func build_smoke() -> void:
	_build_wakes()
	if not _falls.is_empty():
		run_water([], _falls)
	if _plumes.is_empty():
		return
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	var arr := ball.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 4:
		st.set_custom_format(c, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var glide := Vector4(0, 0, 0, 1)
	var box_all := AABB(_plumes[0].at, Vector3.ZERO)
	var first := 0
	for q in _plumes.size():
		var d: Dictionary = _plumes[q]
		if d.moves:
			glide = d.glide
		for k: int in d.n:
			for i in v.size():
				st.set_normal(nn[i])
				st.set_uv(Vector2(1.0 if d.smoke else 0.0, 1.0 if d.moves else 0.0))
				st.set_custom(0, Color(d.at.x, d.at.y, d.at.z, k))
				st.set_custom(1, Color(d.a.x, d.a.y, d.a.z, d.n))
				st.set_custom(2, Color(d.b.x, d.b.y, d.b.z, d.size))
				st.set_custom(3, Color(d.grow, d.every, fposmod(0.5 + q * 0.37, 1.0), d.idle if d.moves or not d.smoke else 1.0))
				st.add_vertex(v[i])
			for i in ix:
				st.add_index(first + i)
			first += v.size()
		var far: float = d.n
		var reach: float = d.size * (1.0 + d.grow * far)
		for end: Vector3 in [d.at, d.at + d.a * far + d.b * far * far]:
			for along in [0.0, 1.0] if d.moves else [0.0]:
				box_all = box_all.merge(AABB(end + Vector3(glide.x, glide.y, glide.z) * glide.w * along, Vector3.ZERO).grow(reach))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = box_all
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/smoke.gdshader")
	mat.set_shader_parameter("glide", glide)
	mi.material_override = mat
	mi.set_meta("smoke", glide)
	m.add_child(mi)


## The trail of a boat that a "glide" group moves: call it between `before` and
## group(). Marks are left on the water where the boat was, spread apart and
## fade (world/wake.gdshader). bow, stern: points on the water; w: the boat's
## width; way: where it is heading; every: seconds between marks.
func wake(bow: Vector3, stern: Vector3, w: float, way: Vector3, every := 0.5, s := 1.0, key := "E3F3F4") -> void:
	var out := Vector3(-way.z, 0, way.x).normalized()
	var yaw := atan2(way.x, way.z)
	for sg in [-1.0, 1.0]:
		# Long marks from the stern, flecks from the bow.
		_wakes.append({at = stern + out * sg * w * 0.45, a = out * sg * 0.032 * s, n = 11, size = Vector2(0.012, 0.05) * s,
			yaw = yaw + sg * 0.3, grow = 0.03, every = every, phase = 0.0 if sg < 0.0 else 0.5, key = key, child = m.get_child_count(), glide = Vector4.ZERO})
		_wakes.append({at = bow + out * sg * w * 0.42, a = out * sg * 0.035 * s, n = 7, size = Vector2(0.02, 0.04) * s,
			yaw = yaw + sg * 0.5, grow = 0.06, every = every * 0.5, phase = 0.25 if sg < 0.0 else 0.8, key = key, child = m.get_child_count(), glide = Vector4.ZERO})


func _build_wakes() -> void:
	if _wakes.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 4:
		st.set_custom_format(c, SurfaceTool.CUSTOM_RGBA_FLOAT)
	# One mark: a flat sliver, pointed at both ends.
	var rim := [Vector3(0, 0, 1), Vector3(1, 0, 0.45), Vector3(1, 0, -0.5), Vector3(0, 0, -1), Vector3(-1, 0, -0.5), Vector3(-1, 0, 0.45)]
	var glide: Vector4 = _wakes[0].glide
	var go := Vector3(glide.x, glide.y, glide.z) * glide.w
	var box_all := AABB(_wakes[0].at, Vector3.ZERO)
	var first := 0
	for d: Dictionary in _wakes:
		for k: int in d.n:
			for v: Vector3 in rim:
				st.set_normal(Vector3.UP)
				st.set_color(Color(d.key))
				st.set_custom(0, Color(d.at.x, d.at.y, d.at.z, k))
				st.set_custom(1, Color(d.a.x, d.a.y, d.a.z, d.n))
				st.set_custom(2, Color(d.size.x, d.size.y, d.yaw, d.grow))
				st.set_custom(3, Color(d.every, d.phase, 0, 0))
				st.add_vertex(v)
			for j in 4:
				st.add_index(first)
				st.add_index(first + j + 1)
				st.add_index(first + j + 2)
			first += rim.size()
		for end: Vector3 in [d.at, d.at + d.a * d.n, d.at + go, d.at + go + d.a * d.n]:
			box_all = box_all.merge(AABB(end, Vector3.ZERO).grow(0.2))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = box_all
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/wake.gdshader")
	mat.set_shader_parameter("glide", glide)
	mi.material_override = mat
	mi.set_meta("smoke", glide)
	m.add_child(mi)


## Moving water, one mesh for a place (world/stream.gdshader, meta "smoke": it
## gets the test's clock). `still`: faces that stay and glimmer, [a, b, c,
## colour]; `bits`: foam running from one point to another over and over,
## [from, to, seconds, corners about its middle (three or four), facing, colour].
func run_water(still: Array, bits: Array) -> void:
	# Its own chance, so the place around it stays as it is.
	var rw := RandomNumberGenerator.new()
	rw.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var box := AABB(still[0][0] if not still.is_empty() else bits[0][0], Vector3.ZERO)
	for f: Array in still:
		var mid: Vector3 = (f[0] + f[1] + f[2]) / 3.0
		var ph := rw.randf()
		var turned: bool = (f[1] - f[0]).cross(f[2] - f[0]).y > 0.0
		for k: int in [0, 2, 1] if turned else [0, 1, 2]:
			st.set_normal(Vector3.UP)
			st.set_color(f[3])
			st.set_custom(0, Color(mid.x, mid.y, mid.z, ph))
			st.set_custom(1, Color(0, 0, 0, 0))
			st.add_vertex(f[k])
			box = box.expand(f[k])
	for b: Array in bits:
		var d: Vector3 = b[1] - b[0]
		var ph := rw.randf()
		var c: Array = b[3]
		var order := [0, 1, 2] if c.size() == 3 else [0, 1, 2, 0, 2, 3]
		if (c[1] - c[0]).cross(c[2] - c[0]).dot(b[4]) > 0.0:
			order.reverse()
		for k: int in order:
			st.set_normal(b[4])
			st.set_color(b[5])
			st.set_custom(0, Color(b[0].x, b[0].y, b[0].z, ph))
			st.set_custom(1, Color(d.x, d.y, d.z, b[2]))
			st.add_vertex(c[k])
		box = box.expand(b[0]).expand(b[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = box.grow(0.15)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/stream.gdshader")
	mi.material_override = mat
	mi.set_meta("smoke", Vector4(0, 0, 0, 1))
	m.add_child(mi)


## White water running down a fall over the shapes already there: slivers that
## fall along `path` (points from the lip down), `side` the way across it, `w`
## wide; `per`: how many to each stretch, `speed` in units a second at the lip.
func falling(path: Array, side: Vector3, w: float, per := 8, speed := 0.9, lift := 0.03, key := "A6D2E2") -> void:
	if _falls.is_empty():
		_fall_rng.seed = 29
	var total := 0.0
	for i in path.size() - 1:
		total += (path[i] as Vector3).distance_to(path[i + 1])
	var cut := maxi(1, roundi(total / 0.45))
	var last := 0
	var gone := 0.0
	var down := 0.0
	for i in range(1, path.size()):
		gone += (path[i] as Vector3).distance_to(path[i - 1])
		if gone < total / cut - 0.001 and i < path.size() - 1:
			continue
		var a: Vector3 = path[last]
		var b: Vector3 = path[i]
		var d := (b - a).normalized()
		var n := side.cross(d).normalized()
		if n.y < 0.0 or (absf(n.y) < 0.05 and n.z < 0.0):
			n = -n
		# Over the face's bumps between the two ends.
		var up := lift
		for k in range(last, i + 1):
			up = maxf(up, n.dot((path[k] as Vector3) - a) + lift)
		var pace := sqrt(speed * speed + 5.0 * down)
		for k in per:
			var off := side * (_fall_rng.randf_range(-0.42, 0.42) * w) + n * up
			var l := _fall_rng.randf_range(0.1, 0.2) * minf(1.0, gone / 0.3)
			var t := _fall_rng.randf_range(0.011, 0.02)
			_falls.append([a + off, b + off, gone / pace * _fall_rng.randf_range(0.9, 1.15),
				[side * -t, d * -l * 0.6, side * t, d * l], n, Color(key)])
		down += maxf(0.0, a.y - b.y)
		last = i
		gone = 0.0


## Gathers everything added to the model since `before` (its child count then)
## into one node at `at`, so it can move as one: meta "spin", "glide" or "flow"
## (LevelView).
func group(before: int, at: Vector3, meta: String, value: Vector4) -> Node3D:
	var parts: Array = m.get_children().slice(before)
	var node := Node3D.new()
	node.position = at
	node.set_meta(meta, value)
	if meta == "glide":
		node.set_meta("glide_from", at)
		for d: Dictionary in _plumes:
			if d.child >= before:
				# An engine: its smoke moves with it, and it starts and stops
				# gently.
				d.moves = true
				d.glide = value
				node.set_meta("gentle", true)
		for d: Dictionary in _wakes:
			if d.child >= before:
				# The wake's clock has the boat set off and stop gently.
				d.glide = value
				node.set_meta("eased", true)
	m.add_child(node)
	for q: Node in parts:
		var mi := q as Node3D
		var xf := mi.transform
		m.remove_child(mi)
		node.add_child(mi)
		mi.transform = Transform3D(Basis(), -at) * xf
	return node
