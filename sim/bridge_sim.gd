extends RefCounted
## Bridge physics: a 2D mass-spring simulation of a bridge and the vehicles
## crossing it. Ported line for line from docs/prototype_physics.js; with the
## prototype's gap and settings it gives the same numbers, checked run for run
## by tools/test_sim.gd.
##
## The stepping also exists in C++ (native/src/bridge_core.cpp, the class
## BridgeCore): when that library is loaded, start() hands the built bridge to
## it and step() / frame() / run() run there, copying the state back here
## afterwards. The two give the same numbers bit for bit (tools/test_native.gd);
## any change to the physics goes into both.
##
## Deterministic: a fixed timestep and only + - * / and sqrt, all in 64-bit
## floats, so the same design gives the same result on every device. Keep it
## that way: no frame-rate dependent code, no trig, no random numbers.
##
## Units: x right, y DOWN, one bay is 50 long.
## Set the gap (set_gap, or the prototype's by default), build the bridge with
## add_node / add_beam, call start(convoy), then step() until done.
##
## Terrain (game mode, add_ground / add_corner): the banks, rocks and crag are
## solid. Joints and wheels cannot enter them; pieces rest on the corners of
## rocks. Without terrain (the prototype's gap) only the river bed stops falling
## joints, as in the prototype.

# ---- The prototype's gap. ----
const LEFT := 60.0
const RIGHT := 360.0
const DECK_Y := 100.0
const ANCHOR_Y := 158.0
const WATER_Y := 205.0
const SEG := 50.0

const DT := 1.0 / 600.0
const SUB := 10           # steps per drawn frame
const G := 300.0

# ---- Materials, by piece type. ----
# DECK, BEAM and CABLE are the prototype's. The game uses DECK for the road and
# the four roles for everything else; a role behaves the same in every world.
# Role values are a first guess, to be tuned against the labelled designs.
# Stone (push) is stiff: flat arches squash under their own weight otherwise.
enum { DECK, BEAM, CABLE, LIGHT, STRONG, PULL, PUSH }
const TYPE_NAMES := ["deck", "beam", "cable", "light", "strong", "pull", "push"]
const EA := [900000.0, 900000.0, 600000.0, 700000.0, 1100000.0, 600000.0, 4000000.0]   # stiffness
const DENS := [0.012, 0.007, 0.002, 0.005, 0.010, 0.002, 0.022]                       # mass per length
const LIMIT := [0.020, 0.020, 0.022, 0.016, 0.026, 0.022, 0.010]                      # strain at which it snaps
# Pieces that only pull go slack when pushed; pieces that only push go slack
# when pulled, and come apart once stretched past PART.
const SLACK_PUSHED := [false, false, true, false, false, true, false]
const SLACK_PULLED := [false, false, false, false, false, false, true]
const PART := 0.25         # a crack opening is not a break; pieces part once clearly separated

## Stiff joints (`stiff`, 2026-12-17). Where a beam or an arch runs on through a
## joint, nearly straight, it bends there instead of turning as on a hinge.
## Stiffness against bending over stiffness against stretching, and half the
## depth, for members as drawn: timber and steel 7.2 deep (steel an I-beam),
## stone 8.5. 0: always a hinge.
const BEND := [0.0, 0.0, 0.0, 4.3, 9.0, 0.0, 6.0]
const BEND_HALF := [1.0, 1.0, 1.0, 3.6, 3.6, 1.0, 4.25]
## How straight (the cosine between the two pieces). Stones are cut to the arch's
## curve, so they carry on round a sharper corner.
const BEND_COS := [0.0, 0.0, 0.0, -0.82, -0.82, 0.0, -0.6]
## A joint starting more than this above the road that comes down onto it
## breaks its pieces there, instead of passing through.
const ABOVE_ROAD := 14.0
const ROAD_TOP := 2.0

const VEHICLES := {
	# The prototype's.
	car = {name = "Car", mass = 13.0, wb = 24.0, r = 6.5, speed = 78.0},
	van = {name = "Van", mass = 19.0, wb = 30.0, r = 7.0, speed = 72.0},
	truck = {name = "Truck", mass = 28.0, wb = 40.0, r = 7.5, speed = 64.0},
	# Green hills.
	pickup = {name = "Pickup", mass = 15.0, wb = 26.0, r = 6.5, speed = 76.0},
	bus = {name = "Bus", mass = 32.0, wb = 56.0, r = 7.5, speed = 60.0},
	tractor = {name = "Tractor", mass = 22.0, wb = 18.0, r = 9.0, speed = 55.0},  # 40 slowed the game down
	tanker = {name = "Tanker", mass = 30.0, wb = 46.0, r = 7.5, speed = 58.0},
	# Industrial.
	steam_car = {name = "Steam car", mass = 13.0, wb = 26.0, r = 6.5, speed = 70.0},
	steam_bus = {name = "Steam bus", mass = 19.0, wb = 32.0, r = 7.0, speed = 62.0},
	steam_wagon = {name = "Steam wagon", mass = 22.0, wb = 42.0, r = 8.0, speed = 58.0},
	traction_engine = {name = "Traction engine", mass = 28.0, wb = 35.0, r = 9.0, speed = 55.0},
	# Toy room.
	toy_car = {name = "Toy car", mass = 13.0, wb = 26.0, r = 7.0, speed = 78.0},
	toy_van = {name = "Camper van", mass = 19.0, wb = 34.0, r = 7.5, speed = 70.0},
	toy_loader = {name = "Loader", mass = 22.0, wb = 30.0, r = 9.0, speed = 58.0},
	toy_truck = {name = "Tipper", mass = 28.0, wb = 46.0, r = 8.5, speed = 62.0},
	# Its trains: an engine pulling wagons, each a vehicle of a group
	# ("toy_engine+toy_coach+toy_wagon"). `follow`: coupled, so this far behind
	# the one before instead of FOLLOW. The coach is light, the wagon full of bricks.
	toy_engine = {name = "Toy engine", mass = 18.0, wb = 26.0, r = 6.5, speed = 60.0},
	toy_coach = {name = "Coach", mass = 10.0, wb = 22.0, r = 5.5, speed = 60.0, follow = 11.0},
	toy_wagon = {name = "Brick wagon", mass = 15.0, wb = 22.0, r = 5.5, speed = 60.0, follow = 11.0},
	# Mountain jungle.
	tuktuk = {name = "Tuk-tuk", mass = 13.0, wb = 25.0, r = 6.0, speed = 74.0},
	jeep = {name = "Jeep", mass = 19.0, wb = 30.0, r = 8.0, speed = 72.0},
	jungle_bus = {name = "Country bus", mass = 22.0, wb = 42.0, r = 8.0, speed = 62.0},
	log_truck = {name = "Log truck", mass = 28.0, wb = 46.0, r = 8.0, speed = 62.0},
	# Its little mountain train, of the toy train's weights.
	jungle_engine = {name = "Steam engine", mass = 18.0, wb = 26.0, r = 6.5, speed = 60.0},
	jungle_coach = {name = "Open coach", mass = 10.0, wb = 22.0, r = 5.5, speed = 60.0, follow = 11.0},
	jungle_wagon = {name = "Sugar cane wagon", mass = 15.0, wb = 22.0, r = 5.5, speed = 60.0, follow = 11.0},
}
## A convoy entry is a vehicle key, optionally followed by " stop": that vehicle
## brakes to a stop in the middle of the span, waits STOP_TIME, and drives on.
## Keys joined by "+" ("car+van") are a pair: they cross together, the second
## FOLLOW behind the first, at the slower one's speed, and stop together. A
## pair passes when the second is across.
## On a double decker a group starting "low:" drives on the lower deck
## ("low:toy_engine"), and groups joined by "&" cross at the same time, one on
## each deck ("toy_van&low:toy_engine+toy_wagon"): the test passes when both are
## across and fails as soon as one of them does. lanes() takes a step apart.
## Game mode's spawn_front (see there).
const SPAWN_FRONT := 70.0
const STOP_TIME := 2.0
## The time a vehicle has to cross, beyond driving its distance at its speed
## (set off from standstill, slowed by a sagging deck); see _time_limit.
const TIME_SLACK := 4.0
const FOLLOW := 34.0          # a pair: gap between the first's rear wheel and the second's front wheel, past their radii
const FAIL_PAUSE := 1.6       # seconds after a vehicle fails before the run ends
const KC := 26000.0           # tyre contact stiffness
const CD := 60.0              # the prototype's tyre damping
const KG := 6000.0            # rock corner contact
const CG := 15.0

