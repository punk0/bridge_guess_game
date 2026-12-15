## What the Toy room's places share: a child's room seen from toy height. One
## unit is about 20 cm: the road runs along piles of books, the wooden floor is
## as far below it as the gap is deep, furniture stands around like buildings.
## Made things are smooth and bevelled, painted wood and plastic; soft things
## (bears, beanbags, cushions) are faceted, as rocks are outdoors.
## Morning sun comes in through a window behind the camera: its panes lie on
## the floor as bright patches (`sun_patch`).
extends "res://world/ind_base.gd"

const PAINT := ["E0483A", "F5B82E", "3B82CC", "55B266", "8E62C4", "F07F5A"]
const BEECH_WOOD := ["E2BA85", "DAB07A", "E8C492"]
const PLANK := ["D9A76A", "D29E60", "DFB076", "CB9657", "D6A466"]
const CREAM := "FBF3DF"
const WALL := "C9DDDB"
const COVERS := ["C5453F", "2F6FAE", "E2A52F", "3F9466", "7C55A8", "D8693F", "2C8C93", "B83E6B"]
const PAGES := "F4ECD8"
const SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## The bright patches on the floor: polygons in (x, z).
var _panes: Array[PackedVector2Array] = []


# ---------------------------------------------------------------- pieces

## Ends a mesh of solid pieces: as done(), but it casts a shadow.
func solid(into: Node3D = null) -> MeshInstance3D:
	var mi := done(false, 1, into)
	mi.cast_shadow = SHADOW
	return mi


## A box with bevelled edges, into the mesh being made.
func bb(size: Vector3, xf: Transform3D, col: Color, bevel := 0.012) -> void:
	var s := size / 2.0
	var b := minf(bevel, minf(s.x, minf(s.y, s.z)) * 0.8)
	var i := s - Vector3.ONE * b
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var c := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[ax] = sg * s[ax]
				p[u] = q[0] * i[u]
				p[v] = q[1] * i[v]
				c.append(xf * p)
			_quad4(c[0], c[1], c[2], c[3], xf.basis * n, col)
		# The four edges along this axis.
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var c := []
				for q in [[-1, 0], [1, 0], [1, 1], [-1, 1]]:
					var p := Vector3.ZERO
					p[ax] = q[0] * i[ax]
					p[u] = su * (s[u] if q[1] == 0 else i[u])
					p[v] = sv * (i[v] if q[1] == 0 else s[v])
					c.append(xf * p)
				var n := Vector3.ZERO
				n[u] = su
				n[v] = sv
				_quad4(c[0], c[1], c[2], c[3], (xf.basis * n).normalized(), col.lightened(0.08))
	for k in 8:
		var sg := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		tri3(xf * (Vector3(s.x, i.y, i.z) * sg), xf * (Vector3(i.x, s.y, i.z) * sg), xf * (Vector3(i.x, i.y, s.z) * sg),
			(xf.basis * sg).normalized(), col.lightened(0.08))


func _quad4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	tri3(a, b, c, n, col)
	tri3(a, c, d, n, col)


func at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## A flat shape lying at height y: a polygon in (x, z), convex.
func flat(pts: PackedVector2Array, y: float, col: Color) -> void:
	for k in range(1, pts.size() - 1):
		tri3(Vector3(pts[0].x, y, pts[0].y), Vector3(pts[k].x, y, pts[k].y), Vector3(pts[k + 1].x, y, pts[k + 1].y), Vector3.UP, col)


func disc(c: Vector2, r: Vector2, y: float, col: Color, n := 12, turn := 0.0) -> void:
	var pts := PackedVector2Array()
	for k in n:
		pts.append(c + (Vector2(cos(TAU * k / n), sin(TAU * k / n)) * r).rotated(turn))
	flat(pts, y, col)


