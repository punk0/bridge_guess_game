extends Control
## World select mockup, 2D: the eight worlds as flat drawn pictures in a
## two-column grid. Locked worlds are dark silhouettes with the stars they
## need. Progress is made up (style_test/select_ui.gd).

const UI := preload("res://style_test/select_ui.gd")
const Art := preload("res://game/world_art.gd")
const Worlds := preload("res://game/worlds.gd")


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
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	page.add_child(UI.header())
	page.add_child(UI.run_banner())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(grid)
	for i in Worlds.LIST.size():
		grid.add_child(_tile(i))


func _tile(i: int) -> Control:
	var w: Dictionary = Worlds.LIST[i]
	var open := UI.unlocked(i)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := UI.box_style(Color.WHITE if open else Color("D3D9D5"), 14, 6, 6)
	if i == UI.OPEN_RUN.world:
		sb.border_color = UI.GOOD
		sb.set_border_width_all(2)
	tile.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	tile.add_child(col)

	var pic := UI.mask(10)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.custom_minimum_size = Vector2(0, 84)
	col.add_child(pic)
	var art := Art.new()
	art.world = w.key
	art.locked = not open
	pic.add_child(art)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	if not open:
		var lock := UI.Lock.new()
		lock.col = Color(1, 1, 1, 0.85)
		lock.custom_minimum_size = Vector2(22, 26)
		pic.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	if i == UI.OPEN_RUN.world:
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UI.box_style(UI.GOOD, 8, 7, 2))
		tag.add_child(UI.label("Level %d" % UI.OPEN_RUN.level, 12, Color.WHITE))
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
		text.add_child(UI.label("New", 13, UI.GOOD))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UI.label("★", 13, UI.GOLD))
		row.add_child(UI.label("%d of %d" % [UI.BEST[i], Worlds.STARS_PER_WORLD], 13, UI.INK))
		text.add_child(row)
	return tile
