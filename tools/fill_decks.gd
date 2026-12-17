extends SceneTree
## Makes lopsided bridges for a double decker: one deck holds much more than the
## other, so which one is best hangs on the deck that takes the heavy load
## (user, 2026-12-16). Tries many kinds (a bridge on one deck with the other hung
## from it or stood on it by few thin pieces, or each deck on its own), drives
## heavier and heavier vehicles over each deck alone, and keeps those where one
## deck holds at least `RATIO` times the other, spread over the kinds.
## Run: godot --headless --path . --script res://tools/fill_decks.gd -- <scenario index>
## Writes designs/<world>/<scenario>_added.json; run tools/generate.gd for the place afterwards.

const Scenarios := preload("res://world/scenarios.gd")
const Labels := preload("res://tools/generate.gd")
const Make := preload("res://sim/generator.gd")
const F := preload("res://sim/families.gd")
const Fill := preload("res://tools/fill_gaps.gd")

const RATIO := 1.6
const KEEP := 40             # each way round
const PER_KIND := 5
const CARS := [["toy_car", 13.0], ["toy_van", 19.0], ["toy_truck", 28.0], ["toy_van+toy_van", 38.0],
	["toy_truck+toy_van", 47.0], ["toy_truck+toy_truck", 56.0]]
const TRAINS := [["toy_engine", 18.0], ["toy_engine+toy_coach", 28.0], ["toy_engine+toy_wagon", 33.0],
	["toy_engine+toy_coach+toy_wagon", 43.0], ["toy_engine+toy_wagon+toy_wagon", 48.0],
	["toy_engine+toy_wagon+toy_wagon+toy_wagon", 63.0]]
## The jungle's vehicles of the same weights.
const JUNGLE := {toy_car = "tuktuk", toy_van = "jeep", toy_truck = "log_truck", toy_engine = "jungle_engine",
	toy_coach = "jungle_coach", toy_wagon = "jungle_wagon"}

