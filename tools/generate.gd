extends SceneTree
## Generates designs for one scenario, tests every one against every load, and
## chooses the scenario's pool.
## Run: godot --headless --path . --script res://tools/generate.gd -- <scenario index> [pool]
##   scenario index: Scenarios.by_index (0 = Brook, 100 = Mill race)
##   pool: choose the pool again from the saved labels, without simulating
##         (after reviewing: rejected designs leave, approved ones stay)
## Writes designs/<world>/<scenario>.json (every candidate with its labels) and
## designs/<world>/<scenario>_pool.json (the pool: what the game ships).
##
## Testing is spread over the machine's cores: this script starts copies of
## itself, each labelling a share of the candidates, and merges what they write.
##
## Labels come only from the simulation. Each test is repeated with the
## vehicles 3%, 8% and 15% lighter and heavier; the margin is the largest of
## those that leaves the result the same (world/round_draw.gd says what each
## tier needs).

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Builder := preload("res://sim/design_builder.gd")
const Gen := preload("res://sim/generator.gd")
const Draw := preload("res://world/round_draw.gd")

const START_DELAY := 1.0
const MARGINS := [0.03, 0.08, 0.15]
## Bumped whenever the simulation changes in a way that can change results:
## saved labels from another version are not reused.
## 2: stuck vehicles fail; passes wait for every bridge (checked at both extremes).
## 3: solid terrain: joints, wheels and pieces stop at banks, rocks and the crag.
## 4: pairs of vehicles; a fall before the first vehicle is reused for other
##    loads only when nothing got across (it once copied stars too).
## 5: that reuse only for loads with the same first step: a bridge that drops
##    a piece early may still carry a lighter first vehicle (65 of 1,710 Brook
##    runs were 0 where the car crosses).
## 6: tyres and axles near critically damped (capped on the deck for the light
##    joints), and the bank contact's damping sign corrected (it fed bounces).
## 7: joints on a 1/1024 grid, so the saved design is exactly the one labelled.
## 8: a snapped push piece's halves hold their length when pulled (they used to
##    go slack and stretch, their loose ends falling free).
## 9: each test's vehicle starts with its front wheel 70 before the bridge
##    (out of view), not its rear wheel 52 before.
## 10: the start is per scenario (its `entry`, out of view on the widest cards).
## 11: the first test's waits near the bridge (52) and sets off from standstill.
## 12: a vehicle's time to cross also allows for its distance at its speed
##     (slow tractors timed out on the Mill river's longer approach and span).
## 13: tractor speed 55.
## 14: joints' motion dies away faster (BridgeSim.GAME_DAMP).
const LABEL_VERSION := 14
## 15: beams and arches stiff where they run on through a joint, and frames break
##     on landing on the road. Only worlds in Scenarios.STIFF_WORLDS.
const STIFF_VERSION := 15
const POOL_MIN := 40      # fill up: more designs, more different rounds
const POOL_MAX := 40      # plus up to GAP_EXTRA and TWINS: 50 at most
const WANT := 3               # designs wanted per load, star count and tier
## After the main choice: designs added where a load, star count and tier still
## has fewer than two (so every load can make a round, with a choice), and
## material twins: designs of a shape already in the pool, in other materials,
## whose results differ (asked 2026-12-14; the draw keeps twins apart).
const GAP_EXTRA := 5
const TWINS := 5
## Every world (asked 2026-12-15; 5 until the calmer bridges): a pool has at least this many whole bridges
## (no piece left out, standing on their own) that fail the first test, so the
## same failing bridge does not come up again and again. They look modest: no
## stronger than half the pool, so they are not traps.
const WHOLE_FAILS := 8


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0]) if args.size() > 0 else 0
	var sc := Scenarios.by_index(si)
	var path := Scenarios.designs_path(sc)
	if args.size() > 1 and args[1].begins_with("shard="):
		_label_shard(sc, args[1].trim_prefix("shard="))
		quit()
		return
	if args.size() > 1 and args[1] == "pool":
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		saved.pool = choose_pool(saved, _review(path))
		_finish(path, saved)
		quit()
		return

	var started := Time.get_ticks_msec()
	var gen := Gen.candidates(sc)
	var designs: Array = gen.designs
	var loads := Loads.for_scenario(sc)
	print("%s: %d candidates, %d loads, dropped %s" % [sc.name, designs.size(), loads.size(),
		JSON.stringify(gen.dropped)])
	var n := clampi(OS.get_processor_count() - 1, 1, 15)
	var pids := []
	for k in n:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://tools/generate.gd", "--",
			str(si), "shard=%d/%d" % [k, n]]))
	while pids.any(func(p): return OS.is_process_running(p)):
		OS.delay_msec(250)
	var labels := {}
	for k in n:
		var shard_path := _shard_path(sc, k)
		if not FileAccess.file_exists(shard_path):
			push_error("Shard %d wrote nothing" % k)
			quit(1)
			return
		labels.merge(JSON.parse_string(FileAccess.get_file_as_string(shard_path)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shard_path))
	for d: Dictionary in designs:
		d.labels = labels[d.id]
	var before := designs.size()
	designs = designs.filter(func(d): return not d.labels.any(func(l): return l.get("on_floor", false)))
	if designs.size() < before:
		gen.dropped["helped by the floor"] = before - designs.size()
		print("%d helped by the floor, left out" % (before - designs.size()))
	var data := {
		scenario = sc.name,
		loads = loads,
		load_steps = loads.map(func(li): return Loads.ALL[li].steps),
		label_version = _version(sc),
		entry = sc.get("entry", 0),
		piers = JSON.stringify(sc.get("piers", [])),
		candidates = designs.size(),
		dropped = gen.dropped,
		designs = designs,
	}
	data.pool = choose_pool(data, _review(path))
	_finish(path, data)
	print("Tested on %d cores in %.0f s" % [n, (Time.get_ticks_msec() - started) / 1000.0])
	quit()


