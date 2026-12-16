## What the Mountain jungle's places share: plants made leaf by leaf out of
## flat faces (ferns, palms, banana plants, great buttressed trees with
## lianas), mossy rock, falling water in strands, the red dirt road and the
## animals. A place gives its own ground (h) and puts things on it.
## The leaves are single flat pieces drawn from both sides, a plant in a few
## hundred triangles, joined into the valley's meshes (plants_done).
extends "res://world/toy_base.gd"

## Greens from the shade to the light; the far ones paler, for the mist.
const LEAF := ["1B5530", "246236", "2E6F38", "3C7E3B", "1B5B45"]
const LEAF_LIGHT := ["5E9E40", "72AB45", "4C913F"]
const LEAF_DEEP := ["225C39", "2A6A40", "1F5E48"]
const BARK := ["8C7B62", "7E6E58", "998970"]
const MOSS := "4F7F3C"
const ROCKS := ["626B5E", "6F7868", "575F55", "687164"]
const LIANA := "5E6B3C"
const FOAM := "F3FBF8"
const DIRT := ["94603C", "8A5937", "9D6A43"]
const FLOWER := ["E8443C", "F0792E", "F2B630", "E65C93", "B774D6"]


# ---------------------------------------------------------------- pieces

## The places the cards' camera stands at, at rest and in the opening move (with
## a low bridge and a tall one). A leaf's side that none of them sees is not
## made: half of the triangles. Set by unseen_out().
var _eyes: Array[Vector3] = []
## Drop all faces turned away, not only leaves' sides: only for what throws no
## shadow and is not in the water's reflection.
var _drop_backs := false


func unseen_out() -> void:
	_eyes = []
	for q in [[8.0, 9.0, 2.4], [8.0, 9.0, 4.5], [21.0, 20.0, 3.2], [21.0, 20.0, 5.5], [34.0, 30.0, 3.6], [34.0, 30.0, 7.5]]:
		var yaw := deg_to_rad(q[0])
		var pitch := deg_to_rad(q[1])
		_eyes.append(Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(q[2]))


func _seen(p: Vector3, n: Vector3) -> bool:
	if _eyes.is_empty():
		return true
	for e in _eyes:
		if n.dot((e - p).normalized()) > -0.03:
			return true
	return false


