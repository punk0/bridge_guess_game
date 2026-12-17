## Real-world bridge pieces, drawn as the materials they are made of:
##   timber   - two sawn boards side by side, joined by black iron strap plates
##   steel    - painted I-beams meeting at bolted gusset plates
##   cable    - steel rope with a socket at each end
##   brick    - courses of brick on mortar, a stone springer block at each joint
##   concrete - smooth cast members meeting in solid node blocks (not used)
## Wasteland (the same four roles, from salvage):
##   scrap_wood  - weathered brown planks, set a little crooked
##   scrap_steel - grey box beams welded from offcuts, patched with rust
##   chain       - heavy chain links
##   old_concrete - aged concrete: stained, cracked and chipped, rusty rebar
## Space:
##   carbon      - thin dark carbon fibre tubes with pale alloy sleeves
##   alloy       - white alloy box girders with an orange stripe
##   tether      - flat orange straps with a buckle at each end
##   regolith    - blocks printed from moon dust, with print lines
## Lab:
##   balsa       - pale square balsa sticks, pinned at the joints
##   copper      - copper pipe with darker soldered fittings at the joints
##   thread      - red thread with a knot at each end
##   plaster     - white cast plaster blocks
## Green hills push only:
##   stone       - dressed stone blocks, an arch ring of voussoirs
## Urban:
##   aluminium   - pale silver extruded square tubes
##   box_steel   - smooth welded steel box girders, painted blue
##   stay        - white sheathed stay cables
##   precast     - clean precast concrete segments
## Industrial:
##   creosote    - tarred dark timber, carrying a railway on sleepers
##   wrought     - riveted wrought iron girders painted bottle green
##   eyebar      - flat iron bars joined end to end by pins
##   soot_brick  - sooty red brick with blue-black engineering brick edges
## Mountain jungle:
##   bamboo      - pale ringed bamboo poles, lashed at the joints
##   logs        - thick dark hardwood logs with rope lashings
##   rope        - twisted fibre rope with knots at the ends
##   dry_stone   - rough stacked stones without mortar
## Toy room:
##   lolly       - lolly sticks, overlapped and glued
##   plastic     - bright plastic construction beams with holes, round hubs
##   yarn        - purple yarn with a knot at each end
##   blocks      - painted wooden toy blocks
## Timber and steel make two trusses, one each side of the road. Brick and
## concrete are built across the full width (arches, piers, frames).
## The deck is drawn to match the bridge: concrete on steel, planks on timber,
## a road between brick parapets, or a cast slab with railings.
extends RefCounted

const HALF_W := 0.25       # distance from the centre line to each truss: the widest vehicles (0.21) fit between
const DECK_T := 0.03
# Strong pieces are drawn about twice as deep as light ones, so players read
# them as stronger at a glance.
const LIGHT_D := 0.036      # depth of a light member, in the truss plane
const BEAM_H := 0.072       # depth of a strong member (I-beam), in the truss plane
const BEAM_W := 0.054       # flange width, across the truss
const FLANGE_T := 0.011
const WEB_T := 0.009
const PLATE_T := 0.006
const STRONG := ["steel", "box_steel", "wrought", "logs", "scrap_steel", "alloy", "plastic", "copper"]
## Masonry standing on or over a road is two ribs of this width, one a side
## (middles at HALF_W), so that what drives there passes between them.
const RIB := 0.09
const WIDE := 0.54          # width of brick and concrete pieces
const BRICK_T := 0.085
const CONCRETE_T := 0.075
const TRUSS := ["steel", "timber", "scrap_steel", "scrap_wood", "carbon", "alloy", "lolly", "plastic",
	"aluminium", "box_steel", "creosote", "wrought", "bamboo", "logs", "balsa", "copper"]
const PULLS := ["cable", "chain", "tether", "yarn", "stay", "eyebar", "rope", "thread"]
const BALSA := "EFE3C4"
const COPPER := "C0683E"
const THREAD := "C8321F"
const PLASTER := ["F0EDE4", "E7E3D9"]
const STONE := ["C2A878", "B39A6C", "CDB688", "A88F62", "BBA070"]
const DRY_STONE := ["A0988A", "AFA695", "8E8778", "A79F86", "978F7E"]
## Industrial's materials, in one place (made lighter on 2026-12-16: the first
## ones were too dark against the scenery).
const INDUSTRIAL := {tar = "6E5442", tar_edge = "826750", tar_joint = "5E4838", tar_plate = "46403C",
	iron = "437A5F", iron_dark = "33604A", bar = "69717A", pin = "4B535A",
	brick = ["8C574C", "7D4B42", "9B6656", "70463E"], mortar = "A09281", edge = "5C5864"}
const BAMBOO := "C8B76A"
const LOG := "6F4C32"
const LASHING := "B89A6A"
const ROPE := "D8BE86"
const KNOT := "A88552"
const ALUMINIUM := "C9CED4"
const BOX_STEEL := "3A7CA5"
const STAY := "EEF0F2"
const PRECAST := ["D6D8D6", "CDD0CE"]
const CARBON := "33373D"
const CARBON_LUG := "AEB4BC"
const ALLOY := "E4E7EB"
const ALLOY_STRIPE := "E07B2E"
const TETHER := "F2A21E"
const REGOLITH := ["9E9C96", "A8A69F", "96948D"]
const LOLLY := ["E6C792", "DDBB84", "EBCF9E"]
const TOY := ["E4572E", "3E8ED0", "F2B92E", "58B368", "F28482", "9B5DE5"]
const YARN := "9B5DE5"
const SCRAP_GREY := ["6E7479", "7D8387", "62686C", "868B8E", "70777B", "5F7C86"]
const RUST := ["7E4A30", "74432C", "865236", "6A3E2A"]
const WEATHERED := ["7A5636", "8A6442", "6E4E30", "94704A", "735238"]
const OLD_CONCRETE := ["A9A396", "B3AD9F", "9E988B", "ADA699"]
const CONCRETE := "BDC0BF"
const CONCRETE_DARK := "A7AAAA"

var m                       # the bridge model, which owns the meshes
var paint := "A8432F"       # steel colour
var member := "steel"       # what a plain "w" piece is made of
var deck := "steel"         # steel, timber, brick, concrete, scrap_steel, scrap_wood or old_concrete
var pull := "cable"         # what a plain "s" piece is made of
var push := "brick"         # what a "brick" piece in a design is made of
var rng := RandomNumberGenerator.new()
## How much further out from the bridge's middle the next toy piece sits. Pieces
## that meet at a joint overlap there, and toys have different colours: faces at
## one depth would flicker between them. See LevelView._set_layers.
var layer_z := 0.0
var _toy_n := 0             # next colour for a plastic beam or toy block


func _init(model, style: Dictionary) -> void:
	m = model
	paint = style.get("steel", Color("A8432F")).to_html(false)
	member = style.get("member", "steel")
	deck = style.get("deck", member)
	pull = style.get("pull", "cable")
	push = style.get("push", "brick")
	rng.seed = 7


