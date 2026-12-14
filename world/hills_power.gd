## Under the power line, the seventh place: a hydro valley on a spring
## evening. The road crosses a slate gorge, and a power line on wooden H-poles
## runs along it, low over the bridge: that is why nothing may stand above
## the deck here, and every bridge works from below. A lineman in a bucket
## truck is up at one of the poles. At the head of the gorge a curved
## concrete dam holds back a reservoir, water pouring over its spillway; the
## power station stands at its foot on the left bank, fed by two penstocks,
## with its switchyard and a line of steel pylons marching off over the hill,
## and the water it has used pours back into the gorge from an outfall. On
## the right a chapel and a row of whitewashed cottages, their windows lit.
## Yellow rapeseed and green fields behind; blossom, bluebells, ewes with
## lambs, horses in a paddock. Rose-gold evening light (the scenario's
## `light`). Built on hills_mill.gd's helpers.
extends "res://world/hills_mill.gd"

const P_GRASS_A := Color("7EBC4E")
const P_GRASS_B := Color("67A43F")
const P_MEADOW := Color("9CC85A")
const SLATE_ROCK := [Color("5F6876"), Color("6E7785"), Color("535C69")]
const RAPE := "EBCB3A"
const P_FIELDS := ["", "EBCB3A", "8CC453", "E4C437", "", "A9CC62", "EBCB3A", "7DB84E", "C9D46A"]
const CONCRETE := ["CBC6B9", "C2BDB0", "D2CDC0"]
const GRAVEL := Color("A9A497")
const RIVER := Color("4A8C9C")
const RESERVOIR := Color("3E7E96")
const GLOW := "FFCF73"                    # a lit window
const WIRE := "2B3034"
const POLE := "6E5138"
const WHITEWASH := "F2EFE8"

const DAM_Z := -8.4                       # the dam's middle, on the river's line
const CREST := 0.42                       # the dam's crest (road height is 0)
const KIOSK := Vector2(-2.6, -1.15)       # a substation by the road
const CHAPEL := Vector2(3.3, -2.35)
const COTTAGES := [[4.05, -3.4], [4.72, -3.62], [5.39, -3.84]]
const TRUCK := Vector2(5.55, -0.98)
const POLES_X := [2.45, 4.75, 7.05, 9.3]  # the road's H-poles, each side
const PADDOCK := Rect2(3.7, 1.7, 1.9, 1.5)
const P_ZONES := [
	[-2.6, -1.15, 0.3],               # the kiosk
	[3.3, -2.35, 0.62],               # the chapel
	[4.05, -3.4, 0.45], [4.72, -3.62, 0.45], [5.39, -3.84, 0.45],   # the cottages
	[5.55, -0.98, 0.5],               # the bucket truck
	[2.8, 1.75, 0.3],                 # the bench
]
const EWES := [[-4.3, 2.2, 0.4], [-4.9, 2.7, 2.1], [-5.5, 1.95, 4.0], [-4.6, 3.3, 1.2], [-6.2, 2.6, 2.9]]
const HORSES := [[4.3, 2.2, 0.9, "6E4228"], [5.0, 2.8, 2.6, "E8E2D6"], [4.9, 2.05, 4.4, "3A2A22"]]

## Placed from the dam (see _layout): the power station at its foot on the
## left bank, its switchyard beside it, the pylons going away over the hill,
## the outfall in the gorge's wall below the station.
var ph := Vector2()
var yard := Rect2()
var pylon_spots: Array = []
var outfall_z := 0.0


func build() -> void:
	m.flat_shapes = true
	rng.seed = 71
	noise.seed = 43
	noise.frequency = 0.25
	fence_rails = false
	phone_poles = false
	near_z = 7.8
	signpost_labels = ["Chapel Row", "Reservoir"]
	_layout()
	_terrain()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_walls()
	_power_line()
	_kiosk()
	_truck()
	_dam()
	_reservoir()
	_powerhouse()
	_penstocks()
	_outfall()
	_switchyard()
	_pylons()
	_chapel()
	_cottages()
	_hedges()
	_paddock()
	_flock()
	_bench()
	_near_bridge()
	_scatter()
	_foreground()
	_p_shore()
	_ledges()
	_clouds()
	_outcrops()


## Clear dam-fed water, a deep blue-green.
func water_args() -> Array:
	var a := super.water_args()
	a[2] = RIVER
	return a


# ---------------------------------------------------------------- ground

## Lush spring grass; fields of yellow rapeseed and green behind; gravel
## round the power station and in its switchyard.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := P_GRASS_A.lerp(P_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(P_MEADOW, smoothstep(0.15, 0.4, n3))
	var back := _field_mask(xs, z)
	if back > 0.0 and not _in_works(wx, z):
		var f := _field(wx, z)
		if f != "":
			g = g.lerp(Color(f), back)
	var p := Vector2(wx, z)
	if yard.grow(0.08).has_point(p) or p.distance_to(ph) < 0.85:
		var k := noise.get_noise_2d(wx * 9.0, z * 9.0)
		g = GRAVEL.lerp(Color("97928A"), clampf(0.5 + k, 0.0, 1.0))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := Color("5A6270").lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _in_works(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	return p.distance_to(ph) < 1.2 or yard.grow(0.45).has_point(p) or (xs > 2.6 and xs < 6.0 and z > -4.4 and z < -1.6)


func _layout() -> void:
	var fr := _dam_frame()
	var a := fr * Vector3(-2.25, 0, 0.8)
	ph = Vector2(a.x, a.z)
	var y := fr * Vector3(-3.55, 0, 1.45)
	yard = Rect2(y.x - 0.52, y.z - 0.42, 1.05, 0.85)
	pylon_spots = [Vector2(y.x - 1.5, y.z - 0.6), Vector2(y.x - 3.3, y.z - 1.5), Vector2(y.x - 5.1, y.z - 2.4)]
	outfall_z = (fr * Vector3(-1.4, 0, 1.0)).z


## The gorge's walls: blue-grey slate split in near-upright sheets, streaks
## of white quartz, orange lichen, ferns; dark and wet at the water.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var face := smoothstep(0.78, 0.5, n.y)
	if face <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 2.5 + 11.0, mid.y * 1.2 + mid.z * 3.0)
	var sheet := posmod(floori((mid.z + mid.x * 0.4 + 0.25 * k) * 7.0), 3)
	var stone: Color = SLATE_ROCK[sheet]
	stone = stone.lerp(Color("8A919A"), clampf(0.2 + k, 0.0, 0.35))
	var q := noise.get_noise_2d(mid.x * 7.0 - 20.0, mid.y * 9.0)
	if q > 0.42:
		stone = stone.lerp(Color("DCDDD6"), smoothstep(0.42, 0.5, q) * 0.8)
	var li := noise.get_noise_2d(mid.x * 5.0 + 70.0, mid.z * 5.0 + mid.y * 3.0)
	if li > 0.38:
		stone = stone.lerp(Color("C9883E"), smoothstep(0.38, 0.5, li) * 0.7)
	var fern := noise.get_noise_2d(mid.x * 3.0 - 40.0, mid.z * 1.4)
	if fern > 0.32:
		stone = stone.lerp(Color("4F8236"), smoothstep(0.32, 0.46, fern) * smoothstep(water_y + 0.3, water_y + 0.7, mid.y) * 0.8)
	var wet := smoothstep(water_y + 0.25, water_y + 0.04, mid.y)
	stone = stone.lerp(Color("343B44"), wet * 0.7)
	return c.lerp(stone, face * 0.94)