## A flat shape on the floor, brighter where the window's sun falls on it.
func sunlit(pts: PackedVector2Array, y: float, col: Color) -> void:
	flat(pts, y, col)
	for pane in _panes:
		for hit in Geometry2D.intersect_polygons(pts, pane):
			if hit.size() > 2:
				flat(hit, y + 0.0012, Color(minf(1.0, col.r * 1.16 + 0.05), minf(1.0, col.g * 1.13 + 0.035), minf(1.0, col.b * 1.04)))


static func rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The sun through a window of cols x rows panes, its near corner at `o`.
func sun_patch(o: Vector2, along: Vector2, deep: Vector2, cols: int, rows: int) -> void:
	for i in cols:
		for j in rows:
			var a := o + along * (float(i) + 0.05) / cols + deep * (float(j) + 0.05) / rows
			var u := along * 0.9 / cols
			var v := deep * 0.9 / rows
			_panes.append(PackedVector2Array([a, a + u, a + u + v, a + v]))


# ---------------------------------------------------------------- the room

func h(_xs: float, _z: float) -> float:
	return bed_y


## Floorboards from wall to front, each its own shade, with dark seams.
func floor_boards(x0: float, x1: float, z0: float, z1: float, w := 0.46) -> void:
	start()
	flat(rect(Rect2(x0, z0, x1 - x0, z1 - z0)), bed_y - 0.004, Color("9C6C3A"))
	var z := z0
	while z < z1:
		var x := x0 - rng.randf_range(0.0, 2.2)
		while x < x1:
			var l := rng.randf_range(2.2, 4.4)
			var a := maxf(x, x0)
			var b := minf(x + l, x1)
			x += l
			if b - a < 0.05:
				continue
			var col := tint(Color(PLANK[rng.randi() % PLANK.size()]), rng.randf_range(0.96, 1.04))
			sunlit(rect(Rect2(a, z, b - a - 0.012, w - 0.012)), bed_y, col)
			# A little grain.
			for k in 3:
				var gx := rng.randf_range(a, maxf(a, b - 0.9))
				var gl := minf(rng.randf_range(0.4, 1.2), b - gx - 0.02)
				if gl > 0.1:
					flat(rect(Rect2(gx, z + rng.randf_range(0.05, w - 0.08), gl, 0.008)), bed_y + 0.002, tint(col, 0.93))
		z += w
	done(true)


## The wall behind: plain below, a painted band and dots above, a skirting.
func back_wall(z: float, x0 := -11.0, x1 := 11.0) -> void:
	box(Vector3(x1 - x0, 9.0, 0.1), Vector3((x0 + x1) / 2.0, bed_y + 4.5, z - 0.05), WALL, 0.0, false)
	start()
	bb(Vector3(x1 - x0, 0.52, 0.09), at(Vector3((x0 + x1) / 2.0, bed_y + 0.26, z + 0.04)), Color("FAF6EC"), 0.03)
	bb(Vector3(x1 - x0, 0.07, 0.12), at(Vector3((x0 + x1) / 2.0, bed_y + 2.62, z + 0.05)), Color("FAF6EC"), 0.02)
	done()
	start()
	# Vertical boards up to the rail, small clouds and stars above it.
	var x := x0
	while x < x1:
		quad(Vector3(x, bed_y + 0.5, z + 0.004), Vector3(0.018, 0, 0), Vector3(0, 2.1, 0), Vector3.BACK, Color("B4CCCB"))
		x += 0.42
	for k in 70:
		var p := Vector2(rng.randf_range(x0, x1), rng.randf_range(2.9, 8.0))
		var r := rng.randf_range(0.04, 0.09)
		for j in 5:
			var a0 := TAU * j / 5.0 + PI / 2.0
			tri3(Vector3(p.x, bed_y + p.y, z + 0.005), Vector3(p.x + cos(a0 - 0.6) * r * 0.45, bed_y + p.y + sin(a0 - 0.6) * r * 0.45, z + 0.005),
				Vector3(p.x + cos(a0) * r, bed_y + p.y + sin(a0) * r, z + 0.005), Vector3.BACK, Color("F4EBCB"))
			tri3(Vector3(p.x, bed_y + p.y, z + 0.005), Vector3(p.x + cos(a0 + 0.6) * r * 0.45, bed_y + p.y + sin(a0 + 0.6) * r * 0.45, z + 0.005),
				Vector3(p.x + cos(a0) * r, bed_y + p.y + sin(a0) * r, z + 0.005), Vector3.BACK, Color("F4EBCB"))
	done(true)


