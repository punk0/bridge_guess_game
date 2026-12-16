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

## World 3's room: each look's colours, by turns.
const WALLPAPER := Color("F3EBDD")
const FLOOR := Color("D9A86C")
const RUG := Color("5E93C9")
const WOOD := Color("C08A52")
const WOOD_DARK := Color("8F6238")
const CUSHION := Color("D98CA0")
const BOOKS := [Color("C8504A"), Color("3F7CB5"), Color("E0A93B"), Color("4E9A6B"), Color("8A63AE"), Color("E9DFC8")]
const BLOCKS := [Color("E2574C"), Color("F0B93A"), Color("4A90D0"), Color("5FB065")]
const RAIL := Color("6B727A")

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
	if data.has("post"):
		top = minf(top, data.post.top - 10.0)
	for t in data.get("trees", []) + data.get("ruins", []):
		top = minf(top, t.top - 45.0)
	var bottom: float = maxf(data.left.bottom, data.right.bottom) + 8.0
	return Rect2(-_side, top, length + 2.0 * _side, bottom - top)


func _draw() -> void:
	_side = SIDE
	var b := _bounds()
	if play and size.y > 0.0:
		var want := size.x / size.y * b.size.y
		_side = maxf(SIDE, (want - data.bays * 50.0) / 2.0)
		b = _bounds()
	elif (_toy() or _jungle()) and size.y > 0.0:
		# The room fills the card: more bank at the sides, or more wall above.
		_side = maxf(SIDE, (size.x / size.y * b.size.y - data.bays * 50.0) / 2.0)
		b = _bounds()
		var more := size.y / size.x * b.size.x - b.size.y
		b = Rect2(b.position.x, b.position.y - more, b.size.x, b.size.y + more)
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
		draw_rect(Rect2(P.call(b.position.x, b.position.y), b.size * s), WALLPAPER if _toy() else SKY)
		# River bed and water between the banks.
		draw_rect(Rect2(P.call(-_side, data.water), Vector2(b.size.x, bottom - data.water) * s),
			BALLAST if data.get("dry", false) else WATER)
		draw_rect(Rect2(P.call(-_side, bottom - 8.0), Vector2(b.size.x, 8.0) * s), BED)
		if _toy():
			_room(P, s, b)
		elif _jungle():
			_valley(P, s, b)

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
		if pier.has("boulder"):
			_boulder(P, s, pier, bottom)
			continue
		if pier.has("look"):
			_stack(P, s, pier.x - hw, pier.x + hw, pier.top, bottom - 8.0, pier.look)
			continue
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

	if _jungle():
		_jungle_things(P, s, b)

	# Keep clear and soft ground.
	for c in data.get("keep_clear", []):
		var r: Rect2 = c.rect
		var rr := Rect2(P.call(r.position.x, r.position.y), r.size * s)
		draw_rect(rr, Color(CLEAR, 0.22))
		_dashed_rect(rr, CLEAR)
		draw_string(font, rr.position + Vector2(5, 14), c.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
			Color("FFC27A") if blueprint else Color("A8651A"))

	if _toy() or _jungle():
		_decks(P, s, length, rise)
		return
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
	if bank.has("look"):
		_toy_bank(P, s, minf(x, far), maxf(x, far), y, bank, left)
		return
	if _jungle():
		_jungle_bank(P, s, minf(x, far), maxf(x, far), y, bank, left)
		return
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


# ---- World 3, the Toy room -----------------------------------------------

func _toy() -> bool:
	return data.get("world", "") == "toy"


func _room(P: Callable, s: float, b: Rect2) -> void:
	var y: float = data.water
	# A faint striped wallpaper and the skirting board.
	var x := b.position.x
	while x < b.end.x:
		draw_rect(Rect2(P.call(x, b.position.y), Vector2(10.0, y - b.position.y) * s), Color(1, 1, 1, 0.35))
		x += 24.0
	draw_rect(Rect2(P.call(b.position.x, y - 16.0), Vector2(b.size.x, 16.0) * s), Color("FBF7EF"))
	draw_rect(Rect2(P.call(b.position.x, y), Vector2(b.size.x, 8.0) * s), FLOOR)
	if data.get("floor", "") == "rug":
		var l: float = data.bays * 50.0
		draw_rect(Rect2(P.call(6.0, y - 3.0), Vector2(l - 12.0, 7.0) * s), RUG)
		for k in int(l / 25.0):
			draw_line(P.call(10.0 + k * 25.0, y), P.call(20.0 + k * 25.0, y), Color(1, 1, 1, 0.6), 1.4)
	if data.has("ceiling"):
		# The bed from below: its board, the mattress over it.
		var cy: float = data.ceiling
		draw_rect(Rect2(P.call(b.position.x, b.position.y), Vector2(b.size.x, cy - 10.0 - b.position.y) * s), Color("E8E4F0"))
		draw_rect(Rect2(P.call(b.position.x, cy - 10.0), Vector2(b.size.x, 10.0) * s), WOOD_DARK)
	if data.has("cat"):
		var c: Vector2 = P.call(data.cat[0], data.cat[1])
		var fur := Color("E39A4B")
		draw_set_transform(c, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 46.0 * s, fur)
		draw_set_transform(Vector2.ZERO)
		var head := c + Vector2(-34.0, -4.0) * s
		for e in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([head + Vector2(e * 12.0, -4.0) * s, head + Vector2(e * 10.0, -19.0) * s, head + Vector2(e * 2.0, -11.0) * s]), fur)
			draw_arc(head + Vector2(e * 5.0, -1.0) * s, 2.6 * s, 0.2, PI - 0.2, 8, INK, 1.2)
		draw_circle(head, 13.0 * s, fur)
		for e in [-1.0, 1.0]:
			draw_arc(head + Vector2(e * 5.0, -1.0) * s, 2.6 * s, 0.2, PI - 0.2, 8, INK, 1.4)
		for k in 3:
			draw_line(c + Vector2(6.0 + k * 11.0, -17.0 + k * 1.5) * s, c + Vector2(4.0 + k * 11.0, -7.0) * s, Color("B8702C"), 2.4)


