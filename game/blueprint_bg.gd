extends Control
## Blueprint paper for non-gameplay screens (GAME_PLAN: the blueprint look is
## reserved for them): deep blue with a fine and a coarse grid, and faint white
## line drawings of bridges with dimension lines and a title block.

const PAPER_TOP := Color("2466B0")
const PAPER_BOTTOM := Color("184A85")
const LINE := Color(1, 1, 1, 0.2)
const GRID_FINE := Color(1, 1, 1, 0.05)
const GRID_MAJOR := Color(1, 1, 1, 0.11)

## False leaves the paper bare (only the grid), for screens whose own content
## is drawn as the blueprint (the world intro).
var drawings := true
## Which drawings: "worlds" (bridges behind the world tiles) or "building" (a
## bridge being built and other bridge drawings over the whole sheet, the
## screen's cards over some of them: the settings screen).
var scene := "worlds"
## The sheet's name in the title block.
var sheet_name := "WORLDS"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([PAPER_TOP, PAPER_TOP, PAPER_BOTTOM, PAPER_BOTTOM]))
	var step := 10.0
	var x := 0.0
	var k := 0
	while x <= w:
		draw_line(Vector2(x, 0), Vector2(x, h), GRID_MAJOR if k % 5 == 0 else GRID_FINE, 1.0)
		x += step
		k += 1
	var y := 0.0
	k = 0
	while y <= h:
		draw_line(Vector2(0, y), Vector2(w, y), GRID_MAJOR if k % 5 == 0 else GRID_FINE, 1.0)
		y += step
		k += 1

	if not drawings:
		return
	if scene == "building":
		_cable_stayed(Rect2(w * 0.04, h * 0.03, w * 0.92, h * 0.13))
		_arch(Vector2(w * 0.08, h * 0.36), w * 0.84, 70)
		_dimension(Vector2(w * 0.08, h * 0.38), Vector2(w * 0.92, h * 0.38), "36.0 m")
		_ibeam(Vector2(w * 0.16, h * 0.47), 44.0)
		_portal(Vector2(w * 0.5, h * 0.5), 70.0, 54.0)
		_tower(Vector2(w * 0.84, h * 0.52), 80.0)
		_building(Rect2(0, h * 0.56, w, h * 0.44 - 8))
		return
	# Nothing is drawn behind the header, so its text stays clean. A
	# suspension bridge and a title block at the bottom.
	_suspension(Vector2(w * 0.05, h - 34), w * 0.6, 44)
	_dimension(Vector2(w * 0.05, h - 22), Vector2(w * 0.65, h - 22), "60.0 m")
	_title_block(Rect2(Vector2(w - 118, h - 64), Vector2(104, 50)))
	# An arch and a truss in the middle, mostly behind the tiles: they show
	# in the gaps and below a short grid.
	_arch(Vector2(w * 0.08, h * 0.52), w * 0.84, 60)
	_truss(Vector2(w * 0.1, h * 0.75), w * 0.8, 30, 7)


func _truss(at: Vector2, span: float, depth: float, panels: int) -> void:
	var p := span / float(panels)
	draw_line(at, at + Vector2(span, 0), LINE, 1.4, true)
	draw_line(at + Vector2(p / 2.0, -depth), at + Vector2(span - p / 2.0, -depth), LINE, 1.4, true)
	for i in panels:
		var b0 := at + Vector2(i * p, 0)
		var t := at + Vector2((i + 0.5) * p, -depth)
		draw_line(b0, t, LINE, 1.0, true)
		draw_line(t, b0 + Vector2(p, 0), LINE, 1.0, true)
		draw_circle(b0, 1.8, LINE, false, 1.0, true)
		draw_circle(t, 1.8, LINE, false, 1.0, true)
	draw_circle(at + Vector2(span, 0), 1.8, LINE, false, 1.0, true)


