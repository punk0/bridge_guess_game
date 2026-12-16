## Book stairs, the Toy room's fourth place: a reading corner in the evening.
## The road climbs from a low pile of books to a tall one, over a great picture
## book lying open on the floor. Behind, a pop-up castle stands up from its
## pages, more books climb like a staircase to an armchair under its lamp; a
## music box, spectacles and bookmarks lie in front.
## The music box's dancer turns while a card runs a test (LevelView "spin").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.4
## Faded cloth covers, for what stands behind the bridge.
const CLOTHS := ["C99A8E", "D8C08C", "8FAEBF", "9DB694", "B3A0BF", "CFA98A"]


func build() -> void:
	m.flat_shapes = false
	rng.seed = 733
	near_z = 6.4
	sun_patch(Vector2(-4.9, 2.6), Vector2(2.4, -0.5), Vector2(1.6, -2.2), 2, 2)
	sun_patch(Vector2(1.9, -1.6), Vector2(2.4, -0.5), Vector2(1.6, -2.2), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "CFD3D6")
	_picture_book()
	_banks()
	toy_road()
	_road_toys()
	_pop_up(Vector3(-0.7, bed_y, -5.1))
	_stairs()
	_armchair(Vector3(3.7, bed_y, -6.9))
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A great picture book open on the floor: its pages printed with a valley,
## a winding path and a few lines of story.
func _picture_book() -> void:
	var y := bed_y
	var w := 1.5        # half its width
	var z0 := -2.35
	var z1 := 2.1
	start()
	bb(Vector3(2.0 * w + 0.1, 0.012, z1 - z0 + 0.1), at(Vector3(0, y + 0.006, (z0 + z1) / 2.0)), Color("9C4B44"), 0.004)
	solid()
	start()
	# Each page: strips that rise a little toward the fold.
	var n := 22
	var H := func(u: float) -> float: return y + 0.022 + (0.022 * sin(PI * (u - 0.82) / 0.2) if u > 0.82 else 0.0)
	for s in [-1.0, 1.0]:
		for k in n:
			var a := float(k) / n
			var b := float(k + 1) / n
			var pa := Vector3(s * w * (1.0 - a), H.call(a), 0)
			var pb := Vector3(s * w * (1.0 - b), H.call(b), 0)
			var nn := Vector3(s * (pb.y - pa.y), absf(pb.x - pa.x), 0).normalized()
			_quad4(pa + Vector3(0, 0, z0), pb + Vector3(0, 0, z0), pb + Vector3(0, 0, z1), pa + Vector3(0, 0, z1), nn, Color("F8F0DC"))
			# The leaves under it, at the near and far edges.
			for z in [z0, z1]:
				_quad4(Vector3(pa.x, y + 0.01, z), Vector3(pb.x, y + 0.01, z), Vector3(pb.x, pb.y, z), Vector3(pa.x, pa.y, z), Vector3(0, 0, signf(z)), Color("E5D8BC"))
	# What is printed, following the page.
	var P := func(x: float, z: float, lift: float) -> Vector3:
		return Vector3(x, H.call(1.0 - minf(1.0, absf(x) / w)) + lift, z)
	var patch := func(r: Rect2, col: Color, lift: float) -> void:
		var m0 := maxi(1, int(r.size.x / 0.12))
		for i in m0:
			var x0 := r.position.x + r.size.x * i / m0
			var x1 := r.position.x + r.size.x * (i + 1) / m0
			_quad4(P.call(x0, r.position.y, lift), P.call(x1, r.position.y, lift), P.call(x1, r.end.y, lift), P.call(x0, r.end.y, lift), Vector3.UP, col)
	var blob := func(c: Vector2, r: Vector2, col: Color, lift: float, sides := 14) -> void:
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			tri3(P.call(c.x, c.y, lift), P.call(c.x + cos(a0) * r.x, c.y + sin(a0) * r.y, lift), P.call(c.x + cos(a1) * r.x, c.y + sin(a1) * r.y, lift), Vector3.UP, col)
	# Left page: the valley. Sky at the top of the page (away from us), hills, a lake.
	patch.call(Rect2(-w + 0.12, z0 + 0.2, w - 0.42, 1.0), Color("BFDDE6"), 0.002)
	patch.call(Rect2(-w + 0.12, z0 + 1.2, w - 0.42, 2.0), Color("A9C98B"), 0.002)
	for q in [[-1.12, -1.22, 0.24, 0.3, "93B87C"], [-0.7, -1.2, 0.36, 0.34, "9DC087"], [-0.9, -0.85, 0.44, 0.2, "8DB276"]]:
		blob.call(Vector2(q[0], q[1]), Vector2(q[2], q[3]), Color(q[4]), 0.0035)
	blob.call(Vector2(-0.6, -1.9), Vector2(0.12, 0.12), Color("F5D98A"), 0.0035)
	blob.call(Vector2(-0.85, 0.25), Vector2(0.4, 0.28), Color("8FC3D6"), 0.0035)
	for i in 14:
		var t := i / 13.0
		blob.call(Vector2(-0.55 - 0.32 * t + 0.22 * sin(t * 7.0), 0.82 - 1.75 * t), Vector2(0.06, 0.055) * (1.0 - 0.5 * t), Color("F0E0B4"), 0.005, 8)
	for q in [[-1.2, 0.62], [-1.05, 0.72], [-1.22, -0.35], [-0.42, -0.3], [-0.4, 0.4]]:
		blob.call(Vector2(q[0], q[1]), Vector2(0.085, 0.085), Color("5F9A6A"), 0.0055, 9)
		blob.call(Vector2(q[0] - 0.02, q[1] - 0.025), Vector2(0.05, 0.05), Color("78B07E"), 0.0065, 8)
	# Right page: a great first letter, then lines of story.
	patch.call(Rect2(0.28, z0 + 0.4, 0.4, 0.46), Color("C9796B"), 0.002)
	patch.call(Rect2(0.3, z0 + 0.42, 0.36, 0.42), Color("F3DDA8"), 0.003)
	# An A: two leaning strokes and a bar.
	for q in [[0.345, 0.79, 0.455, 0.47], [0.575, 0.79, 0.465, 0.47]]:
		_quad4(P.call(q[0] - 0.026, z0 + q[1], 0.004), P.call(q[0] + 0.026, z0 + q[1], 0.004), P.call(q[2] + 0.026, z0 + q[3], 0.004), P.call(q[2] - 0.026, z0 + q[3], 0.004), Vector3.UP, Color("7F4A63"))
	patch.call(Rect2(0.39, z0 + 0.655, 0.14, 0.04), Color("7F4A63"), 0.0045)
	for r in 17:
		var z := z0 + 0.42 + r * 0.175
		var x := 0.78 if r < 3 else 0.28
		while x < w - 0.3:
			var l := minf(rng.randf_range(0.07, 0.22), w - 0.16 - x)
			if r == 16 and x > 0.8:
				break
			patch.call(Rect2(x, z, l, 0.045), Color("A79C8C"), 0.003)
			x += l + 0.05
	done(true)
	# A ribbon to keep the page.
	start()
	_quad4(Vector3(0.02, y + 0.03, z1 - 0.15), Vector3(0.1, y + 0.03, z1 - 0.15), Vector3(0.22, y + 0.012, z1 + 0.62), Vector3(0.14, y + 0.012, z1 + 0.62), Vector3.UP, Color("B9554E"))
	done(true)


