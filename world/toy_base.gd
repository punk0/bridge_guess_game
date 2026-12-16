## What the Toy room's places share: a child's room seen from toy height. One
## unit is about 20 cm: the road runs along piles of books, the wooden floor is
## as far below it as the gap is deep, furniture stands around like buildings.
## Everything is low poly, as in the other worlds (a MUST, 2026-12-16): boxes
## are bevelled, round things are cut into flat faces that show (`facets`,
## `lump`, `tube`), never shaded smooth.
## Morning sun comes in through a window behind the camera: its panes lie on
## the floor as bright patches (`sun_patch`).
extends "res://world/ind_base.gd"

const PAINT := ["E0483A", "F5B82E", "3B82CC", "55B266", "8E62C4", "F07F5A"]
const BEECH_WOOD := ["E2BA85", "DAB07A", "E8C492"]
const PLANK := ["C0905C", "B98853", "C79A68", "B07F4C", "BD8C58"]
const CREAM := "FBF3DF"
const WALL := "C9DDDB"
const COVERS := ["C5453F", "2F6FAE", "E2A52F", "3F9466", "7C55A8", "D8693F", "2C8C93", "B83E6B"]
const PAGES := "F4ECD8"
const SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## The bright patches on the floor: polygons in (x, z).
var _panes: Array[PackedVector2Array] = []


# ---------------------------------------------------------------- pieces

## Round shapes from here on have flat faces: call it first in build().
func facets() -> void:
	m.flat_shapes = true
	m.flat_ball = 10
	m.flat_round = 12


## A soft lump, into the mesh being made: a ball of flat faces with its poles
## along xf's y, the rows turned half a step against each other. `paint`, if
## given, gives a face's colour from its row and its middle (-0.5..0.5).
func lump(size: Vector3, xf: Transform3D, col: Color, sides := 8, rows := 5, paint := Callable()) -> void:
	var P := func(r: int, k: int) -> Vector3:
		var b := PI * float(r) / rows
		var a := TAU * (k + 0.5 * (r % 2)) / sides
		return Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)) * 0.5
	for r in rows:
		for k in sides:
			var o := r % 2
			var ts := []
			if r < rows - 1:
				ts.append([P.call(r + 1, k), P.call(r + 1, k + 1), P.call(r, k + 1 - o)] if r > 0 else [P.call(1, k), P.call(1, k + 1), P.call(0, 0)])
			if r > 0:
				ts.append([P.call(r, k), P.call(r, k + 1), P.call(r + 1, k + o)] if r < rows - 1 else [P.call(r, k), P.call(r, k + 1), P.call(rows, 0)])
			for t: Array in ts:
				_facet(t[0] * size, t[1] * size, t[2] * size, xf, paint.call(r, (t[0] + t[1] + t[2]) / 3.0) if paint.is_valid() else col)


## One flat face of a lump about the origin, its shade a little its own.
func _facet(a: Vector3, b: Vector3, c: Vector3, xf: Transform3D, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot(a + b + c) < 0.0:
		n = -n
	var k := 1.0 + 0.045 * sin((a.x * 91.0 + a.y * 57.0 + c.z * 73.0 + b.x * 37.0) * 7.0)
	tri3(xf * a, xf * b, xf * c, (xf.basis * n).normalized(), Color(col.r * k, col.g * k, col.b * k))


## A limb, neck or tail through `pts` with a radius at each, in flat faces,
## rounded off at both ends. `cols`: one colour, or one per length.
func tube(pts: Array, radii: Array, xf: Transform3D, cols: Array, sides := 7) -> void:
	var rings := []
	var side := Vector3.ZERO
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.BACK if absf(d.z) < 0.8 else Vector3.UP)
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		var ring_pts := []
		for k in sides:
			var a := TAU * (k + 0.5 * (i % 2)) / sides
			ring_pts.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring_pts)
	var put := func(a: Vector3, b: Vector3, c: Vector3, mid: Vector3, col: Color, n: int) -> void:
		var nn := (b - a).cross(c - a).normalized()
		if nn.dot((a + b + c) / 3.0 - mid) < 0.0:
			nn = -nn
		var s := 1.0 + 0.05 * sin(n * 2.4)
		tri3(xf * a, xf * b, xf * c, (xf.basis * nn).normalized(), Color(col.r * s, col.g * s, col.b * s))
	for i in pts.size() - 1:
		var col: Color = cols[i % cols.size()]
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) / 2.0
		var o: int = i % 2
		for k in sides:
			var k1 := (k + 1) % sides
			put.call(rings[i][k], rings[i][k1], rings[i + 1][(k + o) % sides], mid, col, i * 13 + k)
			put.call(rings[i + 1][k], rings[i + 1][k1], rings[i][(k + 1 - o) % sides], mid, col, i * 13 + k + 5)
	for e in [0, pts.size() - 1]:
		var inner: Vector3 = pts[1 if e == 0 else e - 1]
		var tip: Vector3 = (pts[e] as Vector3) + ((pts[e] as Vector3) - inner).normalized() * float(radii[e]) * 0.6
		for k in sides:
			put.call(rings[e][k], rings[e][(k + 1) % sides], tip, inner, cols[0 if e == 0 else (pts.size() - 2) % cols.size()], e + k)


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
	flat(rect(Rect2(x0, z0, x1 - x0, z1 - z0)), bed_y - 0.004, Color("86603A"))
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
func back_wall(z: float, x0 := -11.0, x1 := 11.0, col := WALL) -> void:
	box(Vector3(x1 - x0, 9.0, 0.1), Vector3((x0 + x1) / 2.0, bed_y + 4.5, z - 0.05), col, 0.0, false)
	start()
	bb(Vector3(x1 - x0, 0.52, 0.09), at(Vector3((x0 + x1) / 2.0, bed_y + 0.26, z + 0.04)), Color("FAF6EC"), 0.03)
	bb(Vector3(x1 - x0, 0.07, 0.12), at(Vector3((x0 + x1) / 2.0, bed_y + 2.62, z + 0.05)), Color("FAF6EC"), 0.02)
	done()
	start()
	# Vertical boards up to the rail, small clouds and stars above it.
	var x := x0
	while x < x1:
		quad(Vector3(x, bed_y + 0.5, z + 0.004), Vector3(0.018, 0, 0), Vector3(0, 2.1, 0), Vector3.BACK, Color(col).darkened(0.09))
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
			# As tall as the spine allows, and short of the gold bands.
			var px := minf(hh * 430.0, l * 0.68 / (float(String(titles[k]).length()) * 0.66 * 0.0012))
			label(titles[k], Vector3(c.x, y + hh / 2.0, c.z + d / 2.0 + 0.008), Vector3.BACK, int(px), Color("FFF6DC"))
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