## Use the C++ physics when it is loaded (tools can turn it off to compare).
static var use_native := ClassDB.class_exists(&"BridgeCore")
var _core: RefCounted = null

# ---- The gap: road ends, heights, water, river bed. ----
var gap_left := LEFT
var gap_right := RIGHT
var gap_ly := DECK_Y          # road height on the left bank
var gap_ry := DECK_Y          # road height on the right bank
var node_floor := WATER_Y + 60.0
var wheel_floor := WATER_Y + 30.0
var deck2_y := 0.0            # a double decker: how far the lower deck is below the road
var spawn_back := 52.0        # vehicles start this far before the left road end
## Game mode: instead, the second and later tests' first vehicle starts with
## its front wheel this far before the left road end, whatever its length: out
## of the 3D cards' view, so it drives in instead of appearing on the bank. The
## first test's waits in view, spawn_back from the bridge, and sets off from
## standstill.
var spawn_front := 0.0
var max_speed := 0.0          # game mode: caps joint speed so wreckage never flies off to infinity
var gravity_ramp := 0.0       # game mode: seconds over which gravity comes on, so the
                              # bridge settles into its loaded shape instead of being
                              # hit by its whole weight in one step

## How fast a joint's motion dies away (a second). The prototype's is 0.25; the
## game's bridges shook too long with it (2026-12-15). A change needs every
## place's designs labelled again (tools/generate.gd).
const GAME_DAMP := 2.0
var damp := 0.25

# ---- Terrain: convex shapes of solid ground. For shape s, its corners are
# gx/gy[g0[s] .. g0[s+1]-1] and each edge's outward normal is gnx/gny at the
# same index (the edge from that corner to the next). ----
var g0 := PackedInt32Array([0])
var gx := PackedFloat64Array()
var gy := PackedFloat64Array()
var gnx := PackedFloat64Array()
var gny := PackedFloat64Array()
var gbox := PackedFloat64Array()      # per shape: min x, min y, max x, max y
var gwheel_y := PackedFloat64Array()  # per shape: wheels touch it only below this height
## Points that pieces rest on (the top corners of rocks in the river): x, y pairs.
var corners := PackedFloat64Array()
const CORNER_R := 2.5         # how close a piece comes to a corner it rests on
var _cnx := 0.0               # the normal of the last contact found (_contact)
var _cny := 0.0

# ---- Joints (nodes). ----
var nx := PackedFloat64Array()
var ny := PackedFloat64Array()
var nvx := PackedFloat64Array()
var nvy := PackedFloat64Array()
var nm := PackedFloat64Array()
var nfx := PackedFloat64Array()
var nfy := PackedFloat64Array()
var nfixed := PackedByteArray()

# ---- Pieces (beams). ----
var ba := PackedInt32Array()
var bb := PackedInt32Array()
var bl := PackedFloat64Array()        # rest length
var btype := PackedInt32Array()
var bbroken := PackedByteArray()
var bstub := PackedByteArray()        # half of a snapped piece, never breaks again
var bstress := PackedFloat64Array()   # strain / limit, last step
var bk := PackedFloat64Array()        # stiffness: EA, lowered for some stubs (see _snap)

# ---- Stiff joints: pieces jp and jq run on through joint jn, from joint ja to
# joint jb; jrest is the bend at rest (it changes when a beam is bent too far),
# jk the stiffness. `above`: joints that break their pieces on landing on the road. ----
## Off for the prototype, and for worlds whose designs are still labelled
## without it (world/scenarios.gd STIFF_WORLDS).
var stiff := false
var jp := PackedInt32Array()
var jq := PackedInt32Array()
var jn := PackedInt32Array()
var ja := PackedInt32Array()
var jb := PackedInt32Array()
var jrest := PackedFloat64Array()
var jk := PackedFloat64Array()
var above := PackedInt32Array()
var bays := 0                 # the road's pieces are 0 .. bays - 1, piece k from joint k to k + 1

