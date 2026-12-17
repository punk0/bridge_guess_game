## Up the valley, the fifth place: a Dales village in autumn. The road climbs
## across the gap (the right bank is higher, see hills_smooth's `lift`). A
## stone railway viaduct crosses the head of the valley with a steam train on
## it; a village of gritstone cottages climbs the right bank, with a church
## with a square tower, a pub and a red phone box; a cricket match on the
## green on the left bank; dry-stone walls dividing the hillsides into fields,
## little stone field barns, pale limestone scars; woods in autumn colours.
## Crisp autumn light (the scenario's `light`).
## Built on hills_mill.gd's helpers (its walls along the road among them).
extends "res://world/hills_mill.gd"

const D_GRASS_A := Color("94B254")
const D_GRASS_B := Color("7E9E46")
const D_MEADOW := Color("AFBD66")
const ROUGH := Color("C2AE68")          # dry upland grass
const LIMESTONE := Color("D6D2C6")
const LIMESTONE_DARK := Color("BDB8AA")
const GRIT := ["B3A991", "A79D85", "BCB39C", "9F957E"]    # gritstone walls
const GRIT_DARK := "8E8572"
const AUTUMN := ["D9822B", "E2A43A", "C45A2A", "B5452C", "E8C24A", "9AA23E", "CF6B2C"]
const VIADUCT_STONE := ["A39B8B", "AFA797", "978F80"]
const D_FIELDS := ["", "A7C063", "8FB052", "C9B86C", "", "B3C46A", "8A6A4E", "9DB85C", "D2C27A"]
const D_ANGLE := 0.42
const D_SIZE := Vector2(1.55, 1.25)

const GREEN := Vector2(-3.7, -2.75)     # the cricket green's centre
const GREEN_R := 0.95
const PUB := Vector2(2.95, -1.75)
const CHURCH := Vector2(5.35, -5.15)
const VIADUCT_Z := -6.2
const VIADUCT_Y := 1.25
## Places scenery keeps out of: [x, z, radius].
const D_ZONES := [
	[-3.7, -2.75, 1.25],             # the green
	[-5.0, -3.75, 0.55],             # the pavilion
	[2.95, -1.75, 0.55],             # the pub
	[3.15, -2.85, 0.45], [3.75, -3.1, 0.45], [4.35, -3.4, 0.45], [4.95, -3.7, 0.45],    # the terrace
	[2.55, -3.9, 0.4], [3.55, -4.45, 0.45],   # cottages behind
	[5.35, -5.15, 0.95],             # the church
	[-6.1, -5.6, 0.4], [6.6, -6.9, 0.4], [-2.6, -6.6, 0.4], [3.1, -7.6, 0.4],   # field barns
	[-3.0, 1.75, 0.45], [-3.5, 2.2, 0.25], [-4.0, 2.05, 0.25], [-3.2, 2.5, 0.25], [-4.6, 2.4, 0.25],   # the path and sheep
]
const BARNS := [[-6.1, -5.6, 0.5], [6.6, -6.9, -0.3], [-2.6, -6.6, 0.2], [3.1, -7.6, -0.6]]
const SHEEP_D := [[6.1, -2.4, 0.6], [6.6, -2.9, 2.2], [5.8, -3.0, 4.0], [7.2, -4.4, 1.4], [6.8, -4.9, 3.2],
	[-6.4, -4.3, 1.0], [-6.9, -4.9, 2.6], [-5.6, -6.6, 0.3],
	[-5.6, -1.55, 0.4], [-6.2, -1.85, 2.0], [-6.9, -1.45, 3.6], [-5.3, -2.15, 5.0], [-7.4, -2.3, 1.2]]


