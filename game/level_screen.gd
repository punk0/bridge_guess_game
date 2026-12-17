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
##   2d        the bridges as flat drawings instead of in 3D
##   bp        the blueprint look being tried (white line on blue paper, as the
##             menus); not final
## Under --write-movie it quits a moment after the results.

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Draw := preload("res://world/round_draw.gd")
const Levels := preload("res://world/levels.gd")
const Ahead := preload("res://game/level_ahead.gd")
const View3D := preload("res://world/level_view.gd")
const Builder := preload("res://sim/design_builder.gd")
const Sim := preload("res://sim/bridge_sim.gd")
const Strip := preload("res://game/bridge_strip.gd")
const Card := preload("res://style_test/scenario_card.gd")
const Progress := preload("res://game/progress.gd")
const Sfx := preload("res://game/sfx.gd")
const Run := preload("res://game/run.gd")
const Worlds := preload("res://game/worlds.gd")
const Ads := preload("res://game/ads.gd")
const LastBridge := preload("res://game/last_bridge.gd")

var BG := Color("E3E8E4")
var INK := Color("1E2328")
var SOFT := Color("5A636B")
var LINE := Color("D3DAD5")
var GOOD := Color("2E7D4F")
var MID := Color("C98A1B")
var BAD := Color("B23A2E")
var GOLD := Color("E0A21B")
## The picked bridge's frame: the world screen's bright button green.
const PICK := Color("2E9E5B")
## How far the bridges not picked fade while choosing (1: not at all, so they
## are easy to compare: user, 2026-12-17; it was 0.81).
const PICK_DIM := 1.0

## A bridge that is out of the test, once the next vehicle sets off.
const OUT := preload("res://game/greyscale.gdshader")
const Blueprint := preload("res://game/blueprint_bg.gd")
const UI := preload("res://game/ui_kit.gd")

## How long the screen waits after the last bridge finishes before the results.
const RESULT_PAUSE := 0.8
## Seconds for a collapsed bridge to fade to grey.
const GREY_FADE := 0.4

## The places of the run's world, and its levels on them.
var places: Array
var levels: Array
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
## Sim steps (Sim.DT) into the first test, for pausing it when the screen is
## left and carrying on from there when it comes back (run.test_ticks).
var _test_sub := 0
## The tests run at the simulation's own speed whatever the frame rate: each
## frame steps the time that has passed (Sim.DT a step), not a fixed amount.
## Vehicles are still released only on 1/60 s ticks (Sim.SUB steps), as when
## every frame was one tick, so the results are the same at any frame rate.
## _phase: per strip, steps into its current tick. A long stall is not caught
## up beyond MAX_CATCH_UP seconds (the test slows rather than jumps).
const MAX_CATCH_UP := 0.1
var _sim_time := 0.0
var _phase: Array = [0, 0, 0, 0]
var _auto := false
var _quit_after := -1.0
## The last frame's time in the simulation and the 3D cards' redraw, in
## microseconds (for tools/perf.gd).
var perf_sim_usec := 0
var perf_refresh_usec := 0
var perf_all_usec := 0
var perf_grey_usec := 0
var perf_chips_usec := 0
## The pick's result is in the run (it is recorded once, as soon as it is known).
var _recorded := false
## The blueprint look (arg `bp`).
var _bp := false
var _3d := true          # the 3D view; arg `2d` brings back the flat drawing
var _then := ""

var _title: Label
var _subtitle: Label
var _total: Label
var _chips: Array = []
var _chip_stars: Array = []
## The tests in brief, over the start button while choosing.
var _mini_row: HBoxContainer
## For checking screens (arg `steps=car,van,truck+truck`): the tests shown.
var _steps_arg := ""
const FOOT_LINE_H := 30.0
var _strip_box: VBoxContainer
var _prompt: Label
var _start: Button
var _try: Button
var _info_row: HBoxContainer
var _next: Button
var _need: Label
var _need_star: Control
var _need_tick: Control
var _need_rest: Label


## Frames a second in a level: steady on the phones tried (they reach 35 and
## more) and even on 60, 90 and 120 Hz screens. The menus have no cap, as
## scrolling shows every missing frame. Only in the released game: development
## builds run unlocked, so the timings show what a level really costs.
const MAX_FPS := 30


func _enter_tree() -> void:
	Engine.max_fps = 0 if OS.is_debug_build() else MAX_FPS


func _ready() -> void:
	var opts := {world = "", level = "", seed = "", pick = "", then = "", load = "", steps = "", ids = ""}
	for a in OS.get_cmdline_user_args() + PerfLog.level_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
		elif a == "auto":
			_auto = true
		elif a == "bp":
			_bp = true
		elif a == "2d":
			_3d = false
		elif a.begins_with("bend="):
			View3D.bend_test = float(a.get_slice("=", 1))
		elif a == "nomerge":
			# For comparing: the 3D cards' scenery left as separate meshes.
			View3D.merge_static = false
	_steps_arg = opts.steps
	_ids_arg = opts.ids
	if opts.load != "":
		Draw.force_load = int(opts.load)
	if opts.seed != "":
		rng.seed = int(opts.seed)
	else:
		rng.randomize()
	Progress.load_save()
	# For testing a world before it opens (arg `world=1`, with `level=`).
	if opts.world != "":
		Progress.world = int(opts.world)
	if opts.level != "":
		Progress.saving = false
		Progress.run = Run.start(Progress.world)
		_use_world(Progress.world)
		for i in clampi(int(opts.level) - 1, 0, levels.size() - 1):
			Progress.run.results.append(3)
	elif Progress.run.is_empty():
		Progress.start_run(Progress.world)
	run = Progress.run
	# Back goes to the run's own world, whichever was looked at last.
	Progress.world = int(run.world)
	_use_world(Progress.world)
	# Coming back to a level whose result was already shown: a new round, as
	# if Next level had been pressed (normally done on leaving, see _exit_tree).
	if opts.level == "":
		_move_on_from_result()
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
	# A level to choose in opens as the next level does, its bridges one by
	# one; one left during its test or on its result, as it was.
	await _enter(run.stage in ["deal", "choose"])
	if not is_inside_tree():
		return
	if opts.pick != "" and state == "choose":
		pick(int(opts.pick) - 1)
	_then = opts.then
	if state == "result":
		_do_then()
	elif _auto and picked >= 0 and state == "choose":
		start_test()


func _use_world(i: int) -> void:
	var key := String(Worlds.LIST[i].key)
	places = Scenarios.of(key)
	levels = Levels.of(key)


# --- Flow -------------------------------------------------------------------