func build(d: Dictionary) -> void:
	var n: Array = d.n
	var links := {}             # joint -> [direction, material] of each piece meeting there
	var is_deck_joint := {}
	for i in n.size():
		links[i] = []
	for piece in d.b:
		var a: Vector3 = m._p(n[piece[0]], 0.0)
		var b: Vector3 = m._p(n[piece[1]], 0.0)
		var kind: String = piece[2]
		if kind == "w":
			kind = member
		elif kind == "s":
			kind = pull
		elif kind == "brick":
			kind = push
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var rot := Basis(Vector3.BACK, atan2(dir.y, dir.x))
		var mid := (a + b) / 2.0
		var chord := ""
		match kind:
			"d":
				is_deck_joint[piece[0]] = true
				is_deck_joint[piece[1]] = true
				chord = _deck(length, mid, rot)
			"steel":
				for z in [-HALF_W, HALF_W]:
					_ibeam(length, mid + Vector3(0, 0, z), rot, BEAM_H, paint)
			"timber":
				for z in [-HALF_W, HALF_W]:
					_timber(length, mid + Vector3(0, 0, z), rot)
			"cable":
				_cable(a, b, mid, dir)
			"chain":
				_chain(length, mid, rot)
			"scrap_steel":
				for z in [-HALF_W, HALF_W]:
					_scrap_beam(length, mid + Vector3(0, 0, z), rot)
			"scrap_wood":
				for z in [-HALF_W, HALF_W]:
					_scrap_planks(length, mid + Vector3(0, 0, z), rot)
			"old_concrete":
				_old_concrete(length, mid, rot)
			"carbon":
				for z in [-HALF_W, HALF_W]:
					_carbon(length, mid + Vector3(0, 0, z), rot)
			"alloy":
				for z in [-HALF_W, HALF_W]:
					_alloy(length, mid + Vector3(0, 0, z), rot)
			"lolly":
				for z in [-HALF_W, HALF_W]:
					_lolly(length, mid + Vector3(0, 0, z), rot)
			"plastic":
				var col: String = TOY[_toy_n % 4]
				_toy_n += 1
				for z in [-HALF_W, HALF_W]:
					_plastic(length, mid + Vector3(0, 0, z), rot, col)
			"tether":
				_tether(a, b, mid, dir)
			"yarn":
				_yarn(a, b, mid, dir)
			"regolith":
				_regolith(length, mid, rot)
			"blocks":
				_blocks(length, mid, rot)
			"brick":
				_brick(length, mid, rot)
			"stone":
				_stone(length, mid, rot)
			"plaster":
				_plaster(length, mid, rot)
			"balsa":
				for z in [-HALF_W, HALF_W]:
					_box(Vector3(length, 0.034, 0.034), Transform3D(rot, mid + Vector3(0, 0, z)), BALSA)
			"copper":
				for z in [-HALF_W, HALF_W]:
					m._cyl(0.03, length, Transform3D(rot * Basis(Vector3.BACK, -PI / 2.0), mid + Vector3(0, 0, z)), COPPER, 10)
			"thread":
				_cord(a, b, mid, dir, 0.006, THREAD, "9E2418", true)
			"dry_stone":
				_dry_stone(length, mid, rot)
			"soot_brick":
				_brick(length, mid, rot, BRICK_T, WIDE, 3, INDUSTRIAL.brick, INDUSTRIAL.mortar, INDUSTRIAL.edge)
			"precast":
				_precast(length, mid, rot)
			"aluminium":
				for z in [-HALF_W, HALF_W]:
					_aluminium(length, mid + Vector3(0, 0, z), rot)
			"box_steel":
				for z in [-HALF_W, HALF_W]:
					_box(Vector3(length, BEAM_H, BEAM_W), Transform3D(rot, mid + Vector3(0, 0, z)), BOX_STEEL)
			"creosote":
				for z in [-HALF_W, HALF_W]:
					_timber(length, mid + Vector3(0, 0, z), rot, INDUSTRIAL.tar, INDUSTRIAL.tar_edge)
			"wrought":
				for z in [-HALF_W, HALF_W]:
					_wrought(length, mid + Vector3(0, 0, z), rot)
			"bamboo":
				for z in [-HALF_W, HALF_W]:
					_bamboo(length, mid + Vector3(0, 0, z), rot)
			"logs":
				for z in [-HALF_W, HALF_W]:
					_log(length, mid + Vector3(0, 0, z), rot)
			"stay":
				_cord(a, b, mid, dir, 0.009, STAY, "8A9096", false)
			"rope":
				_cord(a, b, mid, dir, 0.011, ROPE, KNOT, true)
			"eyebar":
				_eyebar(length, mid, rot)
			"concrete":
				# Stop short of the deck so the corner doesn't poke through it.
				var a2 := a + dir * (0.06 if is_deck_joint.has(piece[0]) else 0.0)
				var b2 := b - dir * (0.06 if is_deck_joint.has(piece[1]) else 0.0)
				_concrete(a2.distance_to(b2), (a2 + b2) / 2.0, rot)
		var role: String = chord if kind == "d" else kind
		if role != "" and not role in PULLS:
			links[piece[0]].append([Vector2(dir.x, dir.y), role])
			links[piece[1]].append([-Vector2(dir.x, dir.y), role])
	for i in n.size():
		if links[i].is_empty():
			continue
		_joint(m._p(n[i], 0.0), links[i], is_deck_joint.has(i))


# ---------------------------------------------------------------- decks