## The toy railway along the banks, as on the bridge (real_bridge.gd
## "toy_rail"): sleepers on a pale bed, two rails.
func toy_rails(len := 8.2) -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side)
		var x := half
		while x < half + len:
			bb(Vector3(0.8 - 0.006, 0.016, 0.44), at(Vector3(side * (x + 0.4), top - 0.036, 0)), Color("E9DDC2"), 0.004)
			x += 0.8
		var k := 0
		x = half + 0.036
		while x < half + len:
			bb(Vector3(0.036, 0.018, 0.45), at(Vector3(side * x, top - 0.022, 0)), Color(["B98650", "AD7B47", "C2905A"][k % 3]), 0.003)
			x += 0.072
			k += 1
		for z in [-0.135, 0.135]:
			bb(Vector3(len, 0.014, 0.022), at(Vector3(side * (half + len / 2.0), top - 0.007, z)), Color("8C96A3"), 0.002)
	done(true)


## A wooden track lying on the floor from a to b (x, z), with its two grooves.
func floor_track(a: Vector2, b: Vector2, y: float) -> void:
	var d := (b - a).normalized()
	var p := Vector2(-d.y, d.x)
	var l := a.distance_to(b)
	var n := maxi(1, roundi(l / 0.7))
	start()
	for k in n:
		var c := a + d * l * (k + 0.5) / n
		bb(Vector3(l / n - 0.008, 0.024, 0.24), at(Vector3(c.x, y + 0.012, c.y), -d.angle()), Color(BEECH_WOOD[k % 3]), 0.005)
	for s in [-0.062, 0.062]:
		var q: Vector2 = a + p * s
		flat(PackedVector2Array([q - p * 0.011, q + d * l - p * 0.011, q + d * l + p * 0.011, q + p * 0.011]), y + 0.0252, Color("A9763F"))
	solid()


## A counting frame: five rows of beads.
func abacus(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw)
	start()
	for x in [-0.62, 0.62]:
		bb(Vector3(0.07, 1.1, 0.09) * s, xf * Transform3D(Basis(), Vector3(x, 0.58, 0) * s), Color("DAB07A"), 0.015)
		bb(Vector3(0.09, 0.07, 0.42) * s, xf * Transform3D(Basis(), Vector3(x, 0.035, 0) * s), Color("C99A60"), 0.015)
	for y in [0.12, 1.1]:
		bb(Vector3(1.3, 0.07, 0.09) * s, xf * Transform3D(Basis(), Vector3(0, y, 0) * s), Color("DAB07A"), 0.015)
	solid()
	for r in 5:
		var y := 0.26 + r * 0.17
		beam(xf * (Vector3(-0.6, y, 0) * s), xf * (Vector3(0.6, y, 0) * s), 0.011 * s, "9AA3AD", 6)
		var left: int = [3, 6, 2, 5, 4][r]
		for k in 8:
			var x := -0.53 + k * 0.088 if k < left else 0.53 - (7 - k) * 0.088
			sph(Vector3(0.082, 0.13, 0.13) * s, xf * (Vector3(x, y, 0) * s), ["D9736A", "E3BE62", "6FA5C4", "86B585", "A58CC0"][r], 10, xf.basis)


