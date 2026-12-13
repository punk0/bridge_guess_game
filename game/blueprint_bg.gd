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
	draw_string(font, r.position + Vector2(6, 40), "WORLDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
	draw_string(font, r.position + Vector2(r.size.x * 0.55 + 6, 40), "1 : 200", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
