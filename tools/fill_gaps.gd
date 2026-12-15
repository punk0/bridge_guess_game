extends SceneTree
## Makes designs for a gap in a scenario's pool: a load and star count that (almost)
## no candidate fits. Starts from the candidates nearest to it and keeps changing
## them a little (heights, a piece or two in another material, a piece less),
## keeping those that come closer, on all cores.
## Run: godot --headless --path . --script res://tools/fill_gaps.gd -- <scenario index> <load slot> <stars> [seconds] [margin]
##   load slot: position in the place's loads (tools/generate.gd's order)
##   margin: how much lighter or heavier the vehicles may be with the same stars
## Writes what it finds to designs/<world>/<scenario>_added.json, which the
## generator takes in: run tools/generate.gd for the place afterwards.

const Scenarios := preload("res://world/scenarios.gd")
const Loads := preload("res://world/loads.gd")
const Labels := preload("res://tools/generate.gd")
const Make := preload("res://sim/generator.gd")
const Builder := preload("res://sim/design_builder.gd")

const KEEP := 24              # designs worked on at a time
const ROLES := ["light", "strong", "pull", "push"]
const PER_CORE := 4           # found designs each core hands back
const ADD := 8                # kept in all, of different shapes or materials

var _sc: Dictionary
var _steps: Array
var _want := 0
var _margin := 0.08
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var si := int(args[0])
	_sc = Scenarios.by_index(si)
	var slot := int(args[1])
	_want = int(args[2])
	var seconds := float(args[3]) if args.size() > 3 else 120.0
	_margin = float(args[4]) if args.size() > 4 else 0.08
	_steps = Loads.ALL[Loads.for_scenario(_sc)[slot]].steps
	if args.size() > 5:
		_search(slot, int(args[5]), seconds)
		quit()
		return
	var n := clampi(OS.get_processor_count() - 1, 1, 15)
	var pids := []
	for k in n:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://tools/fill_gaps.gd", "--",
			str(si), str(slot), str(_want), str(seconds), str(_margin), str(k)]))
	while pids.any(func(p): return OS.is_process_running(p)):
		OS.delay_msec(250)
	var found := []
	for k in n:
		var path := _part(k)
		if FileAccess.file_exists(path):
			found.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	found.sort_custom(func(a, b): return a.score > b.score)
	print("%s, %s, %d stars: %d found" % [_sc.name, _steps, _want, found.filter(func(f): return f.score >= _margin).size()])
	var out_path := added_path(_sc)
	var out: Array = JSON.parse_string(FileAccess.get_file_as_string(out_path)) if FileAccess.file_exists(out_path) else []
	var families := {}
	var added := 0
	for f in found:
		print("   margin %.2f  %s" % [f.score, f.design.name])
		# A few of each kind, so that one shape does not fill every gap.
		if f.score < _margin or families.get(f.design.family, 0) >= 3 or added >= ADD:
			continue
		families[f.design.family] = families.get(f.design.family, 0) + 1
		out.append(f.design)
		added += 1
	if added > 0:
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(out, "\t", true, true))
	quit()


static func added_path(sc: Dictionary) -> String:
	return Scenarios.designs_path(sc).replace(".json", "_added.json")


func _part(k: int) -> String:
	return Scenarios.designs_path(_sc).get_base_dir() + "/.%s_fill_%d.json" % [Scenarios.slug(_sc), k]


func _search(slot: int, k: int, seconds: float) -> void:
	_rng.seed = 100 + k
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Scenarios.designs_path(_sc)))
	var start := []
	for d: Dictionary in saved.designs:
		if d.variant == "missing piece":
			continue
		var lab: Dictionary = d.labels[slot]
		start.append([_rough(lab) + _rng.randf() * 0.15, d])
	start.sort_custom(func(a, b): return a[0] > b[0])
	var pool := []
	for i in mini(KEEP, start.size()):
		var d := _plain(start[(i * 2 + k) % mini(60, start.size())][1])
		pool.append({score = _score(d), design = d})
	while Time.get_ticks_msec() < until:
		var from: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
		var d := _change(from.design)
		if d.is_empty():
			continue
		var score := _score(d)
		if score <= from.score:
			continue
		var at := pool.find(from)
		pool[at] = {score = score, design = d}
	pool.sort_custom(func(a, b): return a.score > b.score)
	var file := FileAccess.open(_part(k), FileAccess.WRITE)
	file.store_string(JSON.stringify(pool.slice(0, PER_CORE), "\t", true, true))


## How near a saved result is to the star count wanted: 0 when it has it.
func _rough(lab: Dictionary) -> float:
	var st := int(lab.stars)
	if st == _want:
		return 0.0
	if st > _want:
		return -1.0 - absf(1.0 - float(lab.peak)) - 0.5 * (st - _want - 1)
	return -1.5 - 0.5 * (_want - st - 1)


func _plain(d: Dictionary) -> Dictionary:
	return {family = d.family, name = d.name, variant = d.variant, joints = d.joints.duplicate(true),
		pieces = d.pieces.map(func(p): return [int(p[0]), int(p[1]), p[2]])}


## The margin (0.01 a step, to 0.16) with the stars wanted; below 0 without them.
func _score(d: Dictionary) -> float:
	var base := Labels._run(_sc, d, _steps, 1.0)
	if int(base.stars) != _want or base.get("on_floor", false):
		return _rough(base) - 0.2
	if base.fell:
		return -0.9
	var waited := Labels._run(_sc, d, _steps, 1.0, true)
	if int(waited.stars) != _want:
		return -0.5
	var held := 0.0
	for m in [0.03, 0.05, 0.08, 0.1, 0.12, 0.15]:
		if int(Labels._run(_sc, d, _steps, 1.0 - m).stars) != _want or int(Labels._run(_sc, d, _steps, 1.0 + m).stars) != _want:
			break
		held = m
	return held


func _change(from: Dictionary) -> Dictionary:
	var d: Dictionary = from.duplicate(true)
	var what := _rng.randf()
	if what < 0.55 and not d.joints.is_empty():
		# All the loose joints a little higher or lower, or those on one side of the road.
		var f := 1.0 + _rng.randf_range(-0.16, 0.16)
		var only := _rng.randi_range(0, 2)
		for j in d.joints:
			if not Builder.is_anchor(_sc, j[0], j[1]) and (only == 0 or (only == 1) == (j[1] < 0.0)):
				j[1] *= f
	if what > 0.4 and not d.pieces.is_empty():
		var i := _rng.randi_range(0, d.pieces.size() - 1)
		var role: String = ROLES[_rng.randi_range(0, 1 if d.pieces[i][2] in ["light", "strong"] else 3)]
		var was: String = d.pieces[i][2]
		if _rng.randf() < 0.4:
			# Every piece like it.
			for p in d.pieces:
				if p[2] == was:
					p[2] = role
		else:
			d.pieces[i][2] = role
	Make._snap_joints(d)
	return d if Make.check(_sc, d) == "" else {}
