## Under the bed, the Toy room's sixth place: a railway between two piles of
## board games, in the low space under a child's bed. The bed's rail and the
## patchwork quilt hang over the whole track, so no bridge can stand tall.
## Round about lies what ends up under beds: marbles, a sock, slippers, a
## jigsaw, a torch still shining, boxes; in the skirting lives a mouse, and a
## clockwork one runs along the wall while a card runs a test ("glide").
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -7.6
## The bed's underside (the scenario's ceiling), its front and back edge.
const UNDER := 0.46
const BED_Z := [-4.9, 0.66]
const BED_X := 5.4
const PALE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB", "E3BC9A"]
const QUILT := ["C9D8DC", "E9D9BE", "D8B9B4", "BFD0B8", "CFC3DC", "F1E9DA"]
const GAMES := [["LUDO", "C5554C"], ["SNAKES AND LADDERS", "4F8F6A"], ["PIRATE ISLAND", "3F77A8"], ["DRAUGHTS", "D59B3C"],
	["THE GREAT RACE", "8163A6"], ["DOMINOES", "2F8C90"], ["TREASURE", "C9703F"]]


func build() -> void:
	facets()
	rng.seed = 606
	near_z = 6.6
	sun_patch(Vector2(-3.4, 2.6), Vector2(2.6, -0.3), Vector2(0.9, -2.0), 2, 2)
	sun_patch(Vector2(1.2, 2.2), Vector2(2.6, -0.3), Vector2(0.9, -2.0), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "C6D3DE")
	_bedside_rug()
	for side in [-1.0, 1.0]:
		_games(side)
	toy_rails()
	_lineside()
	_bed()
	_under()
	_mouse_hole(Vector3(0.75, bed_y, WALL_Z + 0.09))
	_clockwork_mouse(Vector3(-3.2, bed_y, -4.1))
	_front()


func water_args() -> Array:
	return []


## A striped bedside rug, its fringe toward us, half under the bed.
func _bedside_rug() -> void:
	start()
	var cols := ["8FA9B8", "DCD3BE", "A9BFC4", "DCD3BE", "B7A9C2", "DCD3BE", "A9BFC4", "DCD3BE"]
	var z := -2.3
	for k in cols.size():
		sunlit(rect(Rect2(-1.62, z, 3.24, 0.42)), bed_y + 0.012, Color(cols[k]))
		z += 0.42
	for k in 46:
		var x := -1.6 + k * 0.071
		flat(rect(Rect2(x, z, 0.03, 0.13 + 0.03 * (k % 3))), bed_y + 0.01, Color("EDE6D4"))
	done(true)


## A bank: board games in their boxes, lids on, one face flat at the gap.
func _games(side: float) -> void:
	var top := top_at(side) - 0.044
	var hh := top - bed_y
	start()
	var signs := []
	for pile in 5:
		var rows: int = [5, 4, 5, 4, 5][pile]
		var y := bed_y
		var x := half + pile * 1.52
		for k in rows:
			var bh := hh / rows
			var off := 0.0 if k == rows - 1 or pile == 0 and k % 2 == 0 else rng.randf_range(0.0, 0.035)
			var g: Array = GAMES[(k * 2 + pile * 3 + (0 if side < 0.0 else 4)) % GAMES.size()]
			var w := 1.48 - off
			var c := Vector3(side * (x + off + w / 2.0), y, 0.0)
			var col := Color(g[1]).lerp(Color("F1E6CF"), 0.12)
			# The box, and the lid over its upper two thirds.
			bb(Vector3(w - 0.03, bh * 0.5, 0.98), at(c + Vector3(0, bh * 0.25, 0)), Color("EDE3CD"), 0.006)
			bb(Vector3(w, bh * 0.72, 1.01), at(c + Vector3(0, bh * 0.635, 0)), col, 0.01)
			# A printed band, and a picture at one end.
			var z := 0.5066
			quad(c + Vector3(-w / 2.0 + 0.03, bh * 0.36, z), Vector3(w - 0.06, 0, 0), Vector3(0, bh * 0.035, 0), Vector3.BACK, Color("F6E9C4"))
			for d in 3:
				quad(c + Vector3(-w / 2.0 + 0.06 + d * 0.085, bh * 0.5, z), Vector3(0.06, 0, 0), Vector3(0, bh * 0.3, 0), Vector3.BACK, Color(["F6E9C4", "F2B64C", "A9CBDc"][d]))
			signs.append([g[0], c + Vector3(0.1, bh * 0.65, z + 0.003), mini(int(bh * 330.0), int(820.0 / String(g[0]).length()))])
			y += bh
	solid()
	for q in signs:
		label(q[0], q[1], Vector3.BACK, q[2], Color("FFF6DC"))


