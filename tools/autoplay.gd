extends SceneTree
## Plays a whole run of a world (Green hills, or world=1) through the real screens, from a new run at
## level 1 to its end: picks the bridge most likely to hold (sometimes the
## weakest, to try the replays), runs each test, takes a free replay and an
## ad replay (the stand-in ad, watched to the end) when on offer, goes through
## the checkpoint screens, and stops at the end of the run. Uses its own save
## file (autoplay.json), so a player's run is not touched. Screenshots of each
## step kind go to out=<folder>.
##   godot --path . --rendering-method gl_compatibility --fixed-fps 30
##     --script res://tools/autoplay.gd -- save=autoplay out=/tmp/play

const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")

var out := ""
var world := 0                # 1: Industrial (as far as it is built)
var shots := {}
var frame := 0
var wait := 0
var log_lines: Array = []
var replays := {free = 0, ad = 0}
var weak_left := 4


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("world="):
			world = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	Progress.load_save()
	Progress.world = world
	Progress.start_run(world)
	Progress.commit()
	change_scene_to_file.call_deferred("res://game/level_screen.tscn")


func _shot(name: String) -> void:
	if shots.has(name) or out == "":
		return
	shots[name] = true
	get_root().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _say(t: String) -> void:
	print(t)
	log_lines.append(t)


func _process(_delta: float) -> bool:
	frame += 1
	if frame > 30 * 60 * 60:
		_say("TIMEOUT")
		return true
	if wait > 0:
		wait -= 1
		return false
	var sc := current_scene
	if sc == null:
		return false
	# The stand-in ad, if one is up: wait for its close button.
	for n in get_root().get_children():
		if n is CanvasLayer and n.get("done") != null:
			if n._left < 2.5:
				_shot("ad_counting")
			if n._close.visible:
				_shot("ad_done")
				n._close.pressed.emit()
				wait = 10
			return false
	var path := sc.scene_file_path
	if path.ends_with("level_screen.tscn"):
		var run: Dictionary = sc.run
		var lv := Run.level(run) + 1
		if sc.state == "choose" and sc.picked < 0 and not sc.strips.is_empty():
			wait = 15
			if lv == 1:
				_shot("level_01_choose")
			var stars: Array = run.round.stars
			var k := 0
			var weak: bool = weak_left > 0 and lv in [3, 4, 13, 23] and not run.replayed
			for j in 4:
				if (weak and int(stars[j]) < int(stars[k])) or (not weak and int(stars[j]) > int(stars[k])):
					k = j
			if weak:
				weak_left -= 1
			sc.pick(k)
			sc._on_start_pressed()
			_say("level %d: tier %d, load %s, stars %s, pick %s%s" % [lv, sc.levels[lv - 1].tier, run.round.load,
				str(stars), "ABCD"[k], " (replay)" if run.replayed else ""])
		elif sc.state == "result" and run.stage == "result":
			wait = 20
			_say("    result %d stars, offer '%s', score %d" % [int(run.stars), Run.replay_offer(run), Run.score(run)])
			_shot("result_level_%02d" % lv)
			var offer := Run.replay_offer(run)
			if offer != "" and replays[offer] < 1:
				replays[offer] += 1
				_say("    taking the %s replay" % offer)
				sc.strips[int(run.pick)].try_button.pressed.emit()
			elif lv == sc.levels.size() and lv < int(run.settings.levels):
				_say("last level built so far: %d" % lv)
				return true
			else:
				sc._advance()
	elif path.ends_with("world_intro.tscn"):
		wait = 30
		var run: Dictionary = Progress.run
		_say("world screen: stage %s, ended '%s', results %d, score %d" % [run.get("stage", "-"), run.get("ended", ""),
			run.get("results", []).size(), Run.score(run) if not run.is_empty() else 0])
		if run.is_empty() or run.stage == "ended":
			_shot("end_of_run")
			return true
		_shot("checkpoint_%d" % run.results.size())
		sc._play()
	return false
