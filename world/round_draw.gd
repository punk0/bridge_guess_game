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
## Two designs sharing at least this share of their pieces (by where they run,
## whatever the material) are the same shape: never in one round, or the
## material alone gives the answer. From tier 2, height is ignored too, so the
## same pattern at another height (a taller truss, a higher arch) counts as the
## same shape: telling those apart is too easy for a hard level.
const SAME_SHAPE := 0.5
## A bridge with a piece left out is easy to read: common in a world's first
## levels, rarer as it goes on. Its weight when picked is multiplied by
## MISSING_LATE ^ progress (progress 0 at the first level, 1 at the last).
const MISSING_LATE := 0.05
## No design gets more than this share of the picks for its star count while
## there are others, however well it fits the tier: one bridge used to win nine
## rounds in ten of some easy levels, and players learned it (2026-12-15).
const MOST_SHARE := 0.25
## Per tier: the share of rounds made to read right, where the bridge that
## carries everything looks the strongest of the four. The share limit brings in
## winners that look plainer; this gives them plainer company, so a level is as
## easy to read as before the limit. Not all of them, or the heaviest bridge
## would always be the answer.
## By world, set so that going by looks does as well as it did before the pools
## were made again for the calmer bridges (2026-12-15); Green hills and Industrial again for their
## stiff joints (2026-12-17).
const READS_RIGHT := {hills = [0.7, 0.36, 0.3], industrial = [0.95, 0.55, 0.43], toy = [0.65, 0.5, 0.3], jungle = [0.65, 0.28, 0.13]}


## Double deckers, by tier: the share of rounds where one of the losers would
## beat the winner under another of the place's loads, so the answer hangs on
## which deck takes the heavy one (user, 2026-12-16).
const DECK_MATTERS := [0.5, 0.65, 0.75]
## READS_RIGHT for them: the lopsided ones fool the eye more, and going by looks
## should still do a little better than picking blind.
const READS_RIGHT_DECKS := [0.65, 0.45, 0.5]


## Whether each of two designs beats the other under some load, clearly enough.
static func are_rivals(a: Dictionary, b: Dictionary) -> bool:
	var up := false
	var down := false
	for i in a.labels.size():
		var p: Dictionary = a.labels[i]
		var q: Dictionary = b.labels[i]
		if p.stars == q.stars or p.margin < NEED_MARGIN[2] or q.margin < NEED_MARGIN[2]:
			continue
		up = up or p.stars > q.stars
		down = down or p.stars < q.stars
		if up and down:
			return true
	return false


## Whether a result is clear enough for a tier. A bridge that starts breaking
## under its own weight still scores every vehicle that gets across first.
static func qualifies(lab: Dictionary, tier: int) -> bool:
	if lab.margin < NEED_MARGIN[tier - 1] - 0.001:
		return false
	if lab.stars == 3 and lab.peak > HOLDER_PEAK[tier - 1]:
		return false
	return true


## The load slots (positions in `loads`) a tier may draw.
static func slots(loads: Array, tier: int) -> Array:
	var out := []
	for i in loads.size():
		if Loads.ALL[loads[i]].tier <= tier:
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
	# Fewer than two clear enough for this tier: the next tier's too, so one
	# bridge is not the only choice (and a new clear one does not crowd out
	# the several the next tier had).
	if tier < 3:
		for s in 4:
			if out[s].size() < 2:
				out[s] = designs.filter(func(d): return int(d.labels[slot].stars) == s \
					and qualifies(d.labels[slot], tier + 1))
	return out


## A round for a tier: {load (index into Loads.ALL), slot, ids (four, in
## the order shown), stars (theirs, same order), clash (true when two of the
## four are alike: no load could avoid it)}. {} if the pool cannot make one.
## For checking the screens (level screen arg `load=N`): only this load (an
## index into Loads.ALL) is drawn, when the pool can make a round with it.
static var force_load := -1