## The two banks: low piles of books on the left; on the right tall ones, flat
## piles and rows standing upright by turns, an atlas across their tops.
func _banks() -> void:
	start()
	var lt := top_at(-1.0) - 0.032
	book_pile(-half, -1.0, 1.36, 0.98, lt, [0.17, 0.12, 0.2, 0.13, 0.16, 0.12, 0.17],
		["3F9466", "E2A52F", "2F6FAE", "D8693F", "7C55A8", "2C8C93", "C5453F"],
		["TALL TALES", "", "THE WOODEN KNIGHT", "", "ONCE UPON A TIME", "", "A DRAGON FOR TEA"])
	var rt := top_at(1.0) - 0.032
	book_pile(half, 1.0, 1.3, 0.98, rt, [0.18, 0.13, 0.2, 0.12, 0.17, 0.14, 0.12, 0.19, 0.13, 0.16],
		["2F6FAE", "B83E6B", "3F9466", "E2A52F", "C5453F", "2C8C93", "E2A52F", "7C55A8", "3F9466", "2F6FAE"],
		["THE GREAT BIG BOOK OF MAPS", "", "UNDER THE SEA", "", "FAIRY TALES", "", "", "UP THE BEANSTALK", "", "THE MOON BOOK"])
	var x := half + 1.42
	for k in 5:
		var hs := []
		var cs := []
		for j in 6 + (k % 3):
			hs.append(rng.randf_range(0.1, 0.18))
			cs.append(COVERS[(k * 3 + j * 5 + 2) % COVERS.size()])
		book_pile(-x, -1.0, 1.34, 0.96, lt, hs, cs)
		x += 1.4
	x = half + 1.36
	for k in 5:
		if k % 2 == 0:
			_standing(x, 1.5, rt, k)
			x += 1.54
		else:
			var hs := []
			var cs := []
			for j in 9 + (k % 2):
				hs.append(rng.randf_range(0.1, 0.18))
				cs.append(COVERS[(k * 3 + j * 5 + 1) % COVERS.size()])
			book_pile(x, 1.0, 1.3, 0.96, rt, hs, cs)
			x += 1.36
	solid()