## Something firm, in layers: books lying down, rows of blocks, a box.
func _stack(P: Callable, s: float, x0: float, x1: float, top: float, bottom: float, look: String) -> void:
	var w := x1 - x0
	match look:
		"books":
			var y := top
			var k := int(top) + (3 if x0 > 0.0 else 0)
			while y < bottom - 0.5:
				var h := minf(13.0 + (k * 7) % 3 * 3.0, bottom - y)
				if bottom - y - h < 8.0:
					h = bottom - y
				var r := Rect2(P.call(x0, y), Vector2(w, h) * s)
				draw_rect(r, BOOKS[posmod(k, BOOKS.size())])
				# Pages at the far end, bands on the spine.
				draw_rect(Rect2(r.position + Vector2(0.0 if x0 < 0.0 else r.size.x - 6.0 * s, 2.0 * s), Vector2(6.0, h - 4.0) * s), Color("FBF6E8"))
				for bx in [0.3, 0.62]:
					draw_rect(Rect2(r.position + Vector2(w * bx * s, 0), Vector2(3.0 * s, r.size.y)), Color(1, 1, 1, 0.35))
				draw_rect(r, Color(INK, 0.35), false, 1.0)
				y += h
				k += 1
		"blocks":
			var rows := maxi(1, roundi((bottom - top) / 25.0))
			var h := (bottom - top) / rows
			var cols := maxi(1, roundi(w / 25.0))
			for j in rows:
				for i in cols:
					var r := Rect2(P.call(x0 + w * i / cols, top + h * j), Vector2(w / cols, h) * s)
					draw_rect(r, BLOCKS[(i * 3 + j * 2 + (j / 2)) % 4])
					draw_rect(r.grow(-3.5 * s), Color(1, 1, 1, 0.22))
					draw_rect(r, Color(INK, 0.35), false, 1.0)
		"box":
			var r := Rect2(P.call(x0, top), Vector2(w, bottom - top) * s)
			draw_rect(r, Color("C9A27A"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 14.0 * s)), Color("B08A62"))
			draw_rect(Rect2(r.position + Vector2(w * 0.3, 30.0) * s, Vector2(w * 0.4, 18.0) * s), Color("F6F0E2"))
			draw_rect(r, Color(INK, 0.4), false, 1.2)


