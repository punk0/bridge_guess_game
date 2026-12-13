extends Control
## The world intro, opened from world select. On blueprint paper, top to
## bottom: back and the world's best run; a bright still of the world's 3D set
## with its name in outlined game lettering; the run as a road of three stops
## (levels 1-10, 11-20, 21-30), each with the stars needed at its flag, the
## stars so far and a pip per level; then, drawn as blueprint sheets, the four
## materials (in their own colours) and the three test runs (a load each,
## heavier each time, a star for each that crosses). The paper itself has no
## drawings here: these are the drawings. The run buttons stay
## fixed at the bottom while the rest scrolls.
## On later visits the materials and tests fold into one row that opens on tap.
##
## Args (for screenshots and tests): track=3,2,3,... sets the stars of the
## levels played so far (an open run), full / compact force the materials
## view, other=2,12 says another world (number, stars) holds the open run,
## confirm presses the second button (New run) to show its confirmation,
## btn=gold draws the main button gold instead of green, look=game|soft|paper|flat
## picks the button look (ui_kit.gd), scroll=N scrolls down.

const Worlds := preload("res://game/worlds.gd")
const Progress := preload("res://game/progress.gd")
const Pictures := preload("res://game/world_pictures.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const UI := preload("res://game/ui_kit.gd")
const Levels := preload("res://world/levels.gd")

const HERO_H := 168.0
const HERO_DISTANCE := 7.6

const SUBTITLE := {hills = "FARMLAND · RIVERS · GORGES"}
const BLURB := {
	hills = "Farmland, rivers and gorges: ten crossings, three times each.",
}

## Each material: what forces it takes (tension, compression or both) and
## its advantage, in one word (values in sim/bridge_sim.gd: steel is about 2.5
## times as strong as timber; cable is the lightest; stone is the strongest in
## compression). [role, name, takes, advantage]. The roles are the sim's.
const MATERIALS := {
	hills = [
		["light", "Timber", "both", "Light"],
		["strong", "Steel", "both", "Strong"],
		["pull", "Cable", "tension", "Lightest"],
		["push", "Stone", "compression", "Strongest"],
	],
}

## Worlds whose intro the player has seen this session (folds the materials).
static var _visited := {}
static var _tech_font: FontVariation

var _studio: Control
var _hero_rect: TextureRect
var _materials_box: VBoxContainer
var _force := ""
var _other := {}
var _btn_colour := "green"
## The "drawing sheet" layout (the default; arg `cards` shows the earlier
## layout with the three run cards): the screen reads as the
## world's first drawing sheet, as Hitman GO frames levels as boxes and Mini
## Metro borrows the transit map: the picture is a framed view, the name and
## best run sit in a title block, and the run is drawn as a metro line.
var _sheet := true
var _confirm: Control


func _ready() -> void:
	_read_args()
	var w: Dictionary = Worlds.LIST[Progress.world]
	var bg := Blueprint.new()
	bg.drawings = false
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_studio = Control.new()
	_studio.visible = false
	add_child(_studio)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 10 + _safe_top())
	margin.add_theme_constant_override("margin_bottom", 130)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	page.add_child(_top_row())
	page.add_child(_hero(w))
	if _sheet:
		page.add_child(_title_block(w))
		page.add_child(_metro_run(w))
	else:
		page.add_child(_run_road(w))
	_materials_box = VBoxContainer.new()
	_materials_box.add_theme_constant_override("separation", 8)
	page.add_child(_materials_box)
	var folded := _visited.has(w.key)
	if _force != "":
		folded = _force == "compact"
	if folded:
		_materials_box.add_child(_folded_row(w))
	else:
		_fill_materials(w)
	_visited[w.key] = true

	var footer := _footer()
	add_child(footer)
	_render_hero.call_deferred(w)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scroll="):
			_scroll_later.call_deferred(scroll, int(a.substr(7)))
	if "confirm" in OS.get_cmdline_user_args():
		var second := footer.find_child("Second", true, false) as Button
		if second:
			second.pressed.emit()


func _scroll_later(scroll: ScrollContainer, to: int) -> void:
	for f in 3:
		await get_tree().process_frame
	scroll.scroll_vertical = to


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
		elif a == "cards":
			_sheet = false
		elif a.begins_with("look="):
			UI.default_look = a.substr(5)
		elif a.begins_with("btn="):
			_btn_colour = a.substr(4)


func _safe_top() -> int:
	var safe := DisplayServer.get_display_safe_area()
	var scale := get_viewport().get_final_transform().get_scale().y
	return int(maxf(0.0, float(safe.position.y)) / maxf(scale, 0.01))


## Letters for the blueprint drawings: a little bold, a little spaced.
static func tech_font() -> FontVariation:
	if _tech_font == null:
		_tech_font = FontVariation.new()
		_tech_font.base_font = ThemeDB.fallback_font
		_tech_font.variation_embolden = 0.5
		_tech_font.spacing_glyph = 1
	return _tech_font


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


