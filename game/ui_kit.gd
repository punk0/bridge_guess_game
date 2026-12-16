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


## Three stars won: they pop in one after another, then glow, breathing three
## times and staying a little lit.
static func celebrate(stars: Array) -> void:
	for i in stars.size():
		var s: Star = stars[i]
		s.pop = 0.0
		var t := s.create_tween()
		t.tween_interval(0.15 + 0.17 * i)
		t.tween_property(s, "pop", 1.35, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(s, "glow", 1.0, 0.16)
		t.tween_property(s, "pop", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(0.17 * (stars.size() - 1 - i))
		for k in 3:
			t.tween_property(s, "glow", 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(s, "glow", 0.9 if k < 2 else 0.45, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
	## For celebrate(): the size it is drawn at (1 its own) and the light
	## behind it (0 none).
	var pop := 1.0:
		set(v):
			pop = v
			queue_redraw()
	var glow := 0.0:
		set(v):
			glow = v
			queue_redraw()
	static var _light: GradientTexture2D
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, size.y * 0.04)
		var r := minf(size.x, size.y) * 0.5 * pop
		if r <= 0.1:
			return
		if glow > 0.0:
			if _light == null:
				var g := Gradient.new()
				g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
				g.colors = PackedColorArray([Color("FFD75E"), Color("FFC22E", 0.5), Color("FFB81C", 0.0)])
				_light = GradientTexture2D.new()
				_light.gradient = g
				_light.fill = GradientTexture2D.FILL_RADIAL
				_light.fill_from = Vector2(0.5, 0.5)
				_light.fill_to = Vector2(1.0, 0.5)
			var l := r * (1.7 + 0.4 * glow)
			draw_texture_rect(_light, Rect2(c - Vector2(l, l), Vector2(l, l) * 2.0), false, Color(1, 1, 1, glow))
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


## A star as text would be a font fallback search each time a label is made
## (the game's font has no star: 8 ms a label on a desktop, far more on a
## phone). This draws it: `full` filled, else an outline, in `colour`.


## The yellow "AD" tag, on Try again when a retry costs an ad.
static func ad_tag_size(px: int) -> Vector2:
	return Vector2(_bold().get_string_size("AD", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * 0.7, px * 1.35)


## Draws the tag centred on `centre` in `on`'s drawing.
class AdTag:
	static func draw_on(on: CanvasItem, centre: Vector2, px: int) -> void:
		var font: Font = load("res://game/ui_kit.gd")._bold()
		var tw := font.get_string_size("AD", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var sz := Vector2(tw + px * 0.7, px * 1.35)
		var tag := Rect2(centre - sz / 2.0, sz)
		var box := StyleBoxFlat.new()
		box.bg_color = Color("FFB81C")
		box.set_corner_radius_all(int(sz.y / 2.0))
		box.border_color = Color.WHITE
		box.set_border_width_all(1)
		box.anti_aliasing = true
		on.draw_style_box(box, tag)
		on.draw_string(font, Vector2(centre.x - tw / 2.0, centre.y + (font.get_ascent(px) - font.get_descent(px)) / 2.0),
			"AD", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("2A2F36"))


## A green tick: a target reached.
static func tick(px: int, colour: Color) -> Tick:
	var t := Tick.new()
	t.colour = colour
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


class Tick extends Control:
	var colour := Color.WHITE
	func _draw() -> void:
		var r := minf(size.x, size.y) / 2.0
		var c := size / 2.0
		draw_circle(c, r, colour, true, -1.0, true)
		draw_polyline(PackedVector2Array([c + Vector2(-0.45, 0.03) * r, c + Vector2(-0.12, 0.36) * r,
			c + Vector2(0.48, -0.32) * r]), Color.WHITE, r * 0.27, true)


static func star_mark(px: int, full: bool, colour: Color) -> StarMark:
	var s := StarMark.new()
	s.custom_minimum_size = Vector2(px, px)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.full = full
	s.colour = colour
	return s


class StarMark extends Control:
	var full := true:
		set(v):
			if v != full:
				full = v
				queue_redraw()
	var colour := Color("FFB81C"):
		set(v):
			if v != colour:
				colour = v
				queue_redraw()
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		# The proportions of the font's star: a little below centre.
		var c := size / 2.0 + Vector2(0, size.y * 0.02)
		var r := minf(size.x, size.y) * 0.46
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.42))
		pts.append(pts[0])
		if full:
			draw_colored_polygon(pts, colour)
			draw_polyline(pts, colour, maxf(1.0, r * 0.12), true)
		else:
			# Thin and light, like the font's outline star.
			draw_polyline(pts, Color(colour, colour.a * 0.75), maxf(0.75, r * 0.075), true)


## A big green button, or a flat white text button when `primary` is false
## (for use on blueprint paper).
static func button(text: String, primary := true, into: Button = null) -> Button:
	var b := into if into else Button.new()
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
## text outlined in a dark shade of its colour. Green by default; "gold" is
## the alternative.
## Looks: "game" (glossy, outlined text, deep lip), "soft" (flat face on a
## thin darker edge, plain text, as in Duolingo), "paper" (white, like the
## cards on the page, green text) and "flat" (one flat colour with a soft
## shadow, like the cards).
static var default_look := "flat"
## The green of the game's buttons (the "flat" look), also for what goes with
## them, such as the run's chip on its world card.
const BUTTON_GREEN := Color("2E9E5B")


static func chunky(text: String, colour := "green", look := "") -> Chunky:
	var b := Chunky.new()
	b.caption = text
	b.look = look if look != "" else default_look
	if colour != "gold":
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
	var look := "game"
	var px := 23
	## A smaller second line under the caption ("flat" look only).
	var sub := ""
	## The yellow "AD" chip after the caption: what it does costs an ad.
	var ad := false:
		set(v):
			if v != ad:
				ad = v
				queue_redraw()
	const LIP := 6.0
	static var _font: FontVariation
	func _init() -> void:
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		focus_mode = Control.FOCUS_NONE
		# Its own drawing shows the words: the Button's text (if set, it takes
		# the place of `caption`) is kept invisible.
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"font_disabled_color", "font_hover_pressed_color"]:
			add_theme_color_override(c, Color(0, 0, 0, 0))
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
	func _box(col: Color, r: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(r)
		sb.anti_aliasing = true
		return sb
	func _font_bold() -> Font:
		if _font == null:
			_font = FontVariation.new()
			_font.base_font = ThemeDB.fallback_font
			_font.variation_embolden = 0.9
		return _font
	func _text(rect: Rect2, col: Color, size_px: int) -> void:
		var font := _font_bold()
		var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var chip_w := 0.0
		if ad:
			chip_w = load("res://game/ui_kit.gd").ad_tag_size(11).x + 7.0
			AdTag.draw_on(self, Vector2((size.x + tw + 7.0) / 2.0, rect.get_center().y), 11)
		var base := Vector2((size.x - tw - chip_w) / 2.0, rect.get_center().y + (font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0)
		draw_string(font, base, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
	func _draw() -> void:
		if text != "":
			caption = text
		# Faded while it cannot be pressed (setting `disabled` redraws it).
		var alpha := 0.45 if disabled else 1.0
		if modulate.a != alpha:
			modulate.a = alpha
		var down := is_pressed() or get_draw_mode() == DRAW_PRESSED
		var calm_px := mini(px, 20)
		if look == "paper":
			# White, drawn like the "flat" green button: a flat face on a soft
			# shadow, a little darker and lower while pressed.
			var rp := Rect2(0, 4, size.x, size.y - 10)
			if down:
				rp.position.y += 2
			else:
				var shp := _box(Color(0.02, 0.08, 0.2, 0.0), 14)
				shp.shadow_color = Color(0.02, 0.08, 0.2, 0.3)
				shp.shadow_size = 8
				shp.shadow_offset = Vector2(0, 3)
				draw_style_box(shp, rp)
			draw_style_box(_box(Color("E6EDF5") if down else Color.WHITE, 14), rp)
			_text(rp, Color("2E7D4F"), calm_px)
			return
		if look == "soft":
			# A flat face on a thin darker edge that it presses into.
			var edge := 4.0
			var hh := size.y - edge - 4.0
			var top := 4.0 + (edge - 1.0 if down else 0.0)
			var face_c := Color("3DAE63") if look == "soft" else Color.WHITE
			var edge_c := Color("2A8049") if look == "soft" else Color("A9C1E0")
			draw_style_box(_box(edge_c, 14), Rect2(0, 4.0 + edge, size.x, hh))
			draw_style_box(_box(face_c, 14), Rect2(0, top, size.x, hh))
			_text(Rect2(0, top, size.x, hh), Color.WHITE if look == "soft" else Color("2E7D4F"), calm_px)
			return
		if look == "flat":
			var r2 := Rect2(0, 4, size.x, size.y - 10)
			if down:
				r2.position.y += 2
			else:
				var sh := _box(Color(0.02, 0.08, 0.2, 0.0), 14)
				sh.shadow_color = Color(0.02, 0.08, 0.2, 0.3)
				sh.shadow_size = 8
				sh.shadow_offset = Vector2(0, 3)
				draw_style_box(sh, r2)
			draw_style_box(_box(BUTTON_GREEN.darkened(0.08) if down else BUTTON_GREEN, 14), r2)
			if sub == "":
				_text(r2, Color.WHITE, calm_px)
				return
			var cap_px := px
			var sub_px := maxi(12, int(px * 0.6))
			var f := _font_bold()
			var both := f.get_height(cap_px) + f.get_height(sub_px) - 4.0
			var top_y := r2.get_center().y - both / 2.0
			_text(Rect2(0, top_y, size.x, f.get_height(cap_px)), Color.WHITE, cap_px)
			var sw := ThemeDB.fallback_font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px).x
			draw_string(ThemeDB.fallback_font, Vector2((size.x - sw) / 2.0, top_y + f.get_height(cap_px) - 4.0 + ThemeDB.fallback_font.get_ascent(sub_px)),
				sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px, Color(1, 1, 1, 0.85))
			return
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


## A short message near the bottom of `on` that fades after two seconds.
static func toast(on: Control, text: String) -> void:
	var t: PanelContainer = on.get_node_or_null("Toast")
	if t == null:
		t = PanelContainer.new()
		t.name = "Toast"
		t.add_theme_stylebox_override("panel", box(INK, 16, 16, 10))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.z_index = 10
		t.add_child(label("", 15, Color.WHITE))
		on.add_child(t)
	(t.get_child(0) as Label).text = text
	t.modulate.a = 0.0
	t.reset_size()
	t.position = Vector2((on.size.x - t.size.x) / 2.0, on.size.y - t.size.y - 28.0)
	if t.has_meta("tween"):
		(t.get_meta("tween") as Tween).kill()
	var tw := t.create_tween()
	t.set_meta("tween", tw)
	tw.tween_property(t, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.8)
	tw.tween_property(t, "modulate:a", 0.0, 0.3)


## A screen's top row for the menu's inner screens: "‹" and a title.
static func screen_header(title: String, on_back: Callable) -> HBoxContainer:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(back_button(on_back))
	var l := label(title, 30, PAPER_INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	return top


## The Music and Sounds switches, side by side, for a screen's top row.
static func audio_switches() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(AudioSwitch.new("music"))
	row.add_child(AudioSwitch.new("sound"))
	return row


## Music or sounds on or off: a dark round button like the star pill, with a
## note (music) or a speaker (sounds); waves when on, a slash or cross when off.
## Saved with the progress.
class AudioSwitch extends Button:
	const D := 36.0
	const _Progress := preload("res://game/progress.gd")
	const _Sfx := preload("res://game/sfx.gd")
	var kind := "sound"

	func _init(k: String) -> void:
		kind = k
		custom_minimum_size = Vector2(D, D)
		flat = true
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Music" if kind == "music" else "Sounds"
		set_meta("quiet", true)
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		pressed.connect(_toggle)

	func _on() -> bool:
		return _Progress.music if kind == "music" else _Progress.sound

	func _toggle() -> void:
		if kind == "music":
			_Progress.music = not _Progress.music
			_Progress.save()
			_Sfx.music_changed()
		else:
			_Progress.sound = not _Progress.sound
			_Progress.save()
			_Sfx.sound_changed()
		if _Progress.sound:
			_Sfx.play("tap")
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var on := _on()
		draw_circle(c, D / 2.0, INK if on else INK.lerp(Color.WHITE, 0.25))
		var w := Color.WHITE if on else Color(1, 1, 1, 0.75)
		if kind == "music":
			# Two beamed eighth notes.
			var h1 := Vector2(c.x - 5.5, c.y + 6.5)
			var h2 := Vector2(c.x + 5.0, c.y + 4.5)
			for h in [h1, h2]:
				draw_set_transform(h, -0.35, Vector2(1.25, 0.9))
				draw_circle(Vector2.ZERO, 3.2, w)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var s1 := h1 + Vector2(3.4, -1.0)
			var s2 := h2 + Vector2(3.4, -1.0)
			draw_line(s1, s1 + Vector2(0, -12.5), w, 2.0, true)
			draw_line(s2, s2 + Vector2(0, -12.5), w, 2.0, true)
			draw_colored_polygon(PackedVector2Array([s1 + Vector2(-1, -12.5), s2 + Vector2(1, -14.5),
				s2 + Vector2(1, -10.5), s1 + Vector2(-1, -8.5)]), w)
			if not on:
				draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), INK.lerp(Color.WHITE, 0.25), 5.0, true)
				draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), w, 2.2, true)
			return
		var x := c.x - (4.0 if on else 3.0)
		# The speaker: a small box and its cone.
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 7, c.y - 3.5), Vector2(x - 3, c.y - 3.5), Vector2(x + 2, c.y - 8),
			Vector2(x + 2, c.y + 8), Vector2(x - 3, c.y + 3.5), Vector2(x - 7, c.y + 3.5)]), w)
		if on:
			for r in [5.5, 10.0]:
				draw_arc(Vector2(x + 2, c.y), r, -0.9, 0.9, 12, w, 2.0, true)
		else:
			var o := Vector2(x + 9, c.y)
			draw_line(o + Vector2(-3.5, -3.5), o + Vector2(3.5, 3.5), w, 2.2, true)
			draw_line(o + Vector2(-3.5, 3.5), o + Vector2(3.5, -3.5), w, 2.2, true)


