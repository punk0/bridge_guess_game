extends SceneTree
## Tests for the run rules of docs/rules.md (its section 10), without a screen.
## Run: godot --headless --path . --script res://tools/test_rules.gd

const Run := preload("res://game/run.gd")
const Progress := preload("res://game/progress.gd")
const Worlds := preload("res://game/worlds.gd")
const Scenarios := preload("res://world/scenarios.gd")
const Draw := preload("res://world/round_draw.gd")

var _fails := 0
var _checks := 0


func _init() -> void:
	Progress.save_path = "user://test_rules.json"
	Progress._loaded = true
	_reset()
	_checkpoints()
	_replays()
	_ad_replays()
	_free_replays()
	_a_run_in_each_world()
	_best_and_unlock()
	_saving()
	_summary()
	_draws()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.save_path))
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL  " + what)


func _reset() -> void:
	Progress.run = {}
	Progress.parked = []
	Progress.best_runs = []
	for i in Worlds.LIST.size():
		Progress.best_runs.append(0)
	Progress.saving = false


## Deals a level, picks the bridge worth `stars` and finishes the test.
func _play(s: Dictionary, stars: int) -> void:
	Run.set_round(s, {load = 0, steps = [], stars = [0, 1, 2, 3], designs = [{id = "a"}, {id = "b"}, {id = "c"}, {id = "d"}]})
	Run.pick(s, stars)
	Run.finish(s, stars)


## Plays `stars` (one entry per level) and moves on after each.
func _levels(s: Dictionary, stars: Array) -> void:
	for v in stars:
		if s.stage == "checkpoint":
			Run.resume(s)
		_play(s, v)
		Run.advance(s)


## Ends the open run early, as starting a new run does.
func _end() -> void:
	Run.quit(Progress.run)
	Progress.commit()


func _spread(total: int, n := 10) -> Array:
	var out := []
	for i in n:
		out.append(mini(3, total))
		total -= out[-1]
	return out


func _checkpoints() -> void:
	var t: Array = Worlds.LIST[0].checkpoints
	var s := Run.start(0)
	_levels(s, _spread(t[0] - 1))
	_ok(s.stage == "ended" and s.ended == "checkpoint", "ends at level 10 below the target")
	_ok(Run.score(s) == t[0] - 1, "stars before a missed checkpoint still count")
	_ok(Run.missed(s) == {level = 10, stars = t[0]}, "the missed target is reported")
	s = Run.start(0)
	_levels(s, _spread(t[0]))
	_ok(s.stage == "checkpoint", "continues at exactly the target")
	_levels(s, _spread(t[1] - t[0] - 1))
	_ok(s.stage == "ended" and s.ended == "checkpoint" and Run.missed(s).level == 20, "ends at level 20 below the cumulative target")
	s = Run.start(0)
	_levels(s, _spread(t[0]))
	_levels(s, _spread(t[1] - t[0]))
	_ok(s.stage == "checkpoint" and Run.level(s) == 20, "continues at exactly the level 20 target")
	_levels(s, _spread(0))
	_ok(s.stage == "ended" and s.ended == "complete" and Run.level(s) == 30, "ends after level 30")
	# The check comes after a replay of level 10.
	s = Run.start(0)
	_levels(s, _spread(t[0] - 3, 9))
	s.free = 1
	_play(s, 0)
	_ok(Run.use_replay(s, "free"), "level 10 can be replayed")
	_play(s, 3)
	Run.advance(s)
	_ok(s.stage == "checkpoint", "the checkpoint counts level 10's replay")