# ---- The convoy: one step on the bridge at a time, each vehicle two wheels and a stiff axle. ----
var convoy: Array = []
var vi := -1                  # index of the step crossing, -1 before the first
var veh: Dictionary           # the step's first vehicle
var group: Array = []         # the step's vehicles: wheels 2j (rear) and 2j+1 (front) are vehicle j's
var group_keys: Array = []
var nw := 2                   # wheels on the road
# The step's lanes: one, or two on a double decker (each deck's group of vehicles).
var lane_y := PackedFloat64Array([0])        # the lane's road, below the top one
var lane_to := PackedInt32Array([2])         # its wheels end before this one
var lane_speed := PackedFloat64Array([0])    # its driving speed
var lane_extra := PackedFloat64Array([0])    # a pair: how much further back the second vehicle starts
var lane_travel := PackedFloat64Array([0])   # how far its last wheel drives until it is across
var lane_stop := PackedFloat64Array([-1])    # when it stopped halfway; -2 once it has driven on
var lane_stuck := PackedFloat64Array([0])    # how long it has sat still below its road
var lane_res := PackedInt32Array([0])        # 0 on its way, 1 across, 2 failed
var _drive := PackedFloat64Array([0])        # the speed its wheels are driven at now
var wlane := PackedInt32Array([0, 0])        # each wheel's lane
var v_start := 0.0            # when the current vehicle set off
var stops := false            # the current vehicle stops halfway
var wx := PackedFloat64Array([0, 0])
var wy := PackedFloat64Array([0, 0])
var wvx := PackedFloat64Array([0, 0])
var wvy := PackedFloat64Array([0, 0])
var wm := PackedFloat64Array([0, 0])
var wfx := PackedFloat64Array([0, 0])
var wfy := PackedFloat64Array([0, 0])
var wr := PackedFloat64Array([0, 0])

# ---- State. ----
var t := 0.0
var done := false
var result := ""              # the current vehicle's: "", "held" or "failed"
var results: Array = []       # one per vehicle that set off
## The prototype's vehicle contacts, lightly damped (tyres bounce on the road
## and land bouncing): only to compare with the prototype (tools/test_sim.gd).
var prototype := false
## How much of critical damping a tyre and an axle get (when not `prototype`):
## a vehicle rides without bouncing. On the deck it is capped so the light
## joints stay stable (TYRE_CAP of what one step can stop).
const TYRE_ZETA := 0.6
const TYRE_CAP := 0.5
var breaks := 0
var peak := 0.0
var first_break_t := -1.0
var on_span_t := -1.0         # when the first vehicle reached the bridge
var settling := true
var end_timer := 0.0
var start_delay := 0.0
var mass_scale := 1.0         # labelling: reruns with lighter and heavier vehicles
var fail_t := -1.0            # when the first vehicle failed
## Passes (game mode). With `sync`, a bridge whose vehicle got across waits for
## release() before the next one sets off, so the level screen can start each
## vehicle on all four bridges at once. `wait_longest` (labelling) waits as long
## as any bridge in a round could make it wait: until the vehicle's time limit
## and the failure pause have run out.
var sync := false
var waiting := false
var wait_longest := false
var first_break_piece := -1   # the first piece to break


## The gap, in scenario units: the road ends at x 0 and `length`, the right
## road `rise` lower (negative: higher). Vehicles drive left to right.
func set_gap(length: float, rise: float, water: float, bed: float) -> void:
	gap_left = 0.0
	gap_right = length
	gap_ly = 0.0
	gap_ry = rise
	node_floor = bed
	wheel_floor = minf(bed, water + 30.0)
	max_speed = 3000.0
	gravity_ramp = 0.6
	spawn_front = SPAWN_FRONT
	damp = GAME_DAMP


## A shape of solid ground: a convex polygon, its corners in order. Wheels
## touch it only below `wheel_y` (the bank tops already carry the road).
func add_ground(poly: PackedVector2Array, wheel_y := -1e9) -> void:
	var n := poly.size()
	var cx := 0.0
	var cy := 0.0
	for p in poly:
		cx += p.x
		cy += p.y
	cx /= n
	cy /= n
	var box := [1e9, 1e9, -1e9, -1e9]
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var ex := b.x - a.x
		var ey := b.y - a.y
		var el := sqrt(ex * ex + ey * ey)
		var ux := ey / el
		var uy := -ex / el
		# Outward: away from the middle of the shape.
		if ux * ((a.x + b.x) / 2.0 - cx) + uy * ((a.y + b.y) / 2.0 - cy) < 0.0:
			ux = -ux
			uy = -uy
		gx.append(a.x)
		gy.append(a.y)
		gnx.append(ux)
		gny.append(uy)
		box = [minf(box[0], a.x), minf(box[1], a.y), maxf(box[2], a.x), maxf(box[3], a.y)]
	g0.append(gx.size())
	gbox.append_array(PackedFloat64Array(box))
	gwheel_y.append(wheel_y)


func add_corner(x: float, y: float) -> void:
	corners.append(x)
	corners.append(y)


## How far a circle of radius r at (x, y) is inside ground shape s (0 if it is
## not); the way out is left in _cnx, _cny. Convex shapes: the circle is in
## when it is within r of the inside of every edge, and it leaves by the edge
## it is closest to passing.
func _contact(s: int, x: float, y: float, r: float) -> float:
	var b := s * 4
	if x < gbox[b] - r or y < gbox[b + 1] - r or x > gbox[b + 2] + r or y > gbox[b + 3] + r:
		return 0.0
	var best := -1e9
	for i in range(g0[s], g0[s + 1]):
		var d := (x - gx[i]) * gnx[i] + (y - gy[i]) * gny[i]
		if d >= r:
			return 0.0
		if d > best:
			best = d
			_cnx = gnx[i]
			_cny = gny[i]
	return r - best


func add_node(x: float, y: float, fixed := false) -> int:
	nx.append(x)
	ny.append(y)
	nvx.append(0.0)
	nvy.append(0.0)
	nm.append(0.15)
	nfx.append(0.0)
	nfy.append(0.0)
	nfixed.append(1 if fixed else 0)
	return nx.size() - 1


func add_beam(a: int, b: int, type := BEAM) -> void:
	var dx := nx[b] - nx[a]
	var dy := ny[b] - ny[a]
	var length := sqrt(dx * dx + dy * dy)
	var m: float = DENS[type] * length
	nm[a] += m / 2.0
	nm[b] += m / 2.0
	_push_beam(a, b, length, type, false)


