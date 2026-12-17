extends RefCounted
## Builds a design onto a scenario as a simulation ready to start.
##
## A design is data:
##   joints: [[x, y], ...]   extra joints, in scenario units. Ids follow the deck
##                           joints: the deck has ids 0..bays, these start at bays + 1.
##   pieces: [[a, b, role], ...]   role is "light", "strong", "pull" or "push";
##                           "deck" for the lower deck's road of a double decker.
## The road (deck pieces between the deck joints) is always there. A joint is
## pinned if it sits on one of the scenario's anchors; the deck ends always are.

const Sim := preload("res://sim/bridge_sim.gd")
const Scenarios := preload("res://world/scenarios.gd")

const ROLES := {light = Sim.LIGHT, strong = Sim.STRONG, pull = Sim.PULL, push = Sim.PUSH, deck = Sim.DECK}
const SNAP := 0.5     # how close a joint must be to an anchor to be pinned


static func build(sc: Dictionary, design: Dictionary) -> RefCounted:
	var s = Sim.new()
	var bays: int = sc.bays
	var length := bays * 50.0
	s.bays = bays
	s.stiff = Scenarios.stiff(sc)
	s.set_gap(length, sc.rise, sc.water, maxf(sc.left.bottom, sc.right.bottom))
	if sc.has("deck2"):
		s.deck2_y = sc.deck2.y
	if sc.has("clear_floor"):
		# A floor, not a river bed: wheels and pieces lie on it, not in it.
		s.wheel_floor = sc.water - 7.5
		s.node_floor = sc.water - 4.0
	# Where each test's vehicle starts: out of the 3D cards' view of this place
	# (tools/road_view.gd measures it, on the widest cards, the Sony's 2.9:1).
	s.spawn_front = float(sc.get("entry", s.spawn_front))
	add_terrain(s, sc)
	for k in bays + 1:
		s.add_node(k * 50.0, sc.rise * k / bays, k == 0 or k == bays)
	for p in design.get("joints", []):
		s.add_node(p[0], p[1], is_anchor(sc, p[0], p[1]))
	for k in bays:
		s.add_beam(k, k + 1, Sim.DECK)
	for piece in design.get("pieces", []):
		s.add_beam(piece[0], piece[1], ROLES[piece[2]])
	return s


## The scenario's solid ground, as style_test/scenario_card.gd draws it: the
## banks (rock: a vertical face; earth: a slope out to its toe), rocks in the
## river, and the crag above the tunnel. Wheels already run on the rock bank
## tops and stop at their faces, so rock banks are for joints only; earth
## slopes stop wheels once below the road. The 3D view (world/level_view.gd)
## builds its ground from the same shapes.
static func add_terrain(s: RefCounted, sc: Dictionary) -> void:
	for g in ground_shapes(sc):
		s.add_ground(g.poly, g.wheel_y)
		for c in g.get("corners", []):
			s.add_corner(c[0], c[1])


## The ground as convex shapes, in simulation units (y down):
## {poly, kind ("rock", "earth", "pier" or "crag"), side (-1 left, 1 right, 0),
## wheel_y (wheels touch it only below this), corners (pieces rest on these:
## [x, y] in full precision, not Vector2, so results match to the last digit)}.
static func ground_shapes(sc: Dictionary) -> Array:
	const FAR := 600.0
	var out := []
	var length: float = sc.bays * 50.0
	var rise: float = sc.rise
	var bed: float = maxf(sc.left.bottom, sc.right.bottom)
	var deep := bed + 60.0
	for side in [0, 1]:
		var bank: Dictionary = sc.left if side == 0 else sc.right
		var x0 := 0.0 if side == 0 else length
		var y0 := 0.0 if side == 0 else rise
		var dir := -1.0 if side == 0 else 1.0
		var poly := PackedVector2Array([Vector2(x0 + dir * FAR, y0), Vector2(x0, y0)])
		var wheel_y := 1e9
		if bank.kind == "earth":
			var toe := x0 - dir * 48.0
			poly.append(Vector2(toe, bank.bottom))
			poly.append(Vector2(toe, deep))
			wheel_y = y0
		else:
			poly.append(Vector2(x0, deep))
		poly.append(Vector2(x0 + dir * FAR, deep))
		out.append({poly = poly, kind = bank.kind, side = dir, wheel_y = wheel_y})
	for pier in sc.get("piers", []):
		var hw: float = pier.w / 2.0
		out.append({poly = PackedVector2Array([Vector2(pier.x - hw * 0.8, pier.top), Vector2(pier.x + hw * 0.8, pier.top),
			Vector2(pier.x + hw, deep), Vector2(pier.x - hw, deep)]), kind = "pier", side = 0, wheel_y = -1e9,
			corners = [[pier.x - hw * 0.8, pier.top], [pier.x + hw * 0.8, pier.top]]})
	for l in sc.get("ledges", []):
		# A step of the right bank: firm ground part way down.
		out.append({poly = PackedVector2Array([Vector2(l.x0, l.top), Vector2(l.x1, l.top), Vector2(l.x1, deep), Vector2(l.x0, deep)]),
			kind = "ledge", side = 0, wheel_y = -1e9, corners = [[l.x0, l.top]] if l.x0 > 0.0 else [[l.x1, l.top]]})
	if sc.has("crag"):
		# Above the tunnel mouth (26 high); the road runs through the tunnel.
		var c: Dictionary = sc.crag
		out.append({poly = PackedVector2Array([Vector2(-FAR, c.top), Vector2(c.face + 8.0, c.top), Vector2(c.face, c.top + 30.0),
			Vector2(c.face, -26.0), Vector2(-FAR, -26.0)]), kind = "crag", side = -1, wheel_y = -1e9})
	if sc.has("crag_right"):
		# The same on the right bank (the far mill of Between the mills).
		var c: Dictionary = sc.crag_right
		out.append({poly = PackedVector2Array([Vector2(c.face, c.top), Vector2(length + FAR, c.top), Vector2(length + FAR, rise - 26.0),
			Vector2(c.face, rise - 26.0)]), kind = "crag", side = 1, wheel_y = -1e9})
	return out


static func is_anchor(sc: Dictionary, x: float, y: float) -> bool:
	for a in sc.anchors:
		if absf(a[0] - x) <= SNAP and absf(a[1] - y) <= SNAP:
			return true
	return false


## The deck joint positions, for families that build on them.
static func deck(sc: Dictionary) -> Array:
	var out := []
	for k in sc.bays + 1:
		out.append(Vector2(k * 50.0, sc.rise * k / sc.bays))
	return out
