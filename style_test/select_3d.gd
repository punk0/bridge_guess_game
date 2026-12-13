extends "res://style_test/style_test.gd"
## World select mockup, 3D: each world as a wide card showing a live 3D
## sample of its scene (the style test's sets), in a scrolling list. Locked
## worlds are rendered as dark silhouettes. Urban, Industrial and Mountain
## jungle have no 3D scene yet, so they use their 2D picture.
## Args: grid shows the worlds as a two-column grid of tiles (picture above,
## name and stars below) instead of wide cards; scroll=N scrolls the list
## down N pixels (for screenshots).

const UI := preload("res://style_test/select_ui.gd")
const Art := preload("res://game/world_art.gd")
const Worlds := preload("res://game/worlds.gd")

const CARD_H := 136.0

## The style test set for each world that has one (indices into `styles`).
const SAMPLE := {hills = 5, lab = 8, toy = 10, wasteland = 2, space = 9}

## Camera distance for the grid's narrower pictures (the cards use 8.2).
const GRID_DISTANCE := 7.6

var _scroll: ScrollContainer
var _grid := false


func _ready() -> void:
	_grid = OS.get_cmdline_user_args().has("grid")
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 0)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	page.add_child(UI.header())
	page.add_child(UI.run_banner())

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)
	if _grid:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		list.add_child(grid)
		for i in Worlds.LIST.size():
			grid.add_child(_tile(i))
	else:
		for i in Worlds.LIST.size():
			list.add_child(_card(i))
	var end := Control.new()
	end.custom_minimum_size = Vector2(0, 6)
	list.add_child(end)

	get_viewport().size_changed.connect(_sync_sizes)
	_sync_sizes.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scroll="):
			_set_scroll.call_deferred(int(a.substr(7)))


func _set_scroll(px: int) -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = px


func _card(i: int) -> Control:
	var w: Dictionary = Worlds.LIST[i]
	var open := UI.unlocked(i)
	var card := UI.mask(16)
	card.custom_minimum_size = Vector2(0, CARD_H)

	_picture(i, card, {})

	var shade := UI.Shade.new()
	shade.strength = 0.66 if open else 0.3
	card.add_child(shade)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12 if side != "top" else 10)
	card.add_child(pad)
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	pad.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	if i == UI.OPEN_RUN.world:
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UI.box_style(UI.GOOD, 9, 8, 3))
		tag.add_child(UI.label("Run · level %d" % UI.OPEN_RUN.level, 13, Color.WHITE))
		top.add_child(tag)
	elif open and UI.BEST[i] == 0:
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UI.box_style(UI.GOLD, 9, 8, 3))
		tag.add_child(UI.label("New", 13, UI.INK))
		top.add_child(tag)

	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(mid)
	if not open:
		var need := HBoxContainer.new()
		need.add_theme_constant_override("separation", 8)
		mid.add_child(need)
		var lock := UI.Lock.new()
		lock.col = Color(1, 1, 1, 0.9)
		lock.custom_minimum_size = Vector2(18, 22)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		need.add_child(lock)
		need.add_child(UI.label("★ %d" % w.unlock, 18, Color(1, 1, 1, 0.9)))

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	col.add_child(bottom)
	var fade := Color(1, 1, 1, 1.0 if open else 0.6)
	bottom.add_child(UI.label(str(i + 1), 18, Color(1, 1, 1, 0.7 if open else 0.45), true))
	var name_label := UI.label(w.name, 21, fade, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(name_label)
	if open and UI.BEST[i] > 0:
		bottom.add_child(UI.label("★", 19, UI.GOLD, true))
		bottom.add_child(UI.label("%d" % UI.BEST[i], 21, Color.WHITE, true))
		var of := UI.label("/ %d" % Worlds.STARS_PER_WORLD, 14, Color(1, 1, 1, 0.75), true)
		of.size_flags_vertical = Control.SIZE_SHRINK_END
		bottom.add_child(of)
	return card


## The world's picture, filling `holder`: its 3D set if it has one, else its
## 2D drawing. Dark when locked. `extra` overrides the 3D style (camera).
func _picture(i: int, holder: Control, extra: Dictionary) -> void:
	var w: Dictionary = Worlds.LIST[i]
	var open := UI.unlocked(i)
	if SAMPLE.has(w.key):
		var style: Dictionary = styles[SAMPLE[w.key]].duplicate()
		style.merge(extra, true)
		var view := _make_view(style, holder)
		view.rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not open:
			view.rect.material = Art.dark_material()
		_views.append(view)
	else:
		var art := Art.new()
		art.world = w.key
		art.locked = not open
		holder.add_child(art)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)


## A grid tile: the picture on top, the name and stars below.
func _tile(i: int) -> Control:
	var w: Dictionary = Worlds.LIST[i]
	var open := UI.unlocked(i)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UI.box_style(Color.WHITE if open else Color("D3D9D5"), 14, 6, 6)
	if i == UI.OPEN_RUN.world:
		sb.border_color = UI.GOOD
		sb.set_border_width_all(2)
	tile.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	tile.add_child(col)

	var pic := UI.mask(10)
	pic.custom_minimum_size = Vector2(0, 98)
	col.add_child(pic)
	_picture(i, pic, {distance = GRID_DISTANCE})
	if not open:
		var lock := UI.Lock.new()
		lock.col = Color(1, 1, 1, 0.85)
		lock.custom_minimum_size = Vector2(22, 26)
		pic.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var tag_text := ""
	var tag_col := UI.GOOD
	if i == UI.OPEN_RUN.world:
		tag_text = "Level %d" % UI.OPEN_RUN.level
	elif open and UI.BEST[i] == 0:
		tag_text = "New"
		tag_col = UI.GOLD
	if tag_text != "":
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UI.box_style(tag_col, 8, 7, 2))
		tag.add_child(UI.label(tag_text, 12, Color.WHITE if tag_col == UI.GOOD else UI.INK))
		pic.add_child(tag)
		tag.position = Vector2(6, 6)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -2)
	col.add_child(text)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	text.add_child(name_row)
	name_row.add_child(UI.label(str(i + 1), 15, UI.SOFT))
	name_row.add_child(UI.label(w.name, 15, UI.INK if open else UI.SOFT))
	if not open:
		text.add_child(UI.label("Opens at ★ %d" % w.unlock, 13, UI.SOFT))
	elif UI.BEST[i] == 0:
		text.add_child(UI.label("Not played yet", 13, UI.SOFT))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UI.label("★", 13, UI.GOLD))
		row.add_child(UI.label("%d of %d" % [UI.BEST[i], Worlds.STARS_PER_WORLD], 13, UI.INK))
		text.add_child(row)
	return tile