## One deck piece. Returns the material of the chord under it, if any, so
## the joints at its ends get plates to match.
func _deck(length: float, mid: Vector3, rot: Basis) -> String:
	var top := DECK_T / 2.0
	match deck:
		"timber":
			# Planks across on two timber chords, with two running boards
			# along the wheel tracks.
			var count := int(length / 0.05)
			for k in count:
				var x := -length / 2.0 + (k + 0.5) * length / count
				var shade: String = ["B98A55", "AD7E4B", "C29560"][(k * 7 + int(mid.x * 31.0)) % 3]
				_box(Vector3(length / count - 0.006, DECK_T * 0.6, 2.0 * HALF_W + 0.03), Transform3D(rot, mid + rot * Vector3(x, top - DECK_T * 0.3, 0)), shade)
			for z in [-0.08, 0.08]:
				_box(Vector3(length - 0.004, 0.006, 0.07), Transform3D(rot, mid + rot * Vector3(0, top + 0.003, 0) + Vector3(0, 0, z)), "9C7346", false)
			for z in [-HALF_W, HALF_W]:
				_timber(length, mid + Vector3(0, -0.024, z), rot)
			return "timber"
		"brick":
			# A road between brick parapet walls with stone coping.
			_brick(length, mid + rot * Vector3(0, top - 0.025, 0), rot, 0.05, WIDE, 2)
			_box(Vector3(length, 0.004, WIDE - 0.08), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				var wall := mid + rot * Vector3(0, top + 0.035, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.02))
				_brick(length, wall, rot, 0.07, 0.04, 3)
				_box(Vector3(length, 0.014, 0.05), Transform3D(rot, wall + rot * Vector3(0, 0.042, 0)), "D2C29E")
			return ""
		"scrap_wood":
			# Odd planks across, some missing, on scrap-wood chords.
			var x := -length / 2.0
			while x < length / 2.0 - 0.01:
				var w := minf(rng.randf_range(0.035, 0.06), length / 2.0 - x)
				if rng.randf() > 0.1:
					var tw := Basis(Vector3.UP, rng.randf_range(-0.06, 0.06))
					_box(Vector3(w - 0.006, DECK_T * 0.55, 2.0 * HALF_W + rng.randf_range(0.0, 0.06)), Transform3D(rot * tw, mid + rot * Vector3(x + w / 2.0, top - DECK_T * 0.28, rng.randf_range(-0.015, 0.015))), WEATHERED[rng.randi() % WEATHERED.size()])
				x += w
			for z in [-HALF_W, HALF_W]:
				_scrap_planks(length, mid + Vector3(0, -0.024, z), rot)
			return "scrap_wood"
		"scrap_steel":
			# A patchwork of steel plates, each a different rust, on scrap chords.
			var count := rng.randi_range(2, 3)
			for k in count:
				var x0 := -length / 2.0 + length * k / count
				var pl := length / count + 0.02
				_box(Vector3(pl, 0.012, 2.0 * HALF_W - 0.03 + rng.randf_range(-0.02, 0.02)), Transform3D(rot, mid + rot * Vector3(x0 + pl / 2.0 - 0.01, top - 0.006 + k * 0.002, rng.randf_range(-0.01, 0.01))), (RUST[rng.randi() % RUST.size()] if rng.randf() < 0.3 else SCRAP_GREY[rng.randi() % SCRAP_GREY.size()]))
			for z in [-HALF_W, HALF_W]:
				_scrap_beam(length, mid + Vector3(0, -0.036, z), rot)
			return "scrap_steel"
		"old_concrete":
			# An old cast slab: faded asphalt with patches, chipped kerbs, and
			# what is left of the railing.
			_old_concrete(length, mid + rot * Vector3(0, top - 0.03, 0), rot, 0.06)
			_box(Vector3(length, 0.004, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "5E5A56", false)
			for k in rng.randi_range(1, 2):
				_box(Vector3(rng.randf_range(0.04, 0.09), 0.003, rng.randf_range(0.05, 0.12)), Transform3D(rot, mid + rot * Vector3(rng.randf_range(-length, length) * 0.4, top + 0.0045, rng.randf_range(-0.08, 0.08))), "403C3A", false)
			for z in [-1.0, 1.0]:
				var edge := Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_box(Vector3(length - rng.randf_range(0.0, 0.03), 0.022 - rng.randf_range(0.0, 0.006), 0.05), Transform3D(rot, mid + rot * Vector3(0, top + 0.011, 0) + edge), "B8B2A4")
				var posts := int(length / 0.1)
				for k in posts:
					if rng.randf() < 0.35:
						continue
					var x := -length / 2.0 + (k + 0.5) * length / posts
					var lean := Basis(Vector3.RIGHT, z * rng.randf_range(-0.05, 0.35))
					_box(Vector3(0.012, 0.075, 0.012), Transform3D(rot * lean, mid + rot * Vector3(x, top + 0.06, 0) + edge), "6E4A36")
			return ""
		"carbon":
			# Light grey deck panels on carbon chords.
			_box(Vector3(length - 0.012, 0.014, 2.0 * HALF_W - 0.03), Transform3D(rot, mid + rot * Vector3(0, top - 0.007, 0)), "A7ACB4")
			_box(Vector3(length - 0.012, 0.003, 2.0 * HALF_W - 0.12), Transform3D(rot, mid + rot * Vector3(0, top + 0.001, 0)), "8E939B", false)
			for z in [-HALF_W, HALF_W]:
				_carbon(length, mid + Vector3(0, -0.02, z), rot)
			return "carbon"
		"alloy":
			# A white plate deck with orange kerbs, on alloy chords.
			_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.05), Transform3D(rot, mid), "CDD1D8")
			_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.12), Transform3D(rot, mid + rot * Vector3(0, top, 0)), "7C828A", false)
			for z in [-1.0, 1.0]:
				_box(Vector3(length - 0.008, 0.02, 0.026), Transform3D(rot, mid + rot * Vector3(0, top + 0.008, 0) + Vector3(0, 0, z * (HALF_W - 0.045))), ALLOY_STRIPE)
				_alloy(length, mid + Vector3(0, -0.023, z * HALF_W), rot)
			return "alloy"
		"regolith":
			# A printed slab with low printed walls along each side.
			_regolith(length, mid + rot * Vector3(0, top - 0.035, 0), rot, 0.07)
			_box(Vector3(length, 0.004, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "BAB8B0", false)
			for z in [-1.0, 1.0]:
				var edge := Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_box(Vector3(length - 0.006, 0.04, 0.05), Transform3D(rot, mid + rot * Vector3(0, top + 0.02, 0) + edge), REGOLITH[1])
				_box(Vector3(length - 0.01, 0.005, 0.052), Transform3D(rot, mid + rot * Vector3(0, top + 0.02, 0) + edge), "84827C", false)
			return ""
		"lolly":
			# Lolly sticks laid across, on lolly stick chords.
			var x := -length / 2.0 + 0.025
			var k := 0
			while x < length / 2.0:
				var at := mid + rot * Vector3(x, top - 0.006, 0)
				var col: String = LOLLY[k % LOLLY.size()]
				_box(Vector3(0.044, 0.01, 2.0 * HALF_W), Transform3D(rot, at), col)
				for z in [-1.0, 1.0]:
					m._cyl(0.022, 0.01, Transform3D(rot, at + Vector3(0, 0, z * HALF_W)), col, 10)
				x += 0.05
				k += 1
			for z in [-HALF_W, HALF_W]:
				_lolly(length, mid + Vector3(0, -0.026, z), rot)
			return "lolly"
		"plastic":
			# A pale plastic plate with a row of holes along each edge, on
			# plastic beams.
			_box(Vector3(length - 0.006, 0.016, 2.0 * HALF_W - 0.02), Transform3D(rot, mid + rot * Vector3(0, top - 0.008, 0)), "E8E4DA")
			var holes := int(length / 0.07)
			for k in holes:
				for z in [-1.0, 1.0]:
					m._cyl(0.012, 0.004, Transform3D(rot, mid + rot * Vector3(-length / 2.0 + (k + 0.5) * length / holes, top + 0.001, 0) + Vector3(0, 0, z * (HALF_W - 0.04))), "C9C4B8", 8)
			for z in [-HALF_W, HALF_W]:
				_plastic(length, mid + Vector3(0, -0.037, z), rot, "3E8ED0")
			return "plastic"
		"jungle_rail":
			# The hill railway: steel rails on rough sleepers, on log chords.
			var n := maxi(1, roundi(length / 0.084))
			for k in n:
				var x := -length / 2.0 + (k + 0.5) * length / n
				_box(Vector3(0.042, 0.02, 2.0 * HALF_W + 0.05), Transform3D(rot, mid + rot * Vector3(x, top - 0.024, 0)), ["8A6844", "7C5C3A", "96744C"][(k * 5 + int(mid.x * 31.0)) % 3])
			for z in [-0.135, 0.135]:
				_box(Vector3(length + 0.002, 0.014, 0.02), Transform3D(rot, mid + rot * Vector3(0, top - 0.007, 0) + Vector3(0, 0, z)), "8E969C")
			for z in [-HALF_W, HALF_W]:
				_log(length, mid + Vector3(0, -0.058, z), rot)
			return "logs"
		"toy_rail":
			# A toy railway: two rails on wooden sleepers, open between them, on
			# plastic beams.
			var n := maxi(1, roundi(length / 0.072))
			for k in n:
				var x := -length / 2.0 + (k + 0.5) * length / n
				_box(Vector3(0.036, 0.018, 2.0 * HALF_W + 0.05), Transform3D(rot, mid + rot * Vector3(x, top - 0.022, 0)), ["D6A66C", "CB9A60", "DDB07A"][(k * 5 + int(mid.x * 31.0)) % 3])
			for z in [-0.135, 0.135]:
				_box(Vector3(length + 0.002, 0.014, 0.022), Transform3D(rot, mid + rot * Vector3(0, top - 0.007, 0) + Vector3(0, 0, z)), "8C96A3")
			for z in [-HALF_W, HALF_W]:
				_plastic(length, mid + Vector3(0, -0.05, z), rot, "3E8ED0")
			return "plastic"
		"blocks":
			# A wooden ruler laid across a row of toy blocks.
			_blocks(length, mid + rot * Vector3(0, top - 0.045, 0), rot, 0.075)
			_box(Vector3(length + 0.002, 0.01, WIDE - 0.06), Transform3D(rot, mid + rot * Vector3(0, top + 0.0, 0)), "F2D16B")
			var tick := -length / 2.0 + 0.025
			var t := 0
			while tick < length / 2.0:
				var tl := 0.07 if t % 2 == 0 else 0.04
				_box(Vector3(0.005, 0.002, tl), Transform3D(rot, mid + rot * Vector3(tick, top + 0.005, 0) + Vector3(0, 0, WIDE / 2.0 - 0.03 - tl / 2.0)), "5A4A2A", false)
				tick += 0.05
				t += 1
			return ""
		"balsa":
			# A thin balsa sheet on balsa chords.
			_box(Vector3(length - 0.006, 0.012, 2.0 * HALF_W - 0.02), Transform3D(rot, mid + rot * Vector3(0, top - 0.006, 0)), "E2CC92")
			for z in [-HALF_W, HALF_W]:
				_box(Vector3(length, 0.034, 0.034), Transform3D(rot, mid + Vector3(0, -0.026, z)), BALSA)
			return "balsa"
		"copper":
			# A grey card deck on copper pipe chords.
			_box(Vector3(length - 0.006, 0.012, 2.0 * HALF_W - 0.02), Transform3D(rot, mid + rot * Vector3(0, top - 0.006, 0)), "B9BDB8")
			for z in [-HALF_W, HALF_W]:
				m._cyl(0.03, length, Transform3D(rot * Basis(Vector3.BACK, -PI / 2.0), mid + Vector3(0, -0.03, z)), COPPER, 10)
			return "copper"
		"plaster":
			# A cast plaster slab with low plaster kerbs.
			_plaster(length, mid + rot * Vector3(0, top - 0.03, 0), rot, 0.06)
			for z in [-1.0, 1.0]:
				_box(Vector3(length - 0.004, 0.026, 0.045), Transform3D(rot, mid + rot * Vector3(0, top + 0.013, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.025))), PLASTER[1])
			return ""
		"stone":
			# A road between low stone walls with flat coping stones.
			_stone(length, mid + rot * Vector3(0, top - 0.03, 0), rot, 0.06)
			_box(Vector3(length, 0.004, WIDE - 0.08), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "8A8274", false)
			for z in [-1.0, 1.0]:
				var wall := mid + rot * Vector3(0, top + 0.03, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_stone(length, wall, rot, 0.06, 0.05)
				_box(Vector3(length, 0.014, 0.062), Transform3D(rot, wall + rot * Vector3(0, 0.037, 0)), "D6C49A")
			return ""
		"dry_stone":
			# A packed earth path on rough stone, with a low kerb of stones.
			_dry_stone(length, mid + rot * Vector3(0, top - 0.035, 0), rot, 0.07)
			_box(Vector3(length, 0.006, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "8A6E4E", false)
			for z in [-1.0, 1.0]:
				_dry_stone(length, mid + rot * Vector3(0, top + 0.02, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.03)), rot, 0.04, 0.06, 1)
			return ""
		"soot_brick":
			# Cobbled setts between sooty brick parapets with dark coping.
			_brick(length, mid + rot * Vector3(0, top - 0.025, 0), rot, 0.05, WIDE, 2, INDUSTRIAL.brick, INDUSTRIAL.mortar, INDUSTRIAL.edge)
			_box(Vector3(length, 0.004, WIDE - 0.08), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "6E665C", false)
			for z in [-1.0, 1.0]:
				var wall := mid + rot * Vector3(0, top + 0.035, 0) + Vector3(0, 0, z * (WIDE / 2.0 - 0.02))
				_brick(length, wall, rot, 0.07, 0.04, 3, INDUSTRIAL.brick, INDUSTRIAL.mortar)
				_box(Vector3(length, 0.014, 0.05), Transform3D(rot, wall + rot * Vector3(0, 0.042, 0)), INDUSTRIAL.edge)
			return ""
		"precast":
			# A precast deck with asphalt, kerbs and a slim steel railing.
			_precast(length, mid + rot * Vector3(0, top - 0.03, 0), rot, 0.06)
			_box(Vector3(length, 0.004, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "4E5256", false)
			for z in [-1.0, 1.0]:
				var edge := Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_box(Vector3(length, 0.022, 0.05), Transform3D(rot, mid + rot * Vector3(0, top + 0.011, 0) + edge), PRECAST[0])
				_box(Vector3(length, 0.008, 0.008), Transform3D(rot, mid + rot * Vector3(0, top + 0.095, 0) + edge), "8A9096")
				var posts := int(length / 0.08)
				for k in posts:
					_box(Vector3(0.008, 0.075, 0.008), Transform3D(rot, mid + rot * Vector3(-length / 2.0 + (k + 0.5) * length / posts, top + 0.058, 0) + edge), "8A9096")
			return ""
		"aluminium":
			# Ribbed aluminium planks on aluminium chords.
			_box(Vector3(length - 0.008, 0.014, 2.0 * HALF_W - 0.03), Transform3D(rot, mid + rot * Vector3(0, top - 0.007, 0)), "BEC4CA")
			for z in [-0.09, 0.0, 0.09]:
				_box(Vector3(length - 0.01, 0.003, 0.008), Transform3D(rot, mid + rot * Vector3(0, top + 0.001, z)), "A3AAB2", false)
			for z in [-HALF_W, HALF_W]:
				_aluminium(length, mid + Vector3(0, -0.02, z), rot)
			return "aluminium"
		"box_steel":
			# A concrete deck with asphalt and white edge lines, on box girders.
			_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.04), Transform3D(rot, mid), "C4C6C2")
			_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.1), Transform3D(rot, mid + rot * Vector3(0, top, 0)), "4E5256", false)
			for z in [-1.0, 1.0]:
				_box(Vector3(length - 0.01, 0.002, 0.008), Transform3D(rot, mid + rot * Vector3(0, top + 0.003, z * 0.12)), "F2F2EC", false)
				_box(Vector3(length - 0.008, BEAM_H, BEAM_W), Transform3D(rot, mid + Vector3(0, -0.022, z * HALF_W)), BOX_STEEL)
			return "box_steel"
		"creosote":
			# A railway: tarred sleepers across, two rails along them.
			var x := -length / 2.0 + 0.02
			while x < length / 2.0:
				_box(Vector3(0.03, 0.016, 2.0 * HALF_W + 0.02), Transform3D(rot, mid + rot * Vector3(x, top - 0.008, 0)), "3A2E26")
				x += 0.05
			for z in [-0.08, 0.08]:
				_box(Vector3(length, 0.014, 0.012), Transform3D(rot, mid + rot * Vector3(0, top + 0.007, z)), "6E7074")
			for z in [-HALF_W, HALF_W]:
				_timber(length, mid + Vector3(0, -0.024, z), rot, INDUSTRIAL.tar, INDUSTRIAL.tar_edge)
			return "creosote"
		"wrought":
			# Granite setts on iron deck plates, on wrought iron girders.
			_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.04), Transform3D(rot, mid), "6E665C")
			_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.1), Transform3D(rot, mid + rot * Vector3(0, top, 0)), "7E766A", false)
			# The setts' rows across it, some of them paler.
			var rows := maxi(1, roundi(length / 0.056))
			var sett := length / rows
			for k in rows:
				_box(Vector3(sett - 0.011, 0.003, 2.0 * HALF_W - 0.1), Transform3D(rot, mid + rot * Vector3(-length / 2.0 + (k + 0.5) * sett, top + 0.003, 0)),
					["8E877B", "979083", "858074"][(k * 7 + k / 3) % 3], false)
			for z in [-1.0, 1.0]:
				_wrought(length, mid + Vector3(0, -0.02, z * HALF_W), rot)
			return "wrought"
		"bamboo":
			# Bamboo slats across on bamboo poles.
			var x := -length / 2.0 + 0.018
			var k := 0
			while x < length / 2.0:
				m._cyl(0.014, 2.0 * HALF_W, Transform3D(rot * Basis(Vector3.RIGHT, PI / 2.0), mid + rot * Vector3(x, top - 0.012, 0)), BAMBOO if k % 2 == 0 else "BCAA5C", 6)
				x += 0.034
				k += 1
			for z in [-HALF_W, HALF_W]:
				_bamboo(length, mid + Vector3(0, -0.035, z), rot)
			return "bamboo"
		"logs":
			# Split planks across on hardwood log chords.
			var x := -length / 2.0 + 0.025
			var k := 0
			while x < length / 2.0:
				_box(Vector3(0.046, 0.016, 2.0 * HALF_W), Transform3D(rot, mid + rot * Vector3(x, top - 0.008, 0)), "86623F" if k % 2 == 0 else "94704A")
				x += 0.05
				k += 1
			for z in [-HALF_W, HALF_W]:
				_log(length, mid + Vector3(0, -0.045, z), rot)
				# A runner the planks are pinned to.
				_box(Vector3(length, 0.018, 0.06), Transform3D(rot, mid + rot * Vector3(0, top - 0.025, 0) + Vector3(0, 0, z)), "4F3826", false)
			return "logs"
		"concrete":
			# A cast slab with kerbs and a steel railing each side.
			_box(Vector3(length, 0.055, WIDE), Transform3D(rot, mid + rot * Vector3(0, top - 0.0275, 0)), CONCRETE)
			_box(Vector3(length, 0.004, WIDE - 0.1), Transform3D(rot, mid + rot * Vector3(0, top + 0.002, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				var edge := Vector3(0, 0, z * (WIDE / 2.0 - 0.025))
				_box(Vector3(length, 0.025, 0.05), Transform3D(rot, mid + rot * Vector3(0, top + 0.0125, 0) + edge), "CDD0CE")
				_box(Vector3(length, 0.01, 0.01), Transform3D(rot, mid + rot * Vector3(0, top + 0.1, 0) + edge), "8A9096")
				var posts := int(length / 0.1)
				for k in posts:
					var x := -length / 2.0 + (k + 0.5) * length / posts
					_box(Vector3(0.01, 0.075, 0.01), Transform3D(rot, mid + rot * Vector3(x, top + 0.06, 0) + edge), "8A9096")
			return ""
		_:
			# Concrete slab with kerbs, on two steel chords.
			_box(Vector3(length - 0.008, DECK_T, 2.0 * HALF_W - 0.05), Transform3D(rot, mid), "BDB8AD")
			_box(Vector3(length - 0.008, 0.004, 2.0 * HALF_W - 0.12), Transform3D(rot, mid + rot * Vector3(0, top, 0)), "6E7276", false)
			for z in [-1.0, 1.0]:
				_box(Vector3(length - 0.008, 0.022, 0.03), Transform3D(rot, mid + rot * Vector3(0, top + 0.009, 0) + Vector3(0, 0, z * (HALF_W - 0.045))), "D9D4C8")
				_ibeam(length, mid + Vector3(0, -0.02, z * HALF_W), rot, BEAM_H, paint)
			return "steel"


# ---------------------------------------------------------------- pieces

## An I-beam along local x: two flanges and a web, the web in the truss plane.
func _ibeam(length: float, mid: Vector3, rot: Basis, h: float, key: String) -> void:
	for y in [-1.0, 1.0]:
		_box(Vector3(length, FLANGE_T, BEAM_W), Transform3D(rot, mid + rot * Vector3(0, y * (h - FLANGE_T) / 2.0, 0)), key)
	_box(Vector3(length, h - 2.0 * FLANGE_T, WEB_T), Transform3D(rot, mid), Color(key).darkened(0.12).to_html(false))


## A timber member: two sawn boards side by side with a thin gap between.
func _timber(length: float, mid: Vector3, rot: Basis, a := "8F6136", b := "9E6C3D") -> void:
	_box(Vector3(length, LIGHT_D, 0.02), Transform3D(rot, mid + Vector3(0, 0, -0.012)), a)
	_box(Vector3(length, LIGHT_D, 0.02), Transform3D(rot, mid + Vector3(0, 0, 0.012)), b)


func _cable(a: Vector3, b: Vector3, mid: Vector3, dir: Vector3) -> void:
	var srot := Basis(Vector3.BACK, atan2(dir.y, dir.x) - PI / 2.0)
	var length := a.distance_to(b)
	for z in [-HALF_W, HALF_W]:
		m._cyl(0.008, length, Transform3D(srot, mid + Vector3(0, 0, z)), "2E3338", 6)
		for end in [a, b]:
			var inward: Vector3 = (mid - end).normalized() * 0.03
			m._cyl(0.014, 0.05, Transform3D(srot, end + inward + Vector3(0, 0, z)), "4A4F55", 6)


## A scrap steel member: a box beam welded from two or three offcuts, each a
## different rust or faded paint, a little out of line, with weld bands.
func _scrap_beam(length: float, mid: Vector3, rot: Basis) -> void:
	var segs := maxi(1, roundi(length / 0.17))
	var seg := length / segs
	for k in segs:
		var x := -length / 2.0 + (k + 0.5) * seg
		var off := Vector3(0, rng.randf_range(-0.004, 0.004), rng.randf_range(-0.003, 0.003))
		_box(Vector3(seg, BEAM_H, BEAM_W), Transform3D(rot, mid + rot * (Vector3(x, 0, 0) + off)), SCRAP_GREY[rng.randi() % SCRAP_GREY.size()])
		if rng.randf() < 0.35:
			# A rust patch on each face.
			var px := rng.randf_range(-seg, seg) * 0.3
			for z in [-1.0, 1.0]:
				_box(Vector3(seg * rng.randf_range(0.3, 0.55), 0.042, 0.003), Transform3D(rot, mid + rot * (Vector3(x + px, rng.randf_range(-0.01, 0.01), 0) + off) + Vector3(0, 0, z * (BEAM_W / 2.0 + 0.0015))), RUST[rng.randi() % RUST.size()], false)
		if k > 0:
			_box(Vector3(0.008, BEAM_H + 0.006, BEAM_W + 0.006), Transform3D(rot, mid + rot * Vector3(x - seg / 2.0, 0, 0)), "3A3836")


## A scrap wood member: two weathered planks, each set slightly crooked.
func _scrap_planks(length: float, mid: Vector3, rot: Basis) -> void:
	for z in [-0.012, 0.012]:
		var tw := Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)) * Basis(Vector3.UP, rng.randf_range(-0.02, 0.02))
		_box(Vector3(length + rng.randf_range(-0.01, 0.03), LIGHT_D, 0.02), Transform3D(rot * tw, mid + Vector3(0, 0, z) + rot * Vector3(rng.randf_range(-0.01, 0.01), rng.randf_range(-0.004, 0.004), 0)), WEATHERED[rng.randi() % WEATHERED.size()])


## Heavy chain: links alternately flat and on edge, dark and rusty.
func _chain(length: float, mid: Vector3, rot: Basis) -> void:
	var link := 0.05
	var count := maxi(2, int(length / link))
	var step := length / count
	for z in [-HALF_W, HALF_W]:
		for k in count:
			var x := -length / 2.0 + (k + 0.5) * step
			var size := Vector3(step * 1.25, 0.024, 0.009) if k % 2 == 0 else Vector3(step * 1.25, 0.009, 0.024)
			_box(size, Transform3D(rot, mid + rot * Vector3(x, 0, 0) + Vector3(0, 0, z)), "4A3B30" if k % 2 == 0 else "6E5240")


## One link of a limp cable, chain or string (world/limp.gd), along x from the
## origin, on both trusses; and what stays at the joint it hangs from.
const LIMP_LINK := {"eyebar": 0.15, "cable": 0.06, "yarn": 0.06, "rope": 0.06}


func limp_link(kind: String) -> void:
	var l: float = LIMP_LINK[kind]
	var mid := Vector3(l / 2.0, 0, 0)
	if kind == "eyebar":
		_eyebar(l, mid, Basis())
		return
	for z in [-HALF_W, HALF_W]:
		# A little long, so that no gap opens at a bend.
		m._cyl({yarn = 0.009, rope = 0.011}.get(kind, 0.008), l * 1.12, Transform3D(Basis(Vector3.BACK, -PI / 2.0), mid + Vector3(0, 0, z)), {yarn = YARN, rope = ROPE}.get(kind, "2E3338"), 6)


func limp_end(kind: String) -> void:
	for z in [-HALF_W, HALF_W]:
		if kind == "yarn":
			m._ball(Vector3.ONE * 0.032, Vector3(0.03, 0, z), "7E44BF")
		elif kind == "rope":
			m._ball(Vector3.ONE * 0.034, Vector3(0.035, 0, z), KNOT)
		elif kind == "cable":
			m._cyl(0.014, 0.05, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.03, 0, z)), "4A4F55", 6)