## A book lying flat, its spine to `front` (+1: toward the camera), its middle
## bottom at p: covers, spine, and the pages showing at the other three sides.
func book(p: Vector3, size: Vector3, yaw: float, col: Color, front := 1.0, bands := true) -> void:
	var xf := at(p, yaw)
	var t := minf(0.014, size.y * 0.16)
	for y in [t / 2.0, size.y - t / 2.0]:
		bb(Vector3(size.x, t, size.z), xf * Transform3D(Basis(), Vector3(0, y, 0)), col, 0.004)
	bb(Vector3(size.x, size.y, 0.022), xf * Transform3D(Basis(), Vector3(0, size.y / 2.0, front * (size.z / 2.0 - 0.008))), col, 0.008)
	var pg := Color(PAGES)
	var ps := Vector3(size.x - 0.034, size.y - 2.0 * t, size.z - 0.03)
	bb(ps, xf * Transform3D(Basis(), Vector3(0, size.y / 2.0, -front * 0.004)), pg, 0.002)
	# The leaves: fine lines along the ends.
	var n := maxi(2, int(size.y / 0.022))
	for k in range(1, n):
		var y := t + ps.y * k / n
		for s in [-1.0, 1.0]:
			quad(xf * Vector3(s * (ps.x / 2.0 + 0.0008), y, -size.z / 2.0 + 0.02), xf.basis * Vector3(0, 0, size.z - 0.04), Vector3(0, 0.0035, 0), xf.basis * Vector3(s, 0, 0), Color("D8CCB2"))
	if bands:
		var z := front * (size.z / 2.0 + 0.0042)
		for q in [[-0.42, 0.02], [-0.39, 0.008], [0.4, 0.02]]:
			quad(xf * Vector3(q[0] * size.x, 0.004, z), xf.basis * Vector3(q[1], 0, 0), Vector3(0, size.y - 0.008, 0), xf.basis * Vector3(0, 0, front), Color("F3DFA6"))


## A pile of books from the floor to `top`, one face flat at x = `face` (the
## bridge's bank), the others a little out of line. side: which way it runs.
func book_pile(face: float, side: float, len: float, deep: float, top: float, heights: Array, cols: Array, titles: Array = []) -> void:
	var total := 0.0
	for hh in heights:
		total += hh
	var y := bed_y
	for k in heights.size():
		var hh: float = heights[k] * (top - bed_y) / total
		var l := len - rng.randf_range(0.0, 0.1)
		var off := rng.randf_range(0.0, 0.035) if k < heights.size() - 1 else 0.0
		var d := deep - rng.randf_range(0.0, 0.1)
		var c := Vector3(face + side * (l / 2.0 + off), y, rng.randf_range(-0.03, 0.03))
		book(c, Vector3(l, hh - 0.002, d), 0.0, Color(cols[k]))
		if k < titles.size() and titles[k] != "":
			label(titles[k], Vector3(c.x, y + hh / 2.0, c.z + d / 2.0 + 0.008), Vector3.BACK, int(hh * 430.0), Color("FFF6DC"))
		y += hh


