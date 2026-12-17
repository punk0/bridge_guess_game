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
## It is also the run's score screen (docs/rules.md, sections 3 and 7a). After
## a checkpoint whose target was reached, and when a run has ended (after
## level 30, or at a missed target), a banner under the world's
## name says what happened with the run's stars; the run line shows every
## level's result; and under it are the stars per ten levels and, for a
## checkpoint, the free replay earned and the next target, or for a finished
## run how far it was from 90, its longest 3-star streak and the best run.
## The buttons are then Continue, or Restart and Worlds.
##
## Args (for screenshots and tests): track=3,2,3,... sets the stars of the
## levels played so far (an open run), full / compact force the materials
## view,
## confirm presses Restart to show its confirmation,
## btn=gold draws the main button gold instead of green, look=game|soft|paper|flat
## picks the button look (ui_kit.gd), scroll=N scrolls down,
## report=pass|pass2|fail|complete|best shows a made-up run's score.

const Worlds := preload("res://game/worlds.gd")
const Sfx := preload("res://game/sfx.gd")
const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")
const Pictures := preload("res://game/world_pictures.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const UI := preload("res://game/ui_kit.gd")
const Ahead := preload("res://game/level_ahead.gd")
const Home := preload("res://game/home.gd")
const LastBridge := preload("res://game/last_bridge.gd")

const HERO_H := 168.0
const HERO_DISTANCE := 7.6

const SUBTITLE := {
	hills = "FARMLAND · RIVERS · GORGES",
	industrial = "MILLS · CANALS · RAILWAYS",
	toy = "SHELVES · RUGS · TOY TRAINS",
	jungle = "WATERFALLS · TEMPLES · TERRACES",
}
const BLURB := {
	hills = "Farmland, rivers and gorges: ten crossings, three times each.",
	industrial = "Mills, canals and railways: ten crossings, three times each.",
	toy = "Shelves, rugs and toy trains: ten crossings, three times each.",
	jungle = "Waterfalls, temples and terraces: ten crossings, three times each.",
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
	industrial = [
		["light", "Timber", "both", "Light"],
		["strong", "Wrought iron", "both", "Strong"],
		["pull", "Chain", "tension", "Lightest"],
		["push", "Brick", "compression", "Strongest"],
	],
	toy = [
		["light", "Lolly sticks", "both", "Light"],
		["strong", "Plastic", "both", "Strong"],
		["pull", "Yarn", "tension", "Lightest"],
		["push", "Toy blocks", "compression", "Strongest"],
	],
	jungle = [
		["light", "Bamboo", "both", "Light"],
		["strong", "Logs", "both", "Strong"],
		["pull", "Rope", "tension", "Lightest"],
		["push", "Dry stone", "compression", "Strongest"],
	],
}

## Worlds whose intro the player has seen this session (folds the materials).
static var _visited := {}
static var _tech_font: FontVariation

var _studio: Control
var _hero_rect: TextureRect
var _materials_box: VBoxContainer
var _scroll: ScrollContainer
var _force := ""
var _btn_colour := "green"
## The "drawing sheet" layout (the default; arg `cards` shows the earlier
## layout with the three run cards): the screen reads as the
## world's first drawing sheet, as Hitman GO frames levels as boxes and Mini
## Metro borrows the transit map: the picture is a framed view, the name and
## best run sit in a title block, and the run is drawn as a metro line.
var _sheet := true
var _confirm: Control
## "checkpoint" or "ended" when the screen is showing a run's score; else "".
var _report := ""


func _ready() -> void:
	Progress.load_save()
	Sfx.music_for_menu()
	_read_args()
	if Progress.report_pending():
		# A checkpoint was reached or the run has ended: this is its score screen.
		Progress.world = int(Progress.run.world)
		_report = Progress.run.stage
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
	# A slim bar at the right while the page is taller than the screen, so the
	# part under the buttons reads as there to scroll to.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 4
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := UI.box(Color(1, 1, 1, 0.35), 2, 0, 0)
		g.content_margin_left = 0
		g.content_margin_right = 0
		bar.add_theme_stylebox_override(state, g)
	add_child(scroll)
	_scroll = scroll
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", UI.top_clear(self, 10))
	margin.add_theme_constant_override("margin_bottom", 130)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	page.add_child(_top_row())
	page.add_child(_hero(w))
	if _sheet:
		page.add_child(_title_block(w))
		if _report != "":
			page.add_child(_result_banner())
		page.add_child(_metro_run(w))
	else:
		page.add_child(_run_road(w))
	_materials_box = VBoxContainer.new()
	_materials_box.add_theme_constant_override("separation", 8)
	page.add_child(_materials_box)
	# Folded once seen, after a checkpoint or a run's end, and while a run is
	# open here (the run's map then takes the room).
	var folded := _visited.has(w.key) or _report != "" or not _run_here().is_empty()
	if _force != "":
		folded = _force == "compact"
	if _report == "ended":
		pass
	elif folded:
		_materials_box.add_child(_folded_row(w))
	else:
		_fill_materials(w)
	_visited[w.key] = true

	_let_drags_through(page)

	var footer := _footer()
	add_child(footer)
	var ahead := Ahead.new()
	ahead.world = Progress.world
	add_child(ahead)
	_render_hero.call_deferred(w)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scroll="):
			_scroll_later.call_deferred(scroll, int(a.substr(7)))
	if "confirm" in OS.get_cmdline_user_args():
		var second := footer.find_child("Second", true, false) as Button
		if second:
			second.pressed.emit()




## A drag that starts anywhere on the page scrolls it: every part that is not
## a button passes touches on to the scroll, instead of keeping them.
func _let_drags_through(n: Node) -> void:
	for c in n.get_children():
		if c is Control and c.mouse_filter == Control.MOUSE_FILTER_STOP and not c is BaseButton:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
		_let_drags_through(c)


func _scroll_later(scroll: ScrollContainer, to: int) -> void:
	for f in 3:
		await get_tree().process_frame
	scroll.scroll_vertical = to


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("track="):
			Progress.saving = false
			Progress.run = Run.start(Progress.world)
			for part in a.substr(6).split(","):
				Progress.run.results.append(int(part))
		elif a.begins_with("report="):
			_demo_report(a.substr(7))
		elif a == "full" or a == "compact":
			_force = a
		elif a == "cards":
			_sheet = false
		elif a.begins_with("look="):
			UI.default_look = a.substr(5)
		elif a.begins_with("btn="):
			_btn_colour = a.substr(4)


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
	# "‹" alone, as on Worlds and the level screen.
	top.add_child(UI.back_button(_to_worlds))
	var gap := Control.new()
	# Taps beside "‹" go to it (BackButton), not to the space after it.
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	top.add_child(UI.audio_switches())
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(6, 0)
	top.add_child(gap2)
	top.add_child(pill)
	return top


## The hero picture's 3D style: the tile's scene and light (world_pictures.gd),
## seen a little more from above. No extra colour boost on top: it made the
## lit grass neon.
func _hero_style(key: String) -> Dictionary:
	var style := Pictures.style(key, HERO_DISTANCE)
	if style.is_empty():
		return style
	style.pitch = 24.0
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
	# The first time in a session the picture takes a second to build: until
	# then, the world's tile picture (already made for the world select),
	# cropped to fill the frame.
	# Green hills' tile is the home screen's picture, cropped.
	var tile: Texture2D = Home.thumbnail() if w.key == "hills" else Pictures.cached("tile:" + w.key)
	if Pictures.STILLS.has(w.key):
		tile = load(Pictures.STILLS[w.key])
	# The last bridge the player picked here, once there is one.
	var last := LastBridge.picture(w.key)
	if last != null:
		tile = last
	if tile != null and (last != null or Pictures.cached("hero3:" + w.key) == null):
		var stand_in := TextureRect.new()
		stand_in.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stand_in.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		stand_in.texture = tile
		hero.add_child(stand_in)
		stand_in.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_rect = TextureRect.new()
	_hero_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_rect.texture = Pictures.cached("hero3:" + w.key) if last == null else null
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
	if w.key == "hills" or Pictures.STILLS.has(w.key) or LastBridge.picture(w.key) != null:
		# Green hills: the home screen's picture, cropped around its bridge
		# (the stand-in above already shows it); nothing to render.
		return
	var style := _hero_style(w.key)
	if style.is_empty():
		var art := preload("res://game/world_art.gd").new()
		art.world = w.key
		_hero_rect.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	# The screen drawn first (twice: on screen) so the tap that opened it is
	# answered at once; the picture is built after.
	if Pictures.cached("hero3:" + w.key) == null:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	else:
		await get_tree().process_frame
	if not is_instance_valid(_hero_rect):
		return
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
	var rule := UI.label("Reach the ★ on each flag to go on. You start with a free retry, and each flag you pass earns another.", 13, UI.PAPER_SOFT)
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
	if not run.is_empty() and _report != "ended":
		var so_far := UI.label("  ★ %d SO FAR" % run.stars, 13, Color.WHITE)
		so_far.add_theme_font_override("font", tech_font())
		head.add_child(so_far)
	var metro := Metro.new()
	metro.targets = w.checkpoints
	metro.stars = _played_stars()
	metro.font = tech_font()
	# Before a run starts there is nothing to show at each stop: the short
	# line, numbered only at its ends.
	metro.compact = run.is_empty()
	metro.over = _report == "ended"
	metro.custom_minimum_size = Vector2(0, 122 if metro.compact else 192)
	col.add_child(metro)
	var lines := ["Reach each ★ target to go on. You start with a free retry, and each target gives another."]
	if _report != "":
		lines = _report_lines()
	if _report != "ended" and not run.is_empty():
		# The run's retries, as under the level screen's cards.
		var retries := _retries_line()
		if retries != "":
			lines.append(retries)
	for i in lines.size():
		var bright: bool = (_report != "" and i == 0) or String(lines[i]).begins_with("Retries:")
		var line := UI.label(lines[i], 13, Color.WHITE if bright else UI.PAPER_SOFT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(line)
	return col


# --- The run's score: after a checkpoint, and when a run ends ---------------------------

## What happened, with the run's stars: green for a target reached or a
## finished run, red for a missed target. (A run that ended because another
## was started is not shown here; it is dark if it ever is.)
func _result_banner() -> Control:
	var run: Dictionary = Progress.run
	var score := Run.score(run)
	var title := "Target reached"
	var text := ""
	var colour := Metro.GOOD
	if _report == "checkpoint":
		var k := int(run.checkpoint)
		text = "You needed ★ %d by level %d." % [int(run.settings.checkpoints[k]), int(run.settings.checkpoint_levels[k])]
	else:
		match run.ended:
			"complete":
				title = "Run complete"
				text = "All %d levels played." % int(run.settings.levels)
			"checkpoint":
				var m := Run.missed(run)
				title = "Run over"
				text = "You needed ★ %d by level %d." % [m.stars, m.level]
				colour = Metro.BAD
			_:
				title = "Run ended"
				text = "A new run was started after level %d." % Run.level(run)
				colour = UI.INK
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(colour, 10, 14, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	words.add_child(head)
	head.add_child(UI.label(title, 21, Color.WHITE, true))
	if _report == "ended" and score > int(run.get("prev_best", 0)):
		var pill := PanelContainer.new()
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pill.add_theme_stylebox_override("panel", UI.box(UI.GOLD, 10, 8, 1))
		pill.add_child(UI.label("New best!", 13, Color("5A3300"), true))
		head.add_child(pill)
	words.add_child(UI.label(text, 13, Color(1, 1, 1, 0.9)))
	var star := UI.star(26)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	row.add_child(UI.label(str(score), 34, Color.WHITE, true))
	return panel


## Under the run line: the stars per ten levels, then what comes next (after
## a checkpoint) or how the run compares (once it has ended).
func _report_lines() -> Array:
	var run: Dictionary = Progress.run
	var score := Run.score(run)
	var scores := Run.set_scores(run)
	var bounds := [0]
	for c in run.settings.checkpoint_levels:
		bounds.append(int(c))
	bounds.append(int(run.settings.levels))
	var played := Run.track(run).size()
	var parts := []
	for i in scores.size():
		if played > bounds[i]:
			parts.append("%d–%d  ★ %d" % [bounds[i] + 1, bounds[i + 1], scores[i]])
	var out := ["Levels  " + "   ·   ".join(parts)] if not parts.is_empty() else []
	if _report == "checkpoint":
		var free := int(run.settings.free_replays)
		var t := Run.target(run)
		out.append("+%d free retr%s. %s" % [free, "y" if free == 1 else "ies",
			"Last stretch: no more targets." if t.is_empty() else "Next target: ★ %d by level %d." % [t.stars, t.level]])
	else:
		var short := Worlds.STARS_PER_WORLD - score
		var prev := int(run.get("prev_best", 0))
		var line := "A perfect run!" if short == 0 else "%d short of a perfect %d." % [short, Worlds.STARS_PER_WORLD]
		line += "  Longest 3-star streak: %d." % Run.streak(run)
		if score <= prev:
			line += "  Best run: ★ %d." % prev
		out.append(line)
	return out


## The open run's retries: free ones held, and the ad ones left in this set
## of ten levels (they come back at each checkpoint).
func _retries_line() -> String:
	var r := Progress.run_in(Progress.world)
	if r.is_empty() or not r.has("settings"):
		return ""
	var at := Run.level(r)
	var set_end := int(r.settings.levels)
	for c in r.settings.checkpoint_levels:
		if at < int(c):
			set_end = int(c)
			break
	var ads := Run.ads_left(r)
	return "Retries: %d free · %d with an ad%s" % [int(r.free), ads,
		(" up to level %d" % set_end) if ads > 0 and set_end < int(r.settings.levels) else ""]


## For screenshots: a made-up run at its score screen.
func _demo_report(kind: String) -> void:
	Progress.saving = false
	Progress.best_runs[Progress.world] = 58
	var plays := {
		"pass": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2],
		"pass2": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2],
		"fail": [1, 2, 1, 0, 2, 2, 3, 0, 1, 2],
		"complete": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2, 1, 2, 3, 0, 2, 1, 3, 2, 2, 1],
		"best": [3, 3, 3, 3, 2, 2, 3, 3, 3, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2, 3, 2, 3, 3, 2, 1, 3, 2, 2, 3],
	}
	var s := Run.start(Progress.world)
	for v in plays.get(kind, plays["pass"]):
		if s.stage == "checkpoint":
			Run.resume(s)
		Run.set_round(s, {stars = [0, 1, 2, 3], designs = []})
		Run.pick(s, v)
		Run.finish(s, v)
		Run.advance(s)
	Progress.run = s
	Progress.commit()