func _replays() -> void:
	var s := Run.start(0)
	s.free = 0
	_play(s, 3)
	_ok(Run.replay_offer(s) == "", "no replay after 3 stars")
	Run.advance(s)
	_play(s, 2)
	_ok(Run.replay_offer(s) == "ad", "a replay is offered after less than 3 stars")
	_ok(Run.use_replay(s, "ad"), "the replay is taken")
	_ok(s.stage == "deal" and s.before.size() == 4, "a replay needs new bridges and remembers the old")
	_play(s, 1)
	_ok(int(s.stars) == 2, "a replay keeps the better result (worse second try)")
	_ok(Run.replay_offer(s) == "" and not Run.use_replay(s, "ad"), "a level cannot be replayed twice")
	Run.advance(s)
	_ok(s.results[-1] == 2, "the better result is the level's score")
	_play(s, 0)
	Run.use_replay(s, "ad")
	_play(s, 3)
	_ok(int(s.stars) == 3, "a replay keeps the better result (better second try)")
	# The advance test's result counts when it is higher than the simulation's.
	Run.advance(s)
	Run.set_round(s, {stars = [0, 1, 2, 3], designs = []})
	Run.pick(s, 2)
	Run.finish(s, 1)
	_ok(int(s.stars) == 2, "the higher of the simulation and the advance test is awarded")


func _ad_replays() -> void:
	var s := Run.start(0)
	s.free = 0
	for i in 3:
		_play(s, 2)
		_ok(Run.use_replay(s, "ad"), "ad replay %d of the set" % (i + 1))
		_play(s, 2)
		Run.advance(s)
	_play(s, 2)
	_ok(Run.replay_offer(s) == "" and not Run.use_replay(s, "ad"), "the fourth ad replay in a set is refused")
	Run.advance(s)
	_levels(s, [3, 3, 3, 3, 3, 3])
	_ok(s.stage == "checkpoint" and Run.ads_left(s) == 3, "the ad count resets at level 11")
	s.free = 0
	_levels(s, [2, 2, 2, 2, 2, 2, 2, 2, 2])
	_play(s, 2)
	Run.use_replay(s, "ad")
	_play(s, 2)
	Run.advance(s)
	_ok(s.stage == "checkpoint" and Run.ads_left(s) == 3, "the ad count resets at level 21")


func _free_replays() -> void:
	var s := Run.start(0)
	_ok(int(s.free) == 1, "a run starts with one free replay")
	_play(s, 1)
	_ok(Run.replay_offer(s) == "free" and Run.use_replay(s, "free") and int(s.free) == 0, "it can be used at level 1")
	_play(s, 2)
	_ok(Run.replay_offer(s) == "", "and not twice on the same level")
	Run.advance(s)
	_play(s, 1)
	_ok(Run.replay_offer(s) == "ad", "with it gone, an ad replay is offered")
	s = Run.start(0)
	_levels(s, _spread(30))
	_ok(int(s.free) == 2, "unused it carries over, and checkpoint 1 adds one")
	s.free = 1
	Run.resume(s)
	_play(s, 1)
	_ok(Run.replay_offer(s) == "free", "while a free replay is held, the replay uses it")
	_ok(not Run.use_replay(s, "ad"), "no ad replay while a free one is held")
	Run.advance(s)
	_levels(s, _spread(27, 9))
	_ok(int(s.free) == 2, "an unused free replay carries over, and checkpoint 2 adds one")
	Run.resume(s)
	_play(s, 1)
	Run.use_replay(s, "free")
	_ok(int(s.free) == 1 and Run.ads_left(s) == 3, "a free replay does not use an ad replay")
	_play(s, 1)
	Run.quit(s)
	_ok(int(s.free) == 0, "free replays are lost when the run ends")
	_ok(Run.score(s) == 30 + 1 + 27 + 1, "a run ended on a result counts that result")


