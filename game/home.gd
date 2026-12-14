extends Control
## The home screen, the game's first screen: its name, a picture of a level,
## one big green button (Continue the open run, or Play), then Worlds, How to
## play and Settings. Music and sound switches at the top, as on Worlds.
## The phone's Back here closes the game. The level's valley fills the
## screen, the name and buttons over it (chosen over blueprint paper with a
## framed picture, 14 December 2026).

const UI := preload("res://game/ui_kit.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const Progress := preload("res://game/progress.gd")
const Worlds := preload("res://game/worlds.gd")
const Sfx := preload("res://game/sfx.gd")
const View3D := preload("res://world/level_view.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")

const NAME := "Bridge Guess"         # until the game has its name
const TAGLINE := "Pick the bridge that holds"
const INK := Color("1E2328")
## The camera for the full-screen valley: yaw and pitch (degrees), distance
## (times the level card's), and how far above the card's target it aims.
const VIEW_3D := [22.0, 19.0, 1.2, -0.9]
## The level on show: the brook (the first valley) with an all-timber
## Warren truss above the deck.
const SCENE := 0
const BRIDGE := "brook-0214f4d9"
var _view: Control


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


func _build() -> void:
	# Blueprint paper under the valley until it is drawn and fades in.
	var bp := Blueprint.new()
	bp.drawings = false
	bp.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bp)
	_view = _make_view()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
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
	_show_view.call_deferred()


func _top_row() -> HBoxContainer:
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
	top.add_child(pill)
	top.add_child(_grow(true))
	top.add_child(UI.audio_switches())
	return top


func _title() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := UI.label(NAME, 46, Color.WHITE, true)
	var tag := UI.label(TAGLINE, 17, Color.WHITE)
	for l in [name_l, tag]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.12, 0.25, 0.75))
		l.add_theme_constant_override("outline_size", 8 if l == name_l else 5)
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


# --- The level picture ----------------------------------------------------------

func _pool_path(i: int) -> String:
	return "res://designs/hills/%s_pool.json" % String(Scenarios.HILLS[i].name).to_lower().replace(" ", "_")


func _make_view() -> Control:
	var v := View3D.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.modulate.a = 0.0
	return v


## Builds the bridge, frames it and fades the picture in once it is drawn.
func _show_view() -> void:
	var v = _view
	if v == null:
		return
	await get_tree().process_frame
	if not is_instance_valid(v):
		return
	# Its level only now that it has a size and its camera (setting it
	# earlier aims a camera that is not there yet).
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_pool_path(SCENE)))
	v.data = Scenarios.HILLS[SCENE]
	v.design = pool.designs[0]
	for d in pool.designs:
		if d.id == BRIDGE:
			v.design = d
	v.sim = Builder.build(v.data, v.design)
	v._fit()
	for i in 3:
		await get_tree().process_frame
	if not is_instance_valid(v):
		return
	v._place_camera(1.0)
	v.look_from(VIEW_3D[0], VIEW_3D[1], VIEW_3D[2], VIEW_3D[3])
	await RenderingServer.frame_post_draw
	if is_instance_valid(v):
		v.create_tween().tween_property(v, "modulate:a", 1.0, 0.35)


# --- Actions ---------------------------------------------------------------------

func _continue(run: Dictionary) -> void:
	if Worlds.LIST[run.world].key != "hills":
		UI.toast(self, "%s is coming soon." % Worlds.LIST[run.world].name)
		return
	UI.open_level(self)


func _play() -> void:
	var i := clampi(Progress.world, 0, Worlds.LIST.size() - 1)
	if Worlds.LIST[i].key != "hills" or not Progress.unlocked(i):
		i = 0
	Progress.world = i
	get_tree().change_scene_to_file("res://game/world_intro.tscn")


func _to_worlds() -> void:
	get_tree().change_scene_to_file("res://game/world_select.tscn")


func _how_to_play() -> void:
	UI.toast(self, "How to play is coming soon.")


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