## The toy road on the books: flat wooden road pieces with pale kerbs and a
## dashed line, joined like a puzzle.
func toy_road(len := 7.7) -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side)
		var x := half
		var k := 0
		while x < half + len:
			var l := 0.62
			var c := Color("6E7681") if k % 2 else Color("676F7A")
			bb(Vector3(l - 0.006, 0.03, 0.5), at(Vector3(side * (x + l / 2.0), top - 0.015, 0)), c, 0.005)
			for z in [-0.236, 0.236]:
				bb(Vector3(l - 0.006, 0.042, 0.03), at(Vector3(side * (x + l / 2.0), top - 0.011, z)), Color(CREAM), 0.006)
			for d in 2:
				quad(Vector3(side * (x + l * (0.14 + 0.5 * d)) - (0.0 if side > 0.0 else l * 0.24), top + 0.001, -0.012), Vector3(l * 0.24, 0, 0), Vector3(0, 0, 0.024), Vector3.UP, Color("FFFDF4"))
			# The round tongue that joins it to the next.
			disc(Vector2(side * (x + l), 0.12), Vector2(0.035, 0.035), top + 0.0008, c.lightened(0.07), 10)
			x += l
			k += 1
	done(true)


# ---------------------------------------------------------------- toys

func wood_block(p: Vector3, s: Vector3, yaw: float, key: String, bevel := 0.014) -> void:
	bb(s, at(p + Vector3(0, s.y / 2.0, 0), yaw), Color(key), bevel)


## A painted wooden tree: a trunk and a cone, or a ball.
func toy_tree(p: Vector3, s: float, key := "55A35C", round := false) -> void:
	cyl(0.028 * s, 0.14 * s, p + Vector3(0, 0.07 * s, 0), "B98650", 8)
	cyl(0.09 * s, 0.022 * s, p + Vector3(0, 0.011 * s, 0), "CFA068", 12)
	if round:
		sph(Vector3(0.28, 0.3, 0.28) * s, p + Vector3(0, 0.27 * s, 0), key, 12)
	else:
		cyl(0.15 * s, 0.24 * s, p + Vector3(0, 0.24 * s, 0), key, 12, 0.07 * s)
		cyl(0.12 * s, 0.22 * s, p + Vector3(0, 0.4 * s, 0), key, 12, 0.012 * s)


## A wooden toy house: a painted block, a pitched roof, door and windows
## painted on its front (+z before the turn).
func toy_house(p: Vector3, yaw: float, wall: String, roof: String, w := 0.4, d := 0.3, hh := 0.26, chimney := true) -> void:
	var xf := at(p, yaw)
	start()
	bb(Vector3(w, hh, d), xf * Transform3D(Basis(), Vector3(0, hh / 2.0, 0)), Color(wall), 0.012)
	var f := d / 2.0 + 0.002
	for s in [-1.0, 1.0]:
		var z := Vector3(0, 0, s)
		var n := xf.basis * z
		for q in [[-0.3 * w, 0.5 * hh, 0.2 * w, 0.28 * hh], [0.3 * w, 0.5 * hh, 0.2 * w, 0.28 * hh]]:
			quad(xf * Vector3(q[0] - q[2] / 2.0 - 0.01, q[1] - 0.01, s * f), xf.basis * Vector3(q[2] + 0.02, 0, 0), Vector3(0, q[3] + 0.02, 0), n, Color(CREAM))
			quad(xf * Vector3(q[0] - q[2] / 2.0, q[1], s * (f + 0.001)), xf.basis * Vector3(q[2], 0, 0), Vector3(0, q[3], 0), n, Color("8CC3DC"))
			quad(xf * Vector3(q[0] - 0.004, q[1], s * (f + 0.002)), xf.basis * Vector3(0.008, 0, 0), Vector3(0, q[3], 0), n, Color(CREAM))
		quad(xf * Vector3(-0.1 * w, 0.005, s * f), xf.basis * Vector3(0.2 * w, 0, 0), Vector3(0, 0.56 * hh, 0), n, Color(roof).darkened(0.15))
	if chimney:
		bb(Vector3(0.06, 0.16, 0.06), xf * Transform3D(Basis(), Vector3(w * 0.26, hh + 0.12, 0)), Color(wall).darkened(0.12), 0.006)
	solid()
	prism([Vector2(-d / 2.0 - 0.035, 0), Vector2(d / 2.0 + 0.035, 0), Vector2(0, d * 0.52)], w + 0.05,
		xf * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, hh, 0)), roof)


