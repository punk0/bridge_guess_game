extends Node
## Sound effects (autoload `SfxPlayer`; scripts preload this file as `Sfx` and
## call the static play and stop_all): short sounds from assets/sounds (Kenney,
## CC0; see assets/CREDITS.md), played on a small pool of players. Every
## button taps; the level screen plays the rest. Off when Progress.sound is.

const DIR := "res://assets/sounds/"
## Each name: its files (one picked at random each time, so repeats vary).
const SOUNDS := {
	tap = ["tap"],
	pick = ["pick"],
	start = ["start"],
	star = ["star"],
	fail = ["fail"],
	all_passed = ["all_passed"],
	fall = ["fall"],
	snap_timber = ["snap_timber_0", "snap_timber_1", "snap_timber_2"],
	snap_steel = ["snap_steel_0", "snap_steel_1", "snap_steel_2"],
	snap_cable = ["snap_cable_0", "snap_cable_1", "snap_cable_2"],
	snap_stone = ["snap_stone_0", "snap_stone_1", "snap_stone_2"],
	snap_deck = ["snap_deck_0", "snap_deck_1", "snap_deck_2"],
	splash = ["splash_0", "splash_1", "splash_2", "splash_3", "splash_4"],
	splash_big = ["splash_big_0", "splash_big_1"],
	creak = ["creak_0", "creak_1", "creak_2"],
	engine_light = ["engine_light"],
	engine_heavy = ["engine_heavy"],
	engine_toy = ["engine_toy"],
	engine_toy_train = ["engine_toy_train"],
	# Toys breaking and landing (level_screen.gd TOY_SOUND).
	snap_toy = ["snap_toy_0", "snap_toy_1", "snap_toy_2"],
	snap_yarn = ["snap_yarn_0", "snap_yarn_1", "snap_yarn_2"],
	snap_block = ["snap_block_0", "snap_block_1", "snap_block_2"],
	fall_toy = ["fall_toy_0", "fall_toy_1"],
	# Bamboo, logs and rope (level_screen.gd JUNGLE_SOUND), and a tuk-tuk.
	snap_bamboo = ["snap_bamboo_0", "snap_bamboo_1", "snap_bamboo_2"],
	snap_log = ["snap_log_0", "snap_log_1", "snap_log_2"],
	snap_rope = ["snap_rope_0", "snap_rope_1", "snap_rope_2"],
	engine_tuktuk = ["engine_tuktuk"],
	# Industrial's steam engines. (engine_train.ogg waits for a steam train: it
	# is not used yet and left out of the builds in export_presets.cfg.)
	engine_steam_light = ["engine_steam_light"],
	engine_steam_heavy = ["engine_steam_heavy"],
	ambience_hills = ["ambience_hills"],
	# Places with their own background (the scenario's look, see
	# level_screen.gd _ambience); the rest use the hills'.
	ambience_mill = ["ambience_mill"],
	ambience_gorge = ["ambience_gorge"],
	ambience_power = ["ambience_power"],
	ambience_soft = ["ambience_soft"],
	ambience_crag = ["ambience_crag"],
	# Industrial's ten.
	ambience_race = ["ambience_race"],
	ambience_wharf = ["ambience_wharf"],
	ambience_piers = ["ambience_piers"],
	ambience_dock = ["ambience_dock"],
	ambience_locks = ["ambience_locks"],
	ambience_mills = ["ambience_mills"],
	ambience_gantry = ["ambience_gantry"],
	ambience_slag = ["ambience_slag"],
	ambience_cutting = ["ambience_cutting"],
	ambience_chains = ["ambience_chains"],
	# The Toy room's ten.
	ambience_rug = ["ambience_rug"],
	ambience_landing = ["ambience_landing"],
	ambience_viaduct = ["ambience_viaduct"],
	ambience_stairs = ["ambience_stairs"],
	ambience_shelves = ["ambience_shelves"],
	ambience_bed = ["ambience_bed"],
	ambience_cat = ["ambience_cat"],
	ambience_ramp = ["ambience_ramp"],
	ambience_bunk = ["ambience_bunk"],
	ambience_junction = ["ambience_junction"],
	# The Mountain jungle's ten.
	ambience_stream = ["ambience_stream"],
	ambience_fig = ["ambience_fig"],
	ambience_boulders = ["ambience_boulders"],
	ambience_paddies = ["ambience_paddies"],
	ambience_falls = ["ambience_falls"],
	ambience_river_landing = ["ambience_river_landing"],
	ambience_leaning = ["ambience_leaning"],
	ambience_temple = ["ambience_temple"],
	ambience_railway = ["ambience_railway"],
	ambience_lost_city = ["ambience_lost_city"],
}
## How loud each is, in dB (the files are all normalised near full scale).
const LEVEL := {tap = -10.0, pick = -8.0, start = -6.0, star = -6.0, fail = -6.0,
	all_passed = -4.0, fall = -6.0, snap_timber = -6.0, snap_steel = -9.0,
	snap_cable = -8.0, snap_stone = -6.0, snap_deck = -10.0, splash = -6.0, splash_big = -3.0,
	creak = -8.0, snap_toy = -8.0, snap_yarn = -12.4, snap_block = -1.0, fall_toy = -9.5,
	snap_bamboo = 1.0, snap_log = 2.5, snap_rope = -7.7}