static var _fonts_warm := false

## The characters the game's text uses that its font lacks (★ ✓ ‹ …) are found
## in the phone's own fonts, and the first search takes ~0.4 s on a Pixel 5.
## Done once, while the game is starting, not on the first screen to show a ★.
static func warm_fonts() -> void:
	if _fonts_warm:
		return
	_fonts_warm = true
	var line := TextLine.new()
	line.add_string("★ · ‹ › – ✓ ✗ … ±", ThemeDB.fallback_font, 16)
	line.get_size()


## How far the top row may reach up into the box Android gives for a camera
## hole. The box reaches down to the status bar's height, below the hole itself
## (Pixel 5: hole to 117 px, box to 136 px), and the row's own inner space
## (above a title's letters, inside a button) keeps what is drawn clear of it.
const HOLE_GAP := -10

## The top margin for a screen: `base`, or more where the phone's camera hole
## (or notch) would cover the top row: down to just under the hole, plus a
## small gap. Only the hole: the status bar is hidden (immersive mode), so the
## rest of the strip Android keeps "safe" is free. In screen units.
static func top_clear(node: Node, base: int) -> int:
	var scale := node.get_viewport().get_final_transform().get_scale().y
	var bottom := 0.0
	for r: Rect2 in DisplayServer.get_display_cutouts():
		# One at the top edge (not a corner of a landscape screen's side).
		if r.position.y < r.size.y:
			bottom = maxf(bottom, r.end.y)
	if bottom <= 0.0:
		return base
	return maxi(base, ceili(bottom / maxf(scale, 0.01)) + HOLE_GAP)


