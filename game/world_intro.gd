extends Control
## The world intro, opened from world select. On blueprint paper, top to
## bottom: back and the world's best run; a large still of the world's 3D set
## with its name; the run as a track of 30 levels with the two checkpoint
## flags; the four materials as cards with their push and pull rule; the
## vehicles; and the run buttons (Continue and New run, or Start run).
## On later visits the materials and vehicles fold into one row that opens on
## tap, so the picture, the track and the button fit without scrolling.
##
## Args (for screenshots and tests): track=3,2,3,... sets the stars of the
## levels played so far (an open run), full / compact force the materials
## view, other=2,12 says another world (number, stars) holds the open run,
## confirm presses the second button (New run) to show its confirmation.

const Worlds := preload("res://game/worlds.gd")
const Progress := preload("res://game/progress.gd")
const Pictures := preload("res://game/world_pictures.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const Sample := preload("res://game/material_sample.gd")
const VehicleIcon := preload("res://game/vehicle_icon.gd")
const UI := preload("res://game/ui_kit.gd")

const HERO_H := 150.0
const HERO_DISTANCE := 7.8

const BLURB := {
	hills = "Farmland, rivers and gorges: ten crossings, three times each.",
}

## What each material does, in the words a player needs (values in
## sim/bridge_sim.gd: steel is about 2.5 times as strong as timber and twice as
## heavy; cable is the lightest; stone is the strongest when pushed and the
## heaviest). [role, name, rule, words]
const MATERIALS := {
	hills = [
		["light", "Timber", "both", "Light"],
		["strong", "Steel", "both", "Strong, heavy"],
		["pull", "Cable", "pull", "Very light"],
		["push", "Stone", "push", "Strongest, heaviest"],
	],
}
const RULE_WORDS := {both = "Pull and push", pull = "Pull only", push = "Push only"}
const VEHICLES := {hills = ["car", "van", "truck"]}

## Worlds whose intro the player has seen this session (folds the materials).
static var _visited := {}

var _studio: Control
var _hero_rect: TextureRect
var _materials_box: VBoxContainer
var _force := ""
var _other := {}
var _confirm: Control


func _ready() -> void:
	_read_args()
	var w: Dictionary = Worlds.LIST[Progress.world]
	var bg := Blueprint.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_studio = Control.new()
	_studio.visible = false
	add_child(_studio)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 10 + _safe_top())
	margin.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 9)
	margin.add_child(page)

	page.add_child(_top_row())
	page.add_child(_hero(w))
	page.add_child(_track_card(w))
	_materials_box = VBoxContainer.new()
	_materials_box.add_theme_constant_override("separation", 10)
	page.add_child(_materials_box)
	var folded := _visited.has(w.key)
	if _force != "":
		folded = _force == "compact"
	if folded:
		_materials_box.add_child(_folded_row(w))
	else:
		_fill_materials(w)
	_visited[w.key] = true

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(fill)
	var buttons := _buttons(w)
	page.add_child(buttons)
	_render_hero.call_deferred(w)
	if "confirm" in OS.get_cmdline_user_args() and buttons.get_child_count() > 1:
		(buttons.get_child(1) as Button).pressed.emit()


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("track="):
			Progress.best.clear()
			var parts := a.substr(6).split(",")
			for i in parts.size():
				Progress.best[i] = int(parts[i])
			Progress.level = parts.size()
		elif a == "full" or a == "compact":
			_force = a
		elif a.begins_with("other="):
			var p := a.substr(6).split(",")
			_other = {world = int(p[0]) - 1, stars = int(p[1])}


func _safe_top() -> int:
	var safe := DisplayServer.get_display_safe_area()
	var scale := get_viewport().get_final_transform().get_scale().y
	return int(maxf(0.0, float(safe.position.y)) / maxf(scale, 0.01))


# --- Top: back, best run, picture -------------------------------------------------

func _top_row() -> HBoxContainer:
	var top := HBoxContainer.new()
	var back := UI.button("‹  Worlds", false)
	back.custom_minimum_size = Vector2(0, 36)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://game/world_select.tscn"))
	top.add_child(back)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(UI.INK, 16, 12, 4))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	pill.add_child(row)
	var best := Progress.world_best(Progress.world)
	if best == 0:
		row.add_child(UI.label("Not played yet", 14, UI.PAPER_SOFT))
	else:
		row.add_child(UI.label("Best run", 14, UI.PAPER_SOFT))
		row.add_child(UI.star(16))
		row.add_child(UI.label(str(best), 16, Color.WHITE, true))
		row.add_child(UI.label("of %d" % Worlds.STARS_PER_WORLD, 13, UI.PAPER_SOFT))
	top.add_child(pill)
	return top


