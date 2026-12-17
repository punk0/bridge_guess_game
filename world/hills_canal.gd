## Barge channel, the sixth place: a canal town in high summer. The road
## crosses a navigation cut through red sandstone; a working barge comes down
## the channel and passes under the bridge while a card runs a test (LevelView
## "glide"), which is why nothing may hang below the middle of the span. A
## towpath runs along the foot of the right bank, with narrowboats moored to
## it, a horse and its boy, a cyclist and an angler; a lock with black and
## white balance beams upstream. On the left bank a red-brick warehouse on a
## cobbled wharf with a crane, and the tall chimney of an old mill; on the
## right, a canal pub with hanging baskets, a brick terrace and the
## lock-keeper's white cottage. Hedged fields of wheat and hay behind.
## Bright midsummer light (the scenario's `light`).
## Built on hills_mill.gd's helpers.
extends "res://world/hills_mill.gd"

const C_GRASS_A := Color("82C24E")
const C_GRASS_B := Color("6CAE40")
const C_MEADOW := Color("A8D060")
const SAND := Color("C4744F")             # red sandstone
const SAND_DARK := Color("A95E44")
const SAND_PALE := Color("D69472")
const BRICK := ["A9503A", "B35A42", "9C4834", "B8624A"]
const BRICK_DARK := "7E3A2C"
const COBBLE := Color("A39C90")
const CANAL := Color("4A9488")
const C_FIELDS := ["", "E3C866", "8CC453", "D8CF86", "", "B6CF6A", "D6D48C", "9ACB5C", "E8D070"]
const HAY_FIELD := "D6D48C"
const BOATS := [["2F5D45", "B5302A", "E8D59A"], ["23395E", "D9A440", "EFE6CF"], ["7A2E2E", "2F5D45", "E8DCC0"],
	["2E6B78", "C8302A", "F2E8CC"]]

const WAREHOUSE := Vector2(-2.95, -3.0)
const WHARF := Rect2(-2.6, -4.2, 0.8, 3.0)      # the cobbled wharf, x and z
const CHIMNEY := Vector2(-4.7, -5.6)
const PUB := Vector2(3.05, -1.85)
const LOCK_Z := -4.75
const LOCK_COTTAGE := Vector2(2.8, -5.55)
const TOWPATH_W := 0.3
const BARGE_X := -0.32                          # the moving barge's line
const BARGE_Z := -2.75                          # where it waits, behind the bridge
## Places scenery keeps out of: [x, z, radius].
const C_ZONES := [
	[-2.95, -3.0, 1.0],              # the warehouse
	[-2.2, -2.6, 0.75], [-2.2, -1.6, 0.4],    # the wharf
	[-4.7, -5.6, 0.45],              # the chimney
	[3.05, -1.85, 0.6], [3.15, -1.2, 0.35],   # the pub and its tables
	[3.55, -3.15, 0.42], [4.15, -3.4, 0.42], [4.75, -3.65, 0.42], [5.35, -3.9, 0.42],   # the terrace
	[2.8, -5.55, 0.55],              # the lock cottage
]
const C_COWS := [[-5.4, -2.3, 0.4, 0], [-6.1, -2.8, 2.3, 1], [-5.0, -1.75, 4.1, 0], [-6.6, -1.9, 1.2, 0]]




func build() -> void:
	m.flat_shapes = true
	rng.seed = 61
	noise.seed = 37
	noise.frequency = 0.25
	fence_rails = false
	near_z = 7.8
	signpost_labels = ["Wharf Street", "Lock 14"]
	keep_out = C_ZONES
	rock_cols = ["CE8E70", "BC7A5E", "DCA586", "C4957C"]
	# Still water: more light than foam.
	_rich_start(61, [], 130, 16, ["6FB0A4", "8CC4B8", "5FA397", "A9D4CA"])
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_walls()
	_towpath()
	_lock()
	_warehouse()
	_wharf()
	_chimney()
	_c_pub()
	_c_terrace()
	_lock_cottage()
	_moored()
	_barge()
	_hedges()
	_bales()
	_c_cows()
	_willows()
	_near_bridge()
	_scatter()
	_foreground()
	_towpath_life()
	_c_shore()
	_ledges()
	_clouds()
	_outcrops()
	_edge_stones(-4.5, 6.8, 0.1, 0.22, 0.3, [-1.0])
	_far_wood(-9.0, 9.0, -17.0, -11.5, 60, ["A9CF8C", "B7D898", "9CC484", "C2DDA4"])
	_cover_r(380, -8.5, 3.4)
	_cover_r(180, 0.5, 5.6, 0.75, 1.15)
	grow()


func _may_cover(x: float, z: float) -> bool:
	return super(x, z) and not WHARF.grow(0.1).has_point(Vector2(x, z))


## Smooth behind the towpath and at the lock; broken rock elsewhere.
func _rock_depth(side: float, p: Vector3) -> float:
	if p.z < LOCK_Z + 0.5:
		return 0.03
	return 0.05 if side > 0.0 and p.y < water_y + 0.25 else 0.1


## Canal water: greener and stiller than a river; it reaches as far toward
## the camera as the ground.
func water_args() -> Array:
	var a := super.water_args()
	var far: float = a[1].z - a[0].z / 2.0
	a[0].z = near_z + 0.1 - far
	a[1].z = (near_z + 0.1 + far) / 2.0
	a[2] = CANAL
	return a


# ---------------------------------------------------------------- ground