## No built abutments: the bridge ends sit on the slate.
func _flush_abutments() -> void:
	pass


func _field_mask(xs: float, z: float) -> float:
	return smoothstep(-1.6, -2.4, z) * smoothstep(half + 0.9, half + 1.6, across(xs, z))


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return P_FIELDS[_cell_hash(floori(uv.x), floori(uv.y)) % P_FIELDS.size()]


# ---------------------------------------------------------------- the line

## The power line along the road: wooden H-poles either side of the gap,
## three wires on glazed insulators, sagging low over the bridge. A
## transformer hangs on the first pole on the left.
func _power_line() -> void:
	var tops := []
	for side in [-1.0, 1.0]:
		for px: float in POLES_X:
			tops.append([side * px, _hpole(side * px)])
	tops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in tops.size() - 1:
		var a: Array = tops[i][1]
		var b: Array = tops[i + 1][1]
		for k in 3:
			_wire(a[k], b[k])
	# The pole-mounted transformer on the left, feeding the kiosk and chapel row.
	var tp := g(-POLES_X[1], 0.0)
	var tx := Vector3(tp.x, top_at(-1.0), -0.48)
	cyl(0.06, 0.15, tx + Vector3(0, 0.38, -0.06), "8E979E", 12)
	cyl(0.064, 0.02, tx + Vector3(0, 0.46, -0.06), "6E767C", 12)
	for k in 3:
		cyl(0.008, 0.04, tx + Vector3((k - 1) * 0.035, 0.485, -0.06), "A86A3A", 6)
	box(Vector3(0.012, 0.05, 0.045), tx + Vector3(0, 0.36, 0.004), "F2D23A", 0.0, false)


## One H-pole: two creosoted legs outside the road's verges, a cross beam
## over the road with an X of braces under it, three insulators on top.
## Gives the three wire points, far side first.
func _hpole(x: float) -> Array:
	var y := top_at(x)
	var top := y + 0.6
	for z in [-0.48, 0.48]:
		var p := g(x, z)
		cyl(0.024, top - p.y + 0.04, Vector3(x, (p.y + top + 0.04) / 2.0, z), POLE, 8)
		cyl(0.026, 0.012, Vector3(x, top + 0.045, z), "3A2E24", 8)
	box(Vector3(0.036, 0.04, 1.1), Vector3(x, top - 0.02, 0), POLE)
	for s in [-1.0, 1.0]:
		beam(Vector3(x, top - 0.22, s * 0.47), Vector3(x, top - 0.04, -s * 0.2), 0.009, "5A4230", 4)
	var pts := []
	for z in [-0.3, 0.0, 0.3]:
		cyl(0.013, 0.05, Vector3(x, top + 0.025, z), "8A4E2A", 8)
		cyl(0.02, 0.01, Vector3(x, top + 0.03, z), "8A4E2A", 8)
		pts.append(Vector3(x, top + 0.055, z))
	# A danger plate on the near leg.
	box(Vector3(0.05, 0.06, 0.006), Vector3(x, y + 0.36, 0.508), "F2D23A", 0.0, false)
	box(Vector3(0.03, 0.012, 0.007), Vector3(x, y + 0.36, 0.51), "1E1E1E", 0.0, false)
	return pts


## A wire hanging between two points, sagging with the square of its span.
func _wire(a: Vector3, b: Vector3) -> void:
	var span := Vector2(b.x - a.x, b.z - a.z).length()
	var sag := 0.0072 * span * span
	var n := clampi(int(span * 4.0), 4, 24)
	var prev := a
	for k in range(1, n + 1):
		var t := float(k) / n
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		beam(prev, p, 0.0038, WIRE, 4)
		prev = p


## A small brick substation by the road on the left: a green door, louvres,
## a danger sign; the cable to it runs down the transformer pole.
func _kiosk() -> void:
	var p := g(KIOSK.x, KIOSK.y)
	box(Vector3(0.36, 0.3, 0.28), p + Vector3(0, 0.15, 0), "9C4834")
	box(Vector3(0.4, 0.03, 0.32), p + Vector3(0, 0.315, 0), "7E7A72")
	box(Vector3(0.12, 0.22, 0.008), p + Vector3(0.06, 0.12, 0.142), "2F5D45", 0.0, false)
	for k in 4:
		box(Vector3(0.08, 0.008, 0.008), p + Vector3(-0.1, 0.16 + k * 0.025, 0.143), "6E767C", 0.0, false)
	prism([Vector2(-0.03, -0.022), Vector2(0.03, -0.022), Vector2(0, 0.03)], 0.006, Transform3D(Basis(), p + Vector3(-0.1, 0.24, 0.144)), "F2D23A")
	box(Vector3(0.006, 0.02, 0.004), p + Vector3(-0.1, 0.243, 0.148), "1E1E1E", 0.0, false)
	label("DANGER", p + Vector3(-0.1, 0.06, 0.146), Vector3.BACK, 14, Color("C8302A"))
	var pole := Vector3(-POLES_X[1], top_at(-1.0), -0.48)
	beam(pole + Vector3(0, 0.32, -0.02), g(-POLES_X[1] + 0.05, -0.62) + Vector3(0, 0.05, 0), 0.006, "1E1E1E", 4)


