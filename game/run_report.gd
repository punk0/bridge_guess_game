extends Control
## The score screen of a run (docs/rules.md, sections 3 and 7a), on blueprint
## paper: after a checkpoint whose target was reached (the stars so far, the
## free replay earned, the next target, Continue), and the summary that ends
## every run (after level 30, a missed target, or quitting): the run's stars in
## total and per set of ten levels, "New best!" or the best to compare, how far
## from 90, the longest 3-star streak, New run and Worlds.
##
## Args (for screenshots and tests): report=pass|pass2|fail|complete|quit|best
## shows a made-up run; then=continue|new|worlds presses that button.

const Worlds := preload("res://game/worlds.gd")
const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")
const Blueprint := preload("res://game/blueprint_bg.gd")
const UI := preload("res://game/ui_kit.gd")
const Intro := preload("res://game/world_intro.gd")

var run: Dictionary


func _ready() -> void:
	Progress.load_save()
	_read_args()
	run = Progress.run
	if run.is_empty() or not run.stage in ["checkpoint", "ended"]:
		_go.call_deferred("res://game/world_select.tscn")
		return
	var bg := Blueprint.new()
	bg.drawings = false
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 28 + _safe_top())
	margin.add_theme_constant_override("margin_bottom", 14)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var w: Dictionary = Worlds.LIST[int(run.world)]
	var passed: bool = run.stage == "checkpoint"
	var score := Run.score(run)
	var kicker := "%s  ·  %s" % [w.name.to_upper(), "CHECKPOINT %d OF 2" % (int(run.checkpoint) + 1) if passed else "RUN SUMMARY"]
	var k := UI.label(kicker, 12, UI.PAPER_SOFT)
	k.add_theme_font_override("font", Intro.tech_font())
	page.add_child(k)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	page.add_child(head)
	head.add_child(UI.label(_title(passed), 30, Color.WHITE, true))
	var sub := UI.label(_subtitle(passed, score), 15, UI.PAPER_SOFT)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(sub)

	page.add_child(_score_row(score, passed))
	page.add_child(_sets())
	for line in _lines(passed, score):
		var l := UI.label(line, 15, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(l)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(gap)
	if passed:
		var go := UI.chunky("Continue  ·  Level %d" % (Run.level(run) + 1))
		go.pressed.connect(_continue)
		page.add_child(go)
	else:
		var again := UI.chunky("New run")
		again.pressed.connect(_new_run)
		page.add_child(again)
		var worlds := UI.button("Worlds", false)
		worlds.pressed.connect(_worlds)
		page.add_child(worlds)
	for a in OS.get_cmdline_user_args():
		if a == "then=continue" and passed:
			_continue.call_deferred()
		elif a == "then=new" and not passed:
			_new_run.call_deferred()
		elif a == "then=worlds" and not passed:
			_worlds.call_deferred()


func _title(passed: bool) -> String:
	if passed:
		return "Target reached"
	match run.ended:
		"complete": return "Run complete"
		"checkpoint": return "Run over"
	return "Run ended"


func _subtitle(passed: bool, score: int) -> String:
	if passed:
		var k := int(run.checkpoint)
		return "You needed ★ %d by level %d and have ★ %d." % [int(run.settings.checkpoints[k]),
			int(run.settings.checkpoint_levels[k]), score]
	match run.ended:
		"complete":
			return "All %d levels played." % int(run.settings.levels)
		"checkpoint":
			var m := Run.missed(run)
			return "You needed ★ %d by level %d and had ★ %d." % [m.stars, m.level, score]
	return "You stopped after level %d." % Run.level(run) if Run.level(run) > 0 else "You stopped before finishing a level."


## The run's stars, large, with the best run beside it.
func _score_row(score: int, passed: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var star := UI.star(40)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	row.add_child(UI.label(str(score), 52, Color.WHITE, true))
	var of := UI.label("of %d" % Worlds.STARS_PER_WORLD, 16, UI.PAPER_SOFT)
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(of)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if not passed:
		var prev := int(run.get("prev_best", 0))
		var pill := PanelContainer.new()
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var new_best := score > prev
		pill.add_theme_stylebox_override("panel", UI.box(UI.GOLD if new_best else UI.INK, 16, 14, 6))
		pill.add_child(UI.label("New best!" if new_best else "Best run ★ %d" % prev, 15,
			Color("5A3300") if new_best else UI.PAPER_SOFT, new_best))
		row.add_child(pill)
	return row


## One row per set of ten levels: its stars, or a dash if it was not reached.
func _sets() -> Control:
	var frame := Sheet.new()
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	frame.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	var scores := Run.set_scores(run)
	var bounds := [0]
	for c in run.settings.checkpoint_levels:
		bounds.append(int(c))
	bounds.append(int(run.settings.levels))
	var played := Run.track(run).size()
	for i in scores.size():
		var row := HBoxContainer.new()
		var name := UI.label("LEVELS %d–%d" % [bounds[i] + 1, bounds[i + 1]], 13, UI.PAPER_SOFT)
		name.add_theme_font_override("font", Intro.tech_font())
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var reached: bool = played > bounds[i]
		if reached:
			var star := UI.star(15)
			star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(star)
			row.add_child(UI.label(" %d" % scores[i], 17, Color.WHITE, true))
			var n: int = mini(played, bounds[i + 1]) - bounds[i]
			row.add_child(UI.label("  of %d" % (n * 3), 13, UI.PAPER_SOFT))
		else:
			row.add_child(UI.label("—", 17, UI.PAPER_SOFT))
		col.add_child(row)
	return frame


func _lines(passed: bool, score: int) -> Array:
	var out := []
	if passed:
		var free := int(run.settings.free_replays)
		out.append("+%d free replay%s earned (you hold %d)." % [free, "" if free == 1 else "s", int(run.free)])
		var t := Run.target(run)
		out.append("Last stretch: no more targets." if t.is_empty() \
			else "Next target: ★ %d by level %d." % [t.stars, t.level])
	else:
		var short := Worlds.STARS_PER_WORLD - score
		out.append("A perfect run!" if short == 0 else "%d short of a perfect %d." % [short, Worlds.STARS_PER_WORLD])
		out.append("Longest 3-star streak: %d." % Run.streak(run))
	return out


func _continue() -> void:
	Run.resume(run)
	Progress.commit()
	_go("res://game/level_screen.tscn")


func _new_run() -> void:
	var world := int(run.world)
	Progress.clear_run()
	Progress.world = world
	Progress.start_run(world)
	_go("res://game/level_screen.tscn")


func _worlds() -> void:
	Progress.clear_run()
	_go("res://game/world_select.tscn")


func _go(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _safe_top() -> int:
	var safe := DisplayServer.get_display_safe_area()
	var scale := get_viewport().get_final_transform().get_scale().y
	return int(maxf(0.0, float(safe.position.y)) / maxf(scale, 0.01))


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("report="):
			continue
		Progress.saving = false
		Progress.best_runs[0] = 58
		var s := Run.start(0)
		var plays := {
			"pass": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2],
			"pass2": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2],
			"fail": [1, 2, 1, 0, 2, 2, 3, 0, 1, 2],
			"complete": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2, 1, 2, 3, 0, 2, 1, 3, 2, 2, 1],
			"quit": [3, 2, 1, 3, 2, 2, 3, 0, 1, 2, 3, 3, 1],
			"best": [3, 3, 3, 3, 2, 2, 3, 3, 3, 2, 3, 3, 1, 2, 3, 3, 2, 3, 3, 2, 3, 2, 3, 3, 2, 1, 3, 2, 2, 3],
		}
		for v in plays.get(a.substr(7), plays["pass"]):
			if s.stage == "checkpoint":
				Run.resume(s)
			Run.set_round(s, {stars = [0, 1, 2, 3], designs = []})
			Run.pick(s, v)
			Run.finish(s, v)
			Run.advance(s)
		Progress.run = s
		if a.substr(7) == "quit":
			Progress.quit_run()
		Progress.commit()


## A drawing-sheet frame (corner ticks, no fill) around its child.
class Sheet extends PanelContainer:
	func _ready() -> void:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	func _draw() -> void:
		Intro._sheet_frame(self, Rect2(Vector2.ZERO, size))
