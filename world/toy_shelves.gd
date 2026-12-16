## Two shelves, the Toy room's fifth place and its first double decker: a gap
## between two long, low bookcases. The road runs along their tops, the railway
## through them on the shelf below; under that are books, baskets and boxes.
## Behind, on the pale mat of letters, stand an open dolls' house and a big
## wheel built from a kit, which turns while a card runs a test.
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -9.4
## The lower deck's road, under the upper one (the scenario's deck2.y).
const LOW := -0.6
const WOOD := "DCC8A4"
const EDGE := "C9AE80"
## Sun-paled paint: the bright pieces are the bridges'.
const PALE := ["D9A79A", "E6CF9A", "9DB9CC", "A9C4A2", "BDAECB", "E3BC9A"]
const RUN := 7.6


func build() -> void:
	m.flat_shapes = false
	rng.seed = 505
	near_z = 6.6
	sun_patch(Vector2(-1.2, 2.9), Vector2(2.3, 0.0), Vector2(1.1, -2.1), 2, 2)
	sun_patch(Vector2(-6.2, -1.0), Vector2(2.3, 0.0), Vector2(1.1, -2.1), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "A9BCCB")
	_letter_mat()
	for side in [-1.0, 1.0]:
		_case(side)
	toy_road()
	_low_rails()
	_road_toys()
	_dolls_house(Vector3(-2.3, bed_y, -5.6))
	_big_wheel(Vector3(1.75, bed_y, -5.2))
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A play mat of foam squares that lock together, a letter on each.
func _letter_mat() -> void:
	start()
	var w := 0.86
	var cols := ["A9C2A4", "BDB0CC", "D3C292", "A2BDCC", "CDA99D"]
	var ink := ["84A37F", "9889AE", "B39E66", "7C9DB2", "AD8478"]
	var letters := ["B", "R", "I", "D", "G", "E", "S", "T", "O", "Y", "A", "C", "H", "K", "N", "P", "U", "W"]
	var signs := []
	for i in 5:
		for j in 4:
			var c := Vector2((i - 2) * w - 0.06, -3.0 + j * w)
			var k := (i * 2 + j * 3) % 5
			bb(Vector3(w - 0.012, 0.03, w - 0.012), at(Vector3(c.x, bed_y + 0.015, c.y)), Color(cols[k]), 0.006)
			# The tongues that lock into the next square.
			for q in [[0.5, -0.22], [0.5, 0.22]]:
				if i < 4:
					disc(c + Vector2(q[0], q[1]) * w, Vector2(0.06, 0.06), bed_y + 0.0312, Color(cols[k]), 12)
				if j < 3:
					disc(c + Vector2(q[1], q[0]) * w, Vector2(0.06, 0.06), bed_y + 0.0312, Color(cols[k]), 12)
			signs.append([letters[(i * 4 + j) % letters.size()], c, ink[k]])
	done(true)
	for q in signs:
		label(q[0], Vector3(q[1].x, bed_y + 0.034, q[1].y), Vector3.UP, 300, Color(q[2]))
		# Lying flat, read from the front.
		(m.get_child(-1) as Node3D).basis = Basis(Vector3.RIGHT, -PI / 2.0)