## Back to world select. The score has then been seen: a finished run is
## cleared, and a run at a checkpoint moves on (so world select does not send
## the player back here).
## The phone's Back button: closes an open question, else back to Worlds (as
## the "‹" button). Not while the level is opening.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or has_meta("opening"):
		return
	if _confirm:
		_confirm.queue_free()
		_confirm = null
	else:
		_to_worlds()


func _to_worlds() -> void:
	if _report == "checkpoint":
		Run.resume(Progress.run)
		Progress.commit()
	Progress.clear_run()
	get_tree().change_scene_to_file("res://game/world_select.tscn")


## The open run in this world (or the run that has just ended here), or {}.
func _run_here() -> Dictionary:
	if _report == "ended":
		var r: Dictionary = Progress.run
		return {world = int(r.world), level = Run.level(r), stars = Run.score(r), track = Run.track(r)}
	return Progress.open_run(Progress.world)


## Stars of the levels played in the open run, in order.
func _played_stars() -> Array:
	var out: Array = []
	return _run_here().get("track", out)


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
	_let_drags_through(_materials_box)


## Later visits and open runs: the four materials in one row; tap to open them.
func _folded_row(w: Dictionary) -> Control:
	var row := FoldedRow.new()
	row.roles = MATERIALS.get(w.key, MATERIALS.hills).map(func(m): return m[0])
	row.font = tech_font()
	row.custom_minimum_size = Vector2(0, 48)
	# Opens on a tap: let go where the finger came down (a drag scrolls).
	var down := [Vector2.INF]
	row.gui_input.connect(func(e: InputEvent):
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
			return
		if e.pressed:
			down[0] = e.global_position
		elif down[0] != Vector2.INF and e.global_position.distance_to(down[0]) < 12.0:
			down[0] = Vector2.INF
			_fill_materials(w)
			_show_bottom())
	return row