func _label_shard(sc: Dictionary, spec: String) -> void:
	var k := int(spec.get_slice("/", 0))
	var n := int(spec.get_slice("/", 1))
	var designs: Array = Gen.candidates(sc).designs
	var cache := _cached_labels(sc)
	var out := {}
	for i in range(k, designs.size(), n):
		var d: Dictionary = designs[i]
		var labs := []
		# By first step: a bridge that drops a piece before the first vehicle, with
		# nothing getting across, does the same under any load that starts with
		# that same vehicle (or pair, stopping or not). Not with another one: a
		# lighter vehicle may still cross.
		var fell_at_start := {}
		for li in Loads.for_scenario(sc):
			var steps: Array = Loads.ALL[li].steps
			var first: String = steps[0]
			var known: Dictionary = cache.get(d.id, {}).get(",".join(steps), {})
			if not known.is_empty():
				labs.append(known)
				if known.fell and known.margin >= 0.149 and int(known.stars) == 0:
					fell_at_start[first] = known
				continue
			if fell_at_start.has(first):
				labs.append(fell_at_start[first].duplicate())
				continue
			var base := _run(sc, d, steps, 1.0)
			base.margin = 0.0
			# In the game a bridge may wait for the others before each vehicle. A
			# result that changes between no wait and the longest wait is unusable.
			var waited := _run(sc, d, steps, 1.0, true)
			if waited.stars != base.stars or waited.fell != base.fell:
				base.wait_changes = true
				labs.append(base)
				continue
			for m: float in MARGINS:
				var lo := _run(sc, d, steps, 1.0 - m)
				var hi := _run(sc, d, steps, 1.0 + m)
				if lo.stars != base.stars or hi.stars != base.stars or lo.fell != base.fell or hi.fell != base.fell:
					break
				base.margin = m
			if base.fell and base.margin >= 0.149 and base.stars == 0:
				fell_at_start[first] = base
			labs.append(base)
		out[d.id] = labs
	_write(_shard_path(sc, k), out)