## Shows the run's current level, at whatever stage it was left: its bridges
## (dealt now if it has none yet), or the result of a pick already made.
## `staged`: whenever a level starts, from a menu or from the level before, the
## screen answers the tap at once and the bridges come one a frame (all four in one go held it still for 1.4 s
## on the Sony).
## `again`: Try again. The place is there already, only the bridges are new: they
## are swapped in where the old ones stand, the cameras in place, no title.
func _enter(staged := false, again := false) -> void:
	level_i = Run.level(run)
	Progress.played(int(run.world))
	Sfx.music_for_world(int(run.world))
	var lv: Dictionary = levels[level_i]
	sc = places[lv.scenario]
	# A new level (or the same again): the background back if a loss hushed it.
	Sfx.ambience(_ambience())
	if run.stage == "deal":
		Run.set_round(run, _deal(lv.tier, float(level_i) / maxf(1.0, levels.size() - 1.0)))
		Progress.commit()
	steps = run.round.steps
	if _steps_arg != "":
		steps = Array(_steps_arg.split(","))
	designs = run.round.designs

	_title.text = String(Worlds.LIST[int(run.world)].name).to_upper()
	# Levels have numbers, not names: scenario names are for the data files only.
	_subtitle.text = "LEVEL %d OF %d" % [level_i + 1, levels.size()]
	_fit_title()
	(_mini_row.get_parent() as Control).custom_minimum_size.y = FOOT_LINE_H + (10.0 if sc.has("deck2") else 0.0)
	_build_load_row(_mini_row, ICON_H)
	# One framing for the four 3D cards: the tallest bridge's.
	var top := INF
	for d in designs:
		for j in d.get("joints", []):
			top = minf(top, float(j[1]) - 15.0)
	var low := float(sc.rise)
	var left := 0.0
	for d in designs:
		for j in d.get("joints", []):
			low = maxf(low, float(j[1]))
			if float(j[0]) < float(sc.bays) * 50.0 * View3D.CHIP_SPAN:
				left = minf(left, float(j[1]))
	running = [false, false, false, false]
	stars = []
	_releases = {}
	_recorded = false
	_replaying = false
	picked = -1
	if staged:
		if not again:
			for k in 4:
				strips[k].cover("ABCD"[k])
		_set_state("loading")
		_update_run_info()
		if not again:
			_show_level_title()
		# Two: the first may be the end of a frame already under way, drawn
		# without the covers.
		for f in 2:
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				return
	_photo = null
	var shown := Time.get_ticks_msec()
	for k in 4:
		if strips[k].card is View3D:
			strips[k].card.frame_top = top if top < INF else NAN
			strips[k].card.frame_low = low
			strips[k].card.frame_left = left
		strips[k].setup(sc, designs[k], "ABCD"[k], _new_sim(designs[k]))
		# The opening camera move every time the level starts, also when the
		# ground was kept from the last deal (a restart); none when it comes
		# back after the pick.
		if strips[k].card is View3D:
			strips[k].card.skip_intro = run.stage != "choose" or again
			strips[k].card.hold_intro = staged and not again
			strips[k].card.start_intro()
		if staged:
			if not again:
				strips[k].uncover()
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				return
	if staged and Ahead.tapped >= 0 and OS.is_debug_build():
		print("level start: screen after %d ms, all bridges after %d ms" % [shown - Ahead.tapped, Time.get_ticks_msec() - Ahead.tapped])
	Ahead.tapped = -1
	_warm_step = 0
	if staged and not again:
		_swing()
	if run.stage == "choose":
		_set_state("choose")
	elif run.stage == "picked" and run.has("test_ticks"):
		# Left during the test: on from where it was.
		picked = int(run.pick)
		_mark_pick(picked)
		_resume_test(int(run.test_ticks))
	else:
		# The pick was made before the app closed: straight to its result.
		picked = int(run.pick)
		_recorded = true
		_fast_forward()
		if run.stage == "picked":
			_record()
		_set_state("result")
	_update_run_info()


## All four bridges are there: their cameras set off together, once the phone
## draws them smoothly (its first frames of a new place take up to 0.1 s each;
## and once after the app starts, some six frames in, the Pixel's graphics
## driver stops for 0.25 s, which must not fall in the move).
func _swing() -> void:
	_swings += 1
	var mine := _swings
	var smooth := 0
	var least := 12 if _first_swing else 2
	for f in least + 10:
		for st in strips:
			if st.card is View3D:
				st.card.draw_again()
		var t := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		if not is_inside_tree() or mine != _swings:
			return
		smooth = smooth + 1 if Time.get_ticks_msec() - t < 40 else 0
		if smooth >= 2 and f + 1 >= least:
			break
	_first_swing = false
	for st in strips:
		if st.card is View3D:
			st.card.hold_intro = false
	_hide_level_title(TITLE_STAYS, 0.5)


## "Level 8", big in the middle of the four cards, from the moment the level
## opens until the cameras are nearly in place; a pick puts it away at once.
## Taps go through it.
var _level_title: Label
var _title_tween: Tween
## Seconds into the cameras' move (2.4, and the last card 0.45 later).
const TITLE_STAYS := 2.0


func _show_level_title() -> void:
	if _level_title == null:
		_level_title = UI.label("", 64, Color.WHITE, true)
		_level_title.add_theme_color_override("font_outline_color", Color("14284B"))
		_level_title.add_theme_constant_override("outline_size", 16)
		_level_title.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.2, 0.35))
		_level_title.add_theme_constant_override("shadow_offset_x", 0)
		_level_title.add_theme_constant_override("shadow_offset_y", 5)
		_level_title.add_theme_constant_override("shadow_outline_size", 16)
		_level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_level_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_level_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_level_title.top_level = true
		_strip_box.add_child(_level_title)
	if _title_tween:
		_title_tween.kill()
	_level_title.text = "Level %d" % (level_i + 1)
	_level_title.modulate.a = 1.0
	_level_title.visible = true
	_place_level_title.call_deferred()


func _place_level_title() -> void:
	_level_title.size = _strip_box.size
	_level_title.global_position = _strip_box.global_position


func _hide_level_title(after: float, takes: float) -> void:
	if _level_title == null or not _level_title.visible:
		return
	if _title_tween:
		_title_tween.kill()
	_title_tween = _level_title.create_tween()
	if after > 0.0:
		_title_tween.tween_interval(after)
	_title_tween.tween_property(_level_title, "modulate:a", 0.0, takes)
	_title_tween.tween_callback(_level_title.hide)


var _swings := 0
static var _first_swing := true


## Four bridges for the level: a fresh draw, or for a replay one without the
## bridges just shown. Saved with the run, so they stay the same if the pools
## change: {load, steps, stars (the advance test's), designs}.
## For testing on the phone: Next level deals the same level again, its result
## not kept. Off: the run goes on from level 1 to 30.
const REPEAT_LEVEL := false