## The background (birds over the river), well under everything else.
const AMBIENCE_DB := -26.0
## Each place's own level on top, so all are as loud as the hills' (measured).
const AMBIENCE_KIND_DB := {race = -2.5, wharf = -2.6, piers = -2.7, dock = -2.0, locks = -2.5, mills = -2.6, gantry = -2.5, slag = -2.6, cutting = -2.5, chains = -2.5,
	rug = 4.2, landing = 3.4, viaduct = 4.2, stairs = 6.2, shelves = 5.3, bed = 4.1, cat = 4.2, ramp = 4.1, bunk = 3.2, junction = 2.2}
const AMBIENCE_FADE := 1.2
## Music, under the events and over the background. Each world has three
## songs, one for each stage of a run (levels 1-10, 11-20, 21-30): a stage keeps
## its song, repeating, through all its levels (asked 2026-12-16).
## The menus play on with the world played last; happy_lullaby is kept for a later
## screen (end of the game or credits).
const MUSIC_DIR := "res://assets/music/"
const WORLD_MUSIC := {
	hills = ["apple_cider", "shepherd_dog", "gone_fishin"],
	industrial = ["ragtime_jazz", "joy_ride", "banjo_something"],
	toy = ["toy_soldiers", "activity", "silly_boy"],
	jungle = ["million_elephants", "bamboo_blitz", "chill_jungle"],
}
const MUSIC_DB := -14.0
## Everything (music, background, effects, engines) this much louder, by a
## limiter on the main audio bus: first asked for Green hills, then the other worlds were
## matched to it (user, 2026-12-16).
const ALL_DB := 2.0
const MUSIC_FADE := 1.5
## The engine loop, quieter than the events over it.
const ENGINE_DB := -13.0 - 4.0
## Each engine loop's own level on top of that (the car loop is the brightest).
const ENGINE_KIND_DB := {light = -7.0, tuktuk = -5.9, heavy = 3.0, toy = -4.4, toy_train = -4.8, steam_light = -9.8, steam_heavy = -3.9}
## Each loop's pitch, and how much it rises from idle to driving speed (the car
## loop is pitched down and revs less: it sounded too high and too revvy).
const ENGINE_KIND_PITCH := {light = 0.65, tuktuk = 1.0, heavy = 1.0, toy = 1.0, toy_train = 1.0, steam_light = 1.0, steam_heavy = 1.0}
const ENGINE_KIND_REV := {light = 0.16, tuktuk = 0.2, heavy = 0.32, toy = 0.32, toy_train = 0.2, steam_light = 0.28, steam_heavy = 0.32}
## All the effects (not the music or the background) this much quieter.
const SFX_DB := -4.0
## Engine loops per vehicle, and each one's pitch at its own driving speed.
const ENGINE := {car = ["light", 1.0], pickup = ["light", 0.95], van = ["light", 0.88],
	truck = ["heavy", 0.9], bus = ["heavy", 0.85], tanker = ["heavy", 0.82],
	tractor = ["heavy", 0.7],
	tuktuk = ["tuktuk", 1.0], jeep = ["light", 0.85], jungle_bus = ["heavy", 0.88], log_truck = ["heavy", 0.8],
	toy_car = ["toy", 1.0], toy_van = ["toy", 0.9], toy_loader = ["toy", 0.78], toy_truck = ["toy", 0.72],
	toy_engine = ["toy_train", 1.0], jungle_engine = ["steam_light", 1.0],
	steam_car = ["steam_light", 1.15], steam_bus = ["steam_light", 0.88],
	steam_wagon = ["steam_heavy", 1.0], traction_engine = ["steam_heavy", 0.72]}
## The toy car and van share the toy trucks' loop, and are as loud as real cars.
const ENGINE_KEY_DB := {toy_car = -5.4, toy_van = -5.4}
const PLAYERS := 8

const Progress := preload("res://game/progress.gd")
const Run := preload("res://game/run.gd")
const Worlds := preload("res://game/worlds.gd")