func _hero(w: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var hero := Panel.new()
	hero.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 16, 0, 0))
	hero.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	hero.custom_minimum_size = Vector2(0, HERO_H)
	col.add_child(hero)
	var style := Pictures.style(w.key, HERO_DISTANCE)
	var under := ColorRect.new()
	under.color = style.get("bg", Color("2466B0"))
	hero.add_child(under)
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_rect = TextureRect.new()
	_hero_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_rect.material = preload("res://game/world_art.gd").pop_material()
	_hero_rect.texture = Pictures.cached("hero:" + w.key)
	hero.add_child(_hero_rect)
	_hero_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := Shade.new()
	hero.add_child(shade)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pad := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_bottom", 10)
	hero.add_child(pad)
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_END
	names.add_theme_constant_override("separation", -4)
	pad.add_child(names)
	names.add_child(_shadowed(UI.label("WORLD %d" % (Progress.world + 1), 13, Color(1, 1, 1, 0.85), true)))
	names.add_child(_shadowed(UI.label(w.name, 30, Color.WHITE, true)))
	if BLURB.has(w.key):
		var blurb := UI.label(BLURB[w.key], 14, UI.PAPER_SOFT)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(blurb)
	return col


func _render_hero(w: Dictionary) -> void:
	var style := Pictures.style(w.key, HERO_DISTANCE)
	if style.is_empty():
		var art := preload("res://game/world_art.gd").new()
		art.world = w.key
		_hero_rect.add_child(art)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		return
	await get_tree().process_frame
	var px := Vector2i((_hero_rect.size * get_viewport().get_final_transform().get_scale()).round())
	var old: ImageTexture = Pictures.cached("hero:" + w.key)
	var tex: ImageTexture = await Pictures.render(_studio, "hero:" + w.key, style, px.max(Vector2i(2, 2)))
	if tex == null or tex == old or not is_instance_valid(_hero_rect):
		return
	_hero_rect.texture = tex
	_hero_rect.modulate.a = 0.0
	create_tween().tween_property(_hero_rect, "modulate:a", 1.0, 0.3)