## Labels from the last run, by design id and then by load ("car,van stop,truck"),
## so a run after the loads change only tests the new ones.
## Not when the scenario's `entry` changed: where a vehicle starts changes results.
static func _cached_labels(sc: Dictionary) -> Dictionary:
	var path := Scenarios.designs_path(sc)
	if not FileAccess.file_exists(path):
		return {}
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved.has("load_steps") or saved.get("label_version", 1) != _version(sc):
		return {}
	if int(saved.get("entry", -1)) != int(sc.get("entry", 0)):
		return {}
	# A rock in the river moved or reshaped: falling pieces and vehicles meet it.
	if String(saved.get("piers", "[]")) != JSON.stringify(sc.get("piers", [])):
		return {}
	var out := {}
	for d: Dictionary in saved.designs:
		var by_load := {}
		for slot in saved.load_steps.size():
			by_load[",".join(saved.load_steps[slot])] = d.labels[slot]
		out[d.id] = by_load
	return out


static func _version(sc: Dictionary) -> int:
	return STIFF_VERSION if Scenarios.stiff(sc) else LABEL_VERSION


static func _shard_path(sc: Dictionary, k: int) -> String:
	return Scenarios.designs_path(sc).get_base_dir() + "/.%s_shard_%d.json" % [Scenarios.slug(sc), k]


static func _run(sc: Dictionary, d: Dictionary, steps: Array, scale: float, longest := false) -> Dictionary:
	var s = Builder.build(sc, d)
	s.mass_scale = scale
	s.wait_longest = longest
	s.start(steps, false, START_DELAY)
	var on_floor := false
	if sc.has("clear_floor"):
		on_floor = _run_watched(sc, s)
	else:
		s.run(90000)
	var why := ""
	if s.first_break_piece >= 0:
		var i: int = s.first_break_piece
		var bays: int = sc.bays
		var role: String = "road" if i < bays else String(d.pieces[i - bays][2]).replace("deck", "lower road")
		why = "%s at x %d" % [role, roundi(s.nx[s.ba[i]])]
	var lab := {
		stars = s.survived(),
		fell = s.fell_on_its_own(),
		fail_t = snappedf(s.fail_t, 0.01),
		first_break = snappedf(s.first_break_t, 0.01),
		peak = snappedf(s.peak, 0.001),
		why = why,
	}
	if on_floor:
		lab.on_floor = true
	return lab


## Runs a test over a solid floor. True if the floor helped the bridge: part of
## it touched the floor while it was whole, or a vehicle got across after the
## road had broken (over the wreck lying there).
static func _run_watched(sc: Dictionary, s: RefCounted) -> bool:
	var roads := []            # the road's pieces, both decks'
	for i in s.btype.size():
		if s.btype[i] == s.DECK:
			roads.append(i)
	var joints: int = s.nx.size()
	var held_at_break := -1
	var touched := false
	for k in 12000:
		s.run(10)
		if s.first_break_t < 0.0 and not touched:
			for j in joints:
				if not s.nfixed[j] and s.ny[j] > s.node_floor - 2.0:
					touched = true
		if held_at_break < 0:
			for b in roads:
				if s.bbroken[b]:
					held_at_break = s.survived()
					break
		if s.done:
			break
	return touched or (held_at_break >= 0 and s.survived() > held_at_break)