static var _me: Node = null
var _log := false             # arg `sfxlog`: prints each sound played (for tests)
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _engines := {}            # engine kind → its player, kept for the next time
var _engine_fades := {}       # kind → Tween, while it fades out
var _engines_on := {}         # kind → vehicle key: the ones running now
var _ambience: AudioStreamPlayer
var _ambience_want := ""      # the background the screen asked for, kept while sound is off
var _ambience_fade: Tween
var _music: AudioStreamPlayer
var _music_streams := {}
var _music_want := ""
var _music_fade: Tween
var _next := 0


func _ready() -> void:
	_me = self
	_log = "sfxlog" in OS.get_cmdline_user_args()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The boost is the limiter's, so several loud effects at once cannot crackle.
	var limiter := AudioEffectHardLimiter.new()
	limiter.pre_gain_db = ALL_DB
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	for name in SOUNDS:
		var list := []
		for f in SOUNDS[name]:
			list.append(load(DIR + f + ".ogg"))
		_streams[name] = list
	for kind in _streams:
		if not (String(kind).begins_with("engine_") or String(kind).begins_with("ambience_")):
			continue
		for st in _streams[kind]:
			st.loop = true
	_ambience = AudioStreamPlayer.new()
	add_child(_ambience)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	for i in PLAYERS:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)


## Plays `name`, `pitch` times its own pitch, `db` louder or quieter than its
## level. Sounds over each other share the pool: a free player if there is
## one, else the one started longest ago.
static func play(name: String, pitch := 1.0, db := 0.0) -> void:
	if _me:
		_me._play(name, pitch, db)


static func stop_all() -> void:
	if _me:
		_me._stop_all()


## The background loop for the screen (`name` from SOUNDS, "" for none),
## fading in and out.
static func ambience(name: String) -> void:
	if _me:
		_me._set_ambience(name)


## World `i`'s music: the song of the stage its run is in. If that is already
## playing (the level before, or a menu) it carries on.
static func music_for_world(i: int) -> void:
	if not _me:
		return
	var songs: Array = WORLD_MUSIC.get(String(Worlds.LIST[i].key), WORLD_MUSIC.hills)
	var r := Progress.run_in(i)
	_me._set_music(songs[mini(0 if r.is_empty() else Run.stage_number(r), songs.size() - 1)])


## The menus' music (Home, Worlds, a world's intro and its score screens): that
## of the world played last, carrying on from the level (asked 2026-12-15).
static func music_for_menu() -> void:
	Progress.load_save()
	music_for_world(Progress.last_world)


## Music off ("") or on, fading.
static func music(name: String) -> void:
	if _me:
		_me._set_music(name)


## After the Sounds switch: the effects and the background stop, or the
## background comes back. The music has its own switch.
static func sound_changed() -> void:
	if not _me:
		return
	if Progress.sound:
		_me._set_ambience(_me._ambience_want)
	else:
		_me._stop_all()
		_me._ambience.stop()
		if _me._ambience_fade:
			_me._ambience_fade.kill()


## After the Music switch: the music stops at once, or fades back in.
static func music_changed() -> void:
	if not _me:
		return
	if Progress.music:
		_me._set_music(_me._music_want)
	else:
		if _me._music_fade:
			_me._music_fade.kill()
		_me._music.stop()


func _set_music(name: String) -> void:
	_music_want = name
	if _music_fade:
		_music_fade.kill()
		_music_fade = null
	if name == "" or not Progress.music:
		if _music.playing:
			_music_fade = create_tween()
			_music_fade.tween_property(_music, "volume_db", -60.0, MUSIC_FADE)
			_music_fade.tween_callback(_music.stop)
		return
	if not _music_streams.has(name):
		var st: AudioStream = load(MUSIC_DIR + name + ".ogg")
		st.loop = true
		_music_streams[name] = st
	var st: AudioStream = _music_streams[name]
	_music_fade = create_tween()
	if _music.stream != st or not _music.playing:
		if _music.playing:
			# Another track: the old one dips out quickly first.
			_music_fade.tween_property(_music, "volume_db", -60.0, 0.4)
		_music_fade.tween_callback(func():
			_music.stream = st
			_music.volume_db = -60.0
			_music.play()
			if _log:
				print("sfx %.2f music %s" % [Time.get_ticks_msec() / 1000.0, name]))
	_music_fade.tween_property(_music, "volume_db", MUSIC_DB, MUSIC_FADE)


