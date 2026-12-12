extends RefCounted
## The player's progress, shared by the screens. Kept for the session only;
## saving to disk comes with milestone 6.

## Level index (into world/levels.gd) -> best stars so far.
static var best := {}
## The level to play next.
static var level := 0


static func total() -> int:
	var n := 0
	for v in best.values():
		n += v
	return n
