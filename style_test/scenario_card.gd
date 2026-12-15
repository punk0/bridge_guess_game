extends Control
## Draws one scenario as a side view: banks, river, rocks, the road line with
## its joints, the anchors, and the areas where no piece may go.
## Key: red ring = anchor; dark line = road; dots = deck joints;
## orange box = keep clear; brown hatch = soft ground, no pins.

var data: Dictionary
## Optional: a design to draw on the gap (see sim/design_builder.gd).
var design: Dictionary = {}
## Optional: a running simulation of that design (sim/bridge_sim.gd). When set,
## the pieces are drawn where the simulation has them, tinted by load, and the
## vehicle is drawn on the road.
var sim: RefCounted = null
## False: the card takes the height it is given and centres the drawing in it.
var keep_aspect := true
## The game's look: no design-tool markings (anchor rings, arrow, bay count),
## and before the test the first vehicle waits on the left road.
var play := false
## Redden pieces as they near breaking. The level screen turns it off for the
## bridges the player did not pick until the results: it would give away which
## bridge holds best.
var tint := true
## Drawn as a blueprint (white line on blue paper, the paper showing through):
## ground in section with white hatching, water as a pale band, the road a
## white line; bridge pieces keep their material colours, with a white casing
## so the dark ones read on the blue. A look being tried for the level screen.
var blueprint := false
## Bank shown beyond each road end: SIDE, or in play mode as much as fills
## the card's width.
var _side := SIDE

const TYPE_ROLES := ["road", "light", "light", "light", "strong", "pull", "push"]
const VEHICLE_COLOURS := {pickup = Color("D9822B"), van = Color("4F86C6"), truck = Color("C94C3C"),
	bus = Color("E2B33C"), car = Color("7C6BC4"), tractor = Color("3E8E3A"), tanker = Color("A9B4BC"),
	steam_car = Color("2F5B86"), steam_bus = Color("A8342C"), steam_wagon = Color("2F6B4A"), traction_engine = Color("7E2A30")}
const VEHICLE_HEIGHTS := {pickup = 9.0, van = 13.0, truck = 14.0, bus = 15.0, car = 8.0, tractor = 15.0,
	tanker = 13.0, steam_car = 8.0, steam_bus = 14.0, steam_wagon = 14.0, traction_engine = 18.0}

const ROLE_COLOURS := {light = Color("B07A45"), strong = Color("B5432F"), pull = Color("2E3338"),
	push = Color("C2A878")}
const ROLE_WIDTHS := {light = 3.0, strong = 4.5, pull = 1.5, push = 6.0}

const SKY := Color("EEF4F5")
const GRASS := Color("7DB356")
const ROCK := Color("A39A8A")
const ROCK_DARK := Color("8C8374")
const EARTH := Color("B79A6E")
const WATER := Color("7FB2CF")
const BED := Color("8E8676")
const ROAD := Color("3A3F44")
const JOINT := Color("FFFFFF")
const ANCHOR := Color("D9483B")
const CLEAR := Color("F0A33A")
const SOFT := Color("7A5A36")
const INK := Color("2B3036")

## World 2's walls (a scenario's wall = "brick") and dry ground.
const BRICK := Color("A8604A")
const BRICK_DARK := Color("7F4636")
const MORTAR := Color(1, 0.93, 0.85, 0.28)
const BALLAST := Color("B9B2A4")

const SIDE := 75.0      # bank shown beyond each road end


func _ready() -> void:
	clip_contents = true
	resized.connect(_fit_height)


## The drawing keeps the scenario's proportions: its height follows its width.
func _fit_height() -> void:
	if not keep_aspect:
		return
	var b := _bounds()
	var h := roundf(size.x * b.size.y / b.size.x)
	if absf(custom_minimum_size.y - h) > 0.5:
		custom_minimum_size = Vector2(0, h)


## The part of the world to show, in simulation units.
func _bounds() -> Rect2:
	var length: float = data.bays * 50.0
	var top := minf(-70.0, data.rise - 70.0)
	for c in data.get("keep_clear", []):
		top = minf(top, c.rect.position.y - 10.0)
	if data.has("crag"):
		top = minf(top, data.crag.top - 10.0)
	for t in data.get("towers", []):
		top = minf(top, t.top - 22.0)
	for j in design.get("joints", []):
		top = minf(top, j[1] - 12.0)
	var bottom: float = maxf(data.left.bottom, data.right.bottom) + 8.0
	return Rect2(-_side, top, length + 2.0 * _side, bottom - top)