## Books standing side by side from x on, an atlas lying across them.
func _standing(x: float, w: float, top: float, k: int) -> void:
	var lid := 0.12
	var hh := top - bed_y - lid
	var at_x := x
	var j := 0
	while at_x < x + w - 0.08:
		var t := minf(rng.randf_range(0.1, 0.2), x + w - at_x)
		var col := Color(COVERS[(j * 5 + k * 3) % COVERS.size()])
		var c := Vector3(at_x + t / 2.0, bed_y, 0)
		var d := rng.randf_range(0.8, 0.92)
		bb(Vector3(t - 0.006, hh, d), at(c + Vector3(0, hh / 2.0, 0)), col, 0.016)
		for q in [[0.1, 0.02], [0.14, 0.008], [0.86, 0.02]]:
			quad(c + Vector3(-t / 2.0 + 0.016, hh * q[0], d / 2.0 + 0.0008), Vector3(t - 0.038, 0, 0), Vector3(0, q[1], 0), Vector3.BACK, Color("F3DFA6"))
		if j % 3 == 1:
			quad(c + Vector3(-t / 2.0 + 0.02, hh * 0.56, d / 2.0 + 0.0008), Vector3(t - 0.046, 0, 0), Vector3(0, 0.22, 0), Vector3.BACK, Color("F6ECD2"))
		at_x += t
		j += 1
	book(Vector3(x + w / 2.0, top - lid, 0), Vector3(w, lid - 0.002, 0.98), 0.0, Color(["8E4B3E", "2F6FAE", "3F7F5E"][(k / 2) % 3]))


## On the piles beside the road: chess pieces at the bridge's ends, pencils in
## a row as a fence, a lamp of a thimble.
func _road_toys() -> void:
	for side in [-1.0, 1.0]:
		var y := top_at(side) - 0.03
		for z in [-0.34, 0.34]:
			_pawn(Vector3(side * (half + 0.1), y, z), "F3E6C8" if side < 0.0 else "7A4A3C", 0.85)
	var yl := top_at(-1.0) - 0.03
	var yr := top_at(1.0) - 0.03
	_pencil_fence(Vector3(-3.0, yl, -0.36), 4, 0.19)
	_pencil_fence(Vector3(2.35, yr, -0.36), 4, 0.19)
	_knight(Vector3(-2.35, yl, -0.35), 0.5, "3B82CC")
	_knight(Vector3(3.3, yr, -0.36), -2.6, "C5453F")


func _pawn(p: Vector3, key: String, s := 1.0) -> void:
	cyl(0.06 * s, 0.03 * s, p + Vector3(0, 0.015 * s, 0), key, 16)
	cyl(0.045 * s, 0.14 * s, p + Vector3(0, 0.1 * s, 0), key, 14, 0.02 * s)
	cyl(0.036 * s, 0.012 * s, p + Vector3(0, 0.17 * s, 0), key, 14)
	sph(Vector3.ONE * 0.075 * s, p + Vector3(0, 0.21 * s, 0), key, 12)


func _pencil_fence(p: Vector3, n: int, gap: float) -> void:
	for k in n:
		var q := p + Vector3(k * gap, 0, 0)
		var key: String = ["F5B82E", "E98B7A", "7FB7C9", "8CC474"][k % 4]
		cyl(0.02, 0.2, q + Vector3(0, 0.1, 0), key, 6)
		cyl(0.02, 0.045, q + Vector3(0, 0.222, 0), "E8C492", 6, 0.006)
		cyl(0.0065, 0.015, q + Vector3(0, 0.25, 0), key, 6, 0.001)
	for y in [0.07, 0.15]:
		beam(p + Vector3(-0.03, y, 0.022), p + Vector3((n - 1) * gap + 0.03, y, 0.022), 0.006, "B9554E", 5)


