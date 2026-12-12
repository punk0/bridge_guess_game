extends SceneTree
## Generates, labels and picks designs for one scenario.
## Run: godot --headless --path . --script res://tools/generate.gd -- <scenario index> [pick]
##   scenario index: 0-based in world/scenarios.gd HILLS (0 = Brook)
##   pick: choose the review sets again from the saved labels, without simulating
## Writes designs/hills/<scenario>.json: every valid candidate with its labels
## for all three runs, and a review set for each run (levels "1", "2", "3").
##
## Labelling is spread over the machine's cores: this script starts copies of
## itself, each labelling a share of the candidates, and merges what they write.
##
## Labels come only from the simulation. Each run is repeated with the
## vehicles lighter and heavier (3%, 8%, 15%) to find its margin: the largest of
## those changes that leaves the result the same. Easy runs only use results
## with a 15% margin; harder runs allow closer calls.

const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Gen := preload("res://sim/generator.gd")

const START_DELAY := 1.0
const MARGINS := [0.03, 0.08, 0.15]
## Per run (1, 2, 3): the margin a result needs, and how close to breaking a
## bridge that carries everything may come.
const NEED_MARGIN := [0.15, 0.08, 0.03]
const HOLDER_PEAK := [0.9, 0.95, 0.98]
const SET_SIZE := 24
const MAX_FELL := 2           # designs that fall on their own, per set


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
	if args.size() > 1 and args[1] == "pick":
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		saved.levels = pick_all(saved.designs, saved.levels, _review(path))
		_write(path, saved)
		_report(saved)
		quit()
		return

	var started := Time.get_ticks_msec()
	var gen := Gen.candidates(sc)
	var designs: Array = gen.designs
	print("%s: %d candidates, dropped %s" % [sc.name, designs.size(), JSON.stringify(gen.dropped)])
	# Label in parallel: one copy of this script per core, each on every n-th design.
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
		d.runs = labels[d.id]
	var out := {
		scenario = sc.name,
		runs = sc.runs,
		candidates = designs.size(),
		dropped = gen.dropped,
		levels = pick_all(designs, _previous_levels(path), _review(path)),
		designs = designs,
	}
	_write(path, out)
	_report(out)
	print("Labelled on %d cores in %.0f s" % [n, (Time.get_ticks_msec() - started) / 1000.0])
	quit()


func _label_shard(sc: Dictionary, spec: String, slug: String) -> void:
	var k := int(spec.get_slice("/", 0))
	var n := int(spec.get_slice("/", 1))
	var designs: Array = Gen.candidates(sc).designs
	var out := {}
	for i in range(k, designs.size(), n):
		var d: Dictionary = designs[i]
		var runs := []
		for convoy: Array in sc.runs:
			var base := _run(sc, d, convoy, 1.0)
			# The margin: widen the change until the result moves.
			base.margin = 0.0
			for m: float in MARGINS:
				var lo := _run(sc, d, convoy, 1.0 - m)
				var hi := _run(sc, d, convoy, 1.0 + m)
				if lo.stars != base.stars or hi.stars != base.stars or lo.fell != base.fell or hi.fell != base.fell:
					break
				base.margin = m
			base.of = convoy.size()
			runs.append(base)
		out[d.id] = runs
	_write(_shard_path(slug, k), out)