## For testing: the `ids` argument, four design ids to deal instead of a draw.
var _ids_arg := ""
## Sound follows one bridge: the pick while testing, or the one run again.
var _heard := -1
## Watching again: the bottom button stops the replay (back to the results).
var _replaying := false
var _heard_breaks := PackedByteArray()
var _heard_results := 0
var _snap_quiet := 0.0
var _creak_step := 0          # strain levels passed (CREAK_AT), so each creaks once
var _creak_quiet := 0.0
## After the followed bridge loses its vehicle: the fail, the crash and the
## splash are heard, then everything goes quiet (the background fades too).
const AFTER_LOSS := 0.6
var _loss_t := -1.0
## Strain (share of breaking) at which the followed bridge creaks, louder each.
const CREAK_AT := [0.55, 0.7, 0.85]
const CREAK_DB := [-10.0, -5.0, 0.0]
const SNAP_SOUND := {deck = "snap_deck", beam = "snap_timber", cable = "snap_cable",
	light = "snap_timber", strong = "snap_steel", pull = "snap_cable", push = "snap_stone"}
## The same in the Toy room: plastic beams, yarn, toy blocks; lolly sticks are
## the timber's snap, higher.
const TOY_SOUND := {deck = "snap_toy", strong = "snap_toy", pull = "snap_yarn", push = "snap_block"}
const LOLLY_PITCH := 1.35
## The jungle's bamboo, hardwood logs and rope; its stone and planks are as everywhere.
const JUNGLE_SOUND := {beam = "snap_log", light = "snap_bamboo", strong = "snap_log", cable = "snap_rope", pull = "snap_rope"}


## `progress`: how far into the world, 0 to 1 (missing-piece bridges get rarer).
func _deal(tier: int, progress: float) -> Dictionary:
	var pool := _pool(sc)
	var round := {}
	if run.replayed and not run.before.is_empty():
		round = Draw.draw_replay(pool, tier, rng, run.before, progress)
	if round.is_empty():
		round = Draw.draw(pool, tier, rng, progress)
	if _ids_arg != "":
		# For testing: chosen designs (four ids from the pool).
		round = round.duplicate()
		round.ids = Array(_ids_arg.split(",", false))
	var by_id := {}
	for d in pool.designs:
		by_id[d.id] = d
	var four: Array = round.ids.map(func(id):
		var d: Dictionary = by_id[id].duplicate()
		d.erase("labels")
		return d)
	return {load = round.load, steps = Loads.ALL[round.load].steps, stars = round.stars, designs = four}


func pick(k: int) -> void:
	if state != "choose" or k < 0 or k > 3:
		return
	picked = k
	_mark_pick(k)
	_hide_level_title(0.0, 0.15)
	Sfx.play("pick")
	_start.disabled = false
	_start.text = "Start the test"
	_start.queue_redraw()
	_wake = WAKE
	_take_photo(k)


## The pick outlined and tagged; the others stay as they are (PICK_DIM).
func _mark_pick(k: int) -> void:
	for j in 4:
		if j == k:
			strips[j].highlight(PICK)
		else:
			strips[j].set_border(LINE, 1 if _bp else 2)
		strips[j].modulate = Color.WHITE if j == k else Color(1, 1, 1, PICK_DIM)
		strips[j].tag.visible = false
	strips[k].show_tag("Your pick", PICK)


func start_test() -> void:
	if picked < 0 or state != "choose":
		return
	Run.pick(run, picked)
	Progress.commit()
	running = [true, true, true, true]
	_clock_start()
	_wait = 0.0
	_hear(picked)
	Sfx.play("start")
	_set_state("run")
	_keep_picture()


## The picture of the pick (_keep_picture), taken while it waits for Start:
## in the test's first frames it would hold them up.
var _photo: Image
var _photo_of := -1


func _take_photo(k: int) -> void:
	_photo = null
	var card = strips[k].card
	if not card is View3D:
		return
	var level := level_i
	var since := Time.get_ticks_msec()
	# A moment after the tap, so that it does not hold up the answer to it.
	while card.in_intro() or Time.get_ticks_msec() - since < 250:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if level != level_i or state != "choose" or picked != k:
		return
	var img: Image = await card.snapshot(1.5)
	if is_inside_tree() and level == level_i and picked == k:
		_photo = img
		_photo_of = k


## Seconds the cards are still drawn though nothing moves: a phone's graphics
## chip slows down at rest and takes its time (0.1 s) to pick up again, so it is
## woken as a bridge is picked and as the finger goes down on Start.
const WAKE := 1.0
var _wake := 0.0


## A picture of the pick for the world's screen, before the test can break
## it: once its card's opening move is over (the vehicle is then still on its
## way or on the first metres).
func _keep_picture() -> void:
	var card = strips[picked].card
	if not card is View3D:
		return
	if _photo != null and _photo_of == picked:
		LastBridge.keep(Worlds.LIST[int(run.world)].key, _photo)
		_photo = null
		return
	var level := level_i
	while card.in_intro():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if level != level_i or state != "run" or card.sim.bbroken.has(true):
		return
	LastBridge.keep(Worlds.LIST[int(run.world)].key, await card.snapshot(1.5))


## While choosing with nothing moving: what comes after this level is loaded
## ahead, a step at a time, so going on is quick.
const MAP := "res://game/world_intro.tscn"
static var _map: PackedScene
var _warm_step := 0


func _warm_next() -> void:
	var next: Dictionary = places[levels[mini(level_i + 1, levels.size() - 1)].scenario]
	match _warm_step:
		0:
			if _3d:
				View3D.preload_valley(next)
			if _map == null and ResourceLoader.load_threaded_get_status(MAP) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(MAP)
			_warm_step = 1
		1:
			if not _3d or View3D.warm(next):
				_warm_step = 2
		2:
			_pool(next)
			_warm_step = 3
		3:
			if _map != null:
				_warm_step = 4
			elif ResourceLoader.load_threaded_get_status(MAP) == ResourceLoader.THREAD_LOAD_LOADED:
				_map = ResourceLoader.load_threaded_get(MAP)
				_warm_step = 4


func _to_map() -> void:
	if _map != null:
		get_tree().change_scene_to_packed(_map)
	else:
		get_tree().change_scene_to_file(MAP)


## Every bridge again from the start (the results do not change: the
## simulation is deterministic).
func watch_again() -> void:
	for k in 4:
		strips[k].card.material = null
		strips[k].set_sim(_new_sim(designs[k]))
		strips[k].status.text = ""
		strips[k].status.visible = false
		strips[k].has_result = false
	running = [true, true, true, true]
	_clock_start()
	_wait = 0.0
	_hear(picked)
	_replaying = true
	_set_state("run")