## Stones standing in the river: [share of the half width, z, size].
const D_STREAM := [[0.4, -2.4, 0.2], [-0.4, -3.4, 0.22], [0.1, -4.6, 0.24], [-0.45, 1.8, 0.17], [0.5, 3.0, 0.2], [0.1, 4.6, 0.2]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 53
	noise.seed = 29
	noise.frequency = 0.25
	fence_rails = false
	near_z = 7.8
	signpost_labels = ["Packhorse Lane", "Village"]
	keep_out = D_ZONES
	rock_cols = ["D3CFC2", "C6C1B2", "DEDACE", "BDB8A8"]
	leaf_cols = ["B5A545", "A3A244", "C79A3C"]
	cover_cols = ["B2BC62", "C6C272", "9CB054", "CDB56A"]
	petals = ["F4D35E", "FFFFFF", "B58CE0"]
	flower_share = 0.1
	fern_share = 0.1
	_rich_start(53, D_STREAM, 140, 70)
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_walls()
	_field_walls()
	_terrace()
	_pub()
	_d_church()
	_field_barns()
	_cricket()
	_d_sheep()
	_woods()
	_near_bridge()
	_scatter()
	_foreground()
	_footpath()
	_shore()
	_leaves()
	_ledges()
	_heron()
	_clouds()
	_scars()
	_outcrops()
	_edge_stones(-9.0, 6.8, 0.13, 0.3, 0.26)
	_far_wood(-9.0, 9.0, -17.0, -11.5, 60, ["CDB98A", "D6C79A", "BFC08E", "D9B98C"])
	_cover_r(380, -8.5, 3.4)
	_cover_r(180, 0.5, 5.6, 0.75, 1.15)
	grow()


## The mown green and the pitch stay clear.
func _may_cover(x: float, z: float) -> bool:
	return super(x, z) and Vector2(x, z).distance_to(GREEN) > GREEN_R + 0.05


## The water reaches as far toward the camera as the ground (near_z).
func water_args() -> Array:
	var a := super.water_args()
	var far: float = a[1].z - a[0].z / 2.0
	a[0].z = near_z + 0.1 - far
	a[1].z = (near_z + 0.1 + far) / 2.0
	a[2] = Color("4B9DB0")
	return a


# ---------------------------------------------------------------- ground

## Autumn grass: greener by the river, dry and golden up the hills; walled
## fields on the slopes; the cricket green mown in stripes.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := D_GRASS_A.lerp(D_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(D_MEADOW, smoothstep(0.15, 0.4, n3))
	# Rough upland grass high up at the back.
	var up := smoothstep(-6.5, -10.0, z) * smoothstep(half + 1.5, half + 3.5, across(xs, z))
	if up > 0.0:
		var n5 := noise.get_noise_2d(wx * 0.6 + 200.0, z * 0.6)
		g = g.lerp(ROUGH, up * smoothstep(-0.25, 0.15, n5))
	var back := _field_mask(xs, z)
	if back > 0.0 and not _in_village(wx, z):
		var f := _field(wx, z)
		if f != "":
			g = g.lerp(Color(f), back)
	# The cricket green.
	var gd := Vector2(wx, z).distance_to(GREEN)
	if gd < GREEN_R + 0.1:
		var stripe := posmod(floori((wx - GREEN.x) * 4.0), 2) == 0
		var mown := Color("8CC25A") if stripe else Color("9CCC64")
		g = g.lerp(mown, smoothstep(GREEN_R + 0.1, GREEN_R - 0.05, gd))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := PEBBLE.lerp(Color("7A6450"), smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _in_village(xs: float, z: float) -> bool:
	return xs > 2.2 and xs < 6.4 and z > -6.3 and z < -1.2


## Steep ground is pale limestone, in bands where the beds lie (a gorge
## like the Dales' scars): darker and wet near the water, tufts of grass on
## the ledges.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var scar := smoothstep(0.78, 0.5, n.y)
	if scar <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 2.5 + 11.0, mid.y * 4.0 + mid.z * 2.0)
	var bed := posmod(floori((mid.y + 0.37 * k) * 7.0), 3)
	var stone := [LIMESTONE, LIMESTONE_DARK, LIMESTONE.lerp(LIMESTONE_DARK, 0.45)][bed] as Color
	stone = stone.lerp(Color("D9D0BC"), clampf(0.3 + k, 0.0, 0.5))
	var wet := smoothstep(water_y + 0.32, water_y + 0.05, mid.y)
	stone = stone.lerp(Color("8C8A80"), wet * 0.7)
	return c.lerp(stone, scar * 0.92)


## No built abutments: the bank under each bridge end is the gorge's own
## rock face (the ground drops straight down there, coloured as limestone).
func _flush_abutments() -> void:
	pass


## Walled fields come down near the road (the mill's start further back).
func _field_mask(xs: float, z: float) -> float:
	return smoothstep(-0.85, -1.4, z) * smoothstep(half + 0.8, half + 1.4, across(xs, z))


func _field_uv(xs: float, z: float) -> Vector2:
	var c := cos(D_ANGLE)
	var s := sin(D_ANGLE)
	return Vector2((xs * c + z * s) / D_SIZE.x, (-xs * s + z * c) / D_SIZE.y)


func _from_field_uv(uv: Vector2) -> Vector2:
	var c := cos(D_ANGLE)
	var s := sin(D_ANGLE)
	var u := uv.x * D_SIZE.x
	var v := uv.y * D_SIZE.y
	return Vector2(u * c - v * s, u * s + v * c)


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return D_FIELDS[_cell_hash(floori(uv.x), floori(uv.y)) % D_FIELDS.size()]


## Dry-stone walls along the fields' edges (where the mill's valley has
## hedges); a few edges left open, now and then a gap with a gate post.
func _field_walls() -> void:
	for dir in [0, 1]:
		for line in range(-8, 8):
			for cell in range(-12, 4):
				if _cell_hash(line * 5 + dir, cell + 7) % 5 == 0:
					continue
				var t := 0.0
				var cell_len: float = D_SIZE.y if dir == 0 else D_SIZE.x
				while t < 1.0:
					var uv := Vector2(line, cell + t) if dir == 0 else Vector2(cell + t, line)
					var p2 := _from_field_uv(uv)
					var step := 0.2 / cell_len
					t += step
					var xs := p2.x
					var z := p2.y
					if z < -9.0 or absf(xs) > 8.4 or _field_mask(_rx(xs, z), z) < 0.9 or _blocked(xs, z):
						continue
					var q2 := _from_field_uv(uv + (Vector2(0, step) if dir == 0 else Vector2(step, 0)))
					var a := g(xs, z)
					var b := g(q2.x, q2.y)
					var mid := (a + b) / 2.0
					var along := b - a
					var yaw := -atan2(along.z, along.x)
					var l := Vector2(along.x, along.z).length() + 0.01
					var col: String = GRIT[rng.randi() % GRIT.size()]
					box(Vector3(l, 0.08, 0.07), mid + Vector3(0, 0.03, 0), col, yaw)
					box(Vector3(l, 0.03, 0.085), mid + Vector3(0, 0.08, 0), GRIT_DARK, yaw, false)


# ---------------------------------------------------------------- viaduct

## A railway viaduct of stone arches across the head of the valley: piers
## down to the ground wherever it is below the deck, a parapet each side,
## the track on top.
func _viaduct() -> void:
	var span := 0.62
	var pier_w := 0.15
	var depth := 0.34
	var z := VIADUCT_Z
	var top := VIADUCT_Y
	var x := -7.2
	var first := INF
	var last := -INF
	while x <= 7.2:
		var gy := h(x, z)
		if gy < top - 0.12:
			# A pier from below the ground up to the arches' springing.
			var spring := top - 0.42
			var foot := gy - 0.15
			if spring > foot:
				box(Vector3(pier_w, spring - foot, depth), Vector3(x, (spring + foot) / 2.0, z), VIADUCT_STONE[rng.randi() % 3])
				# A cutwater, wider at the foot.
				box(Vector3(pier_w + 0.04, 0.12, depth + 0.04), Vector3(x, spring - 0.02, z), "8E877A", 0.0, false)
			first = minf(first, x)
			last = maxf(last, x)
		x += span
	if first == INF:
		return
	# Arches between neighbouring piers, and the wall above them up to the deck.
	var r := (span - pier_w) / 2.0
	x = first
	while x < last - 0.01:
		var cx := x + span / 2.0
		var spring := top - 0.42
		var steps := 8
		for k in steps:
			var a0 := PI * k / steps
			var a1 := PI * (k + 1) / steps
			var p0 := Vector2(cx - cos(a0) * r, spring + sin(a0) * r)
			var p1 := Vector2(cx - cos(a1) * r, spring + sin(a1) * r)
			# The wall from this bit of the arch up to the deck, each side.
			prism([Vector2(p0.x, p0.y), Vector2(p1.x, p1.y), Vector2(p1.x, top), Vector2(p0.x, top)], depth,
				Transform3D(Basis(), Vector3(0, 0, z)), VIADUCT_STONE[k % 3])
			# Voussoirs: a darker ring round the arch on both faces.
			for fz in [-1.0, 1.0]:
				var mid := (p0 + p1) / 2.0
				var out := Vector2(mid.x - cx, mid.y - spring).normalized()
				box(Vector3((p1 - p0).length() + 0.004, 0.035, 0.012),
					Vector3(mid.x + out.x * 0.018, mid.y + out.y * 0.018, z + fz * (depth / 2.0 + 0.004)), "857E70",
					-atan2(p1.y - p0.y, p1.x - p0.x) * 0.0)
		# The pier's top between arches, up to the deck.
		x += span
	# The deck, a string course, parapets and the track.
	var l := last - first + span
	var dc := (first + last) / 2.0
	box(Vector3(l, 0.06, depth + 0.04), Vector3(dc, top + 0.03, z), "9A9283")
	box(Vector3(l, 0.025, depth + 0.07), Vector3(dc, top - 0.01, z), "B4AC9C", 0.0, false)
	for fz in [-1.0, 1.0]:
		box(Vector3(l, 0.07, 0.03), Vector3(dc, top + 0.095, z + fz * (depth / 2.0 + 0.005)), "A39B8B")
	for rz in [-0.045, 0.045]:
		box(Vector3(l, 0.012, 0.012), Vector3(dc, top + 0.066, z + rz), "4A4642", 0.0, false)
	_viaduct_ends = Vector2(first - span / 2.0, last + span / 2.0)


var _viaduct_ends := Vector2.ZERO


## A little steam train crossing: a green engine with a tall chimney and
## a plume of steam drifting back, a tender and three maroon carriages.
func _train() -> void:
	if _viaduct_ends == Vector2.ZERO:
		return
	var z := VIADUCT_Z
	var y := VIADUCT_Y + 0.07
	var x0 := lerpf(_viaduct_ends.x, _viaduct_ends.y, 0.3)
	# The engine, facing +x.
	var e := Vector3(x0, y, z)
	box(Vector3(0.36, 0.035, 0.17), e + Vector3(0, 0.03, 0), "2B2B2B")
	cyl(0.07, 0.3, e + Vector3(0.04, 0.12, 0), "2F5D45", 12, -1.0, Basis(Vector3.BACK, PI / 2.0))
	box(Vector3(0.12, 0.17, 0.17), e + Vector3(-0.13, 0.13, 0), "2F5D45")
	box(Vector3(0.15, 0.02, 0.19), e + Vector3(-0.13, 0.225, 0), "1E2326")
	cyl(0.022, 0.09, e + Vector3(0.15, 0.22, 0), "1E2326", 10)
	sph(Vector3.ONE * 0.04, e + Vector3(0.05, 0.2, 0), "C9A24A", 8)
	box(Vector3(0.02, 0.05, 0.16), e + Vector3(0.2, 0.07, 0), "B5302A", 0.0, false)
	for wx in [-0.1, 0.02, 0.12]:
		for wz in [-0.075, 0.075]:
			cyl(0.035, 0.02, e + Vector3(wx, 0.035, wz), "B5302A", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	# Steam: puffs rising and drifting back over the train.
	for k in 7:
		var t := float(k)
		var s := 0.07 + 0.025 * t
		sph(Vector3(s, s * 0.8, s), e + Vector3(0.15 - 0.1 * t, 0.3 + 0.05 * t + 0.01 * t * t, 0.01 * t), "F6F7F8", 8)
	# Tender and carriages.
	var tx := x0 - 0.3
	box(Vector3(0.18, 0.13, 0.16), Vector3(tx, y + 0.1, z), "2F5D45")
	box(Vector3(0.16, 0.03, 0.14), Vector3(tx, y + 0.175, z), "1E1E1E", 0.0, false)
	var cx := tx - 0.3
	for k in 3:
		box(Vector3(0.34, 0.15, 0.16), Vector3(cx, y + 0.11, z), "7A2E2E")
		box(Vector3(0.36, 0.025, 0.18), Vector3(cx, y + 0.195, z), "4A4A4A")
		for fz in [-1.0, 1.0]:
			box(Vector3(0.3, 0.045, 0.004), Vector3(cx, y + 0.13, z + fz * 0.081), "E8DCC0", 0.0, false)
		cx -= 0.37


# ---------------------------------------------------------------- village

## A terrace of gritstone cottages stepping up the hill beside a lane, each
## a little higher than the last, slate roofs, chimneys with smoke.
func _terrace() -> void:
	var doors := ["2F5D45", "8E2A22", "3F6A8A", "6E4A2E"]
	var spots := [[3.15, -2.85], [3.75, -3.1], [4.35, -3.4], [4.95, -3.7]]
	for i in spots.size():
		var at := Vector2(spots[i][0], spots[i][1])
		var yaw := 0.45
		var wall: String = GRIT[i % GRIT.size()]
		var fr := gable(at, 0.58, 0.46, 0.4, 0.22, yaw, wall, SLATE, GRIT_DARK)
		window(fr, Vector3(-0.15, 0.27, 0.235), Vector3(0, 0, 1), Vector2(0.09, 0.09))
		window(fr, Vector3(0.15, 0.27, 0.235), Vector3(0, 0, 1), Vector2(0.09, 0.09))
		window(fr, Vector3(-0.15, 0.1, 0.235), Vector3(0, 0, 1), Vector2(0.09, 0.08))
		box(Vector3(0.09, 0.17, 0.014), fr * Vector3(0.14, 0.085, 0.236), doors[i], yaw, false)
		# A stone lintel over the door.
		box(Vector3(0.12, 0.02, 0.02), fr * Vector3(0.14, 0.18, 0.24), "CFC6B0", yaw, false)
		var ch := fr * Vector3(-0.27, 0.6, 0.0)
		box(Vector3(0.07, 0.18, 0.12), ch, GRIT_DARK, yaw)
		for k in 2:
			cyl(0.012, 0.04, ch + Vector3(0, 0.1, (k - 0.5) * 0.05), "B5653F", 6)
		if i % 2 == 0:
			_smoke(ch + Vector3(0, 0.13, 0))
	# Two cottages behind, and a garden wall along the front.
	for c in [[2.55, -3.9, 0.3], [3.55, -4.45, 0.6]]:
		var fr := gable(Vector2(c[0], c[1]), 0.62, 0.48, 0.36, 0.24, c[2], GRIT[2], SLATE, GRIT_DARK)
		window(fr, Vector3(-0.16, 0.22, 0.245), Vector3(0, 0, 1), Vector2(0.09, 0.09))
		window(fr, Vector3(0.16, 0.22, 0.245), Vector3(0, 0, 1), Vector2(0.09, 0.09))
		box(Vector3(0.08, 0.24, 0.1), fr * Vector3(0.29, 0.5, 0.0), GRIT_DARK, c[2])
	_beech(g(2.4, -4.8), 0.95)
	autumn_tree(g(5.7, -2.7), 1.0)
	autumn_tree(g(2.6, -2.75), 0.8)


## Chimney smoke: puffs rising and leaning away on the wind.
func _smoke(at: Vector3) -> void:
	for k in 4:
		var t := float(k)
		var s := 0.03 + 0.016 * t
		sph(Vector3(s, s * 0.8, s), at + Vector3(0.035 * t + 0.01 * t * t, 0.055 * t + 0.03, -0.015 * t),
			["D5D8DC", "DDE0E3", "E3E5E8", "E8EAEC"][k], 6)


## The pub by the road on the right, its sign on a post, benches outside.
func _pub() -> void:
	var yaw := 0.05
	var fr := gable(PUB, 0.9, 0.5, 0.42, 0.24, yaw, "EFE8D8", SLATE, GRIT_DARK)
	for wx in [-0.3, -0.1, 0.24]:
		window(fr, Vector3(wx, 0.28, 0.255), Vector3(0, 0, 1), Vector2(0.09, 0.09))
	window(fr, Vector3(-0.3, 0.1, 0.255), Vector3(0, 0, 1), Vector2(0.11, 0.09))
	window(fr, Vector3(-0.1, 0.1, 0.255), Vector3(0, 0, 1), Vector2(0.11, 0.09))
	box(Vector3(0.1, 0.18, 0.014), fr * Vector3(0.1, 0.09, 0.256), "2A3F2E", yaw, false)
	box(Vector3(0.5, 0.05, 0.012), fr * Vector3(-0.12, 0.37, 0.258), "2A3F2E", yaw, false)
	label("THE PACKHORSE", fr * Vector3(-0.12, 0.37, 0.266), fr.basis.z, 22, Color("E8D59A"))
	for k in 2:
		var ch := fr * Vector3(-0.43 + k * 0.86, 0.6, 0.0)
		box(Vector3(0.08, 0.2, 0.12), ch, GRIT_DARK, yaw)
	_smoke(fr * Vector3(-0.43, 0.72, 0.0))
	# The sign on a post at the roadside, facing the road.
	var sp := g(PUB.x - 0.55, PUB.y + 0.75)
	box(Vector3(0.025, 0.5, 0.025), sp + Vector3(0, 0.25, 0), "2A3F2E")
	box(Vector3(0.2, 0.015, 0.015), sp + Vector3(0.09, 0.48, 0), "2A3F2E")
	box(Vector3(0.14, 0.17, 0.012), sp + Vector3(0.12, 0.37, 0), "2A3F2E")
	box(Vector3(0.11, 0.13, 0.014), sp + Vector3(0.12, 0.37, 0), "C9A24A", 0.0, false)
	# Benches and a red phone box.
	for b in [[PUB.x + 0.3, PUB.y + 0.52], [PUB.x - 0.15, PUB.y + 0.55]]:
		var bp := g(b[0], b[1])
		box(Vector3(0.22, 0.02, 0.1), bp + Vector3(0, 0.07, 0), "8B6A48")
		for sz in [-1.0, 1.0]:
			box(Vector3(0.22, 0.015, 0.035), bp + Vector3(0, 0.045, sz * 0.08), "8B6A48")
			box(Vector3(0.02, 0.07, 0.17), bp + Vector3(sz * 0.08, 0.035, 0), "6E5236")
	var kb := g(PUB.x + 0.62, PUB.y + 0.35)
	box(Vector3(0.1, 0.27, 0.1), kb + Vector3(0, 0.135, 0), "C8302A")
	box(Vector3(0.11, 0.025, 0.11), kb + Vector3(0, 0.285, 0), "C8302A")
	for k in 4:
		var a := k * PI / 2.0
		box(Vector3(0.06, 0.17, 0.004), kb + Vector3(sin(a) * 0.051, 0.14, cos(a) * 0.051), "DCE8EE", a, false)
		box(Vector3(0.07, 0.016, 0.004), kb + Vector3(sin(a) * 0.052, 0.245, cos(a) * 0.052), "F4F1E8", a, false)


## The church on the hill behind the village: a nave and a square tower with
## battlements and pinnacles, a clock; gravestones and a yew.
func _d_church() -> void:
	var yaw := -0.3
	var fr := gable(CHURCH, 1.05, 0.52, 0.48, 0.3, yaw, "ADA48F", SLATE, GRIT_DARK)
	for wx in [-0.28, 0.02, 0.32]:
		box(Vector3(0.085, 0.22, 0.014), fr * Vector3(wx, 0.25, 0.265), "D2C9B4", yaw, false)
		box(Vector3(0.06, 0.18, 0.016), fr * Vector3(wx, 0.24, 0.268), "4A5A6A", yaw, false)
	var tw := fr * Vector3(-0.72, 0.0, 0.0)
	var th := 1.0
	box(Vector3(0.38, th + 0.1, 0.38), tw + Vector3(0, th / 2.0 - 0.05, 0), "A39A84", yaw)
	box(Vector3(0.41, 0.04, 0.41), tw + Vector3(0, th * 0.62, 0), "B9B09A", yaw, false)
	box(Vector3(0.42, 0.05, 0.42), tw + Vector3(0, th + 0.02, 0), "B9B09A", yaw)
	var bs := Basis(Vector3.UP, yaw)
	# Battlements: merlons round the top, a pinnacle at each corner.
	for k in 4:
		var side: Vector3 = bs * [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)][k]
		var along := Vector3(side.z, 0, -side.x)
		for j in [-1.0, 0.0, 1.0]:
			box(Vector3(0.07, 0.07, 0.07), tw + Vector3(0, th + 0.08, 0) + side * 0.18 + along * j * 0.11, "A39A84", yaw)
		var corner: Vector3 = tw + Vector3(0, th + 0.04, 0) + (side + along) * 0.19
		cyl(0.025, 0.2, corner + Vector3(0, 0.1, 0), "A39A84", 4, 0.0)
		# Belfry louvres.
		box(Vector3(0.1, 0.14, 0.02), tw + Vector3(0, th - 0.16, 0) + side * 0.19, "3A3F44", yaw + k * PI / 2.0, false)
	var clock := tw + bs * Vector3(0, th - 0.42, 0.195)
	cyl(0.07, 0.012, clock, "F4F1E8", 16, -1.0, bs * Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.008, 0.05, 0.006), clock + bs * Vector3(0, 0.02, 0.008), "1E2326", yaw, false)
	m._box(Vector3(0.006, 0.04, 0.006), Transform3D(bs * Basis(Vector3.BACK, -1.0), clock + bs * Vector3(0.016, 0.006, 0.008)), "1E2326", true, false)
	box(Vector3(0.1, 0.2, 0.014), tw + bs * Vector3(0, 0.1, 0.195), "4A3B2E", yaw, false)
	for k in 8:
		var gp := fr * Vector3(rng.randf_range(-0.45, 0.5), 0, rng.randf_range(0.5, 0.9))
		var gs := g(gp.x, gp.z)
		box(Vector3(0.06, 0.085, 0.018), gs + Vector3(0, 0.04, 0), ["B7B3AA", "A8A49B", "C4C0B6"][k % 3], yaw + rng.randf_range(-0.12, 0.12), false)
	var yew := fr * Vector3(0.75, 0, 0.6)
	yew = g(yew.x, yew.z)
	cyl(0.04, 0.2, yew + Vector3(0, 0.1, 0), "6B4A33", 8)
	sph(Vector3(0.38, 0.46, 0.38), yew + Vector3(0, 0.36, 0), "2F5E33", 10)
	autumn_tree(fr * Vector3(-0.3, 0, -0.75) * Vector3(1, 0, 1) + Vector3(0, h((fr * Vector3(-0.3, 0, -0.75)).x, (fr * Vector3(-0.3, 0, -0.75)).z), 0), 1.1)


