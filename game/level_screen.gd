extends Control
## The level screen (GAME_PLAN section 6): the test load, four bridges, pick
## one, watch the test, get the stars the picked bridge earned.
## It plays the open run (game/run.gd, docs/rules.md): each level's four
## bridges are a fresh draw from the scenario's pool (world/round_draw.gd),
## saved as soon as they are shown; the pick is final once the test starts;
## after the result the player may replay the level once (new bridges, the
## better result counts) or move on. Coming back to a saved run shows the same
## bridges, or goes straight to the result of a pick already made.
## The results come from the live simulation; the stored label counts when it
## is higher. Levels follow the staircase in world/levels.gd.
##
## Arguments after -- (for testing and recording):
##   level=N   a run that is not saved, starting at level N (1-based)
##   seed=S    fixed draw
##   pick=K    pick bridge K (1-4)              auto     start the test at once
##   then=replay|next   what to do once the result is shown
##   3d        the bridges in 3D (world/level_view.gd), a first version
##   bp        the blueprint look being tried (white line on blue paper, as the
##             menus); not final
## Under --write-movie it quits a moment after the results.

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Draw := preload("res://world/round_draw.gd")
const Levels := preload("res://world/levels.gd")
const Builder := preload("res://sim/design_builder.gd")
const Strip := preload("res://game/bridge_strip.gd")
const Card := preload("res://style_test/scenario_card.gd")
const Icon := preload("res://game/vehicle_icon.gd")
const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")
const Worlds := preload("res://game/worlds.gd")
const Ads := preload("res://game/ads.gd")

var BG := Color("E3E8E4")
var INK := Color("1E2328")
var SOFT := Color("5A636B")
var LINE := Color("D3DAD5")
var GOOD := Color("2E7D4F")
var MID := Color("C98A1B")
var BAD := Color("B23A2E")
var GOLD := Color("E0A21B")
## Once the picked bridge has finished, the others play this much faster.
const FAST := 3

## A bridge that is out of the test, once the next vehicle sets off.
const OUT := preload("res://game/greyscale.gdshader")
const Blueprint := preload("res://game/blueprint_bg.gd")
const UI := preload("res://game/ui_kit.gd")

## How long the screen waits after the last bridge finishes before the results.
const RESULT_PAUSE := 0.8

var levels: Array = Levels.hills()
var level_i := 0
var run: Dictionary            # the open run (Progress.run)
var rng := RandomNumberGenerator.new()

var sc: Dictionary
var steps: Array
var designs: Array = []        # the four, in the order shown
var strips: Array = []
var running: Array = []        # per strip: its simulation is still being stepped
var stars: Array = []          # per strip, once the test has run
var picked := -1
var state := "choose"          # choose, run, result
var _wait := 0.0
var _pools := {}
## Simulation time at which each vehicle (by index) set off in the test, so
## replays start every vehicle exactly when it started the first time.
var _releases := {}
var _grey: ShaderMaterial
var _auto := false
var _quit_after := -1.0
## The blueprint look (arg `bp`).
var _bp := false
## The bridges in 3D (arg `3d`).
var _3d := false
var _then := ""

var _title: Label
var _subtitle: Label
var _total: Label
var _chips: Array = []
var _chip_stars: Array = []
var _load_row: HBoxContainer
var _strip_box: VBoxContainer
var _prompt: Label
var _start: Button
var _again: Button
var _replay: Button
var _next: Button
var _need: Label
var _replays: Label