## The bottom button: starts the test, or stops a replay.
func _on_start_pressed() -> void:
	if _replaying:
		stop_replay()
	else:
		start_test()


## Ends a replay at once: every bridge jumps to its end (the same as before:
## the simulation is deterministic) and the results come back.
func stop_replay() -> void:
	if not _replaying:
		return
	_replaying = false
	_heard = -1
	Sfx.stop_all()
	_fast_forward()
	running = [false, false, false, false]
	_set_state("result")


## A splash on card k: heard only from the bridge being followed.
func _on_splash(big: bool, k: int) -> void:
	if k == _heard:
		Sfx.play("splash_big" if big else "splash", randf_range(0.92, 1.08))


## The engines of the vehicles on the followed bridge: from when they set off
## until they are lost or the test ends. On a double decker the deck whose
## vehicles are across goes quiet while the other's drive on.
func _engine_sound(s) -> void:
	var on := []
	if not (s.done or s.vi < 0 or s.result == "failed" or s.veh.is_empty()):
		var lane := 0
		for i in s.group_keys.size():
			while lane < s.lane_to.size() - 1 and 2 * i >= s.lane_to[lane]:
				lane += 1
			if s.lane_res[lane] == 0:
				var key: String = s.group_keys[i]
				on.append([key, absf(s.wvx[2 * i]) / float(s.VEHICLES[key].speed)])
	Sfx.engines(on)


## The place's background loop: its own (the weir and wheel, the waterfall,
## rooks...) when it has one, else the hills' birds over the river.
func _ambience() -> String:
	var own := "ambience_" + String(sc.get("look", ""))
	return own if Sfx.SOUNDS.has(own) else "ambience_hills"


## From now on, the sounds of bridge k's test.
func _hear(k: int) -> void:
	_heard = k
	_heard_breaks = strips[k].sim.bbroken.duplicate()
	_heard_results = strips[k].sim.results.size()
	_creak_step = 0
	_loss_t = -1.0
	Sfx.ambience(_ambience())


## The heard bridge's sounds for this frame: pieces snapping (by material, at
## most one every SNAP_GAP seconds so a collapse does not roar), each vehicle
## across (a chime, higher for each star) and a vehicle lost.
const SNAP_GAP := 0.07
func _sounds(delta: float) -> void:
	_snap_quiet = maxf(0.0, _snap_quiet - delta)
	_creak_quiet = maxf(0.0, _creak_quiet - delta)
	if _loss_t >= 0.0:
		_loss_t += delta
		if _loss_t > AFTER_LOSS:
			_loss_t = -1.0
			_heard = -1
			Sfx.ambience("")
	if _heard < 0:
		Sfx.engines([])
		return
	var s = strips[_heard].sim
	_engine_sound(s)
	# Creaks as the strain climbs; a level creaks again only after the strain
	# has eased well below it.
	var strain: float = strips[_heard].strain
	while _creak_step > 0 and strain < CREAK_AT[_creak_step - 1] - 0.12:
		_creak_step -= 1
	if _creak_step < CREAK_AT.size() and strain >= CREAK_AT[_creak_step] and _creak_quiet <= 0.0:
		Sfx.play("creak", randf_range(0.85, 1.1), CREAK_DB[_creak_step])
		_creak_step += 1
		_creak_quiet = 0.35
	var broke := -1
	for i in mini(_heard_breaks.size(), s.bbroken.size()):
		if s.bbroken[i] and not _heard_breaks[i]:
			broke = i
	if s.bbroken.size() != _heard_breaks.size() or broke >= 0:
		_heard_breaks = s.bbroken.duplicate()
	var toys: bool = sc.get("world", "") == "toy"
	if broke >= 0 and _snap_quiet <= 0.0:
		var type: String = s.TYPE_NAMES[s.btype[broke]]
		if toys:
			var own: String = TOY_SOUND.get(type, "")
			Sfx.play("snap_timber" if own == "" else own, randf_range(0.9, 1.1) * (LOLLY_PITCH if own == "" else 1.0))
		else:
			var own: String = JUNGLE_SOUND.get(type, "") if sc.get("world", "") == "jungle" else ""
			Sfx.play(SNAP_SOUND.get(type, "snap_timber") if own == "" else own, randf_range(0.9, 1.1))
		_snap_quiet = SNAP_GAP
	while _heard_results < s.results.size():
		var r: String = s.results[_heard_results]
		_heard_results += 1
		if r == "held":
			if _heard_results == steps.size():
				Sfx.play("all_passed")
			else:
				Sfx.play("star", pow(1.12, _heard_results - 1))
		else:
			Sfx.play("fail")
			Sfx.play("fall_toy" if toys else "fall", randf_range(0.9, 1.05))
			if _loss_t < 0.0:
				_loss_t = 0.0
	if s.done:
		_heard = -1


func _process(delta: float) -> void:
	var t_all := Time.get_ticks_usec()
	_process_inner(delta)
	if _wake > 0.0:
		_wake -= delta
		if state == "choose":
			for st in strips:
				if st.card is View3D:
					st.card.draw_again()
	var busy := _busy()
	_rest(not busy and not _scenery_on)
	if not busy and _warm_step < 4:
		_warm_next()
	perf_all_usec = Time.get_ticks_usec() - t_all


## While nothing moves (choosing after the camera has settled, a result with
## every bridge done) the screen is only redrawn when something changes, as
## a tap or a button's animation: the phone stays cooler and the battery lasts.
## Off while anything moves, as the low-power mode's short sleep each frame
## would cost frames there.
func _rest(on: bool) -> void:
	if on != _resting:
		_resting = on
		OS.low_processor_usage_mode = on
		# Between checks for input: a frame's time, so a tap still answers
		# at once.
		OS.low_processor_usage_mode_sleep_usec = 16000


var _resting := false


func _busy() -> bool:
	if state == "loading" or state == "run" or running.has(true) or _wake > 0.0:
		return true
	for st in strips:
		if st.card is View3D and st.card.is_processing():
			return true
		var m := st.card.material as ShaderMaterial
		if m != null and float(m.get_shader_parameter("amount")) < 1.0:
			return true
	return false


func _exit_tree() -> void:
	Engine.max_fps = 0
	# Leaving with a result on screen: the run moves on now, so it opens on a
	# new round (and the Continue buttons show the level it opens on).
	if Progress.saving and run:
		_save_test_time()
		_move_on_from_result()
	_rest(false)
	Sfx.engines([])
	Sfx.ambience("")
	Sfx.music("")


## For game/perf_log.gd's timing line.
func perf_text(_frames: int) -> String:
	return " (%s%s, sim %.2f ms)" % [state, ", resting" if OS.low_processor_usage_mode else "", perf_sim_usec / 1000.0]