## The pool: approved designs first, then, one at a time, the candidate that
## fills the most gaps, a gap being a load, star count and tier with fewer than
## WANT designs that qualify. New families and unusual variants count a little
## extra, so the pool stays varied. Rejected designs never join.
static func choose_pool(data: Dictionary, review: Dictionary) -> Array:
	var designs: Array = data.designs
	var tiers_for := []        # per load slot: the tiers that may draw it
	for slot in data.loads.size():
		var t := []
		for tier in [1, 2, 3]:
			if Loads.ALL[data.loads[slot]].tier <= tier:
				t.append(tier)
		tiers_for.append(t)
	# What each design fills: keys "slot/stars/tier".
	var fills := {}
	for d in designs:
		var f := []
		for slot in data.loads.size():
			var lab: Dictionary = d.labels[slot]
			for tier in tiers_for[slot]:
				if Draw.qualifies(lab, tier):
					f.append("%d/%d/%d" % [slot, int(lab.stars), tier])
		fills[d.id] = f
	var count := {}
	var families := {}
	var pool := []
	var add := func(d: Dictionary) -> void:
		pool.append(d.id)
		families[d.family] = families.get(d.family, 0) + 1
		for key in fills[d.id]:
			count[key] = count.get(key, 0) + 1
	for d in designs:
		if review.get(d.id, "") == "approved":
			add.call(d)
	while pool.size() < POOL_MAX:
		var best: Dictionary = {}
		var best_gain := 0.0
		var best_fills := 0.0
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected":
				continue
			var gain := 0.0
			for key in fills[d.id]:
				if count.get(key, 0) < WANT:
					gain += 1.0
			var gaps := gain
			if gaps == 0.0 and pool.size() >= POOL_MIN:
				continue
			gain += 2.0 / (1.0 + families.get(d.family, 0))
			if d.variant != "":
				gain += 0.5
			if gain > best_gain:
				best_gain = gain
				best_fills = gaps
				best = d
		# Past the minimum size, stop once nothing fills a gap.
		if best.is_empty() or (best_fills == 0.0 and pool.size() >= POOL_MIN):
			break
		add.call(best)
	var by_id := {}
	for d in designs:
		by_id[d.id] = d
	var bays := 0
	for sc: Dictionary in Scenarios.all():
		if sc.name == data.scenario:
			bays = sc.bays
	if bays == 0:
		push_error("%s is not among Scenarios.all(): give it picture = true" % data.scenario)
		return []
	_add_gap_fillers(data, designs, review, pool, by_id, families)
	_add_twins(designs, review, pool, by_id, bays)
	# Added by hand on top (a review file's "extra": bridges that fail, 2026-12-15).
	for d in designs:
		if review.get(d.id, "") == "extra" and not d.id in pool:
			pool.append(d.id)
	_add_whole_fails(data, designs, review, pool, by_id, bays)
	_add_winners(data, designs, review, pool, by_id, bays)
	if Loads.ALL[data.loads[0]].has("decks"):
		_add_rivals(designs, review, pool, by_id)
	return pool


## Double deckers: bridges that beat some of the pool under one load and lose to
## the same ones under another, as one of their decks is much the stronger. Each
## time the one with the most such rivals, spread over the types (user, 2026-12-16).
const RIVALS := 14


static func _add_rivals(designs: Array, review: Dictionary, pool: Array, by_id: Dictionary) -> void:
	var types := {}
	for n in RIVALS:
		var best: Dictionary = {}
		var best_score := 0.0
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected" or d.variant == "missing piece":
				continue
			var rivals := 0
			for id in pool:
				rivals += int(Draw.are_rivals(d, by_id[id]))
			var score: float = float(rivals) / (1.0 + 0.5 * types.get(d.family, 0))
			if score > best_score:
				best_score = score
				best = d
		if best.is_empty():
			return
		types[best.family] = types.get(best.family, 0) + 1
		pool.append(best.id)


static func _whole_fail(d: Dictionary, easy: Array) -> bool:
	return d.variant != "missing piece" and easy.all(func(k): return int(d.labels[k].stars) == 0 \
		and not d.labels[k].fell and Draw.qualifies(d.labels[k], 1))