func tri3(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	if _drop_backs:
		var t := (b - a).cross(c - a).normalized()
		if t.dot(n) < 0.0:
			t = -t
		if not _seen((a + b + c) / 3.0, t):
			return
	super(a, b, c, n, col)


## Starts a mesh of plants. `far`: they throw no shadow and are not in the
## water's reflection (small plants and the forest behind), so the faces no
## camera sees are left out.
func plants(far := false) -> void:
	_drop_backs = far
	start()


## Ends it: cut into squares when joined, as the ground is. `mirrored`: in the
## water's reflection too.
func plants_done(mirrored := false) -> void:
	var mi := done(true, 1 if mirrored else 2)
	if not _drop_backs:
		mi.cast_shadow = SHADOW
	_drop_backs = false


## A flat piece of a leaf, seen from both sides. Light comes through leaves:
## both sides are lit as if turned a good deal upward, so none goes black.
func two(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if n.y < 0.0:
		n = -n
	var vs := [a, c, b] if (b - a).cross(c - a).dot(n) > 0.0 else [a, b, c]
	var mid := (a + b + c) / 3.0
	for q in [[vs, (n + Vector3.UP * 0.5).normalized(), col], [[vs[0], vs[2], vs[1]], (Vector3.UP * 1.5 - n).normalized(), tint(col, 0.86)]]:
		if not _seen(mid, n if q[0] == vs else -n):
			continue
		for v: Vector3 in q[0]:
			_st.set_normal(q[1])
			_st.set_color(q[2])
			_st.add_vertex(v)


func pick(cols: Array) -> Color:
	return Color(cols[rng.randi() % cols.size()])


func dir_of(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


## The middle of a leaf or a frond at t (0..1): out along `d`, up by `rise`
## and bending down by `droop` (shares of its length).
func _rib(p: Vector3, d: Vector3, l: float, rise: float, droop: float, t: float) -> Vector3:
	return p + d * l * t * (1.0 - 0.16 * t * droop) + Vector3.UP * l * (rise * t - droop * t * t)


## A broad leaf, folded along its middle: one half lighter than the other.
func leaf(p: Vector3, d: Vector3, l: float, w: float, rise: float, droop: float, col: Color, segs := 3, fold := 0.3) -> void:
	var s := d.cross(Vector3.UP).normalized()
	var light := tint(col, 1.1)
	var dark := tint(col, 0.9)
	var rib0 := _rib(p, d, l, rise, droop, 0.0)
	var w0 := 0.0
	for k in segs:
		var t1 := float(k + 1) / segs
		var rib1 := _rib(p, d, l, rise, droop, t1)
		var w1 := w * sin(PI * pow(t1, 0.8)) if k < segs - 1 else 0.0
		for sg in [-1.0, 1.0]:
			var e0: Vector3 = rib0 + s * sg * w0 + Vector3.UP * w0 * fold
			var e1: Vector3 = rib1 + s * sg * w1 + Vector3.UP * w1 * fold
			var c := light if sg > 0.0 else dark
			if w1 > 0.0:
				two(rib0, rib1, e1, c)
			if w0 > 0.0:
				two(rib0, e0, e1, tint(c, 0.97))
		rib0 = rib1
		w0 = w1


## A feathered frond (fern, palm): pointed leaflets down both sides of a rib.
func frond(p: Vector3, d: Vector3, l: float, w: float, rise: float, droop: float, col: Color, steps := 5) -> void:
	var s := d.cross(Vector3.UP).normalized()
	for k in steps:
		var t0 := 0.1 + 0.9 * float(k) / steps
		var t1 := 0.1 + 0.9 * float(k + 1) / steps
		var a := _rib(p, d, l, rise, droop, t0)
		var b := _rib(p, d, l, rise, droop, t1)
		var ww := w * sin(PI * (0.22 + 0.74 * (t0 + t1) / 2.0))
		var on := (b - a) * 1.15
		for sg in [-1.0, 1.0]:
			var tip: Vector3 = b + on * 0.6 + s * sg * ww - Vector3.UP * ww * 0.32
			two(a, b, tip, tint(col, (1.1 if sg > 0.0 else 0.9) * (1.0 + 0.05 * (k % 2))))


func fern(side_or: float, _z: float, _y: float) -> void:
	push_error("use fern_at (%s)" % side_or)


## A fern: a ring of arching fronds.
func fern_at(p: Vector3, s: float, col := Color.TRANSPARENT, n := 8) -> void:
	var c := pick(LEAF + LEAF_LIGHT) if col.a == 0.0 else col
	var a0 := rng.randf() * TAU
	for k in n:
		var a := a0 + TAU * k / n + rng.randf_range(-0.2, 0.2)
		frond(p, dir_of(a), s * rng.randf_range(0.26, 0.36), s * 0.085, rng.randf_range(0.75, 1.15), rng.randf_range(0.7, 1.0), tint(c, rng.randf_range(0.92, 1.08)), 5)


## Broad leaves straight from the ground (taro, philodendron): low cover.
func broadleaf(p: Vector3, s: float, col := Color.TRANSPARENT, n := 6) -> void:
	var c := pick(LEAF + LEAF_LIGHT) if col.a == 0.0 else col
	var a0 := rng.randf() * TAU
	for k in n:
		var a := a0 + TAU * k / n + rng.randf_range(-0.3, 0.3)
		var up := rng.randf_range(0.08, 0.2) * s
		leaf(p + Vector3(0, up * 0.5, 0) + dir_of(a) * 0.02 * s, dir_of(a), s * rng.randf_range(0.22, 0.32), s * rng.randf_range(0.07, 0.1), rng.randf_range(0.7, 1.1), rng.randf_range(0.8, 1.1), tint(c, rng.randf_range(0.92, 1.1)), 3)


## A banana plant: a fat green stem and great paddles of leaves.
func banana(p: Vector3, s: float) -> void:
	tube([p, p + Vector3(0.01, 0.3, 0) * s, p + Vector3(0.0, 0.55, 0.01) * s], [0.045 * s, 0.036 * s, 0.022 * s], Transform3D.IDENTITY, [Color("8DA653"), Color("7FA04C")], 6)
	var a0 := rng.randf() * TAU
	for k in 7:
		var a := a0 + k * 2.4
		leaf(p + Vector3(0, (0.46 + 0.02 * k) * s, 0), dir_of(a), s * rng.randf_range(0.5, 0.68), s * 0.1, 0.65 + 0.12 * k, 0.75 + 0.05 * k, pick(LEAF_LIGHT + ["5FA94C", "69AE4E"]), 5, 0.22)
	if rng.randf() < 0.6:
		# A bunch of fruit with its red flower.
		var q := p + Vector3(0.07, 0.42, 0.05) * s
		for k in 6:
			tube([q + dir_of(k * 1.05) * 0.014 * s + Vector3(0, -0.02 * (k % 3), 0) * s, q + dir_of(k * 1.05) * 0.036 * s + Vector3(0, 0.02 - 0.02 * (k % 3), 0) * s], [0.011 * s, 0.006 * s], Transform3D.IDENTITY, [Color("C9CF4B")], 4)
		lump(Vector3(0.035, 0.07, 0.035) * s, at(q + Vector3(0, -0.1 * s, 0)), Color("A63A52"), 5, 3)


## A palm: a ringed, leaning trunk and a crown of feathered fronds.
func palm(p: Vector3, s: float, lean := Vector3.ZERO, col := Color.TRANSPARENT) -> void:
	var hh := s * rng.randf_range(0.95, 1.2)
	var l := lean if lean != Vector3.ZERO else dir_of(rng.randf() * TAU) * 0.16
	var pts := []
	var rr := []
	for k in 7:
		var t := k / 6.0
		pts.append(p + l * s * t * t + Vector3(0, hh * t - 0.02, 0))
		rr.append(s * (0.042 - 0.016 * t) * (1.0 if k % 2 == 0 else 0.88))
	tube(pts, rr, Transform3D.IDENTITY, [Color("9A8666"), Color("84724F")], 7)
	var top: Vector3 = pts[6]
	var c := pick(LEAF + LEAF_LIGHT) if col.a == 0.0 else col
	var a0 := rng.randf() * TAU
	for k in 11:
		var a := a0 + k * 2.4
		frond(top, dir_of(a), s * rng.randf_range(0.5, 0.62), s * 0.15, 0.25 + 0.075 * k, 0.75 + 0.02 * k, tint(c, rng.randf_range(0.9, 1.1)), 7)
	for k in 3:
		lump(Vector3.ONE * 0.06 * s, at(top + dir_of(a0 + k * 2.1) * 0.05 * s - Vector3(0, 0.04 * s, 0)), Color("B98A3E"), 6, 4)


## A tree fern: a dark shaggy trunk under one wide ring of fronds.
func tree_fern(p: Vector3, s: float) -> void:
	var top := p + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.45, 0.7), 0.0) * s
	tube([p - Vector3(0, 0.03, 0), p.lerp(top, 0.5) + Vector3(0.015 * s, 0, 0), top], [0.045 * s, 0.032 * s, 0.038 * s], Transform3D.IDENTITY, [Color("5E4A36"), Color("6C563E")], 6)
	var c := pick(LEAF + LEAF_LIGHT)
	var a0 := rng.randf() * TAU
	for k in 10:
		frond(top, dir_of(a0 + TAU * k / 10.0), s * rng.randf_range(0.44, 0.54), s * 0.13, 0.62, 0.72, tint(c, rng.randf_range(0.92, 1.1)), 6)
	for k in 4:
		frond(top, dir_of(a0 + 0.4 + TAU * k / 4.0), s * 0.26, s * 0.07, 1.4, 0.9, tint(c, 1.15), 4)


## Red ginger: leafy canes, each with an upright cone of waxy bracts.
func ginger(p: Vector3, s: float, key := "E0384A") -> void:
	for st in 3:
		var a := rng.randf() * TAU + st * 2.1
		var b := p + dir_of(a) * 0.05 * s
		var top := b + dir_of(a) * 0.07 * s + Vector3(0, s * (0.3 + 0.07 * st), 0)
		tube([b, top], [0.008 * s, 0.006 * s], Transform3D.IDENTITY, [Color("5F8F3C")], 4)
		for k in 5:
			leaf(b.lerp(top, 0.22 + 0.15 * k), dir_of(a + k * 2.6), s * 0.21, s * 0.034, 0.55, 0.75, pick(LEAF), 3)
		var up := (top - b).normalized()
		for tier in 4:
			var q := top + up * 0.026 * s * tier
			var r := (0.034 - 0.006 * tier) * s
			for j in 5:
				var d := dir_of(j * TAU / 5.0 + tier * 0.63)
				var e := dir_of((j + 0.9) * TAU / 5.0 + tier * 0.63)
				two(q + d * r * 0.5, q + e * r * 0.5, q + (d + e) * r * 0.62 + up * 0.044 * s, tint(Color(key), 0.88 + 0.08 * ((j + tier) % 3)))


## Small bright flowers among leaves.
func blossoms(p: Vector3, s: float, key := "") -> void:
	var col := Color(key) if key != "" else pick(FLOWER)
	broadleaf(p, s * 0.6, pick(LEAF), 5)
	for k in 6:
		var q := p + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.06, 0.14), rng.randf_range(-0.07, 0.09)) * s
		for j in 4:
			var a := j * TAU / 4.0 + k
			two(q, q + (dir_of(a) * 0.022 + Vector3(0, 0.012, 0)) * s, q + (dir_of(a + 0.9) * 0.022 + Vector3(0, 0.012, 0)) * s, tint(col, 1.0 + 0.06 * (j % 2)))