func _toy_bank(P: Callable, s: float, x0: float, x1: float, y: float, bank: Dictionary, left: bool) -> void:
	var bottom: float = bank.bottom
	match bank.look:
		"cushion":
			# A soft pile: it bulges out under the road end and takes nothing.
			var edge := x0 if not left else x1
			var out := -1.0 if not left else 1.0
			var rows := maxi(2, roundi((bottom - y) / 36.0))
			var h := (bottom - y) / rows
			for j in range(rows - 1, -1, -1):
				var bulge := 10.0 + 38.0 * (j + 0.5) / rows
				var r := Rect2(P.call(minf(x0, edge + out * bulge), y + h * j), Vector2(x1 - x0 + bulge, h + 1.0) * s)
				var sb := StyleBoxFlat.new()
				sb.bg_color = CUSHION.lerp(Color("8FA8D8"), 0.75 * (j % 2))
				sb.set_corner_radius_all(int(h * 0.46 * s))
				sb.border_color = Color(INK, 0.3)
				sb.set_border_width_all(1)
				draw_style_box(sb, r)
				_hatch(PackedVector2Array([r.position + Vector2(r.size.y * 0.4, 3), Vector2(r.end.x - r.size.y * 0.4, r.position.y + 3),
					Vector2(r.end.x - r.size.y * 0.4, r.end.y - 3), Vector2(r.position.x + r.size.y * 0.4, r.end.y - 3)]), Color(1, 1, 1, 0.35), 9.0)
		"shelf":
			# A bookcase, its boards at the decks: things stand on the lower ones.
			draw_rect(Rect2(P.call(x0, y), Vector2(x1 - x0, bottom - y) * s), Color("A87848"))
			var boards := [0.0, 60.0, 120.0, bottom - y - 6.0]
			for j in range(2, 4):
				var by: float = y + boards[j]
				var bx := x0 + 8.0
				var k := j * 2
				while bx < x1 - 16.0:
					var bw := 8.0 + k % 3 * 3.0
					var bh := minf(30.0 + (k * 5) % 4 * 4.0, boards[j] - boards[j - 1] - 10.0)
					draw_rect(Rect2(P.call(bx, by - bh), Vector2(bw, bh) * s), BOOKS[k % BOOKS.size()])
					bx += bw + 1.0
					k += 1
			for by in boards:
				draw_rect(Rect2(P.call(x0, y + by), Vector2(x1 - x0, 6.0) * s), WOOD_DARK)
			draw_rect(Rect2(P.call(x1 - 6.0 if left else x0, y + 66.0), Vector2(6.0, bottom - y - 66.0) * s), WOOD_DARK)
		"mat":
			# A play mat, its road level with the start of the ramp.
			draw_rect(Rect2(P.call(x0, y), Vector2(x1 - x0, bottom - y) * s), Color("6FA86A"))
		"bunk":
			# The bed's side: a rail, the mattress, drawers under it.
			draw_rect(Rect2(P.call(x0, y), Vector2(x1 - x0, bottom - y) * s), WOOD)
			draw_rect(Rect2(P.call(x0, y + 2.0), Vector2(x1 - x0 - 14.0, 24.0) * s), Color("E8E4F0"))
			for j in 2:
				var h := (bottom - y - 36.0) / 2.0
				var r := Rect2(P.call(x0, y + 32.0 + h * j), Vector2(x1 - x0 - 20.0, h - 5.0) * s)
				draw_rect(r, Color("D8A468"))
				draw_rect(r, Color(INK, 0.35), false, 1.0)
				draw_circle(r.get_center(), 3.5 * s, WOOD_DARK)
			var pt: Dictionary = data.post
			draw_rect(Rect2(P.call(pt.x - 14.0, pt.top), Vector2(14.0, bottom - pt.top) * s), WOOD_DARK)
			draw_circle(P.call(pt.x - 7.0, pt.top - 3.0), 9.0 * s, WOOD_DARK)
		_:
			_stack(P, s, x0, x1, y, bottom, bank.look)
			if data.has("deck2"):
				# The lower deck runs out of a tunnel through it.
				draw_rect(Rect2(P.call(x0, y + data.deck2.y - 34.0), Vector2(x1 - x0, 34.0) * s), Color("4A3B34"))


## The road or rails on both banks and over the gap (dashed, to be bridged), for
## one deck or two, the anchors, and what crosses waiting on the left.
func _decks(P: Callable, s: float, length: float, rise: float) -> void:
	var list := [{y = 0.0, deck = data.get("deck", "road"), rise = rise}]
	if data.has("deck2"):
		list.append({y = data.deck2.y, deck = data.deck2.deck, rise = 0.0})
	for d in list:
		var rail: bool = d.deck == "rail"
		for q in [[P.call(-_side, d.y), P.call(0.0, d.y)], [P.call(length, d.y + d.rise), P.call(length + _side, d.y + d.rise)]]:
			_line(q[0], q[1], rail, s, false)
		var a: Vector2 = P.call(0.0, d.y)
		var e: Vector2 = P.call(length, d.y + d.rise)
		_line(a, e, rail, s, true)
		for k in data.bays + 1:
			var q := a.lerp(e, float(k) / data.bays)
			draw_circle(q, 3.2, ROAD)
			draw_circle(q, 2.0, JOINT)
		# One vehicle of its kind, setting off.
		var front: Vector2 = P.call(-9.0 if not data.has("post") else -18.0, d.y)
		if rail and _jungle():
			# Half out of the tunnel, its smoke behind it.
			draw_toy(self, "jtrain1", P.call(27.0, d.y), s)
			for k in 3:
				draw_circle(P.call(15.0 - k * 1.0 + k * k * 4.0, d.y - 36.0 - k * 5.0), (3.5 + k * 1.2) * s, Color(1, 1, 1, 0.85))
		elif rail:
			_train(self, front, 1, s)
		else:
			draw_toy(self, "tuktuk" if _jungle() else "toy_car", front, s)
	for an in data.anchors:
		var c: Vector2 = P.call(an[0], an[1])
		draw_circle(c, 7.6, Color.WHITE)
		draw_arc(c, 5.5, 0, TAU, 20, ANCHOR, 2.4, true)