## A wooden knight: a peg with a helmet, shield and lance.
func _knight(p: Vector3, yaw: float, key: String) -> void:
	var xf := at(p, yaw)
	var b := xf.basis
	cyl(0.055, 0.02, p + Vector3(0, 0.01, 0), "B98650", 14)
	cyl(0.045, 0.15, p + Vector3(0, 0.095, 0), "B7C0C9", 14, 0.034)
	sph(Vector3.ONE * 0.085, p + Vector3(0, 0.2, 0), "C9D1D8", 12)
	box(Vector3(0.02, 0.014, 0.075), xf * Vector3(0.038, 0.205, 0), "3B4048")
	cyl(0.012, 0.05, p + Vector3(0, 0.262, 0), key, 8, 0.02)
	prism([Vector2(-0.04, 0.05), Vector2(0.04, 0.05), Vector2(0.04, -0.01), Vector2(0, -0.055), Vector2(-0.04, -0.01)], 0.012, Transform3D(b * Basis(Vector3.UP, 0.3), xf * Vector3(0.02, 0.11, 0.055)), key)
	beam(xf * Vector3(0.02, 0.01, -0.06), xf * Vector3(0.02, 0.36, -0.06), 0.006, "B98650", 6)
	prism([Vector2(0, 0.34), Vector2(0, 0.28), Vector2(-0.09, 0.31)], 0.004, Transform3D(b, xf * Vector3(0.02, 0, -0.06)), key)


