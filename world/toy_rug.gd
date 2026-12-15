## Rug river, the Toy room's first place: a blue rug with a river printed on it,
## crossed between two rows of piled books. On the left a castle of blocks with
## a bear watching over it, a toy chest; on the right a low play table with a
## wooden railway, its train running round a village; the bookcase, the bed and
## the wall behind. Crayons and a drawing, rings and a ball lie in front.
## The train runs round while a card runs a test (LevelView "spin").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.2
const RUG_Z := [-7.4, 3.6]
const RUG_W := 1.16                 # half its width
# Old, sun-paled blocks: the bright ones are the bridges' pieces.
const CASTLE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB"]
const BLUES := ["5FAFD6", "6AB9DD", "57A6CF"]


func build() -> void:
	m.flat_shapes = false
	rng.seed = 314
	near_z = 6.4
	sun_patch(Vector2(-3.4, 2.5), Vector2(2.5, 0.35), Vector2(-1.0, -2.3), 2, 2)
	sun_patch(Vector2(1.5, -2.9), Vector2(2.7, 0.35), Vector2(-1.1, -2.6), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z)
	_rug()
	_books()
	toy_road()
	_road_toys()
	_castle()
	_play_table()
	_far_side()
	_front()


func water_args() -> Array:
	return []


## The blue rug: a woven border, bands of water with stitched waves, fish, lily
## pads, and tassels at both ends.
func _rug() -> void:
	var y := bed_y + 0.016
	var z0: float = RUG_Z[0]
	var z1: float = RUG_Z[1]
	start()
	bb(Vector3(2.0 * RUG_W, 0.016, z1 - z0), at(Vector3(0, bed_y + 0.008, (z0 + z1) / 2.0)), Color("3C7FA8"), 0.006)
	solid()
	start()
	sunlit(rect(Rect2(-RUG_W + 0.02, z0 + 0.02, 2.0 * RUG_W - 0.04, z1 - z0 - 0.04)), y + 0.001, Color("F2E6C4"))
	sunlit(rect(Rect2(-RUG_W + 0.06, z0 + 0.06, 2.0 * RUG_W - 0.12, z1 - z0 - 0.12)), y + 0.003, Color("4E9A63"))
	# Printed banks: the river winds a little between them.
	var n := 44
	var L := func(z: float) -> float: return -RUG_W + 0.2 + 0.05 * sin(z * 2.1) + 0.03 * sin(z * 5.0 + 1.0)
	var R := func(z: float) -> float: return RUG_W - 0.2 + 0.05 * sin(z * 1.8 + 2.0) + 0.03 * sin(z * 4.3)
	for k in n:
		var a := lerpf(z0 + 0.08, z1 - 0.08, float(k) / n)
		var b := lerpf(z0 + 0.08, z1 - 0.08, float(k + 1) / n)
		for q in [[0.045, "F0DDA6", 0.005], [0.0, BLUES[(k / 2) % 3], 0.007]]:
			sunlit(PackedVector2Array([Vector2(L.call(a) - q[0], a), Vector2(R.call(a) + q[0], a), Vector2(R.call(b) + q[0], b), Vector2(L.call(b) - q[0], b)]), y + q[2], Color(q[1]))
	# Stitched waves.
	for k in 74:
		var z := rng.randf_range(z0 + 0.3, z1 - 0.3)
		var x := rng.randf_range(-0.72, 0.6)
		var c := Color("A9DCEF") if k % 3 else Color("3F8FBC")
		for j in 4:
			var xa := x + j * 0.05
			var ya := 0.022 * (1 if j % 2 else -1)
			flat(PackedVector2Array([Vector2(xa, z + ya - 0.006), Vector2(xa + 0.05, z - ya - 0.006), Vector2(xa + 0.05, z - ya + 0.006), Vector2(xa, z + ya + 0.006)]), y + 0.0105, c)
	# Fish, swimming down the rug.
	for f in [[-0.35, 1.5, 0.3, "F0803C"], [0.42, 0.95, 1.9, "F5B82E"], [0.2, -1.2, 1.2, "F0803C"], [-0.5, -1.9, 2.2, "E0483A"], [0.5, -3.0, 0.8, "F5B82E"],
			[-0.2, -3.9, 1.7, "F0803C"], [0.35, -5.2, 1.3, "E0483A"], [-0.5, -5.8, 0.5, "F5B82E"], [0.3, 2.6, 1.4, "E0483A"]]:
		var c := Vector2(f[0], f[1])
		var d := Vector2.from_angle(f[2])
		var p := Vector2(-d.y, d.x)
		disc(c, Vector2(0.13, 0.065), y + 0.012, Color(f[3]), 12, f[2])
		flat(PackedVector2Array([c - d * 0.1, c - d * 0.2 + p * 0.07, c - d * 0.2 - p * 0.07]), y + 0.012, Color(f[3]).darkened(0.1))
		for s in [-0.02, 0.035]:
			flat(PackedVector2Array([c + d * s + p * 0.058, c + d * (s + 0.02) + p * 0.056, c + d * (s + 0.02) - p * 0.056, c + d * s - p * 0.058]), y + 0.0135, Color(CREAM))
		disc(c + d * 0.085 + p * 0.02, Vector2(0.014, 0.014), y + 0.0135, Color("2B2624"), 6)
	for q in [[-0.72, 0.8], [-0.62, 0.62], [0.74, -0.75], [0.7, 1.9], [-0.7, -2.9], [0.66, -4.1], [-0.68, -4.7], [-0.75, 2.4]]:
		var c := Vector2(q[0], q[1])
		disc(c, Vector2(0.085, 0.085), y + 0.012, Color("5CB36A"), 12)
		flat(PackedVector2Array([c, c + Vector2(0.09, 0.02), c + Vector2(0.08, 0.055)]), y + 0.013, Color("6AB9DD"))
		disc(c + Vector2(-0.02, -0.01), Vector2(0.028, 0.028), y + 0.0135, Color("F6B6C6"), 7)
	# Flowers on the green edges.
	for k in 60:
		var s := -1.0 if k % 2 else 1.0
		var c := Vector2(s * (RUG_W - rng.randf_range(0.075, 0.12)), lerpf(z0 + 0.2, z1 - 0.2, (k + rng.randf() * 0.6) / 60.0))
		disc(c, Vector2(0.018, 0.018), y + 0.0075, Color(["FBF6EA", "F5B82E", "F28482"][k % 3]), 6)
	# Tassels.
	for e in [[z1, 1.0], [z0, -1.0]]:
		for k in 46:
			var x := lerpf(-RUG_W + 0.02, RUG_W - 0.04, k / 45.0)
			var j := rng.randf_range(-0.012, 0.012)
			flat(PackedVector2Array([Vector2(x, e[0]), Vector2(x + 0.022, e[0]), Vector2(x + 0.02 + j, e[0] + e[1] * 0.13), Vector2(x + 0.002 + j, e[0] + e[1] * 0.13)]), bed_y + 0.006, Color("F2E6C4"))
	done(true)