## The electricity board's bucket truck in a lay-by on the right: its boom
## up to the next pole, a lineman in an orange jacket and white hard hat in
## the bucket, its amber beacon on; cones out on the verge.
func _truck() -> void:
	var p := g(TRUCK.x, TRUCK.y)
	var y := p.y
	# Chassis and wheels.
	box(Vector3(0.72, 0.05, 0.22), Vector3(p.x, y + 0.07, p.z), "2B2B2B")
	for wx in [-0.24, 0.2]:
		for wz in [-0.1, 0.1]:
			cyl(0.045, 0.035, Vector3(p.x + wx, y + 0.045, p.z + wz), "1E1E1E", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	# Cab on the left (toward the bridge), flat bed with the boom's turret.
	var cab := Vector3(p.x - 0.25, y, p.z)
	box(Vector3(0.2, 0.17, 0.22), cab + Vector3(0, 0.17, 0), "F2F0E8")
	box(Vector3(0.006, 0.07, 0.18), cab + Vector3(-0.101, 0.2, 0), "3E5566", 0.0, false)
	box(Vector3(0.12, 0.06, 0.006), cab + Vector3(0.02, 0.2, 0.111), "3E5566", 0.0, false)
	box(Vector3(0.05, 0.02, 0.05), cab + Vector3(0, 0.265, 0), "F2A33A")
	box(Vector3(0.48, 0.05, 0.22), Vector3(p.x + 0.12, y + 0.12, p.z), "F2F0E8")
	box(Vector3(0.482, 0.022, 0.222), Vector3(p.x + 0.12, y + 0.11, p.z), "F2A33A", 0.0, false)
	label("VALLEY POWER", Vector3(p.x + 0.12, y + 0.11, p.z + 0.113), Vector3.BACK, 16, Color("1E2B3A"))
	var turret := Vector3(p.x + 0.22, y + 0.16, p.z)
	cyl(0.05, 0.06, turret, "D9D5CA", 10)
	# The boom: a lower arm up and an upper arm across to the pole.
	var pole := Vector3(POLES_X[1], top_at(1.0), -0.48)
	var bucket := pole + Vector3(0.18, 0.48, -0.1)
	var knee := turret + Vector3(0.18, 0.45, 0.04)
	beam(turret + Vector3(0, 0.03, 0), knee, 0.022, "F2F0E8", 6)
	beam(knee, bucket + Vector3(0.04, 0.05, 0), 0.018, "F2F0E8", 6)
	cyl(0.026, 0.05, knee, "2B2B2B", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	box(Vector3(0.11, 0.1, 0.11), bucket, "F2D23A")
	box(Vector3(0.115, 0.012, 0.115), bucket + Vector3(0, 0.05, 0), "1E1E1E", 0.0, false)
	# The lineman, reaching to the far wire.
	var lm := bucket + Vector3(0, 0.05, 0)
	cyl(0.022, 0.07, lm + Vector3(0, 0.035, 0), "F2802A", 8)
	box(Vector3(0.046, 0.008, 0.046), lm + Vector3(0, 0.05, 0), "E8E8E0", 0.0, false)
	sph(Vector3.ONE * 0.03, lm + Vector3(0, 0.09, 0), "E0B08A", 8)
	sph(Vector3(0.036, 0.022, 0.036), lm + Vector3(0, 0.106, 0), "F4F4EE", 8)
	beam(lm + Vector3(0, 0.06, 0), lm + Vector3(-0.06, 0.12, -0.04), 0.008, "F2802A", 4)
	# Cones along the verge.
	for cx in [TRUCK.x - 0.55, TRUCK.x - 0.3, TRUCK.x + 0.5]:
		var c := g(cx, -0.66)
		cyl(0.024, 0.07, c + Vector3(0, 0.035, 0), "F26A2A", 8, 0.003)
		cyl(0.02, 0.012, c + Vector3(0, 0.035, 0), "F4F4EE", 8)


# ---------------------------------------------------------------- the dam

## A frame on the river's line at the dam: x across (left to right), z
## downstream, y up.
func _dam_frame() -> Transform3D:
	var t := maxf(0.0, -BEND_FROM - DAM_Z)
	var slope := 2.0 * bend * t
	var down := Vector3(-slope, 0, 1).normalized()
	var across_v := Vector3(1, 0, slope).normalized()
	return Transform3D(Basis(across_v, Vector3.UP, down), Vector3(centre(DAM_Z), 0, DAM_Z))


## The dam: a curved concrete wall across the head of the gorge, bowed
## upstream, battered on its downstream face; a walkway with railings and
## lamps along the crest; in the middle a spillway, water sheeting down its
## face into white foam; the gate piers and a valve house.
func _dam() -> void:
	var fr := _dam_frame()
	var span := 2.5
	var seg := 0.16
	for sgn in [-1.0, 1.0]:
		var u := 0.0 if sgn > 0.0 else -seg
		while absf(u) < 4.2:
			var uc := u + seg / 2.0
			var bow := -0.38 * (1.0 - minf(1.0, (uc * uc) / (span * span)))
			var at := fr * Vector3(uc, 0, bow)
			var tan_l := Vector3(1, 0, 0.76 * uc / (span * span) if absf(uc) < span else 0.0).normalized()
			var tan_w := fr.basis * tan_l
			var yaw := atan2(-tan_w.z, tan_w.x)
			var nrm := Vector3(-tan_w.z, 0, tan_w.x)     # downstream
			if nrm.dot(fr.basis.z) < 0.0:
				nrm = -nrm
			var spill := absf(uc) < 0.55
			var crest := CREST - (0.08 if spill else 0.0)
			var key: String = CONCRETE[posmod(int(floor(uc / seg)), 3)]
			# The wall in three steps, thick at the foot.
			var bot := bed_y - 0.1
			box(Vector3(seg + 0.01, crest - bot, 0.22), Vector3(at.x, (crest + bot) / 2.0, at.z), key, yaw)
			box(Vector3(seg + 0.01, (crest - bot) * 0.55, 0.2), Vector3(at.x, bot + (crest - bot) * 0.275, at.z) + nrm * 0.18, key, yaw)
			box(Vector3(seg + 0.01, (crest - bot) * 0.22, 0.2), Vector3(at.x, bot + (crest - bot) * 0.11, at.z) + nrm * 0.36, key, yaw)
			if spill:
				# Water sheeting over and down the face, white where it lands.
				box(Vector3(seg + 0.012, 0.03, 0.26), Vector3(at.x, crest + 0.012, at.z), "6FAFC0", yaw, false)
				_sheet(Vector3(at.x, crest, at.z) + nrm * 0.12, nrm, yaw, seg + 0.012)
			else:
				# The walkway's railing and, now and then, a lamp.
				box(Vector3(seg + 0.012, 0.03, 0.24), Vector3(at.x, crest + 0.015, at.z), "B8B3A6", yaw)
				for s2 in [-1.0, 1.0]:
					box(Vector3(seg + 0.01, 0.008, 0.008), Vector3(at.x, crest + 0.1, at.z) + nrm * s2 * 0.1, "4A5258", yaw, false)
					box(Vector3(0.008, 0.1, 0.008), Vector3(at.x, crest + 0.05, at.z) + nrm * s2 * 0.1, "4A5258", yaw, false)
				if posmod(int(round(uc / seg)), 5) == 0:
					cyl(0.006, 0.2, Vector3(at.x, crest + 0.1, at.z) + nrm * 0.1, "2B2F33", 6)
					sph(Vector3.ONE * 0.03, Vector3(at.x, crest + 0.21, at.z) + nrm * 0.1, "FFE6A0", 8)
			# Stop where the hillside has risen over the crest.
			if absf(uc) > 1.4 and g(at.x, at.z).y > crest + 0.15:
				break
			u += sgn * seg
	# Gate piers either side of the spillway, a valve house on the left.
	for s in [-0.62, 0.62]:
		var p := fr * Vector3(s, 0, -0.38 * (1.0 - s * s / (span * span)))
		box(Vector3(0.1, 0.18, 0.3), p + Vector3(0, CREST + 0.06, 0), CONCRETE[2], atan2(-fr.basis.x.z, fr.basis.x.x))
		box(Vector3(0.13, 0.025, 0.33), p + Vector3(0, CREST + 0.16, 0), "7E7A72", atan2(-fr.basis.x.z, fr.basis.x.x))
	var vh := fr * Vector3(-1.25, 0, -0.38 * (1.0 - 1.5625 / (span * span)))
	var vyaw := atan2(-fr.basis.x.z, fr.basis.x.x)
	box(Vector3(0.26, 0.2, 0.22), vh + Vector3(0, CREST + 0.13, 0), "D9D4C6", vyaw)
	box(Vector3(0.3, 0.03, 0.26), vh + Vector3(0, CREST + 0.245, 0), "5A646E", vyaw)
	_lwin(Transform3D(Basis(Vector3.UP, vyaw), vh + Vector3(0, CREST + 0.03, 0)), Vector3(0, 0.12, 0.112), Vector3(0, 0, 1), Vector2(0.06, 0.07))
	label("1934", vh + Vector3(0, CREST + 0.215, 0) + fr.basis.z * 0.116, fr.basis.z, 14, Color("4A4A44"))


## Water pouring down the spillway's face into foam: a few sloping slabs
## following the stepped wall, then white water at its foot.
func _sheet(top: Vector3, nrm: Vector3, yaw: float, w: float) -> void:
	var steps := [[0.0, 0.0], [0.04, -0.55], [0.22, -1.25], [0.4, -1.8], [0.5, bed_y - CREST + 0.32]]
	for k in steps.size() - 1:
		var a: Vector3 = top + nrm * float(steps[k][0]) + Vector3(0, steps[k][1], 0)
		var b: Vector3 = top + nrm * float(steps[k + 1][0]) + Vector3(0, steps[k + 1][1], 0)
		var d := b - a
		var bas := Basis(nrm.cross(Vector3.UP).normalized(), d.normalized(), Vector3.ZERO)
		bas.z = bas.x.cross(bas.y).normalized()
		m._box(Vector3(w, d.length() + 0.02, 0.025), Transform3D(bas, (a + b) / 2.0 + nrm * 0.02), ["DCEFF3", "E4F3F6", "EEF7F9", "F6FBFC"][k], false)
		# White streaks running down the sheet.
		for j in 2:
			var sx := rng.randf_range(-0.4, 0.4) * w
			m._box(Vector3(0.018, d.length() * rng.randf_range(0.5, 0.95), 0.01), Transform3D(bas, (a + b) / 2.0 + nrm * 0.036 + bas.x * sx), "F6FBFC", false)
	var foot := top + nrm * 0.62 + Vector3(0, water_y - CREST + 0.08 - 0.08, 0)
	foot.y = water_y + 0.01
	for k in 3:
		var fp := foot + nrm * (0.05 + k * 0.13 + rng.randf_range(-0.03, 0.03))
		sph(Vector3(w * rng.randf_range(1.2, 1.7), 0.05 - k * 0.012, rng.randf_range(0.12, 0.2)), fp + Vector3(0, 0.01, 0),
			["F4FAFC", "E6F3F6", "EEF7F9"][k], 8, Basis(Vector3.UP, yaw + rng.randf_range(-0.3, 0.3)))


## The reservoir behind the dam: still water at the crest's level, bending
## with the valley up into the hills.
func _reservoir() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := CREST - 0.06
	var fr := _dam_frame()
	var w := 2.3
	# The first row along the dam's upstream face, then rows square to the
	# river, bending with it.
	var rows: Array = [[fr * Vector3(-w, 0, -0.3), fr * Vector3(w, 0, -0.3)]]
	var z := DAM_Z - 1.6
	while z > -21.0:
		var hw := w * _stretch(z)
		rows.append([Vector3(centre(z) - hw, 0, z), Vector3(centre(z) + hw, 0, z)])
		z -= 0.5
	for i in rows.size() - 1:
		var a: Vector3 = rows[i][0]
		var b: Vector3 = rows[i][1]
		var c: Vector3 = rows[i + 1][1]
		var d: Vector3 = rows[i + 1][0]
		for v: Vector3 in [a, c, b, a, d, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, y, v.z))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m._mat(RESERVOIR.to_html(false))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mi)


