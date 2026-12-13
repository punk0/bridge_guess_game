extends RefCounted
## Shared pieces of the world select mockups: the made-up progress they show,
## the header with the total, the open run banner, and small drawn widgets.

const Worlds := preload("res://game/worlds.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const GOLD := Color("E8A92B")

## Made-up progress for the mockups: worlds 1 and 2 played, world 3 just
## unlocked (108), a run open in world 2.
const BEST := [71, 41, 0, 0, 0, 0, 0, 0]
const OPEN_RUN := {world = 1, level = 14, stars = 27}


static func total() -> int:
	var n := 0
	for b in BEST:
		n += b
	return n


static func unlocked(i: int) -> bool:
	return total() >= Worlds.LIST[i].unlock


## The first locked world, or -1 when every world is open.
static func next_locked() -> int:
	for i in Worlds.LIST.size():
		if not unlocked(i):
			return i
	return -1


## Title, the total, and how far the next world is.
static func header() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	box.add_child(top)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	titles.add_child(label("Worlds", 30, INK))
	titles.add_child(label("Your best run in each world", 14, SOFT))
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", box_style(INK, 18, 14, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 6)
	pill.add_child(pill_row)
	pill_row.add_child(label("★", 20, GOLD))
	pill_row.add_child(label(str(total()), 20, Color.WHITE))
	top.add_child(pill)

	var nx := next_locked()
	if nx >= 0:
		var w: Dictionary = Worlds.LIST[nx]
		var prev: int = Worlds.LIST[nx - 1].unlock
		var bar := Bar.new()
		bar.value = float(total() - prev) / float(w.unlock - prev)
		bar.custom_minimum_size = Vector2(0, 6)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var t := label("%d more ★ to open %s" % [w.unlock - total(), w.name], 13, SOFT)
		row.add_child(t)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		box.add_child(row)
	return box


## The one open run, with a Continue button.
static func run_banner() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(Color.WHITE, 14, 14, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(label("Run in progress", 13, SOFT))
	var w: Dictionary = Worlds.LIST[OPEN_RUN.world]
	text.add_child(label("%s · Level %d · ★ %d" % [w.name, OPEN_RUN.level, OPEN_RUN.stars], 16, INK))
	var b := Button.new()
	b.text = "Continue"
	b.custom_minimum_size = Vector2(112, 44)
	b.add_theme_font_size_override("font_size", 16)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := box_style(GOOD, 12, 0, 0)
		sb.draw_center = st != "focus"
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	row.add_child(b)
	return p


static func box_style(col: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.anti_aliasing = true
	return sb


## A rounded panel that masks its children to its shape.
static func mask(radius: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box_style(Color.WHITE, radius, 0, 0))
	p.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(text: String, px: int, col: Color, shadow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 3)
	return l


## A thin progress bar.
class Bar extends Control:
	var value := 0.0
	func _draw() -> void:
		var r := size.y / 2.0
		draw_rect(Rect2(Vector2.ZERO, size), Color("C9D1CC"))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(value, 0.0, 1.0), size.y)), GOLD)
		draw_circle(Vector2(r, r), r, GOLD, true, -1.0, true)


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


## A gradient from clear at the top to dark at the bottom, behind text that
## sits on a picture.
class Shade extends Control:
	var strength := 0.62
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var clear := Color(0.05, 0.07, 0.09, 0.0)
		var dark := Color(0.05, 0.07, 0.09, strength)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.35), Vector2(size.x, size.y * 0.35),
			Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([clear, clear, dark, dark]))
