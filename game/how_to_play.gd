extends Control
## How to play, from the home screen: six blueprint sheets (white line on blue,
## the look kept for screens outside play), one idea each, with a drawing and
## a line or two. Swipe or tap Next; the last sheet's button goes home. "‹"
## and the phone's Back go home too.

const UI := preload("res://game/ui_kit.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const Intro := preload("res://game/world_intro.gd")

const PAGES := [
	{ref = "A", title = "Pick a bridge", draw = "pick",
		text = "Every level shows four bridges over the same gap. Pick the one you think will hold."},
	{ref = "B", title = "Three tests", draw = "tests",
		text = "Three tests then cross your bridge, each heavier than the last. Every test it carries is a star."},
	{ref = "C", title = "One of each", draw = "each",
		text = "Of the four bridges, one carries all three tests, one carries two, one carries one and one carries none. You get one pick."},
	{ref = "D", title = "Read the materials", draw = "materials",
		text = "Each world has its own four materials. A light one and a strong one take tension and compression; one takes only tension, one only compression. Look at what each bridge is made of, and where."},
	{ref = "E", title = "A run of 30 levels", draw = "run",
		text = "A world is a run of 30 levels. Reach the star target at levels 10 and 20 to go on. Each target you reach gives a free retry: four new bridges for a level."},
	{ref = "F", title = "Open new worlds", draw = "worlds",
		text = "Your best run in each world adds to your stars. More stars open new worlds."},
]

## The four kinds of material, the same in every world whatever their names:
## role, title, what it takes, its advantage.
const ROLES := [
	["light", "Light", "both", "Tension and compression"],
	["strong", "Strong", "both", "Tension and compression"],
	["pull", "Tension only", "tension", "Lightest"],
	["push", "Compression only", "compression", "Strongest"],
]
## The drawings' heights (points); the sheet shrinks them on short screens.
const HEIGHTS := {pick = 340.0, each = 340.0, run = 290.0, worlds = 340.0}

var _i := 0
var _sheet: VBoxContainer
var _count: Label
var _dots: Dots
var _next: Button
var _prev: Button
var _press := Vector2.INF


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_home()


func _ready() -> void:
	var bp := Blueprint.new()
	bp.drawings = false
	bp.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bp)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", UI.top_clear(self, 18))
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var head := UI.screen_header("How to play", _home)
	_count = UI.label("", 15, UI.PAPER_SOFT, true)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	page.add_child(head)

	_sheet = VBoxContainer.new()
	_sheet.add_theme_constant_override("separation", 14)
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.gui_input.connect(_on_swipe)
	page.add_child(_sheet)

	_dots = Dots.new()
	_dots.count = PAGES.size()
	_dots.custom_minimum_size = Vector2(0, 14)
	page.add_child(_dots)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	_prev = UI.chunky("Back", "green", "paper")
	_prev.px = 20
	_prev.custom_minimum_size = Vector2(120, 60)
	_prev.pressed.connect(func(): _show(_i - 1, -1))
	row.add_child(_prev)
	_next = UI.chunky("Next")
	_next.px = 22
	_next.custom_minimum_size = Vector2(0, 60)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_on_next)
	row.add_child(_next)
	_show(0, 0)


func _on_next() -> void:
	if _i == PAGES.size() - 1:
		_home()
	else:
		_show(_i + 1, 1)