# ---------------------------------------------------------------- the station

## The power station at the dam's foot on the left bank: a turbine hall in
## pale render with tall lit windows, a flat roof with a parapet, its name and
## year over the door; a gantry crane rail on the gable.
func _powerhouse() -> void:
	var fr0 := _dam_frame()
	var yaw := atan2(-fr0.basis.z.z, fr0.basis.z.x)      # long side along the river
	var p := g(ph.x, ph.y)
	var w := 1.25
	var d := 0.62
	var wh := 0.6
	var fr := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, p.y - 0.06, p.z))
	m._box(Vector3(w, wh + 0.06, d), fr * Transform3D(Basis(), Vector3(0, (wh + 0.06) / 2.0, 0)), "E6DECB")
	m._box(Vector3(w + 0.04, 0.05, d + 0.04), fr * Transform3D(Basis(), Vector3(0, wh + 0.085, 0)), "CFC6B0")
	m._box(Vector3(w - 0.08, 0.02, d - 0.08), fr * Transform3D(Basis(), Vector3(0, wh + 0.1, 0)), "8E8A80")
	m._box(Vector3(w + 0.02, 0.06, d + 0.02), fr * Transform3D(Basis(), Vector3(0, 0.03, 0)), "B8AF9A")
	# Tall windows down both long sides (local ±z), lit.
	for sz in [-1.0, 1.0]:
		for k in 5:
			var x := -w / 2.0 + (k + 0.5) * w / 5.0
			_lwin(fr, Vector3(x, 0.32, sz * d / 2.0), Vector3(0, 0, sz), Vector2(0.11, 0.36))
	# The gable end toward the bridge (+x local faces downstream): door, name.
	var gn := Vector3(1, 0, 0)
	var downstream := fr.basis * gn
	if downstream.z < 0.0:
		gn = -gn
	var gx := gn.x * w / 2.0
	m._box(Vector3(0.016, 0.26, 0.2), fr * Transform3D(Basis(), Vector3(gx + gn.x * 0.006, 0.19, 0)), "2F5D45")
	m._box(Vector3(0.02, 0.05, 0.26), fr * Transform3D(Basis(), Vector3(gx + gn.x * 0.008, 0.35, 0)), "CFC6B0")
	_lwin(fr, Vector3(gx, 0.48, -0.17), gn, Vector2(0.08, 0.12))
	_lwin(fr, Vector3(gx, 0.48, 0.17), gn, Vector2(0.08, 0.12))
	label("POWER STATION", fr * Vector3(gx + gn.x * 0.012, 0.42, 0), fr.basis * gn, 20, Color("3A3A36"))
	label("1934", fr * Vector3(gx + gn.x * 0.012, 0.56, 0), fr.basis * gn, 18, Color("3A3A36"))
	var lp := ph + Vector2(downstream.x, downstream.z) * 0.8 + Vector2(fr0.basis.x.x, fr0.basis.x.z) * 0.3
	_lamp_lit(g(lp.x, lp.y))


## Two big pipes from the dam down to the back of the power station, on
## concrete saddles, dark green, with a ring at each joint.
func _penstocks() -> void:
	var fr := _dam_frame()
	for k in 2:
		var off := (k - 0.5) * 0.24
		var a := fr * Vector3(-1.55 + off, 0, -0.02)
		a.y = CREST - 0.1
		var b := fr * Vector3(-2.25 + off, 0, 0.8 - 0.66)
		b.y = g(ph.x, ph.y).y + 0.16
		var n := 7
		var prev := a
		for i in range(1, n + 1):
			var t := float(i) / n
			var p := a.lerp(b, t)
			var gy := g(p.x, p.z).y + 0.1
			p.y = maxf(p.y, gy) if i < n else b.y
			beam(prev, p, 0.055, "3F5E4A", 10)
			cyl(0.062, 0.018, p, "33503E", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, 0.0))
			if i < n:
				box(Vector3(0.12, maxf(0.02, p.y - g(p.x, p.z).y), 0.08), Vector3(p.x, (p.y + g(p.x, p.z).y) / 2.0 - 0.03, p.z), "B8AF9A")
			prev = p