## A xylophone lying on the floor, its sticks across it.
func xylophone(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw)
	start()
	for z in [-1.0, 1.0]:
		bb(Vector3(1.3, 0.07, 0.05) * s, xf * Transform3D(Basis(Vector3.UP, z * 0.09), Vector3(0, 0.035, z * 0.2) * s), Color("DAB07A"), 0.01)
	for k in 8:
		var l := 0.66 - k * 0.04
		bb(Vector3(0.13, 0.03, l) * s, xf * Transform3D(Basis(), Vector3(-0.56 + k * 0.16, 0.09, 0) * s), Color(["E0483A", "F07F5A", "F5B82E", "A9C94F", "55B266", "4FB0B8", "3B82CC", "8E62C4"][k]), 0.008)
	solid()
	for k in 8:
		var l := 0.66 - k * 0.04
		for z in [-1.0, 1.0]:
			sph(Vector3(0.035, 0.02, 0.035) * s, xf * (Vector3(-0.56 + k * 0.16, 0.107, z * (l / 2.0 - 0.07)) * s), "F2EEE4", 8)
	for q in [[-0.1, 0.5], [0.25, 0.2]]:
		var d := Vector3(cos(q[1]), 0, sin(q[1]))
		var c := Vector3(q[0], 0.135, 0.02)
		beam(xf * ((c - d * 0.3) * s), xf * ((c + d * 0.3) * s), 0.013 * s, "DAB07A", 6)
		sph(Vector3.ONE * 0.075 * s, xf * ((c + d * 0.33) * s), "E0483A", 10)


## A tin spinning top on its point, turning while a test runs.
func spinning_top(p: Vector3, s := 1.0) -> void:
	var before: int = m.get_child_count()
	for q in [[0.0, 0.1, 0.01, 0.16, "F5B82E"], [0.1, 0.1, 0.16, 0.3, "E0483A"], [0.2, 0.06, 0.3, 0.31, "FBF3DF"], [0.26, 0.09, 0.31, 0.2, "3B82CC"],
			[0.35, 0.06, 0.2, 0.05, "F5B82E"], [0.41, 0.2, 0.02, 0.02, "B98650"]]:
		cyl(q[2] * s, q[1] * s, p + Vector3(0, (q[0] + q[1] / 2.0) * s, 0), q[4], 22, q[3] * s)
	sph(Vector3.ONE * 0.08 * s, p + Vector3(0, 0.64 * s, 0), "E0483A", 10)
	start()
	for k in 6:
		var a := TAU * k / 6.0
		var b := a + 0.5
		# Stripes on the two slopes, so that it is seen to turn.
		for q in [[0.103, 0.165, 0.197, 0.3, "FBF3DF"], [0.265, 0.313, 0.345, 0.208, "FBF3DF"]]:
			var n := Vector3(cos(a + 0.25), -0.5 if q[0] < 0.2 else 0.6, sin(a + 0.25)).normalized()
			_quad4(p + Vector3(cos(a) * q[1], q[0], sin(a) * q[1]) * s, p + Vector3(cos(b) * q[1], q[0], sin(b) * q[1]) * s,
				p + Vector3(cos(b) * q[3], q[2], sin(b) * q[3]) * s, p + Vector3(cos(a) * q[3], q[2], sin(a) * q[3]) * s, n, Color(q[4]))
	done()
	turning(before, p, 3.0)


