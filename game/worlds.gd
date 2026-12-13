extends RefCounted
## The eight worlds in play order, with the total stars each needs to unlock
## (docs/rules.md, section 4). The order after Green hills and Workbench is a
## placeholder, to be decided; Toy room and Workbench are kept apart (both
## are indoor model worlds).

const LIST := [
	{key = "hills", name = "Green hills", unlock = 0},
	{key = "lab", name = "Workbench", unlock = 50},
	{key = "urban", name = "Urban", unlock = 108},
	{key = "toy", name = "Toy room", unlock = 172},
	{key = "industrial", name = "Industrial", unlock = 242},
	{key = "wasteland", name = "Wasteland", unlock = 316},
	{key = "jungle", name = "Mountain jungle", unlock = 394},
	{key = "space", name = "Space", unlock = 476},
]

const STARS_PER_WORLD := 90