## Lush summer grass, hedged fields of wheat and hay behind, the cobbled
## wharf by the warehouse.
func _colour(xs: float, z: float) -> Color:
	var wx := xs
	xs = _rx(xs, z)
	var n2 := noise.get_noise_2d(xs * 1.6 + 50.0, z * 1.6)
	var n3 := noise.get_noise_2d(xs * 0.9 - 80.0, z * 0.9)
	var g := C_GRASS_A.lerp(C_GRASS_B, clampf(0.5 + n2 * 1.6, 0.0, 1.0))
	g = g.lerp(C_MEADOW, smoothstep(0.15, 0.4, n3))
	var back := _field_mask(xs, z)
	if back > 0.0 and not _in_town(wx, z):
		var f := _field(wx, z)
		if f != "":
			g = g.lerp(Color(f), back)
	if WHARF.has_point(Vector2(wx, z)) or Rect2(-3.55, -3.85, 1.2, 1.7).has_point(Vector2(wx, z)):
		var k := noise.get_noise_2d(wx * 9.0, z * 9.0)
		g = COBBLE.lerp(Color("8E887C"), clampf(0.5 + k, 0.0, 1.0))
	var a := across(xs, z) - half + 1.5
	var hill := 0.0
	if close_valley:
		hill = maxf(smoothstep(-0.7, 0.05, _closing(xs, z) - _h_open(xs, z)), smoothstep(-5.5, -7.5, z))
	if a < 1.4 and hill < 1.0:
		var bank := SAND_DARK.lerp(EARTH, smoothstep(1.06, 1.12, a))
		g = bank.lerp(g, maxf(smoothstep(1.12, 1.22, a), hill))
	return g


func _in_town(xs: float, z: float) -> bool:
	return (xs > 2.3 and xs < 6.0 and z > -4.6 and z < -1.1) or (xs < -2.1 and xs > -5.2 and z > -6.2 and z < -1.2)


## The cutting's walls: red sandstone in beds, darker and wet at the water,
## streaks of ivy and moss.
func _face_colour(mid: Vector3, n: Vector3) -> Color:
	var c := _colour(mid.x, mid.z)
	var face := smoothstep(0.78, 0.5, n.y)
	if face <= 0.0:
		return c
	var k := noise.get_noise_2d(mid.x * 2.5 + 11.0, mid.y * 4.0 + mid.z * 2.0)
	var bed := posmod(floori((mid.y + 0.3 * k) * 8.0), 3)
	var stone := [SAND, SAND_DARK, SAND_PALE][bed] as Color
	stone = stone.lerp(Color("C79A7E"), clampf(0.25 + k, 0.0, 0.4))
	var ivy := noise.get_noise_2d(mid.x * 3.0 - 40.0, mid.z * 1.4)
	if ivy > 0.3:
		stone = stone.lerp(Color("4E7A34"), smoothstep(0.3, 0.45, ivy) * smoothstep(water_y + 0.3, water_y + 0.7, mid.y) * 0.85)
	# Pale and half grown over behind the bridge, so a red one stands out.
	var off := smoothstep(-2.2, -4.2, mid.z)
	stone = stone.lerp(Color("CDA98C"), off * 0.6)
	stone = stone.lerp(Color("86AC60"), off * smoothstep(-0.12, 0.12, noise.get_noise_2d(mid.x * 2.0 + 5.0, mid.z * 2.0 + mid.y * 2.0)) * 0.75)
	var wet := smoothstep(water_y + 0.25, water_y + 0.04, mid.y)
	stone = stone.lerp(Color("8A6252"), wet * 0.7)
	return c.lerp(stone, face * 0.94)


## No built abutments: the bridge ends sit on the cutting's rock.
func _flush_abutments() -> void:
	pass


func _field_mask(xs: float, z: float) -> float:
	return smoothstep(-1.6, -2.4, z) * smoothstep(half + 0.9, half + 1.6, across(xs, z))


func _field(xs: float, z: float) -> String:
	var uv := _field_uv(xs, z)
	return C_FIELDS[_cell_hash(floori(uv.x), floori(uv.y)) % C_FIELDS.size()]


# ---------------------------------------------------------------- the canal

## The towpath along the foot of the right bank: gravel on a stone edge,
## just above the water, under the bridge and on toward the camera.
func _towpath() -> void:
	var z := LOCK_Z + 0.35
	var step := 0.22
	while z < near_z:
		var x0 := water_edge(1.0, z)
		var x1 := water_edge(1.0, z + step)
		var yaw := atan2(x1 - x0, step)
		var xi := (x0 + x1) / 2.0
		var y := water_y + 0.05
		box(Vector3(TOWPATH_W + 0.08, 0.1, step + 0.012), Vector3(xi - TOWPATH_W / 2.0 + 0.04, y - 0.04, z + step / 2.0), "8E8478", yaw)
		box(Vector3(TOWPATH_W - 0.05, 0.012, step + 0.012), Vector3(xi - TOWPATH_W / 2.0 + 0.04, y + 0.012, z + step / 2.0), "BBA57E", yaw, false)
		box(Vector3(0.06, 0.03, step + 0.004), Vector3(xi - TOWPATH_W + 0.02, y + 0.02, z + step / 2.0), "D4CCBC", yaw)
		z += step
	# Mooring rings and bollards along it.
	for bz in [-3.9, -2.8, 1.6, 2.6, 3.6, 4.6]:
		var bx := water_edge(1.0, bz) - TOWPATH_W + 0.05
		cyl(0.025, 0.06, Vector3(bx, water_y + 0.08, bz), "2B2B2B", 8)
		cyl(0.032, 0.012, Vector3(bx, water_y + 0.115, bz), "2B2B2B", 8)


