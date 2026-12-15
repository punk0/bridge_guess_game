extends Control
## World select: the eight worlds in a two-column grid. Each tile shows a
## still picture of the world's 3D set (rendered once, one world at a time,
## then cached for the session) or, for worlds without a 3D set yet, its 2D
## drawing. Locked worlds are dark silhouettes with the stars they need.
## The header has the total of every world's best run and how far the next
## world is; the open run played last, if any, has a Continue button. Every
## world with an open run has its level on its tile.
##
## A world that opened since the screen was last shown unlocks in front of
## the player: its picture lightens from the silhouette and the lock pops.
##
## Args (for screenshots and tests): demo=71,41,0 sets the best runs,
## run=2,14,27 sets an open run (world number, level, stars), seen=1 says
## how many worlds were open last time (to play the unlock), bg=plain uses the
## plain background instead of the blueprint.

const Art := preload("res://game/world_art.gd")
const Worlds := preload("res://game/worlds.gd")
const Sfx := preload("res://game/sfx.gd")
const Progress := preload("res://game/progress.gd")
const Levels := preload("res://world/levels.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const Pictures := preload("res://game/world_pictures.gd")
const UI := preload("res://game/ui_kit.gd")
const Ahead := preload("res://game/level_ahead.gd")
const Home := preload("res://game/home.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const GOLD := Color("FFB81C")
const GOLD_EDGE := Color("C97A00")
const LOCKED_TILE := Color("D3D9D5")

const PIC_H := 98.0
## The pictures may get this much shorter so the whole page fits the screen
## (Pixel 5: about 5 points each; a shorter screen scrolls at full size).
const PIC_MIN_H := 82.0
## The pictures of worlds with a 3D set, rendered beforehand
## (tools/render_world_tiles.gd): the screen builds no 3D when it opens.
const TILE_PICTURE := "res://assets/worlds/tile_%s.webp"
## The camera is a little closer than in the style test's strips, so the
## bridge fills the tile's narrower picture.
const DISTANCE := 7.6


## How many worlds were open the last time the screen was shown (-1: never).
static var _seen_open := -1
## The pictures' height the page was fitted to last time (-1: not yet), so
## the tiles are built at it and do not move when the fit is measured again.
static var _fit_h := -1.0

var _queue: Array = []        # pictures still to render: {key, rect, style}
var _rendering := false
var _studio: Control          # hidden parent for the SubViewport being rendered
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _tiles: Array = []
var _pics: Array = []
var _scroll: ScrollContainer
var _page_box: MarginContainer
var _fitted := false
var _blueprint := true
## Colours that depend on the background: text on the page, locked tiles.
var _page_ink := INK
var _page_soft := SOFT
var _locked_tile := LOCKED_TILE
var _bar_back := Color("C9D1CC")
var _fresh: Array = []        # worlds opened since last time, to animate
var _unlock_fx := {}          # world index -> {mat, lock}


## The phone's Back button: to the home screen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_home()


func _home() -> void:
	get_tree().change_scene_to_file("res://game/home.tscn")


func _ready() -> void:
	UI.warm_fonts()
	Progress.load_save()
	Sfx.music_for_menu()
	_read_args()
	if Progress.report_pending():
		# A checkpoint's score or a run's summary is still to be seen: the
		# world's intro shows it.
		Progress.world = int(Progress.run.world)
		get_tree().change_scene_to_file.call_deferred("res://game/world_intro.tscn")
		return
	var n_open := 0
	for i in Worlds.LIST.size():
		if Progress.unlocked(i):
			n_open += 1
	if _seen_open >= 0 and n_open > _seen_open:
		_fresh = range(_seen_open, n_open)
	_seen_open = n_open
	add_child(Ahead.new())
	var bg: Control
	if _blueprint:
		bg = Blueprint.new()
		_page_ink = Color.WHITE
		_page_soft = Color("C5D7EE")
		_locked_tile = Color("B9CBE0")
		_bar_back = Color(1, 1, 1, 0.22)
	else:
		bg = ColorRect.new()
		bg.color = BG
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
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", UI.top_clear(self, 18))
	margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	page.add_child(_header())
	var run := Progress.open_run()
	if not run.is_empty():
		page.add_child(_run_banner(run))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for i in Worlds.LIST.size():
		var tile := _tile(i, Progress.open_run(i))
		_tiles.append(tile)
		grid.add_child(tile)
	_scroll = scroll
	_page_box = margin
	if _fit_h < 0.0:
		# The first time, the fit is not known yet: hidden for the one frame
		# it takes to measure, so the tiles are not seen shrinking.
		margin.modulate.a = 0.0

	_make_toast()
	_render_next.call_deferred()
	if not _fresh.is_empty():
		_play_unlocks.call_deferred()


## A page a little taller than the screen: the pictures shorter, so the last
## row is not cut off. One much taller keeps them and scrolls.
## Measured once laid out, before the pictures are drawn at their size.
func _fit_page() -> void:
	_page_box.modulate.a = 1.0
	var rows := ceili(_pics.size() / 2.0)
	if rows == 0:
		return
	var now: float = _pics[0].custom_minimum_size.y
	# How much taller than the screen the page would be at full height.
	var over := _page_box.size.y - _scroll.size.y + rows * (PIC_H - now)
	var h := PIC_H
	if over > 0.0 and over <= rows * (PIC_H - PIC_MIN_H):
		h = floorf(PIC_H - over / rows)
	_fit_h = h
	if h == now:
		return
	for pic in _pics:
		pic.custom_minimum_size.y = h


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("demo="):
			Progress.demo_best = Array(a.substr(5).split(",")).map(func(t): return int(t))
		elif a == "bg=plain":
			_blueprint = false
		elif a.begins_with("seen="):
			_seen_open = int(a.substr(5))
		elif a.begins_with("run="):
			var p := a.substr(4).split(",")
			Progress.demo_run = {world = int(p[0]) - 1, level = int(p[1]), stars = int(p[2])}


# --- Header and run banner ------------------------------------------------------

func _header() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	box.add_child(top)
	# Back to the home screen. "‹" alone, as on the level screen: "‹ Home"
	# did not fit beside the title, music, sound and a three-digit star count.
	top.add_child(UI.back_button(_home))
	var titles := VBoxContainer.new()
	# Taps beside "‹" go to it (BackButton), not to the title.
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_theme_constant_override("separation", -2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_child(UI.label("Worlds", 30, _page_ink, _blueprint))
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(INK, 18, 14, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)
	row.add_child(UI.star(22))
	row.add_child(UI.label(str(Progress.grand_total()), 22, Color.WHITE, true))
	top.add_child(UI.audio_switches())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	top.add_child(gap)
	top.add_child(pill)

	var nx := _next_locked()
	if nx >= 0:
		var w: Dictionary = Worlds.LIST[nx]
		var prev: int = Worlds.LIST[nx - 1].unlock
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var need := HBoxContainer.new()
		need.add_theme_constant_override("separation", 4)
		need.add_child(UI.label("%d more" % (w.unlock - Progress.grand_total()), 13, _page_ink, true))
		need.add_child(UI.star(13))
		need.add_child(UI.label("to open world %d" % (nx + 1), 13, _page_soft))
		line.add_child(need)
		var bar := UI.Bar.new()
		bar.back_col = _bar_back
		bar.value = float(Progress.grand_total() - prev) / float(w.unlock - prev)
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		box.add_child(line)
	return box


func _next_locked() -> int:
	for i in Worlds.LIST.size():
		if not Progress.unlocked(i):
			return i
	return -1


func _run_banner(run: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 14, 14, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var w: Dictionary = Worlds.LIST[run.world]
	# The world on the small line, the level and stars under it: on one line
	# beside Continue they made the page 12 points wider than the Pixel 5.
	text.add_child(UI.label("%s run in progress" % w.name, 13, SOFT))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 0)
	text.add_child(line)
	line.add_theme_constant_override("separation", 4)
	line.add_child(UI.label("Level %d ·" % run.level, 16, INK))
	line.add_child(UI.star(16))
	line.add_child(UI.label("%d" % run.stars, 16, INK, true))
	# The game's green button, as on the world screen, a size smaller.
	var b := UI.chunky("Continue")
	b.px = 18
	b.custom_minimum_size = Vector2(124, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_continue.bind(run))
	row.add_child(b)
	return p


# --- Tiles -------------------------------------------------------------------

func _tile(i: int, run: Dictionary) -> PanelContainer:
	var w: Dictionary = Worlds.LIST[i]
	var open := Progress.unlocked(i)
	var best := Progress.world_best(i)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UI.box(Color.WHITE if open else _locked_tile, 14, 6, 6)
	if open:
		sb.shadow_color = Color(0.1, 0.18, 0.14, 0.16)
		sb.shadow_size = 7
		sb.shadow_offset = Vector2(0, 3)
	if not run.is_empty():
		sb.border_color = UI.BUTTON_GREEN
		sb.set_border_width_all(2)
	tile.add_theme_stylebox_override("panel", sb)
	tile.gui_input.connect(_on_tile_input.bind(i))
	tile.resized.connect(func(): tile.pivot_offset = tile.size / 2.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(col)

	var pic := Panel.new()
	pic.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 10, 0, 0))
	pic.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(0, PIC_H if _fit_h < 0.0 else _fit_h)
	_pics.append(pic)
	col.add_child(pic)
	var fx: ShaderMaterial = null
	if i in _fresh:
		fx = Art.dark_material().duplicate()
		fx.set_shader_parameter("pop", 0.0 if Worlds.LIST[i].key in Pictures.RELIT or Pictures.STILLS.has(Worlds.LIST[i].key) else 1.0)
		_unlock_fx[i] = {mat = fx}
	_picture(i, pic, open, fx)
	if not open or fx != null:
		var lock := UI.Lock.new()
		lock.col = Color(1, 1, 1, 0.85)
		lock.custom_minimum_size = Vector2(22, 26)
		pic.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		if fx != null:
			_unlock_fx[i].lock = lock
	var tag := ""
	var tag_col := UI.BUTTON_GREEN
	if not run.is_empty():
		tag = "Level %d" % run.level
	elif open and best == 0:
		tag = "New"
		tag_col = GOLD
	if tag != "":
		var t := PanelContainer.new()
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_theme_stylebox_override("panel", UI.box(tag_col, 8, 7, 2))
		t.add_child(UI.label(tag, 12, Color.WHITE if tag_col == UI.BUTTON_GREEN else INK))
		pic.add_child(t)
		t.position = Vector2(6, 6)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(text)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	text.add_child(name_row)
	name_row.add_child(UI.label(str(i + 1), 15, SOFT))
	name_row.add_child(UI.label(w.name if open else "Locked", 15, INK if open else SOFT, open))
	if not open:
		var need := HBoxContainer.new()
		need.add_theme_constant_override("separation", 4)
		need.add_child(UI.label("Opens at", 13, SOFT))
		need.add_child(UI.star(13, true))
		need.add_child(UI.label(str(w.unlock), 13, SOFT))
		text.add_child(need)
	elif best == 0:
		text.add_child(UI.label("Not played yet", 13, SOFT))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.add_child(UI.star(17))
		row.add_child(UI.label(str(best), 17, INK, true))
		var of := UI.label("of %d" % Worlds.STARS_PER_WORLD, 13, SOFT)
		row.add_child(of)
		if best >= Worlds.STARS_PER_WORLD:
			row.add_child(UI.label("Perfect", 13, GOLD_EDGE, true))
		text.add_child(row)
	return tile


## The world's picture in `holder`: a still of its 3D set, or its 2D drawing.
## `fx`, if given, is the material a newly opened world starts dark with.
func _picture(i: int, holder: Control, open: bool, fx: ShaderMaterial = null) -> void:
	var w: Dictionary = Worlds.LIST[i]
	var style := Pictures.style(w.key, DISTANCE)
	var mat: ShaderMaterial = fx if fx != null else (Art.pop_material() if open else Art.dark_material())
	if open and fx == null and (w.key in Pictures.RELIT or Pictures.STILLS.has(w.key)):
		mat = null
	if style.is_empty() and not Pictures.STILLS.has(w.key):
		var art := Art.new()
		art.world = w.key
		holder.add_child(art)
		art.material = mat
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		return
	if w.key == "hills":
		# Green hills: the home screen's picture, cropped around its bridge.
		var thumb := TextureRect.new()
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.material = mat
		thumb.texture = Home.thumbnail()
		holder.add_child(thumb)
		thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
		return
	if ResourceLoader.exists(TILE_PICTURE % w.key):
		# Rendered beforehand.
		var pre := TextureRect.new()
		pre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pre.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pre.material = mat
		pre.texture = load(TILE_PICTURE % w.key)
		holder.add_child(pre)
		pre.set_anchors_preset(Control.PRESET_FULL_RECT)
		return
	var under := ColorRect.new()
	under.color = style.bg
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.material = mat
	holder.add_child(under)
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	rect.texture = Pictures.cached("tile:" + w.key)
	holder.add_child(rect)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_queue.append({key = w.key, rect = rect, style = style})


## Renders the queued pictures one at a time: build the set in a hidden
## SubViewport at the picture's pixel size, let it settle for a few frames,
## copy the image, free the viewport. A picture already rendered this session
## comes from the cache.
func _render_next() -> void:
	if _rendering:
		return
	_rendering = true
	if not _fitted:
		_fitted = true
		await get_tree().process_frame
		_fit_page()
		await get_tree().process_frame
	while not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		var rect: TextureRect = job.rect
		if not is_instance_valid(rect):
			continue
		await get_tree().process_frame
		var px := Vector2i((rect.size * get_viewport().get_final_transform().get_scale()).round())
		px = px.max(Vector2i(2, 2))
		var name: String = "tile:" + job.key
		var old: ImageTexture = Pictures.cached(name)
		var tex: ImageTexture = await Pictures.render(_studio, name, job.style, px)
		if tex == old or tex == null or not is_instance_valid(rect):
			continue
		rect.texture = tex
		rect.modulate.a = 0.0
		create_tween().tween_property(rect, "modulate:a", 1.0, 0.25)
	_rendering = false


# --- Unlocking -------------------------------------------------------------------

## Newly opened worlds lighten from their silhouette one after another, and
## their lock grows and fades.
func _play_unlocks() -> void:
	await get_tree().create_timer(0.5).timeout
	var names: Array = []
	for i in _fresh:
		var fx: Dictionary = _unlock_fx[i]
		var lock: Control = fx.lock
		lock.pivot_offset = lock.size / 2.0
		var t := create_tween().set_parallel()
		t.tween_property(lock, "scale", Vector2(1.6, 1.6), 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(lock, "modulate:a", 0.0, 0.35)
		t.tween_property(fx.mat, "shader_parameter/amount", 0.0, 0.9).set_delay(0.15)
		var tile: Control = _tiles[i]
		var pulse := create_tween()
		pulse.tween_property(tile, "scale", Vector2(1.05, 1.05), 0.18).set_delay(0.2)
		pulse.tween_property(tile, "scale", Vector2.ONE, 0.25)
		names.append(Worlds.LIST[i].name)
		await get_tree().create_timer(0.45).timeout
	_show_toast("%s %s open!" % [" and ".join(names), "is" if names.size() == 1 else "are"])


# --- Taps ---------------------------------------------------------------------

var _press_at := Vector2.ZERO


## A tap is a press and release without much movement (a drag scrolls).
func _on_tile_input(event: InputEvent, i: int) -> void:
	var pressed: bool
	var pos: Vector2
	if event is InputEventScreenTouch:
		pressed = event.pressed
		pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = event.position
	else:
		return
	var tile: Control = _tiles[i]
	if pressed:
		_press_at = pos
		create_tween().tween_property(tile, "scale", Vector2(0.97, 0.97), 0.06)
		return
	create_tween().tween_property(tile, "scale", Vector2.ONE, 0.1)
	if pos.distance_to(_press_at) < 12.0:
		_open_world(i)


func _open_world(i: int) -> void:
	var w: Dictionary = Worlds.LIST[i]
	if not Progress.unlocked(i):
		_shake(_tiles[i])
		_show_toast("World %d opens at ★ %d. You have ★ %d." % [i + 1, w.unlock, Progress.grand_total()])
	elif not Worlds.built(i):
		_show_toast("%s is coming soon." % w.name)
	else:
		Progress.world = i
		get_tree().change_scene_to_file("res://game/world_intro.tscn")


func _continue(run: Dictionary) -> void:
	if not Worlds.built(run.world):
		_show_toast("%s is coming soon." % Worlds.LIST[run.world].name)
		return
	Ahead.open(self)


func _shake(c: Control) -> void:
	var t := create_tween()
	for dx in [-6.0, 6.0, -4.0, 4.0, 0.0]:
		t.tween_property(c, "rotation", deg_to_rad(dx * 0.25), 0.04)


func _make_toast() -> void:
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", UI.box(Color(INK, 0.92), 12, 14, 10))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label = UI.label("", 14, Color.WHITE)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.size.x) / 2.0, size.y - _toast.size.y - 28.0)
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)