## A wooden engine driving along +x, its wheels on y 0.
func toy_engine(p: Vector3, yaw: float, key := "D8443C", s := 1.0) -> void:
	var xf := at(p, yaw) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var along := xf.basis.orthonormalized() * Basis(Vector3.BACK, PI / 2.0)
	var b0 := xf.basis.orthonormalized()
	start()
	bb(Vector3(0.34, 0.03, 0.13), xf * Transform3D(Basis(), Vector3(0, 0.055, 0)), Color("3B4048"), 0.006)
	bb(Vector3(0.12, 0.17, 0.14), xf * Transform3D(Basis(), Vector3(-0.11, 0.155, 0)), Color(key), 0.012)
	bb(Vector3(0.16, 0.025, 0.17), xf * Transform3D(Basis(), Vector3(-0.11, 0.252, 0)), Color("3B4048"), 0.008)
	for z in [-0.0712, 0.0712]:
		quad(xf * Vector3(-0.145, 0.16, z), xf.basis * Vector3(0.07, 0, 0), xf.basis * Vector3(0, 0.055, 0), b0 * Vector3(0, 0, signf(z)), Color("CFE9F2"))
	solid()
	m._cyl(0.058 * s, 0.2 * s, Transform3D(along, xf * Vector3(0.05, 0.13, 0)), "3B82CC", 14)
	m._cyl(0.062 * s, 0.02 * s, Transform3D(along, xf * Vector3(0.12, 0.13, 0)), "E3B23C", 14)
	m._cyl(0.02 * s, 0.07 * s, Transform3D(b0, xf * Vector3(0.1, 0.21, 0)), "3B4048", 10, 0.032 * s)
	m._cyl(0.022 * s, 0.035 * s, Transform3D(b0, xf * Vector3(0.02, 0.2, 0)), "E3B23C", 10, 0.014 * s)
	var side := b0 * Basis(Vector3.RIGHT, PI / 2.0)
	for q in [[-0.12, 0.05], [0.0, 0.042], [0.11, 0.042]]:
		for z in [-0.068, 0.068]:
			m._cyl(q[1] * s, 0.02 * s, Transform3D(side, xf * Vector3(q[0], q[1], z)), "E3B23C" if q[1] > 0.045 else "D8443C", 12)


## A wooden wagon with a load: "blocks", "logs" or "" (a covered van).
func toy_wagon(p: Vector3, yaw: float, key: String, cargo := "blocks", s := 1.0) -> void:
	var xf := at(p, yaw) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var b0 := xf.basis.orthonormalized()
	start()
	bb(Vector3(0.26, 0.025, 0.13), xf * Transform3D(Basis(), Vector3(0, 0.055, 0)), Color("3B4048"), 0.006)
	if cargo == "":
		bb(Vector3(0.24, 0.13, 0.13), xf * Transform3D(Basis(), Vector3(0, 0.135, 0)), Color(key), 0.012)
		bb(Vector3(0.27, 0.025, 0.155), xf * Transform3D(Basis(), Vector3(0, 0.21, 0)), Color(CREAM), 0.01)
	else:
		for z in [-0.06, 0.06]:
			bb(Vector3(0.25, 0.06, 0.014), xf * Transform3D(Basis(), Vector3(0, 0.1, z)), Color(key), 0.004)
		for x in [-0.12, 0.12]:
			bb(Vector3(0.014, 0.06, 0.13), xf * Transform3D(Basis(), Vector3(x, 0.1, 0)), Color(key), 0.004)
		if cargo == "blocks":
			for k in 3:
				bb(Vector3.ONE * 0.07, xf * at(Vector3(-0.075 + k * 0.075, 0.115, 0), k * 0.8), Color(PAINT[(k * 2 + hash(key)) % 4]), 0.006)
	solid()
	if cargo == "logs":
		var along := b0 * Basis(Vector3.BACK, PI / 2.0)
		for q in [[-0.032, 0.1], [0.032, 0.1], [0.0, 0.15]]:
			m._cyl(0.03 * s, 0.22 * s, Transform3D(along, xf * Vector3(0, q[1], q[0])), "C9965C", 8)
	var side := b0 * Basis(Vector3.RIGHT, PI / 2.0)
	for x in [-0.08, 0.08]:
		for z in [-0.066, 0.066]:
			m._cyl(0.038 * s, 0.018 * s, Transform3D(side, xf * Vector3(x, 0.038, z)), "E3B23C", 12)