## A train in the scenery still driving after its card's test (LevelView.drive_on).
var _scenery_on := false


func _process_inner(delta: float) -> void:
	_scenery_on = false
	if state == "choose" or state == "loading":
		return
	if state == "run" and not _replaying:
		var t := _test_text()
		if _start.text != t:
			_start.text = t
	perf_sim_usec = 0
	perf_refresh_usec = 0
	_sounds(delta)
	var ts := Time.get_ticks_usec()
	_step_tests(delta)
	perf_sim_usec = Time.get_ticks_usec() - ts
	for k in 4:
		if not running[k]:
			# A card gone grey is out of it, and still.
			if strips[k].card is View3D and not _is_grey(strips[k]):
				_scenery_on = strips[k].card.drive_on(delta) or _scenery_on
			continue
		var s = strips[k].sim
		var tr := Time.get_ticks_usec()
		strips[k].refresh()
		perf_refresh_usec += Time.get_ticks_usec() - tr
		if s.done:
			running[k] = false
			_show_result(k)
		else:
			var lt := _live_text(s)
			if strips[k].status.text != lt:
				strips[k].status.text = lt
				strips[k].status.visible = lt != ""
			if strips[k].status.get_theme_color("font_color") != SOFT:
				strips[k].status.add_theme_color_override("font_color", SOFT)
	var tg := Time.get_ticks_usec()
	_grey_out(delta)
	perf_grey_usec = Time.get_ticks_usec() - tg
	if state == "run" or running.has(true):
		var tc := Time.get_ticks_usec()
		_update_chips()
		perf_chips_usec = Time.get_ticks_usec() - tc
	if state == "run":
		# The result as soon as the pick is done: the others finish behind it,
		# and the player may go on before they do.
		if not running[picked]:
			_wait += delta
			if _wait > RESULT_PAUSE:
				_finish()
	elif stars.is_empty() and not running.has(true):
		_all_finished()
	elif _quit_after >= 0.0:
		_quit_after -= delta
		if _quit_after < 0.0:
			get_tree().quit()


## The test from `ticks` (1/60 s) in: run up to there unseen (the simulation
## is deterministic, so this is where it was), then on live.
func _resume_test(ticks: int) -> void:
	_fast_forward(ticks)
	for k in 4:
		var view = strips[k].card
		if view is View3D:
			view.splashes = false
		strips[k].refresh()
		if view is View3D:
			view.splashes = true
		running[k] = not strips[k].sim.done
		if not running[k]:
			_show_result(k)
	_grey_out()
	_clock_start()
	_test_sub = ticks * Sim.SUB
	_wait = 0.0
	if running[picked]:
		_hear(picked)
	_set_state("run")


## Leaving during the first test (or the app closing): how far it got, so it
## carries on from there.
func _save_test_time() -> void:
	if Progress.saving and run and run.stage == "picked" and state == "run" and not _replaying:
		run.test_ticks = _test_sub / Sim.SUB
		Progress.commit()


func _clock_start() -> void:
	_test_sub = 0
	_sim_time = 0.0
	_phase = [0, 0, 0, 0]


## Steps the running simulations by the real time since the last frame, in
## chunks that end on every running strip's 1/60 s ticks, and releases waiting
## vehicles at those ends (see _release_passes).
func _step_tests(delta: float) -> void:
	if not running.has(true):
		return
	_sim_time = minf(_sim_time + delta, MAX_CATCH_UP)
	var due := floori((_sim_time + 1e-9) / Sim.DT)
	_sim_time -= due * Sim.DT
	while due > 0:
		var chunk := due
		for k in 4:
			if running[k] and not strips[k].sim.done:
				chunk = mini(chunk, Sim.SUB - int(_phase[k]))
		for k in 4:
			if running[k]:
				strips[k].sim.run(chunk)
				_phase[k] = (int(_phase[k]) + chunk) % Sim.SUB
		_test_sub += chunk
		due -= chunk
		# The first test: only on a tick (a frame's last chunk may end inside
		# one). A replay releases each vehicle at its recorded time, which is
		# on a tick.
		var on_tick := true
		for k in 4:
			if running[k] and not strips[k].sim.done and int(_phase[k]) != 0:
				on_tick = false
		if on_tick or not stars.is_empty():
			_release_passes()


func _finish() -> void:
	if not _recorded:
		_recorded = true
		_record()
	_set_state("result")
	if stars.is_empty() and not running.has(true):
		_all_finished()
	_do_then()


## All four done (the first time): their stars, and which was best.
func _all_finished() -> void:
	for k in 4:
		stars.append(strips[k].sim.survived())
	_show_summary()
	if Engine.get_write_movie_path() != "":
		_quit_after = 2.5


## The picked bridge's result goes into the run.
func _record() -> void:
	Run.finish(run, strips[picked].sim.survived())
	Progress.commit()
	_update_run_info()


## Runs the whole test at once, without showing it: for a run left after its
## pick, which comes back at the result. With `ticks`, only that far (1/60 s
## steps), the results not shown.
func _fast_forward(ticks := -1) -> void:
	for guard in (ticks if ticks >= 0 else 200000):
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
	if ticks >= 0:
		return
	stars = []
	for k in 4:
		var view = strips[k].card
		if view is View3D:
			view.splashes = false
		strips[k].refresh()
		if view is View3D:
			view.splashes = true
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


## A run left at its result: on to the next round, kept (or, while
## REPEAT_LEVEL is on, a new deal of the same level).
func _move_on_from_result() -> void:
	if run.stage != "result":
		return
	if REPEAT_LEVEL:
		Run.redeal(run)
	else:
		Run.advance(run)
	Progress.commit()


## On from the result: the next level, or the checkpoint or summary screen.
func _advance() -> void:
	Ahead.tapped = Time.get_ticks_msec()
	if REPEAT_LEVEL:
		Run.redeal(run)
		Progress.commit()
		_enter(true)
		return
	Run.advance(run)
	Progress.commit()
	if run.stage == "deal":
		_enter(true)
	else:
		_to_report()


## The world's intro is the score screen for a checkpoint and for a run's end.
func _to_report() -> void:
	Progress.world = int(run.world)
	_to_map()


## The replay button: a free replay if one is held, else a rewarded ad.
## Share the test as a clip (docs/GAME_PLAN.md, "Sharing a test as a clip"):
## not built yet, so the card says so for a moment.
func _on_share(k: int) -> void:
	strips[k].flash("Sharing clips is coming soon")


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
		_enter(true, true)


## Every vehicle sets off on all bridges at once: a bridge whose vehicle got
## across waits until every other bridge is done with that vehicle. Replays
## start each vehicle at the time it started in the test.
func _release_passes() -> void:
	if stars.is_empty() and state != "choose":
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