## Aged concrete across the full width: cast in short sections, each a
## slightly different stained grey and a little out of line, with dark cracks
## between them, rust running down the sides and rebar showing where a corner
## broke off.
func _old_concrete(length: float, mid: Vector3, rot: Basis, thick := CONCRETE_T) -> void:
	var segs := maxi(1, roundi(length / 0.12))
	var seg := length / segs
	for k in segs:
		var x := -length / 2.0 + (k + 0.5) * seg
		var off := Vector3(0, rng.randf_range(-0.003, 0.003), 0)
		var at := mid + rot * (Vector3(x, 0, 0) + off)
		_box(Vector3(seg - 0.006, thick, WIDE), Transform3D(rot, at), OLD_CONCRETE[rng.randi() % OLD_CONCRETE.size()])
		for z in [-1.0, 1.0]:
			var face := Vector3(0, 0, z * (WIDE / 2.0 + 0.002))
			# A dark water stain under the top edge.
			_box(Vector3(seg - 0.01, thick * 0.35, 0.003), Transform3D(rot, at + rot * Vector3(0, -thick * 0.2, 0) + face), "8C8578", false)
			if rng.randf() < 0.45:
				_box(Vector3(0.012, thick * 0.8, 0.003), Transform3D(rot, at + rot * Vector3(rng.randf_range(-seg, seg) * 0.35, -thick * 0.1, 0) + face * 1.002), "8A5A3A", false)
		if rng.randf() < 0.3:
			# A broken corner with two rusty bars sticking out.
			var zc := (WIDE / 2.0 - 0.03) * (-1.0 if rng.randf() < 0.5 else 1.0)
			_box(Vector3(0.05, thick * 0.5, 0.065), Transform3D(rot, at + rot * Vector3(seg * 0.3, thick * 0.3, 0) + Vector3(0, 0, zc)), "8E887C")
			for dz in [-0.012, 0.012]:
				_box(Vector3(0.07, 0.006, 0.006), Transform3D(rot * Basis(Vector3.BACK, 0.25), at + rot * Vector3(seg * 0.3, thick * 0.4, 0) + Vector3(0, 0, zc + dz)), "6E3A22", false)