## A blackboard on its easel, a bridge drawn on it in chalk.
func blackboard(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw) * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3.ZERO)
	var b := xf.basis
	start()
	for x in [-1.06, 1.06]:
		bb(Vector3(0.1, 2.5, 0.07) * s, xf * Transform3D(Basis(), Vector3(x, 1.25, 0) * s), Color("DAB07A"), 0.015)
		bb(Vector3(0.09, 2.5, 0.07) * s, xf * Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(x, 1.2, -0.45) * s), Color("C99A60"), 0.015)
	bb(Vector3(2.1, 1.45, 0.05) * s, xf * Transform3D(Basis(), Vector3(0, 1.42, 0.02) * s), Color("6E9484"), 0.01)
	for y in [0.68, 2.16]:
		bb(Vector3(2.2, 0.09, 0.1) * s, xf * Transform3D(Basis(), Vector3(0, y, 0.03) * s), Color("DAB07A"), 0.015)
	bb(Vector3(1.9, 0.03, 0.16) * s, xf * Transform3D(Basis(), Vector3(0, 0.7, 0.13) * s), Color("C99A60"), 0.008)
	for k in 4:
		bb(Vector3(0.12, 0.03, 0.03) * s, xf * Transform3D(Basis(Vector3.UP, k * 0.4), Vector3(-0.5 + k * 0.3, 0.73, 0.14) * s), Color(["FDFBF3", "F6E3A8", "F4B8B0", "BFE0EA"][k]), 0.005)
	solid()
	start()
	var line := func(u: Vector2, v: Vector2, col: String) -> void:
		var d := (v - u).normalized() * 0.011
		var q := Vector2(-d.y, d.x)
		_quad4(xf * (Vector3(u.x - q.x, u.y - q.y, 0.048) * s), xf * (Vector3(v.x - q.x, v.y - q.y, 0.048) * s), xf * (Vector3(v.x + q.x, v.y + q.y, 0.048) * s), xf * (Vector3(u.x + q.x, u.y + q.y, 0.048) * s), b * Vector3.BACK, Color(col))
	line.call(Vector2(-0.95, 1.3), Vector2(0.95, 1.3), "FDFBF3")
	for k in 5:
		var x := -0.75 + k * 0.3
		line.call(Vector2(x, 1.3), Vector2(x + 0.15, 1.62), "F6E3A8")
		line.call(Vector2(x + 0.15, 1.62), Vector2(x + 0.3, 1.3), "F6E3A8")
		if k < 4:
			line.call(Vector2(x + 0.15, 1.62), Vector2(x + 0.45, 1.62), "F6E3A8")
	for x in [-0.3, 0.35]:
		line.call(Vector2(x - 0.06, 1.3), Vector2(x - 0.06, 0.9), "F4B8B0")
		line.call(Vector2(x + 0.06, 1.3), Vector2(x + 0.06, 0.9), "F4B8B0")
	for k in 9:
		line.call(Vector2(-0.9 + k * 0.2, 0.86 + 0.02 * (k % 2)), Vector2(-0.7 + k * 0.2, 0.86 + 0.02 * ((k + 1) % 2)), "BFE0EA")
	for k in 8:
		var a := TAU * k / 8.0
		line.call(Vector2(0.72, 1.92) + Vector2.from_angle(a) * 0.1, Vector2(0.72, 1.92) + Vector2.from_angle(a + TAU / 8.0) * 0.1, "F6E3A8")
	done()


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
	var xf := at(p, yaw)
	var pale := "#" + Color(key).lightened(0.4).to_html(false)
	var part := func(size: Vector3, c: Vector3, k: String, tilt := 0.0) -> void:
		sph(size * s, xf * (c * s), k, 8, xf.basis * Basis(Vector3.BACK, tilt))
	part.call(Vector3(0.62, 0.66, 0.54), Vector3(0, 0.32, 0), key)
	part.call(Vector3(0.4, 0.42, 0.2), Vector3(0, 0.31, 0.2), pale)
	part.call(Vector3(0.52, 0.47, 0.46), Vector3(0, 0.82, 0.02), key)
	part.call(Vector3(0.24, 0.18, 0.18), Vector3(0, 0.76, 0.22), pale)
	for x in [-1.0, 1.0]:
		part.call(Vector3(0.19, 0.19, 0.11), Vector3(x * 0.2, 1.04, 0), key)
		part.call(Vector3(0.11, 0.11, 0.06), Vector3(x * 0.2, 1.04, 0.045), pale)
		part.call(Vector3(0.2, 0.44, 0.2), Vector3(x * 0.33, 0.42, 0.1), key, x * 0.5)
		part.call(Vector3(0.25, 0.23, 0.48), Vector3(x * 0.24, 0.12, 0.3), key)
		part.call(Vector3(0.17, 0.17, 0.05), Vector3(x * 0.24, 0.13, 0.535), pale)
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
	start()
	for q in [[Vector3(0.36, 0.24, 0.26), Vector3(0, 0.12, 0), "F8C93A"], [Vector3(0.2, 0.2, 0.19), Vector3(0.1, 0.3, 0), "F8C93A"],
			[Vector3(0.13, 0.045, 0.1), Vector3(0.21, 0.28, 0), "F0803C"], [Vector3(0.16, 0.13, 0.06), Vector3(-0.03, 0.15, 0.115), "EDB92A"],
			[Vector3(0.16, 0.13, 0.06), Vector3(-0.03, 0.15, -0.115), "EDB92A"], [Vector3(0.14, 0.1, 0.12), Vector3(-0.16, 0.19, 0), "F8C93A"],
			[Vector3(0.028, 0.038, 0.028), Vector3(0.165, 0.335, 0.062), "2B2624"], [Vector3(0.028, 0.038, 0.028), Vector3(0.165, 0.335, -0.062), "2B2624"]]:
		lump(q[0] * s, xf * Transform3D(Basis(), q[1] * s), Color(q[2]), 8 if q[0].x > 0.15 else 6, 5 if q[0].x > 0.17 else 4)
	solid()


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