## Whole bridges that fail under every easy load, until there are WHOLE_FAILS:
## each time of the family with the fewest, then the least like the others.
static func _add_whole_fails(data: Dictionary, designs: Array, review: Dictionary, pool: Array,
		by_id: Dictionary, bays: int) -> void:
	var easy := Draw.slots(data.loads, 1)
	var looks: Array = pool.map(func(id): return float(by_id[id].looks))
	looks.sort()
	var have: Array = pool.filter(func(id): return _whole_fail(by_id[id], easy)).map(func(id): return by_id[id])
	while have.size() < WHOLE_FAILS:
		var best: Dictionary = {}
		var best_score := -999.0
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected" or d.looks > looks[looks.size() / 2] \
					or not _whole_fail(d, easy):
				continue
			var alike := 0.0
			var kin := 0
			for q in have:
				alike = maxf(alike, Draw.similarity(Draw.shape(d, bays, true), Draw.shape(q, bays, true)))
				kin += int(q.family == d.family)
			if alike < 0.9 and -1.2 * kin - 1.5 * alike > best_score:
				best_score = -1.2 * kin - 1.5 * alike
				best = d
		if best.is_empty():
			return
		pool.append(best.id)
		have.append(best)


## Up to WINNERS bridges that carry everything, for the loads with the fewest
## kinds of them: the round leaves out bridges alike, so where the holders are
## much the same the odd one out won nearly half the rounds (2026-12-15).
const WINNERS := 4
const KINDS := 4


static func _add_winners(data: Dictionary, designs: Array, review: Dictionary, pool: Array,
		by_id: Dictionary, bays: int) -> void:
	var slots := range(data.loads.size())
	for n in WINNERS:
		# Per load: the shapes that hold it, those alike counted once.
		var held := {}
		var thin := false
		for k in slots:
			held[k] = []
			for id in pool:
				var q: Dictionary = by_id[id]
				if int(q.labels[k].stars) == 3 and Draw.qualifies(q.labels[k], 3):
					var sh := Draw.shape(q, bays, true)
					if not held[k].any(func(h): return Draw.similarity(h, sh) >= Draw.SAME_SHAPE):
						held[k].append(sh)
			thin = thin or held[k].size() < KINDS
		if not thin:
			return
		var best: Dictionary = {}
		var best_score := 0.0
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected" or _strong_arch(d) or d.variant == "missing piece":
				continue
			var sh := Draw.shape(d, bays, true)
			var score := 0.0
			for k in slots:
				if held[k].size() < KINDS and int(d.labels[k].stars) == 3 and Draw.qualifies(d.labels[k], 3) \
						and not held[k].any(func(h): return Draw.similarity(h, sh) >= Draw.SAME_SHAPE):
					score += KINDS - held[k].size()
			if score > best_score:
				best_score = score
				best = d
		if best.is_empty():
			return
		pool.append(best.id)


## Whether an arch passes too often to join now: players already find arches
## strong, so the extra designs leave out arches that carry most loads.
static func _strong_arch(d: Dictionary) -> bool:
	if d.family != "arch":
		return false
	var passes := 0
	for lab in d.labels:
		if int(lab.stars) == 3:
			passes += 1
	return passes > d.labels.size() / 4


## GAP_EXTRA designs, one at a time: the one that most fills the loads, star
## counts and tiers with fewer than two designs that the draw can use (with
## none counting most), then the family least in the pool.
static func _add_gap_fillers(data: Dictionary, designs: Array, review: Dictionary, pool: Array,
		by_id: Dictionary, families: Dictionary) -> void:
	for n in GAP_EXTRA:
		var cur: Array = pool.map(func(id): return by_id[id])
		var need := {}
		for tier in [1, 2, 3]:
			for slot in Draw.slots(data.loads, tier):
				var opts: Array = Draw.options(cur, slot, tier)
				for st in 4:
					if opts[st].size() < 2:
						need[[tier, slot, st]] = 2 - opts[st].size()
		if need.is_empty():
			return
		var best: Dictionary = {}
		var best_score := 0.0
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected" or _strong_arch(d):
				continue
			var score := 0.0
			for k in need:
				var lab: Dictionary = d.labels[k[1]]
				if int(lab.stars) == k[2] and (Draw.qualifies(lab, k[0]) \
						or (k[0] < 3 and Draw.qualifies(lab, k[0] + 1))):
					score += 3.0 if need[k] == 2 else 1.0
			if score <= 0.0:
				continue
			score += 1.0 / (1.0 + families.get(d.family, 0))
			if score > best_score:
				best_score = score
				best = d
		if best.is_empty():
			return
		pool.append(best.id)
		families[best.family] = families.get(best.family, 0) + 1