## Little stone barns out in the fields, one to a field or two.
func _field_barns() -> void:
	for b in BARNS:
		var fr := gable(Vector2(b[0], b[1]), 0.46, 0.3, 0.26, 0.17, b[2], GRIT[1], SLATE, GRIT_DARK)
		box(Vector3(0.12, 0.17, 0.014), fr * Vector3(0.05, 0.085, 0.151), "4A3B2E", b[2], false)
		box(Vector3(0.05, 0.05, 0.014), fr * Vector3(-0.15, 0.17, 0.151), "2E2A26", b[2], false)


## The cricket match: the square, two batsmen and the bowler, fielders round,
## the umpire, a white pavilion with a green roof, a sight screen.
func _cricket() -> void:
	# The pitch, cut short, in lengths that follow the ground.
	for k in 4:
		var a := g(GREEN.x, GREEN.y - 0.52 + k * 0.26)
		var b := g(GREEN.x, GREEN.y - 0.26 + k * 0.26)
		m._box(Vector3(0.15, 0.012, a.distance_to(b) + 0.004), Transform3D(Basis.looking_at(b - a), (a + b) / 2.0), "D9CF98")
	for sz in [-1.0, 1.0]:
		for sx in [-0.016, 0.0, 0.016]:
			cyl(0.004, 0.085, g(GREEN.x + sx, GREEN.y + sz * 0.42) + Vector3(0, 0.042, 0), "F2EEE0", 5)
		box(Vector3(0.042, 0.005, 0.007), g(GREEN.x, GREEN.y + sz * 0.42) + Vector3(0, 0.087, 0), "D8B47A", 0.0, false)
	_player(g(GREEN.x + 0.05, GREEN.y + 0.35), PI, "bat")
	_player(g(GREEN.x - 0.1, GREEN.y - 0.33), 0.0, "bat")
	_player(g(GREEN.x + 0.08, GREEN.y - 0.6), 0.0, "bowl")
	folk(g(GREEN.x - 0.13, GREEN.y - 0.56), 0.0, "F6F4EC", "2B2F36", {hat = "brim", hat_col = "F4F1E6"})      # the umpire
	for f in [[0.62, 0.35], [-0.66, 0.1], [0.72, -0.35], [-0.42, -0.72], [0.12, 0.74], [-0.6, 0.6]]:
		_player(g(GREEN.x + f[0], GREEN.y + f[1]), atan2(-f[0], -f[1]), "field")
	# The pavilion.
	var fr := gable(Vector2(-5.0, -3.75), 0.66, 0.38, 0.33, 0.17, 0.7, "F4F1E8", "3E6B4A", "B9B09A")
	for k in 3:
		cyl(0.01, 0.29, fr * Vector3(-0.2 + k * 0.2, 0.145, 0.27), "F4F1E8", 6)
	box(Vector3(0.66, 0.015, 0.16), fr * Vector3(0, 0.3, 0.23), "3E6B4A", 0.7)
	box(Vector3(0.5, 0.12, 0.014), fr * Vector3(0, 0.12, 0.181), "4A5A6A", 0.7, false)
	box(Vector3(0.1, 0.06, 0.06), fr * Vector3(0, 0.48, 0), "F4F1E8", 0.7)
	sph(Vector3.ONE * 0.03, fr * Vector3(0, 0.52, 0), "1E2326", 8)
	# The scoreboard and a sight screen.
	var sb := g(-2.75, -3.75)
	box(Vector3(0.22, 0.14, 0.03), sb + Vector3(0, 0.17, 0), "2A3F2E", -0.4)
	label("142-6", sb + Vector3(0, 0.18, 0.02), Vector3(0.39, 0, 0.92), 26, Color("F4F1E8"))
	for k in 2:
		box(Vector3(0.02, 0.1, 0.02), sb + Vector3(-0.08 + k * 0.16, 0.05, 0), "2A3F2E")
	var ss := g(GREEN.x, GREEN.y - GREEN_R - 0.08)
	box(Vector3(0.36, 0.2, 0.02), ss + Vector3(0, 0.12, 0), "F8F8F4")
	for k in 2:
		box(Vector3(0.02, 0.04, 0.06), ss + Vector3(-0.15 + k * 0.3, 0.02, 0.02), "B9B09A")