func chain(ids: Array, type := BEAM) -> void:
	for i in ids.size() - 1:
		add_beam(ids[i], ids[i + 1], type)


## The prototype's deck: 7 joints across the gap, the two ends fixed on the
## banks, joined by 6 deck pieces. Returns the joint ids.
func add_deck() -> Array:
	var deck := []
	for i in 7:
		deck.append(add_node(LEFT + i * SEG, DECK_Y, i == 0 or i == 6))
	for i in 6:
		add_beam(deck[i], deck[i + 1], DECK)
	return deck


func _push_beam(a: int, b: int, length: float, type: int, stub: bool) -> void:
	ba.append(a)
	bb.append(b)
	bl.append(length)
	btype.append(type)
	bbroken.append(0)
	bstub.append(1 if stub else 0)
	bstress.append(0.0)
	bk.append(EA[type])


## Starts a test with a convoy (vehicle keys, in order). With `settle`, the
## bridge first sags under its own weight for 2400 steps with breaking off, as
## the prototype does; the game does not settle. `delay`: seconds before the
## first vehicle sets off, so a bridge that falls on its own is seen to.
func start(keys: Array, settle := true, delay := 0.0) -> void:
	convoy = keys
	if stiff:
		_find_stiff()
	if use_native:
		_core = ClassDB.instantiate(&"BridgeCore")
		_core.setup(_native_params(settle))
		_core.start(settle, delay)
		_pull()
		# Kept here too: the 3D view reads it (the drive-in before the start).
		start_delay = delay
		return
	t = 0.0
	done = false
	result = ""
	results = []
	breaks = 0
	peak = 0.0
	first_break_t = -1.0
	first_break_piece = -1
	fail_t = -1.0
	on_span_t = -1.0
	start_delay = delay
	vi = -1
	if settle:
		settling = true
		for i in 2400:
			step()
		for i in nx.size():
			nvx[i] = 0.0
			nvy[i] = 0.0
	settling = false
	t = 0.0
	peak = 0.0
	if delay <= 0.0:
		_next_vehicle()


## A step's groups of vehicles: [{low (on the lower deck), keys}, ...].
static func lanes(step: String) -> Array:
	var out := []
	for g in step.get_slice(" ", 0).split("&"):
		var low := g.begins_with("low:")
		out.append({low = low, keys = Array(g.trim_prefix("low:").split("+"))})
	return out


## All the vehicles of a step, in order.
static func keys_of(step: String) -> Array:
	var out := []
	for l in lanes(step):
		out.append_array(l.keys)
	return out


## Puts the next vehicle of the convoy on the road behind the left bank.
func _next_vehicle() -> void:
	vi += 1
	var step_lanes := lanes(convoy[vi])
	group_keys = keys_of(convoy[vi])
	group = group_keys.map(func(k): return VEHICLES[k])
	veh = group[0]
	nw = 2 * group.size()
	wx.resize(nw)
	wy.resize(nw)
	wvx.resize(nw)
	wvy.resize(nw)
	wm.resize(nw)
	wfx.resize(nw)
	wfy.resize(nw)
	wr.resize(nw)
	wlane.resize(nw)
	for a in [lane_y, lane_to, lane_speed, lane_extra, lane_travel, lane_stop, lane_stuck, lane_res, _drive]:
		a.resize(step_lanes.size())
	stops = String(convoy[vi]).ends_with(" stop")
	v_start = t
	result = ""
	waiting = false
	var first := 0
	for l in step_lanes.size():
		var n: int = step_lanes[l].keys.size()
		lane_y[l] = deck2_y if step_lanes[l].low else 0.0
		lane_stop[l] = -1.0
		lane_stuck[l] = 0.0
		lane_res[l] = 0
		var speed: float = group[first].speed
		for j in range(first + 1, first + n):
			if group[j].speed < speed:
				speed = group[j].speed
		lane_speed[l] = speed
		_drive[l] = speed
		var rear := gap_left - spawn_back
		if spawn_front > 0.0 and vi > 0:
			rear = gap_left - spawn_front - float(group[first].wb)
		var set_off := 0.0 if spawn_front > 0.0 and vi == 0 else speed
		lane_extra[l] = 0.0
		for j in range(first, first + n):
			var v: Dictionary = group[j]
			if j > first:
				var gap: float = group[j - 1].r + v.get("follow", FOLLOW) + v.r + v.wb
				rear -= gap
				lane_extra[l] += gap
			lane_travel[l] = gap_right + 14.0 - rear
			var half: float = v.mass * mass_scale / 2.0
			for k in [2 * j, 2 * j + 1]:
				wx[k] = rear + (v.wb if k == 2 * j + 1 else 0.0)
				wy[k] = gap_ly + lane_y[l] - v.r
				wvx[k] = set_off
				wvy[k] = 0.0
				wm[k] = half
				wfx[k] = 0.0
				wfy[k] = 0.0
				wr[k] = v.r
				wlane[k] = l
		first += n
		lane_to[l] = 2 * first
	end_timer = 0.0


func frame() -> void:
	if _core:
		_core.frame()
		_pull()
		return
	for i in SUB:
		if done:
			break
		step()


## Steps until the run is done, at most max_steps.
func run(max_steps: int) -> void:
	if _core:
		_core.run(max_steps)
		_pull()
		return
	var guard := 0
	while not done and guard < max_steps:
		step()
		guard += 1


