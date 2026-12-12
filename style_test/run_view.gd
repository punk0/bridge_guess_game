extends Control
## Plays designs from a labelled designs file on their scenario, four at once
## like a round, so the simulation can be watched.
## Arguments after --: file=brook run=1 ids=brook-049,brook-267,...
## Without ids, it shows the first four of that run's review set.
## Under --write-movie it quits a second after every run has finished.

const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Card := preload("res://style_test/scenario_card.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const BAD := Color("B23A2E")

var _sims := []
var _cards := []
var _status := []
var _after := 0.0
var _title: Label


func _ready() -> void:
	var opts := {file = "brook", run = "1", ids = ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://designs/hills/%s.json" % opts.file))
	var sc: Dictionary = {}
	for s in Scenarios.HILLS:
		if s.name == data.scenario:
			sc = s
	var run := int(opts.run)
	var ids: Array = Array(opts.ids.split(",", false)) if opts.ids != "" else data.levels[str(run)].slice(0, 4)
	var by_id := {}
	for d in data.designs:
		by_id[d.id] = d

	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	margin.add_child(list)
	var convoy := Scenarios.convoy_text(sc.runs[run - 1])
	_title = _label("%s, run %d · %s" % [data.scenario, run, convoy], 18, INK)
	list.add_child(_title)
	var n := 0
	for id in ids:
		var d: Dictionary = by_id[id]
		var panel := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.set_corner_radius_all(12)
		box.set_content_margin_all(8)
		panel.add_theme_stylebox_override("panel", box)
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.add_child(panel)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		col.add_child(_label("%s · %s" % ["ABCD"[n], d.name], 14, INK))
		var s = Builder.build(sc, d)
		s.start(sc.runs[run - 1], false, 1.0)
		var card := Card.new()
		card.data = sc
		card.design = d
		card.sim = s
		card.keep_aspect = false
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(card)
		var st := _label("", 13, SOFT)
		col.add_child(st)
		_sims.append(s)
		_cards.append(card)
		_status.append(st)
		n += 1


func _process(delta: float) -> void:
	var all_done := true
	for i in _sims.size():
		var s = _sims[i]
		s.frame()
		_cards[i].queue_redraw()
		_status[i].text = _describe(s)
		if s.done:
			_status[i].add_theme_color_override("font_color", GOOD if s.survived() == s.convoy.size() else BAD)
		else:
			all_done = false
	if all_done:
		_after += delta
		if _after > 1.5 and Engine.get_write_movie_path() != "":
			get_tree().quit()


func _describe(s) -> String:
	var stars := ""
	for r in s.results:
		stars += "★" if r == "held" else "✕"
	if s.done:
		if s.fell_on_its_own():
			return "Fell on its own · %d of %d across" % [s.survived(), s.convoy.size()]
		return "%s  %d of %d across" % [stars, s.survived(), s.convoy.size()]
	if s.vi < 0:
		return "Waiting…"
	return "%s  %s crossing…" % [stars, Scenarios.vehicle_text(s.convoy[s.vi])]


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
