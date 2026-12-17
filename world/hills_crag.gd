## Crag and meadow, the eighth place: a fell valley in June. On the left the
## road leaves a tunnel in a grey crag (the scenario's `crag`: its face 40
## from the gap, 150 high), through a dressed-stone portal with a datestone;
## two steel anchor plates on the face are the crag's hooks; climbers on the
## face beside the tunnel, a cairn, rowans and Scots pines on top, Herdwick
## sheep and bracken on the fell behind. On the right the road lands on a soft
## earth bank and a hay meadow full of flowers: half of it mown, the hay in
## rows, a tractor turning it, small bales; a whitewashed fell farm with a
## stone bank barn, a campsite by the river. A fresh June morning (the
## scenario's `light`). Built on hills_mill.gd's helpers.
extends "res://world/hills_mill.gd"

const F_GRASS_A := Color("8DB65A")
const F_GRASS_B := Color("79A44C")
const LUSH_A := Color("9ACB5C")
const LUSH_B := Color("84B84C")
const BUTTERCUP := Color("E8D64A")
const CLOVER := Color("B58AC2")
const DAISY := Color("F1EFE2")
const MOWN := Color("BFCF78")
const HAY := "D9C774"
const HAY_DARK := "C4B064"
const FELL_BRACKEN := Color("6F9A3C")
const CRAG_GREY := Color("858A84")
const CRAG_LIGHT := Color("A3A59C")
const CRAG_DARK := Color("62665F")
const EARTH_FACE := Color("B39470")
const PORTAL := ["9E978A", "AAA395", "938C80", "B3AC9E"]
const WHITEWASH := "F2F0E8"
const SLATE_ROOF := "4E565E"

## The crag: its face is FACE_GAP past the gap's edge (the scenario's crag
## face, -40), CRAG_H above the road (its top, -150).
const FACE_GAP := 0.4
const CRAG_H := 1.5
## The tunnel mouth: half its width, where the arch springs, its radius.
const MOUTH_HW := 0.33
const SPRING := 0.3

## Stones standing in the river: [share of the half width, z, size].
const STREAM_STONES := [[0.42, -2.5, 0.2], [-0.5, -3.6, 0.24], [0.15, -4.6, 0.22], [-0.2, -6.0, 0.28],
	[-0.62, 1.3, 0.16], [0.66, 0.95, 0.13], [0.2, 2.1, 0.15]]