## A circle of wooden track, its grooves darker.
func round_track(c: Vector3, r: float, n := 40) -> void:
	start()
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var P := func(rr: float, a: float, y: float) -> Vector3: return c + Vector3(cos(a) * rr, y, sin(a) * rr)
		for q in [[r - 0.1, r + 0.1, 0.02, BEECH_WOOD[(k / 5) % 3]], [r - 0.066, r - 0.046, 0.0212, "A9763F"], [r + 0.046, r + 0.066, 0.0212, "A9763F"]]:
			_quad4(P.call(q[0], a0, q[2]), P.call(q[1], a0, q[2]), P.call(q[1], a1, q[2]), P.call(q[0], a1, q[2]), Vector3.UP, Color(q[3]))
		for rr in [r - 0.1, r + 0.1]:
			_quad4(P.call(rr, a0, 0.0), P.call(rr, a1, 0.0), P.call(rr, a1, 0.02), P.call(rr, a0, 0.02),
				Vector3(cos(a0), 0, sin(a0)) * signf(rr - r), Color("C9975C"))
	done()


## A sitting bear, in soft lumps. It looks along +z before the turn.
func bear(p: Vector3, s: float, yaw: float, key := "B98A58", scarf := "E0483A") -> void:
	m.flat_shapes = true
	var xf := at(p, yaw)
	var pale := "#" + Color(key).lightened(0.4).to_html(false)
	var lump := func(size: Vector3, c: Vector3, k: String, tilt := 0.0) -> void:
		sph(size * s, xf * (c * s), k, 8, xf.basis * Basis(Vector3.BACK, tilt))
	lump.call(Vector3(0.62, 0.66, 0.54), Vector3(0, 0.32, 0), key)
	lump.call(Vector3(0.4, 0.42, 0.2), Vector3(0, 0.31, 0.2), pale)
	lump.call(Vector3(0.52, 0.47, 0.46), Vector3(0, 0.82, 0.02), key)
	lump.call(Vector3(0.24, 0.18, 0.18), Vector3(0, 0.76, 0.22), pale)
	for x in [-1.0, 1.0]:
		lump.call(Vector3(0.19, 0.19, 0.11), Vector3(x * 0.2, 1.04, 0), key)
		lump.call(Vector3(0.11, 0.11, 0.06), Vector3(x * 0.2, 1.04, 0.045), pale)
		lump.call(Vector3(0.2, 0.44, 0.2), Vector3(x * 0.33, 0.42, 0.1), key, x * 0.5)
		lump.call(Vector3(0.25, 0.23, 0.48), Vector3(x * 0.24, 0.12, 0.3), key)
		lump.call(Vector3(0.17, 0.17, 0.05), Vector3(x * 0.24, 0.13, 0.535), pale)
	m.flat_shapes = false
	for x in [-1.0, 1.0]:
		sph(Vector3(0.05, 0.06, 0.03) * s, xf * (Vector3(x * 0.1, 0.87, 0.235) * s), "2B2624", 8, xf.basis)
	sph(Vector3(0.08, 0.055, 0.04) * s, xf * (Vector3(0, 0.8, 0.312) * s), "2B2624", 8, xf.basis)
	var t := TorusMesh.new()
	t.inner_radius = 0.17 * s
	t.outer_radius = 0.25 * s
	t.rings = 12
	t.ring_segments = 6
	m._add(t, xf * Transform3D(Basis(), Vector3(0, 0.62, 0.02) * s), scarf, true)


func ring(c: Vector3, r: float, thick: float, key: String, basis := Basis()) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - thick
	t.outer_radius = r + thick
	t.rings = 18
	t.ring_segments = 8
	m._add(t, Transform3D(basis, c), key, true)