## A long low bookcase, open in front and behind: posts, a top for the road, a
## shelf for the railway, one at the foot of the bridges' deepest pins, a base.
func _case(side: float) -> void:
	start()
	var wood := Color(WOOD)
	var edge_col := Color(EDGE)
	var top := top_at(side) - 0.03
	var mid := half + RUN / 2.0
	# [the board's top, thickness]: top, railway shelf, low shelf, base.
	for q in [[top, 0.07], [top_at(side) + LOW - 0.045, 0.05], [top_at(side) - 1.2, 0.05], [bed_y + 0.14, 0.14]]:
		bb(Vector3(RUN, q[1], 1.02), at(Vector3(side * mid, q[0] - q[1] / 2.0, 0)), wood, 0.012)
		quad(Vector3(side * mid - RUN / 2.0 + 0.02, q[0] - q[1] * 0.5 - 0.006, 0.5112), Vector3(RUN - 0.04, 0, 0), Vector3(0, 0.012, 0), Vector3.BACK, edge_col)
	# Posts, the first pair at the gap: there the pieces are pinned.
	var x := half + 0.035
	while x < half + RUN:
		for z in [-0.475, 0.475]:
			bb(Vector3(0.07, top - bed_y, 0.07), at(Vector3(side * x, (top + bed_y) / 2.0, z)), wood, 0.012)
		x += 1.55
	# Brackets under the top, and brass pins for the shelves.
	for k in 3:
		for y in [LOW - 0.1, -1.25]:
			bb(Vector3(0.03, 0.03, 0.1), at(Vector3(side * (half + 0.12 + k * 1.55), y - 0.02, 0.44)), Color("C9A14F"), 0.004)
	solid()
	_shelf_things(side)


## What stands on the two low shelves: rows of books, baskets, boxes.
func _shelf_things(side: float) -> void:
	var y1 := top_at(side) - 1.2
	var y0 := bed_y + 0.14
	for bay in 5:
		var x0 := half + 0.12 + bay * 1.55
		var kind := (bay + (0 if side < 0.0 else 2)) % 4
		# Between the low shelf and the railway's: 0.5 high.
		if kind == 0 or kind == 3:
			start()
			var x := x0 + 0.04
			var k := 0
			while x < x0 + 1.3:
				var t := rng.randf_range(0.06, 0.12)
				var hh := rng.randf_range(0.36, 0.48)
				bb(Vector3(t - 0.005, hh, 0.62), Transform3D(Basis(), Vector3(side * (x + t / 2.0), y1 + hh / 2.0, 0.08)), Color(COVERS[(k * 3 + bay) % COVERS.size()]).lerp(Color("F1E6CF"), 0.28), 0.01)
				quad(Vector3(side * (x + t / 2.0) - t / 2.0 + 0.012, y1 + hh * 0.72, 0.3908), Vector3(t - 0.028, 0, 0), Vector3(0, hh * 0.12, 0), Vector3.BACK, Color("F6ECD2"))
				x += t
				k += 1
			solid()
		elif kind == 1:
			for k in 2:
				_basket(Vector3(side * (x0 + 0.36 + k * 0.68), y1, 0.05), Vector3(0.58, 0.3, 0.7), ["D8B98A", "C9A672"][k], k + bay)
		else:
			start()
			var pile := y1
			for k in 3:
				var t := 0.1
				book(Vector3(side * (x0 + 0.4), pile, 0.05), Vector3(0.66, t, 0.6), rng.randf_range(-0.12, 0.12), Color(COVERS[(k * 2 + 1) % 8]).lerp(Color("F1E6CF"), 0.25))
				pile += t
			solid()
			stacking_rings(Vector3(side * (x0 + 1.05), y1, 0.1), 0.95)
		# Between the base and the low shelf: 0.46 high, storage boxes.
		start()
		for k in 2:
			var c := Vector3(side * (x0 + 0.36 + k * 0.7), y0 + 0.19, 0.02)
			var col := Color(PALE[(bay * 2 + k + (0 if side < 0.0 else 3)) % 6])
			bb(Vector3(0.64, 0.38, 0.86), at(c), col, 0.02)
			bb(Vector3(0.2, 0.06, 0.02), at(c + Vector3(0, 0.05, 0.432)), col.darkened(0.22), 0.008)
			quad(c + Vector3(-0.13, -0.11, 0.4312), Vector3(0.26, 0, 0), Vector3(0, 0.09, 0), Vector3.BACK, Color("F8F1DF"))
			quad(c + Vector3(-0.1, -0.07, 0.4318), Vector3(0.2, 0, 0), Vector3(0, 0.012, 0), Vector3.BACK, col.darkened(0.3))
		solid()