## A heap of leaves, as a tree's crown or a bush: flattened faceted lumps.
func crown(p: Vector3, size: Vector3, cols: Array, n := 5, sides := 8) -> void:
	var up := func(_r: int, mid: Vector3, c: Color) -> Color:
		return tint(c, 0.84 + 0.36 * (mid.y + 0.5))
	for k in n:
		var a := k * 2.4 + rng.randf() * 0.6
		var out := 0.0 if k == 0 else 0.34
		var q := p + Vector3(cos(a) * out * size.x, rng.randf_range(-0.2, 0.22) * size.y, sin(a) * out * size.z)
		var c := pick(cols)
		lump(size * (0.82 if k == 0 else rng.randf_range(0.42, 0.62)), at(q, rng.randf() * TAU), c, sides, 5, func(r, mid): return up.call(r, mid, c))


## An understorey tree: a thin forked trunk and flat layers of leaves.
func jungle_tree(p: Vector3, s: float, cols: Array = LEAF) -> void:
	var hh := s * rng.randf_range(0.75, 1.0)
	var bend_x := rng.randf_range(-0.1, 0.1) * s
	var fork := p + Vector3(bend_x, hh * 0.55, 0)
	var bark := pick(BARK)
	tube([p - Vector3(0, 0.04, 0), p + Vector3(bend_x * 0.3, hh * 0.3, 0), fork], [0.04 * s, 0.028 * s, 0.024 * s], Transform3D.IDENTITY, [bark], 6)
	for k in 3:
		var a := k * 2.1 + rng.randf()
		var tip := fork + Vector3(cos(a) * 0.24, 0.26 + 0.1 * k, sin(a) * 0.2) * s
		tube([fork, tip], [0.018 * s, 0.01 * s], Transform3D.IDENTITY, [bark], 5)
		crown(tip + Vector3(0, 0.06 * s, 0), Vector3(0.5, 0.22, 0.44) * s, cols, 3, 8)