func _line(a: Vector2, b: Vector2, rail: bool, s: float, gap: bool) -> void:
	if rail:
		# Sleepers under a steel rail.
		var n := maxi(1, int(a.distance_to(b) / (9.0 * s)))
		for k in n:
			var q := a.lerp(b, (k + 0.5) / n)
			draw_rect(Rect2(q + Vector2(-2.0 * s, 0), Vector2(4.0, 4.0) * s), Color(WOOD_DARK, 0.55 if gap else 1.0))
	var col := RAIL if rail else ROAD
	if gap:
		_dashed(a, b, Color(col, 0.85), 2.4)
	else:
		draw_line(a, b, col, 2.6 if rail else 4.0)


const TOY_COLOURS := {toy_car = Color("E2574C"), toy_van = Color("3FA7A0"), toy_truck = Color("F0B93A")}

## A toy road vehicle, its front at `at` on the road. Returns its length.
static func _toy_car(ci: CanvasItem, at: Vector2, key: String, s: float) -> float:
	var size: Vector2 = {toy_car = Vector2(34, 9), toy_van = Vector2(40, 18), toy_truck = Vector2(54, 11)}[key]
	var o := at + Vector2(-size.x, -5.0) * s
	var col: Color = TOY_COLOURS[key]
	ci.draw_rect(Rect2(o + Vector2(0, -size.y) * s, size * s), col)
	var glass := Color("DCEEF6")
	match key:
		"toy_car":
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(7, -9) * s, o + Vector2(11, -17) * s, o + Vector2(22, -17) * s, o + Vector2(27, -9) * s]), col)
			ci.draw_rect(Rect2(o + Vector2(12, -15.5) * s, Vector2(9, 6) * s), glass)
		"toy_van":
			ci.draw_rect(Rect2(o + Vector2(29, -15) * s, Vector2(9, 7) * s), glass)
			ci.draw_rect(Rect2(o + Vector2(4, -13) * s, Vector2(20, 5) * s), Color(1, 1, 1, 0.6))
		"toy_truck":
			ci.draw_rect(Rect2(o + Vector2(40, -22) * s, Vector2(14, 22) * s), Color("E2574C"))
			ci.draw_rect(Rect2(o + Vector2(44, -19) * s, Vector2(9, 8) * s), glass)
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(1, -11) * s, o + Vector2(-2, -20) * s, o + Vector2(38, -20) * s, o + Vector2(36, -11) * s]), col.darkened(0.12))
	for wx in [0.2, 0.8]:
		ci.draw_circle(o + Vector2(size.x * wx, 0) * s, 5.0 * s, INK)
		ci.draw_circle(o + Vector2(size.x * wx, 0) * s, 2.2 * s, Color.WHITE)
	return size.x


## A wind-up train heading right, its front at `at` on the rails.
static func _train(ci: CanvasItem, at: Vector2, wagons: int, s: float) -> float:
	var o := at + Vector2(-36.0, -3.0) * s
	var red := Color("D8443C")
	ci.draw_rect(Rect2(o + Vector2(0, -7) * s, Vector2(36, 5) * s), INK)
	ci.draw_rect(Rect2(o + Vector2(12, -17) * s, Vector2(21, 10) * s), Color("3F7CB5"))
	ci.draw_rect(Rect2(o + Vector2(0, -24) * s, Vector2(13, 17) * s), red)
	ci.draw_rect(Rect2(o + Vector2(-2, -26) * s, Vector2(17, 3) * s), INK)
	ci.draw_rect(Rect2(o + Vector2(3, -21) * s, Vector2(7, 6) * s), Color("DCEEF6"))
	ci.draw_rect(Rect2(o + Vector2(26, -25) * s, Vector2(5, 8) * s), red)
	# The key that winds it.
	for k in [-1.0, 1.0]:
		ci.draw_arc(o + Vector2(19.0 + k * 3.0, -21.0) * s, 2.6 * s, 0, TAU, 10, Color("E0A93B"), 1.6, true)
	for wx in [6.0, 17.0, 28.0]:
		ci.draw_circle(o + Vector2(wx, -1.5) * s, 4.4 * s, INK)
		ci.draw_circle(o + Vector2(wx, -1.5) * s, 1.8 * s, Color("E0A93B"))
	for k in wagons:
		var w := o + Vector2(-31.0 * (k + 1), 0) * s
		ci.draw_line(w + Vector2(27, -4) * s, w + Vector2(32, -4) * s, INK, 2.0)
		ci.draw_rect(Rect2(w + Vector2(0, -15) * s, Vector2(27, 11) * s), [BLOCKS[1], BLOCKS[3], BLOCKS[2]][k % 3])
		ci.draw_rect(Rect2(w + Vector2(0, -6) * s, Vector2(27, 3) * s), INK)
		for wx in [6.0, 21.0]:
			ci.draw_circle(w + Vector2(wx, -1.5) * s, 3.8 * s, INK)
	return 36.0 + 31.0 * wagons