func step() -> void:
	if _core:
		_core.step_n(1)
		_pull()
		return
	var driving := not settling and vi >= 0
	var air := 4.0 if settling else damp
	var g := G
	if gravity_ramp > 0.0 and not settling and t < gravity_ramp:
		g = G * (t / gravity_ramp)
	for i in nx.size():
		nfx[i] = -air * nvx[i] * nm[i]
		nfy[i] = nm[i] * g - air * nvy[i] * nm[i]
	# Pieces push and pull on their joints. A snap adds two stubs, which are
	# processed in this same pass, as in the prototype.
	var i := 0
	while i < ba.size():
		if bbroken[i]:
			i += 1
			continue
		var a := ba[i]
		var b := bb[i]
		var dx := nx[b] - nx[a]
		var dy := ny[b] - ny[a]
		var length := sqrt(dx * dx + dy * dy)
		if length < 1e-6:
			i += 1
			continue
		var ux := dx / length
		var uy := dy / length
		var type := btype[i]
		var strain := (length - bl[i]) / bl[i]
		if SLACK_PUSHED[type] and strain < 0.0:
			bstress[i] = 0.0
			i += 1
			continue
		# A snapped piece's halves are solid pieces: they hold their length
		# both ways, so a half hangs from its joint instead of stretching.
		if SLACK_PULLED[type] and strain > 0.0 and not bstub[i]:
			bstress[i] = 0.0
			if strain > PART and not settling and not bstub[i]:
				_snap(i)
			i += 1
			continue
		var relv := (nvx[b] - nvx[a]) * ux + (nvy[b] - nvy[a]) * uy
		var f: float = bk[i] * strain + 26.0 * relv
		nfx[a] += f * ux
		nfy[a] += f * uy
		nfx[b] -= f * ux
		nfy[b] -= f * uy
		var s: float = (-strain if strain < 0.0 else strain) / LIMIT[type]
		bstress[i] = s
		if not settling and not bstub[i]:
			if s > peak:
				peak = s
			if s > 1.0:
				_snap(i)
		i += 1
	if stiff and not settling:
		_bend_forces()
		_road_hits()
	if driving:
		_vehicle_forces()
	if not corners.is_empty():
		_corner_forces()
	for n in nx.size():
		if nfixed[n]:
			continue
		nvx[n] += nfx[n] / nm[n] * DT
		nvy[n] += nfy[n] / nm[n] * DT
		if max_speed > 0.0:
			nvx[n] = clampf(nvx[n], -max_speed, max_speed)
			nvy[n] = clampf(nvy[n], -max_speed, max_speed)
		nx[n] += nvx[n] * DT
		ny[n] += nvy[n] * DT
		if ny[n] > node_floor:
			ny[n] = node_floor
			nvy[n] = 0.0
			nvx[n] *= 0.9
		# Solid ground: back out the way it came in, stop going in, and drag
		# along the surface as the river bed does.
		for s in gwheel_y.size():
			var depth := _contact(s, nx[n], ny[n], 0.0)
			if depth > 0.0:
				nx[n] += _cnx * depth
				ny[n] += _cny * depth
				var vn := nvx[n] * _cnx + nvy[n] * _cny
				if vn < 0.0:
					nvx[n] -= vn * _cnx
					nvy[n] -= vn * _cny
				nvx[n] *= 0.9
				nvy[n] *= 0.9
	if driving:
		_vehicle_move()
	elif not settling and t + DT >= start_delay and convoy.size() > 0:
		_next_vehicle()
	t += DT


## Finds where beams and arches run on through a joint: at each, pairs of pieces
## of the same material, the straightest first, each piece in one pair. Joints
## fixed to the ground stay hinges (feet stand on the rock, not in it).
func _find_stiff() -> void:
	for p: PackedInt32Array in [jp, jq, jn, ja, jb, above]:
		p.clear()
	jrest.clear()
	jk.clear()
	for n in nx.size():
		if nfixed[n]:
			continue
		var at := []
		for i in ba.size():
			if BEND[btype[i]] > 0.0 and (ba[i] == n or bb[i] == n):
				at.append(i)
		while true:
			var best := 0.0
			var pick := []
			for x in at.size():
				for y in range(x + 1, at.size()):
					var i: int = at[x]
					var j: int = at[y]
					if btype[i] != btype[j]:
						continue
					var a := bb[i] if ba[i] == n else ba[i]
					var b := bb[j] if ba[j] == n else ba[j]
					var c := ((nx[a] - nx[n]) * (nx[b] - nx[n]) + (ny[a] - ny[n]) * (ny[b] - ny[n])) / (bl[i] * bl[j])
					if c < BEND_COS[btype[i]] and c < best:
						best = c
						pick = [i, j, a, b]
			if pick.is_empty():
				break
			var i: int = pick[0]
			var j: int = pick[1]
			var a: int = pick[2]
			var b: int = pick[3]
			at.erase(i)
			at.erase(j)
			jp.append(i)
			jq.append(j)
			jn.append(n)
			ja.append(a)
			jb.append(b)
			jrest.append(((nx[n] - nx[a]) * (ny[b] - ny[n]) - (ny[n] - ny[a]) * (nx[b] - nx[n])) / (bl[i] * bl[j]))
			jk.append(EA[btype[i]] * BEND[btype[i]] / ((bl[i] + bl[j]) / 2.0))
		if _over_road(n) < -ABOVE_ROAD:
			above.append(n)


## How far joint n is below the road under it (negative: above it); 1e9 where
## there is none: past its ends, or the piece has broken.
func _over_road(n: int) -> float:
	for k in bays:
		if nx[n] >= nx[k] and nx[n] <= nx[k + 1]:
			if bbroken[k]:
				return 1e9
			return ny[n] - (ny[k] + (ny[k + 1] - ny[k]) * ((nx[n] - nx[k]) / (nx[k + 1] - nx[k])))
	return 1e9


## Stiff joints push back when bent: a moment, as a pair of forces across each
## of the two pieces. Steel and timber bent past what the push or pull in them
## leaves over give way and stay bent. Stone is held only by its squeeze: past
## the stone's edge the joint opens and turns, and closes when the load has gone.
func _bend_forces() -> void:
	for q in jn.size():
		var i := jp[q]
		var j := jq[q]
		if bbroken[i] or bbroken[j]:
			continue
		var n := jn[q]
		var a := ja[q]
		var b := jb[q]
		var x1 := nx[n] - nx[a]
		var y1 := ny[n] - ny[a]
		var x2 := nx[b] - nx[n]
		var y2 := ny[b] - ny[n]
		var l1 := sqrt(x1 * x1 + y1 * y1)
		var l2 := sqrt(x2 * x2 + y2 * y2)
		if l1 < 1e-6 or l2 < 1e-6:
			continue
		var type := btype[i]
		var bend := (x1 * y2 - y1 * x2) / (l1 * l2) - jrest[q]
		var m := 0.0
		if SLACK_PULLED[type]:
			var s1 := (bl[i] - l1) / bl[i]
			var s2 := (bl[j] - l2) / bl[j]
			var sq := s1 if s1 < s2 else s2
			if sq <= 0.0 or sq >= LIMIT[type]:
				continue
			var top: float = EA[type] * sq * BEND_HALF[type] * (1.0 - sq / LIMIT[type])
			m = clampf(jk[q] * bend, -top, top)
		else:
			var used := bstress[i] if bstress[i] > bstress[j] else bstress[j]
			var left := 0.0
			if used < 1.0:
				left = (1.0 - used) * LIMIT[type] * ((bl[i] + bl[j]) / 2.0) / BEND_HALF[type]
			if bend > left:
				jrest[q] += bend - left
				bend = left
			elif bend < -left:
				jrest[q] += bend + left
				bend = -left
			m = jk[q] * bend
		var f1 := m / l1
		var f2 := m / l2
		var px := -y1 / l1 * f1
		var py := x1 / l1 * f1
		var qx := -y2 / l2 * f2
		var qy := x2 / l2 * f2
		nfx[a] -= px
		nfy[a] -= py
		nfx[n] += px + qx
		nfy[n] += py + qy
		nfx[b] -= qx
		nfy[b] -= qy


