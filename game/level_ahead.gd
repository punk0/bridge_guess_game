extends Node
## Gets the level screen ready while a menu is shown (Home, Worlds, a world's
## intro), so that opening a level feels the same as going on from one level to
## the next: the screen is there at once, and the bridges come one by one
## (level_screen.gd _enter). A child of the menu; a step at a time, loading on
## another thread. level_screen.gd _warm_next does the same for the next level.

const Worlds := preload("res://game/worlds.gd")
const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")
const UI := preload("res://game/ui_kit.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const LEVEL := "res://game/level_screen.tscn"

## The level screen, kept for the session once loaded.
static var _scene: PackedScene

## When the tap that opens a level came (ms), for the timing line that
## level_screen.gd prints in debug builds; -1: not from a tap.
static var tapped := -1

## The world whose level a tap would open; -1: the run in hand's (Continue).
var world := -1

var _step := 0
var _view: GDScript      # world/level_view.gd; not preloaded, as it is part of what takes long
var _place := {}


func _process(_delta: float) -> void:
	match _step:
		0:
			_request()
			_step = 1
		1:
			if _take():
				_step = 2
		2:
			_place = _next_place()
			if _place.is_empty():
				_step = 4
				return
			_view = load("res://world/level_view.gd")
			_view.preload_valley(_place)
			_step = 3
		3:
			if _view.warm(_place):
				_step = 4
		4:
			set_process(false)


## The place of the level that a tap here would open: the run's, or without one
## the world's first.
func _next_place() -> Dictionary:
	var run := Progress.run if world < 0 else Progress.run_in(world)
	var w := Progress.world if world < 0 else world
	var i := 0
	if not run.is_empty() and run.stage != "ended":
		w = int(run.world)
		i = run.results.size() + (1 if run.stage == "result" else 0)
	if not Worlds.built(w):
		return {}
	var key := String(Worlds.LIST[w].key)
	var levels: Array = load("res://world/levels.gd").of(key)
	return load("res://world/scenarios.gd").of(key)[levels[mini(i, levels.size() - 1)].scenario]


static func _request() -> void:
	if _scene == null and ResourceLoader.load_threaded_get_status(LEVEL) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(LEVEL)


## Whether the level screen is loaded (or cannot be loaded this way).
static func _take() -> bool:
	if _scene != null:
		return true
	match ResourceLoader.load_threaded_get_status(LEVEL):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_LOADED:
			_scene = ResourceLoader.load_threaded_get(LEVEL)
	return true


## From a menu into the level screen. If it is still loading (a tap within the
## first moments; 2 s after the app opens on the Sony), a stand-in shows the
## same screen, its four cards covered, until it is there.
static func open(from: Node) -> void:
	if from.has_meta("opening"):
		return
	from.set_meta("opening", true)
	tapped = Time.get_ticks_msec()
	var layer := CanvasLayer.new()
	layer.layer = 100
	from.add_child(layer)
	var stop := Control.new()
	stop.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(stop)
	stop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_request()
	var tree := from.get_tree()
	# Left during its test, a level opens in one go, which holds the screen
	# still for a second: the stand-in first then too, drawn before that.
	var mid_test: bool = Progress.run.stage == "picked"
	if mid_test or not _take():
		layer.add_child(_stand_in(from, mid_test))
	if mid_test:
		for f in 2:
			await RenderingServer.frame_post_draw
	while not _take():
		await tree.process_frame
		if not is_instance_valid(from) or not from.is_inside_tree():
			return
	if _scene != null:
		tree.change_scene_to_packed(_scene)
	else:
		tree.change_scene_to_file(LEVEL)


## The level screen as it opens (level_screen.gd _build_ui and _build_header,
## bridge_strip.gd cover), without loading any of it: keep the two alike.
static func _stand_in(from: Node, mid_test := false) -> Control:
	var root := ColorRect.new()
	root.color = Color("E3E8E4")
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(outer)
	# The header.
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	band.clip_contents = true
	outer.add_child(band)
	var paper := Blueprint.new()
	paper.drawings = false
	band.add_child(paper)
	var pad := _pad(band, 10, 8, 10)
	var hole := UI.top_hole(from)
	if hole.get("side") == "left":
		pad.add_theme_constant_override("margin_left", maxi(10, ceili(hole.right)))
	elif hole.get("side") == "right":
		pad.add_theme_constant_override("margin_right", maxi(10, ceili(from.get_viewport().get_visible_rect().size.x - hole.left)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	pad.add_child(head)
	head.add_child(UI.back_button(func(): pass))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -3)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(titles)
	var run := Progress.run
	var title := UI.label(String(Worlds.LIST[int(run.world)].name).to_upper(), 24, UI.PAPER_INK, true)
	title.clip_text = true
	titles.add_child(title)
	titles.add_child(UI.label("LEVEL %d OF %d" % [Run.level(run) + 1, Worlds.LEVELS], 12, UI.PAPER_SOFT, true))
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(UI.INK, 16, 12, 5))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	pill.add_child(row)
	row.add_child(UI.star(18))
	row.add_child(UI.label(str(Run.score(run)), 18, Color.WHITE, true))
	# The four covered cards.
	var margin := _pad(outer, 10, 8, 10)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)
	for k in 4:
		var card := PanelContainer.new()
		var sb := UI.box(Color("DCEAF0"), 14, 0, 0)
		sb.border_color = Color("D3DAD5")
		sb.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", sb)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.add_child(card)
		var badge := Badge.new()
		badge.letter = "ABCD"[k]
		card.add_child(badge)
	# The footer: the tests' line (empty here) and the button.
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	page.add_child(foot)
	var line := Control.new()
	line.custom_minimum_size = Vector2(0, 30)
	foot.add_child(line)
	var b: Button = UI.chunky("", "green", "flat")
	b.text = "" if mid_test else "Pick a bridge"
	b.px = 18
	b.custom_minimum_size = Vector2(0, 58)
	b.disabled = true
	foot.add_child(b)
	return root


static func _pad(into: Control, sides: int, top: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", sides)
	m.add_theme_constant_override("margin_right", sides)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_bottom", bottom)
	into.add_child(m)
	return m


## A covered card's letter, in its white chip.
class Badge extends Control:
	var letter := ""
	func _draw() -> void:
		var chip := UI.box(Color(1, 1, 1, 0.93), 13, 0, 0)
		chip.shadow_color = Color(0, 0, 0, 0.18)
		chip.shadow_size = 3
		chip.shadow_offset = Vector2(0, 1)
		draw_style_box(chip, Rect2(6, 6, 27, 25))
		var c := Vector2(19.5, 18.5)
		draw_circle(c, 10.5, UI.INK, true, -1.0, true)
		var font: Font = UI._bold()
		var tw := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(c.x - tw / 2.0, c.y + (font.get_ascent(13) - font.get_descent(13)) / 2.0),
			letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