func _shadowed(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l


# --- The run track ------------------------------------------------------------------

func _track_card(w: Dictionary) -> PanelContainer:
	var card := _card(12)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var run := _run_here()
	var title := UI.label("Your run" if not run.is_empty() else "The run", 16, UI.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if not run.is_empty():
		head.add_child(UI.star(14))
		head.add_child(UI.label(" %d so far" % run.stars, 14, UI.INK, true))
	else:
		head.add_child(UI.label("%d levels" % Worlds.LEVELS, 14, UI.SOFT))
	var track := Track.new()
	track.targets = w.checkpoints
	track.stars = _played_stars()
	track.custom_minimum_size = Vector2(0, 58)
	col.add_child(track)
	var rule := UI.label("Short of a flag's stars, the run ends there. Pass a flag to earn a free replay.", 13, UI.SOFT)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(rule)
	return card


## The open run in this world, or {}.
func _run_here() -> Dictionary:
	var run := Progress.open_run()
	if run.is_empty() or run.world != Progress.world:
		return {}
	return run


## Stars of the levels played in the open run, in order.
func _played_stars() -> Array:
	var out: Array = []
	if _run_here().is_empty():
		return out
	for i in Progress.level:
		out.append(Progress.best.get(i, 0))
	return out


# --- Materials and vehicles -----------------------------------------------------------

func _fill_materials(w: Dictionary) -> void:
	for c in _materials_box.get_children():
		c.queue_free()
	_materials_box.add_child(UI.label("Materials", 16, UI.PAPER_INK, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_materials_box.add_child(grid)
	for m in MATERIALS.get(w.key, MATERIALS.hills):
		var card := _card(8)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		card.add_child(col)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		col.add_child(top)
		var sample := Sample.new()
		sample.role = m[0]
		sample.custom_minimum_size = Vector2(46, 18)
		sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(sample)
		top.add_child(UI.label(m[1], 16, UI.INK, true))
		var rule := HBoxContainer.new()
		rule.add_theme_constant_override("separation", 6)
		col.add_child(rule)
		var icon := RuleIcon.new()
		icon.rule = m[2]
		icon.custom_minimum_size = Vector2(62 if m[2] == "both" else 30, 14)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule.add_child(icon)
		rule.add_child(UI.label(RULE_WORDS[m[2]], 13, UI.INK))
		col.add_child(UI.label(m[3], 13, UI.SOFT))

	var vcard := _card(10)
	_materials_box.add_child(vcard)
	var vcol := VBoxContainer.new()
	vcol.add_theme_constant_override("separation", 6)
	vcard.add_child(vcol)
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 6)
	vcol.add_child(strip)
	var keys: Array = VEHICLES.get(w.key, VEHICLES.hills)
	for k in keys.size():
		if k > 0:
			var arrow := UI.label("›", 22, UI.SOFT, true)
			strip.add_child(arrow)
		var icon := VehicleIcon.new()
		icon.key = keys[k]
		icon.custom_minimum_size = Vector2(66, 24)
		strip.add_child(icon)
	var line := UI.label("Three vehicles cross, heavier each time. Each one your bridge carries across is a star.", 13, UI.SOFT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vcol.add_child(line)


## Later visits: the four materials in one row; tap to open them.
func _folded_row(w: Dictionary) -> Control:
	var card := _card(10)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	for m in MATERIALS.get(w.key, MATERIALS.hills):
		var sample := Sample.new()
		sample.role = m[0]
		sample.custom_minimum_size = Vector2(30, 16)
		sample.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sample)
	var text := UI.label("Materials and vehicles", 14, UI.INK, true)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(text)
	row.add_child(UI.label("›", 20, UI.SOFT, true))
	card.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
				or (e is InputEventScreenTouch and e.pressed):
			_fill_materials(w))
	return card


# --- Buttons ---------------------------------------------------------------------------

func _buttons(w: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var here := _run_here()
	var other := _other_run()
	if not here.is_empty():
		var go := UI.button("Continue  ·  Level %d" % here.level)
		go.pressed.connect(_play)
		box.add_child(go)
		var fresh := UI.button("New run", false)
		fresh.pressed.connect(_ask.bind("End this run?",
			"Its ★ %d count as its score. A new run starts at level 1 with new bridges." % here.stars,
			"New run", _new_run))
		box.add_child(fresh)
	elif not other.is_empty():
		var ow: Dictionary = Worlds.LIST[other.world]
		var note := UI.label("Starting ends your %s run (★ %d)." % [ow.name, other.stars], 13, UI.PAPER_SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(note)
		var go := UI.button("Start run")
		go.pressed.connect(_ask.bind("End your %s run?" % ow.name,
			"Its ★ %d count as its score in %s." % [other.stars, ow.name], "Start run", _new_run))
		box.add_child(go)
	else:
		var go := UI.button("Start run")
		go.pressed.connect(_new_run)
		box.add_child(go)
	return box


## An open run in another world, or {}.
func _other_run() -> Dictionary:
	if not _other.is_empty():
		return _other
	var run := Progress.open_run()
	if run.is_empty() or run.world == Progress.world:
		return {}
	return run


func _play() -> void:
	get_tree().change_scene_to_file("res://game/level_screen.tscn")


## Until the run rules are built (milestone 6), a new run only goes back to
## level 1; the best result per level is kept.
func _new_run() -> void:
	Progress.level = 0
	Progress.demo_run = {}
	_play()


## A confirmation over the screen: title, text, Cancel and a confirm button.
func _ask(title: String, text: String, ok: String, action: Callable) -> void:
	if _confirm:
		_confirm.queue_free()
	_confirm = ColorRect.new()
	_confirm.color = Color(0.03, 0.08, 0.15, 0.6)
	add_child(_confirm)
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_confirm.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := _card(16)
	card.custom_minimum_size = Vector2(300, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UI.label(title, 18, UI.INK, true))
	var body := UI.label(text, 14, UI.SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var cancel := UI.button("Cancel", false)
	cancel.add_theme_color_override("font_color", UI.SOFT)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): _confirm.queue_free(); _confirm = null)
	row.add_child(cancel)
	var yes := UI.button(ok)
	yes.custom_minimum_size = Vector2(0, 44)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(action)
	row.add_child(yes)


func _card(pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI.box(Color.WHITE, 14, pad, pad)
	sb.shadow_color = Color(0.02, 0.08, 0.2, 0.18)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	p.add_theme_stylebox_override("panel", sb)
	return p


# --- Drawn pieces ----------------------------------------------------------------------

## Clear at the top to dark at the bottom, behind the world's name.
class Shade extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var clear := Color(0.03, 0.06, 0.1, 0.0)
		var dark := Color(0.03, 0.06, 0.1, 0.62)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.45), Vector2(size.x, size.y * 0.45),
			Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([clear, clear, dark, dark]))


## A material's rule: a short bar with arrows. Pull: the arrows point out from
## the ends (it is stretched). Push: they point in (it is squeezed). Both:
## the two side by side.
class RuleIcon extends Control:
	var rule := "both"
	const COL := Color("2B3036")
	func _draw() -> void:
		if rule == "both":
			var half := size.x / 2.0 - 3.0
			_one("pull", Rect2(0, 0, half, size.y))
			_one("push", Rect2(size.x - half, 0, half, size.y))
		else:
			_one(rule, Rect2(Vector2.ZERO, size))
	func _one(kind: String, r: Rect2) -> void:
		var y := r.position.y + r.size.y / 2.0
		var a := r.position.x + 1.0
		var b := r.end.x - 1.0
		var head := r.size.y * 0.5
		var inset := head * 1.25
		draw_line(Vector2(a + inset, y), Vector2(b - inset, y), COL, 2.0, true)
		if kind == "pull":
			_arrow(Vector2(a + inset, y), Vector2(a, y), head)
			_arrow(Vector2(b - inset, y), Vector2(b, y), head)
		else:
			_arrow(Vector2(a, y), Vector2(a + inset, y), head)
			_arrow(Vector2(b, y), Vector2(b - inset, y), head)
	func _arrow(from: Vector2, to: Vector2, head: float) -> void:
		draw_line(from, to, COL, 1.6, true)
		var d := (to - from).normalized()
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([to, to - d * head + n * head * 0.7, to - d * head - n * head * 0.7]), COL)


## The run: 30 levels as dots in three groups of ten, a checkpoint flag after
## levels 10 and 20 with the stars it needs. Played levels fill with gold by
## their stars; the next level has a green ring; a flag is green once passed.
class Track extends Control:
	var targets: Array = [16, 34]
	var stars: Array = []
	const GREY := Color("C9D1CC")
	const INK := Color("1E2328")
	const GOOD := Color("2E7D4F")
	const FILLS := [Color("B8C0BB"), Color("FFE3A3"), Color("FFCB5C"), Color("FFB81C")]
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var gap := 16.0
		var pitch := (size.x - 2.0 * gap) / 30.0
		var r := pitch * 0.34
		var y := size.y - 18.0
		var xs: Array = []
		for i in 30:
			xs.append(pitch * (float(i) + 0.5) + gap * float(i / 10))
		var total := 0
		for i in 30:
			var c := Vector2(xs[i], y)
			if i < stars.size():
				var s: int = stars[i]
				total += s
				draw_circle(c, r, FILLS[s], true, -1.0, true)
				if s == 3:
					draw_circle(c, r, Color("C97A00"), false, 1.0, true)
			elif i == stars.size():
				draw_circle(c, r + 1.0, GOOD, false, 2.0, true)
			else:
				draw_circle(c, r, GREY, false, 1.4, true)
			if i == 0 or i == 9 or i == 19 or i == 29:
				var t := str(i + 1)
				var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				draw_string(font, Vector2(c.x - tw / 2.0, y + r + 12.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("8A949A"))
		for k in 2:
			var fx: float = (xs[10 * (k + 1) - 1] + xs[10 * (k + 1)]) / 2.0
			var played := stars.size() >= 10 * (k + 1)
			var got := 0
			for i in mini(stars.size(), 10 * (k + 1)):
				got += stars[i]
			var col := GOOD if played and got >= targets[k] else (Color("C0392B") if played else INK)
			var top := y - 30.0
			draw_line(Vector2(fx, y + 4), Vector2(fx, top), col, 1.6, true)
			draw_colored_polygon(PackedVector2Array([Vector2(fx, top), Vector2(fx + 11, top + 4.5),
				Vector2(fx, top + 9)]), col)
			var t := str(targets[k])
			var tx := fx + 14.0
			_star(Vector2(tx + 5, top + 4.5), 5.5)
			draw_string(font, Vector2(tx + 12, top + 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	func _star(c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		draw_colored_polygon(pts, Color("FFB81C"))
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, Color("C97A00"), 1.0, true)