## The pop-up book: two leaves half open, and out of them paper walls, towers
## and trees in layers, the palest at the back.
func _pop_up(p: Vector3) -> void:
	start()
	bb(Vector3(4.0, 0.05, 1.3), at(p + Vector3(0, 0.025, 0.62)), Color("6F7C9A"), 0.012)
	bb(Vector3(3.9, 0.07, 1.22), at(p + Vector3(0, 0.085, 0.62)), Color(PAGES), 0.008)
	# The page standing up behind: evening sky.
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.16), p + Vector3(0, 0.1, 0.0))
	bb(Vector3(4.0, 2.2, 0.05), lean * Transform3D(Basis(), Vector3(0, 1.1, -0.03)), Color("6F7C9A"), 0.012)
	var sky := ["D5DCE4", "C3D0DF", "B1C2D7", "A0B4CE", "90A6C4"]
	for k in 5:
		quad(lean * Vector3(-1.94, 0.02 + k * 0.42, 0.001), Vector3(3.88, 0, 0), lean.basis * Vector3(0, 0.42, 0), lean.basis * Vector3.BACK, Color(sky[k]))
	solid()
	start()
	for q in [[1.35, 1.7, 0.15], [-1.55, 1.65, 0.04], [-0.8, 1.9, 0.05], [0.6, 1.85, 0.04], [1.75, 1.25, 0.04], [-1.2, 1.2, 0.035]]:
		for i in 12:
			var c := lean * Vector3(q[0], q[1], 0.004)
			tri3(c, c + lean.basis * Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * q[2], c + lean.basis * Vector3(cos(TAU * (i + 1) / 12.0), sin(TAU * (i + 1) / 12.0), 0) * q[2], lean.basis * Vector3.BACK, Color("FBF3D6"))
	done(true)
	# The layers: cut paper, flat and upright.
	var cut := func(pts: Array, z: float, col: String) -> void:
		prism(pts, 0.02, Transform3D(Basis(), p + Vector3(0, 0.12, z)), col)
	# Hills.
	for q in [[-1.0, 1.0, 0.5, 0.18, "A9BCC0"], [0.95, 1.1, 0.42, 0.2, "A2B6BB"]]:
		var pts := []
		for i in 11:
			var a := PI * i / 10.0
			pts.append(Vector2(q[0] + cos(a) * q[1], sin(a) * q[2]))
		cut.call(pts, q[3], q[4])
	# The castle: keep, walls, towers with pointed roofs.
	var tower := func(x: float, w: float, hh: float, z: float, wall: String, roof: String) -> void:
		cut.call([Vector2(x - w, 0), Vector2(x + w, 0), Vector2(x + w, hh), Vector2(x - w, hh)], z, wall)
		cut.call([Vector2(x - w * 1.25, hh), Vector2(x + w * 1.25, hh), Vector2(x, hh + w * 3.0)], z + 0.006, roof)
		cut.call([Vector2(x - w * 0.22, hh * 0.68), Vector2(x + w * 0.22, hh * 0.68), Vector2(x + w * 0.22, hh * 0.82), Vector2(x, hh * 0.88), Vector2(x - w * 0.22, hh * 0.82)], z + 0.012, "A89AA6")
	tower.call(0.0, 0.2, 1.1, 0.36, "E9E6E4", "B98C93")
	tower.call(-0.42, 0.13, 0.86, 0.42, "E2E0E1", "7F93B4")
	tower.call(0.42, 0.13, 0.92, 0.42, "E2E0E1", "7F93B4")
	var wall := func(x0: float, x1: float, hh: float, z: float, col: String) -> void:
		cut.call([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, hh), Vector2(x0, hh)], z, col)
		var k := 0
		var x := x0
		while x < x1 - 0.05:
			cut.call([Vector2(x, hh), Vector2(x + 0.07, hh), Vector2(x + 0.07, hh + 0.07), Vector2(x, hh + 0.07)], z, col)
			x += 0.14
			k += 1
	wall.call(-0.84, 0.84, 0.42, 0.6, "EFECE8")
	tower.call(-0.86, 0.13, 0.68, 0.66, "F3F0EB", "B98C93")
	tower.call(0.86, 0.13, 0.68, 0.66, "F3F0EB", "B98C93")
	cut.call([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.13, 0.22), Vector2(0.07, 0.32), Vector2(-0.07, 0.32), Vector2(-0.13, 0.22)], 0.625, "B98E78")
	# Paper trees and a dragon's back at the side.
	for q in [[-1.6, 0.5, 0.75], [-1.25, 0.42, 0.95], [1.35, 0.5, 0.8], [1.7, 0.42, 0.98], [-1.75, 0.34, 1.08]]:
		for j in 3:
			var w: float = q[1] * (0.42 - j * 0.1)
			cut.call([Vector2(q[0] - w, q[1] * (0.2 + j * 0.32)), Vector2(q[0] + w, q[1] * (0.2 + j * 0.32)), Vector2(q[0], q[1] * (0.75 + j * 0.3))], q[2] + j * 0.004, ["A9BFA4", "B2C7AC", "BBCEB4"][j])
		cut.call([Vector2(q[0] - 0.025, 0), Vector2(q[0] + 0.025, 0), Vector2(q[0] + 0.025, q[1] * 0.24), Vector2(q[0] - 0.025, q[1] * 0.24)], q[2] - 0.004, "B59A80")


## A staircase of piled books in faded cloth, going up to the right, with
## wooden mice climbing it.
func _stairs() -> void:
	start()
	for k in 5:
		var x := 1.75 + k * 0.78
		var n := 2 + k * 2
		var y := bed_y
		for j in n:
			var t := rng.randf_range(0.1, 0.15)
			book(Vector3(x + rng.randf_range(-0.03, 0.03), y, -3.6 - k * 0.12 + rng.randf_range(-0.04, 0.04)), Vector3(0.92, t, 0.72), rng.randf_range(-0.06, 0.06), Color(CLOTHS[(j * 2 + k * 3) % 6]), 1.0, false)
			y += t
		_step_top.append(Vector3(x, y, -3.55 - k * 0.12))
	solid()
	_mouse(_step_top[0] + Vector3(0.0, 0, 0.05), 0.15, "BFA58C")
	_mouse(_step_top[2] + Vector3(-0.05, 0, 0.05), 0.1, "A79A93")


var _step_top: Array[Vector3] = []


func _mouse(p: Vector3, yaw: float, key: String) -> void:
	var xf := at(p, yaw)
	sph(Vector3(0.26, 0.17, 0.17), xf * Vector3(0, 0.085, 0), key, 14, xf.basis)
	sph(Vector3(0.16, 0.13, 0.13), xf * Vector3(0.15, 0.12, 0), key, 12, xf.basis)
	sph(Vector3.ONE * 0.022, xf * Vector3(0.232, 0.115, 0), "D98A80", 6)
	for z in [-1.0, 1.0]:
		sph(Vector3(0.025, 0.09, 0.08), xf * Vector3(0.11, 0.195, z * 0.055), "E2B8A8", 10, xf.basis)
		sph(Vector3.ONE * 0.016, xf * Vector3(0.208, 0.145, z * 0.036), "3B4048", 6)
	var prev := xf * Vector3(-0.12, 0.05, 0)
	for k in 5:
		var q := xf * Vector3(-0.17 - k * 0.05, 0.03 + 0.02 * sin(k * 1.4), 0.02 * sin(k * 1.7))
		beam(prev, q, 0.007, "D9A79A", 5)
		prev = q