## A lock upstream, its lower gates open for the barge that has just come
## out: the white-tipped black balance beams lie along the stone lock sides
## (the leaves are back in their recesses); paddle gear, white coping, the
## lock's number. Gates across the channel showed in the cards as a dark band
## just under the deck, and open leaves end-on as dark posts under the bridge
## ends: both looked like pieces below the deck, which this place forbids.
func _lock() -> void:
	var heel := LOCK_Z
	for side in [-1.0, 1.0]:
		# The stone lock side at the water, white coping on its edge.
		var z := LOCK_Z - 1.7
		var step := 0.22
		while z < LOCK_Z + 0.95:
			var x0 := water_edge(side, z)
			var x1 := water_edge(side, z + step)
			var yaw := atan2(x1 - x0, step)
			var x := (x0 + x1) / 2.0
			box(Vector3(0.36, 0.1, step + 0.012), Vector3(x - side * 0.08, water_y + 0.04, z + step / 2.0), "8E8478", yaw)
			box(Vector3(0.05, 0.02, step + 0.004), Vector3(x - side * 0.25, water_y + 0.1, z + step / 2.0), "F2EFE6", yaw, false)
			z += step
		var wx: float = water_edge(side, heel)
		# Its balance beam along the lock side, downstream of the heel.
		var by := water_y + 0.2
		beam(Vector3(wx - side * 0.15, by, heel - 0.05), Vector3(wx - side * 0.15, by, heel + 0.75), 0.03, "1E1E1E", 6)
		beam(Vector3(wx - side * 0.15, by, heel + 0.62), Vector3(wx - side * 0.15, by, heel + 0.76), 0.031, "F4F1E8", 6)
		box(Vector3(0.04, 0.1, 0.04), Vector3(wx - side * 0.15, water_y + 0.13, heel + 0.15), "3A3A3A")
		# Paddle gear: a white post with a black spindle.
		var pz := heel - 1.25
		box(Vector3(0.05, 0.12, 0.05), Vector3(wx - side * 0.12, water_y + 0.15, pz), "F4F1E8")
		cyl(0.009, 0.06, Vector3(wx - side * 0.12, water_y + 0.24, pz), "1E1E1E", 6)
	label("LOCK 14", Vector3(water_edge(1.0, LOCK_Z + 0.55) - 0.05, water_y + 0.3, LOCK_Z + 0.55), Vector3(-1, 0, 0.5), 30, Color("F4F1E8"))
	box(Vector3(0.012, 0.09, 0.22), Vector3(water_edge(1.0, LOCK_Z + 0.55) - 0.04, water_y + 0.3, LOCK_Z + 0.55), "1E2326", -0.46, false)


## Narrowboats moored along the towpath: long and slim, bright paintwork,
## a cabin with portholes, pots of flowers and a bicycle on the roof.
func _moored() -> void:
	var spots := [[-3.3, 0], [2.15, 1], [3.95, 3]]
	for s in spots:
		var z: float = s[0]
		var x := water_edge(1.0, z) - TOWPATH_W - 0.12
		_narrowboat(Vector3(x, water_y, z), BOATS[s[1]], s[1] % 2 == 0)