## A woven basket with toys showing over its rim.
func _basket(p: Vector3, size: Vector3, key: String, n: int) -> void:
	start()
	var rows := 6
	for k in rows:
		var f := 1.0 + 0.012 * (k % 2)
		bb(Vector3(size.x * f, size.y / rows - 0.004, size.z * f), at(p + Vector3(0, size.y * (k + 0.5) / rows, 0)), Color(key).darkened(0.07 * (k % 2)), 0.01)
	bb(Vector3(size.x + 0.03, 0.03, size.z + 0.03), at(p + Vector3(0, size.y, 0)), Color(key).lightened(0.12), 0.012)
	solid()
	for k in 3:
		var q := p + Vector3(-0.17 + k * 0.17, size.y + 0.015, 0.12 - 0.1 * (k % 2))
		if (k + n) % 3 == 0:
			sph(Vector3.ONE * 0.17, q, PALE[(k + n) % 6], 12)
		else:
			start()
			bb(Vector3(0.12, 0.12, 0.12), at(q + Vector3(0, 0.01, 0), 0.4 * k), Color(PALE[(k + n * 2) % 6]), 0.012)
			solid()


## The railway on the lower shelf, as on the bridge: sleepers on a pale bed,
## two rails.
func _low_rails() -> void:
	start()
	for side in [-1.0, 1.0]:
		var top := top_at(side) + LOW
		var k := 0
		var x := half + 0.036
		while x < half + RUN:
			bb(Vector3(0.036, 0.018, 0.45), at(Vector3(side * x, top - 0.022, 0)), Color(["B98650", "AD7B47", "C2905A"][k % 3]), 0.003)
			x += 0.072
			k += 1
		bb(Vector3(RUN, 0.012, 0.44), at(Vector3(side * (half + RUN / 2.0), top - 0.038, 0)), Color("E9DDC2"), 0.004)
		for z in [-0.135, 0.135]:
			bb(Vector3(RUN, 0.014, 0.022), at(Vector3(side * (half + RUN / 2.0), top - 0.007, z)), Color("8C96A3"), 0.002)
	done(true)


## On the tops beside the road: lighthouse blocks at the bridge's ends, small
## trees, a bus stop, street lamps.
func _road_toys() -> void:
	for side in [-1.0, 1.0]:
		var y := top_at(side) - 0.03
		for z in [-0.4, 0.4]:
			start()
			bb(Vector3(0.1, 0.1, 0.1), at(Vector3(side * (half + 0.07), y + 0.05, z)), Color("E0574A"), 0.01)
			bb(Vector3(0.085, 0.07, 0.085), at(Vector3(side * (half + 0.07), y + 0.135, z)), Color("FBF3DF"), 0.01)
			solid()
			sph(Vector3.ONE * 0.075, Vector3(side * (half + 0.07), y + 0.2, z), "F5B82E", 12)
		toy_tree(Vector3(side * 2.0, y, -0.41), 0.6, "86B585", side > 0.0)
		toy_tree(Vector3(side * 2.7, y, -0.42), 0.7, "78A88A", side < 0.0)
		toy_tree(Vector3(side * 4.1, y, -0.42), 0.7, "86B585")
		# A street lamp.
		beam(Vector3(side * 2.35, y, -0.42), Vector3(side * 2.35, y + 0.42, -0.42), 0.011, "7D8794", 6)
		beam(Vector3(side * 2.35, y + 0.42, -0.42), Vector3(side * 2.35, y + 0.44, -0.28), 0.009, "7D8794", 6)
		sph(Vector3(0.05, 0.035, 0.05), Vector3(side * 2.35, y + 0.425, -0.27), "FFF0B8", 8)
	# A peg family waiting at the stop on the left.
	var yl := top_at(-1.0) - 0.03
	for q in [[-3.1, 1.0, "D9736A", "F0CBA4"], [-3.25, 0.8, "6FA5C4", "8A5E3C"], [-3.37, 0.62, "E3BE62", "F0CBA4"]]:
		cyl(0.036 * q[1], 0.12 * q[1], Vector3(q[0], yl + 0.06 * q[1], -0.4), q[2], 12, 0.026 * q[1])
		sph(Vector3.ONE * 0.07 * q[1], Vector3(q[0], yl + 0.15 * q[1], -0.4), q[3], 12)
	beam(Vector3(-2.95, yl, -0.42), Vector3(-2.95, yl + 0.3, -0.42), 0.01, "7D8794", 6)
	start()
	bb(Vector3(0.13, 0.1, 0.015), at(Vector3(-2.95, yl + 0.32, -0.42)), Color("F5B82E"), 0.005)
	solid()