## Carbon fibre: a thin dark round tube with a pale alloy sleeve at each end.
func _carbon(length: float, mid: Vector3, rot: Basis) -> void:
	var along := rot * Basis(Vector3.BACK, -PI / 2.0)
	m._cyl(0.017, length, Transform3D(along, mid), CARBON, 8)
	for e in [-1.0, 1.0]:
		m._cyl(0.023, 0.05, Transform3D(along, mid + rot * Vector3(e * (length / 2.0 - 0.045), 0, 0)), CARBON_LUG, 8)


## An alloy girder: a white box beam with an orange stripe along each face.
func _alloy(length: float, mid: Vector3, rot: Basis) -> void:
	_box(Vector3(length, BEAM_H, BEAM_W), Transform3D(rot, mid), ALLOY)
	for z in [-1.0, 1.0]:
		_box(Vector3(length - 0.03, 0.016, 0.003), Transform3D(rot, mid + Vector3(0, 0, z * (BEAM_W / 2.0 + 0.0015))), ALLOY_STRIPE, false)


## A tether: a flat orange strap, broad face to the camera, with a grey
## buckle at each end.
func _tether(a: Vector3, b: Vector3, mid: Vector3, dir: Vector3) -> void:
	var rot := Basis(Vector3.BACK, atan2(dir.y, dir.x))
	var length := a.distance_to(b)
	for z in [-HALF_W, HALF_W]:
		_box(Vector3(length, 0.022, 0.005), Transform3D(rot, mid + Vector3(0, 0, z)), TETHER, false)
		for end in [a, b]:
			var inward: Vector3 = (mid - end).normalized() * 0.035
			_box(Vector3(0.045, 0.032, 0.014), Transform3D(rot, end + inward + Vector3(0, 0, z)), "5A6068")


