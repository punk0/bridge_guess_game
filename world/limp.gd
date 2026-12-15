extends RefCounted
## A cable, chain or string gone limp, for the picture only: a row of links that
## hangs from one joint (snapped) or sags between two (slack). The simulation
## keeps snapped halves as solid sticks; nothing here feeds back into it, so
## test results do not depend on it. LevelView makes and moves these.
## Positions are the scene's, in the plane of the bridge.

const STEP := 1.0 / 60.0
const MAX_STEPS := 6
const GRAVITY := 3.0            # the simulation's, in scene units
const PASSES := 6
const AIR := 0.9                # speed lost a second, roughly
const WATER := 6.0
const RECOIL := 1.3             # how fast the loose end springs back when it snaps

var node := Node3D.new()
var _p := PackedVector2Array()
var _was := PackedVector2Array()
var _link := 0.1                # length of a link
var _unit := 0.1                # length the link's mesh was made at
var _two := false               # held at both ends
var _t := 0.0
var _still := 0
var _links: Array = []          # MultiMeshInstance3D
var _ends: Array = []           # [Node3D, at the far end]


## `parts`: what it is made of, from LevelView._limp_parts.
## From a (held) to b, `length` long in all; `va`, `vb`: their speeds.
func _init(parts: Dictionary, a: Vector2, b: Vector2, length: float, va: Vector2, vb: Vector2, two: bool, t: float, side: float) -> void:
	_two = two
	_t = t
	_unit = parts.unit
	var n := clampi(roundi(length / _unit), 3, 16)
	_link = length / n
	var along := (b - a).normalized()
	# The loose end springs back toward its joint, and a little to one side, so
	# that it folds instead of sliding along itself.
	var kick := Vector2.ZERO if two else -along * RECOIL + Vector2(-along.y, along.x) * side * RECOIL * 0.35
	for k in n + 1:
		var u := float(k) / n
		_p.append(a.lerp(b, u))
		_was.append(_p[k] - (va.lerp(vb, u) + kick * u * u) * STEP)
	for q in parts.links:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q[0]
		mm.instance_count = n
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = q[1]
		mi.cast_shadow = q[2]
		node.add_child(mi)
		_links.append(mi)
	for far in ([false, true] if two else [false]):
		for q in parts.ends:
			var e := MeshInstance3D.new()
			e.mesh = q[0]
			e.material_override = q[1]
			e.cast_shadow = q[2]
			node.add_child(e)
			_ends.append([e, far])
	_draw()


func middle() -> Vector2:
	return _p[_p.size() / 2]


## Moves on to time t, with its joints at a (and b, if held there too).
## `sim`: its solid ground. `u`: scene units a simulation unit; the scene's
## middle is at the simulation's x0.
func move(t: float, a: Vector2, b: Vector2, floor_y: float, water_y: float, sim: RefCounted, u: float, x0: float) -> void:
	var last := _p.size() - 1
	var moved := a.distance_squared_to(_p[0]) + (b.distance_squared_to(_p[last]) if _two else 0.0)
	var steps := int((t - _t) / STEP)
	if steps <= 0:
		return
	_t += steps * STEP
	if _still > 30 and moved < 1e-8:
		return
	# A test jumped to its end: let it come to rest.
	steps = mini(steps, MAX_STEPS) if steps < 45 else 120
	var a0 := _p[0]
	var b0 := _p[last]
	var most := 0.0
	for s in steps:
		var f := float(s + 1) / steps
		for k in _p.size():
			var v := (_p[k] - _was[k]) * (1.0 - (WATER if _p[k].y < water_y else AIR) * STEP)
			_was[k] = _p[k]
			_p[k] += v + Vector2(0, -GRAVITY * STEP * STEP)
		for j in PASSES:
			_p[0] = a0.lerp(a, f)
			if _two:
				_p[last] = b0.lerp(b, f)
			for k in last:
				var d := _p[k + 1] - _p[k]
				var l := d.length()
				if l < 1e-6:
					continue
				var pull := d * ((l - _link) / l)
				var hold_a := k == 0
				var hold_b := _two and k + 1 == last
				if hold_a and not hold_b:
					_p[k + 1] -= pull
				elif hold_b and not hold_a:
					_p[k] += pull
				elif not hold_a:
					_p[k] += pull * 0.5
					_p[k + 1] -= pull * 0.5
		for k in range(1, _p.size()):
			if _p[k].y < floor_y:
				_p[k].y = floor_y
				_was[k] = Vector2(lerpf(_was[k].x, _p[k].x, 0.4), floor_y)
	# Out of the banks and rocks, once a frame.
	for k in range(1, _p.size()):
		for g in sim.gwheel_y.size():
			var deep: float = sim._contact(g, _p[k].x / u + x0, -_p[k].y / u, 0.0)
			if deep > 0.0:
				_p[k] += Vector2(sim._cnx, -sim._cny) * deep * u
				_was[k] = _was[k].lerp(_p[k], 0.5)
		most = maxf(most, _p[k].distance_squared_to(_was[k]))
	_still = _still + 1 if most < 4e-8 and moved < 1e-8 else 0
	_draw()


func _draw() -> void:
	var lo := _p[0]
	var hi := _p[0]
	for q in _p:
		lo = lo.min(q)
		hi = hi.max(q)
	var box := AABB(Vector3(lo.x - 0.05, lo.y - 0.05, -0.3), Vector3(hi.x - lo.x + 0.1, hi.y - lo.y + 0.1, 0.6))
	for mi: MultiMeshInstance3D in _links:
		mi.custom_aabb = box
		for k in _p.size() - 1:
			var d := _p[k + 1] - _p[k]
			var l := maxf(d.length(), 1e-4)
			var x := Vector3(d.x, d.y, 0) / l
			mi.multimesh.set_instance_transform(k, Transform3D(Basis(x * (l / _unit), Vector3(-x.y, x.x, 0), Vector3.BACK), Vector3(_p[k].x, _p[k].y, 0)))
	var n := _p.size() - 1
	for e in _ends:
		var at := _p[n] if e[1] else _p[0]
		var d := (_p[n - 1] - at) if e[1] else (_p[1] - at)
		(e[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, d.angle()), Vector3(at.x, at.y, 0))