## An open dolls' house: three floors of small furnished rooms, a pitched roof.
func _dolls_house(p: Vector3) -> void:
	var w := 2.5
	var fh := 0.92
	var d := 0.95
	var wall := Color("D9BDB6")
	start()
	bb(Vector3(w + 0.3, 0.12, d + 0.35), at(p + Vector3(0, 0.06, 0.05)), Color("C7D2B8"), 0.03)
	var y0 := p.y + 0.12
	for k in 4:
		bb(Vector3(w, 0.05, d), at(Vector3(p.x, y0 + k * fh, p.z)), Color("F3EBDB"), 0.01)
	for s in [-1.0, 0.12, 1.0]:
		bb(Vector3(0.05, fh * (3.0 if absf(s) == 1.0 else 2.0), d), at(Vector3(p.x + s * (w / 2.0 - 0.025), y0 + fh * (1.5 if absf(s) == 1.0 else 1.0), p.z)), wall, 0.01)
	var papers := ["D3A9A6", "A3C0BE", "D2BF8C", "B3A8CC", "AEC49F"]
	for f in 3:
		for r in (2 if f < 2 else 1):
			var x0 := -w / 2.0 + 0.05 if r == 0 else 0.15 + 0.025
			var ww := (w / 2.0 + 0.1 if r == 0 else w / 2.0 - 0.2) if f < 2 else w - 0.1
			var o := Vector3(p.x + x0, y0 + f * fh + 0.025, p.z - d / 2.0 + 0.03)
			quad(o, Vector3(ww, 0, 0), Vector3(0, fh - 0.05, 0), Vector3.BACK, Color(papers[f * 2 + r]))
			# Wallpaper stripes, a skirting.
			var x := 0.06
			while x < ww - 0.04:
				quad(o + Vector3(x, 0, 0.001), Vector3(0.022, 0, 0), Vector3(0, fh - 0.05, 0), Vector3.BACK, Color(papers[f * 2 + r]).lightened(0.22))
				x += 0.11
			quad(o + Vector3(0, 0, 0.002), Vector3(ww, 0, 0), Vector3(0, 0.05, 0), Vector3.BACK, Color("FBF6EA"))
	solid()
	# The roof: two slopes of scalloped tiles, a chimney, a round window.
	var ry := y0 + 3.0 * fh
	prism([Vector2(-w / 2.0 - 0.02, 0), Vector2(w / 2.0 + 0.02, 0), Vector2(0, 0.95)], 0.04, at(Vector3(p.x, ry + 0.02, p.z + d / 2.0 - 0.2)), "E9D5CF")
	start()
	for s in [-1.0, 1.0]:
		var run := Vector3(-s * (w / 2.0 + 0.16), 1.04, 0)
		var l := run.length()
		var xf := Transform3D(Basis(Vector3.BACK, atan2(run.y, run.x)), Vector3(p.x + s * (w / 2.0 + 0.16), ry - 0.02, p.z) + run / 2.0)
		bb(Vector3(l, 0.05, d + 0.14), xf, Color("A9838A"), 0.012)
		for k in 8:
			bb(Vector3(0.03, 0.02, d + 0.16), xf * Transform3D(Basis(), Vector3(-l / 2.0 + (k + 0.6) * l / 8.0, 0.032 * -s * signf(run.x) * 1.0, 0)), Color("BC979B"), 0.006)
	bb(Vector3(0.2, 0.6, 0.2), at(Vector3(p.x + 0.72, ry + 0.75, p.z - 0.1)), Color("D3BBB0"), 0.012)
	bb(Vector3(0.25, 0.06, 0.25), at(Vector3(p.x + 0.72, ry + 1.06, p.z - 0.1)), Color("F3EBDB"), 0.012)
	solid()
	var eye := Vector3(p.x, ry + 0.42, p.z + d / 2.0 - 0.17)
	start()
	for k in 16:
		var a0 := TAU * k / 16.0
		var a1 := TAU * (k + 1) / 16.0
		tri3(eye, eye + Vector3(cos(a0), sin(a0), 0) * 0.18, eye + Vector3(cos(a1), sin(a1), 0) * 0.18, Vector3.BACK, Color("FBF6EA"))
		tri3(eye + Vector3(0, 0, 0.002), eye + Vector3(cos(a0) * 0.14, sin(a0) * 0.14, 0.002), eye + Vector3(cos(a1) * 0.14, sin(a1) * 0.14, 0.002), Vector3.BACK, Color("A9C8D6"))
	done()
	# The furniture. Ground floor: a kitchen and a sitting room; then a
	# bathroom and a bedroom; a nursery under the roof.
	var zf := p.z + 0.05
	start()
	var f0 := y0 + 0.025
	var f1 := f0 + fh
	var f2 := f1 + fh
	for q in [
			# size, middle (x from the house's middle, y, z), colour
			[0.32, 0.36, 0.28, -0.98, f0 + 0.18, -0.2, "DDE5E3"], [0.5, 0.34, 0.28, -0.55, f0 + 0.17, -0.2, "B9CBB2"], [0.52, 0.03, 0.3, -0.55, f0 + 0.355, -0.2, "F3EBDB"],
			[0.46, 0.03, 0.34, -0.42, f0 + 0.27, 0.18, "D9B98A"], [0.03, 0.26, 0.03, -0.62, f0 + 0.13, 0.18, "D9B98A"], [0.03, 0.26, 0.03, -0.22, f0 + 0.13, 0.18, "D9B98A"],
			[0.66, 0.16, 0.3, 0.66, f0 + 0.1, -0.1, "A7B9CF"], [0.66, 0.36, 0.09, 0.66, f0 + 0.22, -0.26, "A7B9CF"], [0.1, 0.26, 0.3, 0.32, f0 + 0.14, -0.1, "97ABC4"], [0.1, 0.26, 0.3, 1.0, f0 + 0.14, -0.1, "97ABC4"],
			[0.62, 0.2, 0.3, -0.72, f1 + 0.13, 0.0, "FBF6EA"], [0.56, 0.02, 0.24, -0.72, f1 + 0.226, 0.0, "BFDDE6"], [0.2, 0.3, 0.2, -0.16, f1 + 0.15, -0.2, "F3EBDB"],
			[0.72, 0.14, 0.4, 0.62, f1 + 0.1, 0.0, "D9B98A"], [0.7, 0.08, 0.38, 0.62, f1 + 0.19, 0.0, "FBF6EA"], [0.46, 0.085, 0.4, 0.74, f1 + 0.2, 0.0, "D9A79A"], [0.04, 0.36, 0.4, 0.28, f1 + 0.18, 0.0, "C9A672"], [0.14, 0.05, 0.24, 0.4, f1 + 0.25, 0.0, "EADDB9"],
			[0.5, 0.2, 0.3, -0.75, f2 + 0.16, 0.0, "E6CF9A"], [0.5, 0.05, 0.3, 0.1, f2 + 0.03, 0.1, "BDAECB"], [0.36, 0.5, 0.2, 0.9, f2 + 0.25, -0.25, "B9CBB2"]]:
		bb(Vector3(q[0], q[1], q[2]), at(Vector3(p.x + q[3], q[4], zf + q[5])), Color(q[6]), 0.012)
	solid()
	# Lamps, a doll or two.
	for q in [[-0.42, f0], [0.66, f0], [0.62, f1], [0.0, f2]]:
		beam(Vector3(p.x + q[0], q[1] + fh - 0.05, zf), Vector3(p.x + q[0], q[1] + fh - 0.16, zf), 0.005, "9AA3AD", 4)
		cyl(0.075, 0.07, Vector3(p.x + q[0], q[1] + fh - 0.19, zf), "FCE9BE", 12, 0.035)
	for q in [[0.15, f0, "A58CC0", 0.1], [-0.1, f1, "D9736A", 0.2], [-0.2, f2, "6FA5C4", 0.2]]:
		var c := Vector3(p.x + q[0], q[1], zf + q[3])
		cyl(0.065, 0.24, c + Vector3(0, 0.12, 0), q[2], 12, 0.035)
		sph(Vector3.ONE * 0.11, c + Vector3(0, 0.29, 0), "F0CBA4", 12)
		sph(Vector3(0.115, 0.07, 0.115), c + Vector3(0, 0.325, -0.01), "9A7450", 10)