## The hero picture's 3D style: the tile's scene, seen a little more from
## above, with the sun high and from the front right, so the slopes that face
## the camera (the gorge walls, the banks) are lit rather than in shadow; a
## cool sky fill light and softer shadows. No extra colour boost on top: it
## made the lit grass neon.
func _hero_style(key: String) -> Dictionary:
	var style := Pictures.style(key, HERO_DISTANCE)
	if style.is_empty():
		return style
	style.pitch = 24.0
	style.sun_dir = Vector3(-0.5, -0.85, -0.45)
	style.sun = 1.4
	style.ambient = 0.6
	style.ambient_color = Color("C9D6EE")
	style.shadow_opacity = 0.8
	return style


func _hero(w: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var hero := Panel.new()
	var radius := 6 if _sheet else 18
	hero.add_theme_stylebox_override("panel", UI.box(Color.WHITE, radius, 0, 0))
	hero.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	hero.custom_minimum_size = Vector2(0, HERO_H)
	col.add_child(hero)
	var style := _hero_style(w.key)
	var under := ColorRect.new()
	under.color = style.get("bg", Color("2466B0"))
	hero.add_child(under)
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_rect = TextureRect.new()
	_hero_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_rect.texture = Pictures.cached("hero3:" + w.key)
	hero.add_child(_hero_rect)
	_hero_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	if not _sheet:
		var shade := Shade.new()
		hero.add_child(shade)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A white frame over the picture, as on a card (on the sheet: a thin
	# drawing frame).
	var frame := Panel.new()
	var fb := UI.box(Color.WHITE, radius, 0, 0)
	fb.draw_center = false
	fb.set_border_width_all(2 if _sheet else 3)
	fb.border_color = Color.WHITE
	frame.add_theme_stylebox_override("panel", fb)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(frame)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	if _sheet:
		return col

	var pad := MarginContainer.new()
	for side in ["left", "right", "top"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_bottom", 8)
	hero.add_child(pad)
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	pad.add_child(stack)
	var chip := PanelContainer.new()
	var cb := UI.box(UI.GOLD, 10, 9, 2)
	cb.border_color = UI.GOLD_EDGE
	cb.set_border_width_all(2)
	chip.add_theme_stylebox_override("panel", cb)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_child(UI.label("WORLD %d" % (Progress.world + 1), 13, Color("5A3300"), true))
	stack.add_child(chip)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(fill)
	var name_l := UI.label(w.name, 34, Color.WHITE, true)
	name_l.add_theme_color_override("font_outline_color", Color("0B2A55"))
	name_l.add_theme_constant_override("outline_size", 10)
	name_l.add_theme_color_override("font_shadow_color", Color(0.04, 0.12, 0.27, 0.8))
	name_l.add_theme_constant_override("shadow_offset_y", 3)
	name_l.add_theme_constant_override("shadow_offset_x", 0)
	name_l.add_theme_constant_override("shadow_outline_size", 10)
	stack.add_child(name_l)
	if BLURB.has(w.key):
		var blurb := UI.label(BLURB[w.key], 14, UI.PAPER_SOFT)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(blurb)
	return col


func _render_hero(w: Dictionary) -> void:
	var style := _hero_style(w.key)
	if style.is_empty():
		var art := preload("res://game/world_art.gd").new()
		art.world = w.key
		_hero_rect.add_child(art)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		return
	await get_tree().process_frame
	var px := Vector2i((_hero_rect.size * get_viewport().get_final_transform().get_scale()).round())
	var old: ImageTexture = Pictures.cached("hero3:" + w.key)
	var tex: ImageTexture = await Pictures.render(_studio, "hero3:" + w.key, style, px.max(Vector2i(2, 2)))
	if tex == null or tex == old or not is_instance_valid(_hero_rect):
		return
	_hero_rect.texture = tex
	_hero_rect.modulate.a = 0.0
	create_tween().tween_property(_hero_rect, "modulate:a", 1.0, 0.3)


# --- The run as a road of three stops ----------------------------------------------

func _run_road(w: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	col.add_child(head)
	var run := _run_here()
	var title := UI.label("Your run" if not run.is_empty() else "The run", 19, Color.WHITE, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if not run.is_empty():
		head.add_child(UI.star(18))
		head.add_child(UI.label(str(run.stars), 19, Color.WHITE, true))
		head.add_child(UI.label("so far", 14, UI.PAPER_SOFT))
	else:
		head.add_child(UI.label("30 levels", 14, UI.PAPER_SOFT))
	var road := Road.new()
	road.targets = w.checkpoints
	road.stars = _played_stars()
	road.custom_minimum_size = Vector2(0, 124)
	col.add_child(road)
	var rule := UI.label("Reach the ★ on each flag to go on. Each flag you pass earns a free replay.", 13, UI.PAPER_SOFT)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(rule)
	return col


# --- The drawing sheet (mockup) --------------------------------------------------------

## The title block, as in the corner of an engineering drawing: the world's
## name and what it is. (The best run is in the top corner.)
func _title_block(w: Dictionary) -> Control:
	var tb := TitleBlock.new()
	tb.font = tech_font()
	tb.title = w.name.to_upper()
	tb.subtitle = SUBTITLE.get(w.key, "")
	tb.custom_minimum_size = Vector2(0, 54)
	return tb


## The run, drawn as a metro line: thirty stations in three rows of ten that
## wind down the sheet, with an interchange after levels 10 and 20 holding the
## stars needed there, and the terminus at level 30.
func _metro_run(w: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var run := _run_here()
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := _sheet_title("Your run" if not run.is_empty() else "The run", "A")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	if not run.is_empty():
		var so_far := UI.label("  ★ %d SO FAR" % run.stars, 13, Color.WHITE)
		so_far.add_theme_font_override("font", tech_font())
		head.add_child(so_far)
	var metro := Metro.new()
	metro.targets = w.checkpoints
	metro.stars = _played_stars()
	metro.font = tech_font()
	metro.custom_minimum_size = Vector2(0, 122)
	col.add_child(metro)
	var rule := UI.label("Reach each ★ target to go on. Each one you pass gives a free replay.", 13, UI.PAPER_SOFT)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(rule)
	if not run.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 2)
		col.add_child(gap)
		col.add_child(_stretch_table(w))
	return col


## With a run open: the ten levels of the stretch being played, one per row:
## the level's circle as on the line, its number, the crossing and how hard
## (Mill river 2: the second time), and the stars it earned; the next level
## is marked. The header says how many more stars the stretch's target needs.
func _stretch_table(w: Dictionary) -> Control:
	var played := _played_stars()
	var k := mini(played.size() / 10, 2)
	var levels := Levels.hills()
	var got := 0
	for i in mini(played.size(), 10 * (k + 1)):
		got += played[i]
	var goal: int = w.checkpoints[k] if k < 2 else Worlds.STARS_PER_WORLD
	var note: String
	if k == 2:
		note = "UP TO ★%d" % goal
	elif got >= goal:
		note = "★%d REACHED" % goal
	else:
		note = "★%d MORE FOR ★%d" % [goal - got, goal]
	var t := LevelTable.new()
	t.font = tech_font()
	t.title = "LEVELS %d–%d" % [10 * k + 1, 10 * k + 10]
	t.note = note
	for i in range(10 * k, 10 * k + 10):
		t.rows.append({n = i + 1, name = Levels.text(levels[i]).to_upper() if i < levels.size() else "",
			stars = played[i] if i < played.size() else -1, next = i == played.size()})
	t.custom_minimum_size = Vector2(0, 26 + 10 * 18 + 2)
	return t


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


# --- Materials and test runs, as blueprint sheets ---------------------------------------

func _sheet_title(text: String, ref: String) -> Control:
	var t := SheetTitle.new()
	t.text = text.to_upper()
	t.ref = ref
	t.font = tech_font()
	t.custom_minimum_size = Vector2(0, 20)
	return t


func _fill_materials(w: Dictionary) -> void:
	for c in _materials_box.get_children():
		c.queue_free()
	_materials_box.add_child(_sheet_title("Materials", "B" if _sheet else "A"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_materials_box.add_child(grid)
	for m in MATERIALS.get(w.key, MATERIALS.hills):
		var cell := MaterialCell.new()
		cell.role = m[0]
		cell.title = m[1].to_upper()
		cell.rule = m[2]
		cell.words = m[3].to_upper()
		cell.font = tech_font()
		cell.custom_minimum_size = Vector2(0, 54)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_materials_box.add_child(gap)
	_materials_box.add_child(_sheet_title("Test runs", "C" if _sheet else "B"))
	var tests := Tests.new()
	tests.font = tech_font()
	tests.custom_minimum_size = Vector2(0, 100)
	_materials_box.add_child(tests)
	var line := UI.label("Each test is heavier than the last. Every test your bridge passes is a star.", 13, UI.PAPER_SOFT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_materials_box.add_child(line)


## Later visits: the four materials in one row; tap to open them.
func _folded_row(w: Dictionary) -> Control:
	var row := FoldedRow.new()
	row.roles = MATERIALS.get(w.key, MATERIALS.hills).map(func(m): return m[0])
	row.font = tech_font()
	row.custom_minimum_size = Vector2(0, 48)
	row.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
				or (e is InputEventScreenTouch and e.pressed):
			_fill_materials(w))
	return row


# --- Buttons, fixed at the bottom ---------------------------------------------------------

func _footer() -> Control:
	var foot := Footer.new()
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_top", 26)
	pad.add_theme_constant_override("margin_bottom", 8)
	foot.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pad.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	pad.add_child(box)
	var here := _run_here()
	var other := _other_run()
	var go: Button
	if not here.is_empty():
		go = UI.chunky("Continue  ·  Level %d" % here.level, _btn_colour)
		go.pressed.connect(_play)
		box.add_child(go)
		var fresh := UI.button("New run", false)
		fresh.name = "Second"
		fresh.pressed.connect(_ask.bind("End this run?",
			"Its ★ %d count as its score. A new run starts at level 1 with new bridges." % here.stars,
			"New run", _new_run))
		box.add_child(fresh)
	elif not other.is_empty():
		var ow: Dictionary = Worlds.LIST[other.world]
		var note := UI.label("Starting ends your %s run (★ %d)." % [ow.name, other.stars], 13, UI.PAPER_SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(note)
		go = UI.chunky("Start run", _btn_colour)
		go.pressed.connect(_ask.bind("End your %s run?" % ow.name,
			"Its ★ %d count as its score in %s." % [other.stars, ow.name], "Start run", _new_run))
		box.add_child(go)
	else:
		go = UI.chunky("Start run", _btn_colour)
		go.pressed.connect(_new_run)
		box.add_child(go)
	foot.pad = pad
	_breathe.call_deferred(go)
	return foot


## A slow, small pulse on the main button, so the eye goes to it.
func _breathe(b: Control) -> void:
	b.pivot_offset = b.size / 2.0
	var t := b.create_tween().set_loops()
	t.tween_property(b, "scale", Vector2(1.025, 1.025), 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(b, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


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
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 18, 18, 16))
	card.custom_minimum_size = Vector2(310, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UI.label(title, 19, UI.INK, true))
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
	var yes := UI.chunky(ok, _btn_colour)
	yes.px = 19
	yes.custom_minimum_size = Vector2(0, 52)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(action)
	row.add_child(yes)


# --- Drawn pieces ----------------------------------------------------------------------

## A light shade at the bottom of the picture, under the world's name.
class Shade extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var clear := Color(0.03, 0.1, 0.25, 0.0)
		var dark := Color(0.03, 0.1, 0.25, 0.32)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.55), Vector2(size.x, size.y * 0.55),
			Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([clear, clear, dark, dark]))


## The bar the buttons stand on, across the bottom of the screen: clear at
## the top, fading to the paper's colour, so the page scrolls under it.
class Footer extends Control:
	var pad: Control
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if pad:
			pad.item_rect_changed.connect(queue_redraw)
	func _draw() -> void:
		if pad == null:
			return
		var top := pad.position.y
		var clear := Color("1A4D8A", 0.0)
		var solid := Color("1A4D8A", 0.96)
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, top + 26),
			Vector2(0, top + 26)]), PackedColorArray([clear, clear, solid, solid]))
		draw_rect(Rect2(0, top + 26, size.x, size.y - top - 26), solid)


## The run as three stops, like a trophy road: levels 1-10, 11-20 and 21-30.
## The first two end at a flag with the stars needed there; the last at the
## finish. Each stop shows its goal, a bar of the stars so far against it, and
## a pip per level filled gold by its stars. The stop being played is white
## and raised with a gold edge; passed stops are green; stops ahead are
## outlines on the paper.
class Road extends Control:
	const UIK := preload("res://game/ui_kit.gd")
	var targets: Array = [16, 34]
	var stars: Array = []
	const GOOD := Color("2E9E5B")
	const BAD := Color("D64535")
	const GOLD := Color("FFB81C")
	const GOLD_EDGE := Color("C97A00")
	const INK := Color("1E2328")
	const PIPS := [Color("C3CBD2"), Color("FFE3A3"), Color("FFCB5C"), Color("FFB81C")]

	func _box(col: Color, r: int, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(r)
		sb.anti_aliasing = true
		if bw > 0:
			sb.border_color = border
			sb.set_border_width_all(bw)
		return sb

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		if UIK.bold_font == null:
			UIK.label("", 1, INK, true).free()
		var bold: Font = UIK.bold_font
		var gap := 12.0
		var tw := (size.x - 2.0 * gap) / 3.0
		var played := stars.size()
		var cur := mini(played / 10, 2)
		for k in 3:
			var x := k * (tw + gap)
			var state := "done" if k < cur else ("now" if k == cur else "ahead")
			var top := 0.0 if state == "now" else 8.0
			var r := Rect2(x, top, tw, size.y - top)
			var goal: int = targets[k] if k < 2 else 90
			var got := 0
			for i in mini(played, 10 * (k + 1)):
				got += stars[i]
			var passed := state == "done" and got >= goal
			var text := INK
			var soft := Color("5A636B")
			match state:
				"now":
					draw_style_box(_box(Color(0.02, 0.1, 0.25, 0.3), 14), Rect2(r.position + Vector2(0, 4), r.size))
					draw_style_box(_box(Color.WHITE, 14, GOLD, 3), r)
				"done":
					var c := GOOD if passed else BAD
					draw_style_box(_box(Color("E4F5EA") if passed else Color("FBE3E0"), 14, c, 2), r)
				_:
					draw_style_box(_box(Color(1, 1, 1, 0.1), 14, Color(1, 1, 1, 0.45), 2), r)
					text = Color.WHITE
					soft = Color("C5D7EE")
			var cx := r.get_center().x
			_centered(font, "LEVELS %d–%d" % [10 * k + 1, 10 * k + 10], cx, r.position.y + 18, 11, soft)
			# Goal: a flag (or a trophy for the finish) and the stars.
			var gy := r.position.y + 44.0
			var goal_text := str(goal) if k < 2 else "Finish"
			var gw := bold.get_string_size(goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var icon_w := 36.0 if k < 2 else 20.0
			var gx := cx - (icon_w + gw) / 2.0
			if k < 2:
				var fc := GOOD if passed else (BAD if state == "done" else (INK if state == "now" else Color.WHITE))
				_flag(Vector2(gx + 2, gy), fc)
				_star(Vector2(gx + 25, gy - 7), 8.0)
			else:
				_trophy(Vector2(gx + 7, gy - 8))
			draw_string(bold, Vector2(gx + icon_w, gy), goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, text)
			# Bar of the stars so far against the goal (the finish: against 90).
			var bar := Rect2(r.position.x + 12, r.position.y + 58, r.size.x - 24, 8)
			draw_style_box(_box(Color(0, 0, 0, 0.1) if state != "ahead" else Color(1, 1, 1, 0.18), 4), bar)
			if got > 0 and state != "ahead":
				var f := clampf(float(got) / float(goal), 0.0, 1.0)
				var fill := GOOD if passed else (BAD if state == "done" else GOLD)
				draw_style_box(_box(fill, 4), Rect2(bar.position, Vector2(maxf(8.0, bar.size.x * f), 8)))
			var note: String
			if state == "ahead":
				note = "need ★%d" % goal if k < 2 else "up to ★90"
			elif passed:
				note = "★%d  ✓" % got
			else:
				note = "★%d / %d" % [got, goal]
			_centered(bold if state != "ahead" else font, note, cx, r.position.y + 84, 13, text if state != "ahead" else soft)
			# A pip per level.
			var pr := 3.4
			var pitch := (r.size.x - 20.0) / 10.0
			for i in 10:
				var lv := 10 * k + i
				var c := Vector2(r.position.x + 10.0 + pitch * (i + 0.5), r.end.y - 12.0)
				if lv < played:
					draw_circle(c, pr, PIPS[stars[lv]], true, -1.0, true)
					if stars[lv] == 3:
						draw_circle(c, pr, GOLD_EDGE, false, 1.0, true)
				elif lv == played and state == "now":
					draw_circle(c, pr + 0.6, GOOD, false, 2.0, true)
				else:
					draw_circle(c, pr, Color(soft, 0.7), false, 1.2, true)
			# A chevron between stops, pointing along the road.
			if k < 2:
				var ax := r.end.x + gap / 2.0
				var ay := size.y / 2.0 + 4.0
				draw_polyline(PackedVector2Array([Vector2(ax - 3, ay - 6), Vector2(ax + 3, ay), Vector2(ax - 3, ay + 6)]),
					Color(1, 1, 1, 0.8), 2.5, true)

	func _centered(font: Font, t: String, cx: float, y: float, px: int, col: Color) -> void:
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, Vector2(cx - w / 2.0, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

	func _flag(base: Vector2, col: Color) -> void:
		draw_line(base, base + Vector2(0, -20), col, 2.0, true)
		draw_colored_polygon(PackedVector2Array([base + Vector2(0, -20), base + Vector2(13, -15.5),
			base + Vector2(0, -11)]), col)

	func _trophy(c: Vector2) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -8), c + Vector2(7, -8), c + Vector2(5, 1),
			c + Vector2(0, 4), c + Vector2(-5, 1)]), GOLD)
		draw_arc(c + Vector2(-7, -4), 3.5, PI * 0.5, PI * 1.5, 8, GOLD, 2.0, true)
		draw_arc(c + Vector2(7, -4), 3.5, -PI * 0.5, PI * 0.5, 8, GOLD, 2.0, true)
		draw_line(c + Vector2(0, 4), c + Vector2(0, 8), GOLD_EDGE, 2.5)
		draw_line(c + Vector2(-5, 9), c + Vector2(5, 9), GOLD_EDGE, 3.0)

	func _star(c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		draw_colored_polygon(pts, GOLD)
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, GOLD_EDGE, 1.2, true)


## A section heading on the blueprint: a reference letter in a circle, the
## title in drawing caps, and a rule running to the right edge.
class SheetTitle extends Control:
	var text := ""
	var ref := "A"
	var font: Font
	func _draw() -> void:
		var y := size.y / 2.0
		draw_circle(Vector2(9, y), 9, Color(1, 1, 1, 0.9), false, 1.5, true)
		var rw := font.get_string_size(ref, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, Vector2(9 - rw / 2.0, y + 4), ref, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		draw_string(font, Vector2(26, y + 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_line(Vector2(34 + tw, y), Vector2(size.x, y), Color(1, 1, 1, 0.45), 1.0)


## A framed detail on the drawing, with corner ticks.
static func _sheet_frame(c: CanvasItem, r: Rect2) -> void:
	r = Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE)
	c.draw_rect(r, Color(1, 1, 1, 0.4), false, 1.0)
	var mid := r.get_center()
	for p in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var dx := 7.0 if p.x < mid.x else -7.0
		var dy := 7.0 if p.y < mid.y else -7.0
		c.draw_line(p, p + Vector2(dx, 0), Color(1, 1, 1, 0.9), 2.0)
		c.draw_line(p, p + Vector2(0, dy), Color(1, 1, 1, 0.9), 2.0)


## A piece of material between two pins, in its colour with a white casing so
## dark pieces read on the blue.
static func _piece(c: CanvasItem, a: Vector2, b: Vector2, role: String, scale: float) -> void:
	const Card := preload("res://style_test/scenario_card.gd")
	var w: float = Card.ROLE_WIDTHS[role] * scale
	c.draw_line(a, b, Color(1, 1, 1, 0.95), w + 3.0, true)
	c.draw_line(a, b, Card.ROLE_COLOURS[role], w, true)
	for p in [a, b]:
		c.draw_circle(p, 4.0, Color.WHITE, true, -1.0, true)
		c.draw_circle(p, 1.9, Color("1F5799"), true, -1.0, true)


## One material as a detail on the drawing: the piece in its own colour and
## its name; under them the forces it takes, as arrows (out: tension; in:
## compression), and its advantage in one word.
class MaterialCell extends Control:
	const Intro := preload("res://game/world_intro.gd")
	var role := "light"
	var title := ""
	var rule := "both"
	var words := ""
	var font: Font
	const LINE := Color(1, 1, 1, 0.9)
	const SOFT := Color("C5D7EE")
	func _draw() -> void:
		Intro._sheet_frame(self, Rect2(Vector2.ZERO, size))
		var y := 18.0
		Intro._piece(self, Vector2(14, y), Vector2(56, y), role, 1.8)
		draw_string(font, Vector2(68, y + 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		var ry := 38.0
		var x := 12.0
		if rule == "both" or rule == "tension":
			_arrows("tension", Rect2(x, ry - 6, 28, 12))
			x += 34.0
		if rule == "both" or rule == "compression":
			_arrows("compression", Rect2(x, ry - 6, 28, 12))
			x += 34.0
		draw_string(font, Vector2(x + 4, ry + 4), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SOFT)
	func _arrows(kind: String, r: Rect2) -> void:
		var y := r.get_center().y
		var head := 5.0
		var a := r.position.x
		var b := r.end.x
		draw_line(Vector2(a + head, y), Vector2(b - head, y), LINE, 2.0, true)
		if kind == "tension":
			_head(Vector2(a, y), -1.0, head)
			_head(Vector2(b, y), 1.0, head)
		else:
			_head(Vector2(a + head + 1, y), 1.0, head)
			_head(Vector2(b - head - 1, y), -1.0, head)
	func _head(tip: Vector2, dir: float, head: float) -> void:
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-dir * head, -head * 0.75),
			tip + Vector2(-dir * head, head * 0.75)]), LINE)


## The three test runs as three small drawings: a dashed deck (your bridge
## goes there) between two hatched banks, a load on it of one, two and then
## three blocks (heavier each time, whatever the vehicles are in a level), and
## the star it earns if it makes it across.
class Tests extends Control:
	const Intro := preload("res://game/world_intro.gd")
	var font: Font
	const LINE := Color(1, 1, 1, 0.9)
	const DECK := 60.0
	func _ready() -> void:
		resized.connect(queue_redraw)
	func _draw() -> void:
		var gap := 8.0
		var cw := (size.x - gap * 2.0) / 3.0
		for i in 3:
			var r := Rect2(i * (cw + gap), 0, cw, size.y)
			Intro._sheet_frame(self, r)
			draw_string(font, r.position + Vector2(9, 17), "TEST %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
			# Banks, hatched, and the dashed deck between them.
			var bank_w := 14.0
			for side in 2:
				var bx := r.position.x + 6.0 if side == 0 else r.end.x - 6.0 - bank_w
				var bank := Rect2(bx, DECK, bank_w, 14)
				draw_rect(bank, LINE, false, 1.2)
				for h in 3:
					var hx := bank.position.x + 4.0 * h
					draw_line(Vector2(hx, bank.end.y), Vector2(minf(hx + 7, bank.end.x), bank.end.y - 7), Color(1, 1, 1, 0.5), 1.0)
			draw_dashed_line(Vector2(r.position.x + 6 + bank_w, DECK), Vector2(r.end.x - 6 - bank_w, DECK), LINE, 1.5, 5.0)
			# The load: a pile of one, two or three blocks in the middle.
			var bw := 19.0
			var bh := 12.0
			var cx := r.get_center().x
			var rows := [[1], [2], [2, 1]][i] as Array
			for row in rows.size():
				var n: int = rows[row]
				for b in n:
					var bx := cx - n * bw / 2.0 + b * bw
					var by := DECK - 1.0 - (row + 1) * bh
					var block := Rect2(bx + 1, by, bw - 2, bh - 1)
					draw_rect(block, Color(1, 1, 1, 0.14))
					draw_rect(block, LINE, false, 1.3)
			# A load arrow above the pile.
			var top := DECK - 1.0 - rows.size() * bh - 4.0
			draw_line(Vector2(cx, top - 10), Vector2(cx, top), LINE, 1.5, true)
			draw_colored_polygon(PackedVector2Array([Vector2(cx, top + 1), Vector2(cx - 3.5, top - 4),
				Vector2(cx + 3.5, top - 4)]), LINE)
			# The star it earns.
			_star(Vector2(cx, r.end.y - 12), 7.5)
	func _star(c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		draw_colored_polygon(pts, Color("FFB81C"))
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, Color("C97A00"), 1.2, true)


## Later visits: the four pieces in a row on a framed strip, with
## "Materials · tests ›".
class FoldedRow extends Control:
	const Intro := preload("res://game/world_intro.gd")
	var roles: Array = []
	var font: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _draw() -> void:
		Intro._sheet_frame(self, Rect2(Vector2.ZERO, size))
		var y := size.y / 2.0
		for i in roles.size():
			var a := Vector2(16 + i * 40, y)
			Intro._piece(self, a, a + Vector2(24, 0), roles[i], 1.5)
		var t := "MATERIALS · TESTS  ›"
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(size.x - 14 - tw, y + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


## The title block of the sheet: a ruled box with the world's name and a
## line under it.
class TitleBlock extends Control:
	var font: Font
	var title := ""
	var subtitle := ""
	const LINE := Color(1, 1, 1, 0.9)
	const SOFT := Color("C5D7EE")
	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		draw_rect(r, LINE, false, 1.5)
		draw_string(font, Vector2(12, 28), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
		draw_string(font, Vector2(12, 44), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, SOFT)


## The run as a metro line on the sheet. Played stations fill gold by their
## stars and the line behind them turns green; the next station has a green
## ring; stations ahead are small white rings on a thin line. The two
## interchanges (after levels 10 and 20) show the stars needed and turn green
## once passed; the line ends at a terminus bar after level 30.
class Metro extends Control:
	var targets: Array = [16, 34]
	var stars: Array = []
	var font: Font
	const LINE := Color(1, 1, 1, 0.9)
	const SOFT := Color("C5D7EE")
	const PAPER := Color("1F5799")
	const GOOD := Color("2E9E5B")
	const BAD := Color("D64535")
	const GOLD := Color("FFB81C")
	const GOLD_EDGE := Color("C97A00")
	const FILLS := [Color("AEB8C2"), Color("FFE3A3"), Color("FFCB5C"), Color("FFB81C")]
	const ROW := 40.0
	const R := 20.0

	## The line's points, and for each level the index of its point.
	func _path() -> Dictionary:
		var xl := 30.0
		var xr := size.x - 30.0
		var pitch := (xr - xl - 12.0) / 9.0
		var ys := [16.0, 16.0 + ROW, 16.0 + 2.0 * ROW]
		var pts := PackedVector2Array()
		var at: Array = []
		var turn: Array = []
		for row in 3:
			var y: float = ys[row]
			for i in 10:
				var k := i if row % 2 == 0 else 9 - i
				pts.append(Vector2(xl + 6.0 + k * pitch, y))
				at.append(pts.size() - 1)
			if row < 2:
				# A half turn down to the next row, round the right end after
				# row 1 and the left end after row 2.
				var right := row == 0
				var cx := xr if right else xl
				var cy := y + R
				var mid := -1
				for s in range(1, 16):
					var a := -PI / 2.0 + PI * float(s) / 16.0
					var p := Vector2(cx + cos(a) * R * (1.0 if right else -1.0), cy + sin(a) * R)
					if s == 8:
						mid = pts.size()
					pts.append(p)
				turn.append(mid)
		return {pts = pts, at = at, turn = turn}

	func _draw() -> void:
		var path := _path()
		var pts: PackedVector2Array = path.pts
		var at: Array = path.at
		var played := stars.size()
		# The whole line thin, then the played part thick and green.
		draw_polyline(pts, Color(1, 1, 1, 0.55), 2.0, true)
		if played > 0:
			var end: int = at[mini(played, 30) - 1]
			if played < 30:
				end = at[played]
			draw_polyline(pts.slice(0, end + 1), GOOD, 5.0, true)
		# Terminus bar after level 30.
		var last: Vector2 = pts[at[29]]
		draw_line(last, last + Vector2(14, 0), Color(1, 1, 1, 0.55), 2.0)
		draw_line(last + Vector2(14, -8), last + Vector2(14, 8), LINE, 4.0)
		_trophy(last + Vector2(14, -20))
		# Stations.
		for i in 30:
			var c: Vector2 = pts[at[i]]
			if i < played:
				var s: int = stars[i]
				draw_circle(c, 5.5, FILLS[s], true, -1.0, true)
				draw_circle(c, 5.5, GOLD_EDGE if s == 3 else Color.WHITE, false, 1.5, true)
			elif i == played:
				draw_circle(c, 7.0, Color.WHITE, true, -1.0, true)
				draw_circle(c, 7.0, GOOD, false, 3.0, true)
			else:
				draw_circle(c, 3.6, PAPER, true, -1.0, true)
				draw_circle(c, 3.6, LINE, false, 1.5, true)
		# The first and last level numbers.
		for i in [0, 29]:
			var c: Vector2 = pts[at[i]]
			var t := str(i + 1)
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			draw_string(font, Vector2(c.x - tw / 2.0, c.y + 17), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, SOFT)
		# Interchanges: the stars needed by then.
		for k in 2:
			var c: Vector2 = pts[path.turn[k]]
			var got := 0
			for i in mini(played, 10 * (k + 1)):
				got += stars[i]
			var done := played >= 10 * (k + 1)
			var fill := PAPER
			if done:
				fill = GOOD if got >= targets[k] else BAD
			draw_circle(c, 10.0, fill, true, -1.0, true)
			draw_circle(c, 10.0, Color.WHITE, false, 3.0, true)
			_star(c, 5.5, Color.WHITE if done else GOLD)
			var t := str(targets[k])
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var tx := c.x - 16.0 - tw if k == 0 else c.x + 16.0
			draw_string(font, Vector2(tx, c.y + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

	func _star(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		draw_colored_polygon(pts, col)

	func _trophy(c: Vector2) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -6), c + Vector2(6, -6), c + Vector2(4, 2),
			c + Vector2(0, 4), c + Vector2(-4, 2)]), GOLD)
		draw_arc(c + Vector2(-6, -3), 3.0, PI * 0.5, PI * 1.5, 8, GOLD, 2.0, true)
		draw_arc(c + Vector2(6, -3), 3.0, -PI * 0.5, PI * 0.5, 8, GOLD, 2.0, true)
		draw_line(c + Vector2(0, 4), c + Vector2(0, 7), GOLD_EDGE, 2.5)
		draw_line(c + Vector2(-4, 8), c + Vector2(4, 8), GOLD_EDGE, 3.0)


## The stretch being played, as a table on the sheet: a header with the
## stretch and what its target still needs, then a row per level.
class LevelTable extends Control:
	var font: Font
	var title := ""
	var note := ""
	var rows: Array = []
	const LINE := Color(1, 1, 1, 0.9)
	const SOFT := Color("C5D7EE")
	const PAPER := Color("1F5799")
	const GOOD := Color("2E9E5B")
	const GOLD := Color("FFB81C")
	const GOLD_EDGE := Color("C97A00")
	const FILLS := [Color("AEB8C2"), Color("FFE3A3"), Color("FFCB5C"), Color("FFB81C")]
	const HEAD := 26.0
	const ROW_H := 18.0
	func _draw() -> void:
		var r := Rect2(Vector2(0.5, 0.5), size - Vector2.ONE)
		draw_rect(r, Color(1, 1, 1, 0.4), false, 1.0)
		draw_string(font, Vector2(10, 18), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		var nw := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(size.x - 10 - nw, 18), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_line(Vector2(0, HEAD), Vector2(size.x, HEAD), Color(1, 1, 1, 0.6), 1.0)
		for i in rows.size():
			var row: Dictionary = rows[i]
			var y := HEAD + ROW_H * i
			var mid := y + ROW_H / 2.0
			if row.next:
				draw_rect(Rect2(1, y + 1, size.x - 2, ROW_H - 1), Color(1, 1, 1, 0.12))
			if i > 0:
				draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(1, 1, 1, 0.15), 1.0)
			# The level's circle, as on the line.
			var c := Vector2(16, mid)
			if row.stars >= 0:
				draw_circle(c, 5.0, FILLS[row.stars], true, -1.0, true)
				draw_circle(c, 5.0, GOLD_EDGE if row.stars == 3 else Color.WHITE, false, 1.5, true)
			elif row.next:
				draw_circle(c, 5.5, Color.WHITE, true, -1.0, true)
				draw_circle(c, 5.5, GOOD, false, 2.5, true)
			else:
				draw_circle(c, 3.6, PAPER, true, -1.0, true)
				draw_circle(c, 3.6, LINE, false, 1.5, true)
			var ink := Color.WHITE if row.stars >= 0 or row.next else SOFT
			draw_string(font, Vector2(30, mid + 4), str(row.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
			draw_string(font, Vector2(56, mid + 4), row.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
			# Its stars, or "NEXT".
			if row.next:
				var t := "NEXT"
				var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var pill := Rect2(size.x - 14 - tw - 12, mid - 7, tw + 12, 14)
				var sb := StyleBoxFlat.new()
				sb.bg_color = GOOD
				sb.set_corner_radius_all(8)
				draw_style_box(sb, pill)
				draw_string(font, Vector2(pill.position.x + 6, mid + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
			elif row.stars >= 0:
				for s in 3:
					_star(Vector2(size.x - 52 + s * 16, mid), 6.0, s < row.stars)

	func _star(c: Vector2, r: float, on: bool) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		var loop := pts.duplicate()
		loop.append(pts[0])
		if on:
			draw_colored_polygon(pts, GOLD)
			draw_polyline(loop, GOLD_EDGE, 1.0, true)
		else:
			draw_polyline(loop, Color(1, 1, 1, 0.45), 1.0, true)
