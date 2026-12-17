## Lost city gorge, the Mountain jungle's last place and the longest bridge:
## sunrise over a city the forest has taken back. On the left the road comes
## through a gate with great stone faces, as at Angkor Thom (the scenario's
## `ruins`); on the right a tree hundreds of years old sits on a broken tower,
## its roots down the stones. Far below runs the river, under a waterfall;
## behind, stepped pyramids stand out of the morning mist. A tiger on a ledge,
## gibbons, bats on their way home, two explorers with a map.
extends "res://world/jungle_life.gd"

const CITY := ["BDB49C", "AEA58C", "CBC2AA", "A0987F"]
const PALE_BARK := ["D6C8AE", "C5B699", "E1D5BD"]
const MIST := Color("D3D8CE")


func build() -> void:
	facets()
	rng.seed = 309
	unseen_out()
	noise.seed = 117
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -10.5
	out_x = 9.6
	grass_a = Color("598C44")
	grass_b = Color("47783B")
	grass_c = Color("84A850")
	litter = Color("9C7C50")
	rock_a = Color("8E9088")
	rock_b = Color("797E78")
	wet_stone = Color("6E7262")
	zones = [[3.0, -1.15, 0.65], [4.2, -1.75, 0.75], [-4.35, -1.0, 0.5], [-5.2, -2.6, 1.1], [5.6, -3.2, 1.2], [-3.4, -1.1, 0.5]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_river()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0, 1.0], -6.4, 4.6, 0.22, 0.5)
	_ledges()
	_gate()
	_tree_on_ruin()
	_old_stones()
	_trees()
	_cover(150, -0.7, -6.2, 2.7)
	_cover(48, 0.75, 2.8, 2.3, 0.5, 0.85)
	_front()
	_far()
	_life()
	sunbeams([[Vector3(-1.6, 2.2, -5.2), Vector3(-0.3, -1.4, -5.6), 0.5], [Vector3(0.6, 2.2, -5.8), Vector3(1.7, -1.5, -6.0), 0.42], [Vector3(-3.6, 2.2, -4.0), Vector3(-2.6, -0.2, -4.4), 0.4]], Color("FFE7B0"), 0.18)


func _stone() -> Color:
	return pick(["A5967F", "93846F", "B4A58D", "85775F"])


func water_args() -> Array:
	return [Vector3(10.0, 0.02, 14.0), Vector3(0.2, water_y - 0.01, -2.4), Color("6FA596")]


func centre(z: float) -> float:
	return 0.5 * sin(clampf(-z - 1.0, 0.0, 8.0) * 0.4) * smoothstep(1.0, 3.0, -z) + 0.1 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var w := half + 0.09 * sin(z * 2.0) * smoothstep(0.6, 1.2, absf(z)) - 0.7 * smoothstep(1.4, 5.5, -z)
	return lerpf(w, 0.01, smoothstep(-6.8, -7.3, z))


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	var off := absf(xs - centre(z)) - cw(z)
	return y - 0.42 * smoothstep(-2.6, -6.0, z) * (1.0 - smoothstep(2.4, 4.4, off)) + 0.2 * smoothstep(-2.4, -6.0, z) * smoothstep(3.0, 4.6, off)


func bank_run(_side: float, z: float) -> float:
	return 0.6 + 0.35 * smoothstep(-1.4, -4.0, z)


# ---------------------------------------------------------------- water

func _river() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 19
	var still := []
	var bits := []
	glints(still, -6.8, 2.6, 120, ["B4D4BE", "D2E2C8", "9CC4B0", "EFE8C8"], rw, 0.007)
	for k in 60:
		var z := rw.randf_range(-6.6, 1.4)
		var u := rw.randf_range(-0.85, 0.85)
		var z1 := z + rw.randf_range(0.9, 1.6)
		drift(bits, Vector3(centre(z) + u * cw(z), water_y + 0.008, z), Vector3(centre(z1) + u * cw(z1), water_y + 0.008, z1), rw.randf_range(3.0, 5.0), rw, "F4F3DE", 1.05)
	run_water(still, bits)
	# The falls at the gorge's head, in two steps of unequal width.
	waterfall(Vector3(centre(-7.0) + 0.15, TOP - 0.5, -6.75), 1.15, water_y + 0.02, 0.36)
	waterfall(Vector3(centre(-7.0) - 0.95, TOP - 0.62, -6.5), 0.34, water_y + 0.02, 0.22)
	# The stream that feeds them, and the stones it breaks over.
	start()
	var sx := centre(-7.0) + 0.15
	for k in 5:
		var z0 := -6.74 - k * 0.5
		var w0: float = 0.56 - 0.07 * k
		var y0 := TOP - 0.495 + 0.012 * k
		var cs := Color("B4D9D4") if k % 2 else Color("9CCBC6")
		var a0 := Vector3(sx - w0, y0, z0)
		var b1 := Vector3(sx + w0 - 0.07, y0 + 0.012, z0 - 0.5)
		two(a0, Vector3(sx + w0, y0, z0), b1, cs)
		two(a0, b1, Vector3(sx - w0 + 0.07, y0 + 0.012, z0 - 0.5), cs)
	# The head of the gorge: rock from the water to the lip, behind both falls.
	var deep := TOP - 0.56 - water_y
	for k in 9:
		for j in 4:
			var hy := water_y + deep * (j + 0.35) / 4.0
			lump(Vector3(0.62, deep * 0.36, 0.6), Transform3D(Basis(Vector3.UP, k * 1.7 + j), Vector3(sx - 1.5 + k * 0.36 + 0.1 * sin(j * 2.1 + k), hy, -7.22 - 0.05 * j)), rock_a if (k + j) % 3 else rock_b, 6, 4)
	for q in [[-0.7, 0.02, 0.2], [0.72, 0.04, 0.24], [-0.22, -0.03, 0.1], [0.3, -0.02, 0.12], [-0.46, -0.04, 0.14], [0.98, -0.06, 0.2]]:
		mossy(Vector3(sx + q[0], TOP - 0.5 + q[1], -6.84), Vector3(q[2] * 1.25, q[2] * 0.8, q[2]), 0.5)
	done(true).cast_shadow = SHADOW
	start()
	for q in [[-0.55, -6.15, 0.5], [0.35, -5.95, 0.4], [1.0, -6.1, 0.55], [-1.4, -5.8, 0.5], [-1.3, 1.9, 0.5], [1.2, 2.2, 0.56], [0.9, -2.6, 0.46], [-0.7, -3.6, 0.4], [1.3, -4.5, 0.5], [-1.7, -1.4, 0.4]]:
		mossy(Vector3(q[0] + centre(q[1]), water_y + 0.02, q[1]), Vector3(q[2] * 1.3, q[2] * 0.66, q[2]), 0.45, water_y + 0.07)
	# Foam where it lands.
	for k in 16:
		lump(Vector3(0.2, 0.09, 0.14), at(Vector3(centre(-6.4) - 1.05 + k * 0.125, water_y + 0.03, -6.28 + 0.06 * sin(k * 2.2)), k), Color("F6F6EA") if k % 2 else Color("E0EBDD"), 6, 3)
	done(true).cast_shadow = SHADOW