## TWINS designs: for shapes in the pool, the same shape in other materials
## with the most loads where one holds and the other does not. A twin whose
## result goes against its looks (the one that looks stronger fails) counts
## extra; one twin per pattern, and a twin must be usable in some round.
static func _add_twins(designs: Array, review: Dictionary, pool: Array, by_id: Dictionary, bays: int) -> void:
	var tiers := {}
	var cands := []
	for id in pool:
		var p: Dictionary = by_id[id]
		var shape := Draw.shape(p, bays)
		for d in designs:
			if d.id in pool or review.get(d.id, "") == "rejected" or _strong_arch(d):
				continue
			if d.family != p.family or Draw.similarity(shape, Draw.shape(d, bays)) < 1.0:
				continue
			var usable := false
			var flips := 0
			var mine := 0
			var theirs := 0
			for k in d.labels.size():
				var a: Dictionary = p.labels[k]
				var b: Dictionary = d.labels[k]
				if (int(a.stars) == 3) != (int(b.stars) == 3):
					flips += 1
				mine += int(a.stars)
				theirs += int(b.stars)
				if Draw.qualifies(b, 3):
					usable = true
			if not usable or flips == 0:
				continue
			var score := float(flips)
			# Against its looks: the stronger-looking of the two scores less.
			if (float(d.looks) > float(p.looks)) == (theirs < mine):
				score += 4.0
			cands.append([score, d, p.id])
	cands.sort_custom(func(x, y): return x[0] > y[0])
	# One twin per pattern: the same truss at another height is not a new pair.
	var used := []
	var added := 0
	for c in cands:
		if added >= TWINS:
			break
		var d: Dictionary = c[1]
		var pattern := Draw.shape(d, bays, true)
		if d.id in pool or used.any(func(u): return Draw.similarity(u, pattern) >= 1.0):
			continue
		pool.append(d.id)
		used.append(pattern)
		added += 1


## Writes the full file and the pool file, and reports the coverage.
static func _finish(path: String, data: Dictionary) -> void:
	var by_id := {}
	for d in data.designs:
		by_id[d.id] = d
	var bays := 0
	for sc: Dictionary in Scenarios.all():
		if sc.name == data.scenario:
			bays = sc.bays
	var pool := {scenario = data.scenario, bays = bays, loads = data.loads, designs = []}
	for id in data.pool:
		pool.designs.append(by_id[id])
	data.coverage = Draw.coverage(pool)
	_write(path, data, false)
	_write(path.get_basename() + "_pool.json", pool, false)
	var fams := {}
	for d in pool.designs:
		fams[d.family] = true
	print("Pool: %d designs, %d families" % [pool.designs.size(), fams.size()])
	for tier in ["1", "2", "3"]:
		var c: Dictionary = data.coverage[tier]
		print("  Tier %s: %d of %d loads can make a round; fewest designs for a star count %d; %d different rounds" % [
			tier, c.usable, c.loads, c.fewest, int(c.rounds)])
		for t in c.thin:
			print("    thin: %s" % t)


static func _review(path: String) -> Dictionary:
	var review_path := path.get_basename() + "_review.json"
	if not FileAccess.file_exists(review_path):
		return {}
	var r = JSON.parse_string(FileAccess.get_file_as_string(review_path))
	return r if r is Dictionary else {}


static func _write(path: String, data: Dictionary, pretty := true) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t" if pretty else ""))
	f.close()