## The tailrace: the water the turbines have used comes out of an arched
## concrete outfall in the gorge's left wall and pours white into the river.
func _outfall() -> void:
	var z := outfall_z
	var x := water_edge(-1.0, z)
	var p := Vector3(x - 0.05, water_y, z)
	box(Vector3(0.22, 0.42, 0.42), p + Vector3(-0.05, 0.21, 0), "BDB5A4")
	box(Vector3(0.012, 0.18, 0.24), p + Vector3(0.065, 0.16, 0), "23282C", 0.0, false)
	cyl(0.12, 0.012, p + Vector3(0.066, 0.25, 0), "23282C", 12, -1.0, Basis(Vector3.BACK, PI / 2.0))
	# The gush: white slabs arcing out and down, then foam spreading.
	for k in 4:
		var t := float(k)
		sph(Vector3(0.1 + 0.04 * t, 0.07, 0.2 + 0.03 * t), p + Vector3(0.1 + 0.08 * t, 0.2 - 0.06 * t * t * 0.5, 0), ["EAF6F8", "DFF0F4", "F2FAFC", "E4F2F5"][k], 8)
	for k in 10:
		var a := rng.randf_range(-0.9, 0.9)
		var r := rng.randf_range(0.15, 0.6)
		sph(Vector3(rng.randf_range(0.1, 0.2), 0.025, rng.randf_range(0.07, 0.14)), Vector3(p.x + 0.35 + cos(a) * r, water_y + 0.008, z + sin(a) * r + r * 0.4),
			"F2FAFC" if k % 2 == 0 else "E2F1F4", 8, Basis(Vector3.UP, rng.randf() * TAU))


## The switchyard beside the station: a gravel square behind a fence,
## three transformers with cooling fins and bushings, a steel gantry the
## pylon line leaves from.
func _switchyard() -> void:
	var r := yard
	var y := g(r.get_center().x, r.get_center().y).y
	# Fence: posts and two rails, all round.
	var corners := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var l := a.distance_to(b)
		var n := int(l / 0.14)
		for k in n + 1:
			var q := a.lerp(b, float(k) / n)
			var gp := g(q.x, q.y)
			box(Vector3(0.012, 0.16, 0.012), gp + Vector3(0, 0.08, 0), "8A9196", 0.0, false)
		for ry in [0.08, 0.155]:
			beam(g(a.x, a.y) + Vector3(0, ry, 0), g(b.x, b.y) + Vector3(0, ry, 0), 0.004, "8A9196", 4)
	# Transformers.
	for k in 3:
		var tp := Vector3(r.position.x + 0.22 + k * 0.3, y, r.position.y + 0.3)
		tp.y = g(tp.x, tp.z).y
		box(Vector3(0.18, 0.16, 0.14), tp + Vector3(0, 0.1, 0), "7E878E")
		box(Vector3(0.2, 0.02, 0.16), tp + Vector3(0, 0.19, 0), "6E767C")
		for f in 4:
			box(Vector3(0.008, 0.12, 0.05), tp + Vector3(-0.08 + f * 0.053, 0.09, 0.095), "6E767C", 0.0, false)
		for b in 3:
			cyl(0.008, 0.07, tp + Vector3(-0.05 + b * 0.05, 0.235, -0.02), "A86A3A", 6)
	# The gantry: two lattice posts and a beam.
	var g0 := g(r.position.x + 0.12, r.end.y - 0.15)
	var g1 := g(r.end.x - 0.12, r.end.y - 0.15)
	for gp: Vector3 in [g0, g1]:
		box(Vector3(0.04, 0.62, 0.04), gp + Vector3(0, 0.31, 0), "9AA1A6")
	beam(g0 + Vector3(0, 0.6, 0), g1 + Vector3(0, 0.6, 0), 0.014, "9AA1A6", 4)
	# Control room by the gate.
	var cr := g(r.end.x + 0.18, r.position.y + 0.32)
	box(Vector3(0.24, 0.2, 0.3), cr + Vector3(0, 0.1, 0), "D9D4C6")
	box(Vector3(0.28, 0.025, 0.34), cr + Vector3(0, 0.21, 0), "5A646E")
	_lwin(Transform3D(Basis(), cr), Vector3(0.121, 0.12, 0.0), Vector3(1, 0, 0), Vector2(0.06, 0.06))


## Steel lattice pylons carrying the line from the switchyard away over the
## hill on the left: four tapering legs, braced, three cross arms with
## strings of insulators, wires hanging between.
func _pylons() -> void:
	var prev_pts: Array = []
	var gx := g(yard.position.x + 0.12, yard.end.y - 0.15) + Vector3(0, 0.6, 0)
	var gx1 := g(yard.end.x - 0.12, yard.end.y - 0.15) + Vector3(0, 0.6, 0)
	prev_pts = [gx, gx.lerp(gx1, 0.5), gx1]
	for sp: Vector2 in pylon_spots:
		var pts := _pylon(g(sp.x, sp.y), 0.65)
		for k in 3:
			_wire(prev_pts[k], pts[k])
		prev_pts = pts


func _pylon(p: Vector3, yaw: float) -> Array:
	var hgt := 1.5
	var bas := Basis(Vector3.UP, yaw)
	var col := "9AA1A6"
	var foot := 0.17
	var waist := 0.05
	var legs := []
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		legs.append(c)
	for l: Vector2 in legs:
		beam(p + bas * Vector3(l.x * foot, 0, l.y * foot), p + bas * Vector3(l.x * waist, hgt, l.y * waist), 0.008, col, 4)
	# Braces: a zig-zag on each face, in four panels.
	for i in 4:
		var a: Vector2 = legs[i]
		var b: Vector2 = legs[(i + 1) % 4]
		for k in 4:
			var t0 := float(k) / 4.0
			var t1 := float(k + 1) / 4.0
			var w0 := lerpf(foot, waist, t0)
			var w1 := lerpf(foot, waist, t1)
			beam(p + bas * Vector3(a.x * w0, hgt * t0, a.y * w0), p + bas * Vector3(b.x * w1, hgt * t1, b.y * w1), 0.004, col, 3)
			beam(p + bas * Vector3(a.x * w1, hgt * t1, a.y * w1), p + bas * Vector3(b.x * w1, hgt * t1, b.y * w1), 0.004, col, 3)
	# Cross arms and insulators; the wires hang from the strings' ends.
	var pts := []
	for k in 3:
		var y := hgt * (0.68 + 0.14 * k)
		var reach := [0.34, 0.26, 0.3][k] as float
		var sx := -1.0 if k != 1 else 1.0
		beam(p + bas * Vector3(-reach, y, 0), p + bas * Vector3(reach, y, 0), 0.007, col, 4)
		var tip := p + bas * Vector3(sx * reach * 0.92, y, 0)
		cyl(0.012, 0.08, tip - Vector3(0, 0.04, 0), "C8CDD0", 6)
		pts.append(tip - Vector3(0, 0.08, 0))
	# A peak.
	beam(p + Vector3(0, hgt, 0), p + Vector3(0, hgt + 0.12, 0), 0.006, col, 4)
	return pts


