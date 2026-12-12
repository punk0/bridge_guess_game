extends RefCounted
## The order of a world's levels. Each scenario is played at three tiers;
## the levels climb a staircase: a new scenario at tier 1, then the ones before
## it come back a tier harder.
##   Brook 1 | Mill river 1, Brook 2 | Wide river 1, Mill river 2, Brook 3 | ...
## Difficulty rises smoothly, scenarios keep rotating, and each returns harder.

const Scenarios := preload("res://world/scenarios.gd")


## Green hills levels in order: [{scenario (index into Scenarios.HILLS), tier}].
static func hills() -> Array:
	return staircase(Scenarios.HILLS.size())


static func staircase(scenarios: int) -> Array:
	var out := []
	for step in scenarios + 2:
		# Along each step: the newest scenario first, at tier 1.
		for tier in [1, 2, 3]:
			var i: int = step - (tier - 1)
			if i >= 0 and i < scenarios:
				out.append({scenario = i, tier = tier})
	return out


static func text(level: Dictionary) -> String:
	return "%s %d" % [Scenarios.HILLS[level.scenario].name, level.tier]