## A cricketer in whites: batting (helmet, pads, the bat down), bowling (an
## arm up with the red ball) or in the field in a blue cap.
func _player(p: Vector3, yaw: float, what: String) -> void:
	var r := Basis(Vector3.UP, yaw)
	match what:
		"bat":
			folk(p, yaw, "F6F4EC", "F2F0E8", {pose = "carry", bend = 0.25, hat = "wool", hat_col = "2A3F6E"})
			beam(p + r * Vector3(0, 0.15, 0.055), p + r * Vector3(0.0, 0.1, 0.075), 0.005, "3A3F44", 5)
			m._box(Vector3(0.024, 0.085, 0.01), Transform3D(r * Basis(Vector3.RIGHT, -0.35), p + r * Vector3(0, 0.058, 0.092)), "E0BE86")
			for s in [-1.0, 1.0]:
				m._box(Vector3(0.026, 0.07, 0.012), Transform3D(r, p + r * Vector3(s * 0.02, 0.045, 0.016)), "FAF8F0")
		"bowl":
			folk(p, yaw, "F6F4EC", "F2F0E8", {pose = "pick", hat_col = "6B4428"})
			sph(Vector3.ONE * 0.02, p + r * Vector3(0.046, 0.29, 0.03), "C02A22", 6)
		_:
			folk(p, yaw, "F6F4EC", "F2F0E8", {pose = ["stand", "walk", "carry"][rng.randi() % 3], hat = "cap", hat_col = "2A3F6E"})


