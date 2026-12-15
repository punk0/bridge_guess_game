extends Control
## The home screen, the game's first screen: its name, a picture of a level,
## one big green button (Continue the open run, or Play), then Worlds, How to
## play and Settings. Music and sound switches at the top, as on Worlds.
## The phone's Back here closes the game. A level's valley fills the
## screen, the name and buttons over it (chosen over blueprint paper with a
## framed picture, 14 December 2026): a picture rendered beforehand by
## tools/render_home_bg.gd, so the screen shows at once with no 3D running.

const UI := preload("res://game/ui_kit.gd")
const Ahead := preload("res://game/level_ahead.gd")
const Progress := preload("res://game/progress.gd")
const Worlds := preload("res://game/worlds.gd")
const Sfx := preload("res://game/sfx.gd")

const NAME := "Bridge Guess"         # until the game has its name
const TAGLINE := "Pick the bridge that holds"
const INK := Color("1E2328")
## The picture, and what tools/render_home_bg.gd renders into it.
const PICTURE := "res://assets/home/hills.webp"
## The part of the picture around the bridge: the world's thumbnail on
## Worlds and the world screen's stand-in (in the picture's pixels; measure
## again if the picture is rendered anew).
const BRIDGE_CROP := Rect2(54, 620, 1260, 630)
## The camera for the full-screen valley: yaw and pitch (degrees), distance
## (times the level card's), and how far above the card's target it aims.
const VIEW_3D := [22.0, 23.0, 1.2, -0.5]
## The level on show: the brook (the first valley) with an all-timber
## Warren truss above the deck.
const SCENE := 0
const BRIDGE := "brook-0214f4d9"


## The picture cropped around the bridge (BRIDGE_CROP).
static func thumbnail() -> Texture2D:
	var t := AtlasTexture.new()
	t.atlas = load(PICTURE)
	t.region = BRIDGE_CROP
	return t


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _ready() -> void:
	UI.warm_fonts()
	Progress.load_save()
	Sfx.music_for_menu()
	if Progress.report_pending():
		# A checkpoint's score or a run's summary is still to be seen: the
		# world's intro shows it.
		Progress.world = int(Progress.run.world)
		get_tree().change_scene_to_file.call_deferred("res://game/world_intro.tscn")
		return
	_build()
	ResourceLoader.load_threaded_request(WORLDS_SCENE)
	add_child(Ahead.new())


## Worlds, loaded in the background while Home is shown (it took 0.4 s on the
## Pixel 5 when loaded on the tap).
const WORLDS_SCENE := "res://game/world_select.tscn"


func _build() -> void:
	# The picture covers the screen: the full height on narrow phones (the
	# sides cut), the full width on wider ones (top and bottom cut).
	var pic := TextureRect.new()
	pic.texture = load(PICTURE)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(pic)
	var shade := Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", UI.top_clear(self, 18))
	margin.add_theme_constant_override("margin_bottom", 26)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(page)

	page.add_child(_top_row())
	page.add_child(_title())
	page.add_child(_grow())
	_buttons(page)


func _top_row() -> Control:
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(INK, 18, 14, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)
	row.add_child(UI.star(22))
	row.add_child(UI.label(str(Progress.grand_total()), 22, Color.WHITE, true))
	# Where Worlds has them: the music and sound switches, then the stars at
	# the right, the row as tall as Worlds' (its "‹" and title) and as close
	# to the edge (14 there, 18 on this page).
	top.add_child(_grow(true))
	top.add_child(UI.audio_switches())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	top.add_child(gap)
	top.add_child(pill)
	var back := UI.back_button(func(): pass)
	var title := UI.label("Worlds", 30, Color.WHITE, true)
	top.custom_minimum_size.y = maxf(back.get_combined_minimum_size().y, title.get_combined_minimum_size().y)
	back.free()
	title.free()
	var edge := MarginContainer.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_constant_override("margin_right", -4)
	edge.add_child(top)
	return edge


func _title() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := UI.label(NAME, 46, Color.WHITE, true)
	var tag := UI.label(TAGLINE, 17, Color.WHITE)
	for l in [name_l, tag]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.12, 0.25))
		l.add_theme_constant_override("outline_size", 14 if l == name_l else 5)
		box.add_child(l)
	box.add_child(_gap(4))
	return box


func _buttons(page: VBoxContainer) -> void:
	var run := Progress.open_run()
	var go := UI.chunky("Continue" if not run.is_empty() else "Play")
	go.px = 26
	go.custom_minimum_size = Vector2(0, 80)
	if run.is_empty():
		go.sub = Worlds.LIST[clampi(Progress.world, 0, Worlds.LIST.size() - 1)].name
		go.pressed.connect(_play)
	else:
		go.sub = "%s · Level %d · ★ %d" % [Worlds.LIST[run.world].name, run.level, run.stars]
		go.pressed.connect(_continue.bind(run))
	page.add_child(go)
	for item in [["Worlds", _to_worlds], ["How to play", _how_to_play], ["Settings", _to_settings]]:
		var b := UI.chunky(item[0], "green", "paper")
		b.px = 20
		b.custom_minimum_size = Vector2(0, 56)
		b.pressed.connect(item[1])
		page.add_child(b)


# --- Actions ---------------------------------------------------------------------

func _continue(run: Dictionary) -> void:
	if not Worlds.built(run.world):
		UI.toast(self, "%s is coming soon." % Worlds.LIST[run.world].name)
		return
	Ahead.open(self)


func _play() -> void:
	var i := clampi(Progress.world, 0, Worlds.LIST.size() - 1)
	if not Worlds.built(i) or not Progress.unlocked(i):
		i = 0
	Progress.world = i
	get_tree().change_scene_to_file("res://game/world_intro.tscn")


func _to_worlds() -> void:
	var packed := ResourceLoader.load_threaded_get(WORLDS_SCENE) as PackedScene
	if packed:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(WORLDS_SCENE)


func _how_to_play() -> void:
	get_tree().change_scene_to_file("res://game/how_to_play.tscn")


func _to_settings() -> void:
	get_tree().change_scene_to_file("res://game/settings.tscn")


# --- Small pieces ---------------------------------------------------------------

func _gap(h: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _grow(across := false) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if across:
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return g


## Darker at the top and bottom of the full-screen valley, so the name and
## the switches read over the sky and the buttons sit on a calmer ground.
class Shade extends Control:
	const DEEP := Color(0.04, 0.12, 0.25)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _band(y0: float, y1: float, a0: float, a1: float) -> void:
		var c0 := Color(DEEP, a0)
		var c1 := Color(DEEP, a1)
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]),
			PackedColorArray([c0, c0, c1, c1]))

	func _draw() -> void:
		_band(0, size.y * 0.28, 0.55, 0.0)
		_band(size.y * 0.55, size.y, 0.0, 0.6)
