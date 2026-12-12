extends RefCounted
## Bridge physics: a 2D mass-spring simulation of a bridge and the vehicles
## crossing it. Ported line for line from docs/prototype_physics.js; with the
## prototype's gap and settings it gives the same numbers, checked run for run
## by tools/test_sim.gd.
##
## Deterministic: a fixed timestep and only + - * / and sqrt, all in 64-bit
## floats, so the same design gives the same result on every device. Keep it
## that way: no frame-rate dependent code, no trig, no random numbers.
##
## Units: x right, y DOWN, one bay is 50 long.
## Set the gap (set_gap, or the prototype's by default), build the bridge with
## add_node / add_beam, call start(convoy), then step() until done.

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

const VEHICLES := {
	# The prototype's.
	car = {name = "Car", mass = 13.0, wb = 24.0, r = 6.5, speed = 78.0},
	van = {name = "Van", mass = 19.0, wb = 30.0, r = 7.0, speed = 72.0},
	truck = {name = "Truck", mass = 28.0, wb = 40.0, r = 7.5, speed = 64.0},
	# Green hills.
	pickup = {name = "Pickup", mass = 15.0, wb = 26.0, r = 6.5, speed = 76.0},
	bus = {name = "Bus", mass = 32.0, wb = 56.0, r = 7.5, speed = 60.0},
	tractor = {name = "Tractor", mass = 22.0, wb = 18.0, r = 9.0, speed = 40.0},
	tanker = {name = "Tanker", mass = 30.0, wb = 46.0, r = 7.5, speed = 58.0},
}
## A convoy entry is a vehicle key, optionally followed by " stop": that vehicle
## brakes to a stop in the middle of the span, waits STOP_TIME, and drives on.
const STOP_TIME := 2.0
const FAIL_PAUSE := 1.6       # seconds after a vehicle fails before the run ends

# ---- The gap: road ends, heights, water, river bed. ----
var gap_left := LEFT
var gap_right := RIGHT
var gap_ly := DECK_Y          # road height on the left bank
var gap_ry := DECK_Y          # road height on the right bank
var node_floor := WATER_Y + 60.0
var wheel_floor := WATER_Y + 30.0
var spawn_back := 52.0        # vehicles start this far before the left road end
var max_speed := 0.0          # game mode: caps joint speed so wreckage never flies off to infinity
var gravity_ramp := 0.0       # game mode: seconds over which gravity comes on, so the
                              # bridge settles into its loaded shape instead of being
                              # hit by its whole weight in one step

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

# ---- The convoy: one vehicle on the bridge at a time, two wheels and a stiff axle. ----
var convoy: Array = []
var vi := -1                  # index of the vehicle crossing, -1 before the first
var veh: Dictionary
var v_start := 0.0            # when the current vehicle set off
var stops := false            # the current vehicle stops halfway
var stop_t := -1.0            # when it stopped; -2 once it has driven on
var wx := PackedFloat64Array([0, 0])
var wy := PackedFloat64Array([0, 0])
var wvx := PackedFloat64Array([0, 0])
var wvy := PackedFloat64Array([0, 0])
var wm := PackedFloat64Array([0, 0])
var wfx := PackedFloat64Array([0, 0])
var wfy := PackedFloat64Array([0, 0])

# ---- State. ----
var t := 0.0
var done := false
var result := ""              # the current vehicle's: "", "held" or "failed"
var results: Array = []       # one per vehicle that set off
var breaks := 0
var peak := 0.0
var first_break_t := -1.0
var on_span_t := -1.0         # when the first vehicle reached the bridge
var settling := true
var end_timer := 0.0
var start_delay := 0.0
var mass_scale := 1.0         # labelling: reruns with lighter and heavier vehicles
var fail_t := -1.0            # when the first vehicle failed
var stuck_t := 0.0            # how long the current vehicle has sat still below the road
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


## Puts the next vehicle of the convoy on the road behind the left bank.
func _next_vehicle() -> void:
	vi += 1
	var parts: PackedStringArray = String(convoy[vi]).split(" ")
	veh = VEHICLES[parts[0]]
	stops = parts.size() > 1 and parts[1] == "stop"
	stop_t = -1.0
	v_start = t
	result = ""
	stuck_t = 0.0
	waiting = false
	var y: float = gap_ly - veh.r
	var half: float = veh.mass * mass_scale / 2.0
	for k in 2:
		wx[k] = gap_left - spawn_back + (veh.wb if k == 1 else 0.0)
		wy[k] = y
		wvx[k] = veh.speed
		wvy[k] = 0.0
		wm[k] = half
		wfx[k] = 0.0
		wfy[k] = 0.0
	end_timer = 0.0