## A bridge goes grey once it has collapsed, so the eye goes to the bridges
## still in the test; it stays grey in the result.
func _grey_out(delta := 0.0) -> void:
	for st in strips:
		var out: bool = st.sim.done and st.sim.survived() < steps.size()
		if not out:
			if st.card.material != null:
				st.card.material = null
			continue
		var m := st.card.material as ShaderMaterial
		if m == null:
			m = ShaderMaterial.new()
			m.shader = OUT
			m.set_shader_parameter("amount", 0.0)
			st.card.material = m
		var was: float = m.get_shader_parameter("amount")
		# Fades in (delta 0: at once, as when coming back to a result).
		var a := 1.0 if delta <= 0.0 else minf(1.0, was + delta / GREY_FADE)
		# Only on change: a material change costs the renderer an update.
		if a != was:
			m.set_shader_parameter("amount", a)


## Whether a card has faded all the way to grey.
func _is_grey(st) -> bool:
	var m := st.card.material as ShaderMaterial
	return m != null and float(m.get_shader_parameter("amount")) >= 1.0


func _set_state(s: String) -> void:
	state = s
	if s != "choose":
		for st in strips:
			st.modulate = Color.WHITE
	if s == "choose" or s == "loading":
		for st in strips:
			st.card.material = null
	else:
		_grey_out(1.0 / 60.0)
	# During the test no bridge shows how loaded it is: reddening tells whether
	# it will hold the next test. With the result and in a replay the pick's
	# pieces redden; the other bridges' never do.
	for k in 4:
		var replay: bool = s == "run" and _replaying
		strips[k].card.tint = k == picked and (replay or s == "result")
	# Share and watch again: buttons on the pick's card.
	for k in 4:
		strips[k].watch_button.visible = s == "result" and k == picked
		strips[k].share_button.visible = s == "result" and k == picked
		strips[k].result_box.visible = s == "result" and k == picked
	var offer := Run.replay_offer(run) if s == "result" else ""
	# "Try again", beside Next level: four new bridges for the level; the better
	# result counts. It says how many are left, free ones first,
	# then those for an ad (with the "AD" chip); greyed when no ad is available.
	_try.visible = offer != ""
	_try.disabled = offer == "ad" and not Ads.available()
	_try.text = "Try again (%d)" % (int(run.free) if offer == "free" else Run.ads_left(run))
	_try.ad = offer == "ad"
	_try.queue_redraw()
	_next.visible = s == "result"
	var done := level_i + 1
	_next.text = "Checkpoint" if done in run.settings.checkpoint_levels.map(func(v): return int(v)) \
		else ("Finish run" if done >= levels.size() else "Next level")
	# The footer: the tests (chips, their stars filling as the pick carries
	# them) over the button, which during the test is off and names the test;
	# after it, the next target over Try again and Next.
	_mini_row.visible = s != "result"
	_prompt.visible = false
	_info_row.visible = s == "result"
	_start.visible = s != "result"
	_start.disabled = s == "run" or picked < 0
	_start.text = _test_text() if s == "run" else ("Start the test" if picked >= 0 else ("Pick again" if run.replayed else "Pick a bridge"))
	if s == "run" and _replaying:
		_start.disabled = false
		_start.text = "Stop replay"
	if s != "run":
		_replaying = false
	match s:
		"choose":
			# The bridges' names, until the test begins.
			for k in 4:
				strips[k].show_name(type_name(designs[k].name))
		"run":
			for k in 4:
				if not strips[k].has_result:
					strips[k].status.text = ""
					strips[k].status.visible = false
		"result":
			_show_summary()
	_update_chips()


# --- Text -------------------------------------------------------------------

func _live_text(s) -> String:
	# While the bridge is in play (settling under gravity included) the chip holds
	# only the letter; the footer shows the test.
	return ""


func _show_result(k: int) -> void:
	var s = strips[k].sim
	var n: int = s.survived()
	# On the blue, the green text of a full result is lighter than the green frames.
	var ink := Color("8BE3A9") if _bp and n == steps.size() else _colour(n)
	# In words and stars of one colour; on the pick neither: its card has the
	# result, its chip the letter alone.
	strips[k].show_stars(n, steps.size() if k != picked else 0, ink, ink)
	strips[k].status.text = _reason(s, n)
	strips[k].status.visible = k != picked
	strips[k].has_result = true
	strips[k].status.add_theme_color_override("font_color", ink)


func _reason(_s, n: int) -> String:
	if n == steps.size():
		return "Passed all three tests"
	# The first test whose vehicle didn't get across. "Failed", not "broke": a
	# bridge can break and still get the vehicle over.
	return "Failed test %d" % (n + 1)


func _show_summary() -> void:
	var mine: int = strips[picked].sim.survived()
	var col: VBoxContainer = strips[picked].result_box
	for c in col.get_children():
		col.remove_child(c)
		c.queue_free()
	# The pick's stars on a dark pill, as the run's stars are in the header.
	# The same pill as the run's stars in the header: box, text and star sizes.
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(UI.INK, 16, 12, 5))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pill)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	pill.add_child(lines)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(row)
	var word := UI.label("Result", 18, Color.WHITE, true)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(word)
	var marks := HBoxContainer.new()
	marks.add_theme_constant_override("separation", 2)
	row.add_child(marks)
	for i in steps.size():
		marks.add_child(UI.star(18) if i < mine else UI.star_mark(20, false, Color(1, 1, 1, 0.45)))
	if mine == steps.size():
		UI.celebrate(marks.get_children())
	if run.replayed and run.stage == "result":
		# A second go: the level keeps the better of the two.
		var keeps := HBoxContainer.new()
		keeps.add_theme_constant_override("separation", 4)
		keeps.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.add_child(keeps)
		keeps.add_child(UI.label("Level keeps", 12, Color(1, 1, 1, 0.75), true))
		keeps.add_child(_star_row(int(run.stars), 12, Color(1, 1, 1, 0.45)))
	# The best, once all four are done.
	var best_k := stars.find(stars.max()) if stars.size() == 4 else -1
	for k in 4:
		if k == picked:
			strips[k].highlight(_colour(mine))
			# Its frame and the result on it say which is the pick.
			strips[k].tag.visible = false
		elif k == best_k:
			strips[k].set_border(LINE, 1 if _bp else 2)
			strips[k].show_tag("Best", GOOD)
		else:
			strips[k].set_border(LINE, 1 if _bp else 2)
			strips[k].tag.visible = false


## A design's name cut to its type ("Warren truss above, one piece missing"
## -> "Warren truss"): the rest describes the very bridge, and so can tell too
## much before the test.
static func type_name(design_name: String) -> String:
	var t := design_name.get_slice(",", 0)
	if t == "The road alone":
		return "Beam"
	for cut in [" on ", " with ", " from ", " over ", " in ", " above", " below"]:
		var i := t.find(cut)
		if i > 0:
			t = t.left(i)
	return "Bowstring arch" if t == "Bowstring" else t