func _books() -> void:
	start()
	var top := top_at(1.0) - 0.032
	book_pile(-half, -1.0, 1.34, 0.96, top, [0.17, 0.11, 0.14, 0.1, 0.16], ["2F6FAE", "E2A52F", "3F9466", "C5453F", "7C55A8"], ["SHIPS AND THE SEA", "", "DINOSAURS", "", "THE BIG BOOK OF BRIDGES"])
	book_pile(half, 1.0, 1.36, 0.96, top, [0.12, 0.17, 0.1, 0.15, 0.13], ["D8693F", "2C8C93", "B83E6B", "E2A52F", "2F6FAE"], ["", "TRAINS", "", "ANIMALS A TO Z", "STARS AND PLANETS"])
	var x := half + 1.42
	var k := 0
	while x < half + 7.6:
		for side in [-1.0, 1.0]:
			var hs := []
			var cs := []
			for j in 4 + (k % 3):
				hs.append(rng.randf_range(0.09, 0.17))
				cs.append(COVERS[(k * 3 + j * 5 + (2 if side > 0.0 else 0)) % COVERS.size()])
			book_pile(side * x, side, 1.3, 0.94, top, hs, cs)
			k += 1
		x += 1.36
	solid()


## Along the road: cones, a toy signal, round signs, posts where the bridge starts.
func _road_toys() -> void:
	var y := top_at(1.0) - 0.03
	start()
	for side in [-1.0, 1.0]:
		for z in [-0.35, 0.35]:
			# The bridge's end posts: a striped block with a ball on it.
			var p := Vector3(side * (half + 0.08), y, z)
			for k in 3:
				bb(Vector3(0.1, 0.055, 0.1), at(p + Vector3(0, 0.0275 + k * 0.055, 0)), Color("E0483A" if k % 2 == 0 else CREAM), 0.01)
	solid()
	for side in [-1.0, 1.0]:
		for z in [-0.35, 0.35]:
			sph(Vector3.ONE * 0.085, Vector3(side * (half + 0.08), y + 0.2, z), "F5B82E", 12)
	for q in [[-1.62, -0.36], [-1.84, 0.37], [1.7, 0.37], [2.0, -0.36], [2.3, 0.37]]:
		_cone(Vector3(q[0], y, q[1]))
	# The signal.
	var s := Vector3(-2.15, y, -0.37)
	cyl(0.05, 0.02, s + Vector3(0, 0.01, 0), "3B4048", 12)
	cyl(0.012, 0.3, s + Vector3(0, 0.16, 0), "FBF3DF", 8)
	box(Vector3(0.07, 0.2, 0.06), s + Vector3(0, 0.4, 0), "3B4048")
	for k in 3:
		cyl(0.022, 0.012, s + Vector3(0, 0.46 - k * 0.06, 0.034), ["8E3A34", "8C7330", "58D070"][k], 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	for q in [[1.5, -0.38, "3B82CC"], [-2.7, 0.38, "E0483A"]]:
		var p := Vector3(q[0], y, q[1])
		cyl(0.045, 0.016, p + Vector3(0, 0.008, 0), "E2BA85", 12)
		cyl(0.01, 0.24, p + Vector3(0, 0.12, 0), "E2BA85", 8)
		cyl(0.062, 0.014, p + Vector3(0, 0.28, 0), CREAM, 16, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		cyl(0.052, 0.018, p + Vector3(0, 0.28, 0), q[2], 16, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
		if q[2] == "3B82CC":
			box(Vector3(0.05, 0.014, 0.004), p + Vector3(-0.006, 0.28, 0.0105), CREAM, 0.0, false)
			prism([Vector2(0.012, -0.022), Vector2(0.04, 0.0), Vector2(0.012, 0.022)], 0.004, Transform3D(Basis(), p + Vector3(0, 0.28, 0.0105)), CREAM, false)
		else:
			box(Vector3(0.07, 0.018, 0.004), p + Vector3(0, 0.28, 0.0105), CREAM, 0.0, false)


func _cone(p: Vector3) -> void:
	box(Vector3(0.09, 0.012, 0.09), p + Vector3(0, 0.006, 0), "F07F3A")
	cyl(0.035, 0.05, p + Vector3(0, 0.035, 0), "F07F3A", 10, 0.025)
	cyl(0.025, 0.025, p + Vector3(0, 0.072, 0), CREAM, 10, 0.019)
	cyl(0.019, 0.035, p + Vector3(0, 0.102, 0), "F07F3A", 10, 0.008)


## The castle of blocks, behind the books on the left.
func _castle() -> void:
	var c := Vector3(-3.0, bed_y, -3.1)
	var s := 0.27
	start()
	# Two front towers, a gate between them, a high keep behind.
	for q in [[-0.95, 0.35, 5, 0], [0.85, 0.35, 5, 2], [-0.75, -0.75, 6, 3], [0.7, -0.75, 6, 1]]:
		for k in q[2]:
			for i in 2:
				for j in 2:
					wood_block(c + Vector3(q[0] + (i - 0.5) * s, k * s, q[1] + (j - 0.5) * s), Vector3(s, s, s) * 0.985, 0.0,
						CASTLE[(q[3] + k * 2 + i + j * 3) % 5] if (k + i * 2 + j) % 3 == 0 else BEECH_WOOD[(k + i + j) % 3])
		for i in 2:
			for j in 2:
				wood_block(c + Vector3(q[0] + (i - 0.5) * s * 1.35, q[2] * s, q[1] + (j - 0.5) * s * 1.35), Vector3(0.14, 0.15, 0.14), 0.0, "E2BA85")
	for k in 3:
		for i in 4:
			if k < 2 and i in [1, 2]:
				continue
			wood_block(c + Vector3(-0.46 + i * 0.28, k * s, 0.35), Vector3(0.275, s * 0.985, 0.25), 0.0, CASTLE[(k + i * 2) % 5])
	for k in 4:
		for i in 4:
			wood_block(c + Vector3(-0.46 + i * 0.3, k * s, -0.8), Vector3(0.295, s * 0.985, 0.27), 0.0, "E2BA85" if (i + k) % 2 else CASTLE[(k * 2 + i) % 5])
	solid()
	# Pointed roofs, and flags.
	for q in [[-0.95, 0.35, 5, "3B82CC", "F5B82E"], [0.85, 0.35, 5, "3B82CC", "F5B82E"], [-0.75, -0.75, 6, "E0483A", "55B266"], [0.7, -0.75, 6, "E0483A", "55B266"]]:
		var p := c + Vector3(q[0], q[2] * s + 0.15, q[1])
		cyl(0.3, 0.46, p + Vector3(0, 0.23, 0), q[3], 18, 0.012)
		cyl(0.008, 0.26, p + Vector3(0, 0.56, 0), "B98650", 6)
		prism([Vector2(0, 0), Vector2(0.17, 0.05), Vector2(0, 0.11)], 0.008, Transform3D(Basis(), p + Vector3(0.006, 0.57, 0)), q[4])
	bear(Vector3(-5.0, bed_y, -2.9), 1.45, 0.45)


## The play table on the right: a village inside a ring of railway.
func _play_table() -> void:
	var c := Vector3(3.15, -0.2, -3.3)
	start()
	bb(Vector3(3.7, 0.09, 3.5), at(c + Vector3(0, -0.045, 0)), Color("DDB27C"), 0.03)
	for x in [-1.7, 1.7]:
		for z in [-1.6, 1.6]:
			bb(Vector3(0.18, 0.48, 0.18), at(Vector3(c.x + x, bed_y + 0.24, c.z + z)), Color("C99A60"), 0.03)
	# A green felt mat with a pond.
	bb(Vector3(3.45, 0.012, 3.25), at(c + Vector3(0, 0.006, 0)), Color("8CC474"), 0.004)
	solid()
	start()
	disc(Vector2(c.x - 0.5, c.z + 0.42), Vector2(0.4, 0.24), c.y + 0.0135, Color("F0DDA6"), 18)
	disc(Vector2(c.x - 0.5, c.z + 0.42), Vector2(0.35, 0.2), c.y + 0.0145, Color("6AB9DD"), 18)
	flat(rect(Rect2(c.x - 0.9, c.z - 0.08, 1.9, 0.14)), c.y + 0.0135, Color("D9CDB2"))
	done()
	var r := 1.4
	round_track(c + Vector3(0, 0.012, 0), r)
	for q in [[-0.62, -0.42, 0.1, "FBF3DF", "E0483A"], [0.0, -0.55, 0.0, "F5B82E", "3B82CC"], [0.62, -0.42, -0.12, "F6C9B8", "55A35C"],
			[0.5, 0.42, 0.2, "BFE0EA", "8E62C4"]]:
		toy_house(c + Vector3(q[0], 0.012, q[1]), q[2], q[3], q[4], 0.42, 0.32, 0.3)
	# A church with a spire.
	toy_house(c + Vector3(0.02, 0.012, 0.36), 0.0, "FBF3DF", "3B82CC", 0.34, 0.28, 0.28, false)
	start()
	wood_block(c + Vector3(-0.22, 0.012, 0.36), Vector3(0.16, 0.5, 0.16), 0.0, "FBF3DF")
	solid()
	cyl(0.13, 0.34, c + Vector3(-0.22, 0.68, 0.36), "3B82CC", 4, 0.005, Basis(Vector3.UP, PI / 4.0))
	for q in [[-0.95, 0.05, 1.0, false], [0.95, 0.0, 1.1, false], [-0.3, -0.88, 0.9, true], [0.35, -0.9, 1.1, false], [-0.85, 0.75, 0.9, true], [0.85, 0.7, 1.0, true],
			[-1.6, -1.45, 1.4, false], [1.6, -1.4, 1.2, false], [-1.58, 1.3, 1.2, true], [1.55, 1.42, 1.3, false], [-1.62, -1.1, 1.0, true]]:
		toy_tree(c + Vector3(q[0], 0.012, q[1]), q[2], ["55A35C", "6DB567", "489451"][int(q[2] * 10.0) % 3], q[3])
	# The train, heading round: one node turning about the table's middle.
	var before: int = m.get_child_count()
	var y := 0.034
	var put := func(back: float, what: String, key: String) -> void:
		var a := 0.9 + back / r
		var p := c + Vector3(cos(a) * r, y, sin(a) * r)
		var yaw := atan2(cos(a), sin(a))    # along the circle, toward smaller angles
		if what == "engine":
			toy_engine(p, yaw, key, 1.15)
		else:
			toy_wagon(p, yaw, key, what, 1.15)
	put.call(0.0, "engine", "D8443C")
	put.call(0.4, "blocks", "F5B82E")
	put.call(0.74, "logs", "55B266")
	put.call(1.08, "", "3B82CC")
	turning(before, c, 0.42)


func _far_side() -> void:
	bookcase(Vector3(-3.9, bed_y, WALL_Z + 0.55), 3.6, 4.6, 4)
	# The toy chest, its lid open, toys looking out.
	var t := Vector3(-0.9, bed_y, WALL_Z + 0.75)
	start()
	bb(Vector3(1.9, 0.85, 0.95), at(t + Vector3(0, 0.46, 0)), Color("8DB9D2"), 0.04)
	bb(Vector3(1.98, 0.09, 1.03), at(t + Vector3(0, 0.06, 0)), Color(CREAM), 0.02)
	for x in [-0.6, 0.0, 0.6]:
		bb(Vector3(0.12, 0.8, 0.02), at(t + Vector3(x, 0.47, 0.48)), Color("F4E2B4"), 0.008)
	bb(Vector3(1.96, 0.08, 1.0), Transform3D(Basis(Vector3.RIGHT, -1.25), t + Vector3(0, 1.36, -0.42)), Color("F4E2B4"), 0.03)
	solid()
	beach_ball(t + Vector3(-0.45, 0.7, 0.05), 0.33)
	bear(t + Vector3(0.35, 0.55, 0.0), 0.75, 0.2, "8A6A4E", "55B266")
	# The bed along the right: frame, mattress, a folded quilt.
	var b := Vector3(6.6, bed_y, WALL_Z + 2.2)
	start()
	for x in [-1.75, 1.75]:
		for z in [-2.0, 2.0]:
			bb(Vector3(0.22, 1.5 if z > 0.0 else 2.6, 0.22), at(b + Vector3(x, 0.75 if z > 0.0 else 1.3, z)), Color("FAF4E6"), 0.04)
	bb(Vector3(3.6, 0.35, 4.1), at(b + Vector3(0, 0.95, 0)), Color("FAF4E6"), 0.04)
	bb(Vector3(3.4, 0.4, 3.9), at(b + Vector3(0, 1.28, 0)), Color("F2EEE4"), 0.1)
	for i in 6:
		for j in 5:
			bb(Vector3(0.6, 0.06, 0.6), at(b + Vector3(-1.5 + i * 0.6, 1.5, -0.6 + j * 0.6)), Color(["8FC7D8", "F6D27A", "F4A896", "A8D3A0", "FBF3DF"][(i * 2 + j) % 5]), 0.03)
	solid()
	beanbag(Vector3(1.75, bed_y, -7.7), Vector3(1.5, 1.05, 1.4), "7FB5B0", -0.35)
	dinosaur(Vector3(-1.75, bed_y, -5.6), -0.35, 1.25)
	rocket(Vector3(-5.6, bed_y, -5.6), 1.5)
	robot(Vector3(4.6, bed_y, -6.2), -0.35, 1.2)
	drum(Vector3(2.9, bed_y, -6.6), 1.15)
	framed(Vector3(-0.6, bed_y + 4.1, WALL_Z + 0.03), Vector2(1.5, 1.1), 0)
	framed(Vector3(1.4, bed_y + 4.3, WALL_Z + 0.03), Vector2(1.0, 1.3), 1)
	framed(Vector3(3.1, bed_y + 4.0, WALL_Z + 0.03), Vector2(1.4, 1.0), 2)


func _jigsaw(p: Vector3, yaw: float, key: String) -> void:
	start()
	var xf := at(p, yaw)
	bb(Vector3(0.18, 0.024, 0.18), xf * Transform3D(Basis(), Vector3(0, 0.012, 0)), Color(key), 0.006)
	solid()
	for q in [[0.105, 0.0], [0.0, 0.105]]:
		cyl(0.032, 0.024, xf * Vector3(q[0], 0.012, q[1]), key, 12)


func _front() -> void:
	# Left: a drawing and the crayons that made it.
	var p := Vector3(-2.35, bed_y, 1.35)
	start()
	var xf := at(p, 0.25)
	var sheet := func(pts: Array, y: float, col: String) -> void:
		var out := PackedVector2Array()
		for q in pts:
			var v := xf * Vector3(q[0], 0, q[1])
			out.append(Vector2(v.x, v.z))
		flat(out, bed_y + y, Color(col))
	sheet.call([[-0.52, -0.37], [0.52, -0.37], [0.52, 0.37], [-0.52, 0.37]], 0.004, "FDFBF3")
	sheet.call([[-0.5, 0.2], [0.5, 0.16], [0.5, 0.35], [-0.5, 0.35]], 0.006, "8CC474")
	sheet.call([[-0.2, 0.17], [0.24, 0.17], [0.24, 0.35], [-0.2, 0.35]], 0.0075, "7FC0E0")
	sheet.call([[-0.34, 0.12], [0.38, 0.1], [0.38, 0.14], [-0.34, 0.16]], 0.009, "E0483A")
	for x in [-0.3, -0.1, 0.1, 0.3]:
		sheet.call([[x - 0.1, 0.12], [x, -0.02], [x + 0.015, -0.0], [x - 0.08, 0.13]], 0.009, "E0483A")
		sheet.call([[x, -0.02], [x + 0.1, 0.11], [x + 0.08, 0.12], [x - 0.012, 0.0]], 0.009, "E0483A")
	sheet.call([[-0.31, -0.03], [0.31, -0.03], [0.31, 0.0], [-0.31, 0.0]], 0.009, "E0483A")
	done()
	start()
	var sc := xf * Vector3(0.36, 0, -0.22)
	disc(Vector2(sc.x, sc.z), Vector2(0.075, 0.075), bed_y + 0.007, Color("F5B82E"), 12)
	done()
	for q in [[-1.62, 1.2, 0.5, "E0483A"], [-1.75, 1.75, -0.35, "3B82CC"], [-3.1, 1.15, 1.2, "F5B82E"], [-2.9, 1.95, 0.1, "55B266"], [-1.5, 1.5, 2.2, "8E62C4"]]:
		crayon(Vector3(q[0], bed_y, q[1]), q[2], q[3], 1.15)
	# Right: rings, a ball, a few letters.
	stacking_rings(Vector3(1.95, bed_y, 1.25), 1.15)
	beach_ball(Vector3(3.0, bed_y, 1.2), 0.33)
	start()
	var abc := [[1.5, 2.05, 0.3, "E0483A", "A"], [1.95, 2.2, -0.25, "3B82CC", "B"], [2.45, 2.0, 0.15, "55B266", "C"]]
	for q in abc:
		wood_block(Vector3(q[0], bed_y, q[1]), Vector3.ONE * 0.26, q[2], "E2BA85", 0.02)
	solid()
	for q in abc:
		var bs := Basis(Vector3.UP, q[2])
		label(q[4], Vector3(q[0], bed_y + 0.13, q[1]) + bs * Vector3(0, 0, 0.134), bs * Vector3.BACK, 150, Color(q[3]))
	# On the rug: a boat sailing up the river, a duck.
	toy_boat(Vector3(-0.4, bed_y + 0.028, -4.9), 0.5, "E0483A", 1.35)
	rubber_duck(Vector3(0.42, bed_y + 0.028, -1.5), 2.7, 0.9)
	for q in [[0.72, -2.3, 2.5, 0.4], [0.5, -2.75, 2.6, 0.4]]:
		rubber_duck(Vector3(q[0], bed_y + 0.028, q[1]), q[2], q[3])
	# Marbles that rolled off, a few jigsaw pieces.
	for q in [[-1.5, 0.75, "3B82CC"], [-1.42, 0.92, "55B266"], [-1.66, 0.94, "E0483A"], [1.45, 0.8, "8E62C4"]]:
		sph(Vector3.ONE * 0.09, Vector3(q[0], bed_y + 0.045, q[1]), q[2], 12)
	for q in [[3.5, 2.1, 0.4, "8CC3DC"], [3.75, 2.2, 1.1, "8CC474"], [3.55, 2.42, -0.3, "F5B82E"]]:
		_jigsaw(Vector3(q[0], bed_y, q[1]), q[2], q[3])