## A great tree: buttress roots like fins, a pale trunk going up out of sight,
## moss, hanging lianas and bromeliads on it; `top` is its height, its crown
## (if any) a wide umbrella there.
func giant(p: Vector3, s: float, top: float, crowned := true, bark_key := "", lianas := 4) -> void:
	var bark := Color(bark_key) if bark_key != "" else pick(BARK)
	var r := 0.13 * s
	var lean := Vector3(rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.03, 0.03)) * top
	var pts := []
	var rr := []
	for k in 7:
		var t := k / 6.0
		pts.append(p + lean * t + Vector3(0, top * t - 0.05, 0))
		rr.append(r * (1.25 - 0.55 * pow(t, 0.6)))
	tube(pts, rr, Transform3D.IDENTITY, [bark, tint(bark, 0.95), tint(bark, 1.06)], 9)
	# The buttresses: thin fins, high at the trunk and running out to nothing.
	var a0 := rng.randf() * TAU
	for k in 6:
		var a := a0 + TAU * k / 6.0 + rng.randf_range(-0.2, 0.2)
		var d := dir_of(a)
		var sd := Vector3(-d.z, 0, d.x) * 0.03 * s
		var reach := s * rng.randf_range(0.34, 0.52)
		var hi := p + d * r * 0.8 + Vector3(0, s * rng.randf_range(0.55, 0.85), 0)
		var mid := p + d * reach * 0.5 + Vector3(0, s * 0.17, 0)
		var foot := p + d * reach
		foot.y = h(foot.x, foot.z) - 0.02
		var inner := p + d * r * 0.3 - Vector3(0, 0.05, 0)
		for sg in [-1.0, 1.0]:
			var o: Vector3 = sd * sg
			var nn: Vector3 = o.normalized()
			var c := tint(bark, 1.04 if sg > 0.0 else 0.9)
			tri3(inner + o, hi + o * 0.4, mid + o * 0.5, (nn + Vector3(0, 0.2, 0)).normalized(), c)
			tri3(inner + o, mid + o * 0.5, foot + o * 0.5, (nn + Vector3(0, 0.2, 0)).normalized(), tint(c, 0.95))
		for q in [[hi, mid, 0.4, 0.5], [mid, foot, 0.5, 0.5]]:
			var u: Vector3 = q[0]
			var v: Vector3 = q[1]
			var n := (d + Vector3.UP).normalized()
			tri3(u - sd * q[2], u + sd * q[2], v + sd * q[3], n, tint(bark, 1.12))
			tri3(u - sd * q[2], v + sd * q[3], v - sd * q[3], n, tint(bark, 1.12))
	# Moss on the trunk's foot, plants perched higher up.
	for k in 4:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.15, 0.9) * s
		lump(Vector3(0.11, 0.2, 0.06) * s, Transform3D(Basis(Vector3.UP, PI / 2.0 - a), p + lean * (y / top) + dir_of(a) * r * 1.06 + Vector3(0, y, 0)), Color(MOSS), 6, 4)
	for k in 3:
		var a := rng.randf_range(0.2, 2.9)
		var y := rng.randf_range(0.8, minf(top * 0.8, 2.6))
		var q := p + lean * (y / top) + dir_of(a) * r * 0.95 + Vector3(0, y, 0)
		for j in 6:
			leaf(q, (dir_of(a + (j - 2.5) * 0.45)).normalized(), 0.2 * s, 0.026 * s, 1.0, 0.9, pick(LEAF_LIGHT), 3)
		if k == 0:
			lump(Vector3(0.05, 0.08, 0.05) * s, at(q + dir_of(a) * 0.05 * s + Vector3(0, 0.07 * s, 0)), Color("E8443C"), 5, 3)
	var head: Vector3 = pts[6]
	if crowned:
		for k in 5:
			var a := a0 + k * TAU / 5.0
			var tip := head + Vector3(cos(a) * 0.75, 0.35, sin(a) * 0.6) * s
			tube([head - Vector3(0, 0.2 * s, 0), tip], [0.06 * s, 0.025 * s], Transform3D.IDENTITY, [bark], 5)
			crown(tip + Vector3(0, 0.1 * s, 0), Vector3(0.95, 0.4, 0.8) * s, LEAF, 2, 7)
	for k in lianas:
		var a := rng.randf() * TAU
		var u := head + dir_of(a) * rng.randf_range(0.25, 0.8) * s
		liana(u, Vector3(u.x + rng.randf_range(-0.1, 0.1), p.y + rng.randf_range(0.5, 1.5), u.z), 0.0)