## Stars as on the chips: n gold, the rest empty.
func _star_row(n: int, px: int, empty := SOFT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	for i in steps.size():
		row.add_child(UI.star_mark(px, i < n, GOLD if i < n else empty))
	return row


## "Test 2 of 3": the vehicle on the bridges now.
func _test_text() -> String:
	var now := -1
	for st in strips:
		if not st.sim.done:
			now = maxi(now, st.sim.vi)
	if now < 0 and strips.all(func(st): return st.sim.done):
		now = steps.size() - 1
	return "Test %d / %d" % [clampi(now + 1, 1, steps.size()), steps.size()]


func _colour(n: int) -> Color:
	return GOOD if n == steps.size() else (BAD if n == 0 else MID)


static func _vehicle(entry: String) -> String:
	return Scenarios.vehicle_text(entry).get_slice(" (", 0)


## The run's stars and the next target.
func _update_run_info() -> void:
	_total.text = "%d" % Run.score(run)
	var t := Run.target(run)
	_need.text = "Last stretch: no more targets" if t.is_empty() else "Need"
	_need_star.visible = not t.is_empty()
	_need_rest.visible = not t.is_empty()
	if not t.is_empty():
		_need_rest.text = "%d by level %d" % [t.stars, t.level]
	# Reached already: a tick after it.
	_need_tick.visible = not t.is_empty() and Run.score(run) >= int(t.stars)


# --- Building ---------------------------------------------------------------

func _new_sim(d: Dictionary) -> RefCounted:
	var s = Builder.build(sc, d)
	s.sync = true
	s.start(steps, false, 1.0)
	return s


func _pool(scenario: Dictionary) -> Dictionary:
	var path := Scenarios.pool_path(scenario)
	if not _pools.has(path):
		_pools[path] = Scenarios.load_pool(scenario)
	return _pools[path]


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
	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)
	outer.add_child(_build_header())
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_theme_constant_override("margin_top", 8)
	outer.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)

	# The four bridges.
	_strip_box = VBoxContainer.new()
	_strip_box.add_theme_constant_override("separation", 8)
	_strip_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_strip_box)
	for k in 4:
		var st := Strip.new()
		st.tapped.connect(_on_strip.bind(k))
		st.watch_button.pressed.connect(watch_again)
		st.share_button.pressed.connect(_on_share.bind(k))
		_strip_box.add_child(st)
		if _bp:
			st.use_blueprint()
		if _3d:
			st.use_3d()
			st.card.splashed.connect(_on_splash.bind(k))
		strips.append(st)

	# Footer, the same height throughout so the cards keep theirs: a line (the
	# tests in brief, or what is happening) over a slot (the buttons, or the
	# tests' chips while the test runs).
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	page.add_child(foot)
	var line := Control.new()
	line.custom_minimum_size = Vector2(0, FOOT_LINE_H)
	foot.add_child(line)
	_prompt = _label("", 16, INK)
	_prompt.clip_text = true
	_prompt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.add_child(_prompt)
	_mini_row = HBoxContainer.new()
	_mini_row.add_theme_constant_override("separation", 4)
	_mini_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_mini_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Longer than the line, it sticks out on both sides alike, then is scaled.
	_mini_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_mini_row.grow_vertical = Control.GROW_DIRECTION_BOTH
	line.add_child(_mini_row)
	_mini_row.minimum_size_changed.connect(_fit_load_row, CONNECT_DEFERRED)
	_mini_row.resized.connect(_fit_load_row)
	# After the test: the next target.
	_info_row = HBoxContainer.new()
	_info_row.add_theme_constant_override("separation", 6)
	_info_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_info_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.add_child(_info_row)
	_need = _label("", 14, SOFT)
	_info_row.add_child(_need)
	# Golden, as the stars in the header and the result.
	_need_star = UI.star(14)
	_info_row.add_child(_need_star)
	_need_rest = _label("", 14, SOFT)
	_info_row.add_child(_need_rest)
	_need_tick = UI.tick(14, GOOD)
	_info_row.add_child(_need_tick)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(0, 58)
	foot.add_child(slot)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.add_child(buttons)
	_start = _chunky("Start the test", true)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start.pressed.connect(_on_start_pressed)
	_start.button_down.connect(func(): _wake = WAKE)
	_start.set_meta("quiet", true)
	buttons.add_child(_start)
	_try = _chunky("Try again", false)
	_try.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try.pressed.connect(_on_replay)
	buttons.add_child(_try)
	_next = _chunky("Next level", true)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_advance)
	buttons.add_child(_next)


## Back to the world's screen: the "‹" button and the phone's Back button.
func _back() -> void:
	_to_map()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]:
		# The app put away or closed mid-test: if it is closed for good, the
		# test carries on from here when it opens again.
		_save_test_time()


## The header, on blueprint paper as the world screen is: back, the world's
## name over the level's number, the run's stars in a
## dark pill. (The next target and the retries left show after the test, on
## the footer's line.)
func _build_header() -> Control:
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	band.clip_contents = true
	var paper := Blueprint.new()
	paper.drawings = false
	band.add_child(paper)
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	pad.add_theme_constant_override("margin_top", 8)
	# The bar stays at the top, beside the camera hole: right of one in the
	# left corner, left of one in the right corner. One in the middle is
	# allowed to sit over the world's name.
	var hole := UI.top_hole(self)
	if hole.get("side") == "left":
		pad.add_theme_constant_override("margin_left", maxi(10, ceili(hole.right)))
	elif hole.get("side") == "right":
		var width := get_viewport().get_visible_rect().size.x
		pad.add_theme_constant_override("margin_right", maxi(10, ceili(width - hole.left)))
	pad.add_theme_constant_override("margin_bottom", 10)
	band.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pad.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	head.add_child(UI.back_button(_back))
	var titles := VBoxContainer.new()
	# Taps beside "‹" go to it (BackButton), not to the title.
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_theme_constant_override("separation", -3)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(titles)
	_title = UI.label("", TITLE_PX, UI.PAPER_INK, true)
	# A long world name never pushes back or the stars off the screen: it
	# gets smaller to fit (_fit_title), and past that ends in "…".
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_title)
	_subtitle = UI.label("", 12, UI.PAPER_SOFT, true)
	_subtitle.clip_text = true
	titles.add_child(_subtitle)
	titles.resized.connect(_fit_title)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(UI.INK, 16, 12, 5))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	pill.add_child(row)
	row.add_child(UI.star(18))
	_total = UI.label("", 18, Color.WHITE, true)
	row.add_child(_total)
	# Music and sound are switched on the world screens (more room here).
	head.add_child(pill)
	return band