## The review sets picked last time, so approved designs can stay in them.
static func _previous_levels(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var old = JSON.parse_string(FileAccess.get_file_as_string(path))
	return old.get("levels", {}) if old is Dictionary else {}


## The designer's choices from the review sheet: id -> "approved" / "rejected".
static func _review(path: String) -> Dictionary:
	var review_path := path.get_basename() + "_review.json"
	if not FileAccess.file_exists(review_path):
		return {}
	var r = JSON.parse_string(FileAccess.get_file_as_string(review_path))
	return r if r is Dictionary else {}


static func _shard_path(slug: String, k: int) -> String:
	return "res://designs/hills/.%s_shard_%d.json" % [slug, k]


static func _run(sc: Dictionary, d: Dictionary, convoy: Array, scale: float) -> Dictionary:
	var s = Builder.build(sc, d)
	s.mass_scale = scale
	s.start(convoy, false, START_DELAY)
	var guard := 0
	while not s.done and guard < 60000:
		s.step()
		guard += 1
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


static func _write(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


static func _report(data: Dictionary) -> void:
	var by_id := {}
	for d in data.designs:
		by_id[d.id] = d
	for level in ["1", "2", "3"]:
		var r := int(level) - 1
		var counts := {all = 0, some = 0, none = 0, fell = 0, unusual = 0}
		var families := {}
		for id in data.levels[level]:
			var d: Dictionary = by_id[id]
			var res: Dictionary = d.runs[r]
			counts[_outcome(res)] += 1
			if res.fell:
				counts.fell += 1
			if d.variant != "":
				counts.unusual += 1
			families[d.family] = true
		print("Run %s (%s): %d designs, %d families. All across %d, some %d, none %d; fell on its own %d; variants %d" % [
			level, Scenarios.convoy_text(data.runs[r]), data.levels[level].size(), families.size(), counts.all,
			counts.some, counts.none, counts.fell, counts.unusual])


static func _outcome(res: Dictionary) -> String:
	if res.stars == res.of:
		return "all"
	return "none" if res.stars == 0 else "some"


## Review sets for all three runs. Approved designs already in a run's set keep
## their place if they still qualify; rejected designs are never picked.
static func pick_all(designs: Array, previous: Dictionary, review: Dictionary) -> Dictionary:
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
	var out := {}
	for r in 3:
		var keep := []
		for id in previous.get(str(r + 1), []):
			if review.get(id, "") == "approved":
				keep.append(id)
		out[str(r + 1)] = pick(designs, r, z, keep, review)
	return out


## The review set for one run. Only results with the run's margin; holders must stay
## below breaking. Split between designs that carry the whole convoy, some of
## it, and none of it, alternating families and then material mixes.
## Run 1 is easy: designs that look as strong (or as weak) as they are come
## first. Runs 2 and 3 are harder: designs that look stronger or weaker than
## they are, closer calls and the unusual variants come first.
static func pick(designs: Array, r: int, z: Dictionary, keep: Array, review: Dictionary) -> Array:
	var hard := r / 2.0          # 0, 0.5, 1
	var groups := {all = {}, some = {}, none = {}}
	var scores := {}
	for d: Dictionary in designs:
		var res: Dictionary = d.runs[r]
		if res.margin < NEED_MARGIN[r] - 0.001 or review.get(d.id, "") == "rejected":
			continue
		var kind := _outcome(res)
		if kind == "all" and res.peak > HOLDER_PEAK[r]:
			continue
		if r > 0 and d.family == "deck only":
			continue
		var looks: float = z[d.id]
		# Positive when the design looks as strong, or as weak, as it is.
		var agree: float = looks if kind == "all" else (-looks if kind == "none" else 0.0)
		var score: float = (1.0 - 2.0 * hard) * agree
		if kind == "all":
			# Easy: well clear of breaking. Hard: closer to it.
			score += (1.0 - hard) * (1.0 - res.peak) + hard * res.peak
		else:
			# Easy: fails early. Hard: fails late.
			var t: float = 0.0 if res.fell else (res.fail_t if res.fail_t >= 0.0 else 20.0)
			score += (hard * 2.0 - 1.0) * t * 0.3
		if d.variant != "":
			score += hard * 1.5
		scores[d.id] = score
		var fam: String = d.family
		var mix: String = ",".join(_sorted_keys(d.materials))
		if not groups[kind].has(fam):
			groups[kind][fam] = {}
		if not groups[kind][fam].has(mix):
			groups[kind][fam][mix] = []
		groups[kind][fam][mix].append(d)
	var lists := {}
	for kind in groups:
		lists[kind] = {}
		for fam in groups[kind]:
			for mix in groups[kind][fam]:
				groups[kind][fam][mix].sort_custom(func(a, b): return scores[a.id] > scores[b.id])
			lists[kind][fam] = _interleave(groups[kind][fam])
	var one_vehicle: bool = designs[0].runs[r].of == 1
	var want := {}
	if r == 0:
		want = {all = 12, some = 0 if one_vehicle else 4, none = 12 if one_vehicle else 8}
	else:
		want = {all = 8, some = 0 if one_vehicle else 8, none = 16 if one_vehicle else 8}
	var state := {fell = 0, taken = {}}
	var out := []
	# Approved designs from last time first, as far as their kind has room.
	var kept := {all = 0, some = 0, none = 0}
	for kind in ["all", "some", "none"]:
		for fam in groups[kind]:
			for mix in groups[kind][fam]:
				for d in groups[kind][fam][mix]:
					if d.id in keep and kept[kind] < want[kind] and not (d.runs[r].fell and state.fell >= MAX_FELL):
						if d.runs[r].fell:
							state.fell += 1
						state.taken[d.id] = true
						kept[kind] += 1
						out.append(d.id)
	for kind in ["all", "some", "none"]:
		out.append_array(_round_robin(lists[kind], want[kind] - kept[kind], r, state))
	# Too few of one kind: fill up from the others.
	for kind in ["none", "some", "all"]:
		if out.size() < SET_SIZE:
			out.append_array(_round_robin(lists[kind], SET_SIZE - out.size(), r, state))
	return out


## One list from several, taking one from each in turn.
static func _interleave(groups: Dictionary) -> Array:
	var keys := groups.keys()
	keys.sort()
	var out := []
	var i := 0
	var more := true
	while more:
		more = false
		for key in keys:
			if i < groups[key].size():
				out.append(groups[key][i])
				more = true
		i += 1
	return out


## Takes one design from each family in turn, skipping designs already taken
## and, once the set has MAX_FELL of them, designs that fall on their own.
static func _round_robin(groups: Dictionary, count: int, r: int, state: Dictionary) -> Array:
	var keys := groups.keys()
	keys.sort()
	var out := []
	var next := {}
	for key in keys:
		next[key] = 0
	while out.size() < count:
		var took := false
		for key in keys:
			if out.size() >= count:
				break
			var list: Array = groups[key]
			while next[key] < list.size():
				var d: Dictionary = list[next[key]]
				next[key] += 1
				if state.taken.has(d.id):
					continue
				var fell: bool = d.runs[r].fell
				if fell and state.fell >= MAX_FELL:
					continue
				if fell:
					state.fell += 1
				state.taken[d.id] = true
				out.append(d.id)
				took = true
				break
		if not took:
			break
	return out


static func _sorted_keys(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k