func _lineside() -> void:
	for side in [-1.0, 1.0]:
		var y := top_at(side) - 0.044
		for z in [-0.38, 0.38]:
			start()
			bb(Vector3(0.1, 0.1, 0.1), at(Vector3(side * (half + 0.07), y + 0.05, z)), Color("D9736A"), 0.012)
			bb(Vector3(0.1, 0.05, 0.1), at(Vector3(side * (half + 0.07), y + 0.125, z)), Color(CREAM), 0.012)
			solid()
		# Draughtsmen and dominoes left out on the lids.
		for k in 4:
			cyl(0.055, 0.024, Vector3(side * (2.55 + 0.02 * (k % 2)), y + 0.012 + k * 0.025, 0.4), "C5554C" if k % 2 else "EFE4CC", 16)
		start()
		for k in 5:
			bb(Vector3(0.022, 0.1, 0.055), at(Vector3(side * (3.0 + k * 0.07), y + 0.05, -0.4), 0.06 * k), Color("F6F0E0"), 0.004)
			quad(Vector3(side * (3.0 + k * 0.07) - 0.0115, y + 0.048, -0.425), Vector3(0, 0, 0.05), Vector3(0, 0.004, 0), Vector3.LEFT, Color("4A4F58"))
		solid()


## The bed over it all: legs, side rails, slats, mattress, the quilt hanging
## over the side in patches, pillows, a bear asleep. It casts no shadow: the
## track under it would be dark.
func _bed() -> void:
	var z0: float = BED_Z[0]
	var z1: float = BED_Z[1]
	var zm := (z0 + z1) / 2.0
	var wood := Color("E7D3AE")
	start()
	for x in [-BED_X + 0.14, BED_X - 0.14]:
		for z in [z0 + 0.12, z1 - 0.12]:
			bb(Vector3(0.28, 3.1 if x < 0.0 else 2.5, 0.24), at(Vector3(x, bed_y + (1.55 if x < 0.0 else 1.25), z)), wood, 0.04)
		bb(Vector3(0.14, 1.3 if x < 0.0 else 0.8, z1 - z0 - 0.3), at(Vector3(x, UNDER + (0.75 if x < 0.0 else 0.5), zm)), wood.darkened(0.04), 0.04)
	for z in [z0 + 0.07, z1 - 0.06]:
		bb(Vector3(2.0 * BED_X - 0.4, 0.3, 0.12), at(Vector3(0, UNDER + 0.15, z)), wood, 0.03)
	# A groove along the rail, and its screws.
	quad(Vector3(-BED_X + 0.3, UNDER + 0.05, z1 + 0.0012), Vector3(2.0 * BED_X - 0.6, 0, 0), Vector3(0, 0.012, 0), Vector3.BACK, wood.darkened(0.16))
	for k in 14:
		bb(Vector3(0.3, 0.05, z1 - z0 - 0.2), at(Vector3(-BED_X + 0.7 + k * 0.72, UNDER + 0.07, zm)), Color("D8C096"), 0.01)
	bb(Vector3(2.0 * BED_X - 0.4, 0.55, z1 - z0 - 0.22), at(Vector3(0, UNDER + 0.58, zm)), Color("F2EDE2"), 0.12)
	done(true)
	# The quilt: patches over the top and down the near side, its lower edge
	# in soft waves.
	start()
	var n := 24
	var w := (2.0 * BED_X - 2.6) / n
	var y1 := UNDER + 0.9
	for i in n:
		var x := -BED_X + 2.2 + i * w
		for j in 12:
			quad(Vector3(x, y1, z0 + 0.1 + j * (z1 - z0) / 12.0), Vector3(w, 0, 0), Vector3(0, 0, (z1 - z0) / 12.0), Vector3.UP, Color(QUILT[(i * 2 + j * 3) % 6]))
		var out := func(u: float) -> float: return z1 + 0.05 + 0.035 * sin(u * 2.9)
		var drop := func(u: float) -> float: return UNDER + 0.18 + 0.05 * sin(u * 1.9 + 0.6)
		for j in 3:
			var a := Vector3(x, lerpf(y1, drop.call(x), j / 3.0), out.call(x))
			var b := Vector3(x + w, lerpf(y1, drop.call(x + w), j / 3.0), out.call(x + w))
			var c := Vector3(x + w, lerpf(y1, drop.call(x + w), (j + 1) / 3.0), out.call(x + w))
			var d := Vector3(x, lerpf(y1, drop.call(x), (j + 1) / 3.0), out.call(x))
			var nn := Vector3(-0.1 * cos(x * 2.9), 0.12, 1.0).normalized()
			var col := Color(QUILT[(i * 2 + (12 + j) * 3) % 6])
			_quad4(a, b, c, d, nn, col)
			# Stitches, and a small printed flower on every other patch.
			if (i + j) % 2 == 0:
				var mid := (a + b + c + d) / 4.0 + Vector3(0, 0, 0.012)
				for k in 5:
					var t := TAU * k / 5.0
					_tri_disc(mid + Vector3(cos(t), sin(t), 0) * 0.035, 0.022, col.darkened(0.16))
				_tri_disc(mid + Vector3(0, 0, 0.002), 0.02, Color("F6EBCB"))
			else:
				for k in 5:
					var u0 := a.lerp(b, (k + 0.2) / 5.0) + Vector3(0, -0.02, 0.004)
					var u1 := a.lerp(b, (k + 0.7) / 5.0) + Vector3(0, -0.02, 0.004)
					_quad4(u0, u1, u1 - Vector3(0, 0.007, 0), u0 - Vector3(0, 0.007, 0), nn, col.darkened(0.2))
		# The hem.
		var h0 := Vector3(x, drop.call(x), out.call(x) + 0.004)
		var h1 := Vector3(x + w, drop.call(x + w), out.call(x + w) + 0.004)
		_quad4(h0 + Vector3(0, 0.045, 0), h1 + Vector3(0, 0.045, 0), h1, h0, Vector3.BACK, Color("F7F1E4"))
	done(true)
	for q in [[-4.2, -3.4, "F7F3EA"], [-4.2, -1.2, "DCE6EC"]]:
		cushion(Vector3(q[0], y1 - 0.05, q[1]), Vector3(1.5, 0.5, 2.0), q[2], "C9D3DA", 3)
	bear(Vector3(-3.3, y1, -0.6), 1.2, 0.5, "C9A07A", "9DB9CC")
	book(Vector3(2.4, y1, -1.0), Vector3(1.1, 0.12, 0.8), 0.4, Color("8FB0C4"))