## A frame that comes down onto the road breaks there: the pieces of a joint
## that lands on it snap.
func _road_hits() -> void:
	for q in above.size():
		var n := above[q]
		if n < 0:
			continue
		var d := _over_road(n)
		if d <= -ROAD_TOP or d >= 1e8:
			continue
		above[q] = -1
		for i in ba.size():
			if not bbroken[i] and not bstub[i] and btype[i] != DECK and (ba[i] == n or bb[i] == n):
				_snap(i)


## Pieces rest on the corners of rocks: a corner closer to a piece than
## CORNER_R pushes it away, shared between its two joints as a wheel's push is.
func _corner_forces() -> void:
	for c in range(0, corners.size(), 2):
		var cx := corners[c]
		var cy := corners[c + 1]
		for i in ba.size():
			if bbroken[i]:
				continue
			var a := ba[i]
			var b := bb[i]
			if (nx[a] < cx - CORNER_R and nx[b] < cx - CORNER_R) or (nx[a] > cx + CORNER_R and nx[b] > cx + CORNER_R):
				continue
			if (ny[a] < cy - CORNER_R and ny[b] < cy - CORNER_R) or (ny[a] > cy + CORNER_R and ny[b] > cy + CORNER_R):
				continue
			var ex := nx[b] - nx[a]
			var ey := ny[b] - ny[a]
			var el2 := ex * ex + ey * ey
			if el2 < 1e-6:
				continue
			var tt := ((cx - nx[a]) * ex + (cy - ny[a]) * ey) / el2
			if tt <= 0.0 or tt >= 1.0:
				continue      # a joint at the corner: the ground itself holds it
			var px := nx[a] + ex * tt
			var py := ny[a] + ey * tt
			var rx := px - cx
			var ry := py - cy
			var d := sqrt(rx * rx + ry * ry)
			if d >= CORNER_R or d < 1e-6:
				continue
			var ux := rx / d
			var uy := ry / d
			var vn := (nvx[a] + (nvx[b] - nvx[a]) * tt) * ux + (nvy[a] + (nvy[b] - nvy[a]) * tt) * uy
			var f := KG * (CORNER_R - d) - CG * vn
			if f <= 0.0:
				continue
			nfx[a] += f * ux * (1.0 - tt)
			nfy[a] += f * uy * (1.0 - tt)
			nfx[b] += f * ux * tt
			nfy[b] += f * uy * tt


## A snapped piece becomes two dangling halves.
func _snap(i: int) -> void:
	var a := ba[i]
	var b := bb[i]
	bbroken[i] = 1
	breaks += 1
	if first_break_t < 0.0:
		first_break_t = t
		first_break_piece = i
	var mx := (nx[a] + nx[b]) / 2.0
	var my := (ny[a] + ny[b]) / 2.0
	var mvx := (nvx[a] + nvx[b]) / 2.0
	var mvy := (nvy[a] + nvy[b]) / 2.0
	var hm: float = DENS[btype[i]] * bl[i] / 4.0 + 0.2
	for k in 2:
		nx.append(mx)
		ny.append(my)
		nvx.append(mvx)
		nvy.append(mvy)
		nm.append(hm)
		nfx.append(0.0)
		nfy.append(0.0)
		nfixed.append(0)
	var last := nx.size() - 1
	_push_beam(a, last - 1, bl[i] / 2.0, btype[i], true)
	_push_beam(last, b, bl[i] / 2.0, btype[i], true)
	# A short stiff stub with a light free end would spring faster than one
	# step can follow and fly off; cap its stiffness so it stays stable.
	# Game mode only: the prototype check stays exact.
	if max_speed > 0.0:
		var k_max := 0.8 * hm * (bl[i] / 2.0) / (DT * DT)
		bk[bk.size() - 1] = minf(bk[bk.size() - 1], k_max)
		bk[bk.size() - 2] = minf(bk[bk.size() - 2], k_max)


## The road height at x: the banks either side, a straight line between.
## Starts the next vehicle on a bridge waiting for it (see `sync`).
func release() -> void:
	if _core:
		_core.release()
		_pull()
		return
	if waiting:
		_next_vehicle()


## 13 s (plus the pair's extra length) was set on the Brook; a slow vehicle on a
## longer approach and span ran out of time on a bridge that held (a van and
## tractor pair on the Mill river: 592 to drive at 40). So also: the distance its
## last wheel has to drive at its speed, plus TIME_SLACK.
## With two lanes, the longer one's.
func _time_limit() -> float:
	var stop := STOP_TIME if stops else 0.0
	var limit := 0.0
	for l in lane_to.size():
		var old := 13.0 + stop + lane_extra[l] / lane_speed[l]
		limit = maxf(limit, maxf(old, lane_travel[l] / lane_speed[l] + TIME_SLACK + stop))
	return limit


## Lane l's wheels (from `from`) all well below their road and barely moving
## for a second, other than while stopped halfway on purpose.
func _stuck(l: int, from: int) -> bool:
	var low := true
	var moving := 0.0
	for k in range(from, lane_to[l]):
		low = low and wy[k] > road_y(wx[k]) + lane_y[l] + 20.0
		moving += absf(wvx[k])
		moving += absf(wvy[k])
	var slow := moving < 12.0 * (lane_to[l] - from) / 2
	var parked := stops and lane_stop[l] >= 0.0
	if low and slow and not parked:
		lane_stuck[l] += DT
	else:
		lane_stuck[l] = 0.0
	return lane_stuck[l] > 1.0