# ---------------------------------------------------------------- the village

## The chapel facing the road on the right: grey stone, its gable to the
## road with two tall arched windows lit, a round window above, the name and
## year on a plaque; a slate roof; railings in front.
func _chapel() -> void:
	var yaw := PI / 2.0 + 0.04
	var w := 1.0
	var d := 0.66
	var fr := gable(CHAPEL, w, d, 0.56, 0.3, yaw, "A8A498", SLATE, "8E8A80")
	var gn := Vector3(-1, 0, 0)
	for sz in [-0.15, 0.15]:
		_lwin(fr, Vector3(-w / 2.0, 0.3, sz), gn, Vector2(0.1, 0.3))
		sph(Vector3(0.1, 0.1, 0.02), fr * Vector3(-w / 2.0 - 0.01, 0.45, sz), GLOW, 10, fr.basis * Basis(Vector3.UP, PI / 2.0))
	cyl(0.06, 0.016, fr * Vector3(-w / 2.0 - 0.006, 0.66, 0), GLOW, 12, -1.0, fr.basis * Basis(Vector3.BACK, PI / 2.0))
	cyl(0.07, 0.012, fr * Vector3(-w / 2.0 - 0.002, 0.66, 0), "E8E4DA", 12, -1.0, fr.basis * Basis(Vector3.BACK, PI / 2.0))
	box(Vector3(0.016, 0.06, 0.24), fr * Vector3(-w / 2.0 - 0.006, 0.58, 0), "E8E4DA", yaw, false)
	label("SALEM 1868", fr * Vector3(-w / 2.0 - 0.016, 0.58, 0), fr.basis * gn, 16, Color("3A3A36"))
	box(Vector3(0.016, 0.2, 0.1), fr * Vector3(-w / 2.0 - 0.006, 0.1, 0), "2A3F5E", yaw, false)
	# Windows down the side facing the camera (local +z).
	for k in 3:
		_lwin(fr, Vector3(-0.25 + k * 0.25, 0.3, d / 2.0), Vector3(0, 0, 1), Vector2(0.08, 0.22))
	# Railings and a gate in front.
	var rx := CHAPEL.x - w / 2.0 - 0.3
	var z := CHAPEL.y - 0.36
	while z < CHAPEL.y + 0.37:
		if absf(z - CHAPEL.y) > 0.07:
			cyl(0.005, 0.1, g(rx, z) + Vector3(0, 0.05, 0), "1E1E1E", 4)
		z += 0.05
	beam(g(rx, CHAPEL.y - 0.36) + Vector3(0, 0.09, 0), g(rx, CHAPEL.y + 0.36) + Vector3(0, 0.09, 0), 0.004, "1E1E1E", 4)
	_lamp_lit(g(rx - 0.05, CHAPEL.y + 0.48))
	# Yews by the door.
	for sz in [-0.3, 0.3]:
		sph(Vector3(0.14, 0.28, 0.14), g(CHAPEL.x - w / 2.0 - 0.15, CHAPEL.y + sz) + Vector3(0, 0.13, 0), "2E5A36", 8)


## A row of whitewashed cottages behind the chapel, slate roofs, coloured
## doors, windows lit for the evening; smoke from one chimney.
func _cottages() -> void:
	var doors := ["2F5D45", "8E2A22", "23395E"]
	for i in COTTAGES.size():
		var at := Vector2(COTTAGES[i][0], COTTAGES[i][1])
		var yaw := 0.32
		var fr := gable(at, 0.64, 0.44, 0.38, 0.22, yaw, WHITEWASH, SLATE, "B8B2A4")
		var lit := (i + 1) % 3 != 0
		for wx in [-0.16, 0.16]:
			if lit or wx < 0.0:
				_lwin(fr, Vector3(wx, 0.27, 0.225), Vector3(0, 0, 1), Vector2(0.08, 0.08))
			else:
				window(fr, Vector3(wx, 0.27, 0.225), Vector3(0, 0, 1), Vector2(0.08, 0.08))
		_lwin(fr, Vector3(-0.15, 0.1, 0.225), Vector3(0, 0, 1), Vector2(0.1, 0.09))
		box(Vector3(0.09, 0.17, 0.014), fr * Vector3(0.14, 0.085, 0.226), doors[i], yaw, false)
		var ch := fr * Vector3(0.3, 0.55, 0.0)
		box(Vector3(0.07, 0.16, 0.12), ch, "8E8A80", yaw)
		cyl(0.012, 0.04, ch + Vector3(0, 0.09, 0), "B5653F", 6)
		if i == 0:
			_smoke(ch + Vector3(0, 0.12, 0))
		flowers(fr * Vector3(-0.1, 0.0, 0.36), 0.6)
	_lamp_lit(g(4.4, -2.75))
	blossom(g(5.95, -3.2), 0.95, true)
	blossom(g(3.75, -4.3), 0.85, false)


func _smoke(at: Vector3) -> void:
	for k in 4:
		var t := float(k)
		var s := 0.03 + 0.016 * t
		sph(Vector3(s, s * 0.8, s), at + Vector3(0.035 * t + 0.01 * t * t, 0.055 * t + 0.03, -0.015 * t),
			["D8D2D6", "DED8DC", "E4DEE2", "EAE4E8"][k], 6)


## Dry-stone walls behind the road, open on the right for the lay-by where
## the bucket truck stands (gravel); the pillar box between the poles.
func _walls() -> void:
	for side in [-1.0, 1.0]:
		var fx := 2.9
		while fx < 8.9:
			var l := rng.randf_range(0.17, 0.26)
			if side > 0.0 and fx + l > TRUCK.x - 0.55 and fx < TRUCK.x + 0.55:
				fx += l
				continue
			var p := g(side * (fx + l / 2.0), -0.63)
			var lean := rng.randf_range(-0.04, 0.04)
			box(Vector3(l, 0.07, 0.11), p + Vector3(0, 0.025, 0), STONE[rng.randi() % STONE.size()], lean)
			box(Vector3(l * 0.96, 0.05, 0.09), p + Vector3(0, 0.08, 0), STONE[rng.randi() % STONE.size()], -lean)
			for c in [-l / 4.0, l / 4.0]:
				box(Vector3(l / 2.0 - 0.012, 0.045, 0.1), p + Vector3(c, 0.125, 0), "9A9386", rng.randf_range(-0.06, 0.06), false)
			fx += l
	var lb := g(TRUCK.x, -0.85)
	box(Vector3(1.15, 0.012, 0.5), Vector3(lb.x, top_at(1.0) - 0.002, -0.82), "9C978C", 0.0, false)
	var pb := g(3.6, -0.46)
	cyl(0.05, 0.2, pb + Vector3(0, 0.1, 0), "C8302A", 12)
	sph(Vector3(0.11, 0.06, 0.11), pb + Vector3(0, 0.2, 0), "C8302A", 12)
	cyl(0.058, 0.03, pb + Vector3(0, 0.015, 0), "2B2B2B", 12)
	box(Vector3(0.05, 0.008, 0.01), pb + Vector3(0, 0.16, 0.05), "1E1E1E", 0.0, false)