func _tri_disc(c: Vector3, r: float, col: Color) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		var b := TAU * (k + 1) / 6.0
		tri3(c, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, Vector3.BACK, col)


## What lies at the back: boxes, a suitcase, the torch, a jigsaw, dust.
func _under() -> void:
	var y := bed_y
	_suitcase(Vector3(-2.0, y, -4.0), 0.12)
	# Cardboard boxes, one open with toys in it.
	start()
	for q in [[2.5, -4.3, 1.1, 0.8, -0.1, "D9BE93"], [3.8, -4.5, 1.2, 1.0, 0.15, "CDAF82"], [-3.6, -4.4, 1.2, 0.95, -0.1, "CDAF82"]]:
		var xf := at(Vector3(q[0], y, q[1]), q[4])
		bb(Vector3(q[2], q[3], 0.9), xf * Transform3D(Basis(), Vector3(0, q[3] / 2.0, 0)), Color(q[5]), 0.012)
		quad(xf * Vector3(-0.08, 0.0, 0.4512), xf.basis * Vector3(0.16, 0, 0), Vector3(0, q[3], 0), xf.basis * Vector3.BACK, Color("EADBB6"))
		for s in [-1.0, 1.0]:
			bb(Vector3(q[2] * 0.5, 0.014, 0.42), xf * Transform3D(Basis(Vector3.BACK, s * -0.7), Vector3(s * (q[2] / 2.0 + 0.17), q[3] + 0.13, 0)), Color(q[5]).lightened(0.08), 0.004)
	solid()
	for q in [[2.35, 0.92, -4.2, 0.36, "BDAECB"], [2.7, 0.9, -4.1, 0.3, "E6CF9A"], [2.52, 0.96, -4.5, 0.4, "9DB9CC"]]:
		sph(Vector3.ONE * q[3], Vector3(q[0], y + q[1], q[2]), q[4], 14)
	label("WINTER", Vector3(3.75, y + 0.5, -4.035), Vector3.BACK, 150, Color("9A7A52"))
	_jigsaw(Vector2(0.0, -3.6))
	_torch(Vector3(1.75, y, -3.2), 2.75)
	# Dust: pale balls of fluff.
	for q in [[-0.8, -5.6, 0.2], [1.6, -5.9, 0.26], [-1.1, -5.9, 0.14], [2.9, -5.6, 0.18], [-2.9, -5.7, 0.2]]:
		sph(Vector3(1.2, 0.8, 1.0) * q[2], Vector3(q[0], y + q[2] * 0.36, q[1]), "CFCBC8", 7)
		sph(Vector3(0.7, 0.6, 0.8) * q[2], Vector3(q[0] + q[2] * 0.6, y + q[2] * 0.25, q[1] + 0.04), "DAD7D3", 6)