## A toy rocket standing on its fins.
func rocket(p: Vector3, s := 1.0) -> void:
	cyl(0.13 * s, 0.2 * s, p + Vector3(0, 0.22 * s, 0), CREAM, 16, 0.16 * s)
	cyl(0.16 * s, 0.34 * s, p + Vector3(0, 0.49 * s, 0), CREAM, 16)
	cyl(0.165 * s, 0.05 * s, p + Vector3(0, 0.4 * s, 0), "3B82CC", 16)
	cyl(0.16 * s, 0.16 * s, p + Vector3(0, 0.74 * s, 0), "E0483A", 16, 0.11 * s)
	cyl(0.11 * s, 0.16 * s, p + Vector3(0, 0.9 * s, 0), "E0483A", 16, 0.015 * s)
	cyl(0.07 * s, 0.1 * s, p + Vector3(0, 0.1 * s, 0), "4A4F58", 12, 0.1 * s)
	var front := Basis(Vector3.RIGHT, PI / 2.0)
	cyl(0.075 * s, 0.02 * s, p + Vector3(0, 0.56 * s, 0.155 * s), "F5B82E", 14, -1.0, front)
	cyl(0.055 * s, 0.03 * s, p + Vector3(0, 0.56 * s, 0.157 * s), "8CC3DC", 14, -1.0, front)
	for k in 4:
		var b := Basis(Vector3.UP, PI / 4.0 + k * PI / 2.0)
		prism([Vector2(0.12 * s, 0.38 * s), Vector2(0.12 * s, 0.14 * s), Vector2(0.26 * s, 0.0), Vector2(0.28 * s, 0.14 * s)], 0.035 * s, Transform3D(b, p), "E0483A")


## A tin robot, looking along +z before the turn.
func robot(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw)
	var part := func(size: Vector3, c: Vector3, key: String, bevel := 0.02) -> void:
		bb(size * s, xf * Transform3D(Basis(), c * s), Color(key), bevel * s)
	start()
	for x in [-0.09, 0.09]:
		part.call(Vector3(0.13, 0.05, 0.2), Vector3(x, 0.025, 0.02), "E0483A")
		part.call(Vector3(0.08, 0.16, 0.08), Vector3(x, 0.12, 0), "7F8A98")
		part.call(Vector3(0.07, 0.26, 0.08), Vector3(x * 2.55, 0.36, 0), "7F8A98")
		part.call(Vector3(0.09, 0.07, 0.11), Vector3(x * 2.55, 0.2, 0.01), "E0483A")
	part.call(Vector3(0.36, 0.34, 0.24), Vector3(0, 0.36, 0), "5FA8C8")
	part.call(Vector3(0.22, 0.16, 0.02), Vector3(0, 0.39, 0.122), "F5EBD0")
	part.call(Vector3(0.28, 0.22, 0.22), Vector3(0, 0.67, 0), "5FA8C8")
	part.call(Vector3(0.14, 0.03, 0.02), Vector3(0, 0.61, 0.112), "3B4048")
	for k in 3:
		part.call(Vector3(0.04, 0.04, 0.02), Vector3(-0.06 + k * 0.06, 0.42, 0.134), ["E0483A", "F5B82E", "55B266"][k], 0.006)
	solid()
	var f := xf.basis * Basis(Vector3.RIGHT, PI / 2.0)
	for x in [-0.065, 0.065]:
		m._cyl(0.038 * s, 0.03 * s, Transform3D(f, xf * (Vector3(x, 0.7, 0.115) * s)), "F5B82E", 12)
		m._cyl(0.018 * s, 0.034 * s, Transform3D(f, xf * (Vector3(x, 0.7, 0.117) * s)), "2B2624", 8)
	cyl(0.01 * s, 0.1 * s, xf * (Vector3(0, 0.82, 0) * s), "7F8A98", 6)
	sph(Vector3.ONE * 0.05 * s, xf * (Vector3(0, 0.88, 0) * s), "E0483A", 10)


## A long-necked dinosaur in soft plastic, its head along +x.
func dinosaur(p: Vector3, yaw: float, s := 1.0, key := "7DB86A") -> void:
	var xf := at(p, yaw) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var col := Color(key)
	start()
	# The body, its poles along its length.
	lump(Vector3(0.36, 0.64, 0.36), xf * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, 0.38, 0)), col, 8, 6)
	tube([Vector3(0.12, 0.38, 0), Vector3(0.24, 0.47, 0), Vector3(0.34, 0.62, 0), Vector3(0.41, 0.78, 0), Vector3(0.46, 0.92, 0)],
		[0.15, 0.125, 0.095, 0.078, 0.07], xf, [col])
	tube([Vector3(-0.14, 0.4, 0), Vector3(-0.28, 0.37, 0), Vector3(-0.42, 0.315, 0), Vector3(-0.57, 0.27, 0), Vector3(-0.76, 0.255, 0)],
		[0.16, 0.125, 0.09, 0.055, 0.014], xf, [col])
	lump(Vector3(0.16, 0.27, 0.16), xf * Transform3D(Basis(Vector3.BACK, -PI / 2.0 - 0.12), Vector3(0.53, 0.955, 0)), col, 7, 5)
	for x in [-0.17, 0.17]:
		for z in [-0.1, 0.1]:
			tube([Vector3(x, 0.3, z), Vector3(x, 0.14, z), Vector3(x, 0.02, z)], [0.085, 0.068, 0.072], xf, [col.darkened(0.04)], 6)
	for k in 6:
		lump(Vector3(0.08, 0.035, 0.1), xf * Transform3D(Basis(), Vector3(-0.2 + k * 0.08, 0.545 - absf(k - 2.5) * 0.012, 0.05 * (1 if k % 2 else -1))), Color("5A9A50"), 6, 3)
	for z in [-0.066, 0.066]:
		lump(Vector3(0.03, 0.036, 0.024), xf * Transform3D(Basis(), Vector3(0.575, 0.985, z)), Color("2B2624"), 5, 3)
	solid()