## After the materials open: down to the end of the page (the tests), smoothly.
func _show_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var bar := _scroll.get_v_scroll_bar()
	var to := bar.max_value - bar.page
	if to > _scroll.scroll_vertical:
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_property(_scroll, "scroll_vertical", int(to), 0.45)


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
	var go: Button
	if _report == "ended":
		# The run is over, so nothing is lost: no confirmation.
		go = UI.chunky("Restart", _btn_colour)
		go.pressed.connect(_new_run)
		box.add_child(go)
		var worlds := UI.button("Worlds", false)
		worlds.pressed.connect(_to_worlds)
		box.add_child(worlds)
	elif not here.is_empty():
		go = UI.chunky("Continue  ·  Level %d" % here.level, _btn_colour)
		go.pressed.connect(_play)
		box.add_child(go)
		var fresh := UI.button("Restart", false)
		fresh.name = "Second"
		fresh.pressed.connect(_ask.bind("Restart this run?",
			"This run ends here and its ★ %d count as its score. You start again at level 1 with new bridges." % here.stars,
			"Restart", _new_run))
		box.add_child(fresh)
	else:
		go = UI.chunky("Start run", _btn_colour)
		go.pressed.connect(_new_run)
		box.add_child(go)
	foot.pad = pad
	return foot


