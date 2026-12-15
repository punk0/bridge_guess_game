extends Control
## Settings, its own screen from the home screen: language, music, sound, ad
## choices, the privacy policy, and credits. "‹" and the phone's Back go home.

const UI := preload("res://game/ui_kit.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const Progress := preload("res://game/progress.gd")
const Sfx := preload("res://game/sfx.gd")

const INK := Color("1E2328")
const SOFT := Color("5A636B")
const ON := UI.BUTTON_GREEN
const OFF := Color("A9B3BC")

var _music: Label
var _sound: Label


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_home()


func _ready() -> void:
	Progress.load_save()
	var bp := Blueprint.new()
	bp.scene = "building"
	bp.sheet_name = "SETTINGS"
	bp.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bp)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", UI.top_clear(self, 18))
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	page.add_child(UI.screen_header("Settings", _home))

	var game := _card(page)
	_row(game, "Language", _value("English"), _language)
	_music = _value("")
	_row(game, "Music", _music, _toggle.bind("music"))
	_sound = _value("")
	_row(game, "Sound", _sound, _toggle.bind("sound"))
	_show_audio()

	var about := _card(page)
	_row(about, "Ad choices", _arrow(), _ad_choices)
	_row(about, "Privacy policy", _arrow(), _privacy)
	_row(about, "Credits", _arrow(), _credits)


## A white card holding rows, with hairlines between them.
func _card(page: VBoxContainer) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color.WHITE, 14, 16, 2))
	page.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	p.add_child(box)
	return box


func _row(card: VBoxContainer, title: String, right: Control, on_tap: Callable) -> void:
	if card.get_child_count() > 0:
		var line := ColorRect.new()
		line.color = Color("E1E6EB")
		line.custom_minimum_size = Vector2(0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(line)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 56)
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(on_tap)
	b.pressed.connect(func(): if Progress.sound: Sfx.play("tap"))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var l := UI.label(title, 18, INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	row.add_child(l)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	card.add_child(b)


func _value(text: String) -> Label:
	return UI.label(text, 17, SOFT, true)


func _arrow() -> Label:
	return UI.label("›", 26, SOFT)


func _show_audio() -> void:
	for pair in [[_music, Progress.music], [_sound, Progress.sound]]:
		var l: Label = pair[0]
		l.text = "On" if pair[1] else "Off"
		l.add_theme_color_override("font_color", ON if pair[1] else OFF)


func _toggle(kind: String) -> void:
	if kind == "music":
		Progress.music = not Progress.music
		Progress.save()
		Sfx.music_changed()
	else:
		Progress.sound = not Progress.sound
		Progress.save()
		Sfx.sound_changed()
	_show_audio()


func _language() -> void:
	UI.toast(self, "Only English for now.")


func _ad_choices() -> void:
	# The ad network's consent form opens here once ads are in (rules.md, 6).
	UI.toast(self, "No ads yet: nothing to choose.")


func _privacy() -> void:
	# Opens the policy's web page once it is written (rules.md, 6).
	UI.toast(self, "The privacy policy is coming soon.")


func _credits() -> void:
	get_tree().change_scene_to_file("res://game/credits.tscn")


func _home() -> void:
	get_tree().change_scene_to_file("res://game/home.tscn")