## A tin drum with its sticks.
func drum(p: Vector3, s := 1.0) -> void:
	cyl(0.3 * s, 0.3 * s, p + Vector3(0, 0.16 * s, 0), "E0483A", 22)
	for y in [0.025, 0.3]:
		cyl(0.315 * s, 0.045 * s, p + Vector3(0, y * s, 0), "F5B82E", 22)
	cyl(0.29 * s, 0.012 * s, p + Vector3(0, 0.325 * s, 0), CREAM, 22)
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 0.5) / 10.0
		var c := TAU * (k + 1) / 10.0
		for q in [[a, b, 0.05, 0.275], [c, b, 0.05, 0.275]]:
			beam(p + Vector3(cos(q[0]) * 0.306, q[2], sin(q[0]) * 0.306) * s, p + Vector3(cos(q[1]) * 0.306, q[3], sin(q[1]) * 0.306) * s, 0.008 * s, CREAM, 4)
	for q in [[0.35, 0.05], [-0.25, -0.06]]:
		var b := Basis(Vector3.UP, q[0]) * Basis(Vector3.BACK, PI / 2.0)
		var c := p + Vector3(0, 0.35, q[1]) * s
		m._cyl(0.013 * s, 0.46 * s, Transform3D(b, c), "E2BA85", 8)
		sph(Vector3.ONE * 0.05 * s, c + b * Vector3(0, 0.24, 0) * s, "E2BA85", 8)


## A framed picture on the back wall, its middle at p.
func framed(p: Vector3, size: Vector2, kind: int) -> void:
	start()
	bb(Vector3(size.x, size.y, 0.05), at(p), Color("E2BA85"), 0.015)
	var o := p + Vector3(-size.x / 2.0 + 0.07, -size.y / 2.0 + 0.07, 0.0262)
	var w := size.x - 0.14
	var hh := size.y - 0.14
	quad(o, Vector3(w, 0, 0), Vector3(0, hh, 0), Vector3.BACK, Color(["BFE3F0", "F7E3B0", "CFE6C8"][kind % 3]))
	quad(o + Vector3(0, 0, 0.001), Vector3(w, 0, 0), Vector3(0, hh * 0.3, 0), Vector3.BACK, Color(["8CC474", "7FC0E0", "E8B878"][kind % 3]))
	var c := o + Vector3(w * 0.5, hh * 0.45, 0.002)
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		var r := hh * 0.2
		tri3(c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, Vector3.BACK, Color(["E0483A", "3B82CC", "F07F5A"][kind % 3]))
	done()


## A cushion or beanbag: a soft lump.
func beanbag(p: Vector3, size: Vector3, key: String, yaw := 0.0) -> void:
	# A pear: one soft shape, wide and sagging below, gathered at the top.
	start()
	var rows := [[0.0, 0.36], [0.06, 0.47], [0.2, 0.5], [0.38, 0.45], [0.56, 0.35], [0.74, 0.25], [0.88, 0.15], [0.95, 0.05], [1.0, 0.07]]
	var n := 12
	var P := func(r: int, k: int) -> Vector3:
		var a := TAU * (k + 0.5 * (r % 2)) / n
		var q: Array = rows[r]
		var bump := 1.0 + 0.05 * sin(a * 3.0 + r)
		return p + Basis(Vector3.UP, yaw) * Vector3(cos(a) * q[1] * bump * size.x, q[0] * size.y, (sin(a) * q[1] * bump - 0.16 * q[0]) * size.z)
	var mid := p + Vector3(0, size.y * 0.4, 0)
	for r in rows.size() - 1:
		for k in n:
			var o := r % 2
			for t in [[P.call(r, k), P.call(r, k + 1), P.call(r + 1, k + o)], [P.call(r + 1, k), P.call(r + 1, k + 1), P.call(r, k + 1 - o)]]:
				var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if nn.dot((t[0] + t[1] + t[2]) / 3.0 - mid) < 0.0:
					nn = -nn
				tri3(t[0], t[1], t[2], nn, Color(key))
	solid()