func _draw() -> void:
	_side = SIDE
	var b := _bounds()
	if play and size.y > 0.0:
		var want := size.x / size.y * b.size.y
		_side = maxf(SIDE, (want - data.bays * 50.0) / 2.0)
		b = _bounds()
	var s := minf(size.x / b.size.x, size.y / b.size.y)
	var off := Vector2((size.x - b.size.x * s) / 2.0, (size.y - b.size.y * s) / 2.0) - b.position * s
	var P := func(x: float, y: float) -> Vector2: return off + Vector2(x, y) * s
	var length: float = data.bays * 50.0
	var rise: float = data.rise
	var font := ThemeDB.fallback_font

	var bottom: float = b.end.y
	if blueprint:
		# Water: a pale band with a surface line and a few ripples.
		var wy: Vector2 = P.call(-_side, data.water)
		draw_rect(Rect2(wy, Vector2(b.size.x, bottom - data.water) * s), Color(0.55, 0.85, 1.0, 0.28))
		draw_line(wy, P.call(b.end.x, data.water), Color(0.8, 0.95, 1.0, 0.9), 1.4)
		for k in 6:
			var rx: float = lerpf(-_side + 20.0, b.end.x - 30.0, k / 5.0) + (k % 2) * 14.0
			var ry: float = data.water + 6.0 + (k % 3) * 4.0
			if ry < bottom - 2.0:
				draw_line(P.call(rx, ry), P.call(rx + 12.0, ry), Color(0.8, 0.95, 1.0, 0.55), 1.0)
	else:
		draw_rect(Rect2(P.call(b.position.x, b.position.y), b.size * s), SKY)
		# River bed and water between the banks.
		draw_rect(Rect2(P.call(-_side, data.water), Vector2(b.size.x, bottom - data.water) * s),
			BALLAST if data.get("dry", false) else WATER)
		draw_rect(Rect2(P.call(-_side, bottom - 8.0), Vector2(b.size.x, 8.0) * s), BED)

	# The power line: two poles and a sagging wire.
	if data.has("power_line"):
		var py: float = data.power_line
		for px in [-55.0, length + 55.0]:
			draw_line(P.call(px, -2.0), P.call(px, py - 12.0), Color.WHITE if blueprint else Color("6B5440"), 3.0 * s)
		var prev: Vector2 = P.call(-55.0, py - 10.0)
		for k in range(1, 21):
			var t := k / 20.0
			var x := lerpf(-55.0, length + 55.0, t)
			var sag := 14.0 * 4.0 * t * (1.0 - t)
			var p: Vector2 = P.call(x, py - 10.0 + sag)
			draw_line(prev, p, Color(1, 1, 1, 0.8) if blueprint else INK, 1.2)
			prev = p

	# Banks.
	_bank(P, s, true, 0.0, 0.0, data.left, length)
	_bank(P, s, false, length, rise, data.right, length)
	for pier in data.get("piers", []):
		var hw: float = pier.w / 2.0
		var pts := PackedVector2Array([P.call(pier.x - hw * 0.8, pier.top), P.call(pier.x + hw * 0.8, pier.top),
			P.call(pier.x + hw, bottom), P.call(pier.x - hw, bottom)])
		_ground(pts, BRICK if _brick() else ROCK, false)
		_courses(pts, s)
	if data.has("crag") and _brick():
		_mill(P, s, -1.0, data.crag)
	elif data.has("crag"):
		var c: Dictionary = data.crag
		var pts := PackedVector2Array([P.call(-_side, c.top), P.call(c.face + 8.0, c.top), P.call(c.face, c.top + 30.0),
			P.call(c.face, -1.0), P.call(-_side, -1.0)])
		_ground(pts, ROCK_DARK, false)
		# Tunnel mouth.
		draw_rect(Rect2(P.call(c.face - 30.0, -26.0), Vector2(30.0, 26.0) * s), Color("173F70") if blueprint else Color("2E2A26"))
		if not blueprint:
			draw_rect(Rect2(P.call(-_side, -1.0), Vector2(_side + c.face, 1.0) * s), GRASS)

	if data.has("crag_right"):
		_mill(P, s, 1.0, data.crag_right)
	for t in data.get("towers", []):
		# Beside the road end, on the bank's side, leaning on nothing.
		var out := -1.0 if t.x < length / 2.0 else 1.0
		var x0: float = t.x if out > 0.0 else t.x - 16.0
		var pts := PackedVector2Array([P.call(x0, t.top), P.call(x0 + 16.0, t.top), P.call(x0 + 16.0, -2.0), P.call(x0, -2.0)])
		_ground(pts, ROCK_DARK, false)
		draw_rect(Rect2(P.call(x0 - 3.0, t.top - 6.0), Vector2(22.0, 6.0) * s), ROCK_DARK)
	if data.has("gantry"):
		# The crane's rail on its two legs, the crab and its hook.
		var gy: float = data.gantry
		for gx in [-55.0, length + 55.0]:
			draw_line(P.call(gx, -2.0), P.call(gx, gy), INK, 3.0 * s)
		draw_line(P.call(-60.0, gy), P.call(length + 60.0, gy), INK, 5.0 * s)
		draw_rect(Rect2(P.call(length / 2.0 - 12.0, gy), Vector2(24.0, 10.0) * s), BRICK_DARK)
		draw_line(P.call(length / 2.0, gy + 10.0), P.call(length / 2.0, gy + 44.0), INK, 1.4)
		draw_arc(P.call(length / 2.0, gy + 48.0), 4.0 * s, -PI / 2.0, PI * 0.75, 12, INK, 1.8, true)

	# Keep clear and soft ground.
	for c in data.get("keep_clear", []):
		var r: Rect2 = c.rect
		var rr := Rect2(P.call(r.position.x, r.position.y), r.size * s)
		draw_rect(rr, Color(CLEAR, 0.22))
		_dashed_rect(rr, CLEAR)
		draw_string(font, rr.position + Vector2(5, 14), c.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
			Color("FFC27A") if blueprint else Color("A8651A"))

	# The road: banks either side, the gap's deck line with its joints.
	var road := Color.WHITE if blueprint else ROAD
	draw_line(P.call(-_side, 0), P.call(0, 0), road, 3.0 if blueprint else 4.0)
	draw_line(P.call(length, rise), P.call(length + _side, rise), road, 3.0 if blueprint else 4.0)
	var a: Vector2 = P.call(0, 0)
	var e: Vector2 = P.call(length, rise)
	if sim != null:
		_draw_sim(P, s)
	elif design.is_empty():
		_dashed(a, e, Color(ROAD, 0.55), 2.0)
		for k in data.bays + 1:
			var q := a.lerp(e, float(k) / data.bays)
			draw_circle(q, 3.2, Color(ROAD, 0.55))
			draw_circle(q, 2.0, JOINT)
	else:
		_draw_design(P, a, e)
	if play:
		return
	# Direction arrow over the left road.
	var ar: Vector2 = P.call((data.crag.face + 4.0) if data.has("crag") else -_side + 12.0, -14.0)
	draw_line(ar, ar + Vector2(24, 0), INK, 1.6)
	draw_colored_polygon(PackedVector2Array([ar + Vector2(30, 0), ar + Vector2(23, -4), ar + Vector2(23, 4)]), INK)

	for an in data.anchors:
		var c: Vector2 = P.call(an[0], an[1])
		if _brick():
			# Red on brick is hard to see: a white disc behind.
			draw_circle(c, 8.0, Color.WHITE)
		draw_arc(c, 5.5, 0, TAU, 20, ANCHOR, 2.2, true)

	# Span label under the water line.
	var txt := "%d bays" % data.bays
	if rise != 0.0:
		txt += " · %s %d" % ["up" if rise < 0.0 else "down", absi(roundi(rise / 50.0))]
	var lx := 6.0 if data.left.kind == "rock" else 54.0
	draw_string(font, P.call(lx, data.water) + Vector2(0, 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
		INK if data.get("dry", false) else Color("2C5A75"))


## The design's pieces, coloured by role, with the road on top.
func _draw_design(P: Callable, a: Vector2, e: Vector2) -> void:
	var pts := []
	for k in data.bays + 1:
		pts.append(a.lerp(e, float(k) / data.bays))
	for j in design.joints:
		pts.append(P.call(j[0], j[1]))
	# Stone under everything, then the rest, cables last.
	for role in ["push", "light", "strong", "pull"]:
		for p in design.pieces:
			if p[2] == role:
				draw_line(pts[p[0]], pts[p[1]], ROLE_COLOURS[role], ROLE_WIDTHS[role], true)
	draw_line(a, e, ROAD, 4.0)
	for q in pts:
		draw_circle(q, 2.2, INK)


## The simulation as it stands: broken pieces gone, loaded pieces reddened.
func _draw_sim(P: Callable, s: float) -> void:
	var pts := []
	for i in sim.nx.size():
		pts.append(P.call(sim.nx[i], sim.ny[i]))
	for layer in ["push", "light", "strong", "pull", "road"]:
		for i in sim.ba.size():
			if sim.bbroken[i]:
				continue
			var role: String = TYPE_ROLES[sim.btype[i]]
			if role != layer:
				continue
			var colour: Color = (Color.WHITE if blueprint else ROAD) if role == "road" else ROLE_COLOURS[role]
			var load := clampf((sim.bstress[i] - 0.4) / 0.6, 0.0, 1.0) if tint else 0.0
			colour = colour.lerp(Color("FF2A1A"), load * 0.85)
			var w: float = (3.0 if blueprint else 4.0) if role == "road" else ROLE_WIDTHS[role]
			if blueprint and role != "road":
				# A white casing, so dark pieces read on the blue.
				draw_line(pts[sim.ba[i]], pts[sim.bb[i]], Color.WHITE, w + 2.4, true)
			draw_line(pts[sim.ba[i]], pts[sim.bb[i]], colour, w, true)
	for i in pts.size():
		if blueprint:
			draw_circle(pts[i], 2.4, Color.WHITE)
			draw_circle(pts[i], 1.2, Color("1F5799"))
		else:
			draw_circle(pts[i], 2.2, INK)
	if sim.vi < 0 or sim.veh.is_empty():
		if play and sim.vi < 0 and not sim.convoy.is_empty():
			# Waiting at the left road end.
			var first: String = String(sim.convoy[0]).get_slice(" ", 0).get_slice("+", 0)
			var v: Dictionary = sim.VEHICLES[first]
			var front: float = -60.0 if not data.has("crag") else data.crag.face + v.wb + 4.0
			_draw_vehicle(first, P.call(front - v.wb, -v.r), P.call(front, -v.r), v.r * s, s)
		return
	var keys := String(sim.convoy[sim.vi]).get_slice(" ", 0).split("+")
	for j in keys.size():
		_draw_vehicle(keys[j], P.call(sim.wx[2 * j], sim.wy[2 * j]), P.call(sim.wx[2 * j + 1], sim.wy[2 * j + 1]),
			sim.VEHICLES[keys[j]].r * s, s)


func _draw_vehicle(key: String, w0: Vector2, w1: Vector2, r: float, s: float) -> void:
	var u := (w1 - w0).normalized()
	var up := Vector2(u.y, -u.x)
	var h: float = VEHICLE_HEIGHTS.get(key, 12.0) * s
	var back := w0 - u * r * 1.2 + up * r * 0.4
	var front := w1 + u * r * 1.2 + up * r * 0.4
	var body := PackedVector2Array([back, front, front + up * h, back + up * h])
	if key == "pickup":
		# A cab at the front and an open bed behind.
		var mid := back.lerp(front, 0.45)
		body = PackedVector2Array([back, front, front + up * h, mid + up * h, mid + up * h * 0.55, back + up * h * 0.55])
	draw_colored_polygon(body, VEHICLE_COLOURS.get(key, INK))
	draw_polyline(body + PackedVector2Array([body[0]]), Color(INK, 0.6), 1.0, true)
	for c in [w0, w1]:
		draw_circle(c, r, INK)
		draw_circle(c, r * 0.45, Color("B8BEC4"))


func _bank(P: Callable, s: float, left: bool, x: float, y: float, bank: Dictionary, _length: float) -> void:
	var far := x - _side if left else x + _side
	var bottom: float = bank.bottom
	var pts: PackedVector2Array
	if bank.kind == "earth":
		# A soft slope reaching out under the road end.
		var toe := x + (48.0 if left else -48.0)
		pts = PackedVector2Array([P.call(far, y), P.call(x, y), P.call(toe, bottom), P.call(far, bottom)])
		if blueprint:
			_ground(pts, EARTH, true)
		else:
			draw_colored_polygon(pts, EARTH)
			_hatch(pts, Color(SOFT, 0.5))
	else:
		pts = PackedVector2Array([P.call(far, y), P.call(x, y), P.call(x, bottom), P.call(far, bottom)])
		_ground(pts, BRICK if _brick() else ROCK, false)
		_courses(pts, s)
	if blueprint:
		return
	var g1: Vector2 = P.call(far, y)
	var g2: Vector2 = P.call(x, y)
	if not _brick():
		draw_rect(Rect2(Vector2(minf(g1.x, g2.x), g1.y), Vector2(absf(g2.x - g1.x), 5.0 * s)), GRASS)


func _brick() -> bool:
	return data.get("wall", "") == "brick"


## Brick courses over a wall, when the place has brick walls.
func _courses(pts: PackedVector2Array, s: float) -> void:
	if blueprint or not _brick():
		return
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	var h := maxf(4.0, 7.0 * s)
	var row := 0
	var y := r.position.y + h
	while y < r.end.y + h:
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(r.position.x, y), Vector2(r.end.x, y)]), pts):
			draw_polyline(seg, MORTAR, 1.0)
		var x := r.position.x + (h if row % 2 == 0 else 2.2 * h)
		while x < r.end.x:
			for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, y - h), Vector2(x, y)]), pts):
				draw_polyline(seg, MORTAR, 1.0)
			x += 2.4 * h
		y += h
		row += 1