func _a_run_in_each_world() -> void:
	_reset()
	Progress.start_run(0)
	_levels(Progress.run, [3, 3, 2])
	Progress.commit()
	Progress.start_run(1)
	_ok(int(Progress.run.world) == 1 and Run.level(Progress.run) == 0, "the new run is the one in hand")
	_ok(Progress.open_run(0).get("level") == 4 and Progress.open_run(0).get("stars") == 8, "a run in another world stays open, where it was")
	_ok(Progress.best_runs[0] == 0 and Progress.world_best(0) == 8 and Progress.grand_total() == 8, "a run left open still counts toward the total")
	_levels(Progress.run, [1, 1])
	Progress.take_up(0)
	_ok(int(Progress.run.world) == 0 and Run.level(Progress.run) == 3 and Progress.open_run(1).get("level") == 3, "going back to a world takes up its run and keeps the other")
	_ok(Progress.open_run().world == 0, "Continue goes on with the run played last")
	Progress.start_run(0)
	_ok(Progress.best_runs[0] == 8 and Run.level(Progress.run) == 0, "a new run in the same world ends the open one and records its score")
	_ok(Progress.open_run(1).get("level") == 3 and Progress.parked.size() == 1, "and leaves the other world's alone")
	_levels(Progress.run, _spread(0))
	Progress.commit()
	_ok(Progress.report_pending() and Progress.open_run(0).is_empty(), "an ended run is no longer open")
	Progress.clear_run()
	_ok(int(Progress.run.world) == 1 and Progress.parked.is_empty(), "after its summary the other world's run is in hand")
	# Through a save, and from a save of before there were several.
	Progress.saving = true
	Progress.start_run(0)
	Progress._loaded = false
	Progress.run = {}
	Progress.parked = []
	Progress.load_save()
	_ok(int(Progress.run.world) == 0 and Progress.open_run(1).get("level") == 3, "every open run is saved")
	var f := FileAccess.open(Progress.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({version = 1, best_runs = [40], run = Progress.run_in(1)}))
	f.close()
	Progress._loaded = false
	Progress.load_save()
	_ok(int(Progress.run.world) == 1 and Progress.parked.is_empty() and Progress.best_runs[0] == 40, "a save from before keeps its run")
	_ok(Progress.last_world == 1, "and the menus play the music of that run's world")
	Progress.played(0)
	Progress._loaded = false
	Progress.load_save()
	_ok(Progress.last_world == 0, "the world played last is saved")
	Progress.saving = false


func _best_and_unlock() -> void:
	_reset()
	Progress.dev_open = true
	_ok(Progress.unlocked(3) and not Progress.unlocked(4), "development builds open the built worlds only")
	Progress.dev_open = false
	_ok(Progress.unlocked(0) and not Progress.unlocked(1), "only world 1 is open at the start")
	Progress.start_run(0)
	_levels(Progress.run, _spread(30))
	_ok(Progress.world_best(0) == 30 and Progress.grand_total() == 30, "the open run counts as the best run")
	Run.resume(Progress.run)
	_levels(Progress.run, [3, 3, 3, 3, 3, 3])
	_play(Progress.run, 1)
	_ok(Progress.grand_total() == 49 and not Progress.unlocked(1), "one star short: world 2 stays locked")
	Run.use_replay(Progress.run, "free")
	_play(Progress.run, 2)
	_ok(Progress.grand_total() == 50 and Progress.unlocked(1), "world 2 unlocks in the middle of a run, exactly at its total")
	_end()
	_ok(Progress.best_runs[0] == 50 and int(Progress.run.prev_best) == 0, "a finished run is recorded as the best")
	Progress.clear_run()
	# A run cut at a checkpoint can be the best; a worse run leaves the best alone.
	Progress.start_run(0)
	_levels(Progress.run, _spread(10))
	Progress.commit()
	_ok(Progress.run.ended == "checkpoint" and Progress.best_runs[0] == 50, "a worse run leaves the best run alone")
	_ok(Progress.world_best(0) == 50, "the best run shows, not the ended run")
	_reset()
	Progress.start_run(0)
	_levels(Progress.run, _spread(12))
	Progress.commit()
	_ok(Progress.best_runs[0] == 12, "a run cut at a checkpoint can be the best run")