func _suitcase(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	start()
	var col := Color("A88A6C")
	bb(Vector3(1.7, 0.78, 0.62), xf * Transform3D(Basis(), Vector3(0, 0.4, 0)), col, 0.05)
	for x in [-0.5, 0.5]:
		bb(Vector3(0.12, 0.8, 0.64), xf * Transform3D(Basis(), Vector3(x, 0.4, 0)), col.darkened(0.2), 0.03)
		bb(Vector3(0.14, 0.09, 0.03), xf * Transform3D(Basis(), Vector3(x, 0.6, 0.325)), Color("D9BE78"), 0.008)
	for sx in [-1.0, 1.0]:
		for sy in [0.1, 0.7]:
			bb(Vector3(0.16, 0.16, 0.65), xf * Transform3D(Basis(), Vector3(sx * 0.78, sy, 0)), col.darkened(0.28), 0.04)
	bb(Vector3(0.4, 0.05, 0.07), xf * Transform3D(Basis(), Vector3(0, 0.87, 0)), col.darkened(0.3), 0.02)
	for x in [-0.18, 0.18]:
		bb(Vector3(0.05, 0.1, 0.06), xf * Transform3D(Basis(), Vector3(x, 0.82, 0)), col.darkened(0.3), 0.01)
	# Stickers from far places.
	for q in [[-0.15, 0.45, 0.26, 0.16, "9DB9CC"], [0.16, 0.28, 0.2, 0.2, "E6CF9A"], [-0.2, 0.22, 0.18, 0.12, "D9A79A"]]:
		quad(xf * Vector3(q[0] - q[2] / 2.0, q[1] - q[3] / 2.0, 0.3112), xf.basis * Vector3(q[2], 0, 0), Vector3(0, q[3], 0), xf.basis * Vector3.BACK, Color("F6F0E0"))
		quad(xf * Vector3(q[0] - q[2] / 2.0 + 0.015, q[1] - q[3] / 2.0 + 0.015, 0.3118), xf.basis * Vector3(q[2] - 0.03, 0, 0), Vector3(0, q[3] - 0.03, 0), xf.basis * Vector3.BACK, Color(q[4]))
	solid()


## A jigsaw half done on the floor: its picture growing piece by piece.
func _jigsaw(c: Vector2) -> void:
	start()
	var w := 0.2
	for i in 7:
		for j in 4:
			if (i * 5 + j * 3) % 7 == 0 or (i == 6 and j > 1):
				continue
			var p := c + Vector2((i - 3) * w, (j - 1.5) * w)
			var col := Color("A9CBDA") if j < 2 else Color("A9C49A")
			if absf(i - 3.0) + absf(j - 1.0) < 2.1 and j > 0:
				col = Color("D9A79A") if j == 1 else Color("EADDB9")
			col = tint(col, 1.0 + 0.04 * ((i + j) % 2))
			bb(Vector3(w - 0.008, 0.016, w - 0.008), at(Vector3(p.x, bed_y + 0.008, p.y)), col, 0.003)
			if i < 6:
				disc(p + Vector2(w / 2.0, 0.0), Vector2(0.026, 0.026), bed_y + 0.0166, col, 8)
			if j < 3:
				disc(p + Vector2(0.0, w / 2.0), Vector2(0.026, 0.026), bed_y + 0.0166, col, 8)
	for q in [[1.0, 0.1, 0.5, "A9CBDA"], [1.2, 0.36, 1.2, "A9C49A"], [-1.02, 0.3, 0.8, "D9A79A"], [-1.2, -0.1, 0.2, "EADDB9"]]:
		bb(Vector3(w, 0.016, w), at(Vector3(c.x + q[0], bed_y + 0.008, c.y + q[1]), q[2]), Color(q[3]), 0.003)
	solid()


## A torch on its side, still on: its light lies over the floor.
func _torch(p: Vector3, yaw: float) -> void:
	var d := Vector3(cos(yaw), 0, -sin(yaw))
	var side := Vector3(-d.z, 0, d.x)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -PI / 2.0)
	var y := 0.12
	m._cyl(0.085, 0.62, Transform3D(b, p + Vector3(0, y, 0)), "7F9DB5", 16)
	m._cyl(0.09, 0.2, Transform3D(b, p + Vector3(0, y, 0) + d * 0.4), "C7CED4", 16, 0.14)
	m._cyl(0.145, 0.05, Transform3D(b, p + Vector3(0, y, 0) + d * 0.52), "E9EDF0", 16)
	m._cyl(0.12, 0.054, Transform3D(b, p + Vector3(0, y, 0) + d * 0.522), "FFF3C4", 16)
	start()
	bb(Vector3(0.12, 0.03, 0.06), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, y + 0.09, 0)), Color("F2EDE2"), 0.008)
	# The beam: wider and fainter as it goes.
	var last := 0.66
	for k in 6:
		var a := 0.66 + k * 0.42
		var e := a + 0.42
		var wa := 0.14 + (a - 0.6) * 0.26
		var we := 0.14 + (e - 0.6) * 0.26
		var col := Color("F3DDA6").lerp(Color("C79A68"), k / 6.0)
		flat(PackedVector2Array([Vector2(p.x, p.z) + Vector2(d.x, d.z) * a - Vector2(side.x, side.z) * wa, Vector2(p.x, p.z) + Vector2(d.x, d.z) * e - Vector2(side.x, side.z) * we,
			Vector2(p.x, p.z) + Vector2(d.x, d.z) * e + Vector2(side.x, side.z) * we, Vector2(p.x, p.z) + Vector2(d.x, d.z) * a + Vector2(side.x, side.z) * wa]), bed_y + 0.004, col)
		last = e
	done(true)