## What was added since `before`, turning about c ("spin"), in radians a second.
func turning(before: int, c: Vector3, speed: float, axis := Vector3.UP) -> void:
	var parts: Array = m.get_children().slice(before)
	var node := Node3D.new()
	node.position = c
	node.set_meta("spin", Vector4(axis.x, axis.y, axis.z, speed))
	m.add_child(node)
	for q: Node in parts:
		var xf := (q as Node3D).transform
		m.remove_child(q)
		node.add_child(q)
		(q as Node3D).transform = Transform3D(Basis(), -c) * xf


## A floor cushion, its bottom middle at p: full and flat on top, its corners
## drawn in, piping round the edge. `seed_n` varies the creases.
func cushion(p: Vector3, size: Vector3, key: String, piping: String, seed_n := 0) -> void:
	start()
	var n := 12
	var col := Color(key)
	var P := func(i: int, j: int, s: float) -> Vector3:
		var u := -cos(PI * i / n)
		var v := -cos(PI * j / n)
		# Edges drawn in between the corners; thick almost up to the edge.
		var x := u * (1.0 - 0.03 * pow(absf(v), 6.0))
		var z := v * (1.0 - 0.03 * pow(absf(u), 6.0))
		var t := pow(maxf(0.0, (1.0 - pow(absf(u), 7.0)) * (1.0 - pow(absf(v), 7.0))), 0.42)
		var crease := 1.0 - 0.035 * (0.5 + 0.5 * sin(u * 5.0 + v * 3.0 + seed_n * 2.1)) * (1.0 if absf(v) > 0.55 else 0.25)
		return p + Vector3(x * size.x / 2.0, size.y / 2.0 * (1.0 + s * t * crease), z * size.z / 2.0)
	for s in [-1.0, 1.0]:
		for i in n:
			for j in n:
				var a: Vector3 = P.call(i, j, s)
				var b: Vector3 = P.call(i + 1, j, s)
				var c: Vector3 = P.call(i + 1, j + 1, s)
				var d: Vector3 = P.call(i, j + 1, s)
				for t in [[a, b, c], [a, c, d]]:
					var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
					if nn.length() < 1e-9:
						continue
					nn = nn.normalized() * (1.0 if nn.y * s > 0.0 else -1.0)
					tri3(t[0], t[1], t[2], nn, col)
	solid()
	for i in n:
		for q in [[i, 0, i + 1, 0], [i, n, i + 1, n], [0, i, 0, i + 1], [n, i, n, i + 1]]:
			beam(P.call(q[0], q[1], 0.0), P.call(q[2], q[3], 0.0), 0.016, piping, 5)


## A wooden aeroplane on its wheels, its nose along +x; `prop`: one propeller
## on the nose, otherwise an airliner with an engine under each wing.
func toy_plane(p: Vector3, yaw: float, key: String, s := 1.0, prop := false) -> void:
	var xf := at(p, yaw)
	var b := xf.basis
	var along := b * Basis(Vector3.BACK, -PI / 2.0)      # a cylinder's top toward the nose
	var body := CREAM if not prop else key
	var y := 0.19
	m._cyl(0.085 * s, 0.4 * s, Transform3D(along, xf * (Vector3(0.02, y, 0) * s)), body, 16)
	sph(Vector3(0.26, 0.17, 0.17) * s, xf * (Vector3(0.22, y, 0) * s), body, 16, b)
	m._cyl(0.085 * s, 0.3 * s, Transform3D(b * Basis(Vector3.BACK, PI / 2.0 - 0.12), xf * (Vector3(-0.325, y + 0.016, 0) * s)), body, 16, 0.025 * s)
	start()
	bb(Vector3(0.17, 0.022, 0.98) * s, xf * Transform3D(Basis(), Vector3(0.03, y - (0.03 if not prop else -0.03), 0) * s), Color(key if not prop else CREAM), 0.009 * s)
	bb(Vector3(0.1, 0.018, 0.36) * s, xf * Transform3D(Basis(), Vector3(-0.41, y + 0.035, 0) * s), Color(key if not prop else CREAM), 0.007 * s)
	if not prop:
		for z in [-1.0, 1.0]:
			for k in 6:
				quad(xf * (Vector3(-0.15 + k * 0.055, y + 0.015, z * 0.0868) * s), b * Vector3(0.028 * s, 0, 0), Vector3(0, 0.03 * s, 0), b * Vector3(0, 0, z), Color("5E8FB5"))
	solid()
	prism([Vector2(-0.47, y + 0.03) * s, Vector2(-0.33, y + 0.04) * s, Vector2(-0.43, y + 0.21) * s, Vector2(-0.5, y + 0.21) * s], 0.022 * s, xf, key if not prop else CREAM)
	sph(Vector3(0.13, 0.1, 0.12) * s, xf * (Vector3(0.2 if not prop else 0.1, y + 0.065, 0) * s), "5E8FB5", 12, b)
	if prop:
		sph(Vector3.ONE * 0.06 * s, xf * (Vector3(0.355, y, 0) * s), "E3B23C", 10, b)
		start()
		bb(Vector3(0.012, 0.3, 0.035) * s, xf * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.36, y, 0) * s), Color("B98650"), 0.004 * s)
		solid()
	else:
		for z in [-0.26, 0.26]:
			m._cyl(0.042 * s, 0.14 * s, Transform3D(along, xf * (Vector3(0.09, y - 0.075, z) * s)), key, 12, 0.05 * s)
	var side := b * Basis(Vector3.RIGHT, PI / 2.0)
	for q in [[0.2, 0.0], [-0.03, 0.09], [-0.03, -0.09]]:
		m._cyl(0.035 * s, 0.025 * s, Transform3D(side, xf * (Vector3(q[0], 0.035, q[1]) * s)), "3B4048", 12)
		beam(xf * (Vector3(q[0], 0.035, q[1]) * s), xf * (Vector3(q[0], y - 0.06, q[1] * 0.6) * s), 0.01 * s, "8A919B", 5)