## Draws one toy ("toy_car", "train2": two wagons) on any control; returns its length.
static func draw_toy(ci: CanvasItem, key: String, at: Vector2, s: float) -> float:
	if key.begins_with("jtrain"):
		return s * _jungle_train(ci, at, int(key.trim_prefix("jtrain")), s)
	if key in JUNGLE_SIZES:
		return s * _jungle_car(ci, at, key, s)
	return s * (_train(ci, at, int(key.trim_prefix("train")), s) if key.begins_with("train") else _toy_car(ci, at, key, s))


# ---- World 4, the Mountain jungle -----------------------------------------

const MIST := Color("DDEBE2")
const RIDGES := [Color("BAD6C4"), Color("9CC3AA"), Color("7FAF90")]
const JROCK := Color("7F8A7C")
const JROCK_DARK := Color("66715F")
const MOSS := Color("5E9A4A")
const MUD := Color("9A7350")
const RIVER := Color("69B3AE")
const LEAF := [Color("3F8A4B"), Color("2F7440"), Color("559F52")]
const TRUNK := Color("7B5A3E")
const TRUNK_DARK := Color("5E432E")
const RUIN := Color("B3AB92")


func _jungle() -> bool:
	return data.get("world", "") == "jungle"


## Mist, three forest ridges, the river.
func _valley(P: Callable, s: float, b: Rect2) -> void:
	draw_rect(Rect2(P.call(b.position.x, b.position.y), b.size * s), MIST)
	var w: float = data.water
	for j in 3:
		var base := lerpf(b.position.y + 45.0, minf(w, 90.0), (j + 1) / 4.0)
		var pts := PackedVector2Array([P.call(b.position.x, w)])
		for k in 41:
			var x := b.position.x + b.size.x * k / 40.0
			pts.append(P.call(x, base - 16.0 * sin(x * 0.021 + j * 2.1) - 8.0 * sin(x * 0.057 + j)))
		pts.append(P.call(b.end.x, w))
		draw_colored_polygon(pts, RIDGES[j])
	draw_rect(Rect2(P.call(b.position.x, w), Vector2(b.size.x, b.end.y - w) * s), RIVER)
	draw_rect(Rect2(P.call(b.position.x, b.end.y - 8.0), Vector2(b.size.x, 8.0) * s), JROCK_DARK)
	if data.has("falls"):
		# From a rock lip behind the road, through the gap, into the river.
		var f: Dictionary = data.falls
		var y0 := b.position.y + 14.0
		var cliff := Color("9FB0A0")
		draw_colored_polygon(PackedVector2Array([P.call(f.x0 - 62.0, w), P.call(f.x0 - 44.0, y0 + 60.0), P.call(f.x0 - 22.0, y0),
			P.call(b.end.x, y0 - 6.0), P.call(b.end.x, w)]), cliff)
		draw_colored_polygon(PackedVector2Array([P.call(f.x0 - 62.0, w), P.call(f.x0 - 44.0, y0 + 60.0), P.call(f.x0 - 22.0, y0), P.call(f.x0 - 14.0, w)]), cliff.darkened(0.12))
		draw_colored_polygon(PackedVector2Array([P.call(f.x1 + 24.0, w), P.call(f.x1 + 40.0, y0 + 30.0), P.call(f.x1 + 76.0, w)]), cliff.darkened(0.08))
		draw_colored_polygon(PackedVector2Array([P.call(f.x0 - 24.0, y0), P.call(b.end.x, y0 - 6.0), P.call(b.end.x, y0 + 1.0), P.call(f.x0 - 22.0, y0 + 6.0)]), MOSS)
		draw_rect(Rect2(P.call(f.x0, y0), Vector2(f.x1 - f.x0, w - y0) * s), Color("D9F1F0"))
		for k in 8:
			var x: float = lerpf(f.x0 + 6.0, f.x1 - 6.0, k / 7.0)
			draw_line(P.call(x, y0 + 4.0 + (k * 13) % 22), P.call(x, w - 8.0 - (k * 17) % 26), Color("9FD3D6"), 2.0)
		for k in 7:
			draw_circle(P.call(lerpf(f.x0 - 4.0, f.x1 + 4.0, k / 6.0), w + 1.0), (6.0 + k % 3 * 2.0) * s, Color.WHITE)