## A mill the road passes through, on the left (-1) or right (1) bank: the
## wall, its windows and the archway.
func _mill(P: Callable, s: float, side: float, c: Dictionary) -> void:
	var length: float = data.bays * 50.0
	var y: float = 0.0 if side < 0.0 else data.rise
	var far := -_side if side < 0.0 else length + _side
	var x0 := minf(far, c.face)
	var w := absf(far - c.face)
	var pts := PackedVector2Array([P.call(x0, c.top), P.call(x0 + w, c.top), P.call(x0 + w, y - 1.0), P.call(x0, y - 1.0)])
	_ground(pts, BRICK_DARK, false)
	_courses(pts, s)
	for wy in [c.top + 14.0, c.top + 50.0, c.top + 86.0]:
		draw_rect(Rect2(P.call(x0 + w / 2.0 - 5.0, wy), Vector2(10.0, 16.0) * s), Color("E2C27E"))
	draw_rect(Rect2(P.call(x0, y - 26.0), Vector2(w, 26.0) * s), Color("173F70") if blueprint else Color("2E2A26"))


## Ground in section. Flat colour normally; on a blueprint a darker blue
## with a white outline and hatching (closer for soft earth).
func _ground(pts: PackedVector2Array, col: Color, soft: bool) -> void:
	if not blueprint:
		draw_colored_polygon(pts, col)
		return
	draw_colored_polygon(pts, Color("173F70", 0.55))
	_hatch(pts, Color(1, 1, 1, 0.35 if soft else 0.22), 5.0 if soft else 9.0)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.85), 1.3, true)


func _dashed(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / 8.0))
	for k in n:
		if k % 2 == 0:
			draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, w)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		_dashed(c[k], c[(k + 1) % 4], col, 1.5)


## Diagonal hatching inside a polygon: soft ground.
func _hatch(poly: PackedVector2Array, col: Color, gap := 7.0) -> void:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	var o := -r.size.y
	while o < r.size.x:
		var line := PackedVector2Array([Vector2(r.position.x + o, r.end.y), Vector2(r.position.x + o + r.size.y, r.position.y)])
		for seg in Geometry2D.intersect_polyline_with_polygon(line, poly):
			draw_polyline(seg, col, 1.2)
		o += gap