## Shelves of rock in the gorge's walls, behind the bridge, with ferns on
## them; one is the tiger's.
func _ledges() -> void:
	start()
	for q in [[-1.0, -0.8, -3.5, 1.1], [1.0, -1.05, -2.5, 1.0], [1.0, -1.6, -3.8, 1.0], [-1.0, -1.75, -4.6, 0.9], [1.0, -0.6, -5.2, 1.0]]:
		var side: float = q[0]
		var x: float = centre(q[2]) + side * (cw(q[2]) + 0.12)
		for k in 3:
			mossy(Vector3(x + side * 0.1 * k, TOP + q[1] - 0.1 - 0.03 * k, q[2] + (k - 1) * 0.34 * q[3]), Vector3(0.72, 0.26, 0.5) * q[3], 0.75)
		# The wall swells out under the shelf to carry it.
		for k in 3:
			mossy(Vector3(x + side * (0.14 + 0.13 * k), TOP + q[1] - 0.3 - 0.2 * k * q[3], q[2] + 0.06 * (k - 1)), Vector3(0.62 - 0.1 * k, 0.4, 0.56 - 0.08 * k) * q[3], 0.1)
	done(true).cast_shadow = SHADOW
	plants(true)
	for q in [[-1.0, -0.8, -3.5], [1.0, -1.05, -2.5], [1.0, -1.6, -3.8], [1.0, -0.6, -5.2]]:
		for k in 3:
			fern_at(Vector3(centre(q[2]) + q[0] * (cw(q[2]) + 0.02 + 0.07 * k), TOP + q[1] + 0.02, q[2] + (k - 1) * 0.3), 0.7)
		creepers(Vector3(centre(q[2]) + q[0] * (cw(q[2]) - 0.18), TOP + q[1] - 0.06, q[2] - 0.4), Vector3(centre(q[2]) + q[0] * (cw(q[2]) - 0.18), TOP + q[1] - 0.06, q[2] + 0.4), 5, 0.2, 0.6)
	plants_done()


# ---------------------------------------------------------------- the gate of faces

func _ashlar(size: Vector3, xf: Transform3D, old := 0.2) -> void:
	var c := pick(CITY)
	if rng.randf() < old:
		c = c.lerp(Color(MOSS), 0.5)
	bb(size, xf, tint(c, rng.randf_range(0.94, 1.05)), 0.012)


## A wall of courses filling a box: size and middle, in xf's frame.
func _built(size: Vector3, c: Vector3, xf: Transform3D, course := 0.12, old := 0.2) -> void:
	var rows := maxi(1, roundi(size.y / course))
	var hh := size.y / rows
	for r in rows:
		var n := maxi(1, roundi(size.x / 0.27))
		var nz := maxi(1, roundi(size.z / 0.3))
		for i in n:
			for j in nz:
				var w := size.x / n
				var d := size.z / nz
				var k := 0.008 * ((r + i + j) % 2)
				_ashlar(Vector3(w - 0.006 + k, hh - 0.006, d - 0.006 + k), xf * Transform3D(Basis(), c + Vector3(-size.x / 2.0 + (i + 0.5) * w, -size.y / 2.0 + (r + 0.5) * hh, -size.z / 2.0 + (j + 0.5) * d)), old)