## The camera hole (or notch) at the top of the screen, in screen units:
## {side = "left", "right" or "center", left, right, bottom}, or {} if none.
## (Android's box for it reaches out to the screen's edge on a corner hole,
## and down to the status bar's height.)
static func top_hole(node: Node) -> Dictionary:
	var scale := node.get_viewport().get_final_transform().get_scale().y
	var w := float(DisplayServer.screen_get_size().x)
	for r: Rect2 in DisplayServer.get_display_cutouts():
		if r.position.y >= r.size.y or w <= 0.0:
			continue
		var mid := r.get_center().x / w
		var side := "left" if mid < 0.33 else ("right" if mid > 0.67 else "center")
		var k := 1.0 / maxf(scale, 0.01)
		return {side = side, left = r.position.x * k, right = r.end.x * k, bottom = r.end.y * k}
	return {}


## The "‹" back button at the top left of a screen. It answers taps a little
## around it too (BackButton), so it is easy to hit without moving anything.
static func back_button(on_press: Callable) -> Button:
	var b: Button = button("‹", false, BackButton.new())
	b.add_theme_font_size_override("font_size", 30)
	b.custom_minimum_size = Vector2(28, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	return b


class BackButton extends Button:
	## How far past its edges a tap still counts: left, up, right, down.
	const REACH := [12.0, 10.0, 24.0, 10.0]
	func _has_point(p: Vector2) -> bool:
		return Rect2(-REACH[0], -REACH[1], size.x + REACH[0] + REACH[2],
			size.y + REACH[1] + REACH[3]).has_point(p)



## A road stop sign, drawn: a red octagon with a white rim and STOP on it.
class StopSign extends Control:
	const RED := Color("D3302F")
	static var _font: FontVariation

	func _init(px := 18.0) -> void:
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		for q in [[1.08, Color.WHITE], [0.99, RED], [0.88, Color.WHITE], [0.81, RED]]:
			var pts := PackedVector2Array()
			for k in 8:
				pts.append(c + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * r * float(q[0]))
			draw_colored_polygon(pts, q[1])
			pts.append(pts[0])
			draw_polyline(pts, q[1], 0.5, true)
		# The word drawn large and scaled down, so it is as sharp as the screen allows.
		if _font == null:
			_font = FontVariation.new()
			_font.base_font = ThemeDB.fallback_font
			_font.variation_embolden = 0.8
		var font := _font
		var px := 32
		var tw := font.get_string_size("STOP", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var k := r * 1.36 / tw
		draw_set_transform(c, 0.0, Vector2(k, k * 1.25))
		draw_string(font, Vector2(-tw / 2.0, (font.get_ascent(px) - font.get_descent(px)) / 2.0 - 1.0), "STOP", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