func _d_sheep() -> void:
	for s in SHEEP_D:
		_sheep(g(s[0], s[1]) - Vector3(0, 0.01, 0), s[2])


# ---------------------------------------------------------------- trees

## A broadleaf in autumn: a trunk and a few rounded crowns in turning colours.
func autumn_tree(p: Vector3, s: float) -> void:
	var a: String = AUTUMN[rng.randi() % AUTUMN.size()]
	_big.append(["_tree_r", p, s, [a, a, AUTUMN[rng.randi() % AUTUMN.size()]], "75604E"])


## A low bush in turning colours: a few small rounded clumps.
func autumn_bush(p: Vector3, s: float) -> void:
	_big.append(["_bush_r", p, s * 0.85, "", [AUTUMN[rng.randi() % AUTUMN.size()], AUTUMN[rng.randi() % AUTUMN.size()]]])


## A tall slim larch, gone gold.
func larch(p: Vector3, s: float) -> void:
	_big.append(["_fir_r", p, s * 1.05, ["DDAC45", "E6BC54", "CF9A3A"]])


## Woods in autumn colours: down the left hillside by the green, along the
## river, and a dark band of conifers high on the right.
func _woods() -> void:
	var woods := [[-5.6, -1.9, 0.9, 9], [-2.6, -4.9, 0.8, 7], [6.8, -8.2, 1.0, 8], [-4.5, -7.6, 1.1, 9], [1.8, -6.4, 0.6, 5]]
	for w in woods:
		var placed := 0
		var tries := 0
		while placed < w[3] and tries < 60:
			tries += 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * float(w[2])
			var xs: float = w[0] + cos(a) * r
			var z: float = w[1] + sin(a) * r * 0.7
			if _blocked(xs, z):
				continue
			var p := g(xs, z) - Vector3(0, 0.01, 0)
			var k := rng.randf()
			if k < 0.62:
				autumn_tree(p, rng.randf_range(0.8, 1.15))
			elif k < 0.85:
				larch(p, rng.randf_range(0.9, 1.2))
			else:
				pine(p, rng.randf_range(0.9, 1.1))
			placed += 1