func road_y(x: float) -> float:
	if x <= gap_left:
		return gap_ly
	if x >= gap_right:
		return gap_ry
	return gap_ly + (gap_ry - gap_ly) * ((x - gap_left) / (gap_right - gap_left))


func _vehicle_forces() -> void:
	var from := 0
	for l in lane_to.size():
		_drive[l] = lane_speed[l]
		if stops and lane_stop[l] > -2.0:
			var mid := 0.0
			for k in range(from, lane_to[l]):
				mid += wx[k]
			if lane_stop[l] < 0.0 and mid / (lane_to[l] - from) >= (gap_left + gap_right) / 2.0:
				lane_stop[l] = t
			if lane_stop[l] >= 0.0:
				_drive[l] = 0.0
				if t - lane_stop[l] > STOP_TIME:
					lane_stop[l] = -2.0
		# On a double decker a vehicle that fell does not drive on along the deck below.
		if deck2_y > 0.0 and lane_res[l] == 2:
			_drive[l] = 0.0
		from = lane_to[l]
	for k in nw:
		wfx[k] = 0.0
		wfy[k] = wm[k] * G
	# Once the vehicle has failed (its result is settled) it lands dead, without
	# bouncing on the wreckage: its contacts and axles are near critically damped.
	# Before that nothing changes, so no result can.
	# Axle links.
	for j in group.size():
		var wb: float = group[j].wb
		var k0 := 2 * j
		var dead := not prototype and lane_res[wlane[k0]] == 2
		# The axle: near critically damped (two wheels of mass wm on a spring of
		# 90000 / wb per unit stretch).
		var axle_d := 40.0
		if dead:
			axle_d = 400.0
		elif not prototype:
			axle_d = TYRE_ZETA * 2.0 * sqrt(90000.0 / wb * wm[k0] / 2.0)
		var k1 := 2 * j + 1
		var dx := wx[k1] - wx[k0]
		var dy := wy[k1] - wy[k0]
		var length := sqrt(dx * dx + dy * dy)
		var ux := dx / length
		var uy := dy / length
		var f := 90000.0 * (length - wb) / wb * 10.0 / 10.0 + axle_d * ((wvx[k1] - wvx[k0]) * ux + (wvy[k1] - wvy[k0]) * uy)
		wfx[k0] += f * ux
		wfy[k0] += f * uy
		wfx[k1] -= f * ux
		wfy[k1] -= f * uy
	for k in nw:
		var r: float = wr[k]
		var speed := _drive[wlane[k]]
		var low := lane_y[wlane[k]]
		var dead := not prototype and lane_res[wlane[k]] == 2
		var cd := CD
		if dead:
			cd = 1.8 * sqrt(KC * wm[k])
		elif not prototype:
			cd = TYRE_ZETA * 2.0 * sqrt(KC * wm[k])
		# Banks: the road on either side of the gap.
		var on_bank := wx[k] < gap_left or wx[k] > gap_right
		var ground := (gap_ly if wx[k] < gap_left else gap_ry) + low
		if on_bank and wy[k] + r > ground and wy[k] < ground + r:
			var pen := wy[k] + r - ground
			# Penetrating (wvy > 0, y down) pushes back harder. The prototype had
			# the sign the other way, which fed the bounce on the road.
			var nf := KC * pen - cd * wvy[k] if prototype else KC * pen + cd * wvy[k]
			if nf < 0.0:
				nf = 0.0
			wfy[k] -= nf
			var df := 40.0 * wm[k] * (speed - wvx[k])
			var cap := 0.9 * nf
			if df > cap:
				df = cap
			if df < -cap:
				df = -cap
			wfx[k] += df
		# Deck pieces.
		for i in ba.size():
			if bbroken[i] or btype[i] != DECK:
				continue
			var a := ba[i]
			var b := bb[i]
			var ex := nx[b] - nx[a]
			var ey := ny[b] - ny[a]
			var el2 := ex * ex + ey * ey
			if el2 < 1e-6:
				continue
			var tt := ((wx[k] - nx[a]) * ex + (wy[k] - ny[a]) * ey) / el2
			if tt < 0.0:
				tt = 0.0
			if tt > 1.0:
				tt = 1.0
			var px := nx[a] + ex * tt
			var py := ny[a] + ey * tt
			var rx := wx[k] - px
			var ry := wy[k] - py
			var d := sqrt(rx * rx + ry * ry)
			if d >= r or d < 1e-6:
				continue
			var nnx := rx / d
			var nny := ry / d
			var svx := nvx[a] + (nvx[b] - nvx[a]) * tt
			var svy := nvy[a] + (nvy[b] - nvy[a]) * tt
			var vn := (wvx[k] - svx) * nnx + (wvy[k] - svy) * nny
			# On a deck the damping pushes the joints too: no more than one step
			# can stop for the wheel and the joints together.
			var cdd := cd
			if not prototype:
				var jm := nm[a] * (1.0 - tt) + nm[b] * tt
				var mu := wm[k] * jm / (wm[k] + jm)
				cdd = minf(cd, TYRE_CAP * mu / DT)
			var big_n := KC * (r - d) - cdd * vn
			if big_n < 0.0:
				big_n = 0.0
			var el := sqrt(el2)
			var tx := ex / el
			var ty := ey / el
			if tx < 0.0:
				tx = -tx
				ty = -ty
			var vt := (wvx[k] - svx) * tx + (wvy[k] - svy) * ty
			var big_f := 40.0 * wm[k] * (speed - vt)
			var c2 := 0.9 * big_n
			if big_f > c2:
				big_f = c2
			if big_f < -c2:
				big_f = -c2
			if nny > 0.0:
				big_f = 0.0      # no traction from underneath
			var fx := big_n * nnx + big_f * tx
			var fy := big_n * nny + big_f * ty
			wfx[k] += fx
			wfy[k] += fy
			nfx[a] -= fx * (1.0 - tt)
			nfy[a] -= fy * (1.0 - tt)
			nfx[b] -= fx * tt
			nfy[b] -= fy * tt


