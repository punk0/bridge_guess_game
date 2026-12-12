extends "res://style_test/style_test.gd"
## Materials: every world's four bridge materials side by side. Each world
## has one material per role (light, strong, pull only, push only); the
## materials look different in each world but behave the same. The button
## groups the strips by world or by role. Tap a strip to see it large.

const ROLES := [
	["Light", "Cheap and light, weak"],
	["Strong", "Strong when pushed and pulled, costly"],
	["Pull only", "Holds only when pulled"],
	["Push only", "Holds only when pushed: arches"],
]

## Per world: its name, then per role the material's name and the style keys
## that draw it. Light and strong are shown as a truss, pull only as a
## string bridge on strong towers, push only as an arch.
const WORLDS := [
	["Green hills", "hills", [
		["Timber", {member = "timber", design = "truss"}],
		["Steel", {member = "steel", design = "truss"}],
		["Steel cable", {member = "steel", pull = "cable", design = "string"}],
		["Brick", {push = "brick", deck = "brick", design = "arch"}],
	]],
	["Wasteland", "wasteland", [
		["Scrap wood", {member = "scrap_wood", design = "truss"}],
		["Scrap steel", {member = "scrap_steel", design = "truss"}],
		["Chain", {member = "scrap_steel", pull = "chain", design = "string"}],
		["Aged concrete", {push = "old_concrete", deck = "old_concrete", design = "arch"}],
	]],
	["Space", "space", [
		["Carbon fibre", {member = "carbon", design = "truss"}],
		["Alloy", {member = "alloy", design = "truss"}],
		["Tether", {member = "alloy", pull = "tether", design = "string"}],
		["Printed regolith", {push = "regolith", deck = "regolith", design = "arch"}],
	]],
	["Toy room", "toy", [
		["Lolly sticks", {member = "lolly", design = "truss"}],
		["Plastic beams", {member = "plastic", design = "truss"}],
		["Yarn", {member = "plastic", pull = "yarn", design = "string"}],
		["Toy blocks", {push = "blocks", deck = "blocks", design = "arch"}],
	]],
]

var _by_role := false


func _init() -> void:
	title_text = "Materials"
	styles = _make_styles()


func _make_styles() -> Array:
	var out := []
	if _by_role:
		for r in ROLES.size():
			for w in WORLDS.size():
				var st := _style_for(w, r)
				st.name = "%s · %s" % [WORLDS[w][0], WORLDS[w][2][r][0]]
				if w == 0:
					st.section = ROLES[r][0]
					st.section_note = ROLES[r][1]
				out.append(st)
	else:
		for w in WORLDS.size():
			for r in ROLES.size():
				var st := _style_for(w, r)
				st.name = "%s · %s" % [ROLES[r][0], WORLDS[w][2][r][0]]
				if r == 0:
					st.section = WORLDS[w][0]
				out.append(st)
	return out


func _style_for(w: int, r: int) -> Dictionary:
	var extra: Dictionary = WORLDS[w][2][r][1].duplicate()
	var out: Dictionary
	match WORLDS[w][1]:
		"hills":
			out = _hills(extra)
		"wasteland":
			out = _wasteland(extra)
		"space":
			out = _space(extra)
		_:
			out = _toy(extra)
	if not out.has("deck") or out.deck == "":
		out.deck = out.get("member", "steel")
	return out


## The moon, with real bridge materials.
static func _space(extra: Dictionary) -> Dictionary:
	var out := {
		bg = Color("0B0D1A"), scene = "moon", vehicle = "rover", bridge = "real",
		ambient = 0.3, ambient_color = Color("93A4FF"), sun = 1.35,
		sun_dir = Vector3(-0.6, -0.65, -0.45), shadows = true, member = "alloy",
	}
	out.merge(extra, true)
	return out


## The toy room, with real bridge materials.
static func _toy(extra: Dictionary) -> Dictionary:
	var out := {
		bg = Color("BFD8DC"), scene = "toyroom", vehicle = "toycar", bridge = "real",
		fog_begin = 13.0, fog_end = 42.0,
		ambient = 0.6, ambient_color = Color("FFF3E2"), sun = 0.75,
		sun_color = Color("FFF0D6"), shadows = true, member = "plastic",
	}
	out.merge(extra, true)
	return out


func _tag_text(i: int) -> String:
	return styles[i].name


func _on_header_button() -> void:
	_by_role = not _by_role
	_close_big()
	styles = _make_styles()
	_fill_list()
	_refresh_labels()


func _refresh_labels() -> void:
	_design_button.text = "By world" if not _by_role else "By role"
