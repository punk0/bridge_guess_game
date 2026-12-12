## Real-world bridge pieces, drawn as the materials they are made of:
##   timber   - two sawn boards side by side, joined by black iron strap plates
##   steel    - painted I-beams meeting at bolted gusset plates
##   cable    - steel rope with a socket at each end
##   brick    - courses of brick on mortar, a stone springer block at each joint
##   concrete - smooth cast members meeting in solid node blocks
## Timber and steel make two trusses, one each side of the road. Brick and
## concrete are built across the full width (arches, piers, frames).
## The deck is drawn to match the bridge: concrete on steel, planks on timber,
## a road between brick parapets, or a cast slab with railings.
extends RefCounted

const HALF_W := 0.2
const DECK_T := 0.03
const BEAM_H := 0.05        # I-beam depth, in the truss plane
const BEAM_W := 0.044       # flange width, across the truss
const FLANGE_T := 0.011
const WEB_T := 0.009
const PLATE_T := 0.006
const WIDE := 0.44          # width of brick and concrete pieces
const BRICK_T := 0.085
const CONCRETE_T := 0.075
const TRUSS := ["steel", "timber"]
const CONCRETE := "BDC0BF"
const CONCRETE_DARK := "A7AAAA"

var m                       # the bridge model, which owns the meshes
var paint := "A8432F"       # steel colour
var member := "steel"       # what a plain "w" piece is made of
var deck := "steel"         # steel, timber, brick or concrete


func _init(model, style: Dictionary) -> void:
	m = model
	paint = style.get("steel", Color("A8432F")).to_html(false)
	member = style.get("member", "steel")
	deck = style.get("deck", member)


func build(d: Dictionary) -> void:
	var n: Array = d.n
	var links := {}             # joint -> [direction, material] of each piece meeting there
	var is_deck_joint := {}
	for i in n.size():
		links[i] = []
	for piece in d.b:
		var a: Vector3 = m._p(n[piece[0]], 0.0)
		var b: Vector3 = m._p(n[piece[1]], 0.0)
		var kind: String = piece[2]
		if kind == "w":
			kind = member
		elif kind == "s":
			kind = "cable"
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var rot := Basis(Vector3.BACK, atan2(dir.y, dir.x))
		var mid := (a + b) / 2.0
		var chord := ""
		match kind:
			"d":
				is_deck_joint[piece[0]] = true
				is_deck_joint[piece[1]] = true
				chord = _deck(length, mid, rot)
			"steel":
				for z in [-HALF_W, HALF_W]:
					_ibeam(length, mid + Vector3(0, 0, z), rot, BEAM_H, paint)
			"timber":
				for z in [-HALF_W, HALF_W]:
					_timber(length, mid + Vector3(0, 0, z), rot)
			"cable":
				_cable(a, b, mid, dir)
			"brick":
				_brick(length, mid, rot)
			"concrete":
				# Stop short of the deck so the corner doesn't poke through it.
				var a2 := a + dir * (0.06 if is_deck_joint.has(piece[0]) else 0.0)
				var b2 := b - dir * (0.06 if is_deck_joint.has(piece[1]) else 0.0)
				_concrete(a2.distance_to(b2), (a2 + b2) / 2.0, rot)
		var role: String = chord if kind == "d" else kind
		if role != "" and role != "cable":
			links[piece[0]].append([Vector2(dir.x, dir.y), role])
			links[piece[1]].append([-Vector2(dir.x, dir.y), role])
	for i in n.size():
		if links[i].is_empty():
			continue
		_joint(m._p(n[i], 0.0), links[i], is_deck_joint.has(i))


# ---------------------------------------------------------------- decks