## A great calm face in stone, eyes lowered, half smiling, looking along +z of
## xf; about `s` tall, standing out of the wall behind it.
func _calm_face(xf: Transform3D, s: float) -> void:
	var c := Color("C9BFA6")
	var P := func(v: Vector3) -> Vector3: return xf * (v * s)
	var L := func(size: Vector3, v: Vector3, col: Color, n := 8, r := 5) -> void:
		lump(size * s, Transform3D(xf.basis, P.call(v)), col, n, r)
	L.call(Vector3(0.74, 0.94, 0.34), Vector3(0, 0.0, 0.0), c, 10, 7)
	L.call(Vector3(0.56, 0.3, 0.26), Vector3(0, -0.27, 0.06), tint(c, 1.03))
	# Brows in one long bow, lids under them.
	tube([P.call(Vector3(-0.31, 0.12, 0.1)), P.call(Vector3(-0.17, 0.2, 0.165)), P.call(Vector3(0, 0.145, 0.195)), P.call(Vector3(0.17, 0.2, 0.165)), P.call(Vector3(0.31, 0.12, 0.1))],
		[0.02 * s, 0.032 * s, 0.03 * s, 0.032 * s, 0.02 * s], Transform3D.IDENTITY, [tint(c, 1.08)], 6)
	for sg in [-1.0, 1.0]:
		L.call(Vector3(0.21, 0.095, 0.1), Vector3(0.165 * sg, 0.085, 0.135), tint(c, 1.05), 8, 4)
		tube([P.call(Vector3(0.06 * sg, 0.05, 0.185)), P.call(Vector3(0.165 * sg, 0.032, 0.185)), P.call(Vector3(0.275 * sg, 0.06, 0.13))], [0.009 * s, 0.013 * s, 0.008 * s], Transform3D.IDENTITY, [Color("786E58")], 5)
		# Long ears with drops.
		tube([P.call(Vector3(0.38 * sg, 0.14, 0.0)), P.call(Vector3(0.405 * sg, -0.05, 0.02)), P.call(Vector3(0.385 * sg, -0.27, 0.03))], [0.045 * s, 0.05 * s, 0.035 * s], Transform3D.IDENTITY, [tint(c, 0.94)], 6)
		L.call(Vector3(0.075, 0.1, 0.07), Vector3(0.385 * sg, -0.35, 0.03), tint(c, 1.04), 6, 4)
		L.call(Vector3(0.1, 0.075, 0.08), Vector3(0.05 * sg, -0.075, 0.21), tint(c, 0.97), 6, 4)
	# The nose, broad and flat; the mouth, its corners up.
	tube([P.call(Vector3(0, 0.13, 0.175)), P.call(Vector3(0, 0.0, 0.215)), P.call(Vector3(0, -0.075, 0.235))], [0.032 * s, 0.042 * s, 0.058 * s], Transform3D.IDENTITY, [tint(c, 1.07)], 6)
	for q in [[-0.2, 0.026, 1.0], [-0.245, 0.032, 0.92]]:
		tube([P.call(Vector3(-0.185, q[0] + 0.035, 0.145)), P.call(Vector3(-0.07, q[0] - 0.005, 0.205)), P.call(Vector3(0, q[0], 0.21)), P.call(Vector3(0.07, q[0] - 0.005, 0.205)), P.call(Vector3(0.185, q[0] + 0.035, 0.145))],
			[0.008 * s, q[1] * s, q[1] * 0.85 * s, q[1] * s, 0.008 * s], Transform3D.IDENTITY, [tint(Color("C2B498"), q[2])], 6)
	# A band across the brow with flowers, a row of petals over it.
	tube([P.call(Vector3(-0.36, 0.27, 0.04)), P.call(Vector3(-0.19, 0.31, 0.145)), P.call(Vector3(0, 0.32, 0.18)), P.call(Vector3(0.19, 0.31, 0.145)), P.call(Vector3(0.36, 0.27, 0.04))], [0.032 * s, 0.036 * s, 0.038 * s, 0.036 * s, 0.032 * s], Transform3D.IDENTITY, [tint(c, 0.9)], 6)
	for k in 7:
		var u := (k - 3) / 3.0
		L.call(Vector3(0.085, 0.14, 0.06), Vector3(0.33 * u, 0.41 - 0.05 * u * u, 0.145 - 0.1 * u * u), tint(c, 1.06 if k % 2 else 0.94), 6, 4)


