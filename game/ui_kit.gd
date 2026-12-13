extends RefCounted
## Shared look for the menu screens (world select, world intro): colours,
## rounded boxes, labels with an optional bold face, drawn star icons, a
## padlock, a progress bar and the green button.

const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const GOLD := Color("FFB81C")
const GOLD_EDGE := Color("C97A00")
## Text on blueprint paper.
const PAPER_INK := Color.WHITE
const PAPER_SOFT := Color("C5D7EE")

static var bold_font: FontVariation


static func box(col: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.anti_aliasing = true
	return sb


## A star icon `px` high; `muted` draws it grey (for locked worlds).
static func star(px: int, muted := false) -> Control:
	var s := Star.new()
	s.custom_minimum_size = Vector2(px, px) * 1.1
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if muted:
		s.fill = Color("9AA39E")
		s.edge = Color("7E8782")
	return s


static func label(text: String, px: int, col: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	if bold:
		if bold_font == null:
			bold_font = FontVariation.new()
			bold_font.base_font = ThemeDB.fallback_font
			bold_font.variation_embolden = 0.7
		l.add_theme_font_override("font", bold_font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A thin progress bar with rounded ends.
class Bar extends Control:
	var value := 0.0
	var back_col := Color("C9D1CC")
	func _draw() -> void:
		var r := int(size.y / 2.0)
		var back := StyleBoxFlat.new()
		back.bg_color = back_col
		back.set_corner_radius_all(r)
		draw_style_box(back, Rect2(Vector2.ZERO, size))
		var w := maxf(size.y, size.x * clampf(value, 0.0, 1.0))
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("FFB81C")
		fill.set_corner_radius_all(r)
		draw_style_box(fill, Rect2(Vector2.ZERO, Vector2(w, size.y)))


## A padlock, drawn in `col`.
class Lock extends Control:
	var col := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var body := Rect2(Vector2(0, h * 0.45), Vector2(w, h * 0.55))
		draw_arc(Vector2(w / 2.0, h * 0.45), w * 0.3, PI, TAU, 20, col, w * 0.13, true)
		draw_line(Vector2(w * 0.2, h * 0.45), Vector2(w * 0.2, h * 0.5), col, w * 0.13, true)
		draw_line(Vector2(w * 0.8, h * 0.45), Vector2(w * 0.8, h * 0.5), col, w * 0.13, true)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(int(w * 0.14))
		draw_style_box(sb, body)
		draw_circle(body.get_center() + Vector2(0, -h * 0.03), w * 0.09, Color(0, 0, 0, 0.55), true, -1.0, true)


## A five-pointed star: bright gold with a darker edge and a small highlight.
class Star extends Control:
	var fill := Color("FFB81C")
	var edge := Color("C97A00")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, size.y * 0.04)
		var r := minf(size.x, size.y) * 0.5
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			var rr := r if k % 2 == 0 else r * 0.47
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, fill)
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, edge, maxf(1.0, r * 0.13), true)
		draw_circle(c + Vector2(-r * 0.16, -r * 0.2), r * 0.15, Color(1, 1, 1, 0.45), true, -1.0, true)


## A big green button, or a flat white text button when `primary` is false
## (for use on blueprint paper).
static func button(text: String, primary := true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52 if primary else 40)
	b.add_theme_font_size_override("font_size", 17 if primary else 15)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := box(GOOD.darkened(0.12) if st == "pressed" else (GOOD.lightened(0.06) if st == "hover" else GOOD), 12, 12, 0)
		sb.draw_center = primary and st != "focus"
		b.add_theme_stylebox_override(st, sb)
	var fc := Color.WHITE if primary else PAPER_SOFT
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fc)
	if primary:
		b.add_theme_font_override("font", _bold())
	return b


static func _bold() -> FontVariation:
	if bold_font == null:
		bold_font = FontVariation.new()
		bold_font.base_font = ThemeDB.fallback_font
		bold_font.variation_embolden = 0.7
	return bold_font


## The main call to action, as in most casual mobile games: a chunky, glossy
## button standing on a darker lip that it presses down into, with bold white
## text outlined in a dark shade of its colour. Gold by default (it stands out
## on the blue paper); "green" is the alternative.
static func chunky(text: String, colour := "gold") -> Chunky:
	var b := Chunky.new()
	b.caption = text
	if colour == "green":
		b.face = Color("43C463")
		b.lip = Color("23894A")
		b.ink = Color("135C2E")
	b.custom_minimum_size = Vector2(0, 64)
	return b


class Chunky extends Button:
	var face := Color("FFC22E")
	var lip := Color("D9860B")
	var ink := Color("8A4A00")
	var caption := ""
	var px := 23
	const LIP := 6.0
	static var _font: FontVariation
	func _init() -> void:
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		focus_mode = Control.FOCUS_NONE
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func _box(col: Color, r: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(r)
		sb.anti_aliasing = true
		return sb
	func _draw() -> void:
		var down := is_pressed() or get_draw_mode() == DRAW_PRESSED
		var h := size.y - LIP
		var drop := LIP - 1.5 if down else 0.0
		var r := 18
		if not down:
			draw_style_box(_box(Color(0.02, 0.1, 0.25, 0.3), r), Rect2(0, LIP + 3, size.x, h))
		var lip_box := _box(lip, r)
		lip_box.border_color = ink
		lip_box.set_border_width_all(2)
		draw_style_box(lip_box, Rect2(0, LIP, size.x, h))
		var body := _box(face, r)
		body.border_color = ink
		body.set_border_width_all(2)
		var rect := Rect2(0, drop, size.x, h)
		draw_style_box(body, rect)
		# Gloss on the upper part, and a thin light rim along the top.
		draw_style_box(_box(Color(1, 1, 1, 0.3), r - 6), Rect2(7, drop + 5, size.x - 14, h * 0.4))
		if _font == null:
			_font = FontVariation.new()
			_font.base_font = ThemeDB.fallback_font
			_font.variation_embolden = 0.9
		var font: Font = _font
		var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var base := Vector2((size.x - tw) / 2.0, rect.get_center().y + (font.get_ascent(px) - font.get_descent(px)) / 2.0)
		draw_string_outline(font, base + Vector2(0, 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, ink)
		draw_string_outline(font, base, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, ink)
		draw_string(font, base, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
