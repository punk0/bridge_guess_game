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
	fall = ["fall_0", "fall_1", "fall_2"],
	snap_timber = ["snap_timber_0", "snap_timber_1", "snap_timber_2"],
	snap_steel = ["snap_steel_0", "snap_steel_1", "snap_steel_2"],
	snap_cable = ["snap_cable_0", "snap_cable_1", "snap_cable_2"],
	snap_stone = ["snap_stone_0", "snap_stone_1", "snap_stone_2"],
	snap_deck = ["snap_deck_0", "snap_deck_1", "snap_deck_2"],
}
## How loud each is, in dB (the files are all normalised near full scale).
const LEVEL := {tap = -10.0, pick = -8.0, start = -6.0, star = -6.0, fail = -6.0,
	all_passed = -4.0, fall = -4.0, snap_timber = -6.0, snap_steel = -9.0,
	snap_cable = -8.0, snap_stone = -6.0, snap_deck = -6.0}
const PLAYERS := 8

const Progress := preload("res://game/progress.gd")

static var _me: Node = null
var _log := false             # arg `sfxlog`: prints each sound played (for tests)
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_me = self
	_log = "sfxlog" in OS.get_cmdline_user_args()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name in SOUNDS:
		var list := []
		for f in SOUNDS[name]:
			list.append(load(DIR + f + ".ogg"))
		_streams[name] = list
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
	p.volume_db = LEVEL.get(name, 0.0) + db
	p.play()


func _stop_all() -> void:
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
