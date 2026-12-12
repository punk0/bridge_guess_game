extends SceneTree
## Generates, labels and selects designs for one scenario.
## Run: godot --headless --path . --script res://tools/generate.gd -- <scenario index> <level run>
##   scenario index: 0-based in world/scenarios.gd HILLS (0 = Brook)
##   level run: 1, 2 or 3, the run whose review set to pick
## Writes designs/hills/<scenario>.json: every valid candidate with its labels
## for all three runs, and the set picked for review for that level.
##
## Labels come only from the simulation. Each run is repeated with the
## vehicles 15% lighter and 15% heavier: a result that changes is not clear-cut
## and is left out of review sets (no near misses that only just hold or fail).

const Scenarios := preload("res://world/scenarios.gd")
const Builder := preload("res://sim/design_builder.gd")
const Gen := preload("res://sim/generator.gd")

const START_DELAY := 1.0
const HOLDER_PEAK := 0.9      # a holder must stay this far below breaking
const SET_SIZE := 24


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0]) if args.size() > 0 else 0
	var level := int(args[1]) if args.size() > 1 else 1
	var sc: Dictionary = Scenarios.HILLS[si]
	var path := "res://designs/hills/%s.json" % sc.name.to_lower().replace(" ", "_")
	if args.size() > 2 and args[2] == "pick":
		# Pick again from the labels already saved, without simulating.
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		saved.levels[str(level)] = pick(saved.designs, level - 1)
		_write(path, saved)
		_report(saved.designs, saved.levels[str(level)], level, path, 0.0)
		quit()
		return
	var started := Time.get_ticks_msec()
	var gen := Gen.candidates(sc)
	var designs: Array = gen.designs
	print("%s: %d candidates, dropped %s" % [sc.name, designs.size(), JSON.stringify(gen.dropped)])
	var n := 0
	for d: Dictionary in designs:
		d.runs = []
		for convoy: Array in sc.runs:
			var base := _run(sc, d, convoy, 1.0)
			var lo := _run(sc, d, convoy, 0.85)
			var hi := _run(sc, d, convoy, 1.15)
			base.clear = base.stars == lo.stars and base.stars == hi.stars \
				and base.fell == lo.fell and base.fell == hi.fell
			base.of = convoy.size()
			d.runs.append(base)
		n += 1
		if n % 25 == 0:
			print("  labelled %d / %d, %.0f s" % [n, designs.size(), (Time.get_ticks_msec() - started) / 1000.0])
	var picked := pick(designs, level - 1)
	var out := {
		scenario = sc.name,
		runs = sc.runs,
		candidates = designs.size(),
		dropped = gen.dropped,
		levels = {str(level): picked},
		designs = designs,
	}
	if FileAccess.file_exists(path):
		# Keep review sets already picked for the other levels.
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for key in old.get("levels", {}):
			if key != str(level):
				out.levels[key] = old.levels[key]
	_write(path, out)
	_report(designs, picked, level, path, (Time.get_ticks_msec() - started) / 1000.0)
	quit()


static func _write(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


static func _report(designs: Array, picked: Array, level: int, path: String, seconds: float) -> void:
	var held := 0
	var families := {}
	for id in picked:
		for d in designs:
			if d.id == id:
				families[d.family] = true
				if d.runs[level - 1].stars == d.runs[level - 1].of:
					held += 1
	print("Level %d set: %d designs (%d hold, %d fail), %d families. Wrote %s in %.0f s" % [level,
		picked.size(), held, picked.size() - held, families.size(), path, seconds])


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
		var a := Vector2(s.nx[s.ba[i]], s.ny[s.ba[i]])
		why = "%s at x %d" % [role, roundi(a.x)]
	return {
		stars = s.survived(),
		fell = s.fell_on_its_own(),
		fail_t = snappedf(s.fail_t, 0.01),
		first_break = snappedf(s.first_break_t, 0.01),
		peak = snappedf(s.peak, 0.001),
		why = why,
	}


## The review set for one run: clear-cut results only, half that carry the
## whole convoy and half that do not, spread over as many families and
## material mixes as possible. Failers that fail sooner come first, as they are
## the more obvious ones.
static func pick(designs: Array, r: int) -> Array:
	var holders := {}
	var failers := {}
	for d: Dictionary in designs:
		var res: Dictionary = d.runs[r]
		if not res.clear:
			continue
		var mix: String = ",".join(_sorted_keys(d.materials))
		var groups := holders
		if res.stars == res.of:
			if res.peak > HOLDER_PEAK:
				continue
		else:
			groups = failers
		if not groups.has(d.family):
			groups[d.family] = {}
		if not groups[d.family].has(mix):
			groups[d.family][mix] = []
		groups[d.family][mix].append(d)
	# Within a family, alternate material mixes; then alternate families.
	var hold_lists := {}
	for fam in holders:
		for mix in holders[fam]:
			holders[fam][mix].sort_custom(func(a, b): return a.runs[r].peak < b.runs[r].peak)
		hold_lists[fam] = _interleave(holders[fam])
	var fail_lists := {}
	for fam in failers:
		for mix in failers[fam]:
			failers[fam][mix].sort_custom(func(a, b): return _fail_time(a.runs[r]) < _fail_time(b.runs[r]))
		fail_lists[fam] = _interleave(failers[fam])
	var out := []
	out.append_array(_round_robin(hold_lists, SET_SIZE / 2))
	out.append_array(_round_robin(fail_lists, SET_SIZE - out.size()))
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


static func _fail_time(res: Dictionary) -> float:
	if res.fell:
		return -1.0
	return res.fail_t if res.fail_t >= 0.0 else 99.0


static func _round_robin(groups: Dictionary, count: int) -> Array:
	var keys := groups.keys()
	keys.sort()
	var out := []
	var i := 0
	while out.size() < count:
		var took := false
		for key in keys:
			if i < groups[key].size() and out.size() < count:
				out.append(groups[key][i].id)
				took = true
		if not took:
			break
		i += 1
	return out


static func _sorted_keys(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k
