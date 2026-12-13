extends SceneTree
## Generates designs for one scenario, tests every one against every load, and
## chooses the scenario's pool.
## Run: godot --headless --path . --script res://tools/generate.gd -- <scenario index> [pool]
##   scenario index: 0-based in world/scenarios.gd HILLS (0 = Brook)
##   pool: choose the pool again from the saved labels, without simulating
##         (after reviewing: rejected designs leave, approved ones stay)
## Writes designs/hills/<scenario>.json (every candidate with its labels) and
## designs/hills/<scenario>_pool.json (the pool: what the game ships).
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
const LABEL_VERSION := 11
const POOL_MIN := 30
const POOL_MAX := 40
const WANT := 3               # designs wanted per load, star count and tier


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0]) if args.size() > 0 else 0
	var sc: Dictionary = Scenarios.HILLS[si]
	var slug: String = sc.name.to_lower().replace(" ", "_")
	var path := "res://designs/hills/%s.json" % slug
	if args.size() > 1 and args[1].begins_with("shard="):
		_label_shard(sc, args[1].trim_prefix("shard="), slug)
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
		var shard_path := _shard_path(slug, k)
		if not FileAccess.file_exists(shard_path):
			push_error("Shard %d wrote nothing" % k)
			quit(1)
			return
		labels.merge(JSON.parse_string(FileAccess.get_file_as_string(shard_path)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shard_path))
	for d: Dictionary in designs:
		d.labels = labels[d.id]
	var data := {
		scenario = sc.name,
		loads = loads,
		load_steps = loads.map(func(li): return Loads.HILLS[li].steps),
		label_version = LABEL_VERSION,
		candidates = designs.size(),
		dropped = gen.dropped,
		designs = designs,
	}
	data.pool = choose_pool(data, _review(path))
	_finish(path, data)
	print("Tested on %d cores in %.0f s" % [n, (Time.get_ticks_msec() - started) / 1000.0])
	quit()


func _label_shard(sc: Dictionary, spec: String, slug: String) -> void:
	var k := int(spec.get_slice("/", 0))
	var n := int(spec.get_slice("/", 1))
	var designs: Array = Gen.candidates(sc).designs
	var cache := _cached_labels(slug)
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
			var steps: Array = Loads.HILLS[li].steps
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
	_write(_shard_path(slug, k), out)


## Labels from the last run, by design id and then by load ("car,van stop,truck"),
## so a run after the loads change only tests the new ones.
static func _cached_labels(slug: String) -> Dictionary:
	var path := "res://designs/hills/%s.json" % slug
	if not FileAccess.file_exists(path):
		return {}
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved.has("load_steps") or saved.get("label_version", 1) != LABEL_VERSION:
		return {}
	var out := {}
	for d: Dictionary in saved.designs:
		var by_load := {}
		for slot in saved.load_steps.size():
			by_load[",".join(saved.load_steps[slot])] = d.labels[slot]
		out[d.id] = by_load
	return out


static func _shard_path(slug: String, k: int) -> String:
	return "res://designs/hills/.%s_shard_%d.json" % [slug, k]


static func _run(sc: Dictionary, d: Dictionary, steps: Array, scale: float, longest := false) -> Dictionary:
	var s = Builder.build(sc, d)
	s.mass_scale = scale
	s.wait_longest = longest
	s.start(steps, false, START_DELAY)
	s.run(90000)
	var why := ""
	if s.first_break_piece >= 0:
		var i: int = s.first_break_piece
		var bays: int = sc.bays
		var role: String = "road" if i < bays else d.pieces[i - bays][2]
		why = "%s at x %d" % [role, roundi(s.nx[s.ba[i]])]
	return {
		stars = s.survived(),
		fell = s.fell_on_its_own(),
		fail_t = snappedf(s.fail_t, 0.01),
		first_break = snappedf(s.first_break_t, 0.01),
		peak = snappedf(s.peak, 0.001),
		why = why,
	}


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
			if Loads.HILLS[data.loads[slot]].tier <= tier:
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
	return pool


## Writes the full file and the pool file, and reports the coverage.
static func _finish(path: String, data: Dictionary) -> void:
	var by_id := {}
	for d in data.designs:
		by_id[d.id] = d
	var bays := 0
	for sc: Dictionary in Scenarios.HILLS:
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