## A liana between two points, sagging, with a few leaves along it.
func liana(a: Vector3, b: Vector3, sag: float, r := 0.011, leaves := true) -> void:
	var pts := []
	var rr := []
	var n := 7
	for k in n + 1:
		var t := float(k) / n
		pts.append(a.lerp(b, t) + Vector3(0.025 * sin(k * 2.2), -sag * 4.0 * t * (1.0 - t), 0.02 * cos(k * 1.7)))
		rr.append(r)
	tube(pts, rr, Transform3D.IDENTITY, [Color(LIANA), Color("6B7A44")], 4)
	if leaves:
		for k in range(1, n + 1):
			var q: Vector3 = pts[k]
			for sg in [-1.0, 1.0]:
				leaf(q, Vector3(sg, 0, 0.35).normalized(), 0.085, 0.026, 0.1, 0.7, pick(LEAF + LEAF_LIGHT), 2)


## A curtain of creepers hanging from a line.
func creepers(a: Vector3, b: Vector3, n: int, lo: float, hi: float) -> void:
	for k in n:
		var q := a.lerp(b, (k + rng.randf()) / n)
		var l := rng.randf_range(lo, hi)
		var c := pick(LEAF + LEAF_LIGHT)
		var y := 0.0
		while y < l:
			var d := dir_of(rng.randf_range(0.3, 2.8))
			leaf(q - Vector3(0, y, 0), d, 0.11, 0.035, -0.1, 0.8, tint(c, rng.randf_range(0.9, 1.12)), 2)
			y += 0.07


## A mossy rock: grey flat faces, green where they look up, wet at the foot.
func mossy(p: Vector3, size: Vector3, moss := 0.55, wet := -INF) -> void:
	var c := pick(ROCKS)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22))
	lump(size, Transform3D(b, p), c, 6, 4, func(_r, mid: Vector3):
		var up: float = mid.y
		var col := c
		if up > 0.5 - moss * 0.6:
			col = Color(MOSS).lerp(c, 0.15)
		if p.y + up * size.y < wet:
			col = c.darkened(0.3)
		return col)


## A sheet of falling water from `lip` (its middle), w wide and tall to y1,
## curving out, in pale strands; more strands run down it (meta "flow").
func waterfall(lip: Vector3, w: float, y1: float, out := 0.28) -> void:
	var hh := lip.y - y1
	var P := func(u: float, t: float) -> Vector3:
		var bow := out * sqrt(clampf(t, 0.0, 1.0))
		return lip + Vector3((u - 0.5) * w * (1.0 + 0.12 * t), -hh * t, bow + 0.03 * sin(u * 19.0) + 0.02 * sin(u * 31.0 + 1.0))
	var cols := ["B4D9D4", "D3EAE5", "9CCBC6", "E0F1ED", "C2E0DB"]
	var n := maxi(6, int(w / 0.07))
	start()
	for k in n:
		for j in 6:
			var a: Vector3 = P.call(float(k) / n, j / 6.0)
			var b: Vector3 = P.call(float(k + 1) / n, j / 6.0)
			var c: Vector3 = P.call(float(k + 1) / n, (j + 1) / 6.0)
			var d: Vector3 = P.call(float(k) / n, (j + 1) / 6.0)
			var col := Color(cols[(k * 3 + j / 3) % cols.size()])
			var nn := (b - a).cross(d - a).normalized()
			if nn.z < 0.0:
				nn = -nn
			tri3(a, b, c, nn, col)
			tri3(a, c, d, nn, col)
	done(true)
	# The strands: the same pattern again every `gap` down, so the jump back
	# does not show. They start hidden in the lip and end in the pool.
	var gap := 0.5
	var before: int = m.get_child_count()
	start()
	for k in int(w / 0.11):
		var u := (k + 0.5) / int(w / 0.11)
		var y := fposmod(k * 0.37, gap)
		while y < hh:
			var t := y / hh
			var a: Vector3 = P.call(u - 0.018 / w, t) + Vector3(0, 0, 0.03)
			var b: Vector3 = P.call(u + 0.018 / w, t) + Vector3(0, 0, 0.03)
			var c: Vector3 = P.call(u, t + 0.22 / hh) + Vector3(0, 0, 0.03)
			var top: Vector3 = P.call(u, t - 0.05 / hh) + Vector3(0, 0, 0.03)
			tri3(a, b, c, Vector3.BACK, Color("FFFFFF"))
			tri3(a, top, b, Vector3.BACK, Color("FFFFFF"))
			y += gap
	done()
	group(before, Vector3.ZERO, "flow", Vector4(0, -1.6, 0, gap / 1.6))
	# The boil at its foot.
	start()
	for k in int(w * 26.0):
		var q := Vector3(lip.x + rng.randf_range(-0.62, 0.62) * w, y1 + rng.randf_range(0.0, 0.06), lip.z + out + rng.randf_range(-0.05, 0.22))
		var s := rng.randf_range(0.07, 0.17)
		lump(Vector3(s, s * 0.55, s * 0.8), at(q, rng.randf() * TAU), Color(FOAM if k % 3 else "DDF2EF"), 6, 4)
	done(true)