func _near_bridge() -> void:
	autumn_tree(g(-2.55, -1.45), 0.95)
	bush(g(-2.35, -1.0), 0.85)
	rock(g(-2.75, -1.1), 0.8)
	larch(g(2.3, -1.15), 0.85)
	bush(g(2.4, -0.98), 0.8)
	bush(g(-2.6, 0.95), 0.8)
	autumn_tree(g(-3.1, 1.35), 0.9)
	bush(g(2.75, 1.0), 0.75)
	rock(g(2.5, 1.1), 0.7)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	if absf(z - VIADUCT_Z) < 0.35:
		return true
	for zone in D_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for s in SHEEP_D:
		if p.distance_to(Vector2(s[0], s[1])) < 0.25:
			return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 100 and tries < 4000:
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
				k = maxf(k, 0.5)
			s *= 0.85
		if k < 0.3:
			autumn_tree(p, s)
		elif k < 0.4:
			larch(p, s)
		elif k < 0.48:
			pine(p, s)
		elif k < 0.66:
			autumn_bush(p, s)
		elif k < 0.8:
			boulder(p, s * 0.16, "CFCBBF")
		elif k < 0.9:
			rock(p, s * 0.9)
		else:
			flowers(p, s * 0.7)
		placed += 1


## Autumn things in front: bushes in turning colours, fallen leaves, rocks.
func _foreground() -> void:
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 900:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(0.9, near_z - 0.4)
		var xs := side * rng.randf_range(edge(side, z) + 0.2, 4.0)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var k := rng.randf()
		if absf(xs) > 3.0 and k < 0.3:
			autumn_tree(p, rng.randf_range(0.8, 1.05))
		elif k < 0.6:
			autumn_bush(p, rng.randf_range(0.8, 1.2))
		elif k < 0.8:
			bush(p, rng.randf_range(0.7, 1.0))
		else:
			boulder(p, rng.randf_range(0.1, 0.16), "CFCBBF")
		placed += 1


