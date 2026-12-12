extends RefCounted
## Bridge physics: a 2D mass-spring simulation of a bridge and the vehicles
## crossing it. Ported line for line from docs/prototype_physics.js, and checked
## against it run for run by tools/test_sim.gd.
##
## Deterministic: a fixed timestep and only + - * / and sqrt, all in 64-bit
## floats, so the same design gives the same result on every device. Keep it
## that way: no frame-rate dependent code, no trig, no random numbers.
##
## Units are the prototype's: x right, y DOWN, one bay is 50 long.
## Build the bridge with add_node / add_beam (or a design function), then call
## start(vehicle), then step() until done.

# ---- The gap. ----
const LEFT := 60.0
const RIGHT := 360.0
const DECK_Y := 100.0
const ANCHOR_Y := 158.0
const WATER_Y := 205.0
const SEG := 50.0

const DT := 1.0 / 600.0
const SUB := 10           # steps per drawn frame
const G := 300.0

# ---- Materials, by beam type. ----
enum { DECK, BEAM, CABLE }
const EA := [900000.0, 900000.0, 600000.0]       # stiffness
const DENS := [0.012, 0.007, 0.002]              # mass per unit length
const LIMIT := [0.020, 0.020, 0.022]             # strain at which it snaps

const VEHICLES := {
	car = {name = "Car", mass = 13.0, wb = 24.0, r = 6.5, speed = 78.0},
	van = {name = "Van", mass = 19.0, wb = 30.0, r = 7.0, speed = 72.0},
	truck = {name = "Truck", mass = 28.0, wb = 40.0, r = 7.5, speed = 64.0},
}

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

# ---- Vehicle: two wheels joined by a stiff axle. ----
var veh: Dictionary
var vehicle_key := ""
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
var result := ""            # "", "held" or "failed"
var breaks := 0
var peak := 0.0
var first_break_t := -1.0
var settling := true
var end_timer := 0.0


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


## The standard deck: 7 joints across the gap, the two ends fixed on the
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


## Starts a test. With `settle`, the bridge first sags under its own weight
## for 2400 steps with breaking off, as the prototype does.
func start(vkey: String, settle := true) -> void:
	veh = VEHICLES[vkey]
	vehicle_key = vkey
	t = 0.0
	done = false
	result = ""
	breaks = 0
	peak = 0.0
	first_break_t = -1.0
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
	var y: float = DECK_Y - veh.r
	var half: float = veh.mass / 2.0
	for k in 2:
		wx[k] = 8.0 + (veh.wb if k == 1 else 0.0)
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
	var damp := 4.0 if settling else 0.25
	for i in nx.size():
		nfx[i] = -damp * nvx[i] * nm[i]
		nfy[i] = nm[i] * G - damp * nvy[i] * nm[i]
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
		if type == CABLE and strain < 0.0:
			bstress[i] = 0.0
			i += 1
			continue
		var relv := (nvx[b] - nvx[a]) * ux + (nvy[b] - nvy[a]) * uy
		var f: float = EA[type] * strain + 26.0 * relv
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
	if not settling:
		_vehicle_forces()
	for n in nx.size():
		if nfixed[n]:
			continue
		nvx[n] += nfx[n] / nm[n] * DT
		nvy[n] += nfy[n] / nm[n] * DT
		nx[n] += nvx[n] * DT
		ny[n] += nvy[n] * DT
		if ny[n] > WATER_Y + 60.0:
			ny[n] = WATER_Y + 60.0
			nvy[n] = 0.0
			nvx[n] *= 0.9
	if not settling:
		_vehicle_move()
	t += DT


## A snapped piece becomes two dangling halves.
func _snap(i: int) -> void:
	var a := ba[i]
	var b := bb[i]
	bbroken[i] = 1
	breaks += 1
	if first_break_t < 0.0:
		first_break_t = t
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


func _vehicle_forces() -> void:
	const KC := 26000.0
	const CD := 60.0
	var r: float = veh.r
	var speed: float = veh.speed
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
		# Banks.
		if (wx[k] < LEFT or wx[k] > RIGHT) and wy[k] + r > DECK_Y and wy[k] < DECK_Y + r:
			var pen := wy[k] + r - DECK_Y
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
		if wy[k] > DECK_Y + r:
			# Inside the gorge: cliff walls.
			if wx[k] < LEFT + r:
				wx[k] = LEFT + r
				if wvx[k] < 0.0:
					wvx[k] = 0.0
			if wx[k] > RIGHT - r:
				wx[k] = RIGHT - r
				if wvx[k] > 0.0:
					wvx[k] = 0.0
		if wy[k] > WATER_Y + 30.0:
			wy[k] = WATER_Y + 30.0
			wvy[k] = 0.0
			wvx[k] *= 0.9
	if result == "":
		if wx[0] > RIGHT + 14.0 and wy[0] < DECK_Y:
			result = "held"
		elif wy[0] > DECK_Y + 45.0 or wy[1] > DECK_Y + 45.0:
			result = "failed"
		elif t > 13.0:
			result = "failed"
	else:
		end_timer += DT
		if end_timer > (0.5 if result == "held" else 1.6):
			done = true
