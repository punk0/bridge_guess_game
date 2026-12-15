extends Control
## Credits, from Settings. Made from `assets/CREDITS.md`, the one list of the
## game's outside assets (GAME_PLAN, section 9): each author with their packs
## and licences, then the Godot Engine's own licence. "‹" and Back: Settings.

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
	for author in _by_author():
		var block := _card(page)
		var who := UI.label(author.name, 19, INK, true)
		who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(who)
		for item in author.items:
			var l := UI.label("%s · %s" % [item.pack, item.license], 14, SOFT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(l)
	var godot := _card(page)
	godot.add_child(UI.label("Made with Godot Engine", 19, INK, true))
	# The licence text breaks its lines at 80 columns: joined into
	# paragraphs, so the label wraps them to the screen.
	var text := Engine.get_license_text().strip_edges().replace("\n\n", "\u00b6").replace("\n", " ").replace("\u00b6", "\n\n")
	var lic := UI.label(text, 11, SOFT)
	lic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	godot.add_child(lic)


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


## The list's table rows grouped by author, in the list's order:
## [{name, items: [{pack, license}]}]. Notes in brackets are left out.
func _by_author() -> Array:
	var out := []
	var at := {}
	var text := FileAccess.get_file_as_string(LIST)
	for line in text.split("\n"):
		if not line.begins_with("| `"):
			continue
		var cells := line.split("|")
		if cells.size() < 6:
			continue
		var pack := _plain(cells[2])
		var author := _plain(cells[3])
		var license := _plain(cells[4])
		if not at.has(author):
			at[author] = {name = author, items = []}
			out.append(at[author])
		var item := {pack = pack, license = license}
		if not item in at[author].items:
			at[author].items.append(item)
	return out


func _plain(cell: String) -> String:
	var s := cell.strip_edges()
	var re := RegEx.create_from_string("\\s*\\((?!posted)[^)]*\\)")
	s = re.sub(s, "", true)
	return s.replace("**", "").strip_edges()


func _back() -> void:
	get_tree().change_scene_to_file("res://game/settings.tscn")
