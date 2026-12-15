extends RefCounted
## One run of a world, by the rules of docs/rules.md: the levels in order, one
## pick per level, a star target after levels 10 and 20, at most one replay per
## level (free ones, one at the start and one for each checkpoint, then ad ones,
## three per set of ten levels), and a score that is the stars earned.
##
## A run is a plain Dictionary, so it is saved as JSON at every step
## (game/progress.gd) and no screen is needed to play one (tools/test_rules.gd).
## Numbers read back from a save are floats: everything here reads them with
## int(). A run keeps the settings it started with.
##
## Stages:
##   deal        the level needs its four bridges (set_round)
##   choose      the bridges are shown; waiting for the pick
##   picked      the pick is final; the test is running (finish)
##   result      the result is shown; a replay may be on offer (use_replay), or
##               the player moves on (advance)
##   checkpoint  a target was reached: the score screen for the set (resume)
##   ended       the run is over: `ended` says why (complete, checkpoint, or
##               replaced: a new run was started in the same world)
## There is no quitting: a run left at any stage is resumed where it was.

const Worlds := preload("res://game/worlds.gd")


static func start(world: int) -> Dictionary:
	var w: Dictionary = Worlds.LIST[world]
	return {
		world = world,
		settings = {
			levels = Worlds.LEVELS,
			checkpoint_levels = Worlds.CHECKPOINT_LEVELS.duplicate(),
			checkpoints = w.checkpoints.duplicate(),
			ad_replays = Worlds.AD_REPLAYS_PER_SET,
			free_replays = Worlds.FREE_REPLAYS_PER_CHECKPOINT,
		},
		results = [],          # final stars of each finished level
		free = Worlds.FREE_REPLAYS_AT_START,   # free replays held
		ads_used = 0,          # ad replays used in this set of levels
		stage = "deal",
		round = {},            # the level's bridges: {load, steps, stars, designs}
		before = [],           # on a replay: the designs of the first attempt
		pick = -1,
		replayed = false,      # this level's replay has been used
		first = 0,             # stars of the first attempt, once replayed
		stars = 0,             # this level's stars, once its result is in
		checkpoint = -1,       # which checkpoint was just passed or missed
		ended = "",
	}


## The level being played, from 0 (the number of levels finished).
static func level(s: Dictionary) -> int:
	return s.results.size()


## Stars earned so far, including a result on screen that has not been moved
## on from yet.
static func score(s: Dictionary) -> int:
	var n := 0
	for v in s.results:
		n += int(v)
	if s.stage == "result":
		n += int(s.stars)
	return n


## The stars of each level played, in order (a result on screen included).
static func track(s: Dictionary) -> Array:
	var out: Array = s.results.map(func(v): return int(v))
	if s.stage == "result":
		out.append(int(s.stars))
	return out


## Which set of levels the run is in (0: before the first checkpoint).
static func stage_number(s: Dictionary) -> int:
	var n := 0
	for c in s.settings.checkpoint_levels:
		if level(s) >= int(c):
			n += 1
	return n


## Stars in each set of levels between checkpoints: [1-10, 11-20, 21-30].
static func set_scores(s: Dictionary) -> Array:
	var bounds := _bounds(s)
	var out := []
	var t := track(s)
	for k in bounds.size() - 1:
		var n := 0
		for i in range(bounds[k], mini(bounds[k + 1], t.size())):
			n += t[i]
		out.append(n)
	return out


static func _bounds(s: Dictionary) -> Array:
	var out := [0]
	for c in s.settings.checkpoint_levels:
		out.append(int(c))
	out.append(int(s.settings.levels))
	return out


## The longest streak of 3-star levels.
static func streak(s: Dictionary) -> int:
	var best := 0
	var now := 0
	for v in track(s):
		now = now + 1 if v == 3 else 0
		best = maxi(best, now)
	return best


## The next checkpoint: {level, stars} (the level it comes after and the total
## needed), or {} once both are passed.
static func target(s: Dictionary) -> Dictionary:
	var levels: Array = s.settings.checkpoint_levels
	for k in levels.size():
		if level(s) < int(levels[k]):
			return {level = int(levels[k]), stars = int(s.settings.checkpoints[k])}
	return {}