func _vehicle_move() -> void:
	for k in nw:
		var r: float = wr[k]
		var low := lane_y[wlane[k]]
		wvx[k] += wfx[k] / wm[k] * DT
		wvy[k] += wfy[k] / wm[k] * DT
		wx[k] += wvx[k] * DT
		wy[k] += wvy[k] * DT
		# Inside the gap: the bank walls.
		if wy[k] > gap_ly + low + r and wx[k] < gap_left + r:
			wx[k] = gap_left + r
			if wvx[k] < 0.0:
				wvx[k] = 0.0
		if wy[k] > gap_ry + low + r and wx[k] > gap_right - r:
			wx[k] = gap_right - r
			if wvx[k] > 0.0:
				wvx[k] = 0.0
		if wy[k] > wheel_floor:
			wy[k] = wheel_floor
			wvy[k] = 0.0
			wvx[k] *= 0.9
		for s in gwheel_y.size():
			if wy[k] <= gwheel_y[s]:
				continue
			var depth := _contact(s, wx[k], wy[k], r)
			if depth > 0.0:
				wx[k] += _cnx * depth
				wy[k] += _cny * depth
				var vn := wvx[k] * _cnx + wvy[k] * _cny
				if vn < 0.0:
					wvx[k] -= vn * _cnx
					wvy[k] -= vn * _cny
				wvx[k] *= 0.9
				wvy[k] *= 0.9
	if on_span_t < 0.0 and wx[0] > gap_left:
		on_span_t = t
	if result == "":
		var from := 0
		var across := true
		for l in lane_to.size():
			if lane_res[l] == 0:
				var last := lane_to[l] - 2       # the last vehicle's rear wheel
				var fallen := false
				for k in range(from, lane_to[l]):
					fallen = fallen or wy[k] > road_y(wx[k]) + lane_y[l] + 45.0
				if wx[last] > gap_right + 14.0 and wy[last] < gap_ry + lane_y[l]:
					lane_res[l] = 1
				elif fallen:
					lane_res[l] = 2
				elif t - v_start > _time_limit():
					lane_res[l] = 2
				elif max_speed > 0.0 and _stuck(l, from):
					# Game mode: lying still well below the road (on wreckage in a
					# shallow gap) is a failure; no need to wait for the time limit.
					lane_res[l] = 2
			if lane_res[l] == 2:
				result = "failed"
			across = across and lane_res[l] == 1
			from = lane_to[l]
		if across:
			result = "held"
		if result != "":
			results.append(result)
			if result == "failed" and fail_t < 0.0:
				fail_t = t
	else:
		end_timer += DT
		if end_timer > (0.5 if result == "held" else FAIL_PAUSE):
			if result == "held" and vi + 1 < convoy.size():
				if sync:
					waiting = true
				elif not wait_longest or t - v_start >= _time_limit() + FAIL_PAUSE:
					_next_vehicle()
			else:
				done = true


## Vehicles that made it across before the first one failed: the stars.
func survived() -> int:
	var n := 0
	for r in results:
		if r != "held":
			break
		n += 1
	return n


## True if a piece broke before any vehicle reached the bridge.
func fell_on_its_own() -> bool:
	return first_break_t >= 0.0 and (on_span_t < 0.0 or first_break_t < on_span_t)


# ---- The C++ physics (BridgeCore). ----

## Everything the stepping needs: the constants, the gap, the built bridge.
func _native_params(settle: bool) -> Dictionary:
	var p := {
		DT = DT, G = G, SUB = SUB, PART = PART, STOP_TIME = STOP_TIME, TIME_SLACK = TIME_SLACK, FOLLOW = FOLLOW,
		FAIL_PAUSE = FAIL_PAUSE, CORNER_R = CORNER_R, KC = KC, CD = CD, KG = KG, CG = CG,
		TYRE_ZETA = TYRE_ZETA, TYRE_CAP = TYRE_CAP, DECK = DECK,
		EA = PackedFloat64Array(EA), DENS = PackedFloat64Array(DENS),
		LIMIT = PackedFloat64Array(LIMIT), SLACK_PUSHED = SLACK_PUSHED, SLACK_PULLED = SLACK_PULLED,
		BEND_HALF = PackedFloat64Array(BEND_HALF), ROAD_TOP = ROAD_TOP,
		vehicles = VEHICLES, convoy = convoy, settling = settle or settling,
	}
	for key in ["gap_left", "gap_right", "gap_ly", "gap_ry", "node_floor", "wheel_floor",
			"deck2_y", "spawn_back", "spawn_front", "max_speed", "gravity_ramp", "damp", "mass_scale", "prototype", "sync",
			"wait_longest", "g0", "gx", "gy", "gnx", "gny", "gbox", "gwheel_y", "corners",
			"nx", "ny", "nvx", "nvy", "nm", "nfx", "nfy", "nfixed",
			"ba", "bb", "btype", "bl", "bstress", "bk", "bbroken", "bstub",
			"stiff", "jp", "jq", "jn", "ja", "jb", "jrest", "jk", "above", "bays",
			"wx", "wy", "wvx", "wvy", "wm", "wfx", "wfy", "wr", "nw"]:
		p[key] = get(key)
	return p


## Copies the state back from BridgeCore.
func _pull() -> void:
	var st: Dictionary = _core.get_state()
	nx = st.nx
	ny = st.ny
	nvx = st.nvx
	nvy = st.nvy
	nm = st.nm
	nfixed = st.nfixed
	ba = st.ba
	bb = st.bb
	btype = st.btype
	bl = st.bl
	bstress = st.bstress
	bk = st.bk
	bbroken = st.bbroken
	bstub = st.bstub
	wx = st.wx
	wy = st.wy
	wvx = st.wvx
	wvy = st.wvy
	wm = st.wm
	wr = st.wr
	nw = st.nw
	lane_y = st.lane_y
	lane_to = st.lane_to
	lane_speed = st.lane_speed
	lane_extra = st.lane_extra
	lane_travel = st.lane_travel
	lane_stop = st.lane_stop
	lane_stuck = st.lane_stuck
	lane_res = st.lane_res
	wlane = st.wlane
	v_start = st.v_start
	stops = st.stops
	t = st.t
	done = st.done
	result = st.result
	results = st.results
	breaks = st.breaks
	peak = st.peak
	first_break_t = st.first_break_t
	first_break_piece = st.first_break_piece
	on_span_t = st.on_span_t
	settling = st.settling
	end_timer = st.end_timer
	fail_t = st.fail_t
	waiting = st.waiting
	if st.vi != vi:
		vi = st.vi
		if vi >= 0:
			group_keys = keys_of(convoy[vi])
			group = group_keys.map(func(k): return VEHICLES[k])
			veh = group[0]