func _gate() -> void:
	var c := Vector3(-half - 0.46, TOP, 0)
	var xf := at(c)
	start()
	# Two piers, an opening for the road between them, corbelled together.
	for sg: float in [-1.0, 1.0]:
		_built(Vector3(0.86, 0.64, 0.36), Vector3(0, 0.29, 0.5 * sg), xf, 0.128, 0.25)
		_built(Vector3(0.96, 0.1, 0.46), Vector3(0, 0.0, 0.52 * sg), xf, 0.1, 0.4)
		for k in 2:
			_built(Vector3(0.86, 0.09, 0.36 + 0.07 * k), Vector3(0, 0.655 + 0.09 * k, (0.5 - 0.035 * k) * sg), xf, 0.09, 0.1)
		# Its feet stand in the cliff, on the near side.
	_built(Vector3(0.9, 0.2, 1.38), Vector3(0, 0.885, 0), xf, 0.1, 0.2)
	_built(Vector3(1.0, 0.05, 1.48), Vector3(0, 1.01, 0), xf, 0.05, 0.1)
	# The tower over it: a block for each pair of faces, drawing in.
	_built(Vector3(0.6, 0.74, 0.66), Vector3(0, 1.4, 0), xf, 0.123, 0.2)
	for sg: float in [-1.0, 1.0]:
		_built(Vector3(0.5, 0.5, 0.3), Vector3(0, 1.28, 0.5 * sg), xf, 0.125, 0.2)
	tube([c + Vector3(0, 1.76, 0), c + Vector3(0, 1.82, 0), c + Vector3(0, 1.98, 0), c + Vector3(0, 2.02, 0), c + Vector3(0, 2.16, 0), c + Vector3(0, 2.32, 0)], [0.4, 0.42, 0.33, 0.34, 0.22, 0.03], Transform3D.IDENTITY, [Color(CITY[2]), Color(CITY[0]), Color(CITY[1])], 12)
	for k in 12:
		var d := dir_of(TAU * k / 12.0)
		lump(Vector3(0.12, 0.17, 0.07), at(c + d * 0.4 + Vector3(0, 1.87, 0), PI / 2.0 - TAU * k / 12.0), Color(CITY[k % 4]), 6, 4)
	_calm_face(Transform3D(Basis(), c + Vector3(0, 1.42, 0.6)), 0.74)
	_calm_face(Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(0.29, 1.42, 0)), 0.74)
	_calm_face(Transform3D(Basis(Vector3.UP, -PI / 2.0), c + Vector3(-0.29, 1.42, 0)), 0.74)
	solid()
	# The hooks: stone rings' place is taken by timber pegs with rope bound round
	# the lintel's ends, at the gap's edge.
	start()
	for z: float in [-0.25, 0.25]:
		bb(Vector3(0.1, 0.15, 0.15), at(Vector3(-half - 0.035, TOP + 1.0, z)), Color(CITY[2]), 0.014)
		tube([Vector3(-half - 0.08, TOP + 1.0, z), Vector3(-half + 0.02, TOP + 1.0, z)], [0.034, 0.028], Transform3D.IDENTITY, [Color("6E4E32"), Color("8A6642")], 7)
		for k in 3:
			var p := []
			for j in 9:
				var a := TAU * j / 8.0
				p.append(Vector3(-half + 0.0 + 0.012 * k, TOP + 1.0 + cos(a) * 0.04, z + sin(a) * 0.04))
			tube(p, _same(0.011, 9), Transform3D.IDENTITY, [Color("D3B67C")], 4)
	solid()
	plants()
	# The forest on it: ferns in the joints, a young fig on one shoulder.
	for q in [[-0.4, 1.06, 0.66, 0.55], [0.36, 1.06, 0.68, 0.45], [-0.38, 0.1, 0.74, 0.5], [0.0, 1.54, 0.52, 0.4], [-0.3, 1.8, 0.2, 0.5]]:
		fern_at(c + Vector3(q[0], q[1], q[2]), q[3])
	var f := c + Vector3(-0.34, 1.04, -0.5)
	tube([f, f + Vector3(-0.06, 0.4, -0.05), f + Vector3(-0.2, 0.85, -0.1)], [0.05, 0.035, 0.02], Transform3D.IDENTITY, [Color(PALE_BARK[0])], 7)
	crown(f + Vector3(-0.22, 1.0, -0.1), Vector3(0.75, 0.42, 0.65), LEAF_LIGHT + ["4E8A42"], 4, 8)
	for r in [[-0.1, 0.12, 0.05], [0.12, -0.05, 0.04], [0.0, 0.3, 0.03]]:
		tube([f, c + Vector3(-0.34 + r[0], 0.95, -0.72), c + Vector3(-0.34 + r[1], 0.4, -0.71), c + Vector3(-0.34 + r[1] * 1.6, -0.05, -0.78)], [r[2], r[2] * 0.9, r[2] * 0.75, r[2] * 0.6], Transform3D.IDENTITY, [Color(PALE_BARK[1]), Color(PALE_BARK[2])], 6)
	plants_done(true)
	plants(true)
	creepers(c + Vector3(-0.42, 1.02, 0.745), c + Vector3(-0.05, 1.02, 0.745), 4, 0.15, 0.45)
	plants_done()


# ---------------------------------------------------------------- the tree

## On the right: a broken tower by the road, a great pale tree seated on it.
func _tree_on_ruin() -> void:
	var c := g(half + 0.5, -1.12)
	var xf := at(c, -0.12)
	start()
	_built(Vector3(0.95, 0.5, 0.85), Vector3(0, 0.2, 0), xf, 0.125, 0.3)
	_built(Vector3(0.75, 0.25, 0.66), Vector3(-0.04, 0.56, 0), xf, 0.125, 0.3)
	bb(Vector3(0.26, 0.38, 0.03), xf * Transform3D(Basis(), Vector3(0.06, 0.22, 0.43)), Color("4E473A"), 0.0)
	_ashlar(Vector3(0.4, 0.07, 0.09), xf * Transform3D(Basis(), Vector3(0.06, 0.44, 0.44)), 0.0)
	for q in [[0.75, 0.05, 0.5, 0.4], [0.62, 0.04, 0.2, -0.5]]:
		_ashlar(Vector3(0.22, 0.14, 0.17), xf * Transform3D(Basis(Vector3.UP, q[3]) * Basis(Vector3.BACK, 0.2), Vector3(q[0], q[1], q[2])), 0.5)
	solid()
	start()
	var seat := xf * Vector3(-0.02, 0.66, 0.0)
	tube([seat - Vector3(0, 0.08, 0), seat + Vector3(0, 0.14, 0), seat + Vector3(-0.01, 0.45, 0.0), seat + Vector3(0.04, 0.95, -0.02), seat + Vector3(0.12, 1.8, -0.1)], [0.36, 0.26, 0.205, 0.18, 0.14], Transform3D.IDENTITY, [Color(PALE_BARK[0]), Color(PALE_BARK[1]), Color(PALE_BARK[2])], 12)
	# Roots over the stones to the ground, and on down the gorge's wall.
	for k in 13:
		var a := lerpf(-0.5, PI + 0.6, k / 12.0)
		var d := Vector3(cos(a), 0, sin(a))
		var w := 0.052 + 0.022 * absf(sin(k * 2.1))
		var o := 0.5 + 0.06 * sin(k * 1.7)
		var foot := c + Vector3(d.x * (o + 0.22), 0, minf(d.z * (o + 0.14), 0.76))
		foot.y = h(foot.x, foot.z) - 0.04
		var mid := c + Vector3(d.x * 0.53, 0.32, d.z * 0.47)
		var col := Color(PALE_BARK[k % 3])
		tube([seat + d * 0.12 + Vector3(0, 0.14, 0), seat + d * 0.34 + Vector3(0, 0.0, 0), c + Vector3(d.x * 0.5, 0.54, d.z * 0.44), mid, foot], [w * 1.3, w * 1.25, w * 1.1, w, w * 0.75], Transform3D.IDENTITY, [col, tint(col, 0.94)], 7)
	for q in [[-1.5, 0.05, 0.05], [-1.25, 0.25, 0.04], [-0.98, 0.1, 0.045], [-1.7, -0.1, 0.035]]:
		var p := [c + Vector3(-0.3, 0.12, q[0] + 1.12)]
		var w := [q[2] * 1.2]
		for k in 5:
			var y: float = TOP - 0.02 - k * (0.32 + q[1])
			var z: float = q[0] + 0.06 * sin(k * 1.9 + q[0] * 7.0)
			p.append(Vector3(centre(z) + cw(z) + 0.02 + 0.13 * k / 4.0 * 0.0 + clampf((y - water_y) / (TOP - water_y), 0.0, 1.0) * 0.2 - 0.02, y, z))
			w.append(q[2] * (1.0 - 0.17 * k))
		tube(p, w, Transform3D.IDENTITY, [Color(PALE_BARK[1]), Color(PALE_BARK[0])], 6)
	solid()
	hook_bough(1.0, 1.0, seat + Vector3(-0.04, 0.16, 0.06), PALE_BARK)
	plants()
	for q in [[0.95, 1.9, 0.2, 0.11], [-0.8, 2.0, -0.6, 0.11], [0.3, 2.3, -0.9, 0.11], [1.2, 1.6, -0.8, 0.1], [-0.2, 2.3, 0.5, 0.1]]:
		var tip := seat + Vector3(q[0], q[1], q[2])
		var from := seat + Vector3(0.04, 0.95, 0.0)
		tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.05, 0), tip], [q[3], q[3] * 0.65, q[3] * 0.35], Transform3D.IDENTITY, [Color(PALE_BARK[0]), Color(PALE_BARK[1])], 7)
		crown(tip + Vector3(0, 0.08, 0), Vector3(1.25, 0.45, 1.0), ["5A9443", "6AA54D", "4B843C"], 4, 8)
		for j in 2:
			var u := from.lerp(tip, 0.7 + 0.2 * j)
			if u.z < -0.6:
				liana(u, u - Vector3(0.04, rng.randf_range(0.6, 1.2), 0), 0.0, 0.009)
	for q in [[0.3, 0.86, -0.75], [0.12, 1.12, -0.1]]:
		for j in 6:
			frond(Vector3(half + q[0], TOP + q[1], q[2]), dir_of(j * 1.05), 0.17, 0.036, 0.6, 1.1, pick(LEAF_LIGHT), 4)
	plants_done(true)