## A small arched door in the skirting, lit inside; its owner looks out.
func _mouse_hole(p: Vector3) -> void:
	start()
	var n := 10
	for q in [[0.3, "C9A672", 0.0], [0.25, "5B4A44", 0.003]]:
		var pts := [Vector2(q[0], 0.0)]
		for k in n + 1:
			var a := PI * k / n
			pts.append(Vector2(cos(a) * q[0], 0.2 + sin(a) * q[0]))
		pts.append(Vector2(-q[0], 0.0))
		for k in range(1, pts.size() - 1):
			tri3(p + Vector3(pts[0].x, pts[0].y, q[2]), p + Vector3(pts[k].x, pts[k].y, q[2]), p + Vector3(pts[k + 1].x, pts[k + 1].y, q[2]), Vector3.BACK, Color(q[1]))
	done()
	_mouse(p + Vector3(0.02, 0, 0.16), -PI / 2.0 + 0.2, "B9AFA8", 0.85)
	start()
	prism([Vector2(0, 0), Vector2(0.3, 0), Vector2(0, 0.2)], 0.16, at(p + Vector3(0.5, 0, 0.35), 0.4), "EFC75E")
	solid()


## A mouse, its nose along +x.
func _mouse(p: Vector3, yaw: float, key: String, s := 1.0) -> void:
	var xf := at(p, yaw) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var along := Basis(Vector3.BACK, -PI / 2.0)
	start()
	lump(Vector3(0.23, 0.37, 0.21), xf * Transform3D(along, Vector3(0, 0.11, 0)), Color(key), 8, 5)
	lump(Vector3(0.155, 0.21, 0.155), xf * Transform3D(along, Vector3(0.18, 0.12, 0)), Color(key), 7, 4)
	lump(Vector3.ONE * 0.04, xf * Transform3D(along, Vector3(0.285, 0.115, 0)), Color("D98C92"), 5, 3)
	for z in [-1.0, 1.0]:
		lump(Vector3(0.12, 0.035, 0.12), xf * Transform3D(along, Vector3(0.1, 0.225, z * 0.07)), Color(key), 7, 3)
		lump(Vector3(0.08, 0.036, 0.08), xf * Transform3D(along, Vector3(0.112, 0.225, z * 0.07)), Color("E0A9AC"), 7, 3)
		lump(Vector3.ONE * 0.028, xf * Transform3D(Basis(), Vector3(0.235, 0.15, z * 0.056)), Color("2B2624"), 5, 3)
	var pts := [Vector3(-0.17, 0.08, 0)]
	for k in 6:
		pts.append(Vector3(-0.17 - 0.08 * (k + 1), 0.05, 0.05 * sin(k * 1.3)))
	tube(pts, [0.013, 0.012, 0.011, 0.01, 0.009, 0.008, 0.005], xf, [Color("D98C92")], 5)
	solid()


