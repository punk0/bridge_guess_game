extends RefCounted
## The eight worlds in play order, with the total stars each needs to unlock
## (docs/rules.md, section 4) and the stars a run needs by levels 10 and 20
## (section 3). The order was decided on 2026-12-13. The unlock totals and
## checkpoints go with the position in the list, not with the world.

const LIST := [
	{key = "hills", name = "Green hills", unlock = 0, checkpoints = [16, 34]},
	{key = "industrial", name = "Industrial", unlock = 50, checkpoints = [17, 36]},
	{key = "toy", name = "Toy room", unlock = 108, checkpoints = [18, 38]},
	{key = "jungle", name = "Mountain jungle", unlock = 172, checkpoints = [20, 42]},
	{key = "lab", name = "Workbench", unlock = 242, checkpoints = [21, 44]},
	{key = "urban", name = "Urban", unlock = 316, checkpoints = [22, 46]},
	{key = "wasteland", name = "Wasteland", unlock = 394, checkpoints = [24, 50]},
	{key = "space", name = "Space", unlock = 476, checkpoints = [25, 52]},
]

const STARS_PER_WORLD := 90
const LEVELS := 30
## The levels after which a run's checkpoints come.
const CHECKPOINT_LEVELS := [10, 20]
## Replays (docs/rules.md, section 5): ad replays allowed in each set of
## levels between checkpoints, and free replays earned by passing a checkpoint.
const AD_REPLAYS_PER_SET := 3
const FREE_REPLAYS_PER_CHECKPOINT := 1