## Moving water, one mesh for a place (world/stream.gdshader, meta "smoke": it
## gets the test's clock). `still`: faces that stay and glimmer, [a, b, c,
## colour]; `bits`: foam running from one point to another over and over,
## [from, to, seconds, corners about its middle (three or four), facing, colour].
func run_water(still: Array, bits: Array) -> void:
	# Its own chance, so the place around it stays as it is.
	var rw := RandomNumberGenerator.new()
	rw.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var box := AABB(still[0][0], Vector3.ZERO)
	for f: Array in still:
		var mid: Vector3 = (f[0] + f[1] + f[2]) / 3.0
		var ph := rw.randf()
		var turned: bool = (f[1] - f[0]).cross(f[2] - f[0]).y > 0.0
		for k: int in [0, 2, 1] if turned else [0, 1, 2]:
			st.set_normal(Vector3.UP)
			st.set_color(f[3])
			st.set_custom(0, Color(mid.x, mid.y, mid.z, ph))
			st.set_custom(1, Color(0, 0, 0, 0))
			st.add_vertex(f[k])
			box = box.expand(f[k])
	for b: Array in bits:
		var d: Vector3 = b[1] - b[0]
		var ph := rw.randf()
		var c: Array = b[3]
		var order := [0, 1, 2] if c.size() == 3 else [0, 1, 2, 0, 2, 3]
		if (c[1] - c[0]).cross(c[2] - c[0]).dot(b[4]) > 0.0:
			order.reverse()
		for k: int in order:
			st.set_normal(b[4])
			st.set_color(b[5])
			st.set_custom(0, Color(b[0].x, b[0].y, b[0].z, ph))
			st.set_custom(1, Color(d.x, d.y, d.z, b[2]))
			st.add_vertex(c[k])
		box = box.expand(b[0]).expand(b[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = box.grow(0.15)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/stream.gdshader")
	mi.material_override = mat
	mi.set_meta("smoke", Vector4(0, 0, 0, 1))
	m.add_child(mi)


## Shafts of sun coming down through the canopy: thin sheets of light, nothing
## at the edges. Each [top, foot, width].
func sunbeams(list: Array, col := Color("FFF6CF"), strength := 0.26) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in list:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var w := Vector3(float(q[2]) / 2.0, 0, 0)
		var cols := [Color(col, 0.0), Color(col, strength), Color(col, 0.0)]
		for s in 2:
			var o0 := w * (s - 1.0)
			var o1 := w * float(s)
			var c0: Color = cols[s]
			var c1: Color = cols[s + 1]
			for v in [[a + o0, c0], [a + o1, c1], [b + o1 * 1.5, Color(c1, 0.0)], [a + o0, c0], [b + o1 * 1.5, Color(c1, 0.0)], [b + o0 * 1.5, Color(c0, 0.0)]]:
				st.set_color(v[1])
				st.set_normal(Vector3.BACK)
				st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2    # not in the water's reflection
	m.add_child(mi)


# ---------------------------------------------------------------- the road

## A red dirt road: packed ruts, a grassy middle, ragged edges with tufts,
## stones and fallen leaves.
func dirt_road(len_ := 7.7) -> void:
	start()
	for side: float in [-1.0, 1.0]:
		var top := top_at(side) + 0.003
		var x := half
		while x < half + len_:
			var x1 := x + rng.randf_range(0.09, 0.15)
			var E := func(xx: float, sg: float) -> float:
				return sg * (0.262 + (0.022 * sin(xx * 17.0 + sg) + 0.014 * sin(xx * 39.0)) * smoothstep(half, half + 0.2, xx))
			var zs0 := [E.call(x, -1.0), -0.2, -0.09, 0.09, 0.2, E.call(x, 1.0)]
			var zs1 := [E.call(x1, -1.0), -0.2, -0.09, 0.09, 0.2, E.call(x1, 1.0)]
			for k in 5:
				var c := pick(DIRT)
				if k == 1 or k == 3:
					c = Color("7A4C2F").lerp(c, 0.3)    # the ruts
				elif k == 2:
					c = c.lerp(Color("5F8A3E"), 0.55 if rng.randf() < 0.6 else 0.15)
				c = tint(c, rng.randf_range(0.95, 1.05))
				var a := Vector3(side * x, top, zs0[k])
				var b := Vector3(side * x1, top, zs1[k])
				var d := Vector3(side * x, top, zs0[k + 1])
				var e := Vector3(side * x1, top, zs1[k + 1])
				tri3(a, b, e, Vector3.UP, c)
				tri3(a, e, d, Vector3.UP, tint(c, 0.97))
			x = x1
	done(true)
	start()
	for side: float in [-1.0, 1.0]:
		var x := half + 0.16
		while x < half + 5.0:
			for sg in [-1.0, 1.0]:
				if rng.randf() < 0.72:
					tuft(Vector3(side * x, top_at(side) - 0.005, sg * rng.randf_range(0.275, 0.33)), rng.randf_range(0.6, 1.0))
			if rng.randf() < 0.35:
				tuft(Vector3(side * x, top_at(side), rng.randf_range(-0.05, 0.05)), 0.4)
			if rng.randf() < 0.5:
				# A fallen leaf.
				var q := Vector3(side * x, top_at(side) + 0.006, rng.randf_range(-0.24, 0.24))
				var d := dir_of(rng.randf() * TAU) * 0.026
				var w := Vector3(-d.z, 0, d.x) * 0.4
				var c := pick(["C98A3A", "B8652F", "A9B04A", "D9B04A"])
				tri3(q - d, q + w, q + d, Vector3.UP, c)
				tri3(q - d, q + d, q - w, Vector3.UP, tint(c, 0.88))
			x += rng.randf_range(0.1, 0.2)
	plants_done(false)


## Blades of grass.
func tuft(p: Vector3, s: float, col := Color.TRANSPARENT) -> void:
	var c := pick(LEAF_LIGHT + ["5FA94C"]) if col.a == 0.0 else col
	for k in 5:
		var d := dir_of(k * 1.3 + rng.randf()) * 0.02 * s
		var w := Vector3(-d.z, 0, d.x) * 0.3
		two(p - w, p + w, p + d * 1.6 + Vector3(0, rng.randf_range(0.05, 0.085) * s, 0), tint(c, rng.randf_range(0.88, 1.1)))


## Posts of rough timber where the road meets the bridge, rope between them,
## and a painted board.
func rope_posts() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.315, 0.315]:
			var y := top_at(side)
			var tops := []
			for x: float in [half + 0.1, half + 0.55, half + 1.0]:
				var q := Vector3(side * x, y - 0.03, z)
				var lean := Vector3(rng.randf_range(-0.012, 0.012), 0, rng.randf_range(-0.01, 0.01))
				var hh := 0.21 if x < half + 0.2 else 0.16
				tube([q, q + Vector3(0, hh, 0) + lean], [0.024, 0.02], Transform3D.IDENTITY, [Color("8A6642")], 6)
				tube([q + Vector3(0, hh - 0.045, 0) + lean, q + Vector3(0, hh - 0.02, 0) + lean], [0.028, 0.028], Transform3D.IDENTITY, [Color("DCC48E")], 6)
				tops.append(q + Vector3(0, hh - 0.032, 0) + lean)
			for k in 2:
				var a: Vector3 = tops[k]
				var b: Vector3 = tops[k + 1]
				var mid := (a + b) / 2.0 - Vector3(0, 0.04, 0)
				tube([a, a.lerp(mid, 0.6) - Vector3(0, 0.008, 0), mid, b.lerp(mid, 0.6) - Vector3(0, 0.008, 0), b], [0.007, 0.007, 0.007, 0.007, 0.007], Transform3D.IDENTITY, [Color("CDB27A"), Color("BFA36B")], 5)
	solid()


# ---------------------------------------------------------------- animals

## A great hornbill, perched, looking along yaw: black, white neck and tail,
## a long yellow bill with its casque on top.
func hornbill(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var black := Color("2A2D33")
	start()
	tube([Vector3(-0.1, 0.0, 0), Vector3(-0.04, 0.045, 0), Vector3(0.0, 0.1, 0)], [0.014, 0.04, 0.032], xf, [black, Color("33373E")], 7)
	tube([Vector3(0.0, 0.1, 0), Vector3(0.012, 0.135, 0), Vector3(0.022, 0.165, 0)], [0.03, 0.023, 0.026], xf, [Color("F6E7B4"), Color("F3D98E")], 7)
	# The tail, white with a black band.
	tube([Vector3(-0.085, 0.012, 0), Vector3(-0.13, -0.03, 0), Vector3(-0.155, -0.055, 0), Vector3(-0.185, -0.085, 0)], [0.015, 0.018, 0.019, 0.02], xf, [Color("F4F0E4"), black, Color("F4F0E4")], 5)
	lump(Vector3(0.05, 0.05, 0.052), Transform3D(xf.basis, xf * Vector3(0.03, 0.172, 0)), black, 7, 4)
	tube([Vector3(0.04, 0.172, 0), Vector3(0.095, 0.166, 0), Vector3(0.15, 0.128, 0)], [0.02, 0.016, 0.004], xf, [Color("F6BE3A"), Color("F09A2C")], 6)
	tube([Vector3(0.012, 0.196, 0), Vector3(0.05, 0.207, 0), Vector3(0.092, 0.196, 0)], [0.011, 0.017, 0.007], xf, [Color("F9D04C"), Color("F2A935")], 6)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.013, Transform3D(xf.basis, xf * Vector3(0.04, 0.18, 0.023 * sg)), Color("D8402F"), 5, 3)
		# A white bar across the folded wing.
		two(xf * Vector3(-0.055, 0.052, 0.037 * sg), xf * Vector3(-0.015, 0.03, 0.04 * sg), xf * Vector3(-0.045, 0.026, 0.037 * sg), Color("F4F0E4"))
	solid()


## A parakeet on the wing: green, a long blue tail, a red beak.
func parakeet(p: Vector3, yaw: float, s := 1.0, up := 0.35) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var green := "6CC03F"
	start()
	tube([Vector3(-0.08, 0, 0), Vector3(-0.02, 0.0, 0), Vector3(0.05, 0.01, 0), Vector3(0.08, 0.013, 0)], [0.013, 0.028, 0.026, 0.02], xf, [Color(green)], 7)
	tube([Vector3(0.088, 0.013, 0), Vector3(0.11, 0.0, 0)], [0.012, 0.003], xf, [Color("E23B2E")], 5)
	for k in 3:
		two(xf * Vector3(-0.075, 0.0, -0.01 + 0.01 * k), xf * Vector3(-0.075, 0.0, 0.01 * k), xf * Vector3(-0.25 + 0.04 * absf(k - 1.0), -0.015, 0.012 * (k - 1.0)), Color(["4FA33C", "3E8FC4", "4FA33C"][k]))
	for sg in [-1.0, 1.0]:
		var q := []
		for v in [[0.05, 0.0], [-0.04, 0.0], [0.045, 0.085], [-0.06, 0.085], [0.015, 0.15], [-0.08, 0.145], [-0.04, 0.22]]:
			q.append(xf * Vector3(v[0], 0.01 + up * v[1], sg * (0.02 + v[1])))
		for t in [[0, 1, 2, green], [1, 3, 2, green], [2, 3, 4, "4DA83A"], [3, 5, 4, "4DA83A"], [4, 5, 6, "2F7F5E"]]:
			two(q[t[0]], q[t[1]], q[t[2]], Color(t[3]))
	solid()


## A butterfly, wings half open.
func butterfly(p: Vector3, yaw: float, key: String, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	start()
	for sg in [-1.0, 1.0]:
		two(xf * Vector3(0.0, 0, 0), xf * Vector3(0.045, 0.03, 0.05 * sg), xf * Vector3(-0.01, 0.035, 0.055 * sg), Color(key))
		two(xf * Vector3(-0.005, 0, 0), xf * Vector3(-0.01, 0.033, 0.048 * sg), xf * Vector3(-0.045, 0.022, 0.035 * sg), tint(Color(key), 0.82))
	done()


## A gibbon hanging by one long arm: golden, a dark face in a pale ring, no
## tail.
func gibbon(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var fur := Color("D9A860")
	var dark := Color("4A3B33")
	start()
	lump(Vector3(0.03, 0.035, 0.03), Transform3D(xf.basis, xf * Vector3(0, 0, 0)), dark, 6, 4)
	tube([Vector3(0, 0, 0), Vector3(-0.012, -0.11, 0.0), Vector3(0.025, -0.215, 0.0)], [0.011, 0.015, 0.019], xf, [fur, tint(fur, 0.94)], 6)
	tube([Vector3(0.045, -0.215, 0), Vector3(0.04, -0.29, 0), Vector3(0.025, -0.35, 0)], [0.036, 0.042, 0.034], xf, [fur], 7)
	lump(Vector3(0.088, 0.086, 0.076), Transform3D(xf.basis, xf * Vector3(0.07, -0.165, 0.006)), fur, 8, 5)
	lump(Vector3(0.068, 0.064, 0.03), Transform3D(xf.basis, xf * Vector3(0.074, -0.168, 0.036)), Color("F7EBCB"), 8, 4)
	lump(Vector3(0.048, 0.044, 0.028), Transform3D(xf.basis, xf * Vector3(0.075, -0.17, 0.044)), dark, 7, 4)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.011, Transform3D(xf.basis, xf * Vector3(0.075 + 0.011 * sg, -0.164, 0.057)), Color("F3E2C0"), 5, 3)
	# The other arm reaching out, the legs drawn up.
	tube([Vector3(0.065, -0.225, 0.01), Vector3(0.15, -0.27, 0.035), Vector3(0.235, -0.215, 0.03)], [0.016, 0.013, 0.01], xf, [fur, tint(fur, 0.94)], 6)
	lump(Vector3(0.03, 0.022, 0.022), Transform3D(xf.basis, xf * Vector3(0.242, -0.21, 0.03)), dark, 5, 4)
	for sg in [-1.0, 1.0]:
		tube([Vector3(0.03 + 0.016 * sg, -0.35, 0.01), Vector3(0.055 + 0.03 * sg, -0.395, 0.045), Vector3(0.035 + 0.03 * sg, -0.45, 0.02)], [0.018, 0.015, 0.011], xf, [fur], 6)
		lump(Vector3(0.026, 0.018, 0.034), Transform3D(xf.basis, xf * Vector3(0.035 + 0.03 * sg, -0.456, 0.028)), dark, 5, 4)
	solid()


## A tree frog: bright green, orange feet, big red eyes.
func frog(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	start()
	lump(Vector3(0.1, 0.05, 0.065), Transform3D(xf.basis * Basis(Vector3.BACK, 0.25), xf * Vector3(0, 0.035, 0)), Color("8FD43F"), 8, 5)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.024, Transform3D(xf.basis, xf * Vector3(0.036, 0.065, 0.02 * sg)), Color("E5402F"), 6, 4)
		tube([Vector3(-0.03, 0.03, 0.025 * sg), Vector3(-0.005, 0.035, 0.055 * sg), Vector3(-0.035, 0.004, 0.06 * sg)], [0.014, 0.01, 0.007], xf, [Color("7CC336")], 5)
		lump(Vector3(0.03, 0.008, 0.024), Transform3D(xf.basis, xf * Vector3(-0.03, 0.004, 0.066 * sg)), Color("F28A2E"), 5, 3)
		lump(Vector3(0.026, 0.008, 0.02), Transform3D(xf.basis, xf * Vector3(0.045, 0.004, 0.036 * sg)), Color("F28A2E"), 5, 3)
	solid()