static func ads_left(s: Dictionary) -> int:
	return int(s.settings.ad_replays) - int(s.ads_used)


## The level's bridges, as soon as it is shown: {load, steps, stars (what the
## advance test gave each), designs (the four, in the order shown)}.
static func set_round(s: Dictionary, round: Dictionary) -> void:
	assert(s.stage == "deal")
	s.round = round
	s.pick = -1
	s.stage = "choose"


## The pick is final the moment the test starts.
static func pick(s: Dictionary, k: int) -> void:
	assert(s.stage == "choose" and k >= 0 and k < 4)
	s.pick = k
	s.stage = "picked"
	s.erase("test_ticks")


## The test's result: the stars the picked bridge earned in the simulation.
## The player gets the higher of that and the advance test's result, and a
## replayed level keeps the better of its two attempts.
static func finish(s: Dictionary, sim_stars: int) -> void:
	assert(s.stage == "picked")
	var got := maxi(sim_stars, int(s.round.stars[int(s.pick)]))
	s.stars = maxi(got, int(s.first)) if s.replayed else got
	s.stage = "result"


## The replay on offer for the result on screen: "free", "ad" or "" (none:
## three stars, already replayed, or no replays left). Free ones go first.
static func replay_offer(s: Dictionary) -> String:
	if s.stage != "result" or s.replayed or int(s.stars) >= 3:
		return ""
	if int(s.free) > 0:
		return "free"
	if ads_left(s) > 0:
		return "ad"
	return ""


## Takes the replay on offer (for "ad": once the reward is confirmed, or a
## purchase stands in for it). The level then needs new bridges, none of them
## from `before`. False if that replay is not on offer.
static func use_replay(s: Dictionary, kind: String) -> bool:
	if kind == "" or replay_offer(s) != kind:
		return false
	if kind == "free":
		s.free = int(s.free) - 1
	else:
		s.ads_used = int(s.ads_used) + 1
	s.replayed = true
	s.first = int(s.stars)
	s.before = s.round.designs
	s.round = {}
	s.pick = -1
	s.stage = "deal"
	return true


## Moves on from a result: to the next level, to a checkpoint's score screen,
## or to the end of the run (after the last level, or at a missed target).
static func advance(s: Dictionary) -> void:
	assert(s.stage == "result")
	s.results.append(int(s.stars))
	s.round = {}
	s.before = []
	s.pick = -1
	s.replayed = false
	s.first = 0
	s.stars = 0
	var done: int = s.results.size()
	var levels: Array = s.settings.checkpoint_levels
	for k in levels.size():
		if done == int(levels[k]):
			s.checkpoint = k
			if score(s) < int(s.settings.checkpoints[k]):
				s.stage = "ended"
				s.ended = "checkpoint"
			else:
				s.stage = "checkpoint"
				s.free = int(s.free) + int(s.settings.free_replays)
				s.ads_used = 0
			return
	if done >= int(s.settings.levels):
		s.stage = "ended"
		s.ended = "complete"
	else:
		s.stage = "deal"


## For testing: the same level again, a new deal, its result not kept.
static func redeal(s: Dictionary) -> void:
	assert(s.stage == "result")
	s.round = {}
	s.before = []
	s.pick = -1
	s.replayed = false
	s.first = 0
	s.stars = 0
	s.stage = "deal"


## On from a passed checkpoint's score screen.
static func resume(s: Dictionary) -> void:
	assert(s.stage == "checkpoint")
	s.stage = "deal"


## Ends the run early, when a new run is started ("replaced"). A result on
## screen counts; a level still being chosen or tested does not.
static func quit(s: Dictionary, why := "replaced") -> void:
	if s.stage == "ended":
		return
	if s.stage == "result":
		s.results.append(int(s.stars))
	s.round = {}
	s.before = []
	s.free = 0
	s.stage = "ended"
	s.ended = why


## For a run that ended at a checkpoint: {level, stars} of the target missed.
static func missed(s: Dictionary) -> Dictionary:
	if s.ended != "checkpoint":
		return {}
	var k := int(s.checkpoint)
	return {level = int(s.settings.checkpoint_levels[k]), stars = int(s.settings.checkpoints[k])}