## Stacking rings on their peg.
func stacking_rings(p: Vector3, s := 1.0) -> void:
	cyl(0.2 * s, 0.03 * s, p + Vector3(0, 0.015 * s, 0), "E2BA85", 16)
	var y := 0.03
	for q in [[0.15, "8E62C4"], [0.13, "3B82CC"], [0.11, "55B266"], [0.09, "F5B82E"], [0.072, "F07F5A"]]:
		ring(p + Vector3(0, (y + 0.035) * s, 0), float(q[0]) * s, 0.037 * s, q[1])
		y += 0.066
	sph(Vector3.ONE * 0.1 * s, p + Vector3(0, (y + 0.05) * s, 0), "E0483A", 12)


## A beach ball: six panels and a white cap.
func beach_ball(p: Vector3, r: float, turn := 0.4) -> void:
	start()
	var c := p + Vector3(0, r, 0)
	var bs := Basis.from_euler(Vector3(0.5, turn, 0.35))
	var P := func(a: float, b: float) -> Vector3: return bs * Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
	for i in 12:
		for j in 8:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			var b0 := -PI / 2.0 + PI * j / 8.0
			var b1 := -PI / 2.0 + PI * (j + 1) / 8.0
			var col := Color("FBF6EA") if j == 7 or (i / 2) % 2 == 1 else Color(["E0483A", "F5B82E", "3B82CC"][(i / 4) % 3])
			var n: Vector3 = P.call((a0 + a1) / 2.0, (b0 + b1) / 2.0)
			_quad4(c + P.call(a0, b0) * r, c + P.call(a1, b0) * r, c + P.call(a1, b1) * r, c + P.call(a0, b1) * r, n, col)
	solid()


func crayon(p: Vector3, yaw: float, key: String, s := 1.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -PI / 2.0)
	var d := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	var c := p + Vector3(0, 0.024 * s, 0)
	m._cyl(0.024 * s, 0.32 * s, Transform3D(b, c), key, 10)
	m._cyl(0.0246 * s, 0.2 * s, Transform3D(b, c), "#" + Color(key).lightened(0.35).to_html(false), 10)
	m._cyl(0.02 * s, 0.06 * s, Transform3D(b, c + d * 0.19 * s), key, 10, 0.006 * s)


## A bath duck.
func rubber_duck(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw)
	for q in [[Vector3(0.36, 0.24, 0.26), Vector3(0, 0.12, 0), "F8C93A"], [Vector3(0.2, 0.2, 0.19), Vector3(0.1, 0.3, 0), "F8C93A"],
			[Vector3(0.13, 0.045, 0.1), Vector3(0.21, 0.28, 0), "F0803C"], [Vector3(0.16, 0.13, 0.06), Vector3(-0.03, 0.15, 0.115), "EDB92A"],
			[Vector3(0.16, 0.13, 0.06), Vector3(-0.03, 0.15, -0.115), "EDB92A"], [Vector3(0.14, 0.1, 0.12), Vector3(-0.16, 0.19, 0), "F8C93A"],
			[Vector3(0.025, 0.035, 0.025), Vector3(0.165, 0.335, 0.06), "2B2624"], [Vector3(0.025, 0.035, 0.025), Vector3(0.165, 0.335, -0.06), "2B2624"]]:
		sph(q[0] * s, xf * (q[1] * s), q[2], 14 if q[0].x > 0.15 else 8, xf.basis)


