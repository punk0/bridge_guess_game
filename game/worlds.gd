extends RefCounted
## The eight worlds in play order, with the total stars each needs to unlock
## (docs/rules.md, section 4) and the stars a run needs by levels 10 and 20
## (section 3). The order after Green hills and Workbench is a
## placeholder, to be decided; Toy room and Workbench are kept apart (both
## are indoor model worlds).

const LIST := [
	{key = "hills", name = "Green hills", unlock = 0, checkpoints = [16, 34]},
	{key = "lab", name = "Workbench", unlock = 50, checkpoints = [17, 36]},
	{key = "urban", name = "Urban", unlock = 108, checkpoints = [18, 38]},
	{key = "toy", name = "Toy room", unlock = 172, checkpoints = [20, 42]},
	{key = "industrial", name = "Industrial", unlock = 242, checkpoints = [21, 44]},
	{key = "wasteland", name = "Wasteland", unlock = 316, checkpoints = [22, 46]},
	{key = "jungle", name = "Mountain jungle", unlock = 394, checkpoints = [24, 50]},
	{key = "space", name = "Space", unlock = 476, checkpoints = [25, 52]},
]

const STARS_PER_WORLD := 90
const LEVELS := 30
## The levels after which a run's checkpoints come.
const CHECKPOINT_LEVELS := [10, 20]