## One deck piece. Returns the material of the chord under it, if any, so
## the joints at its ends get plates to match.
func _deck(length: float, mid: Vector3, rot: Basis) -> String:
	var top := DECK_T / 2.0
	match deck:
		"timber":
			# Planks across on two timber chords, with two running boards
			# along the wheel tracks.
			var count := int(length / 0.05)
			for k in count:
				var x := -length / 2.0 + (k + 0.5) * length / count
				var shade: String = ["B98A55", "AD7E4B", "C29560"][(k * 7 + int(mid.x * 31.0)) % 3]
				_box(Vector3(length / count - 0.006, DECK_T * 0.6, 2.0 * HALF_W + 0.03), Transform3D(rot, mid + rot * Vector3(x, top - DECK_T * 0.3, 0)), shade)
			for z in [-0.08, 0.08]:
				_box(Vector3(length - 0.004, 0.006, 0.07), Transform3D(rot, mid + rot * Vector3(0, top + 0.003, 0) + Vector3(0, 0, z)), "9C7346", false)
			for z in [-HALF_W, HALF_W]:
				_timber(length, mid + Vector3(0, -0.03, z), rot)
			return "timber"
		"brick":
			# A road between brick parapet walls with stone coping.
			_brick(length, mid + rot * Vector3(0, top - 0.025, 0), rot, 0.05, WIDE, 2)
			_box(Vector3(length, 0.004, WIDE - 0.08), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				var wall := mid + rot * Vector3(0, top + 0.035, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.02))
				_brick(length, wall, rot, 0.07, 0.04, 3)
				_box(Vector3(length, 0.014, 0.05), Transform3D(rot, wall + rot * Vector3(0, 0.042, 0)), "D2C29E")
			return ""
		"concrete":
			# A cast slab with kerbs and a steel railing each side.
			_box(Vector3(length, 0.055, WIDE), Transform3D(rot, mid + rot * Vector3(0, top - 0.0275, 0)), CONCRETE)
			_box(Vector3(length, 0.004, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				var edge := Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_box(Vector3(length, 0.025, 0.05), Transform3D(rot, mid + rot * Vector3(0, top + 0.0125, 0) + edge), "CDD0CE")
				_box(Vector3(length, 0.01, 0.01), Transform3D(rot, mid + rot * Vector3(0, top + 0.1, 0) + edge), "8A9096")
				var posts := int(length / 0.1)
				for k in posts:
					var x := -length / 2.0 + (k + 0.5) * length / posts
					_box(Vector3(0.01, 0.075, 0.01), Transform3D(rot, mid + rot * Vector3(x, top + 0.06, 0) + edge), "8A9096")
			return ""
		_:
			# Concrete slab with kerbs, on two steel chords.
			_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.05), Transform3D(rot, mid), "BDB8AD")
			_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.12), Transform3D(rot, mid + rot * Vector3(0, top, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				_box(Vector3(length - 0.008, 0.022, 0.03), Transform3D(rot, mid + rot * Vector3(0, top + 0.009, 0) + Vector3(0, 0, z * (HALF_W - 0.045))), "D9D4C8")
				_ibeam(length, mid + Vector3(0, -0.012, z * HALF_W), rot, BEAM_H * 1.15, paint)
			return "steel"


# ---------------------------------------------------------------- pieces

## An I-beam along local x: two flanges and a web, the web in the truss plane.
func _ibeam(length: float, mid: Vector3, rot: Basis, h: float, key: String) -> void:
	for y in [-1.0, 1.0]:
		_box(Vector3(length, FLANGE_T, BEAM_W), Transform3D(rot, mid + rot * Vector3(0, y * (h - FLANGE_T) / 2.0, 0)), key)
	_box(Vector3(length, h - 2.0 * FLANGE_T, WEB_T), Transform3D(rot, mid), Color(key).darkened(0.12).to_html(false))


## A timber member: two sawn boards side by side with a thin gap between.
func _timber(length: float, mid: Vector3, rot: Basis) -> void:
	_box(Vector3(length, 0.05, 0.02), Transform3D(rot, mid + Vector3(0, 0, -0.012)), "8F6136")
	_box(Vector3(length, 0.05, 0.02), Transform3D(rot, mid + Vector3(0, 0, 0.012)), "9E6C3D")


func _cable(a: Vector3, b: Vector3, mid: Vector3, dir: Vector3) -> void:
	var srot := Basis(Vector3.BACK, atan2(dir.y, dir.x) - PI / 2.0)
	var length := a.distance_to(b)
	for z in [-HALF_W, HALF_W]:
		m._cyl(0.008, length, Transform3D(srot, mid + Vector3(0, 0, z)), "2E3338", 6)
		for end in [a, b]:
			var inward: Vector3 = (mid - end).normalized() * 0.03
			m._cyl(0.014, 0.05, Transform3D(srot, end + inward + Vector3(0, 0, z)), "4A4F55", 6)


## A cast concrete member across the full width, with faint board marks
## left by the formwork along its face.
func _concrete(length: float, mid: Vector3, rot: Basis) -> void:
	_box(Vector3(length, CONCRETE_T, WIDE), Transform3D(rot, mid), CONCRETE)
	for z in [-1.0, 1.0]:
		for y in [-0.019, 0.0, 0.019]:
			_box(Vector3(length - 0.01, 0.003, 0.004), Transform3D(rot, mid + rot * Vector3(0, y, 0) + Vector3(0, 0, z * WIDE / 2.0)), CONCRETE_DARK, false)


## A brick member across the full width: a mortar core with two courses of
## bricks on it, the second set half a brick along.
func _brick(length: float, mid: Vector3, rot: Basis, thick := BRICK_T, wide := WIDE, courses := 2) -> void:
	_box(Vector3(length, thick - 0.004, wide - 0.004), Transform3D(rot, mid), "CDBFA8")
	var shades := ["A9503A", "B45E44", "9C4834", "AE563D"]
	var brick := 0.06
	var gap := 0.007
	var course_t := (thick - gap * (courses - 1)) / courses
	for course in courses:
		var y := (course - (courses - 1) / 2.0) * (course_t + gap)
		var x := -length / 2.0 - (brick / 2.0 if course % 2 == 1 else 0.0)
		var k := 0
		while x < length / 2.0 - 0.005:
			var x0 := maxf(x, -length / 2.0)
			var x1 := minf(x + brick, length / 2.0)
			if x1 - x0 > 0.01:
				var c := (x0 + x1) / 2.0
				var shade: String = shades[(k * 3 + course + int(absf(mid.x) * 50.0)) % shades.size()]
				_box(Vector3(x1 - x0, course_t, wide), Transform3D(rot, mid + rot * Vector3(c, y, 0)), shade)
			x += brick + gap
			k += 1


# ---------------------------------------------------------------- joints

func _joint(c: Vector3, links: Array, on_deck: bool) -> void:
	var kinds := {}
	for l in links:
		kinds[l[1]] = true
	# Brick and concrete joints sit under the deck where they meet it.
	var under := c - Vector3(0, 0.05, 0) if on_deck else c
	if kinds.has("concrete"):
		_box(Vector3(0.1, 0.1 if not on_deck else 0.07, WIDE + 0.01), Transform3D(Basis(), under), "B2B5B4")
	if kinds.has("brick"):
		_box(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.02), Transform3D(Basis(), under), "D2C29E")
	for kind in TRUSS:
		if not kinds.has(kind):
			continue
		var dirs := []
		for l in links:
			if l[1] in TRUSS:
				dirs.append(l[0])
		_plates(c, dirs, on_deck, kind)
		# Bracing across the bridge: a floor beam under the deck, or a strut
		# along the top.
		var key := paint if kind == "steel" else "8F6136"
		if on_deck:
			_box(Vector3(0.032, 0.04, 2.0 * HALF_W), Transform3D(Basis(), c + Vector3(0, -0.04, 0)), key)
		else:
			_box(Vector3(0.028, 0.034, 2.0 * HALF_W), Transform3D(Basis(), c), key)
		break


## Plates on both faces of each truss: gussets on steel, smaller black
## strap plates on timber. No bolts: they are too small to see in a strip.
func _plates(c: Vector3, dirs: Array, on_deck: bool, kind: String) -> void:
	var steel := kind == "steel"
	var reach := 0.062 if steel else 0.045
	var colour := Color(paint).darkened(0.1).to_html(false) if steel else "574A40"
	var pts := PackedVector2Array()
	for u: Vector2 in dirs:
		var side := Vector2(-u.y, u.x) * (BEAM_H * 0.5 + 0.006)
		pts.append(u * reach + side)
		pts.append(u * reach - side)
	# Plates are cut straight along the deck: a flat bottom edge on deck
	# joints, a flat top edge on top joints.
	var flat := -0.045 if on_deck else 0.032
	pts.append(Vector2(-0.04, flat))
	pts.append(Vector2(0.04, flat))
	var hull := Geometry2D.convex_hull(pts)
	var thick := BEAM_W if steel else 0.044
	for zs in [-1.0, 1.0]:
		var face := thick / 2.0 + PLATE_T / 2.0
		for f in [-1.0, 1.0]:
			_plate(hull, c + Vector3(0, 0, zs * HALF_W + f * face), colour)


# ---------------------------------------------------------------- facets

## A box whose faces are cut into small triangles, each a slightly different
## shade, so the bridge has the same faceted surface as the ground and rocks.
## With `facet` false it is a plain box (road surfaces, which stay smooth).
static var _facet_cache := {}


func _box(size: Vector3, xf: Transform3D, key: String, facet := true) -> void:
	if not facet:
		m._box(size, xf, key)
		return
	var variant := absi(hash(Vector3i(xf.origin * 1000.0))) % 3
	var id := "%.4f,%.4f,%.4f#%d" % [size.x, size.y, size.z, variant]
	if not _facet_cache.has(id):
		_facet_cache[id] = _facet_box(size, variant)
	var mi := MeshInstance3D.new()
	mi.mesh = _facet_cache[id]
	mi.material_override = m._flat_mat(key)
	mi.transform = xf
	m.add_child(mi)


func _facet_box(size: Vector3, variant: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(size) + variant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size / 2.0
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var ua := (axis + 1) % 3
			var va := (axis + 2) % 3
			var nu := clampi(roundi(size[ua] / 0.09), 1, 12)
			var nv := clampi(roundi(size[va] / 0.09), 1, 12)
			for i in nu:
				for j in nv:
					var q := []
					for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
						var p := Vector3.ZERO
						p[axis] = sgn * h[axis]
						p[ua] = -h[ua] + size[ua] * c.x / nu
						p[va] = -h[va] + size[va] * c.y / nv
						q.append(p)
					var tris := [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (i + j) % 2 == 0 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
					for t in tris:
						var k := 1.0 + rng.randf_range(-0.045, 0.045)
						_tri(st, t, n, Color(k, k, k))
	return st.commit()


## A flat plate in the truss plane, from a convex outline around `c`.
func _plate(hull: PackedVector2Array, c: Vector3, key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := hull.size() - 1     # convex_hull repeats the first point at the end
	var hz := PLATE_T / 2.0
	for i in range(1, k - 1):
		for zz in [hz, -hz]:
			_tri(st, [Vector3(hull[0].x, hull[0].y, zz), Vector3(hull[i].x, hull[i].y, zz), Vector3(hull[i + 1].x, hull[i + 1].y, zz)], Vector3(0, 0, signf(zz)), Color.WHITE * (0.96 + 0.08 * ((i * 5) % 3) / 2.0))
	for i in k:
		var a := hull[i]
		var e := hull[i + 1]
		var nn := Vector2(e.y - a.y, a.x - e.x).normalized()
		if nn.dot((a + e) / 2.0) < 0.0:
			nn = -nn
		var nv := Vector3(nn.x, nn.y, 0)
		_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, -hz), Vector3(e.x, e.y, hz)], nv)
		_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, hz), Vector3(a.x, a.y, hz)], nv)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m._flat_mat(key)
	mi.position = c
	m.add_child(mi)


func _tri(st: SurfaceTool, tri: Array, n: Vector3, col := Color.WHITE) -> void:
	var a: Vector3 = tri[0]
	var b: Vector3 = tri[1]
	var c: Vector3 = tri[2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		b = tri[2]
		c = tri[1]
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(Color(col.r, col.g, col.b))
		st.add_vertex(v)
