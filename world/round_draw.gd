extends RefCounted
## Draws a round: a test load and four designs from a scenario's pool, one
## that gets 0 stars under that load, one 1, one 2 and one 3, in random order.
## Used by the game and by the offline tools.
##
## A pool design carries `labels`: one per load the scenario uses (in the
## order of the pool file's `loads`), each {stars, fell, margin, peak, ...}.
## stars: vehicles across (0 to 3). margin: how much lighter or heavier the
## vehicles can be with the same result. peak: the most loaded piece, as a
## fraction of breaking.

const Loads := preload("res://world/loads.gd")

## Per tier (1, 2, 3): the margin a result needs, and how close to breaking a
## bridge that carries all three vehicles may come.
const NEED_MARGIN := [0.15, 0.08, 0.03]
const HOLDER_PEAK := [0.9, 0.95, 0.98]
## Per tier: the share of rounds that may use a bridge that falls on its own
## (an obvious 0, so rarer as tiers rise).
const FELL_CHANCE := [0.35, 0.2, 0.1]


## Whether a result is clear enough for a tier. A bridge that starts breaking
## under its own weight only counts as a 0: one that falls apart and still
## scores would look wrong to the player.
static func qualifies(lab: Dictionary, tier: int) -> bool:
	if lab.fell and lab.stars > 0:
		return false
	if lab.margin < NEED_MARGIN[tier - 1] - 0.001:
		return false
	if lab.stars == 3 and lab.peak > HOLDER_PEAK[tier - 1]:
		return false
	return true


## The load slots (positions in `loads`) a tier may draw.
static func slots(loads: Array, tier: int) -> Array:
	var out := []
	for i in loads.size():
		if Loads.HILLS[loads[i]].tier <= tier:
			out.append(i)
	return out


## For one load slot and tier: the designs for each star count, [[0], [1], [2], [3]].
## A star count no design reaches with the tier's margin uses the next tier's
## (a scenario with few possible designs, like the Barge channel, plays a little
## tighter at tier 1 rather than losing the load).
static func options(designs: Array, slot: int, tier: int) -> Array:
	var out := [[], [], [], []]
	for d in designs:
		var lab: Dictionary = d.labels[slot]
		if qualifies(lab, tier):
			out[int(lab.stars)].append(d)
	if tier < 3:
		for s in 4:
			if out[s].is_empty():
				out[s] = designs.filter(func(d): return int(d.labels[slot].stars) == s \
					and qualifies(d.labels[slot], tier + 1))
	return out


## A round for a tier: {load (index into Loads.HILLS), slot, ids (four, in
## the order shown), stars (theirs, same order)}. {} if the pool cannot make one.
static func draw(pool: Dictionary, tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var designs: Array = pool.designs
	var z := _looks_z(designs)
	var candidates := slots(pool.loads, tier)
	# Try loads in random order until one has all four star counts.
	while not candidates.is_empty():
		var slot: int = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
		var opts := options(designs, slot, tier)
		if opts.any(func(o): return o.is_empty()):
			continue
		var best: Array = []
		for attempt in 12:
			var pick := []
			for s in 4:
				pick.append(_choose(opts[s], s, tier, z, rng, slot))
			if _families(pick) >= (4 if tier == 1 else 3) or attempt == 11:
				best = pick
				break
		# Shuffle with our own generator, so a seed always gives the same round.
		for i in range(best.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = best[i]
			best[i] = best[j]
			best[j] = t
		return {
			load = pool.loads[slot],
			slot = slot,
			ids = best.map(func(d): return d.id),
			stars = best.map(func(d): return int(d.labels[slot].stars)),
		}
	return {}


## Picks one design for a star count. Easy tiers favour designs that look as
## strong as they are; hard tiers favour ones that look stronger or weaker
## than they are, and unusual variants.
static func _choose(list: Array, stars: int, tier: int, z: Dictionary, rng: RandomNumberGenerator,
		slot: int) -> Dictionary:
	var usable := list
	# A bridge that falls on its own is an obvious 0: only in some rounds.
	if stars == 0 and rng.randf() > FELL_CHANCE[tier - 1]:
		var standing := list.filter(func(d): return not d.labels[slot].fell)
		if not standing.is_empty():
			usable = standing
	var weights := []
	var total := 0.0
	for d in usable:
		# Positive when the design looks weaker than its result, or stronger.
		var surprise: float = -z[d.id] * (stars - 1.5) / 1.5
		var w := 1.0
		if tier == 1:
			w = exp(-1.5 * surprise)
		elif tier == 3:
			w = exp(1.5 * surprise) * (2.0 if d.get("variant", "") != "" else 1.0)
		# Higher tiers want the four bridges closer in what they can carry: results
		# near the edge (a small margin: a little more or less weight would change
		# the stars), and holders that come close to breaking.
		var lab: Dictionary = d.labels[slot]
		if tier >= 2:
			if tier == 3:
				w *= 3.0 if lab.margin < 0.05 else (2.0 if lab.margin < 0.1 else 1.0)
			elif lab.margin < 0.1:
				w *= 2.0
			if stars == 3:
				w *= 1.0 + (4.0 if tier == 3 else 2.0) * maxf(0.0, lab.peak - 0.7)
		weights.append(w)
		total += w
	var x := rng.randf() * total
	for i in usable.size():
		x -= weights[i]
		if x <= 0.0:
			return usable[i]
	return usable[-1]


static func _families(pick: Array) -> int:
	var f := {}
	for d in pick:
		f[d.family] = true
	return f.size()


## How strong each design looks compared with the rest of the pool.
static func _looks_z(designs: Array) -> Dictionary:
	var mean := 0.0
	for d in designs:
		mean += d.looks
	mean /= maxf(1.0, designs.size())
	var sd := 0.0
	for d in designs:
		sd += (d.looks - mean) * (d.looks - mean)
	sd = maxf(0.01, sqrt(sd / maxf(1.0, designs.size())))
	var z := {}
	for d in designs:
		z[d.id] = (d.looks - mean) / sd
	return z


## For tools: per tier, how many loads can make a round, the fewest designs
## any star count has, and how many different rounds there are.
static func coverage(pool: Dictionary) -> Dictionary:
	var out := {}
	for tier in [1, 2, 3]:
		var usable := 0
		var fewest := 999
		var rounds := 0.0
		var weak := []
		var all := slots(pool.loads, tier)
		for slot in all:
			var opts := options(pool.designs, slot, tier)
			var counts: Array = opts.map(func(o): return o.size())
			var lo: int = counts.min()
			fewest = mini(fewest, lo)
			if lo > 0:
				usable += 1
				rounds += counts[0] * counts[1] * counts[2] * counts[3] * 24.0
			if lo < 2:
				weak.append("%s %s" % [Loads.text(pool.loads[slot]), counts])
		out[str(tier)] = {loads = all.size(), usable = usable, fewest = fewest, rounds = rounds, thin = weak}
	return out