func frame() -> void:
	for i in SUB:
		if done:
			break
		step()


func step() -> void:
	var driving := not settling and vi >= 0
	var damp := 4.0 if settling else 0.25
	var g := G
	if gravity_ramp > 0.0 and not settling and t < gravity_ramp:
		g = G * (t / gravity_ramp)
	for i in nx.size():
		nfx[i] = -damp * nvx[i] * nm[i]
		nfy[i] = nm[i] * g - damp * nvy[i] * nm[i]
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
		if SLACK_PULLED[type] and strain > 0.0:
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
	if driving:
		_vehicle_forces()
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
	if driving:
		_vehicle_move()
	elif not settling and t + DT >= start_delay and convoy.size() > 0:
		_next_vehicle()
	t += DT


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
	if waiting:
		_next_vehicle()


func _time_limit() -> float:
	return 13.0 + STOP_TIME if stops else 13.0


## Both wheels well below the road and barely moving for a second, other than
## while stopped halfway on purpose.
func _stuck() -> bool:
	var low := wy[0] > road_y(wx[0]) + 20.0 and wy[1] > road_y(wx[1]) + 20.0
	var slow := absf(wvx[0]) + absf(wvy[0]) + absf(wvx[1]) + absf(wvy[1]) < 12.0
	var parked := stops and stop_t >= 0.0
	if low and slow and not parked:
		stuck_t += DT
	else:
		stuck_t = 0.0
	return stuck_t > 1.0


func road_y(x: float) -> float:
	if x <= gap_left:
		return gap_ly
	if x >= gap_right:
		return gap_ry
	return gap_ly + (gap_ry - gap_ly) * ((x - gap_left) / (gap_right - gap_left))


func _vehicle_forces() -> void:
	const KC := 26000.0
	const CD := 60.0
	var r: float = veh.r
	var speed: float = veh.speed
	if stops and stop_t > -2.0:
		if stop_t < 0.0 and (wx[0] + wx[1]) / 2.0 >= (gap_left + gap_right) / 2.0:
			stop_t = t
		if stop_t >= 0.0:
			speed = 0.0
			if t - stop_t > STOP_TIME:
				stop_t = -2.0
	var wb: float = veh.wb
	for k in 2:
		wfx[k] = 0.0
		wfy[k] = wm[k] * G
	# Axle link.
	var dx := wx[1] - wx[0]
	var dy := wy[1] - wy[0]
	var length := sqrt(dx * dx + dy * dy)
	var ux := dx / length
	var uy := dy / length
	var f := 90000.0 * (length - wb) / wb * 10.0 / 10.0 + 40.0 * ((wvx[1] - wvx[0]) * ux + (wvy[1] - wvy[0]) * uy)
	wfx[0] += f * ux
	wfy[0] += f * uy
	wfx[1] -= f * ux
	wfy[1] -= f * uy
	for k in 2:
		# Banks: the road on either side of the gap.
		var on_bank := wx[k] < gap_left or wx[k] > gap_right
		var ground := gap_ly if wx[k] < gap_left else gap_ry
		if on_bank and wy[k] + r > ground and wy[k] < ground + r:
			var pen := wy[k] + r - ground
			var nf := KC * pen - CD * wvy[k]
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
			var big_n := KC * (r - d) - CD * vn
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
	var r: float = veh.r
	for k in 2:
		wvx[k] += wfx[k] / wm[k] * DT
		wvy[k] += wfy[k] / wm[k] * DT
		wx[k] += wvx[k] * DT
		wy[k] += wvy[k] * DT
		# Inside the gap: the bank walls.
		if wy[k] > gap_ly + r and wx[k] < gap_left + r:
			wx[k] = gap_left + r
			if wvx[k] < 0.0:
				wvx[k] = 0.0
		if wy[k] > gap_ry + r and wx[k] > gap_right - r:
			wx[k] = gap_right - r
			if wvx[k] > 0.0:
				wvx[k] = 0.0
		if wy[k] > wheel_floor:
			wy[k] = wheel_floor
			wvy[k] = 0.0
			wvx[k] *= 0.9
	if on_span_t < 0.0 and wx[0] > gap_left:
		on_span_t = t
	if result == "":
		if wx[0] > gap_right + 14.0 and wy[0] < gap_ry:
			result = "held"
		elif wy[0] > road_y(wx[0]) + 45.0 or wy[1] > road_y(wx[1]) + 45.0:
			result = "failed"
		elif t - v_start > _time_limit():
			result = "failed"
		elif max_speed > 0.0 and _stuck():
			# Game mode: lying still well below the road (on wreckage in a shallow
			# gap) is a failure; no need to wait for the time limit.
			result = "failed"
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