func _suspension(at: Vector2, span: float, tower: float) -> void:
	var a := at + Vector2(span * 0.18, 0)
	var b := at + Vector2(span * 0.82, 0)
	draw_line(at, at + Vector2(span, 0), LINE, 1.4, true)
	for t in [a, b]:
		draw_line(t, t + Vector2(0, -tower), LINE, 1.6, true)
	var prev := a + Vector2(0, -tower)
	for k in range(1, 21):
		var f := float(k) / 20.0
		var q := a.lerp(b, f) + Vector2(0, -tower + sin(f * PI) * tower * 0.8)
		draw_line(prev, q, LINE, 1.0, true)
		if k < 20:
			draw_line(q, Vector2(q.x, at.y), Color(LINE, LINE.a * 0.7), 0.8, true)
		prev = q
	draw_line(at, a + Vector2(0, -tower), LINE, 1.0, true)
	draw_line(at + Vector2(span, 0), b + Vector2(0, -tower), LINE, 1.0, true)


func _arch(at: Vector2, span: float, rise: float) -> void:
	draw_line(at + Vector2(0, -rise), at + Vector2(span, -rise), LINE, 1.4, true)
	var prev := at
	for k in range(1, 25):
		var f := float(k) / 24.0
		var q := at + Vector2(span * f, -sin(f * PI) * rise * 0.85)
		draw_line(prev, q, LINE, 1.2, true)
		if k % 3 == 0 and k < 24:
			draw_line(q, Vector2(q.x, at.y - rise), Color(LINE, LINE.a * 0.7), 0.8, true)
		prev = q