var _sc: Dictionary


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_sc = Scenarios.by_index(int(args[0]))
	var raw: Array = Make._finish(_sc, _lopsided()).designs
	if args.size() > 1:
		var k := int(args[1].get_slice("/", 0))
		var n := int(args[1].get_slice("/", 1))
		var out := []
		for i in range(k, raw.size(), n):
			var top := _holds(raw[i], "")
			var low := _holds(raw[i], "low:") if top > 0.0 else 0.0
			if minf(top, low) > 0.0 and maxf(top, low) >= RATIO * minf(top, low):
				out.append([i, top, low])
		var f := FileAccess.open(_part(k), FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		quit()
		return
	var n := clampi(OS.get_processor_count() - 1, 1, 15)
	var pids := []
	for k in n:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://tools/fill_decks.gd", "--", args[0], "%d/%d" % [k, n]]))
	while pids.any(func(p): return OS.is_process_running(p)):
		OS.delay_msec(250)
	var found := []
	for k in n:
		found.append_array(JSON.parse_string(FileAccess.get_file_as_string(_part(k))))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_part(k)))
	found.sort_custom(func(a, b): return a[0] < b[0])
	var keep := []
	for way in ["top", "bottom"]:
		var mine: Array = found.filter(func(f): return (f[1] > f[2]) == (way == "top"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in range(mine.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = mine[i]
			mine[i] = mine[j]
			mine[j] = t
		# Round and round the kinds; within one, different strengths first.
		var kinds := {}
		var held := {}
		var got := 0
		for strict in [true, false]:
			for f in mine:
				var d: Dictionary = raw[int(f[0])]
				var kind: String = d.family + d.name
				var key := "%s %s %s" % [kind, f[1], f[2]]
				if got >= KEEP or kinds.get(kind, 0) >= PER_KIND or (strict and held.has(key)) or d in keep:
					continue
				kinds[kind] = kinds.get(kind, 0) + 1
				held[key] = true
				keep.append(d)
				got += 1
		print("%s: %s deck stronger: %d found, %d kept, %s" % [_sc.name, way, mine.size(), got, kinds])
	for d in keep:
		for k in ["id", "materials", "looks"]:
			d.erase(k)
	var file := FileAccess.open(Fill.added_path(_sc), FileAccess.WRITE)
	file.store_string(JSON.stringify(keep, "\t", true, true))
	print("%d tried" % raw.size())
	quit()


func _part(k: int) -> String:
	return Scenarios.designs_path(_sc).get_base_dir() + "/.%s_decks_%d.json" % [Scenarios.slug(_sc), k]


## The heaviest of the row that one deck carries with nothing on the other.
func _holds(d: Dictionary, lane: String) -> float:
	var trains: bool = (_sc.deck == "rail") != (lane != "")
	var best := 0.0
	for v in (TRAINS if trains else CARS):
		var keys: String = v[0]
		if _sc.get("world", "") == "jungle":
			for k: String in JUNGLE:
				keys = keys.replace(k, JUNGLE[k])
		var r := Labels._run(_sc, d, [lane + keys], 1.0)
		if int(r.stars) < 1 or r.get("on_floor", false):
			break
		best = v[1]
	return best


func _lopsided() -> Array:
	var out := []
	var none := {}
	var bays: int = _sc.bays
	var low := F.lower_scenario(_sc)
	var mid := bays / 2
	var inner := range(1, bays)
	var few := [inner, inner.filter(func(k): return k % 2 == 1), inner.filter(func(k): return k % 2 == 0), [mid], [2, bays - 2], [1, bays - 1]]
	var above := []
	for h in [24.0, 34.0, 44.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for role in ["light", "strong"]:
				above.append(F.truss(_sc, h, pattern, role, role))
	for rise in [30.0, 42.0]:
		for rib in ["light", "strong", "push"]:
			for braced in [false, true]:
				above.append(F.bowstring(_sc, rise, rib, "light", braced))
	for queen in [false, true]:
		for top in ["light", "strong"]:
			above.append(F.kingpost(_sc, 44.0, queen, top, "light"))
	for tower in ["light", "strong"]:
		for reach in [2, 3]:
			above.append(F.cable_stay(_sc, 46.0, tower, "pull", reach))
		above.append(F.suspension(_sc, 46.0, 26.0, tower, "pull"))
	var below := []
	for shape in ["parabola", "loads"]:
		for rib in ["push", "light", "strong"]:
			for web in ["posts", "braced", "solid"]:
				below.append(F.arch(low, shape, rib, web, "push" if rib == "push" else "light"))
	for reach in [1, 2, 3]:
		for role in ["light", "strong", "push"]:
			below.append(F.struts(low, reach, role))
	for h in [-25.0, -40.0]:
		for pattern in ["warren", "pratt", "howe"]:
			for role in ["light", "strong"]:
				below.append(F.truss(low, h, pattern, role, role))
	if not _sc.get("piers", []).is_empty():
		for role in ["light", "strong", "push"]:
			for braced in [false, true]:
				below.append(F.with_piers(low, F.deck_only(low), role, braced))
				below.append(F.with_piers(low, F.struts(low, 1, "light"), role, braced))
				below.append(F.arches(low, role, "light", braced, 12.0))
				below.append(F.arches(low, role, "light", braced, 26.0))
		for pattern in ["warren", "pratt"]:
			below.append(F.with_piers(low, F.truss(low, -25.0, pattern, "light", "light"), "light"))
	above = above.filter(func(d): return not d.is_empty())
	below = below.filter(func(d): return not d.is_empty())
	for at in few:
		for role in ["light", "pull"]:
			var ties := F.decks_web(_sc, "posts", "", role, at)
			for d in above:
				out.append(F.double(_sc, d.family, d.name + ", the lower deck hung from it", d, ties, none))
		for role in ["light", "push"]:
			var posts := F.decks_web(_sc, "posts", "", role, at)
			for d in below:
				out.append(F.double(_sc, d.family, d.name + ", the road on posts", none, posts, d))
	# Each deck on its own: a bridge for one of them and little or nothing for the other.
	var small_low := [F.struts(low, 1, "light"), F.struts(low, 2, "light"), F.struts(low, 1, "strong"),
		F.truss(low, 18.0, "warren", "light", "light"), F.truss(low, 26.0, "pratt", "light", "light")]
	var small_top := [F.struts(_sc, 1, "light"), F.truss(_sc, 18.0, "warren", "light", "light"), F.truss(_sc, 24.0, "pratt", "light", "light"),
		F.kingpost(_sc, 34.0, false, "light", "light"), F.bowstring(_sc, 24.0, "light", "light", false)]
	for a in above:
		for b in small_low:
			if not b.is_empty():
				out.append(F.double(_sc, "each on its own", "Each deck on its own bridge", a, [], b))
	for a in small_top:
		for b in below:
			if not a.is_empty():
				out.append(F.double(_sc, "each on its own", "Each deck on its own bridge", a, [], b))
	if _sc.get("world", "") == "jungle":
		# With logs and bamboo the kinds above never make a road that holds more than
		# the railway, nor a railway for the longest train under a light road: a few
		# bridges won every test, whichever deck took the load. Specialists both ways
		# (2026-12-17): the road holds 47-56 over 18-28, or the railway 63 under 13-28.
		var lows := [F.truss(low, 40.0, "warren", "strong", "light"), F.truss(low, 40.0, "pratt", "strong", "light"),
			F.truss(low, -25.0, "howe", "strong", "light"), F.arch(low, "loads", "push", "solid", "light")]
		for small: Dictionary in lows:
			for pattern: String in ["warren", "pratt", "howe"]:
				for s in [[60.0, "strong"], [52.0, "push"], [68.0, "strong"]]:
					out.append(F.double(_sc, "truss above", "%s truss above, a light frame for the lower deck" % pattern.capitalize(),
						F.truss(_sc, s[0], pattern, s[1], "strong"), [], small))
			for s in [[56.0, "light"], [66.0, "light"], [66.0, "strong"]]:
				out.append(F.double(_sc, "bowstring", "Bowstring arch, braced, a light frame for the lower deck",
					F.bowstring(_sc, s[0], "push", s[1], true), [], small))
		var tops := [F.truss(_sc, 40.0, "pratt", "strong", "light"), F.truss(_sc, 40.0, "warren", "strong", "light"),
			F.truss(_sc, 52.0, "warren", "strong", "light"), F.truss(_sc, 52.0, "pratt", "strong", "strong"),
			F.truss(_sc, 32.0, "warren", "strong", "light"), F.bowstring(_sc, 46.0, "strong", "light", true)]
		for s in [[-50.0, "howe"], [-60.0, "pratt"], [-60.0, "warren"]]:
			for top: Dictionary in tops:
				out.append(F.double(_sc, "truss below", "%s truss below, a light frame for the road" % String(s[1]).capitalize(),
					top, [], F.truss(low, s[0], s[1], "strong", "strong")))
	return out