func _ready() -> void:
	var opts := {level = "", seed = "", pick = "", then = ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
		elif a == "auto":
			_auto = true
		elif a == "bp":
			_bp = true
		elif a == "3d":
			_3d = true
	_grey = ShaderMaterial.new()
	_grey.shader = OUT
	if opts.seed != "":
		rng.seed = int(opts.seed)
	else:
		rng.randomize()
	Progress.load_save()
	if opts.level != "":
		Progress.saving = false
		Progress.run = Run.start(Progress.world)
		for i in clampi(int(opts.level) - 1, 0, levels.size() - 1):
			Progress.run.results.append(3)
	elif Progress.run.is_empty():
		Progress.start_run(Progress.world)
	run = Progress.run
	if run.stage in ["checkpoint", "ended"]:
		_to_report.call_deferred()
		return
	if _bp:
		# Colours for white line on blue: lighter result colours, white ink.
		INK = Color.WHITE
		SOFT = Color("C5D7EE")
		LINE = Color(1, 1, 1, 0.45)
		GOOD = Color("2E9E5B")
		MID = Color("FFC54D")
		BAD = Color("FF7B6B")
		GOLD = Color("FFB81C")
	_build_ui()
	_enter()
	if opts.pick != "" and state == "choose":
		pick(int(opts.pick) - 1)
	_then = opts.then
	if state == "result":
		_do_then()
	elif _auto and picked >= 0 and state == "choose":
		start_test()


# --- Flow -------------------------------------------------------------------

## Shows the run's current level, at whatever stage it was left: its bridges
## (dealt now if it has none yet), or the result of a pick already made.
func _enter() -> void:
	level_i = Run.level(run)
	var lv: Dictionary = levels[level_i]
	sc = Scenarios.HILLS[lv.scenario]
	if run.stage == "deal":
		Run.set_round(run, _deal(lv.tier))
		Progress.commit()
	steps = run.round.steps
	designs = run.round.designs

	_title.text = Worlds.LIST[int(run.world)].name
	_subtitle.text = "Level %d of %d · %s" % [level_i + 1, levels.size(), sc.name]
	_build_load_row()
	for k in 4:
		strips[k].setup(sc, designs[k], "ABCD"[k], _new_sim(designs[k]))
	running = [false, false, false, false]
	stars = []
	_releases = {}
	picked = -1
	if run.stage == "choose":
		_set_state("choose")
	else:
		# The pick was made before the app closed: straight to its result.
		picked = int(run.pick)
		_fast_forward()
		if run.stage == "picked":
			_record()
		_set_state("result")
	_update_run_info()


## Four bridges for the level: a fresh draw, or for a replay one without the
## bridges just shown. Saved with the run, so they stay the same if the pools
## change: {load, steps, stars (the advance test's), designs}.
func _deal(tier: int) -> Dictionary:
	var pool := _pool(sc)
	var round := {}
	if run.replayed and not run.before.is_empty():
		round = Draw.draw_replay(pool, tier, rng, run.before)
	if round.is_empty():
		round = Draw.draw(pool, tier, rng)
	var by_id := {}
	for d in pool.designs:
		by_id[d.id] = d
	var four: Array = round.ids.map(func(id):
		var d: Dictionary = by_id[id].duplicate()
		d.erase("labels")
		return d)
	return {load = round.load, steps = Loads.HILLS[round.load].steps, stars = round.stars, designs = four}


func pick(k: int) -> void:
	if state != "choose" or k < 0 or k > 3:
		return
	picked = k
	for j in 4:
		strips[j].set_border(GOOD if j == k else LINE, 3 if j == k else (1 if _bp else 2))
		strips[j].tag.visible = false
	strips[k].show_tag("Your pick", GOOD)
	_start.disabled = false


func start_test() -> void:
	if picked < 0 or state != "choose":
		return
	Run.pick(run, picked)
	Progress.commit()
	running = [true, true, true, true]
	_wait = 0.0
	_set_state("run")


## Every bridge again from the start (the results do not change: the
## simulation is deterministic).
func watch_again() -> void:
	for k in 4:
		strips[k].card.material = null
		strips[k].set_sim(_new_sim(designs[k]))
		strips[k].status.text = ""
	running = [true, true, true, true]
	_wait = 0.0
	_set_state("run")


## One bridge again, after the results: the others keep their final state.
func rerun(k: int) -> void:
	strips[k].set_sim(_new_sim(designs[k]))
	strips[k].status.text = ""
	running[k] = true


func _process(delta: float) -> void:
	if state == "choose":
		return
	# Once the pick has finished, the rest of the test plays faster.
	var fast: bool = state == "run" and not running[picked] and running.has(true)
	_prompt.text = "Testing…  ▸▸ ×%d" % FAST if fast else ("Testing…" if state == "run" else _prompt.text)
	for k in 4:
		if not running[k]:
			continue
		var s = strips[k].sim
		for f in (FAST if fast else 1):
			s.frame()
		strips[k].refresh()
		if s.done:
			running[k] = false
			_show_result(k)
		else:
			strips[k].status.text = _live_text(s)
			strips[k].status.add_theme_color_override("font_color", SOFT)
	_release_passes()
	if state == "run":
		_grey_out()
		_update_chips()
		if not running.has(true):
			_wait += delta
			if _wait > RESULT_PAUSE:
				_finish()
	elif _quit_after >= 0.0:
		_quit_after -= delta
		if _quit_after < 0.0:
			get_tree().quit()


func _finish() -> void:
	var first := stars.is_empty()
	if first:
		for k in 4:
			stars.append(strips[k].sim.survived())
		_record()
	_set_state("result")
	_do_then()
	if Engine.get_write_movie_path() != "":
		_quit_after = 2.5


## The picked bridge's result goes into the run.
func _record() -> void:
	Run.finish(run, strips[picked].sim.survived())
	Progress.commit()
	_update_run_info()


## Runs the whole test at once, without showing it: for a run left after its
## pick, which comes back at the result.
func _fast_forward() -> void:
	for guard in 200000:
		var any := false
		for st in strips:
			if not st.sim.done:
				st.sim.frame()
				any = true
		if not any:
			break
		var idle := true
		for st in strips:
			if not st.sim.done and not st.sim.waiting:
				idle = false
		if idle:
			for st in strips:
				if st.sim.waiting:
					_releases[st.sim.vi + 1] = st.sim.t
					st.sim.release()
	stars = []
	for k in 4:
		strips[k].refresh()
		stars.append(strips[k].sim.survived())
		_show_result(k)


## For testing: the `then` argument's step, once.
func _do_then() -> void:
	var what := _then
	_then = ""
	if what == "replay":
		_on_replay()
	elif what == "next":
		_advance()


## On from the result: the next level, or the checkpoint or summary screen.
func _advance() -> void:
	Run.advance(run)
	Progress.commit()
	if run.stage == "deal":
		_enter()
	else:
		_to_report()


## The world's intro is the score screen for a checkpoint and for a run's end.
func _to_report() -> void:
	Progress.world = int(run.world)
	get_tree().change_scene_to_file("res://game/world_intro.tscn")


## The replay button: a free replay if one is held, else a rewarded ad.
func _on_replay() -> void:
	match Run.replay_offer(run):
		"free":
			_take_replay("free")
		"ad":
			Ads.show_rewarded(func(granted: bool):
				if granted:
					_take_replay("ad"))


func _take_replay(kind: String) -> void:
	if Run.use_replay(run, kind):
		Progress.commit()
		_enter()


## Every vehicle sets off on all bridges at once: a bridge whose vehicle got
## across waits until every other bridge is done with that vehicle. Replays
## start each vehicle at the time it started in the test.
func _release_passes() -> void:
	if stars.is_empty() and state == "run":
		for st in strips:
			if not st.sim.done and not st.sim.waiting:
				return
		for st in strips:
			if st.sim.waiting:
				_releases[st.sim.vi + 1] = st.sim.t
				st.sim.release()
		return
	for st in strips:
		var s = st.sim
		if s.waiting and s.t >= _releases.get(s.vi + 1, 0.0) - 1e-9:
			s.release()


## Collapsed bridges go grey when the next vehicle sets off on the others, so
## the eye goes to the bridges still in the test.
func _grey_out() -> void:
	var now := -1
	for st in strips:
		if not st.sim.done:
			now = maxi(now, st.sim.vi)
	for st in strips:
		var out: bool = st.sim.done and st.sim.survived() < now
		st.card.material = _grey if out else null


func _set_state(s: String) -> void:
	state = s
	if s != "run":
		for st in strips:
			st.card.material = null
	_start.visible = s == "choose"
	_start.disabled = picked < 0
	# During the test only the pick shows how loaded it is: the others' gauges and
	# reddening would tell which bridge holds best before the end.
	for k in 4:
		var show: bool = s == "result" or (s == "run" and (k == picked or not stars.is_empty()))
		strips[k].gauge.visible = show
		strips[k].card.tint = show
	_again.visible = s == "result"
	var offer := Run.replay_offer(run) if s == "result" else ""
	_replay.visible = offer != ""
	_replay.disabled = offer == "ad" and not Ads.available()
	_replay.text = "Replay · free" if offer == "free" else ("Replay · watch ad" if Ads.available() else "No ad available")
	_next.visible = s == "result"
	var done := level_i + 1
	_next.text = "Checkpoint" if done in run.settings.checkpoint_levels.map(func(v): return int(v)) \
		else ("Finish run" if done >= levels.size() else "Next level")
	match s:
		"choose":
			_prompt.text = "Replay: pick again. The better result counts." if run.replayed \
				else "Which bridge lasts longest?"
		"run":
			_prompt.text = "Testing…"
		"result":
			_show_summary()
	_update_chips()


# --- Text -------------------------------------------------------------------

func _live_text(s) -> String:
	if s.vi < 0:
		return "Gravity on…"
	if s.waiting:
		return "%s across" % _vehicle(s.convoy[s.vi])
	return "%s crossing" % _vehicle(s.convoy[s.vi])


func _show_result(k: int) -> void:
	var s = strips[k].sim
	var n: int = s.survived()
	var text := "%s  %s" % [_stars_text(n), _reason(s, n)]
	strips[k].status.text = text
	# On the blue, the green text of a full result is lighter than the green frames.
	strips[k].status.add_theme_color_override("font_color", Color("8BE3A9") if _bp and n == steps.size() else _colour(n))


func _reason(s, n: int) -> String:
	if n == 0 and s.fell_on_its_own():
		return "Fell on its own"
	if n == steps.size():
		return "Carried all three"
	if s.fell_on_its_own():
		return "Falling apart, still got %d across" % n
	return "Broke under the %s" % _vehicle(steps[n]).to_lower()


func _show_summary() -> void:
	var mine: int = stars[picked]
	_prompt.text = "%s   You picked %s" % [_stars_text(mine), "ABCD"[picked]]
	if run.replayed and run.stage == "result":
		_prompt.text += "   ·   Level keeps %s" % _stars_text(int(run.stars))
	var best_k := stars.find(stars.max())
	for k in 4:
		strips[k].name_label.text = designs[k].name
		if k == picked:
			strips[k].set_border(_colour(mine), 3)
			strips[k].show_tag("Your pick", _colour(mine))
		elif k == best_k:
			strips[k].set_border(LINE, 1 if _bp else 2)
			strips[k].show_tag("Best", GOOD)
		else:
			strips[k].set_border(LINE, 1 if _bp else 2)
			strips[k].tag.visible = false


func _stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(steps.size() - n)


func _colour(n: int) -> Color:
	return GOOD if n == steps.size() else (BAD if n == 0 else MID)


static func _vehicle(entry: String) -> String:
	return Scenarios.vehicle_text(entry).get_slice(" (", 0)


## The run's stars, the next target and the replays left.
func _update_run_info() -> void:
	_total.text = ("%d" if _bp else "★ %d") % Run.score(run)
	var t := Run.target(run)
	_need.text = "Last stretch: no more targets" if t.is_empty() \
		else "Need ★ %d by level %d" % [t.stars, t.level]
	_replays.text = "Replays: %d free · %d ad" % [int(run.free), Run.ads_left(run)]


# --- Building ---------------------------------------------------------------

func _new_sim(d: Dictionary) -> RefCounted:
	var s = Builder.build(sc, d)
	s.sync = true
	s.start(steps, false, 1.0)
	return s


func _pool(scenario: Dictionary) -> Dictionary:
	var slug: String = scenario.name.to_lower().replace(" ", "_")
	if not _pools.has(slug):
		_pools[slug] = JSON.parse_string(FileAccess.get_file_as_string(
			"res://designs/hills/%s_pool.json" % slug))
	return _pools[slug]


func _build_ui() -> void:
	var bg: Control
	if _bp:
		var paper := Blueprint.new()
		paper.drawings = false
		bg = paper
	else:
		var flat := ColorRect.new()
		flat.color = BG
		bg = flat
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_theme_constant_override("margin_top", 8)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)

	# Header: back, world and level, star total.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	page.add_child(head)
	var back := _button("‹", false)
	back.custom_minimum_size = Vector2(40, 40)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://game/world_intro.tscn"))
	head.add_child(back)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	_title = _label("", 19, INK)
	titles.add_child(_title)
	_subtitle = _label("", 13, SOFT)
	titles.add_child(_subtitle)
	_total = _label("", 18, INK)
	if _bp:
		# The run's stars in a dark pill, as on the menus.
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UI.box(UI.INK, 16, 12, 4))
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		pill.add_child(row)
		row.add_child(UI.star(18))
		_total.add_theme_font_override("font", UI._bold())
		row.add_child(_total)
		head.add_child(pill)
	else:
		head.add_child(_total)

	# The run: the next target and the replays left.
	var info := HBoxContainer.new()
	page.add_child(info)
	_need = _label("", 13, SOFT)
	_need.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_need)
	_replays = _label("", 13, SOFT)
	info.add_child(_replays)

	# The test load.
	var load_panel := PanelContainer.new()
	load_panel.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.08) if _bp else Color.WHITE, 6 if _bp else 12, 6,
		Color(1, 1, 1, 0.45) if _bp else Color.TRANSPARENT))
	page.add_child(load_panel)
	_load_row = HBoxContainer.new()
	_load_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_load_row.add_theme_constant_override("separation", 6)
	load_panel.add_child(_load_row)

	# The four bridges.
	_strip_box = VBoxContainer.new()
	_strip_box.add_theme_constant_override("separation", 8)
	_strip_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_strip_box)
	for k in 4:
		var st := Strip.new()
		st.tapped.connect(_on_strip.bind(k))
		_strip_box.add_child(st)
		if _bp:
			st.use_blueprint()
		if _3d:
			st.use_3d()
		strips.append(st)

	# Footer.
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	page.add_child(foot)
	_prompt = _label("", 17, INK)
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_prompt)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	foot.add_child(buttons)
	_start = _button("Start the test", true)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start.pressed.connect(start_test)
	buttons.add_child(_start)
	_again = _button("Watch again", false)
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.pressed.connect(watch_again)
	buttons.add_child(_again)
	_replay = _button("Replay", false)
	_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replay.pressed.connect(_on_replay)
	buttons.add_child(_replay)
	_next = _button("Next level", true)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_advance)
	buttons.add_child(_next)