func _narrowboat(p: Vector3, col: Array, bike: bool) -> void:
	var l := 1.45
	var w := 0.19
	box(Vector3(w, 0.07, l), p + Vector3(0, 0.02, 0), "1E1E1E")
	sph(Vector3(w, 0.07, 0.3), p + Vector3(0, 0.02, l / 2.0), "1E1E1E", 8)
	box(Vector3(w + 0.004, 0.018, l), p + Vector3(0, 0.06, 0), col[1], 0.0, false)
	# The cabin.
	var cl := l * 0.72
	var cz := p.z - l * 0.08
	box(Vector3(w - 0.02, 0.09, cl), Vector3(p.x, p.y + 0.11, cz), col[0])
	box(Vector3(w, 0.014, cl + 0.02), Vector3(p.x, p.y + 0.162, cz), col[2])
	for k in 6:
		var pz := cz - cl / 2.0 + (k + 0.5) * cl / 6.0
		for sx in [-1.0, 1.0]:
			cyl(0.017, 0.006, Vector3(p.x + sx * (w / 2.0 - 0.008), p.y + 0.11, pz), "E2C46A", 8, -1.0, Basis(Vector3.BACK, PI / 2.0))
	# A chimney, plant pots and a bicycle on the roof; a red and white tiller.
	cyl(0.012, 0.07, Vector3(p.x, p.y + 0.2, cz + cl * 0.3), "1E1E1E", 6)
	for k in 3:
		var pz := cz - cl * 0.25 + k * 0.1
		cyl(0.02, 0.025, Vector3(p.x, p.y + 0.18, pz), "B5653F", 6)
		sph(Vector3.ONE * 0.04, Vector3(p.x, p.y + 0.205, pz), ["E04A6A", "F2D24A", "D94A2A"][k], 6)
	if bike:
		var bz := cz + 0.05
		for wz in [-0.06, 0.06]:
			cyl(0.035, 0.006, Vector3(p.x, p.y + 0.205, bz + wz), "2B2B2B", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		beam(Vector3(p.x, p.y + 0.205, bz - 0.06), Vector3(p.x, p.y + 0.235, bz + 0.02), 0.004, "C8302A", 4)
		beam(Vector3(p.x, p.y + 0.235, bz + 0.02), Vector3(p.x, p.y + 0.205, bz + 0.06), 0.004, "C8302A", 4)
	beam(Vector3(p.x, p.y + 0.08, p.z - l / 2.0), Vector3(p.x, p.y + 0.14, p.z - l / 2.0 - 0.12), 0.006, "F4F1E8", 4)


## The working barge that comes down the channel: a black hull with red and
## green bands, a hold under green sheets, a cream wheelhouse at the stern
## with its chimney smoking, the skipper at the wheel and a dog on the
## sheets. It waits behind the bridge; while a test runs it glides toward the
## camera and passes under the span (LevelView "glide").
func _barge() -> void:
	var before: int = m.get_child_count()
	var p := Vector3(0, water_y, 0)
	var l := 1.9
	var w := 0.42
	# Hull, bow (toward +z) and stern.
	box(Vector3(w, 0.13, l - 0.3), p + Vector3(0, 0.025, -0.1), "26262A")
	sph(Vector3(w, 0.13, 0.62), p + Vector3(0, 0.025, l / 2.0 - 0.3), "26262A", 10)
	sph(Vector3(w, 0.13, 0.3), p + Vector3(0, 0.025, -l / 2.0 + 0.05), "26262A", 10)
	box(Vector3(w + 0.006, 0.022, l - 0.3), p + Vector3(0, 0.08, -0.1), "B5302A", 0.0, false)
	box(Vector3(w + 0.008, 0.012, l - 0.3), p + Vector3(0, 0.055, -0.1), "2F6A45", 0.0, false)
	# The hold, sheeted over in a long ridge.
	var hz := 0.12
	var hl := 0.95
	box(Vector3(w - 0.06, 0.06, hl), p + Vector3(0, 0.11, hz), "3A3A3A")
	for sgn in [-1.0, 1.0]:
		var rb := Basis(Vector3.BACK, -sgn * 0.55)
		m._box(Vector3(0.21, 0.02, hl), Transform3D(rb, p + Vector3(sgn * 0.085, 0.17, hz)), "3F6B4A")
	box(Vector3(0.03, 0.03, hl + 0.02), p + Vector3(0, 0.225, hz), "355C40")
	# The wheelhouse at the stern.
	var wz := -0.62
	box(Vector3(0.3, 0.17, 0.3), p + Vector3(0, 0.175, wz), "EFE6CF")
	box(Vector3(0.34, 0.025, 0.34), p + Vector3(0, 0.27, wz), "8E2A22")
	for sx in [-1.0, 1.0]:
		box(Vector3(0.006, 0.06, 0.2), p + Vector3(sx * 0.152, 0.2, wz), "3E5566", 0.0, false)
	box(Vector3(0.24, 0.06, 0.006), p + Vector3(0, 0.2, wz + 0.152), "3E5566", 0.0, false)
	label("ELSIE MAY", p + Vector3(w / 2.0 + 0.004, 0.06, 0.25), Vector3(1, 0, 0), 26, Color("E8D59A"))
	cyl(0.018, 0.1, p + Vector3(0.09, 0.33, wz - 0.06), "1E1E1E", 8)
	cyl(0.021, 0.015, p + Vector3(0.09, 0.37, wz - 0.06), "C9A24A", 8)
	for k in 3:
		var t := float(k)
		var s := 0.03 + 0.014 * t
		sph(Vector3(s, s * 0.8, s), p + Vector3(0.09 + 0.01 * t, 0.42 + 0.05 * t, wz - 0.1 - 0.05 * t), ["CFD2D6", "DADDE0", "E4E6E8"][k], 6)
	# A life ring, the skipper, the dog, and a flag at the stern.
	cyl(0.04, 0.012, p + Vector3(-0.155, 0.19, wz), "E8E4DA", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	cyl(0.041, 0.006, p + Vector3(-0.159, 0.19, wz), "C8302A", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	var sk := p + Vector3(0.0, 0.09, wz - 0.2)
	cyl(0.025, 0.1, sk + Vector3(0, 0.05, 0), "2A3F6E", 8)
	sph(Vector3.ONE * 0.035, sk + Vector3(0, 0.12, 0), "E0B08A", 8)
	cyl(0.03, 0.01, sk + Vector3(0, 0.14, 0), "2B2B2B", 8)
	var dg := p + Vector3(0.05, 0.235, hz + 0.25)
	sph(Vector3(0.025, 0.028, 0.06), dg, "2B2622", 8)
	sph(Vector3.ONE * 0.026, dg + Vector3(0, 0.025, 0.04), "F2EEE6", 6)
	beam(p + Vector3(0, 0.09, -l / 2.0 + 0.02), p + Vector3(0, 0.3, -l / 2.0 - 0.02), 0.004, "6E5236", 4)
	box(Vector3(0.004, 0.06, 0.09), p + Vector3(0, 0.27, -l / 2.0 - 0.06), "C8302A", 0.0, false)
	# Foam at the bow and a wake behind.
	for k in 6:
		var a := (k - 2.5) * 0.4
		_bit(Vector3(0.08, 0.02, 0.05), p + Vector3(sin(a) * w * 0.55, 0.0, l / 2.0 + 0.02 - absf(a) * 0.12), "F2FAFC")
	for sx in [-1.0, 1.0]:
		for k in 4:
			box(Vector3(0.02, 0.004, 0.22), p + Vector3(sx * (w / 2.0 + 0.04 + k * 0.05), 0.003, -l / 2.0 - 0.1 - k * 0.22),
				"D6EEF0", sx * 0.2, false)
	var node := Node3D.new()
	node.name = "Barge"
	node.position = Vector3(BARGE_X, 0, BARGE_Z)
	node.set_meta("glide", Vector4(0, 0, 0.32, 40.0))
	node.set_meta("glide_from", node.position)
	var parts: Array = m.get_children().slice(before)
	m.add_child(node)
	for nd: Node in parts:
		var n3 := nd as Node3D
		var xf := n3.transform
		m.remove_child(n3)
		node.add_child(n3)
		n3.transform = xf


# ---------------------------------------------------------------- left bank

## The canal company's warehouse: four storeys of red brick along the wharf,
## its gable to the bridge with loading doors one above another under a
## hoist, rows of small arched windows, the company's name painted on the
## side facing the water.
func _warehouse() -> void:
	var yaw := PI / 2.0
	var w := 1.5
	var d := 0.72
	var wh := 0.95
	var fr := gable(WAREHOUSE, w, d, wh, 0.26, yaw, BRICK[0], SLATE, BRICK_DARK)
	# The bands of darker brick between floors.
	for k in 3:
		box(Vector3(d + 0.012, 0.018, w + 0.012), fr * Vector3(0, 0.235 * (k + 1), 0), BRICK_DARK, 0.0, false)
	# Windows on the long side facing the water (the frame's -z side faces +x).
	var nrm := Vector3(0, 0, -1)
	for fl in 4:
		for k in 6:
			var wx := -w / 2.0 + (k + 0.5) * w / 6.0
			window(fr, Vector3(wx, 0.12 + fl * 0.235, -d / 2.0), nrm, Vector2(0.07, 0.1))
	# The gable end toward the bridge: loading doors and the hoist.
	var gn := Vector3(-1, 0, 0)
	for fl in 4:
		var y := 0.11 + fl * 0.235
		box(Vector3(0.014, 0.16, 0.14), fr * Vector3(-w / 2.0 - 0.006, y, 0), "2F5D45", yaw + PI / 2.0, false)
		box(Vector3(0.016, 0.02, 0.18), fr * Vector3(-w / 2.0 - 0.008, y + 0.09, 0), "CFC6B0", yaw + PI / 2.0, false)
		for sz in [-0.2, 0.2]:
			window(fr, Vector3(-w / 2.0, y + 0.02, sz), gn, Vector2(0.06, 0.09))
	var hb := fr * Vector3(-w / 2.0 - 0.14, wh + 0.12, 0)
	box(Vector3(0.3, 0.12, 0.16), fr * Vector3(-w / 2.0 - 0.06, wh + 0.12, 0), BRICK[1], yaw)
	box(Vector3(0.32, 0.03, 0.2), fr * Vector3(-w / 2.0 - 0.06, wh + 0.195, 0), SLATE, yaw)
	beam(hb, hb - Vector3(0, 0.5, 0), 0.004, "3A3A3A", 4)
	box(Vector3(0.1, 0.08, 0.1), hb - Vector3(0, 0.54, 0), "A07D58")
	# The painted name along the side over the water.
	box(Vector3(0.012, 0.09, 1.1), fr * Vector3(0, wh - 0.04, -d / 2.0 - 0.004), "EDE4CC", yaw + PI / 2.0, false)
	label("CANAL CARRYING Co.", fr * Vector3(0, wh - 0.04, -d / 2.0 - 0.012), fr.basis * nrm, 34, Color("5A2A22"))
	# Chimney stacks at the ends.
	for sx in [-1.0, 1.0]:
		box(Vector3(0.1, 0.24, 0.16), fr * Vector3(sx * (w / 2.0 - 0.1), wh + 0.25, 0.12), BRICK[2], yaw)


## The wharf by the warehouse: a crane on the cutting's edge, crates, sacks
## and barrels, iron bollards, a lamp; a black iron railing along the edge.
func _wharf() -> void:
	var cp := g(-2.05, -2.15)
	cyl(0.04, 0.6, cp + Vector3(0, 0.3, 0), "2B2B2B", 8)
	cyl(0.07, 0.05, cp + Vector3(0, 0.025, 0), "3A3A3A", 8)
	var jt := cp + Vector3(0, 0.58, 0)
	var tip := cp + Vector3(0.62, 0.5, 0.05)
	beam(cp + Vector3(0, 0.2, 0), tip, 0.022, "2B2B2B", 6)
	beam(jt, tip, 0.01, "2B2B2B", 6)
	beam(tip, tip - Vector3(0, 0.35, 0), 0.003, "3A3A3A", 4)
	box(Vector3(0.03, 0.04, 0.012), tip - Vector3(0, 0.37, 0), "1E1E1E")
	box(Vector3(0.06, 0.05, 0.08), cp + Vector3(-0.07, 0.35, 0), "3F6B4A")
	for c in [[-2.3, -1.65, 0.11, "A07D58"], [-2.42, -1.62, 0.09, "8B6A48"], [-2.36, -1.75, 0.08, "B08A5E"],
			[-2.15, -3.65, 0.1, "A07D58"], [-2.25, -3.8, 0.1, "8B6A48"]]:
		var p := g(c[0], c[1])
		box(Vector3.ONE * c[2], p + Vector3(0, c[2] / 2.0, 0), c[3], rng.randf_range(-0.3, 0.3))
	for b in [[-2.0, -3.1], [-2.08, -3.22], [-1.98, -2.9]]:
		var p := g(b[0], b[1])
		cyl(0.045, 0.11, p + Vector3(0, 0.055, 0), "6E5236", 10)
		cyl(0.047, 0.012, p + Vector3(0, 0.03, 0), "3A3A3A", 10)
		cyl(0.047, 0.012, p + Vector3(0, 0.085, 0), "3A3A3A", 10)
	for s in [[-2.45, -2.5], [-2.5, -2.62], [-2.42, -2.68]]:
		sph(Vector3(0.08, 0.06, 0.06), g(s[0], s[1]) + Vector3(0, 0.03, 0), "D9C9A0", 6)
	# Iron railing along the cutting's edge from the road to the wharf's end.
	var z := -0.75
	while z > -4.3:
		var x := -edge(-1.0, z) - 0.06
		var p := g(x, z)
		if absf(z + 2.15) > 0.12:
			cyl(0.008, 0.13, p + Vector3(0, 0.065, 0), "1E1E1E", 4)
			var x2 := -edge(-1.0, z - 0.16) - 0.06
			beam(p + Vector3(0, 0.12, 0), g(x2, z - 0.16) + Vector3(0, 0.12, 0), 0.006, "1E1E1E", 4)
		z -= 0.16
	_lamp(g(-2.05, -1.2))


## An old street lamp: a black post and a lantern.
func _lamp(p: Vector3) -> void:
	cyl(0.014, 0.42, p + Vector3(0, 0.21, 0), "1E2326", 6)
	cyl(0.03, 0.03, p + Vector3(0, 0.015, 0), "1E2326", 8)
	box(Vector3(0.05, 0.07, 0.05), p + Vector3(0, 0.46, 0), "F2E6B0")
	box(Vector3(0.07, 0.015, 0.07), p + Vector3(0, 0.5, 0), "1E2326")
	cyl(0.012, 0.03, p + Vector3(0, 0.52, 0), "1E2326", 6)


## The tall square chimney of an old mill, tapering, with a darker band and
## a cap, its mill long gone.
func _chimney() -> void:
	var p := g(CHIMNEY.x, CHIMNEY.y)
	var hgt := 2.1
	box(Vector3(0.34, 0.3, 0.34), p + Vector3(0, 0.1, 0), BRICK[3])
	var n := 7
	for k in n:
		var t := float(k) / n
		var s := lerpf(0.26, 0.17, t)
		var y := 0.25 + (k + 0.5) * hgt / n
		box(Vector3(s, hgt / n + 0.002, s), p + Vector3(0, y, 0), BRICK[k % 4])
	box(Vector3(0.2, 0.05, 0.2), p + Vector3(0, 0.25 + hgt * 0.72, 0), BRICK_DARK)
	box(Vector3(0.22, 0.06, 0.22), p + Vector3(0, 0.25 + hgt + 0.02, 0), BRICK_DARK)


# ---------------------------------------------------------------- right bank

## The canal pub: red brick, white window frames, hanging baskets of flowers,
## its name over the door, tables with sunshades on the terrace by the
## cutting's edge.
func _c_pub() -> void:
	var yaw := 0.05
	var fr := gable(PUB, 0.95, 0.52, 0.44, 0.26, yaw, BRICK[1], SLATE, BRICK_DARK)
	for wx in [-0.32, -0.1, 0.26]:
		window(fr, Vector3(wx, 0.3, 0.265), Vector3(0, 0, 1), Vector2(0.09, 0.09))
	window(fr, Vector3(-0.32, 0.11, 0.265), Vector3(0, 0, 1), Vector2(0.11, 0.09))
	window(fr, Vector3(-0.1, 0.11, 0.265), Vector3(0, 0, 1), Vector2(0.11, 0.09))
	box(Vector3(0.1, 0.19, 0.014), fr * Vector3(0.1, 0.095, 0.266), "2A3F2E", yaw, false)
	box(Vector3(0.56, 0.055, 0.012), fr * Vector3(-0.12, 0.395, 0.268), "1E2B3A", yaw, false)
	label("THE NAVIGATION", fr * Vector3(-0.12, 0.395, 0.276), fr.basis.z, 22, Color("E8D59A"))
	for hx in [-0.42, 0.0, 0.33]:
		var hb := fr * Vector3(hx, 0.22, 0.31)
		beam(fr * Vector3(hx, 0.3, 0.27), hb + Vector3(0, 0.03, 0), 0.003, "1E1E1E", 4)
		sph(Vector3(0.08, 0.06, 0.08), hb, "4E8A34", 8)
		for k in 5:
			var a := TAU * k / 5.0
			sph(Vector3.ONE * 0.03, hb + Vector3(cos(a) * 0.035, -0.01 + 0.02 * (k % 2), sin(a) * 0.035), ["E04A6A", "F2D24A", "9A5AC8", "F4F1E8", "E87A2A"][k], 6)
	for k in 2:
		var ch := fr * Vector3(-0.45 + k * 0.9, 0.62, 0.0)
		box(Vector3(0.08, 0.2, 0.12), ch, BRICK_DARK, yaw)
	_smoke(fr * Vector3(-0.45, 0.74, 0.0))
	# The terrace: tables with sunshades, by the edge.
	for t in [[PUB.x - 0.6, PUB.y + 0.6, "C8302A"], [PUB.x - 0.85, PUB.y + 0.05, "2F6A45"], [PUB.x + 0.05, PUB.y + 0.62, "E8D59A"]]:
		var tp := g(t[0], t[1])
		box(Vector3(0.18, 0.016, 0.1), tp + Vector3(0, 0.07, 0), "8B6A48")
		for sz in [-1.0, 1.0]:
			box(Vector3(0.18, 0.012, 0.035), tp + Vector3(0, 0.045, sz * 0.08), "8B6A48")
		cyl(0.005, 0.2, tp + Vector3(0, 0.15, 0), "F4F1E8", 4)
		cyl(0.13, 0.05, tp + Vector3(0, 0.25, 0), t[2], 8, 0.0)
	# The sign on a post.
	var sp := g(PUB.x - 0.6, PUB.y + 0.75)
	box(Vector3(0.025, 0.5, 0.025), sp + Vector3(0, 0.25, 0), "1E2B3A")
	box(Vector3(0.2, 0.015, 0.015), sp + Vector3(0.09, 0.48, 0), "1E2B3A")
	box(Vector3(0.14, 0.17, 0.012), sp + Vector3(0.12, 0.37, 0), "1E2B3A")
	box(Vector3(0.11, 0.13, 0.014), sp + Vector3(0.12, 0.37, 0), "3F7A9A", 0.0, false)


## A terrace of red-brick houses stepping up the hill behind the pub.
func _c_terrace() -> void:
	var doors := ["2F5D45", "8E2A22", "23395E", "F2F0E8"]
	var spots := [[3.55, -3.15], [4.15, -3.4], [4.75, -3.65], [5.35, -3.9]]
	for i in spots.size():
		var at := Vector2(spots[i][0], spots[i][1])
		var yaw := 0.4
		var fr := gable(at, 0.6, 0.46, 0.42, 0.22, yaw, BRICK[i % BRICK.size()], SLATE, BRICK_DARK)
		window(fr, Vector3(-0.15, 0.29, 0.235), Vector3(0, 0, 1), Vector2(0.09, 0.1))
		window(fr, Vector3(0.15, 0.29, 0.235), Vector3(0, 0, 1), Vector2(0.09, 0.1))
		window(fr, Vector3(-0.15, 0.11, 0.235), Vector3(0, 0, 1), Vector2(0.11, 0.1))
		box(Vector3(0.09, 0.18, 0.014), fr * Vector3(0.14, 0.09, 0.236), doors[i], yaw, false)
		box(Vector3(0.12, 0.02, 0.02), fr * Vector3(0.14, 0.19, 0.24), "E8E2D2", yaw, false)
		var ch := fr * Vector3(-0.28, 0.62, 0.0)
		box(Vector3(0.07, 0.18, 0.12), ch, BRICK_DARK, yaw)
		for k in 2:
			cyl(0.012, 0.04, ch + Vector3(0, 0.1, (k - 0.5) * 0.05), "B5653F", 6)
		if i == 1:
			_smoke(ch + Vector3(0, 0.13, 0))
	tree(g(5.9, -3.0), 0.95)
	_beech(g(3.2, -4.3), 0.9)


## The lock-keeper's cottage by the lock: whitewashed, a slate roof, a
## bench and a garden.
func _lock_cottage() -> void:
	_cottage(LOCK_COTTAGE, -0.2, "F4F1E8", SLATE, "23395E")


## The same chimney smoke as the Dales: puffs rising and leaning away.
func _smoke(at: Vector3) -> void:
	for k in 4:
		var t := float(k)
		var s := 0.03 + 0.016 * t
		sph(Vector3(s, s * 0.8, s), at + Vector3(0.035 * t + 0.01 * t * t, 0.055 * t + 0.03, -0.015 * t),
			["D5D8DC", "DDE0E3", "E3E5E8", "E8EAEC"][k], 6)


# ---------------------------------------------------------------- country

## Round bales on the hay fields that have been cut.
func _bales() -> void:
	for k in 60:
		var xs := rng.randf_range(-8.0, 8.0)
		var z := rng.randf_range(-9.0, -2.4)
		if _blocked(xs, z) or _field_mask(_rx(xs, z), z) < 0.95 or _field(xs, z) != HAY_FIELD:
			continue
		var p := g(xs, z)
		cyl(0.075, 0.1, p + Vector3(0, 0.07, 0), "D9C27A", 10, -1.0, Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.BACK, PI / 2.0))


func _c_cows() -> void:
	for c in C_COWS:
		_cow(g(c[0], c[1]) - Vector3(0, 0.01, 0), c[2], c[3] == 1)


## A weeping willow: a stout trunk and drooping curtains of pale leaves.
func willow(p: Vector3, s: float) -> void:
	_big.append(["_willow_r", p, s * 1.1])


func _willows() -> void:
	for wv in [[-2.2, -4.7, 1.0], [2.35, -4.55, 0.95], [-2.1, 1.9, 0.9], [2.4, 3.2, 1.0]]:
		willow(g(wv[0], wv[1]), wv[2])


func _near_bridge() -> void:
	tree(g(-2.6, -1.0), 0.8)
	bush(g(-2.3, 1.0), 0.85)
	bush(g(2.4, -0.98), 0.8)
	bush(g(2.7, 1.0), 0.75)
	flowers(g(2.55, 1.2), 0.8)
	flowers(g(-2.55, 1.25), 0.8)


func _blocked(xs: float, z: float) -> bool:
	var p := Vector2(xs, z)
	var d := _rx(xs, z)
	if absf(z) < 0.95 or absf(d) < edge(d, z) + 0.3:
		return true
	if WHARF.has_point(p):
		return true
	for zone in C_ZONES:
		if p.distance_to(Vector2(zone[0], zone[1])) < zone[2]:
			return true
	for c in C_COWS:
		if p.distance_to(Vector2(c[0], c[1])) < 0.3:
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
		if k < 0.32:
			tree(p, s)
		elif k < 0.4:
			poplar(p, s * 0.9)
		elif k < 0.46:
			_beech(p, s * 0.85)
		elif k < 0.68:
			bush(p, s)
		elif k < 0.8:
			boulder(p, s * 0.15, "C08C70")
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
			tree(p, rng.randf_range(0.8, 1.05))
		elif k < 0.6:
			bush(p, rng.randf_range(0.8, 1.2))
		elif k < 0.85:
			flowers(p, rng.randf_range(0.7, 1.0))
		else:
			boulder(p, rng.randf_range(0.1, 0.15), "C08C70")
		placed += 1


# ---------------------------------------------------------------- people

## On the towpath: a horse led by a man (the old way barges were towed), a
## cyclist, an angler on a stool, a couple walking a dog.
func _towpath_life() -> void:
	# The horse, facing upstream, and the man at its head.
	var hz := 2.9
	var hx := water_edge(1.0, hz) - TOWPATH_W / 2.0 + 0.04
	var hp := Vector3(hx, water_y + 0.065, hz)
	for k in 4:
		cyl(0.012, 0.11, hp + Vector3(-0.03 + 0.06 * (k % 2), 0.055, -0.08 + 0.16 * (k / 2)), "6B4A33", 5)
	sph(Vector3(0.09, 0.09, 0.24), hp + Vector3(0, 0.15, 0), "8B5A3A", 10)
	beam(hp + Vector3(0, 0.17, -0.1), hp + Vector3(0, 0.27, -0.17), 0.03, "8B5A3A", 6)
	sph(Vector3(0.05, 0.05, 0.11), hp + Vector3(0, 0.28, -0.22), "8B5A3A", 8)
	box(Vector3(0.02, 0.06, 0.1), hp + Vector3(0, 0.25, -0.12), "3A2A20", 0.0, false)
	box(Vector3(0.1, 0.03, 0.12), hp + Vector3(0, 0.2, 0.0), "2F5D45")
	folk(hp + Vector3(-0.08, 0.0, -0.32), PI, "E8E2D2", "4A3A2A", {pose = "walk", hat = "cap", hat_col = "3A3A3A"})
	# A cyclist going the other way.
	var cz := -1.9
	var cp := Vector3(water_edge(1.0, cz) - TOWPATH_W / 2.0 + 0.05, water_y + 0.065, cz)
	for wz in [-0.085, 0.085]:
		cyl(0.052, 0.007, cp + Vector3(0, 0.052, wz), "2B2B2B", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		cyl(0.034, 0.008, cp + Vector3(0, 0.052, wz), "C9CDD0", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	beam(cp + Vector3(0, 0.052, -0.085), cp + Vector3(0, 0.11, -0.02), 0.005, "2E6B78", 4)
	beam(cp + Vector3(0, 0.11, -0.02), cp + Vector3(0, 0.11, 0.06), 0.005, "2E6B78", 4)
	beam(cp + Vector3(0, 0.052, 0.085), cp + Vector3(0, 0.14, 0.066), 0.005, "2E6B78", 4)
	box(Vector3(0.08, 0.008, 0.008), cp + Vector3(0, 0.142, 0.066), "2B2B2B")
	folk(cp + Vector3(0, 0.13, -0.035), 0.0, "E8C24A", "3A4048", {pose = "cycle", hat = "wool", hat_col = "C8302A"})
	# An angler on a stool at the water, a keepnet beside.
	var az := 4.9
	var ap := Vector3(water_edge(1.0, az) - TOWPATH_W + 0.08, water_y + 0.065, az)
	cyl(0.03, 0.07, ap + Vector3(0, 0.035, 0), "3A3F44", 6)
	folk(ap + Vector3(0, 0.075, 0), -PI / 2.0, "4F6B3A", "3A3F44", {pose = "sit", hat = "brim", hat_col = "6E5A3A"})
	beam(ap + Vector3(-0.04, 0.09, 0), ap + Vector3(-0.55, 0.3, 0.12), 0.003, "3A3A3A", 4)
	beam(ap + Vector3(-0.55, 0.3, 0.12), Vector3(ap.x - 0.6, water_y, az + 0.13), 0.0015, "E8E8E2", 3)
	cyl(0.03, 0.12, Vector3(ap.x - 0.05, water_y + 0.02, az + 0.12), "3A4A3A", 8)
	# A couple by the lock.
	for pp in [[-3.62, 0.0, "2E6B78"], [-3.77, 0.05, "C8302A"]]:
		var pz: float = pp[0]
		folk(Vector3(water_edge(1.0, pz) - TOWPATH_W / 2.0 + pp[1], water_y + 0.065, pz), 0.3 - pp[1] * 12.0, pp[2], "3A4048", {hat_col = "8C5A34" if pp[1] > 0.0 else "2B2622"})


## Reeds and flag irises where the left bank meets the water, ducks, swans
## and their cygnets.
func _c_shore() -> void:
	var z := -5.0
	while z < near_z - 0.5:
		if absf(z) > 1.0 and rng.randf() < 0.45:
			var we := water_edge(-1.0, z)
			reeds(Vector3(we + rng.randf_range(0.0, 0.06), water_y - 0.02, z), rng.randf_range(0.7, 1.0))
			if rng.randf() < 0.4:
				sph(Vector3(0.03, 0.02, 0.03), Vector3(we + 0.06, water_y + 0.12, z + 0.03), "F2D24A", 6)
		z += rng.randf_range(0.35, 0.8)
	_swan(Vector3(0.75, water_y + 0.01, 2.4), 2.6, 1.0)
	for c in [[0.55, 2.7, 2.4], [0.68, 2.85, 2.9], [0.45, 2.55, 2.2]]:
		_cygnet(Vector3(c[0], water_y + 0.01, c[1]), c[2])
	for dk in [[-1.2, 3.4, 0.4, true], [-1.08, 3.55, 0.7, false], [1.0, -4.3, 3.0, true], [0.9, -4.1, 2.8, false]]:
		_duck(Vector3(dk[0], water_y + 0.008, dk[1]), dk[2], dk[3])


## A mallard: the drake with a green head, the duck all brown.
func _duck(p: Vector3, yaw: float, drake: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	var fwd := r * Vector3(1, 0, 0)
	sph(Vector3(0.09, 0.04, 0.05), p + Vector3(0, 0.015, 0), "8A7A66" if drake else "8E6E4E", 8, r)
	sph(Vector3.ONE * 0.032, p + fwd * 0.04 + Vector3(0, 0.05, 0), "2F6A45" if drake else "8E6E4E", 6)
	sph(Vector3(0.025, 0.008, 0.012), p + fwd * 0.062 + Vector3(0, 0.046, 0), "E2C46A", 6, r)


## Ivy, ferns and small bushes on ledges of the cutting's walls.
func _ledges() -> void:
	var placed := 0
	var tries := 0
	while placed < 30 and tries < 700:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(-5.5, near_z - 0.8)
		if absf(z) < 1.6 or (side > 0.0 and z > LOCK_Z - 0.2):
			continue
		var a := water_edge(side, z)
		var e: float = side * edge(side, z)
		var x := lerpf(a, e, rng.randf_range(0.2, 0.8))
		var p := g(x, z)
		if p.y < water_y + 0.15:
			continue
		var s := rng.randf_range(0.45, 0.75)
		if rng.randf() < 0.6:
			bush(p, s)
		else:
			# A trail of ivy hanging down the rock.
			for k in 4:
				var q := p + Vector3(0, -0.1 * k * s, rng.randf_range(-0.04, 0.04))
				q.x = _x_at(side, side * half + side * 0.6, 2.0, q.y, q.z)
				_big.append(["_heap", q, Vector3(0.07, 0.17, 0.19 - 0.03 * k) * s * 1.3, Color(["4E7E36", "5A8C40", "457231"][k % 3]), 9, 5])
		placed += 1