func _set_ambience(name: String) -> void:
	_ambience_want = name
	if _ambience_fade:
		_ambience_fade.kill()
		_ambience_fade = null
	if name == "" or not Progress.sound or not _streams.has(name):
		if _ambience.playing:
			_ambience_fade = create_tween()
			_ambience_fade.tween_property(_ambience, "volume_db", -60.0, AMBIENCE_FADE)
			_ambience_fade.tween_callback(_ambience.stop)
		return
	var st: AudioStream = _streams[name][0]
	_ambience_fade = create_tween()
	if _ambience.stream != st or not _ambience.playing:
		_ambience.stream = st
		_ambience.volume_db = -60.0
		# Each level starts somewhere else in the loop.
		_ambience.play(randf() * st.get_length())
		if _log:
			print("sfx %.2f ambience %s" % [Time.get_ticks_msec() / 1000.0, name])
	_ambience_fade.tween_property(_ambience, "volume_db",
			AMBIENCE_DB + float(AMBIENCE_KIND_DB.get(name.trim_prefix("ambience_"), 0.0)), AMBIENCE_FADE)


## The engines of the vehicles on the road: [[vehicle key, how fast of its own
## driving speed], ...], [] for none. One loop for each kind of engine, so a van
## and a train are both heard, and two cars are one sound (user, 2026-12-16).
static func engines(vehicles: Array) -> void:
	if _me:
		_me._set_engines(vehicles)


func _set_engines(vehicles: Array) -> void:
	var now := {}
	if Progress.sound:
		for v in vehicles:
			# Coaches and wagons have none. The first of a kind speaks for it.
			if ENGINE.has(v[0]) and not now.has(ENGINE[v[0]][0]):
				now[ENGINE[v[0]][0]] = v
	for kind in _engines_on.keys():
		if not now.has(kind):
			if _log:
				print("sfx %.2f engine %s off" % [Time.get_ticks_msec() / 1000.0, kind])
			_engines_on.erase(kind)
			_fade_engine(kind)
	for kind in now:
		var key: String = now[kind][0]
		if not _engines.has(kind):
			_engines[kind] = AudioStreamPlayer.new()
			_engines[kind].stream = _streams["engine_" + kind][0]
			add_child(_engines[kind])
		var p: AudioStreamPlayer = _engines[kind]
		if _engine_fades.has(kind):
			_engine_fades[kind].kill()
			_engine_fades.erase(kind)
		if _engines_on.get(kind, "") != key or not p.playing:
			if _log:
				print("sfx %.2f engine %s (%s) %.1f dB" % [Time.get_ticks_msec() / 1000.0, kind, key,
					ENGINE_DB + float(ENGINE_KIND_DB.get(kind, 0.0)) + float(ENGINE_KEY_DB.get(key, 0.0))])
			_engines_on[kind] = key
			p.volume_db = ENGINE_DB + float(ENGINE_KIND_DB.get(kind, 0.0)) + float(ENGINE_KEY_DB.get(key, 0.0))
			if not p.playing:
				p.play()
		# Idles low when stopped, revs a little with speed.
		var rev: float = ENGINE_KIND_REV.get(kind, 0.32)
		var want: float = ENGINE[key][1] * float(ENGINE_KIND_PITCH.get(kind, 1.0)) \
				* (1.04 - rev + rev * clampf(now[kind][1], 0.0, 1.2))
		p.pitch_scale = lerpf(p.pitch_scale, want, 0.15)


func _fade_engine(kind: String) -> void:
	var p: AudioStreamPlayer = _engines[kind]
	if not p.playing:
		return
	var t := create_tween()
	_engine_fades[kind] = t
	t.tween_property(p, "volume_db", -45.0, 0.3)
	t.tween_callback(p.stop)


func _play(name: String, pitch: float, db: float) -> void:
	if _log:
		print("sfx %.2f frame %d %s x%.2f" % [Time.get_ticks_msec() / 1000.0, Engine.get_process_frames(), name, pitch])
	if not Progress.sound or not _streams.has(name):
		return
	var p: AudioStreamPlayer = null
	for i in PLAYERS:
		var q := _players[(_next + i) % PLAYERS]
		if not q.playing:
			p = q
			break
	if p == null:
		p = _players[_next % PLAYERS]
	_next = (_players.find(p) + 1) % PLAYERS
	var list: Array = _streams[name]
	p.stream = list[randi() % list.size()]
	p.pitch_scale = pitch
	p.volume_db = LEVEL.get(name, 0.0) + db + SFX_DB
	p.play()


func _stop_all() -> void:
	_engines_on.clear()
	for kind in _engines:
		_engines[kind].stop()
	for p in _players:
		p.stop()


## Every button taps when pressed, unless it has its own sound (meta `quiet`;
## bridge cards play `pick`).
func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		var b := n as BaseButton
		b.pressed.connect(func():
			if not b.get_meta("quiet", false):
				_play("tap", 1.0, 0.0))
