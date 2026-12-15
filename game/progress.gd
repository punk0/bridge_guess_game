extends RefCounted
## The player's progress, shared by the screens and saved on the device
## (docs/rules.md, sections 4 and 7): the best run in each world and the open
## runs, one a world at most. Saved at every step of a run, so closing the app never gives a
## retry.

const Worlds := preload("res://game/worlds.gd")
const Run := preload("res://game/run.gd")

const VERSION := 1

## Best finished run per world (stars). world_best() also counts the open run.
static var best_runs: Array = []
## The run in hand (game/run.gd): the one played last, or {}. It is what
## Continue goes on with. A run that has ended stays here, with
## `prev_best` (the world's best before it), until its summary is left.
static var run: Dictionary = {}
## The other worlds' open runs, the one played last at the end.
static var parked: Array = []
## The world the player opened from world select (index into worlds.gd).
static var world := 0
## The world whose level was played last: the menus play its music.
static var last_world := 0
## Sound on or off (the switch on the level screen).
static var sound := true      # effects and the background (birds, river)
static var music := true
static var save_path := "user://save.json"
## Off for screenshots and tests that set up their own progress.
static var saving := true
static var _loaded := false
## For screenshots and tests: per-world best runs and an open run that
## replace the real ones when set (see world_select.gd's demo argument).
static var demo_best: Array = []
static var demo_run: Dictionary = {}


## Reads the save once. Arguments after --: save=<name> uses another save
## file, nosave keeps everything in memory.
static func load_save() -> void:
	if _loaded:
		return
	_loaded = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("save="):
			save_path = "user://%s.json" % a.substr(5)
		elif a == "nosave":
			saving = false
	best_runs = []
	for i in Worlds.LIST.size():
		best_runs.append(0)
	if not saving or not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		return
	var saved: Array = data.get("best_runs", [])
	for i in mini(saved.size(), best_runs.size()):
		best_runs[i] = int(saved[i])
	run = data.get("run", {})
	# (Saves from before 2026-12-15 have the one run only.)
	parked = data.get("parked", [])
	last_world = clampi(int(data.get("last_world", run.get("world", 0))), 0, Worlds.LIST.size() - 1)
	sound = bool(data.get("sound", true))
	music = bool(data.get("music", true))


static func save() -> void:
	if not saving:
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({version = VERSION, best_runs = best_runs, run = run, parked = parked, last_world = last_world, sound = sound, music = music}))


## After every step of the run: records a run that has just ended, and saves.
static func commit() -> void:
	if not run.is_empty() and run.stage == "ended" and not run.has("prev_best"):
		var w := int(run.world)
		run.prev_best = int(best_runs[w])
		best_runs[w] = maxi(int(best_runs[w]), Run.score(run))
	save()


## World `i`'s run, open or just ended, or {}.
static func run_in(i: int) -> Dictionary:
	load_save()
	if not run.is_empty() and int(run.world) == i:
		return run
	for r in parked:
		if int(r.world) == i:
			return r
	return {}


## World `i`'s run ({} if it has none) becomes the one in hand; the one that
## was stays open in its own world.
static func take_up(i: int) -> void:
	var next := run_in(i)
	if not run.is_empty() and int(run.world) == i:
		return
	parked = parked.filter(func(r): return int(r.world) != i)
	if not run.is_empty() and run.stage != "ended":
		parked.append(run)
	run = next
	save()


## A level of world `i` is on screen: it is the one played last.
static func played(i: int) -> void:
	if last_world != i:
		last_world = i
		save()


## Starts a run in world `i`. One already open there ends first: its stars are
## its score. Runs in other worlds stay open.
static func start_run(i: int) -> void:
	take_up(i)
	if not run.is_empty():
		Run.quit(run, "replaced")
		commit()
	run = Run.start(i)
	save()


## Leaves an ended run's summary; the run played before it, in another world,
## is then the one in hand.
static func clear_run() -> void:
	if not run.is_empty() and run.stage == "ended":
		run = parked.pop_back() if not parked.is_empty() else {}
		save()


## A run whose checkpoint score screen or summary is waiting to be seen.
static func report_pending() -> bool:
	return demo_run.is_empty() and not run.is_empty() and run.stage in ["checkpoint", "ended"]


## The best run in world `i`: the best finished run, or the open run once it
## has more stars.
static func world_best(i: int) -> int:
	if not demo_best.is_empty():
		return demo_best[i] if i < demo_best.size() else 0
	load_save()
	var best := int(best_runs[i])
	var r := run_in(i)
	if not r.is_empty():
		best = maxi(best, Run.score(r))
	return best


## The sum of the best run in every world: what unlocks worlds.
static func grand_total() -> int:
	var n := 0
	for i in Worlds.LIST.size():
		n += world_best(i)
	return n


## Development builds (the editor and debug exports) keep every built world
## open; a release build goes by the stars alone. Argument `locks` turns this off.
static var dev_open := OS.is_debug_build() and not "locks" in OS.get_cmdline_user_args()


static func unlocked(i: int) -> bool:
	if dev_open and Worlds.built(i):
		return true
	return grand_total() >= Worlds.LIST[i].unlock


## An open run, {world, level (1-based), stars, track (stars per level
## played)}, or {} if there is none: world `i`'s, or without `i` the one in hand.
static func open_run(i := -1) -> Dictionary:
	if not demo_run.is_empty():
		return demo_run if i in [-1, int(demo_run.world)] else {}
	load_save()
	var r := run if i < 0 else run_in(i)
	if r.is_empty() or r.stage == "ended":
		return {}
	return {
		world = int(r.world),
		level = mini(Run.level(r) + 1, int(r.settings.levels)),
		stars = Run.score(r),
		track = Run.track(r),
	}