## The level's top line: the world's name as large as fits, from TITLE_PX down
## to TITLE_MIN_PX.
const TITLE_PX := 24
const TITLE_MIN_PX := 16
func _fit_title() -> void:
	var room := _title.get_parent_control().size.x
	if room <= 0.0:
		return
	var font := _title.get_theme_font("font")
	var px := TITLE_PX
	while px > TITLE_MIN_PX and font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room - 2.0:
		px -= 1
	_title.add_theme_font_size_override("font_size", px)


func _build_load_row(into: HBoxContainer, icon_h: float) -> void:
	for c in into.get_children():
		c.queue_free()
	_chips = []
	_chip_stars = []
	for i in steps.size():
		if i > 0:
			into.add_child(_label("›", 16, SOFT))
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _chip_box(false))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		chip.add_child(row)
		# The test's number, its vehicle (or both of a pair) as in the 3D view,
		# and its star, which fills when the picked bridge carries it over.
		var num := UI.label(str(i + 1), 13, SOFT, true)
		num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(num)
		var entry := String(steps[i])
		if sc.has("deck2"):
			row.add_child(_deck_icons(entry, icon_h))
		else:
			row.add_child(_group_icons(Sim.keys_of(entry), icon_h))
		if entry.ends_with(" stop"):
			# Stops halfway across.
			var stop := UI.StopSign.new(STOP_ICON)
			stop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(stop)
		var star := UI.star_mark(15, false, SOFT)
		row.add_child(star)
		into.add_child(chip)
		_chips.append(chip)
		_chip_stars.append(star)


## A vehicle's icon (assets/vehicles/icons, from tools/make_vehicle_icons.gd)
## trimmed to its own width; all icons share one height, so sizes compare.
## Every level's are the same size (see _fit_load_row).
const ICON_H := 24.0
const STOP_ICON := 19.0       # the stop sign beside a vehicle that stops halfway
## How far the second of a pair slides over the first, in icon heights.
const PAIR_OVERLAP := 0.65
## A train's wagons only touch, so that they can be counted.
const TRAIN_OVERLAP := 0.12
static var _icons := {}


## A group of vehicles crossing together, in a row: a pair overlaps, the one
## behind partly hidden.
func _group_icons(keys: Array, h: float) -> HBoxContainer:
	var cars := HBoxContainer.new()
	cars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cars.add_theme_constant_override("separation", -roundi(h * _overlap(keys)))
	for j in keys.size():
		var icon := _vehicle_icon(keys[j], h)
		# The left one drawn over the one on its right.
		icon.z_index = keys.size() - j
		cars.add_child(icon)
	return cars


## A double decker's test: both decks as lines, one over the other, each with
## what drives on it (nothing on a deck this test leaves empty).
const DECK_ICON := 0.75       # its vehicles' height, as a share of one deck's

func _deck_icons(entry: String, h: float) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_constant_override("separation", 0)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for low in [false, true]:
		var on := HBoxContainer.new()
		for l in Sim.lanes(entry):
			if l.low == low:
				on = _group_icons(l.keys, h * DECK_ICON)
		on.custom_minimum_size.y = h * DECK_ICON
		on.alignment = BoxContainer.ALIGNMENT_CENTER
		out.add_child(on)
		var line := ColorRect.new()
		line.color = SOFT
		line.custom_minimum_size = Vector2(h, 2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_child(line)
	return out


static func _overlap(keys: Array) -> float:
	return TRAIN_OVERLAP if keys.size() > 1 and Sim.VEHICLES[keys[1]].has("follow") else PAIR_OVERLAP


func _vehicle_icon(key: String, h := ICON_H) -> TextureRect:
	_icon(key)
	var t: AtlasTexture = _icons[key]
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(h * t.get_width() / t.get_height(), h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A row of tests too long for the footer is made smaller as a whole: numbers,
## vehicles, stop signs and stars keep their proportions.
func _fit_load_row() -> void:
	var room: Vector2 = (_mini_row.get_parent() as Control).size
	var need := _mini_row.get_combined_minimum_size()
	if room.x <= 0.0 or need.x <= 0.0:
		return
	_mini_row.pivot_offset = _mini_row.size / 2.0
	# The 4 above and below a chip are empty, and may lie outside the line.
	_mini_row.scale = Vector2.ONE * minf(1.0, minf(room.x / need.x, (room.y + 8.0) / need.y))


func _icon(key: String) -> AtlasTexture:
	if not _icons.has(key):
		var tex: Texture2D = load("res://assets/vehicles/icons/%s.png" % key)
		var used := tex.get_image().get_used_rect()
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(used.position.x, 0, used.size.x, tex.get_height())
		_icons[key] = at
	return _icons[key]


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
		# The star fills when the picked bridge carries that vehicle over.
		var held: bool = i < results.size() and results[i] == "held" and not results.slice(0, i).has("failed")
		var lost: bool = results.has("failed") and not held
		# Only on a change: a new style or colour makes Godot lay out and shape
		# the text again, which every frame cost over 10 ms.
		var look := [on, held, lost]
		if _chips[i].get_meta("look", []) == look:
			continue
		_chips[i].set_meta("look", look)
		_chips[i].add_theme_stylebox_override("panel", _chip_box(on))
		_chip_stars[i].full = held
		_chip_stars[i].colour = GOLD if held else (Color(SOFT, 0.45) if lost else SOFT)


## A test's chip: plain, or outlined and lit while its vehicle is on the bridges.
func _chip_box(on: bool) -> StyleBoxFlat:
	var b := _box(_chip_fill(true) if on else Color.TRANSPARENT, 12, 1, INK if on else Color.TRANSPARENT)
	b.content_margin_left = 7
	b.content_margin_right = 7
	# Room above and below the car pictures, inside the outline.
	b.content_margin_top = 4
	b.content_margin_bottom = 4
	return b


## A vehicle chip's fill: highlighted while that vehicle is on the bridges.
func _chip_fill(on: bool) -> Color:
	if _bp:
		return Color(1, 1, 1, 0.22) if on else Color(1, 1, 1, 0.1)
	return Color("FFF4D6") if on else Color("F2F4F2")


## Tapping a card picks it; after the pick, tapping the cards does nothing.
func _on_strip(k: int) -> void:
	if state == "choose":
		pick(k)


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


## The world screen's buttons: the green one for going on, the white "paper"
## one beside it.
func _chunky(text: String, primary: bool) -> Button:
	var b: Button = UI.chunky("", "green", "flat" if primary else "paper")
	b.text = text
	b.px = 18 if primary else 16
	b.custom_minimum_size = Vector2(0, 58)
	b.clip_contents = false
	return b


func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l