## The armchair, a blanket over its arm, a lamp beside it.
func _armchair(p: Vector3) -> void:
	var c := "7F9BA6"
	cushion(p + Vector3(0, 0.35, 0.15), Vector3(2.0, 0.62, 1.7), "8FAAB3", "7F9BA6", 2)
	start()
	bb(Vector3(2.9, 0.5, 2.0), at(p + Vector3(0, 0.32, 0)), Color(c), 0.09)
	bb(Vector3(2.5, 2.6, 0.5), Transform3D(Basis(Vector3.RIGHT, -0.1), p + Vector3(0, 1.75, -0.82)), Color(c), 0.16)
	for s in [-1.0, 1.0]:
		bb(Vector3(0.5, 1.2, 2.0), at(p + Vector3(s * 1.25, 0.85, 0.05)), Color(c).lightened(0.04), 0.14)
		bb(Vector3(0.14, 0.14, 0.14), at(p + Vector3(s * 1.2, 0.05, 0.85)), Color("8A5E3C"), 0.02)
	# The blanket: squares in soft colours, over the left arm.
	for i in 5:
		for j in 4:
			bb(Vector3(0.12, 0.016, 0.24) if false else Vector3(0.018, 0.2, 0.24), at(p + Vector3(-1.512, 1.3 - j * 0.2, -0.45 + i * 0.245)), Color(["E6CF9A", "D9A79A", "BDAECB", "F1E6CF"][(i + j * 2) % 4]), 0.004)
		bb(Vector3(0.52, 0.018, 0.24), at(p + Vector3(-1.25, 1.462, -0.45 + i * 0.245)), Color(["D9A79A", "F1E6CF", "E6CF9A", "BDAECB"][i % 4]), 0.004)
	solid()
	cushion(p + Vector3(0.35, 0.95, -0.35), Vector3(0.9, 0.35, 0.8), "E6CF9A", "D9A79A", 4)
	bear(p + Vector3(-0.35, 0.95, 0.0), 1.05, -0.35, "B98A58", "5E9BC0")
	# The lamp: a brass stand, a warm paper shade.
	var l := p + Vector3(2.2, 0, -0.5)
	cyl(0.34, 0.06, l + Vector3(0, 0.03, 0), "B98F4A", 22)
	cyl(0.035, 4.0, l + Vector3(0, 2.0, 0), "B98F4A", 10)
	cyl(0.72, 0.85, l + Vector3(0, 4.2, 0), "FCE9BE", 24, 0.42)
	cyl(0.73, 0.04, l + Vector3(0, 3.78, 0), "E3B267", 24)


func _far_side() -> void:
	bookcase(Vector3(-5.6, bed_y, WALL_Z + 0.55), 4.2, 4.4, 4)
	# The window's far neighbour: a clock on the wall, a framed picture or two.
	framed(Vector3(0.9, bed_y + 3.7, WALL_Z + 0.03), Vector2(1.5, 1.1), 2)
	framed(Vector3(-0.9, bed_y + 3.9, WALL_Z + 0.03), Vector2(1.0, 1.3), 1)
	# A rolling ladder against the bookcase.
	start()
	for s in [-1.0, 1.0]:
		bb(Vector3(0.07, 3.9, 0.07), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(-4.2 + s * 0.26, bed_y + 1.92, WALL_Z + 1.55)), Color("C99A60"), 0.015)
	for k in 8:
		var y := 0.35 + k * 0.45
		bb(Vector3(0.5, 0.05, 0.08), at(Vector3(-4.2, bed_y + y, WALL_Z + 1.55 - (y - 1.92) * 0.203)), Color("DAB07A"), 0.012)
	solid()
	start()
	for q in [[-3.3, -6.6, 4], [-5.4, -4.6, 5], [-6.4, -3.3, 3], [-4.4, -3.4, 2]]:
		var y := bed_y
		for j in int(q[2]):
			var t := rng.randf_range(0.11, 0.17)
			book(Vector3(q[0], y, q[1]), Vector3(1.15, t, 0.85), rng.randf_range(-0.25, 0.25), Color(CLOTHS[(j + int(q[2])) % 6]), 1.0, false)
			y += t
	solid()
	rocket(Vector3(-3.3, bed_y + 0.56, -6.6), 0.9)