## A lit window: a white frame, warm light in the glass, glazing bars.
func _lwin(fr: Transform3D, at: Vector3, nrm: Vector3, size: Vector2) -> void:
	var yaw := fr.basis.get_euler().y + atan2(nrm.x, nrm.z)
	box(Vector3(size.x + 0.024, size.y + 0.024, 0.016), fr * (at + nrm * 0.006), "F2EEE4", yaw, false)
	box(Vector3(size.x, size.y, 0.016), fr * (at + nrm * 0.009), GLOW, yaw, false)
	box(Vector3(0.007, size.y, 0.018), fr * (at + nrm * 0.01), "F2EEE4", yaw, false)
	box(Vector3(size.x, 0.007, 0.018), fr * (at + nrm * 0.01), "F2EEE4", yaw, false)


## A street lamp, lit.
func _lamp_lit(p: Vector3) -> void:
	cyl(0.012, 0.42, p + Vector3(0, 0.21, 0), "1E2326", 6)
	cyl(0.028, 0.03, p + Vector3(0, 0.015, 0), "1E2326", 8)
	box(Vector3(0.05, 0.07, 0.05), p + Vector3(0, 0.46, 0), "FFE6A0")
	box(Vector3(0.07, 0.015, 0.07), p + Vector3(0, 0.5, 0), "1E2326")


# ---------------------------------------------------------------- country

## A tree in blossom: white or pink, a dark trunk.
func blossom(p: Vector3, s: float, pink: bool) -> void:
	var cols := ["F2B8C8", "F6CCD8", "E8A0B6"] if pink else ["F8F4F0", "F0ECE6", "FBF8F4"]
	s *= 0.88
	cyl(0.04 * s, 0.36 * s, p + Vector3(0, 0.18 * s, 0), "4E3A30", 8, 0.026 * s)
	sph(Vector3.ONE * 0.4 * s, p + Vector3(0, 0.5 * s, 0), cols[0])
	sph(Vector3.ONE * 0.3 * s, p + Vector3(0.14 * s, 0.42 * s, 0.06 * s), cols[1])
	sph(Vector3.ONE * 0.28 * s, p + Vector3(-0.13 * s, 0.45 * s, -0.05 * s), cols[2])
	sph(Vector3.ONE * 0.22 * s, p + Vector3(0.02 * s, 0.68 * s, 0.0), cols[1])
	sph(Vector3.ONE * 0.2 * s, p + Vector3(-0.16 * s, 0.32 * s, 0.1 * s), "6FAE48")
	sph(Vector3.ONE * 0.16 * s, p + Vector3(0.17 * s, 0.6 * s, -0.08 * s), "7DB84E")


## Bluebells under the trees: a haze of small blue-violet flowers.
func bluebells(p: Vector3, s: float) -> void:
	for k in 9:
		var off := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.12, 0.12)) * s
		sph(Vector3.ONE * 0.03 * s, p + off + Vector3(0, 0.022, 0), ["6A6AD8", "7C70E0", "5E62C8"][k % 3], 6)
	sph(Vector3(0.26, 0.04, 0.2) * s, p, "5A9E3E", 8)


## Gorse: a dark bush covered in yellow flowers.
func gorse(p: Vector3, s: float) -> void:
	sph(Vector3(0.22, 0.16, 0.2) * s, p + Vector3(0, 0.06 * s, 0), "3E6A30", 8)
	for k in 6:
		var a := TAU * k / 6.0
		sph(Vector3.ONE * 0.05 * s, p + Vector3(cos(a) * 0.08 * s, 0.1 * s + 0.02 * (k % 2) * s, sin(a) * 0.07 * s), "F2C62E", 6)


## The paddock in the right foreground: a white post-and-rail fence and
## three horses, one grey, grazing.
func _paddock() -> void:
	var r := PADDOCK
	var corners := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var n := int(a.distance_to(b) / 0.3)
		var prev := Vector3.ZERO
		for k in n + 1:
			var q := a.lerp(b, float(k) / n)
			var gp := g(q.x, q.y)
			box(Vector3(0.025, 0.14, 0.025), gp + Vector3(0, 0.07, 0), "F4F2EC")
			if k > 0:
				for ry in [0.06, 0.12]:
					beam(prev + Vector3(0, ry, 0), gp + Vector3(0, ry, 0), 0.007, "F4F2EC", 4)
			prev = gp
	for hs in HORSES:
		_horse(g(hs[0], hs[1]), hs[2], hs[3])
	box(Vector3(0.22, 0.06, 0.1), g(r.position.x + 0.3, r.position.y + 0.25) + Vector3(0, 0.03, 0), "8A9196")