const FARM := Vector2(5.6, -4.6)
const BARN := Vector2(4.3, -5.4)
const CAMP := Vector2(2.9, -2.6)
## The mown half of the meadow (x from, x to, z from, z to).
const MOWN_AREA := [3.3, 7.2, -4.0, -1.45]
const F_ZONES := [
	[5.6, -4.6, 0.75],               # the farm
	[4.3, -5.4, 0.7],                # the barn
	[2.9, -2.6, 0.75],               # the campsite
	[4.95, -2.15, 0.35],             # the tractor
]
const HERDWICKS := [[-3.6, -3.9, 0.6], [-4.3, -4.5, 2.1], [-3.2, -5.0, 4.0], [-5.0, -3.6, 1.3], [-4.6, -6.1, 3.4], [-3.9, -2.6, 5.2]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 83
	noise.seed = 61
	noise.frequency = 0.25
	fence_rails = false
	phone_poles = false
	angler_z = -5.6
	rich = true
	_ready_kit(19)
	_rich_land()
	if not no_water:
		m.callv("_water", water_args())
		_bend_water()
		_moving_water(STREAM_STONES)
	_road()
	_bridge_ends()
	_roadside()
	_portal()
	_hooks()
	_climbers()
	_crag_top()
	_herdwicks()
	_meadow()
	_farm_f()
	_campsite()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()
	_edge_stones(-9.0, 4.6)
	_stream_stones(STREAM_STONES)
	_fell_walls()
	_far_wood(-9.0, 9.0, -17.0, -11.5, 70, ["A9CF8C", "B7D898", "9CC484", "C2DDA4"])
	_far_wood(0.4, 5.2, -11.2, -8.8, 16, ["9CC97A", "8FBF70", "AAD288"])
	_far_wood(-4.4, -1.5, -12.0, -9.5, 12, ["A4CF84", "94C376"])
	_ledge_plants()
	_cover_r(430, -8.5, 3.4)
	_cover_r(130, 0.5, 2.6, 0.75, 1.15)
	grow()


func water_args() -> Array:
	var a := super.water_args()
	a[2] = Color("4AA3BA")
	return a


func _face_x() -> float:
	return -(half + FACE_GAP)


# ---------------------------------------------------------------- ground

## The crag's foot on the left, and the wall up from it. Further up the valley
## the crag stands in the river's old way: there it rises from the water.
func _crag_foot(z: float) -> float:
	var az := absf(z)
	return _face_x() - 0.6 * smoothstep(1.1, 3.6, az) * (1.0 + 0.4 * noise.get_noise_2d(z * 1.3, 4.0))


func _rim_x(side: float, z: float) -> float:
	var x: float = super(side, z)
	return maxf(x, _crag_foot(z)) if side < 0.0 else x


func _breaks(side: float, z: float) -> Array:
	if side > 0.0:
		return super(side, z)
	var foot := _crag_foot(z)
	return [[foot, 3, 10], [foot - 0.9, 7], [-FINE_TO, 18], [-SHOULDER_TO, 4]]


## The crag is sheer and smooth by the tunnel (the anchors are on it), broken
## into blocks and ledges along the river.
func _rock_depth(side: float, p: Vector3) -> float:
	if side > 0.0:
		return 0.085
	if p.y > TOP + 0.01:
		# None where it runs down into the fell toward the camera.
		return lerpf(0.035, 0.17, smoothstep(1.4, 2.3, absf(p.z))) * (1.0 - smoothstep(1.2, 1.7, p.z))
	return 0.11


## The ground with the crag on the left: the valley's own ground, or the
## crag where it stands higher.
func h(xs: float, z: float) -> float:
	var y: float = super(xs, z)
	if xs > -half:
		return y
	return maxf(y, _crag(xs, z))


## The crag's height at (xs, z), or -INF off it. Its face stands straight up
## from the road's ledge beside the tunnel and leans back further along the
## river; it runs down into the fell toward the camera and away from the river.
func _crag(xs: float, z: float) -> float:
	var az := absf(z)
	var fx := _crag_foot(z)
	var d := fx - xs
	if d < 0.003:
		return -INF
	var n := noise.get_noise_2d(xs * 0.9 + 40.0, z * 0.9)
	var n2 := noise.get_noise_2d(xs * 3.1, z * 3.1 + 70.0)
	var top := CRAG_H + 0.2 * n + 0.05 * n2
	# Near the road the face is sheer to the top (the anchors are on it);
	# further along it breaks back in a ledge or two.
	var sheer := 1.0 - smoothstep(1.2, 2.0, az)
	var face := lerpf(1.0, 0.62 + 0.38 * smoothstep(0.05, 0.5, d), 1.0 - sheer)
	# Down into the fell away from the river, and toward the camera.
	var back := 1.0 - smoothstep(1.4, 4.4, d)
	var front := smoothstep(3.6, 1.2, z)
	return TOP + top * face * back * front


## The fell above the crag (grass and bracken); the hay meadow on the right:
## flowers through it, the mown part pale with the hay lying in rows.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g: Color
	if wx < 0.0:
		g = F_GRASS_A.lerp(F_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
		var away := smoothstep(half + 0.9, half + 1.8, across(xs, z))
		if away > 0.0:
			var n5 := noise.get_noise_2d(wx * 0.55 + 200.0, z * 0.55)
			g = g.lerp(FELL_BRACKEN, away * smoothstep(0.1, 0.22, n5))
	else:
		g = LUSH_A.lerp(LUSH_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
		g = g.lerp(Color("B1D06A"), smoothstep(0.2, 0.45, n3) * 0.6)
		var meadow := smoothstep(half + 0.35, half + 0.8, across(xs, z)) * smoothstep(-9.0, -7.0, z) * smoothstep(-0.4, -0.9, z)
		if meadow > 0.0:
			if _mown(wx, z):
				g = g.lerp(MOWN, meadow * 0.85)
			else:
				var f := noise.get_noise_2d(wx * 6.0 + 11.0, z * 6.0)
				var f2 := noise.get_noise_2d(wx * 5.0 - 300.0, z * 5.0 + 90.0)
				if f > 0.3:
					g = g.lerp(BUTTERCUP, meadow * 0.3 * smoothstep(0.3, 0.42, f))
				elif f2 > 0.38:
					g = g.lerp(DAISY, meadow * 0.25 * smoothstep(0.38, 0.5, f2))
				elif f < -0.38:
					g = g.lerp(CLOVER, meadow * 0.25 * smoothstep(-0.38, -0.5, f))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := PEBBLE.lerp(Color("7E6A54"), smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _mown(xs: float, z: float) -> bool:
	return xs > MOWN_AREA[0] and xs < MOWN_AREA[1] and z > MOWN_AREA[2] and z < MOWN_AREA[3]


## Steep ground: on the left the crag's grey rock, pale with lichen, dark
## where water runs down it, grass on its ledges; on the right the meadow's
## soft earth bank, stones in it and turf hanging over its top.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var patch := noise.get_noise_2d(mid.x * 2.6 - 20.0, mid.z * 2.6)
	c = c.lerp(Color("6FA044"), smoothstep(0.1, 0.35, patch) * 0.45)
	c = c.lerp(Color("B7B070"), smoothstep(0.12, 0.35, -patch) * 0.3)
	var steep := smoothstep(0.78, 0.6, n.y)
	if mid.y < water_y + 0.03:
		return Color("7F8A80")
	if steep <= 0.0:
		return c
	var low := mid.y < TOP - 0.01
	if mid.x > 0.0 and low and mid.z > -5.0:
		var k2 := noise.get_noise_2d(mid.x * 4.0 + mid.z * 4.0, mid.y * 7.0)
		var earth := Color("E6C598").lerp(Color("CBA479"), clampf(0.5 + 1.8 * k2, 0.0, 1.0))
		earth = earth.lerp(Color("DAD4C2"), smoothstep(0.22, 0.4, noise.get_noise_2d(mid.z * 6.0 + 70.0, mid.y * 8.0)) * 0.85)
		earth = earth.lerp(Color("7FAF4E"), smoothstep(TOP - 0.2, TOP - 0.06, mid.y + 0.12 * k2) * 0.85)
		return c.lerp(earth, steep)
	# Further up the valley the slopes are grass between the rock.
	steep *= 1.0 - 0.75 * smoothstep(-6.5, -8.5, mid.z)
	var k := noise.get_noise_2d(mid.x * 3.0 + mid.z * 3.4 + 9.0, mid.y * 4.0)
	var rock := Color("93958E").lerp(Color("ABAA9F"), clampf(0.5 + 1.8 * k, 0.0, 1.0))
	rock = rock.lerp(Color("83887F"), smoothstep(0.18, 0.4, noise.get_noise_2d(mid.z * 5.0 + 3.0, mid.y * 1.6)) * 0.75)
	rock = rock.lerp(Color(R_MOSS), smoothstep(0.1, 0.35, noise.get_noise_2d(mid.z * 2.6 + 80.0, mid.y * 3.0 + mid.x)) * 0.65)
	return c.lerp(rock, steep)


## No built abutments: the crag's rock on the left, the earth bank on the right.
func _flush_abutments() -> void:
	pass


# ---------------------------------------------------------------- road

## The right bank's roadside as in the other valleys (guard rails, marker
## posts, a dry-stone wall, the weight sign, a signpost); on the left a short
## ledge of road between the gap and the tunnel, with low stone kerbs.
func _roadside() -> void:
	var o := half - 1.5
	for z in [-0.31, 0.31]:
		var px := 1.72 + o
		while px < 2.6 + o:
			box(Vector3(0.025, 0.1, 0.025), g(px, z) + Vector3(0, 0.05, 0), "8A9196")
			px += 0.25
		var x0 := 1.64 + o
		var x1 := 2.62 + o
		var rail_mid := Vector3((x0 + x1) / 2.0, top_at(1.0) + 0.08, z)
		box(Vector3(x1 - x0, 0.013, 0.014), rail_mid + Vector3(0, 0.011, 0), "C3C8CC")
		box(Vector3(x1 - x0, 0.013, 0.014), rail_mid - Vector3(0, 0.011, 0), "C3C8CC")
		box(Vector3(x1 - x0, 0.01, 0.01), rail_mid, "99A0A6")
		var a := Vector3(x1, top_at(1.0) + 0.08, z)
		var b := g(2.95 + o, z * 1.25) + Vector3(0, 0.02, 0)
		var dd := b - a
		var basis := Basis(dd.normalized(), Vector3.UP.cross(dd).cross(dd).normalized() * -1.0, Vector3.ZERO)
		basis.z = basis.x.cross(basis.y).normalized()
		m._box(Vector3(dd.length(), 0.034, 0.014), Transform3D(basis, (a + b) / 2.0), "C3C8CC")
		cyl(0.022, 0.04, b + Vector3(0, 0.01, 0), "C3C8CC", 8)
	var px2 := 2.9 + o
	while px2 < 8.8:
		for z in [-0.34, 0.34]:
			var p := g(px2, z)
			box(Vector3(0.022, 0.13, 0.022), p + Vector3(0, 0.065, 0), "F4F4EE")
			box(Vector3(0.024, 0.025, 0.024), p + Vector3(0, 0.11, 0), "E04A2E" if z < 0 else "F2A33A", 0.0, false)
		px2 += 0.9
	# A dry-stone wall behind the road on the meadow side, with a gate.
	var fx := 2.9
	while fx < 8.9:
		var l := rng.randf_range(0.17, 0.26)
		if absf(fx - 3.55) < 0.25:
			fx += l
			continue
		var p := g(fx + l / 2.0, -0.63)
		var lean := rng.randf_range(-0.04, 0.04)
		box(Vector3(l, 0.07, 0.11), p + Vector3(0, 0.025, 0), STONE[rng.randi() % STONE.size()], lean)
		box(Vector3(l * 0.96, 0.05, 0.09), p + Vector3(0, 0.08, 0), STONE[rng.randi() % STONE.size()], -lean)
		for c in [-l / 4.0, l / 4.0]:
			box(Vector3(l / 2.0 - 0.012, 0.045, 0.1), p + Vector3(c, 0.125, 0), "9A9386", rng.randf_range(-0.06, 0.06), false)
		fx += l
	# The field gate, open into the meadow.
	var gp := g(3.32, -0.63)
	box(Vector3(0.04, 0.2, 0.04), gp + Vector3(0, 0.1, 0), "8B6A48")
	box(Vector3(0.04, 0.2, 0.04), g(3.78, -0.63) + Vector3(0, 0.1, 0), "8B6A48")
	var gr := Basis(Vector3.UP, 1.1)
	for y in [0.05, 0.1, 0.15]:
		m._box(Vector3(0.42, 0.014, 0.012), Transform3D(gr, gp + gr * Vector3(0.21, y, 0)), "C9B48A")
	m._box(Vector3(0.012, 0.13, 0.012), Transform3D(gr, gp + gr * Vector3(0.21, 0.1, 0)), "C9B48A")
	_round_sign(Vector3(1.98 + o, 0, 0.47), Vector3(0.3, 0, 0.95), "5t")
	# A signpost by the gate.
	var sp := g(2.75 + o, -0.82)
	box(Vector3(0.035, 0.74, 0.035), sp + Vector3(0, 0.37, 0), "8B6A48")
	box(Vector3(0.045, 0.02, 0.045), sp + Vector3(0, 0.75, 0), "7A5A3E")
	for bd in [["Crag Road", 0.64, -1.0, 0.42], ["Hay Meadow", 0.53, 1.0, 0.44]]:
		var length: float = bd[3]
		var dir: float = bd[2]
		var hh := 0.04
		var pts := [Vector2(-length / 2.0, -hh), Vector2(length / 2.0 - 0.05, -hh), Vector2(length / 2.0, 0), Vector2(length / 2.0 - 0.05, hh), Vector2(-length / 2.0, hh)]
		var bb := Basis(Vector3.UP, 0.0 if dir > 0.0 else PI)
		var cpos := sp + Vector3(dir * (length / 2.0 - 0.03), bd[1], 0.03)
		prism(pts, 0.016, Transform3D(bb, cpos), "F4F1E8")
		var inner := []
		for v in pts:
			inner.append(v * Vector2(0.94, 0.72))
		prism(inner, 0.004, Transform3D(bb, cpos + Vector3(0, 0, 0.009)), "2F7A4C")
		prism(inner, 0.004, Transform3D(bb, cpos - Vector3(0, 0, 0.009)), "2F7A4C")
		label(bd[0], cpos + Vector3(-dir * 0.015, 0, 0.0115), Vector3.BACK, 34, Color.WHITE)
	# The left ledge: low stone kerbs from the bridge into the tunnel.
	var fxl := _face_x()
	for z in [-0.31, 0.31]:
		var x := -half - 0.14
		while x > fxl + 0.02:
			var l := minf(rng.randf_range(0.09, 0.13), x - fxl - 0.01)
			box(Vector3(l - 0.006, 0.05, 0.06), Vector3(x - l / 2.0, TOP + 0.025, z), PORTAL[rng.randi() % PORTAL.size()])
			x -= l


# ---------------------------------------------------------------- the crag

## The tunnel's dressed-stone portal on the crag's face: coursed stone round
## an arched mouth, voussoirs and a keystone, a datestone and a name plate,
## a cope along the top; the mouth dark (the vehicles start inside it).
func _portal() -> void:
	var fx := _face_x()
	var r := MOUTH_HW
	var yb := TOP
	var spring := TOP + SPRING
	var turn := Basis(Vector3.UP, PI / 2.0)    # local z to +x: the face's outward way
	# The dark mouth, a little larger than the opening (the ring covers its edge).
	var mouth := []
	mouth.append(Vector2(-(r + 0.05), yb - 0.01))
	mouth.append(Vector2(r + 0.05, yb - 0.01))
	for k in 13:
		var a := PI * k / 12.0
		mouth.append(Vector2(cos(a) * (r + 0.05), spring - yb + sin(a) * (r + 0.05)))
	var shifted := []
	for v in mouth:
		shifted.append(Vector2(v.x, v.y))
	prism(shifted, 0.004, Transform3D(turn, Vector3(fx + 0.004, yb, 0)), "15161A", false)
	# Coursed stone, the mouth and its ring left open.
	var wall_hw := 0.78
	var wall_top := TOP + 1.0
	var srng := RandomNumberGenerator.new()
	srng.seed = 7
	var course := 0.075
	var y := yb
	var row := 0
	while y < wall_top - 0.01:
		var zc := -wall_hw
		var first := true
		while zc < wall_hw - 0.01:
			var w := srng.randf_range(0.1, 0.17)
			if first and row % 2 == 1:
				w = srng.randf_range(0.05, 0.08)
			first = false
			var z1 := minf(zc + w, wall_hw)
			var cz := (zc + z1) / 2.0
			var cy := y + course / 2.0
			if not _in_mouth(cz, cy, w / 2.0, r + 0.075):
				box(Vector3(0.03, course - 0.008, z1 - zc - 0.008), Vector3(fx + 0.012, cy, cz), PORTAL[srng.randi() % PORTAL.size()])
			zc = z1
		y += course
		row += 1
	# Piers' faces below the springing (plain ashlar), and the voussoirs.
	for k in 15:
		var a0 := PI * k / 15.0
		var a1 := PI * (k + 1) / 15.0
		var am := (a0 + a1) / 2.0
		var rm := r + 0.04
		var c := Vector3(fx + 0.018, spring + sin(am) * rm, cos(am) * rm)
		var tang := Vector3(0, cos(am), -sin(am))
		var radial := Vector3(0, sin(am), cos(am))
		var b := Basis(Vector3(1, 0, 0), tang, Vector3(1, 0, 0).cross(tang)).orthonormalized()
		var seg_len := rm * (a1 - a0) - 0.008
		var key: String = "C2BBAC" if k == 7 else ["B7B0A2", "A69F91"][k % 2]
		m._box(Vector3(0.04 if k == 7 else 0.034, seg_len, 0.085 if k == 7 else 0.075), Transform3D(b, c + radial * (0.006 if k == 7 else 0.0)), key)
	for side in [-1.0, 1.0]:
		var py := TOP
		while py < spring - 0.01:
			box(Vector3(0.034, 0.072, 0.075), Vector3(fx + 0.018, py + 0.037, side * (r + 0.04)), ["B7B0A2", "A69F91"][int((py - TOP) / 0.075) % 2])
			py += 0.075
		# Impost stones where the arch springs.
		box(Vector3(0.05, 0.03, 0.11), Vector3(fx + 0.02, spring - 0.005, side * (r + 0.045)), "C2BBAC")
	# The cope along the top, the datestone and the name plate.
	box(Vector3(0.07, 0.05, wall_hw * 2.0 + 0.06), Vector3(fx + 0.02, wall_top + 0.02, 0), "8E877B")
	box(Vector3(0.03, 0.08, 0.17), Vector3(fx + 0.03, spring + r + 0.13, 0), "C9C2B2")
	label("1887", Vector3(fx + 0.047, spring + r + 0.13, 0), Vector3.RIGHT, 30, Color("5A5448"))
	box(Vector3(0.012, 0.07, 0.62), Vector3(fx + 0.03, wall_top - 0.07, 0), "2F3A44")
	label("HOLLIN CRAG TUNNEL", Vector3(fx + 0.038, wall_top - 0.07, 0), Vector3.RIGHT, 22, Color("F2F0E8"))
	# A lamp over the mouth.
	box(Vector3(0.04, 0.03, 0.06), Vector3(fx + 0.04, spring + r + 0.04, 0.0), "2E2A28")


## Whether a block (centre cz, cy, half width hw) lies on the mouth or its ring.
func _in_mouth(cz: float, cy: float, hw: float, rr: float) -> bool:
	var spring := TOP + SPRING
	var nz := maxf(0.0, absf(cz) - hw)
	if nz >= rr:
		return false
	if cy <= spring:
		return true
	return Vector2(nz, cy - spring).length() < rr + 0.02


## Steel anchor plates on the face where the scenario's hooks are (40 from the
## gap, 70 and 120 up), one in each of the bridge's two planes.
func _hooks() -> void:
	var fx := _face_x()
	for hy in [0.7, 1.2]:
		for z in [-0.2, 0.2]:
			var c := Vector3(fx + 0.01, TOP + hy, z)
			box(Vector3(0.016, 0.1, 0.08), c, "6E5A4C")
			for by in [-0.03, 0.03]:
				for bz in [-0.025, 0.025]:
					sph(Vector3.ONE * 0.012, c + Vector3(0.01, by, bz), "4A4F55", 6)
			cyl(0.016, 0.03, c + Vector3(0.025, 0, 0), "3E434A", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))


## Two climbers on the face beside the tunnel, roped to a belayer at its foot.
func _climbers() -> void:
	var fx := _face_x()
	var belay := Vector3(fx + 0.2, TOP, -1.05)
	folk(belay, -PI / 2.0 - 0.5, "2F6FB0", "3A3F44", {pose = "carry", hat = "wool", hat_col = "E04A2E"})
	var second := Vector3(fx + 0.03, TOP + 0.5, -1.15)
	var leader := Vector3(fx + 0.03, TOP + 0.98, -1.3)
	folk(second, -PI / 2.0, "E9A23A", "3A3F44", {pose = "climb", hat = "wool", hat_col = "F2F0E8"})
	folk(leader, -PI / 2.0, "C8302A", "2E3338", {pose = "climb", hat = "wool", hat_col = "F2C94C"})
	var pts := [belay + Vector3(-0.05, 0.15, -0.03), Vector3(fx + 0.01, TOP + 0.3, -1.1), second + Vector3(0.02, 0.14, 0),
		Vector3(fx + 0.01, TOP + 0.78, -1.24), leader + Vector3(0.02, 0.14, 0)]
	for i in pts.size() - 1:
		beam(pts[i], pts[i + 1], 0.004, "E0457B", 4)
	for q in [pts[1], pts[3]]:
		sph(Vector3.ONE * 0.014, q, "C3C8CC", 6)


## The crag's top: a cairn on its brow, rowans and pines, boulders along the edge.
func _crag_top() -> void:
	var fx := _face_x()
	var cp := g(fx - 0.55, -0.5)
	for k in 5:
		var s := 0.12 - k * 0.018
		boulder(cp + Vector3(rng.randf_range(-0.01, 0.01), 0.02 + k * 0.045, rng.randf_range(-0.01, 0.01)), s, ["9EA2A0", "B0B3AE"][k % 2])
	for z in [-2.2, -1.0, 0.25, 1.1]:
		var p := g(fx - rng.randf_range(0.12, 0.3), z)
		boulder(p - Vector3(0, 0.03, 0), rng.randf_range(0.18, 0.3), ["8F9390", "9EA2A0", "A3A59C"][rng.randi() % 3])
	for t in [[fx - 0.9, -1.3, 1.0, 0], [fx - 1.4, 0.4, 1.1, 1], [fx - 1.1, -2.6, 0.9, 1], [fx - 2.1, -1.2, 1.15, 0], [fx - 0.75, 1.0, 0.85, 2]]:
		var p := g(t[0], t[1]) - Vector3(0, 0.02, 0)
		match int(t[3]):
			0:
				_rowan_f(p, t[2])
			1:
				_scots(p, t[2])
			2:
				bush(p, t[2])
	# A fell walker by the cairn.
	folk(g(fx - 0.85, -0.2), 0.6 + PI / 2.0, "3F7A4C", "3A3F44", {hat = "wool", hat_col = "C8302A", pack = "E2A33A"})


func _rowan_f(p: Vector3, s: float) -> void:
	_big.append(["_rowan_r", p, s])


func _scots(p: Vector3, s: float) -> void:
	_big.append(["_scots_r", p, s])


func _beech(p: Vector3, s: float) -> void:
	_big.append(["_tree_r", p, s * 1.12, ["8A4A50", "7C4047", "99585D"], "7A6658", 1.15])


## Ferns, grass and heather on the crag's ledges and along its brow.
func _ledge_plants() -> void:
	var fx := _face_x()
	for k in 46:
		var z := rng.randf_range(-6.5, 3.2)
		if absf(z) < 0.95:
			continue
		var foot := _crag_foot(z)
		var p := g(foot - rng.randf_range(0.02, 0.3), z)
		_small.append([["_fern_r", "_grass_r"][k % 2], p - Vector3(0, 0.02, 0), rng.randf_range(0.7, 1.1), Color(["5E9A48", "7DB04E", "93B85A"][k % 3])])
	for k in 34:
		# At its foot, and over the river on the left bank's edge.
		var z := rng.randf_range(-5.0, 3.0)
		if absf(z) < 0.8 or (z > -1.6 and z < -0.8):
			continue
		_small.append(["_fern_r", g(_crag_foot(z) + rng.randf_range(0.05, 0.14), z) - Vector3(0, 0.01, 0), rng.randf_range(0.6, 0.95), Color(["5E9A48", "6FA84A", "4F8C46"][k % 3])])
	for z in [-0.9, 1.0, 1.35]:
		_small.append(["_grass_r", g(fx - 0.04, z), 1.0, Color("8FB858")])


## Dry-stone walls over the fell and between the meadows, as in the Dales.
func _fell_walls() -> void:
	var grey := ["A3A197", "94928A", "AEABA1", "8A8980"]
	_stone_wall([Vector2(2.2, -5.4), Vector2(3.4, -6.1), Vector2(5.0, -6.6), Vector2(7.6, -6.5)], grey)
	_stone_wall([Vector2(3.4, -6.1), Vector2(3.3, -7.6), Vector2(3.7, -9.4)], grey)
	_stone_wall([Vector2(5.6, -6.6), Vector2(6.0, -8.2), Vector2(6.1, -10.0)], grey)
	_stone_wall([Vector2(1.6, -8.4), Vector2(3.4, -8.6), Vector2(6.0, -8.2), Vector2(8.6, -8.6)], grey)
	_stone_wall([Vector2(-3.0, -5.6), Vector2(-4.4, -6.6), Vector2(-5.8, -7.0), Vector2(-7.6, -6.8)], grey)


func _may_cover(xs: float, z: float) -> bool:
	if _mown(xs, z):
		return false
	if xs < -1.3 and xs > _face_x() - 0.1 and z > -1.7 and z < -0.5:
		return false
	for q in [[FARM, 0.6], [BARN, 0.62], [CAMP, 0.55]]:
		if Vector2(xs, z).distance_to(q[0]) < q[1]:
			return false
	return true


func _plant_cover(p: Vector3, s: float) -> void:
	var k := rng.randf()
	if p.x < 0.0 and k < 0.3:
		_small.append(["_fern_r", p, s * 0.85, Color(["6FA548", "86B050", "A8A652"][rng.randi() % 3])])
	elif k < (0.74 if p.z < -0.9 else 0.84):
		_small.append(["_grass_r", p, s, Color(["7DB548", "8FC257", "6FA843", "B4C46A"][rng.randi() % 4])])
	else:
		_small.append(["_flowers_r", p, s * 0.85])


## Herdwick sheep on the fell behind the crag: grey fleeces, white faces.
func _herdwicks() -> void:
	for s in HERDWICKS:
		var p := g(s[0], s[1])
		var r := Basis(Vector3.UP, s[2])
		var fwd := r * Vector3(1, 0, 0)
		sph(Vector3(0.24, 0.16, 0.16), p + Vector3(0, 0.14, 0), "8E8E8A", 12, r)
		sph(Vector3(0.08, 0.09, 0.075), p + fwd * 0.14 + Vector3(0, 0.18, 0), "EDEBE4", 10, r)
		for lx in [-0.065, 0.065]:
			for lz in [-0.04, 0.04]:
				cyl(0.011, 0.09, p + r * Vector3(lx, 0.045, lz), "EDEBE4", 6)


# ---------------------------------------------------------------- the meadow

## The hay: rows of cut grass across the mown part, small bales stacked by
## the wall, and a tractor turning the rows.
func _meadow() -> void:
	var z := MOWN_AREA[2] + 0.2
	while z < MOWN_AREA[3] - 0.15:
		var x := MOWN_AREA[0] + 0.15
		while x < MOWN_AREA[1] - 0.2:
			var l := rng.randf_range(0.3, 0.5)
			var a := g(x, z) + Vector3(0, 0.012, 0)
			var b := g(minf(x + l, MOWN_AREA[1] - 0.15), z + rng.randf_range(-0.03, 0.03)) + Vector3(0, 0.012, 0)
			var d := b - a
			var mid := (a + b) / 2.0
			var basis := Basis(Vector3.UP, -atan2(d.z, d.x))
			m._box(Vector3(d.length(), 0.03, 0.09), Transform3D(basis, mid), [HAY, HAY_DARK][rng.randi() % 2], false)
			x += l + 0.04
		z += 0.34
	# Small rectangular bales, some in a stack.
	for b in [[6.2, -1.7, 0.2], [6.5, -1.75, 0.1], [5.9, -2.3, 0.6], [6.6, -2.6, 1.4], [5.5, -3.3, 0.3], [6.9, -3.4, 2.0]]:
		var p := g(b[0], b[1])
		box(Vector3(0.16, 0.08, 0.09), p + Vector3(0, 0.04, 0), "D2BE6A", b[2])
	var st := g(4.0, -1.3)
	for k in 3:
		box(Vector3(0.16, 0.08, 0.09), st + Vector3(-0.09 + k * 0.09, 0.04, 0), "D2BE6A", 0.05)
	for k in 2:
		box(Vector3(0.16, 0.08, 0.09), st + Vector3(-0.045 + k * 0.09, 0.12, 0), "CDB862", -0.04)
	box(Vector3(0.16, 0.08, 0.09), st + Vector3(0, 0.2, 0), "D2BE6A", 0.1)
	var placed := 0
	var tries := 0
	while placed < 60 and tries < 900:
		tries += 1
		var fx := rng.randf_range(half + 0.9, 7.5)
		var fz := rng.randf_range(-6.5, -0.95)
		if _mown(fx, fz) or _blocked(fx, fz):
			continue
		flowers(g(fx, fz) - Vector3(0, 0.01, 0), rng.randf_range(0.6, 0.9))
		placed += 1
	_tractor_f(Vector3(4.95, 0, -2.15), 0.35, "2F7A3C")
	# The hay turner behind it: two spinning rotors on a frame.
	var tr := Basis(Vector3.UP, 0.35)
	var tp := g(4.95, -2.15)
	for dz in [-0.12, 0.12]:
		var c := tp + tr * Vector3(-0.33, 0.07, dz)
		cyl(0.08, 0.012, c, "C8302A", 10)
		for k in 6:
			var a := TAU * k / 6.0
			beam(c, c + Vector3(cos(a) * 0.11, -0.05, sin(a) * 0.11), 0.004, "3A3F44", 4)
	beam(tp + tr * Vector3(-0.15, 0.07, 0), tp + tr * Vector3(-0.33, 0.08, 0), 0.008, "C8302A", 4)


func _tractor_f(at: Vector3, yaw: float, col: String) -> void:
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


## A whitewashed fell farmhouse with a slate roof and round chimneys, a
## porch; a stone bank barn beside it; a track down to the road's gate.
func _farm_f() -> void:
	var fr := gable(FARM, 0.95, 0.5, 0.4, 0.26, 0.15, WHITEWASH, SLATE_ROOF)
	var front := Vector3(0, 0, 1)
	for wx in [-0.32, -0.1, 0.12, 0.32]:
		window(fr, Vector3(wx, 0.27, 0.25), front, Vector2(0.09, 0.09), "")
	window(fr, Vector3(-0.32, 0.1, 0.25), front, Vector2(0.09, 0.09), "")
	window(fr, Vector3(0.32, 0.1, 0.25), front, Vector2(0.09, 0.09), "")
	# The porch, slate-roofed, and the door in it.
	box(Vector3(0.16, 0.18, 0.12), fr * Vector3(0.0, 0.09, 0.31), WHITEWASH, 0.15)
	box(Vector3(0.19, 0.02, 0.15), fr * Vector3(0.0, 0.19, 0.31), SLATE_ROOF, 0.15)
	box(Vector3(0.08, 0.13, 0.01), fr * Vector3(0.0, 0.065, 0.373), "2F6A5C", 0.15, false)
	for cx in [-0.43, 0.43]:
		cyl(0.035, 0.14, fr * Vector3(cx, 0.68, 0), WHITEWASH, 10)
		cyl(0.028, 0.03, fr * Vector3(cx, 0.76, 0), "8E877B", 8)
	var barn := gable(BARN, 1.0, 0.48, 0.36, 0.24, -0.1, "A39B8B", SLATE_ROOF)
	box(Vector3(0.26, 0.26, 0.012), barn * Vector3(0.0, 0.13, 0.245), "5A4430", -0.1, false)
	for vx in [-0.36, -0.22, 0.22, 0.36]:
		box(Vector3(0.025, 0.05, 0.012), barn * Vector3(vx, 0.26, 0.245), "2E2A28", -0.1, false)
	# The track from the gate up to the yard.
	var prev := g(3.55, -0.75)
	for k in range(1, 9):
		var t := float(k) / 8.0
		var p := g(lerpf(3.55, 5.1, t), lerpf(-0.75, -4.15, t) + 0.25 * sin(t * PI))
		var d := p - prev
		m._box(Vector3(d.length() + 0.02, 0.006, 0.13), Transform3D(Basis(Vector3.UP, -atan2(d.z, d.x)), (p + prev) / 2.0 + Vector3(0, 0.004, 0)), "B9A986", false)
		prev = p
	# Washing on a line, a dog in the yard.
	var l0 := fr * Vector3(-0.6, 0.0, 0.55)
	var l1 := fr * Vector3(-0.05, 0.0, 0.85)
	for q in [l0, l1]:
		cyl(0.008, 0.26, q + Vector3(0, 0.13, 0), "8B6A48", 4)
	beam(l0 + Vector3(0, 0.24, 0), l1 + Vector3(0, 0.24, 0), 0.003, "E8E8E8", 4)
	for k in 4:
		var q: Vector3 = l0.lerp(l1, 0.2 + k * 0.18) + Vector3(0, 0.2, 0)
		box(Vector3(0.06, 0.07, 0.006), q, ["F2F0E8", "6FA8DC", "E2C46A", "D86C5C"][k], 0.6, false)
	var dog := g(5.1, -3.95)
	sph(Vector3(0.11, 0.06, 0.05), dog + Vector3(0, 0.07, 0), "2B2B2B", 8, Basis(Vector3.UP, 0.4))
	sph(Vector3.ONE * 0.045, dog + Vector3(0.06, 0.11, -0.03), "F2F0E8", 8)


## A campsite on the meadow's edge by the river: tents, a camper van, a fire.
func _campsite() -> void:
	var tents := [[CAMP.x - 0.35, CAMP.y + 0.2, 0.4, "E9A23A"], [CAMP.x + 0.2, CAMP.y - 0.15, -0.3, "3F8A5A"],
		[CAMP.x - 0.1, CAMP.y - 0.45, 0.9, "3D6FB0"]]
	for t in tents:
		var p := g(t[0], t[1])
		var hw := 0.11
		var pts := [Vector2(-hw, 0), Vector2(hw, 0), Vector2(0, 0.13)]
		prism(pts, 0.24, Transform3D(Basis(Vector3.UP, t[2]), p), t[3])
		prism([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0, 0.08)], 0.004, Transform3D(Basis(Vector3.UP, t[2]), p + Basis(Vector3.UP, t[2]) * Vector3(0, 0, 0.121)), "2E2A28", false)
	# The camper van.
	var vp := g(CAMP.x + 0.45, CAMP.y + 0.35)
	var vr := Basis(Vector3.UP, -0.5)
	m._box(Vector3(0.3, 0.13, 0.14), Transform3D(vr, vp + vr * Vector3(0, 0.11, 0)), "F2F0E8")
	m._box(Vector3(0.3, 0.06, 0.142), Transform3D(vr, vp + vr * Vector3(0, 0.07, 0)), "6FB7C8")
	m._box(Vector3(0.012, 0.05, 0.11), Transform3D(vr, vp + vr * Vector3(0.151, 0.14, 0)), "2E3338", false)
	for wx in [-0.1, 0.1]:
		for wz in [-0.07, 0.07]:
			cyl(0.03, 0.02, vp + vr * Vector3(wx, 0.03, wz), "2E2A28", 10, -1.0, vr * Basis(Vector3.RIGHT, PI / 2.0))
	# A camp fire with logs round it, a pair of campers.
	var fp := g(CAMP.x - 0.05, CAMP.y + 0.05)
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		beam(fp + Vector3(cos(a) * 0.05, 0.01, sin(a) * 0.05), fp + Vector3(-cos(a) * 0.01, 0.03, -sin(a) * 0.01), 0.008, "6B4A30", 4)
	sph(Vector3(0.03, 0.05, 0.03), fp + Vector3(0, 0.04, 0), "F2A33A", 6)
	for k in 3:
		sph(Vector3.ONE * (0.04 + k * 0.02), fp + Vector3(0.02 * k, 0.12 + k * 0.09, -0.01 * k), "E4E6E8", 6)
	folk(g(CAMP.x + 0.12, CAMP.y + 0.12), -2.0, "C8302A", "3A3F44", {hat = "wool", hat_col = "3A4A6E"})
	folk(g(CAMP.x - 0.2, CAMP.y - 0.02), 1.2, "F2C94C", "2E3338", {pose = "carry"})


# ---------------------------------------------------------------- placement

func _near_bridge() -> void:
	bush(g(1.95, -1.0), 0.8)
	flowers(g(2.25, -1.05), 0.9)
	rock(g(1.9, 0.95), 0.8)
	flowers(g(2.1, 1.2), 1.0)
	_rowan_f(g(2.6, -1.4), 1.0)
	_beech(g(2.75, 1.35), 0.95)
	tree(g(3.6, -1.15), 0.95)
	rock(g(2.2, 1.75), 0.7)
	bush(g(1.95, 1.5), 0.6)
	rock(g(-1.8, 2.0), 0.8)
	for q in [[-2.75, 1.25, 0.95], [-3.05, 1.6, 1.1], [-3.4, 1.15, 1.0], [-2.6, 1.75, 0.7]]:
		bush(g(q[0], q[1]) - Vector3(0, 0.02, 0), q[2])
	_rowan_f(g(-3.15, 1.05), 1.1)
	flowers(g(2.4, 1.35), 0.9)
	bush(g(2.7, 1.1), 0.8)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	# The crag's face and foot, the climbers' ground.
	if xs < -1.3 and xs > _face_x() - 0.6 and z > -2.4 and z < 1.6:
		return true
	if _mown(xs, z):
		return true
	for zone in F_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for s in HERDWICKS:
		if p.distance_to(Vector2(s[0], s[1])) < 0.3:
			return true
	# The farm track.
	if xs > 3.3 and xs < 5.3 and z > -4.3 and z < -0.6 and absf(z - lerpf(-0.75, -4.15, (xs - 3.55) / 1.55)) < 0.35:
		return true
	return false


func _scatter() -> void:
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 4000:
		tries += 1
		var side := -1.0 if rng.randf() < 0.55 else 1.0
		var xs := side * rng.randf_range(1.8, 8.8)
		var z := rng.randf_range(-16.0, 4.8)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.01, 0)
		var s := rng.randf_range(0.8, 1.2)
		var k := rng.randf()
		if side < 0.0:
			# The fell: pines, rowans, bracken-brown bushes, rocks.
			if k < 0.25:
				_scots(p, s)
			elif k < 0.4:
				_rowan_f(p, s)
			elif k < 0.55:
				birch(p, s)
			elif k < 0.8:
				boulder(p, s * 0.2, ["9EA2A0", "B0B3AE", "8F9390"][rng.randi() % 3])
			else:
				bush(p, s * 0.8)
		else:
			# The meadow side: hedgerow trees along the river, flowers.
			if k < 0.3 and absf(_rx(xs, z)) < half + 1.6:
				tree(p, s)
			elif k < 0.42:
				_beech(p, s)
			elif k < 0.75:
				flowers(p, s * 0.8)
			else:
				bush(p, s * 0.8)
		placed += 1