func _saving() -> void:
	_reset()
	Progress.saving = true
	Progress.start_run(0)
	_levels(Progress.run, _spread(20))
	Run.resume(Progress.run)
	_levels(Progress.run, [2, 1])
	_play(Progress.run, 1)
	Run.use_replay(Progress.run, "free")
	Progress.run.settings.checkpoints = [1, 99]
	Run.set_round(Progress.run, {load = 4, steps = ["car", "van"], stars = [3, 0, 2, 1], designs = [{id = "w"}, {id = "x"}, {id = "y"}, {id = "z"}]})
	Progress.commit()
	# Numbers come back from JSON as floats: compare after the same round trip.
	var before := JSON.stringify(JSON.parse_string(JSON.stringify(Progress.run)))
	Progress.run = {}
	Progress.best_runs = []
	Progress._loaded = false
	Progress.load_save()
	var s := Progress.run
	_ok(JSON.stringify(s) == before, "a saved run reads back the same")
	_ok(Run.level(s) == 12 and Run.score(s) == 23, "a saved run resumes at the right level with the right total")
	_ok(int(s.free) == 1 and Run.ads_left(s) == 3 and s.replayed, "and with the right replay counts")
	_ok(s.stage == "choose" and s.round.designs[2].id == "y", "closing before the pick brings back the same four bridges")
	Run.pick(s, 3)
	Progress.commit()
	Progress._loaded = false
	Progress.load_save()
	s = Progress.run
	_ok(s.stage == "picked" and int(s.pick) == 3, "closing after the pick keeps the pick")
	Run.finish(s, 0)
	Progress.commit()
	Progress._loaded = false
	Progress.load_save()
	s = Progress.run
	_ok(s.stage == "result" and int(s.stars) == 1, "closing on the result keeps the result")
	Run.advance(s)
	_levels(s, [3, 3, 3, 3, 3, 3, 3])
	_ok(s.stage == "ended" and Run.missed(s).stars == 99, "a saved run keeps the settings it started with")
	Progress.saving = false


func _summary() -> void:
	_reset()
	Progress.best_runs[0] = 40
	Progress.start_run(0)
	var s := Progress.run
	_levels(s, [3, 3, 1, 3, 3, 3, 0, 2, 2, 2])
	Run.resume(s)
	_play(s, 1)
	Run.use_replay(s, "free")
	_play(s, 3)
	Run.advance(s)
	_levels(s, [3, 3, 3, 3, 0, 3, 3, 3, 1])
	Run.resume(s)
	_levels(s, [1, 1])
	_end()
	_ok(Run.set_scores(s) == [22, 25, 2], "stars per set of ten levels")
	_ok(Run.score(s) == 49, "the run's total")
	_ok(Run.streak(s) == 5, "the longest 3-star streak counts a replay's result")
	_ok(Run.score(s) > int(s.prev_best), "a run that beat the best is a new best")
	Progress.clear_run()
	Progress.start_run(0)
	_levels(Progress.run, [3, 3])
	_end()
	_ok(Run.score(Progress.run) <= int(Progress.run.prev_best) and int(Progress.run.prev_best) == 49, "a run that did not is compared with the best")


func _draws() -> void:
	var rounds := 0
	var bad := 0
	var repeats := 0
	var none := 0
	var loosened := [0, 0, 0]
	for sc: Dictionary in Scenarios.all():
		var pool := Scenarios.load_pool(sc)
		var by := {}
		for d in pool.designs:
			by[d.id] = d
		for tier in [1, 2, 3]:
			for seed in 60:
				var rng := RandomNumberGenerator.new()
				rng.seed = seed
				var r := Draw.draw(pool, tier, rng)
				rounds += 1
				var sorted: Array = r.stars.duplicate()
				sorted.sort()
				if sorted != [0, 1, 2, 3]:
					bad += 1
				var shown: Array = r.ids.map(func(id): return by[id])
				var again := Draw.draw_replay(pool, tier, rng, shown)
				if again.is_empty():
					none += 1
					continue
				loosened[again.loosened] += 1
				sorted = again.stars.duplicate()
				sorted.sort()
				if sorted != [0, 1, 2, 3]:
					bad += 1
				for id in again.ids:
					if id in r.ids:
						repeats += 1
				if again.loosened == 0:
					var gone: Array = shown.map(func(d): return Draw.shape(d, int(pool.bays), tier >= 2))
					for id in again.ids:
						var sh := Draw.shape(by[id], int(pool.bays), tier >= 2)
						if gone.any(func(g): return Draw.similarity(sh, g) >= Draw.SAME_SHAPE):
							repeats += 1
	_ok(bad == 0, "every draw has exactly one bridge of each star value (%d bad of %d)" % [bad, rounds])
	_ok(none == 0, "a replay round can always be dealt (%d could not)" % none)
	_ok(repeats == 0, "a replay never deals a bridge just shown, or one of the same shape")
	print("replay rounds by how far the shape test was loosened (0 none, 1 exact shape, 2 the four only): %s" % [loosened])
