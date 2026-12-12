extends RefCounted
## Builds a design onto a scenario as a simulation ready to start.
##
## A design is data:
##   joints: [[x, y], ...]   extra joints, in scenario units. Ids follow the deck
##                           joints: the deck has ids 0..bays, these start at bays + 1.
##   pieces: [[a, b, role], ...]   role is "light", "strong", "pull" or "push".
## The road (deck pieces between the deck joints) is always there. A joint is
## pinned if it sits on one of the scenario's anchors; the deck ends always are.

const Sim := preload("res://sim/bridge_sim.gd")

const ROLES := {light = Sim.LIGHT, strong = Sim.STRONG, pull = Sim.PULL, push = Sim.PUSH}
const SNAP := 0.5     # how close a joint must be to an anchor to be pinned


static func build(sc: Dictionary, design: Dictionary) -> RefCounted:
	var s = Sim.new()
	var bays: int = sc.bays
	var length := bays * 50.0
	s.set_gap(length, sc.rise, sc.water, maxf(sc.left.bottom, sc.right.bottom))
	for k in bays + 1:
		s.add_node(k * 50.0, sc.rise * k / bays, k == 0 or k == bays)
	for p in design.get("joints", []):
		s.add_node(p[0], p[1], is_anchor(sc, p[0], p[1]))
	for k in bays:
		s.add_beam(k, k + 1, Sim.DECK)
	for piece in design.get("pieces", []):
		s.add_beam(piece[0], piece[1], ROLES[piece[2]])
	return s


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