func _horse(p: Vector3, yaw: float, col: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	var dark := Color(col).darkened(0.4).to_html(false)
	sph(Vector3(0.13, 0.13, 0.3), p + Vector3(0, 0.19, 0), col, 10, b)
	sph(Vector3(0.12, 0.12, 0.12), p + b * Vector3(0, 0.2, -0.1), col, 8, b)
	for lx in [-0.038, 0.038]:
		for lz in [-0.1, 0.09]:
			box(Vector3(0.028, 0.14, 0.03), p + b * Vector3(lx, 0.075, lz), col, yaw)
			box(Vector3(0.03, 0.025, 0.032), p + b * Vector3(lx, 0.012, lz), dark, yaw)
	# Neck down to the grass, head grazing; mane and tail dark.
	beam(p + b * Vector3(0, 0.23, 0.11), p + b * Vector3(0, 0.1, 0.22), 0.04, col, 6)
	sph(Vector3(0.055, 0.06, 0.11), p + b * Vector3(0, 0.06, 0.25), col, 8, b * Basis(Vector3.RIGHT, 0.8))
	beam(p + b * Vector3(0, 0.27, 0.09), p + b * Vector3(0, 0.14, 0.2), 0.012, dark, 4)
	beam(p + b * Vector3(0, 0.22, -0.15), p + b * Vector3(0, 0.08, -0.19), 0.018, dark, 4)


## Ewes with their lambs in the left foreground.
func _flock() -> void:
	for e in EWES:
		var p := g(e[0], e[1])
		_sheep(p, e[2])
		var l := p + Basis(Vector3.UP, e[2]) * Vector3(0.12, 0, 0.1)
		_lamb(g(l.x, l.z), e[2] + 0.5)


func _lamb(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	sph(Vector3(0.07, 0.065, 0.1), p + Vector3(0, 0.08, 0), "FAF8F2", 8, b)
	sph(Vector3(0.04, 0.045, 0.05), p + b * Vector3(0, 0.11, 0.06), "F2EEE6", 8, b)
	for lx in [-0.02, 0.02]:
		for lz in [-0.03, 0.03]:
			box(Vector3(0.012, 0.06, 0.012), p + b * Vector3(lx, 0.03, lz), "2B2622", yaw)


## A bench on the right bank over the gorge, a couple on it watching the
## sun go down, and their dog.
func _bench() -> void:
	var p := g(2.8, 1.75)
	var yaw := PI / 2.0 - 0.3
	box(Vector3(0.26, 0.018, 0.08), p + Vector3(0, 0.07, 0), "8B6A48", yaw)
	box(Vector3(0.26, 0.06, 0.014), p + Basis(Vector3.UP, yaw) * Vector3(0, 0.11, -0.04), "8B6A48", yaw)
	for sx in [-0.11, 0.11]:
		box(Vector3(0.016, 0.07, 0.07), p + Basis(Vector3.UP, yaw) * Vector3(sx, 0.035, 0), "5A4230", yaw)
	for k in 2:
		var s := p + Basis(Vector3.UP, yaw) * Vector3(-0.06 + k * 0.12, 0.08, 0)
		cyl(0.024, 0.08, s + Vector3(0, 0.04, 0), ["3F6E8E", "B5455A"][k], 8)
		sph(Vector3.ONE * 0.034, s + Vector3(0, 0.1, 0), ["E0B08A", "C8946A"][k], 8)
		sph(Vector3(0.038, 0.02, 0.038), s + Vector3(0, 0.117, 0), ["5A3A2A", "2B2622"][k], 8)
	var dg := p + Basis(Vector3.UP, yaw) * Vector3(0.18, 0.0, 0.08)
	sph(Vector3(0.028, 0.03, 0.06), dg + Vector3(0, 0.04, 0), "C8A26A", 8, Basis(Vector3.UP, yaw))
	sph(Vector3.ONE * 0.028, dg + Basis(Vector3.UP, yaw) * Vector3(0, 0.065, 0.035), "C8A26A", 6)


func _near_bridge() -> void:
	blossom(g(-2.75, -1.75), 0.8, false)
	bush(g(-2.3, 1.0), 0.85)
	gorse(g(2.35, -0.98), 0.8)
	bush(g(2.7, 1.05), 0.75)
	bluebells(g(2.5, 1.3), 0.9)
	bluebells(g(-2.55, 1.3), 0.9)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	if yard.grow(0.2).has_point(p) or PADDOCK.grow(0.12).has_point(p) or p.distance_to(ph) < 0.9:
		return true
	if _in_works(xs, z) and xs < 0.0:
		return true
	var df := _dam_frame()
	var local := df.affine_inverse() * Vector3(xs, 0, z)
	if local.z < 0.7 and local.z > -0.9 and absf(local.x) < 4.2:
		return true
	for zone in P_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for e in EWES:
		if p.distance_to(Vector2(e[0], e[1])) < 0.3:
			return true
	# Under the pylon line.
	for sp: Vector2 in pylon_spots:
		if p.distance_to(sp) < 0.35:
			return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 95 and tries < 4000:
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
				k = maxf(k, 0.45)
			s *= 0.85
		if k < 0.26:
			tree(p, s)
		elif k < 0.34:
			blossom(p, s * 0.85, rng.randf() < 0.5)
		elif k < 0.42:
			birch(p, s * 0.9)
		elif k < 0.52:
			gorse(p, s)
		elif k < 0.66:
			bush(p, s)
		elif k < 0.76:
			boulder(p, s * 0.15, "7C8490")
		elif k < 0.88:
			bluebells(p, s * 0.9)
		else:
			flowers(p, s * 0.75)
		placed += 1


func _foreground() -> void:
	var placed := 0
	var tries := 0
	while placed < 44 and tries < 900:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(0.9, near_z - 0.4)
		var xs := side * rng.randf_range(edge(side, z) + 0.2, 4.0)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var k := rng.randf()
		if absf(xs) > 3.0 and k < 0.3:
			if rng.randf() < 0.5:
				blossom(p, rng.randf_range(0.8, 1.0), rng.randf() < 0.5)
			else:
				tree(p, rng.randf_range(0.8, 1.05))
		elif k < 0.5:
			bush(p, rng.randf_range(0.8, 1.2))
		elif k < 0.62:
			gorse(p, rng.randf_range(0.8, 1.1))
		elif k < 0.85:
			bluebells(p, rng.randf_range(0.8, 1.1))
		else:
			boulder(p, rng.randf_range(0.1, 0.15), "7C8490")
		placed += 1


## The river: a heron on a rock, ducks, foam where the water runs fast.
func _p_shore() -> void:
	var hz := 2.6
	var hx := water_edge(1.0, hz) - 0.12
	var hp := Vector3(hx, water_y, hz)
	boulder(hp, 0.14, "5F6876")
	var b := hp + Vector3(0, 0.07, 0)
	cyl(0.006, 0.08, b + Vector3(0, 0.04, 0), "C8A040", 4)
	sph(Vector3(0.05, 0.06, 0.09), b + Vector3(0, 0.1, 0), "9AA2AA", 8, Basis(Vector3.UP, 0.6))
	beam(b + Vector3(0, 0.12, 0.02), b + Vector3(0.0, 0.2, 0.05), 0.01, "E8EAEC", 4)
	sph(Vector3.ONE * 0.022, b + Vector3(0, 0.21, 0.05), "E8EAEC", 6)
	beam(b + Vector3(0, 0.21, 0.06), b + Vector3(0.0, 0.2, 0.11), 0.004, "E0B040", 4)
	for d in [[-0.5, 3.4, 0.4, true], [-0.35, 3.6, 0.9, false], [-0.62, 3.75, 0.2, false]]:
		var dp := Vector3(d[0], water_y, d[1])
		var by := Basis(Vector3.UP, d[2])
		sph(Vector3(0.05, 0.035, 0.08), dp + Vector3(0, 0.015, 0), "8E7A5E", 8, by)
		sph(Vector3.ONE * 0.03, dp + by * Vector3(0, 0.045, 0.04), "2F6A45" if d[3] else "8E7A5E", 6)
	for k in 14:
		var z := rng.randf_range(-6.4, 6.5)
		var x := lerpf(water_edge(-1.0, z), water_edge(1.0, z), rng.randf_range(0.15, 0.85))
		box(Vector3(rng.randf_range(0.1, 0.22), 0.004, 0.02), Vector3(x, water_y + 0.003, z), "BFE0E6", rng.randf_range(-0.2, 0.2), false)


## Ferns, bushes and gorse on the gorge's ledges.
func _ledges() -> void:
	var placed := 0
	var tries := 0
	while placed < 30 and tries < 700:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(-6.0, near_z - 0.8)
		if absf(z) < 1.6 or (side < 0.0 and absf(z - outfall_z) < 0.4):
			continue
		var a := water_edge(side, z)
		var e: float = side * edge(side, z)
		var x := lerpf(a, e, rng.randf_range(0.2, 0.8))
		var p := g(x, z)
		if p.y < water_y + 0.15:
			continue
		var s := rng.randf_range(0.45, 0.75)
		if rng.randf() < 0.5:
			bush(p, s)
		elif rng.randf() < 0.5:
			gorse(p, s)
		else:
			for k in 4:
				sph(Vector3(0.1, 0.05, 0.06) * s * 1.4, p + Vector3(0.02 * k, -0.07 * k * s, 0.03 * k), ["4F8236", "5E9440", "467630"][k % 3], 6)
		placed += 1