## A dimension line with end ticks and its length written in the middle.
func _dimension(a: Vector2, b: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var fs := 9
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var mid := (a + b) / 2.0
	draw_line(a, mid - Vector2(tw / 2.0 + 4, 0), LINE, 0.8, true)
	draw_line(mid + Vector2(tw / 2.0 + 4, 0), b, LINE, 0.8, true)
	for p in [a, b]:
		draw_line(p + Vector2(-3, 3), p + Vector2(3, -3), LINE, 0.9, true)
		draw_line(p + Vector2(0, -6), p + Vector2(0, 4), LINE, 0.6, true)
	draw_string(font, mid + Vector2(-tw / 2.0, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.32))


func _title_block(r: Rect2) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(r, LINE, false, 1.0)
	draw_line(r.position + Vector2(0, r.size.y * 0.5), r.position + Vector2(r.size.x, r.size.y * 0.5), LINE, 0.8)
	draw_line(r.position + Vector2(r.size.x * 0.55, r.size.y * 0.5), r.end - Vector2(r.size.x * 0.45, 0), LINE, 0.8)
	var ink := Color(1, 1, 1, 0.34)
	draw_string(font, r.position + Vector2(6, 16), "BRIDGE SURVEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink)
	draw_string(font, r.position + Vector2(6, 40), sheet_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
	draw_string(font, r.position + Vector2(r.size.x * 0.55 + 6, 40), "1 : 200", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)


# --- A bridge being built ----------------------------------------------------------

## A cantilever truss built out from two piers, a gap left in the middle; a
## tower crane on the left bank lowers the closing piece into it. A circled
## detail of a bolted joint, a dimension line and the title block.
func _building(r: Rect2) -> void:
	var w := r.size.x
	var deck := r.position.y + r.size.y * 0.42
	var water := deck + 62.0
	var bed := water + 46.0
	var depth := 24.0
	var dim := Color(LINE, LINE.a * 0.8)
	# Banks: a deck-level edge and a hatched slope down to the bed.
	for side in 2:
		var edge := w * 0.08 if side == 0 else w * 0.92
		var outer := 0.0 if side == 0 else w
		draw_line(Vector2(outer, deck), Vector2(edge, deck), LINE, 1.4, true)
		draw_line(Vector2(edge, deck), Vector2(edge + (18.0 if side == 0 else -18.0), bed), LINE, 1.2, true)
		var y := deck + 8.0
		while y < bed:
			var t := (y - deck) / (bed - deck)
			var x := edge + (18.0 if side == 0 else -18.0) * t
			draw_line(Vector2(x, y), Vector2(x + (-10.0 if side == 0 else 10.0), y - 8.0), dim, 1.0, true)
			y += 9.0
	draw_line(Vector2(w * 0.08 + 18, bed), Vector2(w * 0.92 - 18, bed), dim, 1.0, true)
	# Water.
	var x := w * 0.12
	while x < w * 0.86:
		draw_line(Vector2(x, water), Vector2(x + 10.0, water), dim, 1.0)
		draw_line(Vector2(x + 7.0, water + 6.0), Vector2(x + 14.0, water + 6.0), Color(LINE, LINE.a * 0.5), 1.0)
		x += 22.0
	# Piers, on wider footings.
	for px in [w * 0.32, w * 0.68]:
		draw_rect(Rect2(px - 7.0, deck, 14.0, bed - deck - 6.0), LINE, false, 1.3)
		draw_rect(Rect2(px - 14.0, bed - 6.0, 28.0, 6.0), LINE, false, 1.3)
	# The two halves of the truss, out from the banks over the piers, and
	# the gap between them.
	var gap_a := w * 0.45
	var gap_b := w * 0.55
	_warren(w * 0.08, gap_a, deck, depth, 6)
	_warren(gap_b, w * 0.92, deck, depth, 6)
	# The tower crane on the left bank: a lattice mast, a jib over the gap,
	# a counter-jib with its weight, and the hook lowering the last piece.
	var mx := w * 0.04
	var top := deck - 128.0
	for side in [-5.0, 5.0]:
		draw_line(Vector2(mx + side, deck), Vector2(mx + side, top), LINE, 1.2, true)
	var y2 := deck
	var flip := false
	while y2 > top + 10.0:
		draw_line(Vector2(mx - 5.0 if flip else mx + 5.0, y2), Vector2(mx + 5.0 if flip else mx - 5.0, y2 - 10.0), dim, 0.9, true)
		y2 -= 10.0
		flip = not flip
	var jib_end := w * 0.6
	draw_line(Vector2(mx - 30.0, top), Vector2(jib_end, top), LINE, 1.3, true)
	draw_line(Vector2(mx, top - 8.0), Vector2(jib_end - 20.0, top - 8.0), dim, 1.0, true)
	draw_line(Vector2(mx, top - 22.0), Vector2(mx - 5.0, top), LINE, 1.1, true)
	draw_line(Vector2(mx, top - 22.0), Vector2(mx + 5.0, top), LINE, 1.1, true)
	draw_line(Vector2(mx, top - 22.0), Vector2(jib_end - 20.0, top - 8.0), dim, 0.9, true)
	draw_line(Vector2(mx, top - 22.0), Vector2(mx - 30.0, top), dim, 0.9, true)
	draw_rect(Rect2(mx - 30.0, top, 14.0, 12.0), LINE, false, 1.1)
	var hook_x := (gap_a + gap_b) / 2.0
	draw_rect(Rect2(hook_x - 5.0, top, 10.0, 5.0), LINE, false, 1.0)
	var hang := deck - depth - 22.0
	draw_line(Vector2(hook_x, top + 5.0), Vector2(hook_x, hang - 8.0), LINE, 0.9, true)
	draw_line(Vector2(hook_x, hang - 8.0), Vector2(gap_a + 3.0, hang), dim, 0.8, true)
	draw_line(Vector2(hook_x, hang - 8.0), Vector2(gap_b - 3.0, hang), dim, 0.8, true)
	_warren(gap_a + 3.0, gap_b - 3.0, hang + depth, depth, 1)
	# Arrows: it goes down into the gap.
	for ax in [gap_a - 8.0, gap_b + 8.0]:
		draw_line(Vector2(ax, hang - 2.0), Vector2(ax, hang + 14.0), dim, 1.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(ax, hang + 18.0), Vector2(ax - 3.0, hang + 12.0), Vector2(ax + 3.0, hang + 12.0)]), dim)
	# A circled detail of the joint over the right pier, with its leader.
	var node := Vector2(w * 0.68, deck)
	var c := Vector2(w * 0.82, r.position.y + 34.0)
	var rad := 30.0
	draw_circle(node, 6.0, LINE, false, 1.0, true)
	draw_line(node + (c - node).normalized() * 6.0, c - (c - node).normalized() * rad, dim, 0.9, true)
	draw_arc(c, rad, 0.0, TAU, 40, LINE, 1.3, true)
	_joint(c, rad * 0.8)
	var font := ThemeDB.fallback_font
	draw_string(font, c + Vector2(-rad, rad + 13.0), "DETAIL A", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.34))
	# Dimension and title block.
	_dimension(Vector2(w * 0.08, bed + 22.0), Vector2(w * 0.92, bed + 22.0), "48.0 m")
	_title_block(Rect2(Vector2(w - 118, r.end.y - 52), Vector2(104, 50)))