func _build_load_row() -> void:
	for c in _load_row.get_children():
		c.queue_free()
	_chips = []
	_chip_stars = []
	for i in steps.size():
		if i > 0:
			_load_row.add_child(_label("›", 16, SOFT))
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _box(_chip_fill(false), 10, 4))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		chip.add_child(row)
		var icon := Icon.new()
		icon.key = String(steps[i]).get_slice(" ", 0)
		icon.custom_minimum_size = Vector2(46, 22)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		# Each vehicle the bridge carries over is worth a star.
		var star := _label("☆", 22, SOFT)
		row.add_child(star)
		if String(steps[i]).ends_with(" stop"):
			# Stops halfway across.
			row.add_child(_label("stops", 11, SOFT))
		_load_row.add_child(chip)
		_chips.append(chip)
		_chip_stars.append(star)


## Highlights the vehicle on the bridges now.
func _update_chips() -> void:
	var now := -1
	if state == "run":
		for st in strips:
			if not st.sim.done:
				now = maxi(now, st.sim.vi)
	var results: Array = strips[picked].sim.results if picked >= 0 and state != "choose" else []
	for i in _chips.size():
		var on := i == now
		_chips[i].add_theme_stylebox_override("panel",
			_box(_chip_fill(on), 10, 4, INK if on else Color.TRANSPARENT))
		# The star fills when the picked bridge carries that vehicle over.
		var held: bool = i < results.size() and results[i] == "held" and not results.slice(0, i).has("failed")
		var lost: bool = results.has("failed") and not held
		_chip_stars[i].text = "★" if held else "☆"
		_chip_stars[i].add_theme_color_override("font_color", GOLD if held else (Color(SOFT, 0.45) if lost else SOFT))


## A vehicle chip's fill: highlighted while that vehicle is on the bridges.
func _chip_fill(on: bool) -> Color:
	if _bp:
		return Color(1, 1, 1, 0.22) if on else Color(1, 1, 1, 0.1)
	return Color("FFF4D6") if on else Color("F2F4F2")


func _on_strip(k: int) -> void:
	if state == "choose":
		pick(k)
	elif state == "result":
		rerun(k)


func _box(colour: Color, radius: int, pad: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = colour
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	b.content_margin_left = pad + 4
	b.content_margin_right = pad + 4
	if border.a > 0.0:
		b.border_color = border
		b.set_border_width_all(2)
	return b


func _button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 15)
	var fill := GOOD if primary else (Color(1, 1, 1, 0.16) if _bp else Color("D5DBD7"))
	var ink := Color.WHITE if primary else INK
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		if st == "pressed":
			box.bg_color = fill.darkened(0.12)
		elif st == "hover":
			box.bg_color = fill.lightened(0.06)
		elif st == "disabled":
			box.bg_color = Color(fill, 0.4)
		elif st == "focus":
			box.draw_center = false
		box.set_corner_radius_all(12)
		b.add_theme_stylebox_override(st, box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.7))
	return b


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
