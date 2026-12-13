extends "res://style_test/style_test.gd"
## World select mockup, 3D: each world as a wide card showing a live 3D
## sample of its scene (the style test's sets), in a scrolling list. Locked
## worlds are rendered as dark silhouettes. Urban, Industrial and Mountain
## jungle have no 3D scene yet, so they use their 2D picture.
## Args: scroll=N scrolls the list down N pixels (for screenshots).

const UI := preload("res://style_test/select_ui.gd")
const Art := preload("res://game/world_art.gd")
const Worlds := preload("res://game/worlds.gd")

const CARD_H := 136.0

## The style test set for each world that has one (indices into `styles`).
const SAMPLE := {hills = 5, lab = 8, toy = 10, wasteland = 2, space = 9}

var _scroll: ScrollContainer


func _ready() -> void:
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

	if SAMPLE.has(w.key):
		var view := _make_view(styles[SAMPLE[w.key]], card)
		view.rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not open:
			view.rect.material = Art.dark_material()
		_views.append(view)
	else:
		var art := Art.new()
		art.world = w.key
		art.locked = not open
		card.add_child(art)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)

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