func _jungle_bank(P: Callable, s: float, x0: float, x1: float, y: float, bank: Dictionary, left: bool) -> void:
	var bottom: float = bank.bottom + 8.0
	if bank.kind == "earth":
		var toe := x1 + 48.0 if left else x0 - 48.0
		var pts := PackedVector2Array([P.call(x0, y), P.call(x1, y), P.call(toe, bottom), P.call(x0, bottom)]) if left \
			else PackedVector2Array([P.call(x0, y), P.call(x1, y), P.call(x1, bottom), P.call(toe, bottom)])
		draw_colored_polygon(pts, MUD)
		_hatch(pts, Color(TRUNK_DARK, 0.5))
	elif bank.get("masonry", false):
		_masonry(P, s, x0, x1, y, bottom)
	else:
		_crag_face(P, s, x0, x1, y, bottom)
	if data.has("deck2"):
		# The lower deck's tunnel, its mouth in cut stone.
		var ty: float = y + data.deck2.y
		draw_rect(Rect2(P.call(x0, ty - 35.0), Vector2(x1 - x0, 35.0) * s), Color("2F332C"))
		_masonry(P, s, x1 - 14.0 if left else x0, x1 if left else x0 + 14.0, ty - 46.0, ty - 35.0)
		draw_rect(Rect2(P.call(x1 - 14.0 if left else x0, ty - 48.0), Vector2(14.0, 3.0) * s), MOSS)
	# Grass on top.
	draw_rect(Rect2(P.call(x0, y), Vector2(x1 - x0, 5.0) * s), MOSS)


## Rock in section: flat facets.
func _crag_face(P: Callable, s: float, x0: float, x1: float, y: float, bottom: float) -> void:
	draw_rect(Rect2(P.call(x0, y), Vector2(x1 - x0, bottom - y) * s), JROCK)
	var h := 26.0
	var k := 0
	var yy := y + 5.0
	while yy < bottom - 4.0:
		var hh := minf(h, bottom - yy)
		var x := x0
		while x < x1 - 1.0:
			var ww := minf(30.0 + (k * 7) % 3 * 8.0, x1 - x)
			draw_colored_polygon(PackedVector2Array([P.call(x, yy + hh), P.call(x + ww, yy + hh), P.call(x + ww, yy + hh * 0.25)]),
				JROCK_DARK if k % 2 == 0 else JROCK.lightened(0.08))
			x += ww
			k += 1
		yy += hh


## Old cut stone, moss in places.
func _masonry(P: Callable, s: float, x0: float, x1: float, y: float, bottom: float) -> void:
	var rows := maxi(1, roundi((bottom - y) / 17.0))
	var h := (bottom - y) / rows
	for j in rows:
		var x := x0 - (12.0 if j % 2 == 1 else 0.0)
		var k := j * 3
		while x < x1 - 0.5:
			var a := maxf(x, x0)
			var e := minf(x + 25.0, x1)
			if e > a + 0.5:
				var r := Rect2(P.call(a, y + h * j), Vector2(e - a, h) * s)
				draw_rect(r, [RUIN, RUIN.darkened(0.08), RUIN.lightened(0.08), Color("97A67F")][(k * 5 + j) % 4])
				draw_rect(r, Color(INK, 0.3), false, 1.0)
			x += 25.0
			k += 1


func _boulder(P: Callable, s: float, pier: Dictionary, bottom: float) -> void:
	var hw: float = pier.w / 2.0
	var x: float = pier.x
	var t: float = pier.top
	draw_colored_polygon(PackedVector2Array([P.call(x - hw * 0.55, t), P.call(x + hw * 0.5, t), P.call(x + hw, t + 14.0),
		P.call(x + hw * 1.15, bottom - 8.0), P.call(x - hw * 1.1, bottom - 8.0), P.call(x - hw, t + 11.0)]), JROCK)
	draw_colored_polygon(PackedVector2Array([P.call(x + hw * 0.5, t), P.call(x + hw, t + 14.0), P.call(x + hw * 1.15, bottom - 8.0), P.call(x + 2.0, bottom - 8.0)]), JROCK_DARK)
	draw_colored_polygon(PackedVector2Array([P.call(x - hw * 0.55, t), P.call(x + hw * 0.5, t), P.call(x + hw * 0.3, t + 4.0), P.call(x - hw * 0.65, t + 5.0)]), MOSS)


func _jungle_things(P: Callable, s: float, _b: Rect2) -> void:
	for l in data.get("ledges", []):
		var bottom: float = data.right.bottom + 8.0
		if l.look == "ruin":
			_masonry(P, s, l.x0, l.x1, l.top, bottom)
			draw_rect(Rect2(P.call(l.x0, l.top), Vector2(l.x1 - l.x0, 3.0) * s), MOSS)
		else:
			# A terrace: its dry stone wall, flooded rice on top.
			_masonry(P, s, l.x0, l.x1, l.top, bottom)
			draw_rect(Rect2(P.call(l.x0 + 7.0, l.top), Vector2(l.x1 - l.x0 - 7.0, 5.0) * s), RIVER)
			var x: float = l.x0 + 11.0
			while x < l.x1 - 3.0:
				for e in [-2.5, 0.0, 2.5]:
					draw_line(P.call(x, l.top + 1.0), P.call(x + e, l.top - 9.0), LEAF[2], 1.6)
				x += 8.0
	for t in data.get("ruins", []):
		var out := -1.0 if t.x < data.bays * 25.0 else 1.0
		var x0: float = t.x - 26.0 if out < 0.0 else t.x
		_masonry(P, s, x0, x0 + 26.0, t.top, 0.0)
		# A stepped crown, broken on one side.
		_masonry(P, s, x0 - 4.0, x0 + 30.0, t.top - 10.0, t.top)
		_masonry(P, s, x0 + 4.0, x0 + 20.0, t.top - 24.0, t.top - 10.0)
		draw_rect(Rect2(P.call(x0 + 8.0, t.top + 22.0), Vector2(10.0, 20.0) * s), Color("4A4A3C"))
		draw_rect(Rect2(P.call(x0 - 4.0, t.top - 10.0), Vector2(34.0, 3.0) * s), MOSS)
	for t in data.get("trees", []):
		_tree(P, s, t)
	if data.has("leaning"):
		_leaning(P, s, data.leaning)