## A Warren truss from a to b with its bottom chord at `base`.
func _warren(a: float, b: float, base: float, depth: float, panels: int) -> void:
	var p := (b - a) / float(panels)
	var top := base - depth
	draw_line(Vector2(a, base), Vector2(b, base), LINE, 1.4, true)
	draw_line(Vector2(a, top), Vector2(b, top), LINE, 1.2, true)
	draw_line(Vector2(a, base), Vector2(a, top), LINE, 1.0, true)
	draw_line(Vector2(b, base), Vector2(b, top), LINE, 1.0, true)
	for i in panels:
		var x0 := a + i * p
		if i % 2 == 0:
			draw_line(Vector2(x0, base), Vector2(x0 + p, top), LINE, 1.0, true)
		else:
			draw_line(Vector2(x0, top), Vector2(x0 + p, base), LINE, 1.0, true)


## A bolted joint: three members meeting on a gusset plate, bolts in rows.
func _joint(c: Vector2, r: float) -> void:
	var dirs := [Vector2(-1, 0), Vector2(1, 0), Vector2(0.62, -0.78)]
	for d in dirs:
		var n := Vector2(-d.y, d.x)
		var a: Vector2 = c + d * r * 0.2
		var b: Vector2 = c + d * r
		draw_line(a + n * 4.0, b + n * 4.0, LINE, 1.1, true)
		draw_line(a - n * 4.0, b - n * 4.0, LINE, 1.1, true)
		for k in 2:
			draw_circle(c + d * r * (0.42 + 0.2 * k), 1.6, LINE, false, 0.9, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, 5), c + Vector2(r * 0.55, 5),
		c + Vector2(r * 0.55, -2), c + Vector2(r * 0.15, -r * 0.62), c + Vector2(-r * 0.25, -r * 0.3)]), Color(1, 1, 1, 0.06))
	draw_polyline(PackedVector2Array([c + Vector2(-r * 0.55, 5), c + Vector2(r * 0.55, 5),
		c + Vector2(r * 0.55, -2), c + Vector2(r * 0.15, -r * 0.62), c + Vector2(-r * 0.25, -r * 0.3), c + Vector2(-r * 0.55, 5)]), LINE, 1.0, true)


## A cable-stayed bridge in `r`: one tall pylon, fans of stays to the deck.
func _cable_stayed(r: Rect2) -> void:
	var deck := r.end.y - 10.0
	var px := r.position.x + r.size.x * 0.62
	var top := r.position.y
	draw_line(Vector2(r.position.x, deck), Vector2(r.end.x, deck), LINE, 1.4, true)
	draw_line(Vector2(r.position.x, deck + 4.0), Vector2(r.end.x, deck + 4.0), Color(LINE, LINE.a * 0.6), 1.0, true)
	draw_line(Vector2(px - 4.0, r.end.y + 6.0), Vector2(px - 2.0, top), LINE, 1.5, true)
	draw_line(Vector2(px + 4.0, r.end.y + 6.0), Vector2(px + 2.0, top), LINE, 1.5, true)
	for k in range(1, 8):
		var f := float(k) / 7.0
		var ay := top + 6.0 + k * 3.0
		draw_line(Vector2(px, ay), Vector2(px - f * (px - r.position.x - 6.0), deck), Color(LINE, LINE.a * 0.8), 0.8, true)
		draw_line(Vector2(px, ay), Vector2(px + f * (r.end.x - px - 6.0), deck), Color(LINE, LINE.a * 0.8), 0.8, true)