## A folded paper dart lying on the floor, its nose along +x.
func paper_plane(p: Vector3, yaw: float, key: String, s := 1.0) -> void:
	start()
	var xf := at(p, yaw)
	var P := func(x: float, y: float, z: float) -> Vector3: return xf * (Vector3(x, y, z) * s)
	var c := Color(key)
	for z in [-1.0, 1.0]:
		tri3(P.call(0.26, 0.075, 0), P.call(-0.22, 0.1, 0.02 * z), P.call(-0.22, 0.115, 0.2 * z), xf.basis * Vector3(0, 1, -0.05 * z), c if z > 0.0 else c.darkened(0.04))
		tri3(P.call(0.26, 0.075, 0), P.call(-0.22, 0.1, 0.02 * z), P.call(-0.22, 0.0, 0), xf.basis * Vector3(0, 0, z), c.darkened(0.12))
	solid()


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


## An upright ellipse facing us, into the mesh being made.
func oval(c: Vector3, r: Vector2, col: Color, n := 16) -> void:
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		tri3(c, c + Vector3(cos(a) * r.x, sin(a) * r.y, 0), c + Vector3(cos(b) * r.x, sin(b) * r.y, 0), Vector3.BACK, col)


## A window, its curtains drawn back, sky and a tree outside.
func room_window(c: Vector3, size: Vector2, sky := "CFE3EA", cloth := "E4D0C6") -> void:
	var w := size.x
	var hh := size.y
	start()
	quad(c + Vector3(-w / 2.0, -hh / 2.0, 0), Vector3(w, 0, 0), Vector3(0, hh, 0), Vector3.BACK, Color(sky))
	oval(c + Vector3(0.6, -0.5, 0.003), Vector2(0.62, 0.5), Color("B5CBA9"))
	oval(c + Vector3(0.2, -0.62, 0.005), Vector2(0.55, 0.4), Color("A9C29C"))
	quad(c + Vector3(-w / 2.0, -hh / 2.0, 0.007), Vector3(w, 0, 0), Vector3(0, 0.3, 0), Vector3.BACK, Color("BFD2AE"))
	oval(c + Vector3(-0.6, 0.55, 0.003), Vector2(0.34, 0.12), Color("F4F8F8"))
	oval(c + Vector3(-0.42, 0.62, 0.004), Vector2(0.2, 0.12), Color("F4F8F8"))
	var fr := Color("F6F0E2")
	for x in [-w / 2.0, 0.0, w / 2.0]:
		bb(Vector3(0.1 if x != 0.0 else 0.06, hh + 0.1, 0.08), at(c + Vector3(x, 0, 0.02)), fr, 0.01)
	for yy in [-hh / 2.0, 0.1, hh / 2.0]:
		bb(Vector3(w + 0.1, 0.1 if yy != 0.1 else 0.06, 0.08), at(c + Vector3(0, yy, 0.02)), fr, 0.01)
	bb(Vector3(w + 0.4, 0.07, 0.26), at(c + Vector3(0, -hh / 2.0 - 0.06, 0.12)), fr, 0.015)
	# Curtains in folds.
	for side in [-1.0, 1.0]:
		for k in 5:
			bb(Vector3(0.12, hh + 0.5, 0.1), at(c + Vector3(side * (w / 2.0 + 0.04 + k * 0.1), 0.02, 0.12 + 0.03 * (k % 2))), Color(cloth).darkened(0.06 * (k % 2)), 0.04)
	done(true)
	beam(c + Vector3(-w / 2.0 - 0.75, hh / 2.0 + 0.3, 0.16), c + Vector3(w / 2.0 + 0.75, hh / 2.0 + 0.3, 0.16), 0.03, "B99468", 8)