## A clockwork mouse on wheels, running along in front of the boxes.
func _clockwork_mouse(p: Vector3) -> void:
	var before: int = m.get_child_count()
	_mouse(p + Vector3(0, 0.03, 0), 0.0, "9DB2C4", 1.25)
	for x in [-0.12, 0.12]:
		for z in [-0.11, 0.11]:
			cyl(0.05, 0.025, p + Vector3(x, 0.05, z), "E3BE62", 10, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	beam(p + Vector3(0, 0.28, 0), p + Vector3(0, 0.38, 0), 0.012, "C9A14F", 6)
	for s in [-1.0, 1.0]:
		ring(p + Vector3(s * 0.05, 0.42, 0), 0.04, 0.012, "C9A14F", Basis(Vector3.RIGHT, PI / 2.0))
	group(before, p, "glide", Vector4(0.26, 0, 0, 26.0))


func _front() -> void:
	var y := bed_y
	# A pair of slippers, kicked off.
	for q in [[-2.55, 1.7, 0.5], [-2.0, 1.95, 0.15]]:
		var xf := at(Vector3(q[0], y, q[1]), q[2])
		sph(Vector3(0.34, 0.07, 0.74), xf * Vector3(0, 0.035, 0), "E8DCC6", 16, xf.basis)
		sph(Vector3(0.36, 0.3, 0.42), xf * Vector3(0, 0.1, -0.14), "8FA9C9", 16, xf.basis)
		sph(Vector3(0.25, 0.13, 0.2), xf * Vector3(0, 0.1, 0.05), "5F7898", 12, xf.basis)
		sph(Vector3.ONE * 0.1, xf * Vector3(0, 0.25, -0.14), "F6F0E2", 8)
	# A striped sock.
	start()
	for k in 7:
		var a := 0.1 * k
		bb(Vector3(0.115, 0.06, 0.2), at(Vector3(2.0 + k * 0.1, y + 0.03, 1.75 + (0.0 if k < 4 else (k - 3) * 0.05)), -a if k > 3 else 0.0), Color("E6CF9A" if k % 2 else "C98B8B"), 0.02)
	solid()
	# Marbles.
	for q in [[0.35, 1.5, 0.15, "6FB7C9"], [0.62, 1.75, 0.13, "D98BA0"], [0.15, 1.9, 0.12, "8BC08F"], [0.9, 1.45, 0.14, "B79BD6"], [-0.5, 1.6, 0.16, "E6B95A"], [1.15, 1.95, 0.12, "F2EDE2"]]:
		sph(Vector3.ONE * q[2], Vector3(q[0], y + q[2] / 2.0, q[1]), q[3], 16)
		sph(Vector3(q[2] * 1.01, q[2] * 0.3, q[2] * 1.01), Vector3(q[0], y + q[2] / 2.0, q[1]), "FBF6EA", 14, Basis.from_euler(Vector3(0.6, q[0] * 3.0, 0.5)))
	for q in [[3.3, 1.5, 0.5, "E0483A"], [3.1, 2.0, 1.1, "55B266"]]:
		crayon(Vector3(q[0], y, q[1]), q[2], q[3], 1.2)
	start()
	for q in [[-1.0, 1.35, 0.3, "D9A79A"], [-3.5, 1.5, 0.5, "A9C4A2"], [-1.25, 2.2, 1.0, "9DB9CC"]]:
		wood_block(Vector3(q[0], y, q[1]), Vector3.ONE * 0.22, q[2], q[3])
	solid()