## A great tree on a bank, its trunk's inner side in line with the road end.
func _tree(P: Callable, s: float, t: Dictionary) -> void:
	var o: float = t.side
	var x: float = t.x
	var top: float = t.top
	var foot: float = 0.0 if x < 1.0 else data.rise
	# Buttress roots on the bank's side, then the trunk.
	draw_colored_polygon(PackedVector2Array([P.call(x + o * 2.0, foot), P.call(x + o * 48.0, foot), P.call(x + o * 24.0, foot - 34.0), P.call(x + o * 2.0, foot - 40.0)]), TRUNK_DARK)
	draw_colored_polygon(PackedVector2Array([P.call(x, foot), P.call(x + o * 27.0, foot), P.call(x + o * 21.0, top), P.call(x, top)]), TRUNK)
	draw_colored_polygon(PackedVector2Array([P.call(x + o * 15.0, foot), P.call(x + o * 27.0, foot), P.call(x + o * 21.0, top), P.call(x + o * 13.0, top)]), TRUNK_DARK)
	# The crown: flat clumps, mostly over the bank.
	for c in [[30.0, 2.0, 34.0, 1], [-14.0, 0.0, 22.0, 1], [8.0, -16.0, 30.0, 0], [44.0, -14.0, 24.0, 2], [-6.0, -20.0, 18.0, 2]]:
		_clump(P, s, x + o * c[0], top + c[1], c[2], LEAF[c[3]])


func _clump(P: Callable, s: float, x: float, y: float, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		pts.append(P.call(x + cos(a) * r, y + sin(a) * r * 0.62))
	draw_colored_polygon(pts, col)


## The tree that leans out over the road.
func _leaning(P: Callable, s: float, l: Dictionary) -> void:
	var y: float = l.y
	var x0: float = l.x0
	var x1: float = l.x1
	draw_colored_polygon(PackedVector2Array([P.call(x0 - 12.0, 0.0), P.call(x0 + 26.0, 0.0), P.call(x0 + 44.0, y - 4.0),
		P.call(x1, y), P.call(x1, y - 12.0), P.call(x0 + 40.0, y - 34.0), P.call(x0 + 4.0, y - 8.0)]), TRUNK)
	draw_colored_polygon(PackedVector2Array([P.call(x0 + 8.0, 0.0), P.call(x0 + 26.0, 0.0), P.call(x0 + 44.0, y - 4.0), P.call(x1, y),
		P.call(x1, y - 5.0), P.call(x0 + 36.0, y - 14.0)]), TRUNK_DARK)
	for c in [[30.0, -48.0, 30.0, 1], [80.0, -42.0, 34.0, 0], [130.0, -40.0, 32.0, 1], [180.0, -32.0, 34.0, 0], [222.0, -20.0, 22.0, 2], [104.0, -58.0, 22.0, 2], [156.0, -52.0, 22.0, 2]]:
		_clump(P, s, x0 + c[0], y + c[1], c[2], LEAF[c[3]])


## A little mountain railway's steam engine and its wagons (logs, fruit), its
## front at `at` on the rails.
static func _jungle_train(ci: CanvasItem, at: Vector2, wagons: int, s: float) -> float:
	var o := at + Vector2(-38.0, -3.0) * s
	var green := Color("2F7A52")
	var brass := Color("E0A93B")
	var R := func(x: float, y: float, w: float, h: float, col: Color) -> void:
		ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), col)
	R.call(0.0, -7.0, 38.0, 5.0, Color("B5432F"))
	R.call(12.0, -18.0, 23.0, 11.0, green)
	R.call(18.0, -18.0, 1.6, 11.0, brass)
	R.call(26.0, -18.0, 1.6, 11.0, brass)
	R.call(0.0, -24.0, 13.0, 17.0, green)
	R.call(-2.0, -27.0, 17.0, 3.0, INK)
	R.call(3.0, -21.5, 7.0, 6.5, Color("DCEEF6"))
	R.call(20.0, -22.0, 5.0, 4.0, brass)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(29, -18) * s, o + Vector2(33, -18) * s, o + Vector2(35, -27) * s, o + Vector2(27, -27) * s]), INK)
	for wx in [7.0, 18.0, 29.0]:
		ci.draw_circle(o + Vector2(wx, -1.5) * s, 4.4 * s, INK)
		ci.draw_circle(o + Vector2(wx, -1.5) * s, 1.9 * s, Color("B5432F"))
	for k in wagons:
		var w := -32.0 * (k + 1)
		ci.draw_line(o + Vector2(w + 28, -5) * s, o + Vector2(w + 33, -5) * s, INK, 2.0)
		R.call(w, -7.0, 28.0, 4.0, INK)
		if k % 2 == 0:
			for j in 3:
				R.call(w + 1.0, -11.5 - 4.5 * j, 26.0, 4.0, Color("A9713F").darkened(0.1 * (j % 2)))
			for x in [5.0, 21.0]:
				R.call(w + x, -21.5, 1.8, 15.0, INK)
		else:
			R.call(w + 1.0, -14.0, 26.0, 7.0, Color("C08A52"))
			for j in 5:
				ci.draw_circle(o + Vector2(w + 4.5 + j * 4.8, -15.0) * s, 3.2 * s, Color("F0C23A") if j % 2 == 0 else Color("8FB84A"))
		for wx in [6.0, 22.0]:
			ci.draw_circle(o + Vector2(w + wx, -1.5) * s, 3.8 * s, INK)
	return 38.0 + 32.0 * wagons