# ---------------------------------------------------------------- other stones

func _old_stones() -> void:
	start()
	# A head that came down long ago, half in the ground, behind the road.
	var p := g(4.2, -1.75)
	var b := Basis(Vector3.UP, -0.3) * Basis(Vector3.BACK, 0.28) * Basis(Vector3.RIGHT, -0.16)
	_built(Vector3(0.7, 0.75, 0.42), Vector3(0, 0.0, -0.18), Transform3D(b, p + Vector3(0, 0.28, 0)), 0.15, 0.4)
	_calm_face(Transform3D(b, p + Vector3(0, 0.3, 0.02)), 0.95)
	# A pillar with writing, one broken; a stone basin.
	for q in [[-4.35, -1.0, 0.62], [-4.75, -0.95, 0.3], [3.9, 0.85, 0.36], [-4.6, 0.85, 0.3]]:
		var o := g(q[0], q[1])
		bb(Vector3(0.2, 0.08, 0.2), at(o + Vector3(0, 0.02, 0)), Color(CITY[1]), 0.01)
		for k in int(q[2] / 0.15) + 1:
			_ashlar(Vector3(0.135, 0.146, 0.135), at(o + Vector3(0, 0.13 + k * 0.15, 0), 0.05 * sin(k * 3.0)), 0.25)
	# Stairs and a low terrace behind, left and right, with small shrines.
	for q in [[-5.2, -2.6, 0.35], [5.6, -3.2, -0.4]]:
		var xf := at(g(q[0], q[1]) - Vector3(0, 0.05, 0), q[2])
		for k in 3:
			_built(Vector3(1.7 - 0.36 * k, 0.19, 1.2 - 0.3 * k), Vector3(0, 0.09 + 0.19 * k, 0), xf, 0.19, 0.4)
			bb(Vector3(0.36, 0.13, 0.14), xf * Transform3D(Basis(), Vector3(0, 0.07 + 0.19 * k, 0.66 - 0.15 * k)), Color(CITY[2]), 0.01)
		_built(Vector3(0.5, 0.5, 0.42), Vector3(0, 0.8, 0), xf, 0.125, 0.25)
		bb(Vector3(0.19, 0.34, 0.03), xf * Transform3D(Basis(), Vector3(0, 0.74, 0.215)), Color("4E473A"), 0.0)
		for k in 3:
			_built(Vector3(0.58 - 0.14 * k, 0.12, 0.5 - 0.12 * k), Vector3(0, 1.1 + 0.12 * k, 0), xf, 0.12, 0.3)
	solid()


# ---------------------------------------------------------------- plants

func _trees() -> void:
	plants()
	for t in [[-6.3, -1.6, 1.1, 3.3], [6.5, -1.7, 1.15, 3.4], [-4.2, -4.4, 1.1, 3.1], [4.4, -5.2, 1.1, 3.1], [-6.6, -4.4, 1.15, 3.2], [7.0, -4.8, 1.2, 3.2]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 4)
	for t in [[-3.2, -1.9, 0.95], [3.4, -2.3, 0.95], [-3.5, -3.2, 1.0], [5.0, -1.1, 0.95], [3.2, -3.6, 0.9]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[-3.9, -1.75, 0.85], [4.9, -2.4, 0.95], [-5.5, -1.0, 0.95]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[3.45, -0.95, 0.75, "E8443C"], [-3.75, -0.85, 0.75, "E65C93"], [5.5, -0.9, 0.8, "F0792E"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	var placed := 0
	var tries := 0
	while placed < 20 and tries < 900:
		tries += 1
		var z := rng.randf_range(-9.0, -2.8)
		var x := rng.randf_range(-1.0, 1.0) * (4.2 - z * 0.45)
		if _shut(x, z, 0.7):
			continue
		jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.85, 1.35), ["5C9447", "6EA550", "4D853E", "7DAF58"])
		placed += 1
	plants_done(true)