## `progress`: how far into the world, 0 (first level) to 1 (last).
static func draw(pool: Dictionary, tier: int, rng: RandomNumberGenerator, progress := 0.0) -> Dictionary:
	var designs: Array = pool.designs
	var z := _looks_z(designs)
	var candidates := slots(pool.loads, tier)
	if force_load >= 0 and pool.loads.any(func(l): return int(l) == force_load):
		candidates = range(pool.loads.size()).filter(func(i): return int(pool.loads[i]) == force_load)
	# Try loads in random order until one has all four star counts, without two
	# bridges alike; failing that, the first load that has all four.
	var fallback := {}
	# Later in a world, loads whose round would need a missing-piece bridge (a
	# star count with nothing else) are put off, the later the more often:
	# tried only when no other load makes a round.
	var put_off := []
	while not candidates.is_empty() or not put_off.is_empty():
		var later := candidates.is_empty()
		var slot: int = put_off.pop_front() if later \
			else candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
		var opts := options(designs, slot, tier)
		if opts.any(func(o): return o.is_empty()):
			continue
		if not later and opts.any(func(o): return o.all(func(d): return d.get("variant", "") == "missing piece")) \
				and rng.randf() < progress:
			put_off.append(slot)
			continue
		var shapes := {}
		for d in designs:
			shapes[d.id] = shape(d, int(pool.get("bays", 0)), tier >= 2)
		var best: Array = []
		var best_score := -999
		var best_clashes := 0
		var decks: bool = Loads.ALL[pool.loads[slot]].has("decks")
		var want_rival: bool = decks and rng.randf() < DECK_MATTERS[tier - 1]
		var want_right: bool = rng.randf() < (READS_RIGHT_DECKS if decks else READS_RIGHT[pool.get("world", "hills")])[tier - 1]
		# Who is whose rival, worked out once: the same winner comes back.
		var known := {}
		var rival := func(d: Dictionary, win: Dictionary) -> bool:
			var key: String = d.id + win.id
			if not known.has(key):
				known[key] = are_rivals(d, win)
			return known[key]
		# The same winner through the first attempts: a new one each time favoured
		# the heaviest-looking, which then won half the rounds of a level.
		var winner: Dictionary = {}
		# Easy rounds have four types of bridge, or three in half of them: always
		# four made the one failing bridge of a rare type turn up in half the rounds.
		var types := 4 if tier == 1 and rng.randf() < 0.5 else 3
		for attempt in 12:
			var pick: Array = [null, null, null, null]
			var clashes := 0
			var order := [0, 1, 2, 3]
			for i in range(3, 0, -1):
				var j := rng.randi_range(0, i)
				var t = order[i]
				order[i] = order[j]
				order[j] = t
			if want_right or want_rival:
				# The winner first: the others are then chosen to look weaker, or to be its rivals.
				order.erase(3)
				order.push_front(3)
			for s in order:
				var apart := []
				for d in opts[s]:
					var ok := true
					for q in pick:
						if q != null and (similarity(shapes[d.id], shapes[q.id]) >= SAME_SHAPE or same_idea(d, q)):
							ok = false
					if ok:
						apart.append(d)
				if apart.is_empty():
					apart = opts[s]
					clashes += 1
				if want_rival and s in [1, 2] and pick[3] != null and not pick.any(func(q): return q != null and q.id != pick[3].id and rival.call(q, pick[3])):
					var rivals := apart.filter(func(d): return rival.call(d, pick[3]))
					if not rivals.is_empty():
						apart = rivals
				if want_right and s < 3:
					var plainer := apart.filter(func(d): return d.looks < pick[3].looks)
					if not plainer.is_empty():
						apart = plainer
				if want_right and s == 3 and not winner.is_empty() and attempt < 8:
					pick[s] = winner
					continue
				pick[s] = _choose(apart, s, tier, z, rng, slot, progress)
				if s == 3:
					winner = pick[s]
			var score := mini(_families(pick), types) - 10 * clashes
			var reads: bool = not want_right or pick.all(func(d): return d == pick[3] or d.looks < pick[3].looks)
			if not reads:
				score -= 5
			var hangs: bool = not want_rival or pick.any(func(d): return d.id != pick[3].id and rival.call(d, pick[3]))
			if not hangs:
				score -= 5
			if score > best_score:
				best_score = score
				best_clashes = clashes
				best = pick
			if clashes == 0 and reads and hangs and _families(pick) >= types:
				break
		# Shuffle with our own generator, so a seed always gives the same round.
		for i in range(best.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = best[i]
			best[i] = best[j]
			best[j] = t
		var round := {
			load = pool.loads[slot],
			slot = slot,
			ids = best.map(func(d): return d.id),
			stars = best.map(func(d): return int(d.labels[slot].stars)),
			clash = best_clashes > 0,
		}
		if best_clashes == 0:
			return round
		if fallback.is_empty():
			fallback = round
	return fallback


## A replay's round (docs/rules.md, section 5): four new bridges, none of
## them one of `shown` or the same shape as one. The pools are small, so when
## no round can be made that way the shape test is loosened a step at a time:
## 0 the tier's own test, 1 the exact-shape test (the same pattern at another
## height is allowed), 2 only the four designs themselves are left out.
## Returns the round with `loosened` (0 to 2), or {} if even that fails.
static func draw_replay(pool: Dictionary, tier: int, rng: RandomNumberGenerator, shown: Array,
		progress := 0.0) -> Dictionary:
	var bays := int(pool.get("bays", 0))
	for step in 3:
		var left: Array
		match step:
			0: left = without(pool.designs, shown, bays, tier >= 2)
			1: left = without(pool.designs, shown, bays, false)
			_:
				var ids := shown.map(func(d): return d.id)
				left = pool.designs.filter(func(d): return not d.id in ids)
		var part := pool.duplicate()
		part.designs = left
		var round := draw(part, tier, rng, progress)
		if not round.is_empty() and (step == 2 or not round.get("clash", false)):
			round.loosened = step
			return round
	return {}


## `designs` without those in `shown` and without any with the same shape as
## one of them. `pattern`: the looser shape test of tiers 2 and 3, which also
## counts the same pattern at another height as the same shape.
static func without(designs: Array, shown: Array, bays: int, pattern: bool) -> Array:
	var gone := shown.map(func(d): return shape(d, bays, pattern))
	var ids := shown.map(func(d): return d.id)
	return designs.filter(func(d):
		if d.id in ids:
			return false
		var sh := shape(d, bays, pattern)
		if shown.any(func(q): return same_idea(d, q)):
			return false
		return not gone.any(func(g): return similarity(sh, g) >= SAME_SHAPE))


## Families where one design is plainly another with more or fewer of the same
## pieces (stays from the crag, fanned or doubled, to more or fewer joints):
## the one with more material gives the answer, so two never share a round,
## as twins do not (user, 2026-12-15).
const SAME_IDEA := ["crag stays"]


static func same_idea(a: Dictionary, b: Dictionary) -> bool:
	return a.get("family", "") == b.get("family", "") and a.get("family", "") in SAME_IDEA


## Picks one design for a star count. Easy tiers favour designs that look as
## strong as they are; hard tiers favour ones that look stronger or weaker
## than they are, and unusual variants.
static func _choose(list: Array, stars: int, tier: int, z: Dictionary, rng: RandomNumberGenerator,
		slot: int, progress := 0.0) -> Dictionary:
	var usable := list
	# A bridge that falls on its own is an obvious 0: only in some rounds.
	if stars == 0 and rng.randf() > FELL_CHANCE[tier - 1]:
		var standing := list.filter(func(d): return not d.labels[slot].fell)
		if not standing.is_empty():
			usable = standing
	var weights := []
	for d in usable:
		# Positive when the design looks weaker than its result, or stronger.
		var surprise: float = -z[d.id] * (stars - 1.5) / 1.5
		var w := 1.0
		if tier == 1:
			w = exp(-1.5 * surprise)
		elif tier == 3:
			w = exp(1.5 * surprise) * (2.0 if not d.get("variant", "") in ["", "missing piece"] else 1.0)
		if d.get("variant", "") == "missing piece":
			w *= pow(MISSING_LATE, clampf(progress, 0.0, 1.0))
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
	var total := _limit_shares(weights)
	var x := rng.randf() * total
	for i in usable.size():
		x -= weights[i]
		if x <= 0.0:
			return usable[i]
	return usable[-1]


## Lowers the weights that are over MOST_SHARE of the total (or over an even
## share and a fifth, when there are few) to that share. Returns the new total.
static func _limit_shares(weights: Array) -> float:
	var most := maxf(MOST_SHARE, 1.2 / weights.size())
	var total := 0.0
	for w in weights:
		total += w
	if most >= 1.0:
		return total
	# Lowering one raises the others' shares: again until none is over.
	var over := {}
	while true:
		var rest := 0.0
		for i in weights.size():
			if not over.has(i):
				rest += weights[i]
		var cap: float = most * rest / (1.0 - most * over.size())
		var more := false
		for i in weights.size():
			if not over.has(i) and weights[i] > most * (rest + cap * over.size()) * 1.0001:
				over[i] = true
				more = true
		if not more:
			total = rest
			for i in over:
				weights[i] = cap
				total += cap
			return total
	return total


## A design's shape: the set of places its pieces run, whatever their material.
## Deck joints (indices up to `bays`) are named by index, the rest by position;
## with `pattern`, only by position along the span and above or below the road.
static func shape(d: Dictionary, bays: int, pattern := false) -> Dictionary:
	var out := {}
	# A double decker's lower road is in all of them: not part of the shape.
	var low := {}
	for p in d.pieces:
		if p[2] == "deck":
			low[int(p[0])] = true
			low[int(p[1])] = true
	for p in d.pieces:
		if p[2] == "deck":
			continue
		var a := _point(d, int(p[0]), bays, pattern and not low.has(int(p[0])))
		var b := _point(d, int(p[1]), bays, pattern and not low.has(int(p[1])))
		out[a + "|" + b if a < b else b + "|" + a] = true
	return out


static func _point(d: Dictionary, i: int, bays: int, pattern: bool) -> String:
	if i <= bays:
		return "d%d" % i
	var j: Array = d.joints[i - bays - 1]
	if pattern:
		return "%.0f%s" % [j[0], "up" if j[1] < 0.0 else "down"]
	return "%.0f,%.0f" % [j[0], j[1]]


## Shared pieces over all pieces of the two (1 when both are the same shape).
static func similarity(a: Dictionary, b: Dictionary) -> float:
	var shared := 0
	for k in a:
		if b.has(k):
			shared += 1
	var union := a.size() + b.size() - shared
	return 1.0 if union == 0 else float(shared) / union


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
