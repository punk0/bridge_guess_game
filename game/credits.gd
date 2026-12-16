extends Control
## Credits, from Settings. Made from `assets/CREDITS.md`, the one list of the
## game's outside assets (GAME_PLAN, section 9): a card for each of its headings
## (Music, Vehicles ...), each author with their packs and licences, then the
## Godot Engine's own licence. "‹" and Back: Settings.

const UI := preload("res://game/ui_kit.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")

const LIST := "res://assets/CREDITS.md"
const INK := Color("1E2328")
const SOFT := Color("5A636B")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _ready() -> void:
	# The settings screen's paper (privacy policy and ad choices use it too).
	var bp := Blueprint.new()
	bp.scene = "building"
	bp.sheet_name = "SETTINGS"
	bp.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bp)
	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	var head := MarginContainer.new()
	for side in ["left", "right"]:
		head.add_theme_constant_override("margin_" + side, 14)
	head.add_theme_constant_override("margin_top", UI.top_clear(self, 18))
	head.add_theme_constant_override("margin_bottom", 8)
	head.add_child(UI.screen_header("Credits", _back))
	outer.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	var card := _card(page)
	var thanks := UI.label("Thank you to everyone who shares their work.", 15, SOFT)
	thanks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(thanks)
	for part in _by_category():
		_heading(page, part.name)
		var block := _card(page)
		for author in part.authors:
			if author != part.authors[0]:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(0, 4)
				block.add_child(gap)
			var who := UI.label(author.name, 17, INK, true)
			who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(who)
			for item in author.items:
				var l := UI.label("%s · %s" % [item.pack, item.license], 14, SOFT)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				block.add_child(l)
	_heading(page, "Game engine")
	var godot := _card(page)
	godot.add_child(UI.label("Made with Godot Engine", 19, INK, true))
	# The licence text breaks its lines at 80 columns: joined into
	# paragraphs, so the label wraps them to the screen.
	var text := Engine.get_license_text().strip_edges().replace("\n\n", "\u00b6").replace("\n", " ").replace("\u00b6", "\n\n")
	var lic := UI.label(text, 11, SOFT)
	lic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	godot.add_child(lic)


## A category's name, on the paper above its card.
func _heading(page: VBoxContainer, text: String) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 4)
	m.add_theme_constant_override("margin_top", 10)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(UI.label(text, 22, Color.WHITE, true))
	page.add_child(m)


func _card(page: VBoxContainer) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 14, 16, 12))
	# Drags on a card scroll the list.
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	page.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	return box


## The list's tables: [{name, authors: [{name, items: [{pack, license}]}]}], in the
## list's order. Notes in brackets are left out, and a pack used twice in a
## category is named once.
func _by_category() -> Array:
	var out := []
	var at := {}
	for line in FileAccess.get_file_as_string(LIST).split("\n"):
		if line.begins_with("## "):
			out.append({name = line.substr(3).strip_edges(), authors = []})
			at = {}
		if not line.begins_with("| `") or out.is_empty():
			continue
		var cells := line.split("|")
		if cells.size() < 6:
			continue
		var author := _plain(cells[3])
		if not at.has(author):
			at[author] = {name = author, items = []}
			out.back().authors.append(at[author])
		var item := {pack = _plain(cells[2]), license = _plain(cells[4])}
		if not item in at[author].items:
			at[author].items.append(item)
	return out.filter(func(c): return not c.authors.is_empty())


func _plain(cell: String) -> String:
	var s := cell.strip_edges()
	var re := RegEx.create_from_string("\\s*\\((?!posted)[^)]*\\)")
	s = re.sub(s, "", true)
	return s.replace("**", "").strip_edges()


func _back() -> void:
	get_tree().change_scene_to_file("res://game/settings.tscn")