## The section through a steel I-beam, hatched, with its name.
func _ibeam(c: Vector2, hgt: float) -> void:
	var fw := hgt * 0.8
	var ft := 6.0
	var wt := 5.0
	var pts := PackedVector2Array([
		c + Vector2(-fw / 2, -hgt / 2), c + Vector2(fw / 2, -hgt / 2), c + Vector2(fw / 2, -hgt / 2 + ft),
		c + Vector2(wt / 2, -hgt / 2 + ft), c + Vector2(wt / 2, hgt / 2 - ft), c + Vector2(fw / 2, hgt / 2 - ft),
		c + Vector2(fw / 2, hgt / 2), c + Vector2(-fw / 2, hgt / 2), c + Vector2(-fw / 2, hgt / 2 - ft),
		c + Vector2(-wt / 2, hgt / 2 - ft), c + Vector2(-wt / 2, -hgt / 2 + ft), c + Vector2(-fw / 2, -hgt / 2 + ft)])
	draw_colored_polygon(pts, Color(1, 1, 1, 0.07))
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, LINE, 1.2, true)
	draw_string(ThemeDB.fallback_font, c + Vector2(-fw / 2, hgt / 2 + 14), "SECTION B-B", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.34))


## A truss bridge seen end on: the portal frame over the road, its bracing.
func _portal(c: Vector2, wdt: float, hgt: float) -> void:
	var a := c + Vector2(-wdt / 2, hgt / 2)
	var b := c + Vector2(wdt / 2, hgt / 2)
	draw_line(a + Vector2(-8, 0), b + Vector2(8, 0), LINE, 1.4, true)
	draw_line(a, a + Vector2(4, -hgt), LINE, 1.3, true)
	draw_line(b, b + Vector2(-4, -hgt), LINE, 1.3, true)
	draw_line(a + Vector2(4, -hgt), b + Vector2(-4, -hgt), LINE, 1.3, true)
	draw_line(a + Vector2(4, -hgt), b + Vector2(-2, -hgt * 0.6), Color(LINE, LINE.a * 0.8), 0.9, true)
	draw_line(b + Vector2(-4, -hgt), a + Vector2(2, -hgt * 0.6), Color(LINE, LINE.a * 0.8), 0.9, true)
	draw_line(a + Vector2(2, -hgt * 0.6), b + Vector2(-2, -hgt * 0.6), LINE, 1.0, true)
	draw_string(ThemeDB.fallback_font, c + Vector2(-wdt / 2, hgt / 2 + 14), "SECTION C-C", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.34))


## A suspension bridge's tower: two legs, cross beams, the main cable saddle.
func _tower(base: Vector2, hgt: float) -> void:
	var top := base + Vector2(0, -hgt)
	for side in [-1.0, 1.0]:
		draw_line(base + Vector2(side * 14, 0), top + Vector2(side * 9, 0), LINE, 1.4, true)
	for f in [0.15, 0.55, 0.95]:
		var y: float = base.y - hgt * f
		var half: float = lerpf(14.0, 9.0, f)
		draw_line(Vector2(base.x - half, y), Vector2(base.x + half, y), LINE, 1.1, true)
	draw_rect(Rect2(top + Vector2(-12, -5), Vector2(24, 5)), LINE, false, 1.0)
	draw_line(top + Vector2(-12, -3), top + Vector2(-34, 18), Color(LINE, LINE.a * 0.8), 0.9, true)
	draw_line(top + Vector2(12, -3), top + Vector2(34, 18), Color(LINE, LINE.a * 0.8), 0.9, true)
	draw_line(base + Vector2(-24, 0), base + Vector2(24, 0), LINE, 1.2, true)
