extends RefCounted
## The player's progress, shared by the screens. Kept for the session only;
## saving to disk, and the run rules of docs/rules.md (one pick per level,
## checkpoints, replays), come with milestone 6. Until then a world's "best
## run" is the sum of its best result per level, and the open run is simply
## the next level to play in Green hills.

const Worlds := preload("res://game/worlds.gd")

## Level index (into world/levels.gd) -> best stars so far, for Green hills.
static var best := {}
## The level to play next.
static var level := 0
## The world the player opened from world select (index into worlds.gd).
static var world := 0
## For screenshots and tests: per-world best runs and an open run that
## replace the real ones when set (see world_select.gd's demo argument).
static var demo_best: Array = []
static var demo_run: Dictionary = {}


## Stars earned in Green hills so far.
static func total() -> int:
	var n := 0
	for v in best.values():
		n += v
	return n


## The best run in world `i`.
static func world_best(i: int) -> int:
	if not demo_best.is_empty():
		return demo_best[i] if i < demo_best.size() else 0
	return total() if i == 0 else 0


## The sum of the best run in every world: what unlocks worlds.
static func grand_total() -> int:
	var n := 0
	for i in Worlds.LIST.size():
		n += world_best(i)
	return n


static func unlocked(i: int) -> bool:
	return grand_total() >= Worlds.LIST[i].unlock


## The open run, {world, level (1-based), stars}, or {} when none is open.
static func open_run() -> Dictionary:
	if not demo_run.is_empty():
		return demo_run
	if level > 0 and level < 30:
		return {world = 0, level = level + 1, stars = total()}
	return {}
