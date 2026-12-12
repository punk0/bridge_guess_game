extends Control
## Round preview: four designs from a scenario's pool on one test load, played
## at once like a round in the game, each with a stress gauge.
## Arguments after --:
##   file=brook tier=2 seed=7     draw a round as the game would
##   file=brook load=4 ids=a,b,c,d   play chosen designs on a chosen load
## Under --write-movie it quits a second after every run has finished.
## Each result is checked against its stored label; a mismatch shows in red.

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Draw := preload("res://world/round_draw.gd")
const Builder := preload("res://sim/design_builder.gd")
const Card := preload("res://style_test/scenario_card.gd")

const BG := Color("E3E8E4")
const INK := Color("1E2328")
const SOFT := Color("5A636B")
const GOOD := Color("2E7D4F")
const MID := Color("C98A1B")
const BAD := Color("B23A2E")

var _sims := []
var _cards := []
var _status := []
var _gauges := []
var _expect := []
var _after := 0.0


class Gauge extends Control:
	## A bar: how loaded the most loaded piece is now, as a share of breaking,
	## with a tick at the highest it has been.
	var now := 0.0
	var peak := 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("E6EAE7"))
		var f := clampf(now, 0.0, 1.0)
		var colour := Color("4CA36B").lerp(Color("E0A030"), clampf((f - 0.5) / 0.3, 0.0, 1.0))
		colour = colour.lerp(Color("D23A2A"), clampf((f - 0.8) / 0.2, 0.0, 1.0))
		draw_rect(Rect2(0, 0, w * f, h), colour)
		var px := w * clampf(peak, 0.0, 1.0)
		draw_line(Vector2(px, -2), Vector2(px, h + 2), Color("1E2328"), 2.0)


func _ready() -> void:
	var opts := {file = "brook", tier = "1", seed = "1", load = "", ids = ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	var pool: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://designs/hills/%s_pool.json" % opts.file))
	var by_id := {}
	for d in pool.designs:
		by_id[d.id] = d
	var sc: Dictionary = {}
	for s in Scenarios.HILLS:
		if s.name == pool.scenario:
			sc = s
	var tier := int(opts.tier)
	var load_i: int
	var slot: int
	var ids: Array
	if opts.ids != "":
		# Chosen designs: they may come from outside the pool.
		var full: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://designs/hills/%s.json" % opts.file))
		for d in full.designs:
			by_id[d.id] = d
		ids = Array(opts.ids.split(",", false))
		load_i = int(opts.load)
		slot = pool.loads.find(load_i)
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(opts.seed)
		var round := Draw.draw(pool, tier, rng)
		load_i = round.load
		slot = round.slot
		ids = round.ids
	var steps: Array = Loads.HILLS[load_i].steps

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
	list.add_theme_constant_override("separation", 6)
	margin.add_child(list)
	var head: String = "%s · tier %d" % [pool.scenario, tier] if opts.ids == "" else pool.scenario
	list.add_child(_label(head, 18, INK))
	list.add_child(_label(Scenarios.convoy_text(steps), 13, SOFT))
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
		col.add_theme_constant_override("separation", 3)
		panel.add_child(col)
		col.add_child(_label("%s · %s" % ["ABCD"[n], d.name], 13, INK))
		var s = Builder.build(sc, d)
		s.start(steps, false, 1.0)
		var card := Card.new()
		card.data = sc
		card.design = d
		card.sim = s
		card.keep_aspect = false
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		var gauge := Gauge.new()
		gauge.custom_minimum_size = Vector2(110, 10)
		gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(gauge)
		var st := _label("", 12, SOFT)
		st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(st)
		_sims.append(s)
		_cards.append(card)
		_status.append(st)
		_gauges.append(gauge)
		_expect.append(int(d.labels[slot].stars) if slot >= 0 and d.has("labels") else -1)
		n += 1


func _process(delta: float) -> void:
	var all_done := true
	for i in _sims.size():
		var s = _sims[i]
		s.frame()
		_cards[i].queue_redraw()
		var now := 0.0
		for p in s.ba.size():
			if not s.bbroken[p] and not s.bstub[p]:
				now = maxf(now, s.bstress[p])
		_gauges[i].now = now
		_gauges[i].peak = s.peak
		_gauges[i].queue_redraw()
		_status[i].text = _describe(s, now, _expect[i])
		if s.done:
			var stars: int = s.survived()
			var colour := GOOD if stars == 3 else (BAD if stars == 0 else MID)
			if _expect[i] >= 0 and stars != _expect[i]:
				colour = BAD
			_status[i].add_theme_color_override("font_color", colour)
		else:
			all_done = false
	if all_done:
		_after += delta
		if _after > 1.5 and Engine.get_write_movie_path() != "":
			get_tree().quit()


func _describe(s, now: float, expect: int) -> String:
	var load_text := "%d%% (most %d%%)" % [roundi(now * 100.0), roundi(minf(s.peak, 9.99) * 100.0)]
	if s.done:
		var stars: int = s.survived()
		var text := "%s  %d of %d" % ["★".repeat(stars) + "☆".repeat(s.convoy.size() - stars), stars, s.convoy.size()]
		if s.fell_on_its_own():
			text = "Fell on its own · 0 stars" if stars == 0 else text + " · broke on its own"
		if expect >= 0 and stars != expect:
			text += "  (label says %d!)" % expect
		return text
	if s.vi < 0:
		return load_text
	return "%s · %s" % [Scenarios.vehicle_text(s.convoy[s.vi]), load_text]


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