## Sheet `i`, sliding in from the side it comes from (dir 1: from the right).
func _show(i: int, dir: int) -> void:
	if i < 0 or i >= PAGES.size():
		return
	_i = i
	for c in _sheet.get_children():
		c.queue_free()
	var p: Dictionary = PAGES[i]
	var t := Intro.SheetTitle.new()
	t.text = String(p.title).to_upper()
	t.ref = p.ref
	t.font = Intro.tech_font()
	t.custom_minimum_size = Vector2(0, 22)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(t)
	# The drawing and its words together, in the middle of the sheet.
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 26)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(body)
	var art := _drawing(p.draw)
	art.custom_minimum_size.y = maxf(art.custom_minimum_size.y, HEIGHTS.get(p.draw, 0.0))
	body.add_child(art)
	var l := UI.label(p.text, 18, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(l)
	_count.text = "%d / %d" % [i + 1, PAGES.size()]
	_dots.at = i
	_dots.queue_redraw()
	_prev.visible = i > 0
	_next.caption = "Got it" if i == PAGES.size() - 1 else "Next"
	_next.queue_redraw()
	if dir != 0:
		_sheet.modulate.a = 0.0
		_sheet.position.x += 40.0 * dir
		var tw := create_tween().set_parallel()
		tw.tween_property(_sheet, "modulate:a", 1.0, 0.18)
		tw.tween_property(_sheet, "position:x", _sheet.position.x - 40.0 * dir, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _drawing(kind: String) -> Control:
	match kind:
		"tests":
			var box := CenterContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tests := Intro.Tests.new()
			tests.font = Intro.tech_font()
			tests.custom_minimum_size = Vector2(360, 120)
			tests.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(tests)
			return box
		"materials":
			var box := CenterContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var grid := GridContainer.new()
			grid.columns = 1
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 10)
			grid.custom_minimum_size = Vector2(350, 0)
			grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(grid)
			for m in ROLES:
				var cell := Intro.MaterialCell.new()
				cell.role = m[0]
				cell.title = m[1].to_upper()
				cell.rule = m[2]
				cell.words = m[3].to_upper()
				cell.font = Intro.tech_font()
				cell.custom_minimum_size = Vector2(0, 54)
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
				grid.add_child(cell)
			return box
	var s := Sheet.new()
	s.kind = kind
	s.font = Intro.tech_font()
	return s


## A drag of 60 points sideways turns the sheet.
func _on_swipe(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
		elif _press != Vector2.INF:
			var d: Vector2 = e.position - _press
			_press = Vector2.INF
			if absf(d.x) > 60.0 and absf(d.x) > absf(d.y):
				if d.x < 0.0:
					if _i < PAGES.size() - 1:
						_show(_i + 1, 1)
				else:
					_show(_i - 1, -1)


func _home() -> void:
	get_tree().change_scene_to_file("res://game/home.tscn")


## Which sheet of how many: a row of small dots, the current one filled.
class Dots extends Control:
	var count := 1
	var at := 0
	func _draw() -> void:
		var gap := 16.0
		var x0 := size.x / 2.0 - gap * (count - 1) / 2.0
		for k in count:
			var c := Vector2(x0 + k * gap, size.y / 2.0)
			if k == at:
				draw_circle(c, 4.5, Color.WHITE, true, -1.0, true)
			else:
				draw_circle(c, 3.5, Color(1, 1, 1, 0.6), false, 1.2, true)


## The drawings that are not pieces of the world screen's sheet.
class Sheet extends Control:
	const LINE := Color(1, 1, 1, 0.9)
	const FAINT := Color(1, 1, 1, 0.5)
	const SOFT := Color("C5D7EE")
	const GOLD := Color("FFB81C")
	const GOLD_EDGE := Color("C97A00")
	const PICK := Color("7CE3A1")
	var kind := "pick"
	var font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		match kind:
			"pick": _pick()
			"each": _each()
			"run": _run()
			"worlds": _worlds()

	# --- A: four bridges, one picked -------------------------------------------

	func _pick() -> void:
		var area := _fit(Vector2(350, 360))
		var gap := 8.0
		var rh := (area.size.y - gap * 3.0) / 4.0
		var types := ["truss", "arch", "king", "suspension"]
		for k in 4:
			var r := Rect2(area.position + Vector2(0, k * (rh + gap)), Vector2(area.size.x, rh))
			Intro._sheet_frame(self, r)
			var pic := Rect2(r.position + Vector2(34, 4), Vector2(r.size.x * 0.5, r.size.y - 8))
			_gap_bridge(pic, types[k], false)
			_letter(r.position + Vector2(16, r.size.y / 2.0), "ABCD"[k])
			if k == 2:
				# The pick: a green outline and a tick.
				draw_rect(r.grow(3), PICK, false, 2.5)
				var c := Vector2(r.end.x - 54.0, r.get_center().y)
				draw_circle(c, 13, PICK, true, -1.0, true)
				draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(6, -5)]),
					Color("1F5799"), 2.8, true)

	# --- C: one of each ----------------------------------------------------------

	func _each() -> void:
		var area := _fit(Vector2(350, 360))
		var gap := 8.0
		var rh := (area.size.y - gap * 3.0) / 4.0
		var types := ["truss", "arch", "king", "suspension"]
		var stars := [2, 0, 3, 1]
		for k in 4:
			var r := Rect2(area.position + Vector2(0, k * (rh + gap)), Vector2(area.size.x, rh))
			Intro._sheet_frame(self, r)
			var pic := Rect2(r.position + Vector2(34, 4), Vector2(r.size.x * 0.5, r.size.y - 8))
			_gap_bridge(pic, types[k], stars[k] == 0)
			_letter(r.position + Vector2(16, r.size.y / 2.0), "ABCD"[k])
			var sx := r.end.x - 96.0
			for s in 3:
				_star(Vector2(sx + s * 28.0, r.get_center().y), 10.0, s < stars[k])

	# --- E: the run --------------------------------------------------------------

	func _run() -> void:
		var area := _fit(Vector2(350, 300))
		var rows := 3
		var per := 10
		var left := area.position.x + 24.0
		var right := area.end.x - 24.0
		var step := (right - left) / float(per - 1)
		var row_h := area.size.y / float(rows)
		var pts := []
		for k in rows * per:
			var row := k / per
			var j := k % per
			var x := left + (j if row % 2 == 0 else per - 1 - j) * step
			pts.append(Vector2(x, area.position.y + row_h * (row + 0.5)))
		# The line, turning at the ends of each row.
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			if a.y == b.y:
				draw_line(a, b, FAINT, 2.0, true)
			else:
				var side := 1.0 if a.x > area.get_center().x else -1.0
				var mid := Vector2(a.x + side * 14.0, (a.y + b.y) / 2.0)
				_arc(a, mid, b, side)
		for k in pts.size():
			var p: Vector2 = pts[k]
			if k == 9 or k == 19:
				# A checkpoint: its star target in a ring.
				draw_circle(p, 13, Color("1F5799"), true, -1.0, true)
				draw_circle(p, 13, LINE, false, 2.0, true)
				_star(p, 7.5, true)
				# Its target above it: stars needed by then.
				var target := "16" if k == 9 else "34"
				var tw := font.get_string_size(target, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				draw_string(font, p + Vector2(-tw / 2.0, -20), target, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			elif k == 29:
				_cup(p)
			else:
				draw_circle(p, 4.5, Color("1F5799"), true, -1.0, true)
				draw_circle(p, 4.5, LINE, false, 1.5, true)
				if k < 6:
					_star(p + Vector2(0, -13), 4.5, true)
		draw_string(font, pts[0] + Vector2(-6, 20), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, SOFT)
		draw_string(font, pts[29] + Vector2(-10, 24), "30", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, SOFT)

	func _arc(a: Vector2, mid: Vector2, b: Vector2, side: float) -> void:
		var r := (b.y - a.y) / 2.0
		var c := Vector2(a.x, (a.y + b.y) / 2.0)
		var prev := a
		for s in range(1, 13):
			var t := -PI / 2.0 + PI * s / 12.0
			var q := c + Vector2(side * cos(t) * minf(r, 20.0), sin(t) * r)
			draw_line(prev, q, FAINT, 2.0, true)
			prev = q

	func _cup(p: Vector2) -> void:
		var cup := PackedVector2Array([p + Vector2(-8, -9), p + Vector2(8, -9), p + Vector2(6, 1), p + Vector2(0, 4), p + Vector2(-6, 1)])
		draw_colored_polygon(cup, GOLD)
		draw_line(p + Vector2(0, 4), p + Vector2(0, 9), GOLD, 2.0)
		draw_line(p + Vector2(-5, 10), p + Vector2(5, 10), GOLD, 2.5)

	# --- F: worlds -----------------------------------------------------------------

	func _worlds() -> void:
		var area := _fit(Vector2(340, 360))
		var gap := 10.0
		var cw := (area.size.x - gap) / 2.0
		var ch := (area.size.y - gap * 2.0) / 3.0
		var need := [0, 50, 108, 172, 242, 316]
		for k in 6:
			var r := Rect2(area.position + Vector2((k % 2) * (cw + gap), (k / 2) * (ch + gap)), Vector2(cw, ch))
			Intro._sheet_frame(self, r)
			if k == 0:
				_gap_bridge(Rect2(r.position + Vector2(8, 4), Vector2(r.size.x - 16, r.size.y - 24)), "truss", false)
				_star(r.position + Vector2(14, r.size.y - 11), 6.0, true)
				draw_string(font, r.position + Vector2(24, r.size.y - 6), "45 OF 90", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
			else:
				_lock(r.get_center() + Vector2(0, -6))
				var label := "OPENS AT %d" % need[k]
				var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				draw_string(font, Vector2(r.get_center().x - tw / 2.0 + 7, r.end.y - 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, SOFT)
				_star(Vector2(r.get_center().x - tw / 2.0 - 4, r.end.y - 10), 5.0, false)

	func _lock(c: Vector2) -> void:
		draw_arc(c + Vector2(0, -6), 7, PI, TAU, 16, LINE, 2.0, true)
		draw_line(c + Vector2(-7, -6), c + Vector2(-7, -1), LINE, 2.0)
		draw_line(c + Vector2(7, -6), c + Vector2(7, -1), LINE, 2.0)
		var body := Rect2(c + Vector2(-10, -1), Vector2(20, 15))
		draw_rect(body, Color(1, 1, 1, 0.15))
		draw_rect(body, LINE, false, 1.5)
		draw_circle(c + Vector2(0, 6), 2.0, LINE)

	# --- Pieces ---------------------------------------------------------------------

	## The drawing's box: `want` scaled down to fit, centred.
	func _fit(want: Vector2) -> Rect2:
		var k := minf(1.0, minf(size.x / want.x, size.y / want.y))
		var s := want * k
		return Rect2((size - s) / 2.0, s)

	func _letter(c: Vector2, l: String) -> void:
		draw_circle(c, 10, Color("1F5799"), true, -1.0, true)
		draw_circle(c, 10, LINE, false, 1.5, true)
		var w := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, c + Vector2(-w / 2.0, 4.5), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	func _star(c: Vector2, r: float, full: bool) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		var loop := pts.duplicate()
		loop.append(pts[0])
		if full:
			draw_colored_polygon(pts, GOLD)
			draw_polyline(loop, GOLD_EDGE, 1.2, true)
		else:
			draw_polyline(loop, Color(1, 1, 1, 0.55), 1.2, true)

	## A gap between two hatched banks with a bridge of `type` over it, in
	## white line; `broken`: its deck snapped and fallen in the middle.
	func _gap_bridge(r: Rect2, type: String, broken: bool) -> void:
		var bank_w := r.size.x * 0.16
		var deck := r.position.y + r.size.y * 0.5
		var bottom := r.end.y - 2.0
		var a := Vector2(r.position.x + bank_w, deck)
		var b := Vector2(r.end.x - bank_w, deck)
		for side in 2:
			var x0 := r.position.x if side == 0 else b.x
			var bank := Rect2(x0, deck, bank_w, bottom - deck)
			draw_line(Vector2(x0, deck), Vector2(x0 + bank_w, deck), LINE, 1.5)
			var edge_x := bank.end.x if side == 0 else bank.position.x
			draw_line(Vector2(edge_x, deck), Vector2(edge_x, bottom), LINE, 1.5)
			var hx := bank.position.x
			while hx < bank.end.x:
				draw_line(Vector2(hx, minf(bottom, deck + 8.0)), Vector2(minf(hx + 8.0, bank.end.x), deck + 0.5), Color(1, 1, 1, 0.35), 1.0)
				hx += 6.0
		# Water.
		var wy := deck + (bottom - deck) * 0.65
		var x := a.x + 4.0
		while x < b.x - 10.0:
			draw_line(Vector2(x, wy), Vector2(x + 8.0, wy), Color(1, 1, 1, 0.4), 1.0)
			x += 14.0
		var span := b.x - a.x
		var h := minf(r.size.y * 0.42, span * 0.32)
		if broken:
			# The deck in two pieces hanging into the gap.
			var m := a.lerp(b, 0.5)
			draw_line(a, m + Vector2(-4, h * 0.9), LINE, 2.2, true)
			draw_line(b, m + Vector2(6, h * 1.0), LINE, 2.2, true)
			for k in 3:
				var p := m + Vector2(-10 + k * 9, h * 1.15 + (k % 2) * 4)
				draw_rect(Rect2(p, Vector2(5, 3)), FAINT, false, 1.0)
			return
		draw_line(a, b, LINE, 2.2, true)
		match type:
			"truss":
				var n := 4
				var p := span / n
				var top := deck - h * 0.8
				draw_line(Vector2(a.x + p / 2.0, top), Vector2(b.x - p / 2.0, top), LINE, 1.4, true)
				for i in n:
					var b0 := Vector2(a.x + i * p, deck)
					var t := Vector2(a.x + (i + 0.5) * p, top)
					draw_line(b0, t, LINE, 1.2, true)
					draw_line(t, b0 + Vector2(p, 0), LINE, 1.2, true)
			"arch":
				var prev := Vector2(a.x, deck + h * 0.75)
				for k in range(1, 17):
					var f := float(k) / 16.0
					var q := Vector2(lerpf(a.x, b.x, f), deck + h * 0.75 - sin(f * PI) * h * 0.7)
					draw_line(prev, q, LINE, 1.6, true)
					if k % 3 == 0 and k < 16:
						draw_line(q, Vector2(q.x, deck), FAINT, 1.0, true)
					prev = q
			"king":
				var apex := Vector2((a.x + b.x) / 2.0, deck - h * 0.75)
				draw_line(a, apex, LINE, 1.6, true)
				draw_line(b, apex, LINE, 1.6, true)
				draw_line(apex, Vector2(apex.x, deck), LINE, 1.2, true)
			"suspension":
				var top := deck - h
				for t in [a, b]:
					draw_line(t + Vector2(0, 4), Vector2(t.x, top), LINE, 1.6, true)
				var prev := Vector2(a.x, top)
				for k in range(1, 13):
					var f := float(k) / 12.0
					var q := Vector2(lerpf(a.x, b.x, f), top + sin(f * PI) * h * 0.85)
					draw_line(prev, q, LINE, 1.0, true)
					if k < 12:
						draw_line(q, Vector2(q.x, deck), FAINT, 0.8, true)
					prev = q