## A big wheel from a building kit: two rims of rods, spokes, eight gondolas.
func _big_wheel(p: Vector3) -> void:
	var c := p + Vector3(0, 1.78, 0)
	var r := 1.35
	start()
	bb(Vector3(2.0, 0.1, 1.0), at(p + Vector3(0, 0.05, 0)), Color("B9C6CE"), 0.02)
	solid()
	for z in [-0.34, 0.34]:
		for s in [-1.0, 1.0]:
			beam(p + Vector3(s * 0.75, 0.1, z), c + Vector3(0, 0, z), 0.032, "AEBFCC", 8)
		beam(p + Vector3(-0.42, 0.85, z), p + Vector3(0.42, 0.85, z), 0.022, "AEBFCC", 6)
		sph(Vector3.ONE * 0.16, c + Vector3(0, 0, z), "E6CF9A", 12)
	var before: int = m.get_child_count()
	start()
	var n := 8
	for z in [-0.2, 0.2]:
		for k in n:
			var a := Vector3(cos(TAU * k / n), sin(TAU * k / n), 0)
			var b := Vector3(cos(TAU * (k + 1) / n), sin(TAU * (k + 1) / n), 0)
			var o := c + Vector3(0, 0, z)
			for q in [[o + a * 0.1, o + a * r, "D6C3A0"], [o + a * r, o + b * r, "D9A79A"], [o + a * r * 0.62, o + b * r * 0.62, "B4C8B0"]]:
				var d: Vector3 = q[1] - q[0]
				bb(Vector3(d.length(), 0.035, 0.03), Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), (q[0] + q[1]) / 2.0), Color(q[2]), 0.008)
	solid()
	for k in n:
		var a := Vector3(cos(TAU * k / n), sin(TAU * k / n), 0)
		beam(c + a * r + Vector3(0, 0, -0.24), c + a * r + Vector3(0, 0, 0.24), 0.02, "F3EBDB", 8)
		# Round gondolas: they look the same whichever way the wheel stands.
		sph(Vector3(0.3, 0.3, 0.26), c + a * r, PALE[k % 6], 14)
		sph(Vector3(0.31, 0.31, 0.1), c + a * r, "F6F0E2", 14)
	beam(c + Vector3(0, 0, -0.42), c + Vector3(0, 0, 0.42), 0.06, "E6CF9A", 12)
	turning(before, c, 0.5, Vector3.BACK)