const JUNGLE_SIZES := {tuktuk = 32.0, jeep = 40.0, jungle_bus = 56.0, log_truck = 60.0}

## A jungle vehicle heading right, its front at `at` on the road.
static func _jungle_car(ci: CanvasItem, at: Vector2, key: String, s: float) -> float:
	var l: float = JUNGLE_SIZES[key]
	var o := at + Vector2(-l, -5.0) * s
	var glass := Color("DCEEF6")
	var R := func(x: float, y: float, w: float, h: float, col: Color) -> void:
		ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), col)
	var wheels := [0.2, 0.82]
	match key:
		"tuktuk":
			var col := Color("F0B93A")
			R.call(0.0, -9.0, 26.0, 9.0, Color("2F8F6B"))
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(24, -9) * s, o + Vector2(32, -5) * s, o + Vector2(32, 0) * s, o + Vector2(24, 0) * s]), Color("2F8F6B"))
			R.call(0.0, -22.0, 2.5, 13.0, INK)
			R.call(13.0, -22.0, 2.0, 13.0, INK)
			ci.draw_line(o + Vector2(24, -22) * s, o + Vector2(28, -8) * s, INK, 2.0 * s)
			R.call(-2.0, -25.0, 28.0, 5.0, col)
		"jeep":
			var col := Color("7C8F4E")
			R.call(0.0, -11.0, 40.0, 11.0, col)
			R.call(1.0, -22.0, 23.0, 11.0, col.darkened(0.25))
			R.call(4.0, -19.5, 8.0, 7.0, glass)
			R.call(14.0, -19.5, 8.0, 7.0, glass)
			R.call(-4.0, -13.0, 4.0, 9.0, INK)
			R.call(2.0, -25.0, 20.0, 2.0, INK)
		"jungle_bus":
			# A painted country bus, its roof rack loaded.
			R.call(0.0, -23.0, 46.0, 23.0, Color("D8443C"))
			R.call(44.0, -13.0, 12.0, 13.0, Color("D8443C"))
			R.call(0.0, -9.0, 56.0, 3.0, Color("F0B93A"))
			for k in 4:
				R.call(3.0 + k * 10.5, -20.0, 8.0, 8.0, glass)
			R.call(1.0, -26.0, 44.0, 2.0, INK)
			R.call(5.0, -33.0, 12.0, 7.0, Color("5FB065"))
			R.call(18.0, -31.0, 10.0, 5.0, Color("E0A93B"))
			R.call(30.0, -32.0, 9.0, 6.0, Color("4A90D0"))
		"log_truck":
			wheels = [0.1, 0.26, 0.85]
			R.call(0.0, -6.0, 60.0, 4.0, INK)
			R.call(44.0, -22.0, 15.0, 20.0, Color("3F7CB5"))
			R.call(49.0, -19.0, 10.0, 8.0, glass)
			for q in [[0, 0], [1, 0], [2, 0], [0.5, 1], [1.5, 1]]:
				ci.draw_rect(Rect2(o + Vector2(0, -11.0 - 5.0 * q[0]) * s, Vector2(41, 4.4) * s), Color("A9713F").darkened(0.08 * (int(q[0] * 2) % 3)))
			for x in [8.0, 32.0]:
				R.call(x, -23.0, 2.0, 18.0, INK)
	for w in wheels:
		ci.draw_circle(o + Vector2(l * w, 0) * s, 5.0 * s, INK)
		ci.draw_circle(o + Vector2(l * w, 0) * s, 2.2 * s, Color("C9CFC9"))
	return l