## A wooden sailing boat on the rug, its bow along +x.
func toy_boat(p: Vector3, yaw: float, key := "3B82CC", s := 1.0) -> void:
	var xf := at(p, yaw)
	var out := [Vector2(-0.26, 0.1), Vector2(0.06, 0.11), Vector2(0.2, 0.07), Vector2(0.31, 0.0), Vector2(0.2, -0.07), Vector2(0.06, -0.11), Vector2(-0.26, -0.1)]
	start()
	for lv in [[0.0, 0.085, 0.82, key], [0.085, 0.12, 1.0, CREAM]]:
		for k in out.size():
			var a: Vector2 = out[k]
			var b: Vector2 = out[(k + 1) % out.size()]
			var n := xf.basis * Vector3(b.y - a.y, 0, a.x - b.x) * -1.0
			_quad4(xf * (Vector3(a.x * lv[2], lv[0], a.y * lv[2]) * s), xf * (Vector3(b.x * lv[2], lv[0], b.y * lv[2]) * s),
				xf * (Vector3(b.x, lv[1], b.y) * s), xf * (Vector3(a.x, lv[1], a.y) * s), n.normalized(), Color(lv[3]))
	for k in range(1, out.size() - 1):
		tri3(xf * (Vector3(out[0].x, 0.12, out[0].y) * s), xf * (Vector3(out[k].x, 0.12, out[k].y) * s), xf * (Vector3(out[k + 1].x, 0.12, out[k + 1].y) * s), Vector3.UP, Color("E2BA85"))
	# The sails, both faces.
	for z in [0.004, -0.004]:
		var n := xf.basis * Vector3(0, 0, signf(z))
		tri3(xf * (Vector3(0.03, 0.17, z) * s), xf * (Vector3(0.03, 0.62, z) * s), xf * (Vector3(-0.25, 0.17, z) * s), n, Color("FBF6EA"))
		tri3(xf * (Vector3(0.07, 0.17, z) * s), xf * (Vector3(0.07, 0.52, z) * s), xf * (Vector3(0.27, 0.17, z) * s), n, Color("E0483A"))
	solid()
	m._cyl(0.013 * s, 0.56 * s, Transform3D(Basis(), xf * (Vector3(0.05, 0.38, 0) * s)), "B98650", 8)


## A cushion or beanbag: a soft lump.
func beanbag(p: Vector3, size: Vector3, key: String, yaw := 0.0) -> void:
	m.flat_shapes = true
	sph(size, p + Vector3(0, size.y * 0.42, 0), key, 8, Basis(Vector3.UP, yaw))
	sph(size * Vector3(0.6, 0.6, 0.6), p + Vector3(-size.x * 0.1, size.y * 0.78, -size.z * 0.12), key, 8, Basis(Vector3.UP, yaw + 0.5))
	m.flat_shapes = false


## An open bookcase against the wall: boards, backs, rows of books and toys.
func bookcase(p: Vector3, w: float, hh: float, shelves: int, d := 0.95) -> void:
	start()
	var white := Color("FAF4E6")
	bb(Vector3(w, hh, 0.04), at(p + Vector3(0, hh / 2.0, -d / 2.0 + 0.02)), Color("E3D8C0"), 0.005)
	for s in [-1.0, 1.0]:
		bb(Vector3(0.08, hh, d), at(p + Vector3(s * (w / 2.0 - 0.04), hh / 2.0, 0)), white, 0.015)
	for k in shelves + 1:
		var y := lerpf(0.12, hh - 0.04, float(k) / shelves)
		bb(Vector3(w - 0.1, 0.07, d - 0.02), at(p + Vector3(0, y, 0)), white, 0.012)
		if k == shelves:
			continue
		var gap := (hh - 0.16) / shelves
		var x := -w / 2.0 + 0.14
		while x < w / 2.0 - 0.3:
			if rng.randf() < 0.12:
				x += rng.randf_range(0.15, 0.4)
				continue
			var bw := rng.randf_range(0.07, 0.17)
			var bh := gap * rng.randf_range(0.55, 0.82)
			var lean := 0.12 if rng.randf() < 0.1 else 0.0
			bb(Vector3(bw - 0.006, bh, 0.6), Transform3D(Basis(Vector3.BACK, lean), p + Vector3(x + bw / 2.0, y + 0.035 + bh / 2.0, d / 2.0 - 0.42)),
				tint(Color(COVERS[rng.randi() % COVERS.size()]), rng.randf_range(0.92, 1.1)), 0.008)
			x += bw + lean * bh
	solid()