func _front() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for q in [[0.06, 0.9, -0.34, 0.44], [0.02, 1.1, -0.85, 0.52], [0.2, 1.2, -0.5, 0.46], [0.0, 1.3, -1.35, 0.56], [0.12, 0.86, -1.1, 0.42], [0.1, 1.0, -1.75, 0.5], [0.3, 1.5, -1.0, 0.6]]:
			mossy(Vector3(side * (half + q[0] + 0.12), TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.5, water_y + 0.06)
	done(true).cast_shadow = SHADOW
	plants(true)
	for side: float in [-1.0, 1.0]:
		creepers(Vector3(side * (half + 0.02), TOP, 0.78), Vector3(side * (half + 0.12), TOP, 1.15), 7, 0.3, 0.9)
		creepers(Vector3(side * (half + 0.01), TOP, -0.7), Vector3(side * (half + 0.12), TOP, -1.4), 8, 0.3, 1.0)
		for q in [[0.3, 1.05, 0.0], [0.05, 1.2, -0.5], [0.45, 1.3, 0.0]]:
			fern_at(Vector3(side * (half + q[0]), TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-5.3, 1.2, 1.0], [5.5, 1.25, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	plants_done()


# ---------------------------------------------------------------- the city in the mist

## A stepped pyramid with a stair up its front and a shrine on top.
func _pyramid(p: Vector3, w: float, tiers: int, pale: float) -> void:
	var C := func(k: int, f := 1.0) -> Color:
		var c := Color(CITY[k % 4])
		if (k * 7) % 5 == 0:
			c = c.lerp(Color("7FA05C"), 0.5)
		return tint(c, f).lerp(MIST, pale)
	start()
	var hh := w * 0.13
	for k in tiers:
		var ww := w * (1.0 - 0.78 * k / tiers)
		var y := p.y + hh * k
		for j in 4:
			# Each tier in lengths, so its faces are not one sheet.
			bb(Vector3(ww / 4.0 - 0.004, hh * 0.86, ww * 0.9), at(Vector3(p.x + ww * (-0.375 + 0.25 * j), y + hh * 0.43, p.z)), C.call(k * 3 + j), 0.01)
		bb(Vector3(ww * 1.03, hh * 0.15, ww * 0.94), at(Vector3(p.x, y + hh * 0.92, p.z)), C.call(k + 2, 1.05), 0.008)
		bb(Vector3(w * 0.15, hh, w * 0.1), at(Vector3(p.x, y + hh * 0.42, p.z + ww * 0.45 + w * 0.02)), C.call(2, 1.08), 0.006)
		for sg in [-1.0, 1.0]:
			lump(Vector3(0.1, 0.13, 0.1) * w * 0.5, at(Vector3(p.x + ww * 0.46 * sg, y + hh * 1.08, p.z + ww * 0.4)), C.call(k + 1), 6, 4)
	var top := p + Vector3(0, hh * tiers, 0)
	bb(Vector3(0.17, 0.16, 0.16) * w, at(top + Vector3(0, w * 0.08, 0)), C.call(1), 0.01)
	bb(Vector3(0.05, 0.1, 0.01) * w, at(top + Vector3(0, w * 0.055, w * 0.082)), Color("6A6250").lerp(MIST, pale), 0.0)
	tube([top + Vector3(0, w * 0.16, 0), top + Vector3(0, w * 0.2, 0), top + Vector3(0, w * 0.27, 0), top + Vector3(0, w * 0.38, 0)], [w * 0.105, w * 0.095, w * 0.06, w * 0.008], Transform3D.IDENTITY, [C.call(2), C.call(0), C.call(3)], 8)
	done(true)
	# Trees have taken its corners.
	plants(true)
	for q in [[-0.46, 0.4, 0.2], [0.44, 0.32, 0.17], [0.3, 0.46, 0.13], [-0.22, 0.2, 0.12]]:
		var k := int((1.0 - absf(q[0]) * 2.0) * tiers * 0.9)
		crown(Vector3(p.x + q[0] * w, p.y + hh * (k + 0.6) + 0.05 * w, p.z + q[1] * w), Vector3(1.0, 0.8, 0.9) * w * q[2], [Color("6FA052").lerp(MIST, pale).to_html(false), Color("7FAE5C").lerp(MIST, pale).to_html(false)], 3, 7)
	plants_done()


## A bank of morning mist: long low pale shapes, one over another.
func _mist_bank(c: Vector3, w: float, n: int, col: Color) -> void:
	for k in n:
		var t := (k + 0.5) / n
		var s := 0.6 + 0.5 * absf(sin(k * 2.3 + c.x))
		lump(Vector3(w / n * 2.3, 0.4 * s, 0.6), at(c + Vector3(w * (t - 0.5), 0.07 * sin(k * 1.7), 0.18 * cos(k * 2.9)), 0.1 * sin(k)), tint(col, 0.985 + 0.02 * (k % 2)), 9, 5)


func _far() -> void:
	_pyramid(Vector3(-2.15, TOP - 0.72, -9.6), 1.15, 6, 0.16)
	_pyramid(Vector3(1.75, TOP - 0.74, -10.6), 1.0, 5, 0.26)
	_pyramid(Vector3(-0.1, TOP - 0.78, -12.4), 1.35, 7, 0.42)
	_pyramid(Vector3(-5.0, TOP - 0.7, -11.2), 1.05, 5, 0.3)
	_pyramid(Vector3(4.3, TOP - 0.74, -11.8), 1.2, 6, 0.36)
	_pyramid(Vector3(7.4, TOP - 0.74, -12.4), 1.1, 5, 0.42)
	plants(true)
	for row in [[-9.0, 34, 0.42, ["6E9E50", "7FAE5B", "618F48"], 0.12], [-11.5, 36, 0.62, ["8FB46C", "9CC078", "82A862"], 0.4], [-14.6, 30, 1.15, ["B2C494", "BFCEA0", "A5BA88"], 0.6]]:
		var cols: Array = row[3].map(func(q): return Color(q).lerp(MIST, row[4]).to_html(false))
		for k in int(row[1]):
			var x := -11.0 + 22.0 * (k + rng.randf()) / float(row[1])
			var s: float = row[2] * rng.randf_range(0.75, 1.2)
			var z: float = row[0] + rng.randf_range(-0.3, 0.3)
			if z > -9.9 and (absf(x + 2.15) < 0.75 or absf(x - centre(-7.0)) < 0.9):
				continue
			crown(Vector3(x, TOP - 0.85 + s * 0.35, z), Vector3(1.25, 0.95, 1.0) * s, cols, 4, 8)
	# Hills beyond, and the mist that lies between everything.
	for q in [[-6.0, 5.0, 9.0, "CBD0C6"], [4.5, 5.6, 10.0, "D6D9CE"], [12.0, 4.6, 9.0, "CBD0C6"], [-13.0, 5.2, 9.0, "D6D9CE"]]:
		lump(Vector3(q[2], q[1], 3.0), at(Vector3(q[0], TOP - 1.6, -21.0), 0.2), Color(q[3]), 12, 7)
	_mist_bank(Vector3(-4.2, TOP - 0.66, -9.0), 4.4, 8, Color("EEEEE4"))
	_mist_bank(Vector3(3.9, TOP - 0.66, -9.7), 5.0, 8, Color("EEEEE4"))
	_mist_bank(Vector3(0.5, TOP - 0.56, -11.4), 11.0, 13, Color("E9EAE0"))
	_mist_bank(Vector3(0.0, TOP - 0.3, -14.0), 18.0, 14, Color("E6E7DC"))
	plants_done()


# ---------------------------------------------------------------- life

## A tiger lying on its ledge, head up, looking along +x before turning.
func _tiger(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("E8892E")
	var w := Color("F8EFDC")
	var k_ := Color("2E2622")
	start()
	tube([Vector3(-0.26, 0.07, 0), Vector3(-0.2, 0.1, 0), Vector3(-0.04, 0.095, 0), Vector3(0.1, 0.11, 0), Vector3(0.17, 0.15, 0)], [0.05, 0.085, 0.078, 0.082, 0.058], xf, [c, tint(c, 1.06), c], 9)
	tube([Vector3(-0.16, 0.045, 0), Vector3(0.12, 0.055, 0)], [0.07, 0.07], xf, [w], 8)
	lump(Vector3(0.125, 0.118, 0.128), Transform3D(xf.basis, xf * Vector3(0.22, 0.205, 0)), c, 9, 6)
	lump(Vector3(0.07, 0.05, 0.072), Transform3D(xf.basis, xf * Vector3(0.268, 0.182, 0)), w, 7, 4)
	lump(Vector3(0.018, 0.018, 0.026), Transform3D(xf.basis, xf * Vector3(0.302, 0.196, 0)), Color("D97B72"), 5, 3)
	for sg in [-1.0, 1.0]:
		lump(Vector3(0.022, 0.042, 0.04), Transform3D(xf.basis, xf * Vector3(0.2, 0.268, 0.046 * sg)), k_, 6, 4)
		lump(Vector3(0.018, 0.022, 0.02), Transform3D(xf.basis, xf * Vector3(0.212, 0.268, 0.046 * sg)), w, 5, 3)
		lump(Vector3(0.018, 0.024, 0.026), Transform3D(xf.basis, xf * Vector3(0.266, 0.224, 0.034 * sg)), w, 5, 3)
		lump(Vector3.ONE * 0.013, Transform3D(xf.basis, xf * Vector3(0.276, 0.222, 0.034 * sg)), k_, 5, 3)
		lump(Vector3(0.05, 0.07, 0.03), Transform3D(xf.basis, xf * Vector3(0.222, 0.178, 0.058 * sg)), w, 6, 4)
		# Paws out in front, the haunches folded.
		tube([Vector3(0.1, 0.08, 0.062 * sg), Vector3(0.2, 0.026, 0.066 * sg), Vector3(0.3, 0.02, 0.06 * sg)], [0.04, 0.027, 0.026], xf, [c, tint(c, 1.06)], 7)
		lump(Vector3(0.045, 0.032, 0.045), Transform3D(xf.basis, xf * Vector3(0.315, 0.016, 0.06 * sg)), w, 6, 3)
		lump(Vector3(0.16, 0.13, 0.07), Transform3D(xf.basis, xf * Vector3(-0.16, 0.07, 0.066 * sg)), tint(c, 1.04), 8, 5)
		# Stripes: thin dark wedges down its sides, on the haunch and the cheek.
		for j in 7:
			var x := -0.21 + j * 0.052
			var r := 0.083
			var a := Vector3(x, 0.098 + r * 0.98, 0.012 * sg)
			var e := Vector3(x + 0.014, 0.098 + r * 0.05, (r + 0.004 + (0.022 if x < -0.1 else 0.0)) * sg)
			var mid := Vector3(x + 0.004, 0.098 + r * 0.72, (r * 0.75 + (0.014 if x < -0.1 else 0.004)) * sg)
			var d := Vector3(0.009, 0, 0)
			two(xf * (a - d * 0.3), xf * (mid - d), xf * (mid + d), k_)
			two(xf * (mid - d), xf * (mid + d), xf * e, k_)
		for j in 3:
			var q := Vector3(0.205 + j * 0.012, 0.25 - j * 0.026, (0.05 + 0.006 * j) * sg)
			two(xf * q, xf * (q + Vector3(0.002, -0.012, 0.012 * sg)), xf * (q + Vector3(0.034, -0.002, -0.008 * sg)), k_)
	tube([Vector3(-0.25, 0.06, 0.02), Vector3(-0.3, 0.03, 0.08), Vector3(-0.24, 0.02, 0.14), Vector3(-0.16, 0.025, 0.15)], [0.02, 0.018, 0.016, 0.013], xf, [c, k_, c, k_], 6)
	solid()


func _bat(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("5A4A44")
	start()
	lump(Vector3(0.07, 0.04, 0.035), xf, Color("8A5E3C"), 6, 4)
	for sg in [-1.0, 1.0]:
		two(xf * Vector3(0.025, 0.01, 0), xf * Vector3(0.03, 0.05, 0.08 * sg), xf * Vector3(-0.02, 0.0, 0.012 * sg), c)
		two(xf * Vector3(0.03, 0.05, 0.08 * sg), xf * Vector3(0.0, 0.03, 0.17 * sg), xf * Vector3(-0.035, 0.025, 0.08 * sg), tint(c, 1.15))
		two(xf * Vector3(0.03, 0.05, 0.08 * sg), xf * Vector3(-0.035, 0.025, 0.08 * sg), xf * Vector3(-0.02, 0.0, 0.012 * sg), tint(c, 0.9))
	solid()


func _life() -> void:
	var lx := centre(-2.1) - cw(-2.1)
	start()
	for q in [[0.0, 0.0, 0.0, 1.15, 0.34], [-0.2, 0.06, -0.35, 0.8, 0.4], [0.16, -0.12, 0.3, 0.7, 0.3], [-0.05, -0.2, 0.02, 0.9, 0.34]]:
		mossy(Vector3(lx - 0.02 + q[0], TOP - 1.2 + q[1], -2.1 + q[2]), Vector3(q[3], q[4], q[3] * 0.62), 0.75)
	for k in 4:
		mossy(Vector3(lx - 0.12 - 0.11 * k, TOP - 1.42 - 0.19 * k, -2.1), Vector3(0.95 - 0.13 * k, 0.42, 0.66 - 0.08 * k), 0.1)
	done(true).cast_shadow = SHADOW
	_tiger(Vector3(lx + 0.1, TOP - 1.045, -2.08), -0.45, 0.85)
	gibbon(Vector3(half + 0.42, TOP + 0.62, -1.95), 0.3, 1.0)
	plants()
	liana(Vector3(half + 0.1, TOP + 2.0, -2.0), Vector3(half + 0.42, TOP + 0.64, -1.96), 0.05, 0.012)
	plants_done(true)
	macaque(Vector3(-half - 0.12, TOP + 1.035, 0.62), -0.5, 0.9, true)
	hornbill(Vector3(half + 0.14, TOP + 1.12, 0.06), PI - 0.2, 1.0)
	frog(Vector3(half + 0.55, TOP + 0.13, 0.315), 2.8, 1.1)
	# Two explorers by the road, with a map and a lamp.
	var a := g(-3.4, -1.1)
	folk(g(3.25, 0.72), 2.6, "C8A060", "7A6248", {hat = "brim", skin = "C08A62", pack = "8A5A3A", pose = "carry"})
	folk(g(3.5, 0.78), -2.4, "5F8A6A", "6A5A48", {hat = "brim", skin = "E0B08C", pack = "C8553A", pose = "pick"})
	start()
	var q := g(3.25, 0.72) + Vector3(sin(2.6), 0, cos(2.6)) * 0.07 + Vector3(0, 0.165, 0)
	bb(Vector3(0.12, 0.004, 0.085), Transform3D(Basis(Vector3.UP, 2.6) * Basis(Vector3.RIGHT, 0.5), q), Color("F2E6C4"), 0.0)
	solid()
	folk(a, 0.3, "E67E22", "7A5C3E", {hat = "hair", hat_col = "2E2622", skin = "B07A50", bare = true, pose = "stand"})
	var before: int = m.get_child_count()
	for b in [[-1.2, 0.9, -5.4], [-1.5, 1.02, -5.7], [-1.0, 1.1, -5.2], [-1.75, 0.92, -5.3], [-1.35, 1.2, -5.8]]:
		_bat(Vector3(b[0], b[1], b[2]), 0.15, 0.95)
	group(before, Vector3(-1.2, 0.9, -5.4), "glide", Vector4(0.45, 0.03, -0.02, 14.0))
	before = m.get_child_count()
	for b in [[2.1, 0.65, -4.4], [2.4, 0.76, -4.7]]:
		parakeet(Vector3(b[0], b[1], b[2]), PI - 0.1, 1.1, 0.3)
	group(before, Vector3(2.1, 0.65, -4.4), "glide", Vector4(-0.46, 0.02, 0.0, 14.0))
	for b in [[-3.1, 0.36, -0.95, "3FA3E8", 1.4], [2.95, 0.32, -0.75, "F2A531", -1.5], [0.6, -1.2, -1.9, "F4D24C", 1.2]]:
		before = m.get_child_count()
		butterfly(Vector3(b[0] + 0.13, b[1], b[2]), -PI / 2.0 * signf(b[4]), b[3], 0.85)
		turning(before, Vector3(b[0], b[1], b[2]), b[4])