## Printed regolith across the full width: grey blocks printed from moon dust,
## with the print lines showing on their faces.
func _regolith(length: float, mid: Vector3, rot: Basis, thick := BRICK_T) -> void:
	var segs := maxi(1, roundi(length / 0.13))
	var seg := length / segs
	for k in segs:
		var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * seg, 0, 0)
		_box(Vector3(seg - 0.008, thick, WIDE), Transform3D(rot, at), REGOLITH[k % REGOLITH.size()])
		for z in [-1.0, 1.0]:
			for y in [-0.3, 0.0, 0.3]:
				_box(Vector3(seg - 0.014, 0.005, 0.003), Transform3D(rot, at + rot * Vector3(0, y * thick, 0) + Vector3(0, 0, z * (WIDE / 2.0 + 0.001))), "7E7C76", false)


## Lolly sticks: a member is two or three sticks overlapped end to end,
## alternately in front and behind, each with round ends.
func _lolly(length: float, mid: Vector3, rot: Basis) -> void:
	var n := maxi(1, ceili(length / 0.26))
	var step := length / n
	for k in n:
		var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * step, 0, 0) + Vector3(0, 0, 0.007 if k % 2 == 0 else -0.007)
		_stick(step + 0.06, at, rot, LOLLY[k % LOLLY.size()])


func _stick(l: float, at: Vector3, rot: Basis, col: String, w := LIGHT_D, t := 0.012) -> void:
	at.z += signf(at.z) * layer_z
	_box(Vector3(l - w, w, t), Transform3D(rot, at), col)
	var across := rot * Basis(Vector3.RIGHT, PI / 2.0)
	for e in [-1.0, 1.0]:
		m._cyl(w / 2.0, t, Transform3D(across, at + rot * Vector3(e * (l - w) / 2.0, 0, 0)), col, 10)


## A plastic construction beam: one bright colour, with a row of holes.
func _plastic(length: float, mid: Vector3, rot: Basis, col: String) -> void:
	mid.z += signf(mid.z) * layer_z
	_box(Vector3(length, BEAM_H, 0.04), Transform3D(rot, mid), col)
	var across := rot * Basis(Vector3.RIGHT, PI / 2.0)
	var holes := maxi(1, int(length / 0.08))
	var dark := Color(col).darkened(0.35).to_html(false)
	for k in holes:
		var x := -length / 2.0 + (k + 0.5) * length / holes
		m._cyl(0.016, 0.042, Transform3D(across, mid + rot * Vector3(x, 0, 0)), dark, 8)


## Yarn: a soft purple cord with a knot at each end.
func _yarn(a: Vector3, b: Vector3, mid: Vector3, dir: Vector3) -> void:
	var srot := Basis(Vector3.BACK, atan2(dir.y, dir.x) - PI / 2.0)
	var length := a.distance_to(b)
	for z in [-HALF_W, HALF_W]:
		m._cyl(0.009, length, Transform3D(srot, mid + Vector3(0, 0, z)), YARN, 6)
		for end in [a, b]:
			var inward: Vector3 = (mid - end).normalized() * 0.03
			m._ball(Vector3.ONE * 0.032, end + inward + Vector3(0, 0, z), "7E44BF")


## Toy blocks across the full width: chunky painted wooden blocks, two across.
func _blocks(length: float, mid: Vector3, rot: Basis, thick := 0.1, ribs := false) -> void:
	var segs := maxi(1, roundi(length / 0.14))
	var seg := length / segs
	var across := 2
	var cw := RIB if ribs else WIDE / across
	for k in segs:
		for j in across:
			var z := -WIDE / 2.0 + (j + 0.5) * cw
			if ribs:
				z = HALF_W * (j * 2.0 - 1.0)
			var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * seg, 0, 0) + Vector3(0, 0, z)
			at.z += signf(at.z) * layer_z
			# A random colour, never the same as the block before.
			_toy_n = (_toy_n + rng.randi_range(1, TOY.size() - 1)) % TOY.size()
			_box(Vector3(seg - 0.008, thick, cw - 0.008), Transform3D(rot, at), TOY[_toy_n])


## Cast plaster across the full width: white blocks with thin seams.
func _plaster(length: float, mid: Vector3, rot: Basis, thick := CONCRETE_T) -> void:
	var segs := maxi(1, roundi(length / 0.12))
	var seg := length / segs
	for k in segs:
		var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * seg, 0, 0)
		_box(Vector3(seg - 0.005, thick, WIDE), Transform3D(rot, at), PLASTER[k % PLASTER.size()])


## Dressed stone across the full width: blocks set on end with mortar joints,
## so an arch shows a ring of voussoirs. A few blocks are weathered green.
func _stone(length: float, mid: Vector3, rot: Basis, thick := BRICK_T, wide := WIDE) -> void:
	_box(Vector3(length, thick - 0.006, wide - 0.006), Transform3D(rot, mid), "7E6E52")
	var segs := maxi(1, roundi(length / 0.075))
	var seg := length / segs
	for k in segs:
		var col: String = STONE[rng.randi() % STONE.size()]
		if rng.randf() < 0.08:
			col = "8E9466"
		var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * seg, 0, 0)
		_box(Vector3(seg - 0.007, thick, wide), Transform3D(rot, at), col)


## Dry stone across the full width: rough stones of different sizes stacked
## without mortar, each a little out of line.
func _dry_stone(length: float, mid: Vector3, rot: Basis, thick := BRICK_T, wide := WIDE, courses := 2) -> void:
	var ch := thick / courses
	# Dark inside, so the gaps between the stones show and each piece keeps its
	# own straight edges where several meet.
	_box(Vector3(length, thick - 0.012, wide - 0.02), Transform3D(rot, mid), "5B5447")
	for c in courses:
		var x := -length / 2.0
		if c % 2 == 1:
			x -= 0.03
		while x < length / 2.0 - 0.01:
			var x0 := maxf(x, -length / 2.0)
			x += rng.randf_range(0.055, 0.09)
			if x > length / 2.0 - 0.025:
				x = length / 2.0
			var w := x - x0
			var tilt := Basis(Vector3.BACK, rng.randf_range(-0.025, 0.025)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))
			var at := mid + rot * Vector3(x0 + w / 2.0, -thick / 2.0 + (c + 0.5) * ch, 0)
			_box(Vector3(w - 0.008, ch - 0.007 * rng.randf_range(0.6, 1.4), wide - rng.randf_range(0.0, 0.014)), Transform3D(rot * tilt, at), DRY_STONE[rng.randi() % DRY_STONE.size()])