## On to the level screen. From a checkpoint's score screen the run moves on.
func _play() -> void:
	if _report == "checkpoint":
		Run.resume(Progress.run)
		Progress.commit()
	Progress.take_up(Progress.world)
	Ahead.open(self)


## A new run in this world. One open here ends first: its stars are its score.
## Runs in other worlds stay open.
func _new_run() -> void:
	Progress.demo_run = {}
	Progress.start_run(Progress.world)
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


## The pieces' colours in worlds whose materials are not Green hills'.
const PIECE_COLOURS := {
	industrial = {light = Color("6B4E38"), strong = Color("2F6B57"), pull = Color("3B444E"), push = Color("A34E36")},
	toy = {light = Color("DDBB84"), strong = Color("E8432E"), pull = Color("9B5DE5"), push = Color("3FA85A")},
	jungle = {light = Color("C8B45A"), strong = Color("6F4C32"), pull = Color("E2CB98"), push = Color("A0988A")},
}


## A piece of material between two pins, in its colour with a white casing so
## dark pieces read on the blue.
static func _piece(c: CanvasItem, a: Vector2, b: Vector2, role: String, scale: float) -> void:
	const Card := preload("res://style_test/scenario_card.gd")
	var w: float = Card.ROLE_WIDTHS[role] * scale
	c.draw_line(a, b, Color(1, 1, 1, 0.95), w + 3.0, true)
	var key: String = Worlds.LIST[Progress.world].key
	c.draw_line(a, b, PIECE_COLOURS.get(key, Card.ROLE_COLOURS)[role], w, true)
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
		# A long name a little smaller, to stay in its box.
		var px := 16
		while px > 11 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 74.0:
			px -= 1
		draw_string(font, Vector2(68, y + 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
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
		mouse_filter = Control.MOUSE_FILTER_PASS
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


## The run as a metro line on the sheet, in three rows of ten that wind down.
## Every stop has its level number above it; under a played stop are the
## stars it earned (three small stars in a column, gold for each earned), and
## the stop is tinted to match; the line behind played stops is green. The next stop has a
## green ring and NEXT under it; stops ahead are small white rings. The two
## interchanges (after levels 10 and 20) show the stars needed there and,
## under that, how many are still missing, or the stars reached once passed.
## The line ends at a terminus bar and the trophy after level 30.
## `compact` (no run yet): rows closer together, only the first and last stop
## numbered, and the interchanges show only their targets.
class Metro extends Control:
	var compact := false
	var over := false             # the run has ended: no next stop, no targets ahead
	var targets: Array = [16, 34]
	var stars: Array = []
	var font: Font
	const LINE := Color(1, 1, 1, 0.9)
	const SOFT := Color("C5D7EE")
	const PAPER := Color("1F5799")
	const GOOD := Color("2E9E5B")
	const GOOD_TEXT := Color("8BE3A9")
	const BAD := Color("D64535")
	const GOLD := Color("FFB81C")
	const GOLD_EDGE := Color("C97A00")
	const FILLS := [Color("AEB8C2"), Color("FFE3A3"), Color("FFCB5C"), Color("FFB81C")]
	var ROW := 64.0
	var R := 32.0
	var TOP := 24.0

	## The line's points, for each level the index of its point, and the
	## index of the middle of each turn (where the interchanges are).
	func _path() -> Dictionary:
		# The row ends stop short of the turns, leaving room inside each turn
		# for the checkpoint's label beside the stars of levels 10 and 20.
		var xl := R + 12.0
		var xr := size.x - R - 12.0
		# Compact turns are smaller: inset more, so every stop sits where it
		# does on the full line.
		var inset := 20.0 + (32.0 - R)
		var pitch := (xr - xl - 2.0 * inset) / 9.0
		var pts := PackedVector2Array()
		var at: Array = []
		var turn: Array = []
		for row in 3:
			var y := TOP + ROW * row
			for i in 10:
				var k := i if row % 2 == 0 else 9 - i
				pts.append(Vector2(xl + inset + k * pitch, y))
				at.append(pts.size() - 1)
			if row < 2:
				# A half turn down to the next row: round the right end after
				# the first row, round the left end after the second.
				var right := row == 0
				var cx := xr if right else xl
				var mid := -1
				for st in range(1, 24):
					var a := -PI / 2.0 + PI * float(st) / 24.0
					if st == 12:
						mid = pts.size()
					pts.append(Vector2(cx + cos(a) * R * (1.0 if right else -1.0), y + R + sin(a) * R))
				turn.append(mid)
		return {pts = pts, at = at, turn = turn}

	func _draw() -> void:
		if compact:
			ROW = 40.0
			R = 20.0
			TOP = 16.0
		var path := _path()
		var pts: PackedVector2Array = path.pts
		var at: Array = path.at
		var played := stars.size()
		# The whole line thin, then the played part thick and green.
		draw_polyline(pts, Color(1, 1, 1, 0.55), 2.0, true)
		if played > 0:
			# Up to the next stop; for a run that has ended, up to its last level.
			var end: int = at[mini(played - 1 if over else played, 29)]
			draw_polyline(pts.slice(0, end + 1), GOOD, 5.0, true)
		# Terminus bar and trophy after level 30.
		var last: Vector2 = pts[at[29]]
		draw_line(last, last + Vector2(16, 0), Color(1, 1, 1, 0.55), 2.0)
		draw_line(last + Vector2(16, -9), last + Vector2(16, 9), LINE, 4.0)
		_trophy(last + Vector2(32, -2))
		# Stops: number above; stars (or NEXT) below.
		for i in 30:
			var c: Vector2 = pts[at[i]]
			var num := str(i + 1)
			var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var ink := Color.WHITE if i < played or (i == played and not over) else SOFT
			if not compact:
				draw_string(font, Vector2(c.x - nw / 2.0, c.y - 11), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink)
			elif i == 0 or i == 29:
				draw_string(font, Vector2(c.x - nw / 2.0, c.y + 17), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, SOFT)
			if i < played:
				var s: int = stars[i]
				draw_circle(c, 6.0, FILLS[s], true, -1.0, true)
				draw_circle(c, 6.0, GOLD_EDGE if s == 3 else Color.WHITE, false, 1.5, true)
				for k in 3:
					_star(c + Vector2(0, 14 + 8.5 * k), 3.9, k < s)
			elif i == played and not over:
				draw_circle(c, 7.5, Color.WHITE, true, -1.0, true)
				draw_circle(c, 7.5, GOOD, false, 3.0, true)
				if compact:
					continue
				var t := "NEXT"
				var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
				draw_string(font, Vector2(c.x - tw / 2.0, c.y + 20), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, GOOD_TEXT)
			else:
				draw_circle(c, 4.0, PAPER, true, -1.0, true)
				draw_circle(c, 4.0, LINE, false, 1.5, true)
		# Interchanges: the stars needed by then, and how it stands.
		for k in 2:
			var c: Vector2 = pts[path.turn[k]]
			var got := 0
			for i in mini(played, 10 * (k + 1)):
				got += stars[i]
			var done := played >= 10 * (k + 1)
			var current := played >= 10 * k and not done and not over
			var fill := PAPER
			if done:
				fill = GOOD if got >= targets[k] else BAD
			draw_circle(c, 11.0, fill, true, -1.0, true)
			draw_circle(c, 11.0, Color.WHITE, false, 3.0, true)
			_star_solid(c, 6.0, Color.WHITE if done else GOLD)
			var t := str(targets[k])
			var sub := ""
			var sub_col := SOFT
			if done:
				sub = ("✓ " if got >= targets[k] else "✗ ") + str(got)
				sub_col = GOOD_TEXT if got >= targets[k] else Color("FF9A8F")
			elif current:
				sub = "%d MORE" % maxi(0, targets[k] - got) if got < targets[k] else "REACHED"
				sub_col = Color.WHITE
			if compact:
				sub = ""
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			# Inside the turn, beside the circle.
			var right_side := k == 1
			var tx := c.x + 16.0 if right_side else c.x - 16.0 - tw
			var sx := c.x + 16.0 if right_side else c.x - 16.0 - sw
			var ty := c.y + 5.0 if compact else c.y - 1.0
			draw_string(font, Vector2(tx, ty), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
			draw_string(font, Vector2(sx, c.y + 11), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, sub_col)

	func _star(c: Vector2, r: float, on: bool) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.47))
		if on:
			draw_colored_polygon(pts, GOLD)
		else:
			var loop := pts.duplicate()
			loop.append(pts[0])
			draw_polyline(loop, Color(1, 1, 1, 0.4), 1.0, true)

	func _star_solid(c: Vector2, r: float, col: Color) -> void:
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