## Sparse reeds and stones at the foot of the banks.
func _shore() -> void:
	for side in [-1.0, 1.0]:
		var z := -7.0
		while z < near_z - 0.5:
			if absf(z) > 1.0 and rng.randf() < 0.35:
				var x := water_edge(side, z)
				var p := Vector3(x - side * rng.randf_range(0.02, 0.12), water_y, z)
				if rng.randf() < 0.5:
					reeds(p - Vector3(0, 0.02, 0), rng.randf_range(0.7, 1.0))
				else:
					boulder(p, rng.randf_range(0.08, 0.14), "B9B5AA")
			z += 0.35


## In front on the left: a dry-stone wall across the slope with a wooden
## stile, a footpath worn through the grass, a walker in a red coat with a
## dog, and sheep on the far side.
func _footpath() -> void:
	var x := -2.45
	var prev := Vector3.ZERO
	while x > -7.0:
		var z := 1.75 + 0.12 * sin(x * 1.3)
		var a := g(x, z)
		if prev != Vector3.ZERO and absf(x + 2.95) > 0.12:
			var mid := (a + prev) / 2.0
			var along := a - prev
			var yaw := -atan2(along.z, along.x)
			var l := Vector2(along.x, along.z).length() + 0.01
			box(Vector3(l, 0.09, 0.075), mid + Vector3(0, 0.035, 0), GRIT[rng.randi() % GRIT.size()], yaw)
			box(Vector3(l, 0.03, 0.09), mid + Vector3(0, 0.09, 0), GRIT_DARK, yaw, false)
		prev = a
		x -= 0.2
	# The stile where the path crosses.
	var st := g(-2.95, 1.75 + 0.12 * sin(-2.95 * 1.3))
	for sx in [-0.07, 0.07]:
		box(Vector3(0.02, 0.16, 0.02), st + Vector3(sx, 0.08, 0), "7A5A3E")
	box(Vector3(0.16, 0.015, 0.05), st + Vector3(0, 0.06, 0.05), "8B6A48")
	box(Vector3(0.16, 0.015, 0.05), st + Vector3(0, 0.06, -0.05), "8B6A48")
	box(Vector3(0.16, 0.015, 0.015), st + Vector3(0, 0.14, 0), "8B6A48")
	# The path: worn earth in short pieces, from the stile toward the road.
	var pts := [Vector2(-3.05, 2.6), Vector2(-2.9, 2.2), Vector2(-2.95, 1.6), Vector2(-3.1, 1.25), Vector2(-3.3, 0.95)]
	for i in pts.size() - 1:
		var a := g(pts[i].x, pts[i].y)
		var b := g(pts[i + 1].x, pts[i + 1].y)
		var along := b - a
		box(Vector3(Vector2(along.x, along.z).length() + 0.04, 0.006, 0.07), (a + b) / 2.0 + Vector3(0, 0.003, 0),
			"B49C74", -atan2(along.z, along.x), false)
	# The walker and the dog.
	var w := g(-3.05, 1.3)
	folk(w, PI / 2.0 + 0.2, "C8302A", "3A4048", {pose = "walk", hat = "wool", hat_col = "2A3F6E", pack = "4A6A3A"})
	beam(w + Vector3(0.0, 0.1, 0.05), w + Vector3(0.05, 0.0, 0.06), 0.004, "6E5236", 4)
	var dg := g(-2.86, 1.46)
	var db := Basis(Vector3.UP, 1.1)
	sph(Vector3(0.085, 0.042, 0.038), dg + Vector3(0, 0.058, 0), "2B2622", 8, db)
	sph(Vector3.ONE * 0.034, dg + db * Vector3(0.05, 0.085, 0), "F2EEE6", 6)
	for k in 4:
		cyl(0.006, 0.044, dg + db * Vector3(-0.03 + 0.06 * (k / 2), 0.02, -0.013 + 0.026 * (k % 2)), "2B2622", 4)
	for sh in [[-3.5, 2.2, 0.3], [-4.0, 2.05, 2.0], [-3.2, 2.5, 4.2], [-4.6, 2.4, 1.0]]:
		_sheep(g(sh[0], sh[1]) - Vector3(0, 0.01, 0), sh[2])