## Precast concrete across the full width: clean pale segments with crisp
## dark joints between them.
func _precast(length: float, mid: Vector3, rot: Basis, thick := CONCRETE_T) -> void:
	var segs := maxi(1, roundi(length / 0.15))
	var seg := length / segs
	for k in segs:
		var at := mid + rot * Vector3(-length / 2.0 + (k + 0.5) * seg, 0, 0)
		_box(Vector3(seg - 0.006, thick, WIDE), Transform3D(rot, at), PRECAST[k % PRECAST.size()])


## Aluminium: a pale square tube with a groove along each face.
func _aluminium(length: float, mid: Vector3, rot: Basis) -> void:
	_box(Vector3(length, 0.034, 0.034), Transform3D(rot, mid), ALUMINIUM)
	for z in [-1.0, 1.0]:
		_box(Vector3(length - 0.01, 0.006, 0.002), Transform3D(rot, mid + Vector3(0, 0, z * 0.0175)), "A3AAB2", false)


## Wrought iron: a green girder with darker riveted cover plates along it.
func _wrought(length: float, mid: Vector3, rot: Basis) -> void:
	_ibeam(length, mid, rot, BEAM_H, INDUSTRIAL.iron)
	var n := maxi(1, int(length / 0.12))
	for k in n:
		var x := -length / 2.0 + (k + 0.5) * length / n
		_box(Vector3(0.026, BEAM_H + 0.004, BEAM_W + 0.006), Transform3D(rot, mid + rot * Vector3(x, 0, 0)), INDUSTRIAL.iron_dark, false)


## Bamboo: a pale round pole with a darker ring at each node.
func _bamboo(length: float, mid: Vector3, rot: Basis) -> void:
	var along := rot * Basis(Vector3.BACK, -PI / 2.0)
	m._cyl(0.017, length, Transform3D(along, mid), BAMBOO, 8)
	var n := maxi(1, int(length / 0.09))
	for k in n:
		var x := -length / 2.0 + (k + 0.5) * length / n
		m._cyl(0.019, 0.01, Transform3D(along, mid + rot * Vector3(x, 0, 0)), "9C8A48", 8)


## A hardwood log: thick, dark and round, with a rope lashing near each end.
func _log(length: float, mid: Vector3, rot: Basis) -> void:
	var along := rot * Basis(Vector3.BACK, -PI / 2.0)
	m._cyl(BEAM_H / 2.0, length, Transform3D(along, mid), LOG, 8)
	for e in [-1.0, 1.0]:
		m._cyl(BEAM_H / 2.0 + 0.004, 0.022, Transform3D(along, mid + rot * Vector3(e * (length / 2.0 - 0.07), 0, 0)), LASHING, 8)


## A cord between two joints: a white stay cable with sockets, or a rope with
## a knot at each end.
func _cord(a: Vector3, b: Vector3, mid: Vector3, dir: Vector3, r: float, col: String, end_col: String, knots: bool) -> void:
	var srot := Basis(Vector3.BACK, atan2(dir.y, dir.x) - PI / 2.0)
	var length := a.distance_to(b)
	for z in [-HALF_W, HALF_W]:
		m._cyl(r, length, Transform3D(srot, mid + Vector3(0, 0, z)), col, 6)
		for end in [a, b]:
			var inward: Vector3 = (mid - end).normalized() * 0.035
			if knots:
				m._ball(Vector3.ONE * 0.034, end + inward + Vector3(0, 0, z), end_col)
			else:
				m._cyl(r * 1.8, 0.05, Transform3D(srot, end + inward + Vector3(0, 0, z)), end_col, 6)


## Eyebar chain: flat iron bars, broad face to the camera, joined end to end
## through round eyes by pins.
func _eyebar(length: float, mid: Vector3, rot: Basis) -> void:
	var n := maxi(1, ceili(length / 0.2))
	var step := length / n
	var across := rot * Basis(Vector3.RIGHT, PI / 2.0)
	for z in [-HALF_W, HALF_W]:
		for k in n:
			var x := -length / 2.0 + (k + 0.5) * step
			_box(Vector3(step - 0.03, 0.022, 0.007), Transform3D(rot, mid + rot * Vector3(x, 0, 0) + Vector3(0, 0, z)), INDUSTRIAL.bar, false)
		for k in n + 1:
			var x := -length / 2.0 + k * step
			m._cyl(0.021, 0.012, Transform3D(across, mid + rot * Vector3(x, 0, 0) + Vector3(0, 0, z)), INDUSTRIAL.pin, 8)


## A cast concrete member across the full width, with faint board marks
## left by the formwork along its face.
func _concrete(length: float, mid: Vector3, rot: Basis) -> void:
	_box(Vector3(length, CONCRETE_T, WIDE), Transform3D(rot, mid), CONCRETE)
	for z in [-1.0, 1.0]:
		for y in [-0.019, 0.0, 0.019]:
			_box(Vector3(length - 0.01, 0.003, 0.004), Transform3D(rot, mid + rot * Vector3(0, y, 0) + Vector3(0, 0, z * WIDE / 2.0)), CONCRETE_DARK, false)


## A brick member across the full width: a mortar core with two courses of
## bricks on it, the second set half a brick along.
func _brick(length: float, mid: Vector3, rot: Basis, thick := BRICK_T, wide := WIDE, courses := 2,
		shades: Array = ["A9503A", "B45E44", "9C4834", "AE563D"], core := "CDBFA8", edge := "") -> void:
	_box(Vector3(length, thick - 0.004, wide - 0.004), Transform3D(rot, mid), core)
	var brick := 0.06
	var gap := 0.007
	var course_t := (thick - gap * (courses - 1)) / courses
	for course in courses:
		var y := (course - (courses - 1) / 2.0) * (course_t + gap)
		var x := -length / 2.0 - (brick / 2.0 if course % 2 == 1 else 0.0)
		var k := 0
		while x < length / 2.0 - 0.005:
			var x0 := maxf(x, -length / 2.0)
			var x1 := minf(x + brick, length / 2.0)
			if x1 - x0 > 0.01:
				var c := (x0 + x1) / 2.0
				var shade: String = shades[(k * 3 + course + int(absf(mid.x) * 50.0)) % shades.size()]
				if edge != "" and course == 0:
					shade = edge
				_box(Vector3(x1 - x0, course_t, wide), Transform3D(rot, mid + rot * Vector3(c, y, 0)), shade)
			x += brick + gap
			k += 1


# ---------------------------------------------------------------- joints

## over: how high the joint is over a road under it (negative: there is none);
## clear: how high what drives on that road is. Nothing crosses from side to
## side lower than that.
func _joint(c: Vector3, links: Array, on_deck: bool, over := -1.0, clear := 0.0) -> void:
	var kinds := {}
	for l in links:
		kinds[l[1]] = true
	# Brick and concrete joints sit under the deck where they meet it.
	var under := c - Vector3(0, 0.05, 0) if on_deck else c
	if kinds.has("concrete"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.07, WIDE + 0.01), under, over > 0.02 and not on_deck, "B2B5B4")
	if kinds.has("stone"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.02), under, over > 0.02 and not on_deck, "D6C49A")
	if kinds.has("dry_stone"):
		_block(Vector3(0.11, 0.11 if not on_deck else 0.06, WIDE + 0.016), under, over > 0.02 and not on_deck, "BDB39F")
	if kinds.has("soot_brick"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.02), under, over > 0.02 and not on_deck, INDUSTRIAL.edge)
	if kinds.has("plaster"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.01), under, over > 0.02 and not on_deck, "DCD8CE")
	if kinds.has("precast"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.01), under, over > 0.02 and not on_deck, "C4C7C5")
	if kinds.has("regolith"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.01), under, over > 0.02 and not on_deck, "8E8C86")
	if kinds.has("old_concrete"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.01), under, over > 0.02 and not on_deck, "9A9488")
	if kinds.has("brick"):
		_block(Vector3(0.1, 0.1 if not on_deck else 0.06, WIDE + 0.02), under, over > 0.02 and not on_deck, "D2C29E")
	for kind in TRUSS:
		if not kinds.has(kind) or (kind == "bamboo" and kinds.has("logs")):
			continue
		var dirs := []
		for l in links:
			if l[1] in TRUSS:
				dirs.append(l[0])
		_plates(c, dirs, on_deck, kind)
		# Bracing across the bridge: a floor beam under the deck, or a strut
		# along the top.
		var key: String = {"steel": paint, "timber": "8F6136", "scrap_steel": "5E6468", "scrap_wood": "6E4E30",
			"carbon": CARBON, "alloy": ALLOY, "lolly": LOLLY[0], "plastic": "F2B92E",
			"aluminium": ALUMINIUM, "box_steel": BOX_STEEL, "creosote": INDUSTRIAL.tar_joint, "wrought": INDUSTRIAL.iron,
			"bamboo": BAMBOO, "logs": LOG, "balsa": BALSA, "copper": COPPER}[kind]
		if on_deck:
			_box(Vector3(0.032, 0.04, 2.0 * HALF_W), Transform3D(Basis(), c + Vector3(0, -0.04, 0)), key)
		elif over < 0.0 or over > clear:
			_box(Vector3(0.028, 0.034, 2.0 * HALF_W), Transform3D(Basis(), c), key)
		break