func _front() -> void:
	_music_box(Vector3(-2.95, bed_y, 1.75))
	_spectacles(Vector3(0.85, bed_y + 0.022, 1.62), -0.3)
	for q in [[1.95, 2.1, 0.5, "3B82CC"], [3.7, 1.2, 1.3, "55B266"], [-2.1, 2.2, 2.6, "E0483A"]]:
		crayon(Vector3(q[0], bed_y, q[1]), q[2], q[3], 1.2)
	start()
	book(Vector3(3.95, bed_y, 2.1), Vector3(0.95, 0.12, 0.7), 0.5, Color("7C55A8"))
	book(Vector3(3.9, bed_y + 0.12, 2.1), Vector3(0.8, 0.1, 0.62), 0.2, Color("E2A52F"))
	book(Vector3(-4.1, bed_y, 1.5), Vector3(0.95, 0.13, 0.7), -0.4, Color("2C8C93"))
	solid()


## A round music box, its lid off, a dancer on it.
func _music_box(p: Vector3) -> void:
	cyl(0.36, 0.3, p + Vector3(0, 0.15, 0), "E9B7AE", 26)
	cyl(0.38, 0.03, p + Vector3(0, 0.02, 0), "E3B23C", 26)
	cyl(0.38, 0.03, p + Vector3(0, 0.3, 0), "E3B23C", 26)
	for k in 8:
		var a := TAU * k / 8.0
		sph(Vector3.ONE * 0.055, p + Vector3(cos(a) * 0.36, 0.16, sin(a) * 0.36), "FBF3DF", 8)
	beam(p + Vector3(0.36, 0.12, 0), p + Vector3(0.52, 0.12, 0), 0.012, "B98F4A", 6)
	beam(p + Vector3(0.52, 0.06, 0), p + Vector3(0.52, 0.2, 0), 0.02, "B98F4A", 6)
	var before: int = m.get_child_count()
	var c := p + Vector3(0, 0.32, 0)
	cyl(0.24, 0.02, c + Vector3(0, 0.01, 0), "F7EAD6", 22)
	beam(c + Vector3(0, 0.02, 0), c + Vector3(0, 0.22, 0), 0.012, "F0CBA4", 6)
	beam(c + Vector3(0, 0.2, 0), c + Vector3(0.12, 0.11, 0.02), 0.011, "F0CBA4", 6)
	cyl(0.15, 0.05, c + Vector3(0, 0.23, 0), "F3C3CF", 18, 0.04)
	cyl(0.03, 0.1, c + Vector3(0, 0.3, 0), "E58FA6", 10, 0.036)
	sph(Vector3.ONE * 0.075, c + Vector3(0, 0.395, 0), "F0CBA4", 12)
	sph(Vector3.ONE * 0.045, c + Vector3(-0.012, 0.44, 0), "8A5E3C", 8)
	for s in [-1.0, 1.0]:
		beam(c + Vector3(0, 0.335, s * 0.03), c + Vector3(0.03, 0.42, s * 0.11), 0.009, "F0CBA4", 5)
		beam(c + Vector3(0.03, 0.42, s * 0.11), c + Vector3(0.02, 0.5, s * 0.02), 0.009, "F0CBA4", 5)
	turning(before, c, 1.6)


func _spectacles(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	for s in [-1.0, 1.0]:
		ring(xf * Vector3(s * 0.25, 0.2, 0), 0.19, 0.02, "7A4A3C", xf.basis * Basis(Vector3.RIGHT, PI / 2.0))
		beam(xf * Vector3(s * 0.44, 0.25, 0), xf * Vector3(s * 0.46, 0.2, -0.75), 0.016, "7A4A3C", 6)
		beam(xf * Vector3(s * 0.46, 0.2, -0.75), xf * Vector3(s * 0.46, 0.02, -0.92), 0.016, "7A4A3C", 6)
	beam(xf * Vector3(-0.07, 0.25, 0), xf * Vector3(0.07, 0.25, 0), 0.018, "7A4A3C", 6)