## Fallen leaves floating down the river.
func _leaves() -> void:
	for k in 60:
		var z := rng.randf_range(-6.0, near_z - 0.5)
		if absf(z) < 0.5:
			continue
		var a := water_edge(-1.0, z)
		var b := water_edge(1.0, z)
		var x := lerpf(a, b, rng.randf_range(0.08, 0.92))
		box(Vector3(0.035, 0.004, 0.025), Vector3(x, water_y + 0.006, z), AUTUMN[rng.randi() % 5], rng.randf() * TAU, false)


## Small bushes clinging to ledges on the gorge's walls.
func _ledges() -> void:
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 600:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(-6.0, near_z - 0.8)
		# Clear of the bridge, whose arches and struts stand on these walls.
		if absf(z) < 1.6:
			continue
		var a := water_edge(side, z)
		var e: float = side * edge(side, z)
		var x := lerpf(a, e, rng.randf_range(0.25, 0.8))
		var p := g(x, z)
		if p.y < water_y + 0.15:
			continue
		autumn_bush(p, rng.randf_range(0.5, 0.8))
		placed += 1


## A grey heron standing on a stone at the water's edge downstream.
func _heron() -> void:
	var x := water_edge(-1.0, 2.6) + 0.18
	var p := Vector3(x, water_y, 2.6)
	boulder(p, 0.14, "B9B5AA")
	var b := p + Vector3(0, 0.05, 0)
	for sx in [-0.01, 0.01]:
		cyl(0.004, 0.09, b + Vector3(sx, 0.045, 0), "C9A05A", 4)
	sph(Vector3(0.1, 0.06, 0.05), b + Vector3(0, 0.12, 0), "A8ADB2", 8, Basis(Vector3.BACK, 0.3))
	beam(b + Vector3(0.03, 0.14, 0), b + Vector3(0.06, 0.22, 0), 0.008, "D9DCDE", 4)
	sph(Vector3.ONE * 0.022, b + Vector3(0.065, 0.225, 0), "E8EAEC", 6)
	beam(b + Vector3(0.075, 0.225, 0), b + Vector3(0.12, 0.215, 0), 0.004, "D9A440", 4)


## Pale limestone outcrops and scree high on the hills.
func _scars() -> void:
	for s in [[-6.6, -7.8], [-7.6, -6.6], [7.4, -7.4], [6.2, -9.0], [-3.6, -9.4], [7.9, -5.6]]:
		for k in 5:
			var p := g(s[0] + rng.randf_range(-0.4, 0.4), s[1] + rng.randf_range(-0.25, 0.25))
			boulder(p, rng.randf_range(0.14, 0.26), ["D6D2C6", "C9C4B6", "E0DCD0"][k % 3])