func _far_side() -> void:
	# A bookcase, a rocking horse, a chest with a bear, pictures, bunting.
	bookcase(Vector3(6.4, bed_y, WALL_Z + 0.55), 3.4, 3.6, 3)
	framed(Vector3(-5.2, bed_y + 3.9, WALL_Z + 0.03), Vector2(1.5, 1.1), 0)
	framed(Vector3(3.2, bed_y + 4.2, WALL_Z + 0.03), Vector2(1.2, 1.4), 2)
	_rocking_horse(Vector3(-5.0, bed_y, -4.3), 0.5)
	blackboard(Vector3(4.3, bed_y, -6.6), -0.25, 0.95)
	bear(Vector3(-5.9, bed_y, -7.4), 1.5, 0.5, "C9A07A", "9DB9CC")
	start()
	for k in 22:
		var x := -7.5 + k * 0.7
		var y := bed_y + 5.0 - 0.45 * absf(sin(k * 0.45))
		tri3(Vector3(x - 0.2, y, WALL_Z + 0.06), Vector3(x + 0.2, y, WALL_Z + 0.06), Vector3(x, y - 0.42, WALL_Z + 0.06), Vector3.BACK, Color(PALE[k % 6]))
	done(true)


func _rocking_horse(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	start()
	var body := Color("E3CDA8")
	# Rockers: short straight lengths along an arc.
	for z in [-0.32, 0.32]:
		for k in 8:
			var a := -0.62 + k * 0.155
			bb(Vector3(0.3, 0.08, 0.07), xf * Transform3D(Basis(Vector3.BACK, a), Vector3(sin(a) * 1.8, 1.84 - cos(a) * 1.8, z)), Color("B98F6A"), 0.015)
	for q in [[-0.5, -0.28, 0.16], [-0.5, 0.28, 0.16], [0.5, -0.28, -0.16], [0.5, 0.28, -0.16]]:
		bb(Vector3(0.13, 0.85, 0.13), xf * Transform3D(Basis(Vector3.BACK, q[2]), Vector3(q[0] * 1.05, 0.55, q[1] * 0.9)), body, 0.03)
	solid()
	sph(Vector3(1.35, 0.6, 0.55), xf * Vector3(0, 1.12, 0), "E3CDA8", 18, xf.basis)
	sph(Vector3(0.42, 0.85, 0.32), xf * Vector3(0.62, 1.5, 0), "E3CDA8", 14, xf.basis * Basis(Vector3.BACK, -0.5))
	sph(Vector3(0.56, 0.3, 0.27), xf * Vector3(0.95, 1.82, 0), "E3CDA8", 14, xf.basis * Basis(Vector3.BACK, -0.45))
	for k in 6:
		sph(Vector3.ONE * 0.2, xf * Vector3(0.38 + k * 0.07, 1.35 + k * 0.12, 0), "A9838A", 8)
	for k in 5:
		sph(Vector3.ONE * (0.2 - k * 0.02), xf * Vector3(-0.68 - k * 0.07, 1.15 - k * 0.1, 0), "A9838A", 8)
	for z in [-1.0, 1.0]:
		sph(Vector3.ONE * 0.05, xf * Vector3(0.98, 1.88, z * 0.125), "3B4048", 8)
		sph(Vector3(0.07, 0.16, 0.05), xf * Vector3(0.74, 2.0, z * 0.08), "E3CDA8", 8, xf.basis)
	start()
	bb(Vector3(0.55, 0.08, 0.58), xf * Transform3D(Basis(), Vector3(-0.05, 1.4, 0)), Color("9DB9CC"), 0.03)
	solid()


func _front() -> void:
	robot(Vector3(-2.35, bed_y, 1.75), 0.5, 1.0)
	xylophone(Vector3(2.5, bed_y, 1.85), -0.25, 1.0)
	beach_ball(Vector3(-3.6, bed_y + 0.3, 1.4), 0.3)
	toy_engine(Vector3(0.55, bed_y + 0.035, 1.35), 2.7, "8E9FC0", 1.1)
	for q in [[1.35, 1.75, 0.4, "E0483A"], [-1.3, 2.1, 2.3, "3B82CC"], [3.6, 1.3, 1.2, "F5B82E"]]:
		crayon(Vector3(q[0], bed_y, q[1]), q[2], q[3], 1.2)
	start()
	for q in [[-0.75, 1.15, 0.3, "E0574A"], [-0.55, 1.5, 0.9, "4E9FD0"], [-0.98, 1.5, 0.1, "F5B82E"]]:
		wood_block(Vector3(q[0], bed_y + 0.03 if absf(q[1]) < 0.4 else bed_y, q[1]), Vector3.ONE * 0.2, q[2], q[3])
	solid()