## A joint's block of masonry, right across or one on each rib.
func _block(size: Vector3, c: Vector3, ribs: bool, key: String) -> void:
	if not ribs:
		_box(size, Transform3D(Basis(), c), key)
		return
	for zs in [-HALF_W, HALF_W]:
		_box(Vector3(size.x, size.y, RIB + 0.01), Transform3D(Basis(), c + Vector3(0, 0, zs)), key)


## Plates on both faces of each truss: gussets on steel, smaller black
## strap plates on timber. No bolts: they are too small to see in a strip.
func _plates(c: Vector3, dirs: Array, on_deck: bool, kind: String) -> void:
	if kind == "lolly":
		return    # lolly sticks are just glued where they overlap
	if kind in ["bamboo", "logs"]:
		# A rope lashing wrapped round the joint, on both trusses.
		var r := 0.028 if kind == "bamboo" else 0.046
		if on_deck:
			# Round the deck's logs, which hang under the road.
			c.y -= 0.045
			r = 0.048
		for zs in [-1.0, 1.0]:
			m._cyl(r, 0.086 if on_deck or kind == "logs" else 0.06, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c + Vector3(0, 0, zs * HALF_W)), LASHING, 8)
		return
	if kind == "balsa":
		# A steel pin through each joint, its head showing on both faces.
		for zs in [-1.0, 1.0]:
			m._cyl(0.016, 0.07, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c + Vector3(0, 0, zs * HALF_W)), "3A4046", 10)
		return
	if kind == "copper":
		# A darker soldered fitting where the pipes meet.
		for zs in [-1.0, 1.0]:
			m._cyl(0.042, 0.075, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c + Vector3(0, 0, zs * HALF_W)), "8A4A2C", 12)
		return
	if kind == "box_steel":
		# Welded: a node block in the girder colour, no plates.
		for zs in [-1.0, 1.0]:
			_box(Vector3(0.094, 0.094, BEAM_W + 0.006), Transform3D(Basis(), c + Vector3(0, 0, zs * HALF_W)), Color(BOX_STEEL).darkened(0.08).to_html(false))
		return
	if kind == "plastic":
		# A round white hub through each joint, on both trusses.
		for zs in [-1.0, 1.0]:
			m._cyl(0.038, 0.066, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c + Vector3(0, 0, zs * HALF_W)), "F7F1E3", 12)
		return
	var deep := kind in STRONG
	var reach := 0.08 if deep else 0.048
	var colour: String = {"steel": Color(paint).darkened(0.1).to_html(false), "timber": "574A40",
		"scrap_steel": "4E5458", "scrap_wood": "4A3A2C", "carbon": CARBON_LUG, "alloy": "B8BEC6",
		"aluminium": "B4BAC1", "wrought": INDUSTRIAL.iron_dark, "creosote": INDUSTRIAL.tar_plate}[kind]
	var rough := kind.begins_with("scrap")
	var pts := PackedVector2Array()
	for u: Vector2 in dirs:
		var side := Vector2(-u.y, u.x) * ((BEAM_H if deep else LIGHT_D) * 0.5 + 0.006)
		var r := reach * (rng.randf_range(0.75, 1.2) if rough else 1.0)
		pts.append(u * r + side)
		pts.append(u * r - side)
	# Plates are cut straight along the deck: a flat bottom edge on deck
	# joints, a flat top edge on top joints.
	var half := (BEAM_H if deep else LIGHT_D) / 2.0
	var flat := -(half + 0.02) if on_deck else half + 0.007
	pts.append(Vector2(-0.04, flat))
	pts.append(Vector2(0.04, flat))
	var hull := Geometry2D.convex_hull(pts)
	var thick := 0.036 if kind in ["carbon", "aluminium"] else (BEAM_W if deep else 0.044)
	for zs in [-1.0, 1.0]:
		var face := thick / 2.0 + PLATE_T / 2.0
		for f in [-1.0, 1.0]:
			_plate(hull, c + Vector3(0, 0, zs * HALF_W + f * face), colour)


# ---------------------------------------------------------------- facets

## A box whose faces are cut into small triangles, each a slightly different
## shade, so the bridge has the same faceted surface as the ground and rocks.
## With `facet` false it is a plain box (road surfaces, which stay smooth).
static var _facet_cache := {}


func _box(size: Vector3, xf: Transform3D, key: String, facet := true) -> void:
	if not facet:
		m._box(size, xf, key)
		return
	var variant := absi(hash(Vector3i(xf.origin * 1000.0))) % 3
	var id := "%.4f,%.4f,%.4f#%d" % [size.x, size.y, size.z, variant]
	if not _facet_cache.has(id):
		_facet_cache[id] = _facet_box(size, variant)
	var mi := MeshInstance3D.new()
	mi.mesh = _facet_cache[id]
	mi.material_override = m._flat_mat(key)
	mi.transform = xf
	m.add_child(mi)


func _facet_box(size: Vector3, variant: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(size) + variant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size / 2.0
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var ua := (axis + 1) % 3
			var va := (axis + 2) % 3
			var nu := clampi(roundi(size[ua] / 0.09), 1, 12)
			var nv := clampi(roundi(size[va] / 0.09), 1, 12)
			for i in nu:
				for j in nv:
					var q := []
					for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
						var p := Vector3.ZERO
						p[axis] = sgn * h[axis]
						p[ua] = -h[ua] + size[ua] * c.x / nu
						p[va] = -h[va] + size[va] * c.y / nv
						q.append(p)
					var tris := [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (i + j) % 2 == 0 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
					for t in tris:
						var k := 1.0 + rng.randf_range(-0.045, 0.045)
						_tri(st, t, n, Color(k, k, k))
	return st.commit()


## A flat plate in the truss plane, from a convex outline around `c`.
func _plate(hull: PackedVector2Array, c: Vector3, key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := hull.size() - 1     # convex_hull repeats the first point at the end
	var hz := PLATE_T / 2.0
	for i in range(1, k - 1):
		for zz in [hz, -hz]:
			_tri(st, [Vector3(hull[0].x, hull[0].y, zz), Vector3(hull[i].x, hull[i].y, zz), Vector3(hull[i + 1].x, hull[i + 1].y, zz)], Vector3(0, 0, signf(zz)), Color.WHITE * (0.96 + 0.08 * ((i * 5) % 3) / 2.0))
	for i in k:
		var a := hull[i]
		var e := hull[i + 1]
		var nn := Vector2(e.y - a.y, a.x - e.x).normalized()
		if nn.dot((a + e) / 2.0) < 0.0:
			nn = -nn
		var nv := Vector3(nn.x, nn.y, 0)
		_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, -hz), Vector3(e.x, e.y, hz)], nv)
		_tri(st, [Vector3(a.x, a.y, -hz), Vector3(e.x, e.y, hz), Vector3(a.x, a.y, hz)], nv)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m._flat_mat(key)
	mi.position = c
	m.add_child(mi)


func _tri(st: SurfaceTool, tri: Array, n: Vector3, col := Color.WHITE) -> void:
	var a: Vector3 = tri[0]
	var b: Vector3 = tri[1]
	var c: Vector3 = tri[2]
	if (b - a).cross(c - a).dot(n) > 0.0:
		b = tri[2]
		c = tri[1]
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(Color(col.r, col.g, col.b))
		st.add_vertex(v)
