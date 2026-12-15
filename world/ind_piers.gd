## Old piers, Industrial's third place: an ironworks on a tidal river toward
## evening, about 1860. The bridge that stood here fell: two stumps of its
## stone piers are left in the water, low and broken, and the new bridge may
## stand on them. On the left two blast furnaces, the iron running out into the
## sand; on the right the rolling mill, its furnaces' glow in the doors, stacks
## of rails, a tank engine shunting. A sailing barge lies in the mud, and a brick
## viaduct carries the railway over behind.
## While a card runs a test, a train crosses the viaduct (LevelView "glide").
## Parts shared by the Industrial places are in ind_base.gd.
extends "res://world/ind_base.gd"

const FAR_Z := -9.6
const VIA_Z := -6.5
const VIA_TOP := 0.62
const HOT := ["FFE08A", "FFC04A", "FF9A2E", "F0701E"]
const MUD := ["7C6A55", "87745D", "6E5D4B"]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 97
	noise.seed = 14
	noise.frequency = 0.25
	near_z = 6.4
	yard_back = -8.6
	if not no_water:
		m.callv("_water", water_args())
	_quays(FAR_Z, near_z)
	_wall_iron()
	_road()
	_bridge_ends()
	_roadside()
	_works_paving()
	for p: Dictionary in piers:
		_stump(p.x, p.top, p.hw)
	_wreck()
	_mud()
	_furnaces()
	_pig_bed()
	_rolling_mill()
	_right_yard()
	viaduct(VIA_Z, 0.5, VIA_TOP, -8.0, 10, 1.6)
	_train()
	water_end([[-1.0, 1.1], [1.0, 1.1]])
	_barge()
	_front_left()
	_front_right()
	terrace(Vector3(5.2, TOP, -1.5), 0.0, 8)
	terrace(Vector3(-9.4, TOP, -2.0), 0.0, 8)
	hill_town([[-7.4, -10.4, 0.08, 9], [-3.4, -11.2, -0.04, 9], [2.6, -10.6, 0.05, 10], [0.0, -12.8, 0.0, 10], [-6.0, -13.2, 0.1, 9], [5.4, -12.6, -0.08, 9], [-1.8, -14.6, 0.0, 10]],
		[[-5.4, -10.0, 2.4, 0.15], [5.8, -11.0, 2.8, 0.15], [1.7, -13.6, 2.3, 0.13], [-8.2, -12.0, 2.5, 0.15], [3.4, -9.9, 2.6, 0.14]])
	_people()
	still_water(FAR_Z, near_z, 90, ["B99F86", "A8A091", "8FA39C"])
	for k in 26:
		fern(-1.0 if k % 2 else 1.0, rng.randf_range(0.8, 5.0) if k % 3 else rng.randf_range(-5.0, -0.8), rng.randf_range(-0.6, -0.12))
	for k in 40:
		weeds(Vector3((-1.0 if k % 2 else 1.0) * rng.randf_range(half + 0.16, 4.8), TOP, rng.randf_range(0.5, 4.5)), rng.randf_range(0.7, 1.2))
	trees([[6.6, 1.6, 1.0], [7.6, 2.6, 1.1], [-5.6, 1.6, 1.0], [-7.0, 2.6, 1.1], [8.2, -1.0, 1.0], [-8.4, -1.0, 1.0]], 40, 4.2)
	_clouds()
	_terrain()


func water_args() -> Array:
	return [Vector3(2.0 * half + 0.02, 0.02, near_z - FAR_Z), Vector3(0, water_y - 0.01, (near_z + FAR_Z) / 2.0), Color("6A8C88")]


# ---------------------------------------------------------------- the river

func _wall_iron() -> void:
	for side in [-1.0, 1.0]:
		for z in [-5.2, -3.9, -2.6, 1.6, 3.0, 4.4]:
			buttress(side, z, 1.02)
		for z in [-3.2, -1.6, 1.0, 2.3, 3.7]:
			tie_plate(side, z, -0.32)
		for z in [-4.5, -2.0, 0.8, 2.7, 4.0]:
			mooring_ring(side, z, -0.6)
		chained_bollards(side, 0.62, 8)
		quay_ladder(side, -1.3 if side > 0.0 else 2.0)
		drain(side, -2.1, -0.5)
	drain(1.0, 2.6, -0.5)
	railings(Vector3(half + 0.1, TOP, -0.55), Vector3(half + 0.1, TOP, -1.15), 0.16)
	railings(Vector3(half + 0.1, TOP, -1.45), Vector3(half + 0.1, TOP, -5.9), 0.16)
	railings(Vector3(-half - 0.1, TOP, -0.55), Vector3(-half - 0.1, TOP, -5.9), 0.16)


## What is left of a pier of the old bridge: a stone block with a point up and
## down the stream, broken off low; across the bridge it keeps inside the
## simulation's outline, its top the anchor.
func _stump(cx: float, top: float, hw: float) -> void:
	var w := hw * 0.94
	var foot := water_y - 0.06
	var pts := [Vector2(-w, 0.62), Vector2(0, 1.0), Vector2(w, 0.62), Vector2(w, -0.62), Vector2(0, -1.0), Vector2(-w, -0.62)]
	start()
	for k in 6:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % 6]
		var d := b - a
		var along := Vector3(d.x, 0, d.y).normalized()
		var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		if absf(along.z) > 0.99:
			out = Vector3(signf(a.x), 0, 0)
		else:
			out = Vector3(along.z, 0, -along.x)
			if out.dot(Vector3(a.x + b.x, 0, a.y + b.y)) < 0.0:
				out = -out
		var wet := func(_x: float, y: float, c: Color) -> Color:
			return c.lerp(Color("4E5A36"), 0.75 * smoothstep(0.17, 0.05, y))
		bricks(Vector3(cx + a.x, foot, a.y), along, out, d.length(), top - foot, 1.0, Vector2(0.2, 0.07), SANDSTONE, "7A6E5A", wet)
		tri3(Vector3(cx, top, 0), Vector3(cx + a.x, top, a.y), Vector3(cx + b.x, top, b.y), Vector3.UP, Color("A3967C"))
	done()
	# Its broken top: stones standing where the next course was, rubble core.
	for k in 34:
		var z := rng.randf_range(-0.85, 0.85)
		var lim := w * (1.0 if absf(z) < 0.6 else (1.0 - absf(z)) / 0.4) - 0.05
		var x := rng.randf_range(-lim, lim)
		var near := absf(z) < 0.42
		var s := Vector3(rng.randf_range(0.06, 0.15), 0.02 if near else rng.randf_range(0.04, 0.13), rng.randf_range(0.06, 0.16))
		box(s, Vector3(cx + x, top + s.y * 0.4 - (0.012 if near else 0.0), z), SANDSTONE[k % 4] if k % 4 else "8E8270", rng.randf() * TAU)
	for k in 3:
		m._box(Vector3(0.2, 0.12, 0.17), Transform3D(Basis(Vector3(rng.randf(), rng.randf(), 0.4).normalized(), rng.randf_range(-0.5, 0.5)), Vector3(cx + rng.randf_range(-0.07, 0.07), top + 0.05, [-0.66, 0.6, 0.76][k])), SANDSTONE[k])
	for k in 5:
		weeds(Vector3(cx + rng.randf_range(-0.1, 0.1), top, [-0.7, -0.56, 0.56, 0.68, 0.8][k]), 0.9)
	# Fallen blocks round the foot.
	for k in 8:
		var a := rng.randf() * TAU
		var p := Vector3(cx + cos(a) * (w + 0.09), water_y - 0.015, sin(a) * 1.02)
		if absf(p.z) < 0.45:
			p.z = signf(p.z + 0.01) * rng.randf_range(0.5, 0.95)
		m._box(Vector3(0.17, 0.11, 0.14), Transform3D(Basis(Vector3(rng.randf(), 0.6, rng.randf()).normalized(), rng.randf() * TAU), p), ["8E8270", "7A6E5A", "9C907A"][k % 3])
	gull(Vector3(cx + 0.02, top + 0.06, 0.72 if cx > 0.0 else -0.72), 0.5 if cx > 0.0 else 2.4)


## Iron of the bridge that fell, rusting in the water.
func _wreck() -> void:
	for q in [[-0.2, -1.5, 0.5, 0.35, 1.1], [0.15, -1.75, 2.2, 0.5, 0.8], [-0.35, 1.9, 1.2, 0.28, 0.9]]:
		var r := Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, q[3])
		var c := Vector3(q[0], water_y + 0.02, q[1])
		for s in [-0.07, 0.07]:
			m._box(Vector3(q[4], 0.025, 0.03), Transform3D(r, c + r * Vector3(0, s, 0)), "7A4632")
		for k in 6:
			m._box(Vector3(0.014, 0.17, 0.012), Transform3D(r * Basis(Vector3.BACK, 0.6 if k % 2 else -0.6), c + r * Vector3(lerpf(-q[4] * 0.42, q[4] * 0.42, k / 5.0), 0, 0)), "8A5238")


## Mud along the foot of the walls at low tide: humps, stakes, a dead boat.
func _mud() -> void:
	start()
	for side in [-1.0, 1.0]:
		for part in [[-6.0, -0.75], [0.8, 5.6]]:
			var z: float = part[0]
			var prev := []
			while z <= part[1] + 0.01:
				var end := minf(smoothstep(part[0], part[0] + 0.5, z), smoothstep(part[1], part[1] - 0.5, z))
				var w := (0.3 + 0.22 * noise.get_noise_2d(z * 2.6, side * 30.0)) * end
				var row := []
				for j in 5:
					var t := j / 4.0
					row.append(Vector3(side * (half - w * t * 1.5), water_y + 0.11 * end * (1.0 - t * t) - 0.012 * t + 0.01 * noise.get_noise_2d(z * 12.0, t * 40.0), z))
				if not prev.is_empty():
					for j in 4:
						var col := tint(Color(MUD[(j + int(z * 10.0)) % 3]), rng.randf_range(0.94, 1.05))
						tri3(prev[j], prev[j + 1], row[j + 1], Vector3(-side * 0.25, 1, 0).normalized(), col)
						tri3(prev[j], row[j + 1], row[j], Vector3(-side * 0.25, 1, 0).normalized(), tint(col, 0.96))
				prev = row
				z += 0.16
	done()
	for k in 16:
		var side := 1.0 if k % 2 else -1.0
		var z := -3.0 - 0.17 * (k / 2) if k < 10 else 2.2 + 0.2 * (k / 2)
		var l := rng.randf_range(0.18, 0.42)
		m._cyl(0.02, l, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(side * (half - 0.36), water_y + l / 2.0 - 0.06, z)), "4A3C30", 6)
	# A rowing boat's ribs.
	var b := Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.3)
	var c := Vector3(half - 0.3, water_y + 0.05, 3.1)
	for k in 7:
		for s in [-1.0, 1.0]:
			var w := 0.11 * sin(PI * (k + 0.8) / 7.6)
			beam(c + b * Vector3(0, 0, -0.35 + k * 0.115), c + b * Vector3(s * w, 0.1 + 0.02 * (k % 2), -0.35 + k * 0.115), 0.008, "5A4838", 4)
	m._box(Vector3(0.03, 0.025, 0.8), Transform3D(b, c), "4A3C30")
	for q in [[-1.66, 1.4], [-1.72, 1.62], [1.6, -1.6], [1.5, 4.0]]:
		gull(Vector3(q[0], water_y + 0.07, q[1]), rng.randf() * TAU)
	for q in [[-0.7, 1.3, -3.0], [0.9, 1.55, -4.2], [1.2, 1.15, -5.0]]:
		gull(Vector3(q[0], q[1], q[2]), rng.randf() * TAU, true)


## A sailing barge on the mud upstream, rust-red sails brailed up.
func _barge() -> void:
	var yaw := 0.06
	var p := Vector3(-half + 0.62, water_y + 0.02, -3.4)
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	hull(xf, 2.5, 0.62, 0.27, "2A2A2C", [[0.2, "C9A24A"], [0.34, "3B5A46"]], 0.75, 0.7, 0.07)
	deck_in(xf, 2.5, 0.62, 0.2, "A88A5E", 0.75, 0.7, 0.75)
	for q in [[-0.1, 0.9], [0.62, 0.4]]:
		m._box(Vector3(0.36, 0.07, q[1]), xf * Transform3D(Basis(), Vector3(0, 0.235, q[0])), "6E5540")
		m._box(Vector3(0.33, 0.02, q[1] - 0.03), xf * Transform3D(Basis(), Vector3(0, 0.275, q[0])), "4E6A56")
	m._box(Vector3(0.3, 0.1, 0.26), xf * Transform3D(Basis(), Vector3(0, 0.26, -0.85)), "8E5A3A")
	beam(xf * Vector3(0, 0.28, -1.02), xf * Vector3(0.1, 0.4, -1.14), 0.01, "5A4434", 4)
	var mt := xf * Vector3(0, 1.75, 0.42)
	beam(xf * Vector3(0, 0.2, 0.42), mt, 0.026, "9A7448", 6)
	beam(mt, mt + Vector3(0, 0.5, 0), 0.014, "9A7448", 5)
	var sp := xf * Vector3(0.06, 1.95, -0.65)
	beam(xf * Vector3(0, 0.35, 0.4), sp, 0.018, "9A7448", 5)
	# The sail, gathered against the mast and under the sprit.
	for k in 9:
		var t := k / 8.0
		var a := (xf * Vector3(0, 0.45 + 1.25 * t, 0.36))
		m._ball(Vector3(0.1, 0.24, 0.12 + 0.05 * sin(t * 9.0)), a, ["9A4630", "A85238", "8E3E2A"][k % 3])
	for k in 15:
		var t := k / 14.0
		m._ball(Vector3(0.09, 0.17, 0.17), (xf * Vector3(0.03, 0.55, 0.3)).lerp(sp - Vector3(0, 0.1, 0), t * 0.9 + 0.06), ["A85238", "9A4630", "8E3E2A"][k % 3])
	for s in [-1.0, 1.0]:
		for k in 3:
			beam(xf * Vector3(s * 0.29, 0.28, 0.25 + k * 0.12), mt, 0.004, "3A3430", 3)
	beam(mt + Vector3(0, 0.45, 0), xf * Vector3(0, 0.3, 1.25), 0.004, "3A3430", 3)
	beam(sp, xf * Vector3(0.2, 0.25, -1.1), 0.003, "3A3430", 3)
	m._box(Vector3(0.004, 0.06, 0.16), xf * Transform3D(Basis(), Vector3(0, 2.2, 0.34)), "C8302A", true, false)
	label("ANNIE  OF  FAIRHAVEN", xf * Vector3(0.02, 0.15, -1.262), xf.basis * Vector3.FORWARD, 18, Color("F2E6C4"))
	worker(xf * Vector3(0.18, 0.21, 0.95), 0.8, "3F4A5C")
	for z in [1.15, -1.1]:
		var a := xf * Vector3(-0.2, 0.28, z)
		var b := Vector3(-half + 0.0, TOP + 0.02, p.z + z * 1.5)
		beam(a, b, 0.005, "C9B27E", 4)


# ---------------------------------------------------------------- the left bank

func _works_paving() -> void:
	start()
	paving(Rect2(-half - 3.1, -5.9, 2.97, 5.42), TOP + 0.002, Vector2(0.15, 0.1), ["6E6660", "776F68", "655E59", "7F766C"], "4E4843", 0.06)
	paving(Rect2(half + 0.13, -5.9, 3.0, 5.42), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.05)
	paving(Rect2(half + 0.13, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.095, 0.065), SETT, "5C5750", 0.08)
	paving(Rect2(-half - 2.03, 0.46, 1.9, 2.1), TOP + 0.002, Vector2(0.2, 0.15), FLAG, "857B69", 0.06)
	done(true)


## Two blast furnaces: brick stacks banded with iron on arched stone bases, a
## charging gallery at the top with its hoist, flame at the throat, the
## blowing engine's house and stoves behind.
func _furnaces() -> void:
	var at := [Vector3(-3.5, TOP, -3.7), Vector3(-5.0, TOP, -3.9)]
	for f in at.size():
		var c: Vector3 = at[f]
		box(Vector3(1.0, 0.55, 1.0), c + Vector3(0, 0.275, 0), "8A7E68")
		start()
		for q in [[Vector3(-0.5, 0, 0.504), Vector3.RIGHT, Vector3.BACK], [Vector3(0.504, 0, 0.5), Vector3.FORWARD, Vector3.RIGHT], [Vector3(-0.504, 0, -0.5), Vector3.BACK, Vector3.LEFT]]:
			bricks(c + q[0], q[1], q[2], 1.0, 0.55, 1.0, Vector2(0.16, 0.08), SANDSTONE, "7A6E5A")
			arch_hole(c + q[0] + q[1] * 0.5, 0.42, 0.42, q[2], "AA9674")
		# The tapping arch's glow.
		quad(c + Vector3(-0.13, 0, 0.522), Vector3(0.26, 0, 0), Vector3(0, 0.2, 0), Vector3.BACK, Color(HOT[2]))
		quad(c + Vector3(-0.07, 0, 0.525), Vector3(0.14, 0, 0), Vector3(0, 0.12, 0), Vector3.BACK, Color(HOT[0]))
		done()
		box(Vector3(1.08, 0.05, 1.08), c + Vector3(0, 0.57, 0), "BCA886")
		var prof := [[0.58, 0.36], [0.85, 0.45], [1.15, 0.42], [1.5, 0.36], [1.9, 0.3]]
		for k in prof.size() - 1:
			var y0: float = prof[k][0]
			var y1: float = prof[k + 1][0]
			cyl(prof[k][1], y1 - y0, c + Vector3(0, (y0 + y1) / 2.0, 0), tint(Color("93503F"), 1.0 - 0.06 * k).to_html(false), 12, prof[k + 1][1])
		for k in 8:
			var y := 0.68 + k * 0.16
			var rr := 0.0
			for j in prof.size() - 1:
				if y >= prof[j][0] and y <= prof[j + 1][0]:
					rr = lerpf(prof[j][1], prof[j + 1][1], (y - prof[j][0]) / (prof[j + 1][0] - prof[j][0]))
			cyl(rr + 0.012, 0.022, c + Vector3(0, y, 0), IRON, 12)
		# The blast main round it, and its pipes in.
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			beam(c + Vector3(cos(a0) * 0.52, 0.72, sin(a0) * 0.52), c + Vector3(cos(a1) * 0.52, 0.72, sin(a1) * 0.52), 0.032, "4A4E52", 6)
			if k % 3 == 0:
				beam(c + Vector3(cos(a0) * 0.52, 0.7, sin(a0) * 0.52), c + Vector3(cos(a0) * 0.4, 0.6, sin(a0) * 0.4), 0.02, "4A4E52", 5)
		# The gallery at the top, the throat and its flame.
		cyl(0.46, 0.035, c + Vector3(0, 1.9, 0), "3A3F44", 12)
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			beam(c + Vector3(cos(a0) * 0.44, 2.05, sin(a0) * 0.44), c + Vector3(cos(a1) * 0.44, 2.05, sin(a1) * 0.44), 0.007, IRON, 4)
			beam(c + Vector3(cos(a0) * 0.44, 1.9, sin(a0) * 0.44), c + Vector3(cos(a0) * 0.44, 2.05, sin(a0) * 0.44), 0.006, IRON, 4)
		cyl(0.24, 0.3, c + Vector3(0, 2.05, 0), "7A4436", 10, 0.22)
		cyl(0.2, 0.02, c + Vector3(0, 2.2, 0), HOT[1], 10)
		for k in 6:
			var a := TAU * k / 6.0
			cyl(0.07, 0.22 + 0.06 * (k % 3), c + Vector3(cos(a) * 0.09, 2.3, sin(a) * 0.09), HOT[k % 4], 5, 0.005)
		_smoke_plume(c + Vector3(0, 2.4, 0), 0.2)
	# The bridge between their tops and the hoist tower.
	box(Vector3(1.5, 0.03, 0.22), (at[0] + at[1]) / 2.0 + Vector3(0, 1.9, 0), "5A4434")
	railings((at[0] + Vector3(-0.4, 1.91, 0.1)), (at[1] + Vector3(0.4, 1.91, 0.3)), 0.13, 0.1)
	var hx := -2.72
	for q in [[-0.15, -0.15], [0.15, -0.15], [-0.15, 0.15], [0.15, 0.15]]:
		beam(Vector3(hx + q[0], TOP, -4.5 + q[1]), Vector3(hx + q[0], TOP + 2.25, -4.5 + q[1]), 0.018, IRON, 4)
	for k in 7:
		var y := TOP + 0.3 * k
		for s in [-0.15, 0.15]:
			beam(Vector3(hx - 0.15, y, -4.5 + s), Vector3(hx + 0.15, y + 0.3, -4.5 + s), 0.008, IRON, 4)
			beam(Vector3(hx + s, y, -4.65), Vector3(hx + s, y + 0.3, -4.35), 0.008, IRON, 4)
	box(Vector3(0.4, 0.2, 0.4), Vector3(hx, TOP + 2.33, -4.5), "6E4E34")
	m._cyl(0.34, 0.16, Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(hx, TOP + 2.5, -4.5)), ROOF, 4, 0.03)
	box(Vector3(0.22, 0.2, 0.22), Vector3(hx, TOP + 1.1, -4.5), "8A4A38")
	box(Vector3(0.7, 0.03, 0.22), Vector3(hx - 0.35, TOP + 1.9, -4.25), "5A4434")
	# Hot-blast stoves: iron cylinders with domed tops.
	for k in 3:
		var p := Vector3(-6.3 + k * 0.62, TOP, -5.3)
		cyl(0.26, 1.35, p + Vector3(0, 0.67, 0), ["6A5A54", "74625A", "66564F"][k], 10)
		sph(Vector3(0.52, 0.3, 0.52), p + Vector3(0, 1.35, 0), "5C4E48", 10)
		for y in [0.3, 0.7, 1.1]:
			cyl(0.27, 0.018, p + Vector3(0, y, 0), IRON, 10)
		beam(p + Vector3(0, 0.95, 0.26), p + Vector3(0.1, 0.95, 0.75), 0.04, "4A4E52", 6)
	beam(Vector3(-6.4, TOP + 0.95, -4.55), Vector3(-4.3, TOP + 0.95, -4.55), 0.05, "4A4E52", 6)
	block(Vector3(-7.4, TOP, -4.2), 1.5, 1.1, 2, 0.5, 0.0, 4, 3, "fr", 0.4, [], 0.35, Vector2(0.2, 0.34))
	stack(Vector3(-6.6, TOP, -6.1), 3.3, 0.18)


## The pig bed: iron run out of the furnace into moulds in the sand.
func _pig_bed() -> void:
	var x0 := -4.1
	var x1 := -2.45
	var z0 := -3.0
	var z1 := -1.15
	start()
	quad(Vector3(x0, TOP + 0.008, z0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, z1 - z0), Vector3.UP, Color("4A3F36"))
	for k in 90:
		quad(Vector3(rng.randf_range(x0, x1 - 0.1), TOP + 0.01, rng.randf_range(z0, z1 - 0.06)), Vector3(rng.randf_range(0.05, 0.14), 0, 0), Vector3(0, 0, 0.05), Vector3.UP, Color(["564A3E", "40362E", "5E5044"][k % 3]))
	# The runner down the middle from the furnace, its sows and pigs.
	var rx := -3.5
	quad(Vector3(rx - 0.03, TOP + 0.016, z0 - 0.3), Vector3(0.06, 0, 0), Vector3(0, 0, z1 - z0 + 0.1), Vector3.UP, Color(HOT[0]))
	for s in 4:
		var z := z0 + 0.22 + s * 0.44
		var hot: String = HOT[s]
		quad(Vector3(x0 + 0.1, TOP + 0.015, z), Vector3(x1 - x0 - 0.2, 0, 0), Vector3(0, 0, 0.035), Vector3.UP, Color(hot))
		for k in 17:
			var x := x0 + 0.13 + k * 0.085
			if absf(x - rx) < 0.05:
				continue
			quad(Vector3(x, TOP + 0.015, z + 0.045), Vector3(0.04, 0, 0), Vector3(0, 0, 0.27), Vector3.UP, Color(hot).lerp(Color("8A3A24"), 0.12 * (k % 3)))
	done()
	for q in [[x0 - 0.04, 0.0], [x1 + 0.04, 0.0]]:
		box(Vector3(0.07, 0.05, z1 - z0), Vector3(q[0], TOP + 0.025, (z0 + z1) / 2.0), "6E6052")
	# Cold pigs stacked crosswise.
	for q in [[-2.3, -1.0, 5], [-4.55, -1.6, 6]]:
		for lv in q[2]:
			for k in 5:
				var o := -0.13 + k * 0.065
				box(Vector3(0.32, 0.035, 0.045) if lv % 2 == 0 else Vector3(0.045, 0.035, 0.32), Vector3(q[0] + (0.0 if lv % 2 == 0 else o), TOP + 0.02 + lv * 0.037, q[1] + (o if lv % 2 == 0 else 0.0)), ["5A5450", "66605A", "4E4844"][(lv + k) % 3])


# ---------------------------------------------------------------- the right bank

## The rolling mill: a long iron-roofed shed, open along the front, furnaces
## glowing inside, a row of their chimneys behind.
func _rolling_mill() -> void:
	var x0 := 3.2
	var x1 := 6.6
	var z0 := -5.6
	var z1 := -3.9
	var wh := 0.85
	box(Vector3(x1 - x0, wh, 0.06), Vector3((x0 + x1) / 2.0, TOP + wh / 2.0, z0), "5A3A30")
	box(Vector3(0.06, wh, z1 - z0), Vector3(x1, TOP + wh / 2.0, (z0 + z1) / 2.0), "7E4437")
	box(Vector3(x1 - x0, 0.01, z1 - z0), Vector3((x0 + x1) / 2.0, TOP + 0.006, (z0 + z1) / 2.0), "3E3833", 0.0, false)
	start()
	bricks(Vector3(x0 - 0.034, TOP, z0), Vector3.BACK, Vector3.LEFT, 0.55, wh, 0.6, Vector2(0.11, 0.045))
	# The furnaces along the back: doors white-hot, their light on the floor.
	for k in 4:
		var x := x0 + 0.5 + k * 0.82
		quad(Vector3(x - 0.2, TOP, z0 + 0.04), Vector3(0.4, 0, 0), Vector3(0, 0.45, 0), Vector3.BACK, Color("6A4A3A"))
		quad(Vector3(x - 0.11, TOP + 0.08, z0 + 0.05), Vector3(0.22, 0, 0), Vector3(0, 0.2, 0), Vector3.BACK, Color(HOT[1]))
		quad(Vector3(x - 0.07, TOP + 0.1, z0 + 0.055), Vector3(0.14, 0, 0), Vector3(0, 0.13, 0), Vector3.BACK, Color(HOT[0]))
		quad(Vector3(x - 0.24, TOP + 0.014, z0 + 0.06), Vector3(0.48, 0, 0), Vector3(0, 0, 0.5), Vector3.UP, Color("8A4A2A"))
	done()
	for k in 5:
		var x := lerpf(x0, x1, k / 4.0)
		cyl(0.03, wh, Vector3(x, TOP + wh / 2.0, z1), IRON_GREEN, 8)
		cyl(0.05, 0.05, Vector3(x, TOP + 0.025, z1), IRON_GREEN, 8)
		for s in [-1.0, 1.0]:
			if (k > 0 or s > 0.0) and (k < 4 or s < 0.0):
				beam(Vector3(x, TOP + wh - 0.18, z1), Vector3(x + s * 0.2, TOP + wh, z1), 0.012, IRON_GREEN, 4)
		beam(Vector3(x, TOP + wh, z0), Vector3(x, TOP + wh, z1), 0.014, IRON, 4)
	box(Vector3(x1 - x0 + 0.1, 0.07, 0.05), Vector3((x0 + x1) / 2.0, TOP + wh + 0.02, z1), IRON_GREEN)
	var mid := (z0 + z1) / 2.0
	var half_d := (z1 - z0) / 2.0
	var roof := ["7A6258", "6E564C", "846A5C"]
	start()
	for s in [-1.0, 1.0]:
		var n := Vector3(0, half_d, s * 0.42).normalized()
		for k in 26:
			for j in 3:
				var a := Vector3(x0 - 0.1 + k * (x1 - x0 + 0.2) / 26.0, TOP + wh + 0.05, mid + s * (half_d + 0.08))
				var up := Vector3(0, 0.42, -s * (half_d + 0.08))
				quad(a + up * j / 3.0, Vector3((x1 - x0 + 0.2) / 26.0 - 0.006, 0, 0), up * 0.325, n, tint(Color(roof[(k * 7 + j * 5) % 3]), rng.randf_range(0.92, 1.06)))
	done().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	box(Vector3(x1 - x0 - 0.3, 0.12, 0.3), Vector3((x0 + x1) / 2.0, TOP + wh + 0.5, mid), "5A4A42")
	m._box(Vector3(x1 - x0 - 0.2, 0.025, 0.42), Transform3D(Basis(), Vector3((x0 + x1) / 2.0, TOP + wh + 0.57, mid)), "6E564C")
	name_band("FAIRHAVEN  IRON  WORKS", Vector3((x0 + x1) / 2.0 - 0.3, TOP + wh - 0.06, z1 + 0.07), Vector3.BACK, 2.3, 70, 0.12)
	# The rolls: two iron frames, a red-hot rail coming through.
	for x in [4.3, 4.75]:
		for s in [-0.16, 0.16]:
			box(Vector3(0.08, 0.42, 0.1), Vector3(x, TOP + 0.21, -4.5 + s), "3A4A44")
		for y in [0.14, 0.24, 0.34]:
			cyl(0.045, 0.3, Vector3(x, TOP + y, -4.5), "8A8C8C", 8, -1.0, Basis(Vector3.RIGHT, PI / 2.0))
	m._box(Vector3(1.9, 0.028, 0.035), Transform3D(Basis(Vector3.UP, 0.04), Vector3(4.35, TOP + 0.19, -4.46)), HOT[2])
	m._box(Vector3(1.0, 0.03, 0.037), Transform3D(Basis(Vector3.UP, 0.04), Vector3(4.6, TOP + 0.19, -4.47)), HOT[1])
	cyl(0.34, 0.07, Vector3(5.5, TOP + 0.36, -4.5), "3A3F44", 14, -1.0, Basis(Vector3.BACK, PI / 2.0))
	for k in 5:
		stack(Vector3(3.5 + k * 0.72, TOP, -6.0), 1.9 + 0.12 * (k % 2), 0.1, k % 2 == 0, 6)


func _right_yard() -> void:
	# Two tracks along the yard; the works' engine with rails and ore.
	track(Vector3(2.75, TOP, -5.9), Vector3(2.75, TOP, -0.65))
	track(Vector3(3.5, TOP, -3.2), Vector3(7.5, TOP, -3.2))
	tank_engine(Vector3(2.75, TOP + 0.02, -1.55), -PI / 2.0, "2E5E46")
	wagon(Vector3(2.75, TOP + 0.02, -2.28), PI / 2.0, "rails", "5A5450")
	wagon(Vector3(2.75, TOP + 0.02, -2.86), PI / 2.0, "ore")
	wagon(Vector3(2.75, TOP + 0.02, -3.44), PI / 2.0, "ore", "5E6A5A")
	for k in 3:
		wagon(Vector3(4.6 + k * 0.6, TOP + 0.02, -3.2), 0.0, ["coal", "", "coal"][k], ["8A4A38", "5A5450", "8A4A38"][k])
	# Rails stacked for shipping, red with rust.
	for q in [[3.75, -1.2], [3.75, -1.85]]:
		for lv in 4:
			for k in 7:
				box(Vector3(1.15, 0.022, 0.022), Vector3(q[0] + 0.01 * (k % 3), TOP + 0.035 + lv * 0.042, q[1] - 0.15 + k * 0.05), ["8A5238", "7A4632", "9A6446"][(lv + k) % 3])
			for s in [-0.4, 0.4]:
				box(Vector3(0.04, 0.02, 0.4), Vector3(q[0] + s, TOP + 0.014 + lv * 0.042, q[1]), "6E5540", 0.0, false)
	hand_crane(Vector3(2.3, TOP, -3.6), Vector3(-0.66, 0.98, 0.1), "crate")
	coal_heap(Vector3(5.2, TOP, -2.35), 0.8)
	gasholder(Vector3(8.0, TOP, -4.0))


## The train on the viaduct: it crosses while a test runs.
func _train() -> void:
	var y := VIA_TOP + 0.01
	var z := VIA_Z - 0.25
	for s in [-0.095, 0.095]:
		box(Vector3(16.0, 0.015, 0.014), Vector3(0, y + 0.01, z + s), "9A9C9A", 0.0, false)
	var before: int = m.get_child_count()
	var x := -2.4
	tank_engine(Vector3(x, y + 0.02, z), 0.0, "8E2A22")
	for k in 7:
		wagon(Vector3(x - 0.72 - k * 0.57, y + 0.02, z), 0.0, ["coal", "ore", "coal", "rails"][k % 4], ["8A4A38", "5E6A5A", "5A5450"][k % 3])
	group(before, Vector3(x, y, z), "glide", Vector4(0.34, 0, 0, 24.0))


# ---------------------------------------------------------------- in front

func _front_left() -> void:
	# A slag heap, and castings waiting: pipes, girders, a flywheel half.
	for k in 26:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.55
		m._box(Vector3.ONE * rng.randf_range(0.1, 0.22), Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), a), Vector3(-4.1 + cos(a) * r, TOP + maxf(0.02, 0.3 - r * 0.5), 1.6 + sin(a) * r)), ["6A6664", "5A5654", "7A7470", "4E5658"][k % 4])
	for k in 6:
		var row := 0 if k < 3 else (1 if k < 5 else 2)
		var i: int = [0, 1, 2, 0, 1, 0][k]
		var pc := Vector3(-2.9, TOP + 0.065 + row * 0.11, 1.0 + (i + row * 0.5) * 0.13)
		cyl(0.063, 0.95, pc, "4E4A48", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		cyl(0.074, 0.05, pc + Vector3(0.47, 0, 0), "4E4A48", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
		cyl(0.046, 0.96, pc, "1C1B1E", 10, -1.0, Basis(Vector3.BACK, PI / 2.0))
	for k in 3:
		for y in [0.02, 0.12]:
			box(Vector3(1.1, 0.014, 0.07), Vector3(-2.9, TOP + y, 1.85 + k * 0.11), "7A4632")
		box(Vector3(1.1, 0.1, 0.014), Vector3(-2.9, TOP + 0.07, 1.85 + k * 0.11), "8A5238")
	gas_lamp(Vector3(-3.85, TOP, 0.68))
	barrel(Vector3(-2.35, TOP, 0.72), 1.0)
	barrel(Vector3(-2.47, TOP, 0.76), 1.0)


func _front_right() -> void:
	# The harbour office's anchor, chain and buoys; crates for the barge.
	var c := Vector3(2.95, TOP, 1.35)
	beam(c + Vector3(-0.3, 0.05, 0), c + Vector3(0.3, 0.12, 0.05), 0.025, IRON, 6)
	for s in [-1.0, 1.0]:
		beam(c + Vector3(-0.3, 0.05, 0), c + Vector3(-0.16, 0.05 + 0.02, s * 0.2), 0.024, IRON, 5)
		beam(c + Vector3(0.26, 0.11, 0.04), c + Vector3(0.26, 0.11, 0.04) + Vector3(0, 0.06 * s, 0.16 * s), 0.014, "5A4434", 5)
	for k in 12:
		m._box(Vector3(0.055, 0.018, 0.034), Transform3D(Basis(Vector3.UP, k * 0.5) * Basis(Vector3.RIGHT, (k % 2) * 0.8), c + Vector3(0.36 + 0.035 * k, 0.015, 0.06 + 0.07 * sin(k * 0.7))), "3A3F44")
	for q in [[2.4, 1.0, "B5302A"], [2.55, 1.25, "3B5A46"]]:
		sph(Vector3(0.2, 0.17, 0.2), Vector3(q[0], TOP + 0.085, q[1]), q[2], 10)
		cyl(0.02, 0.14, Vector3(q[0], TOP + 0.2, q[1]), IRON, 6)
	for k in 5:
		crate(Vector3(2.4 + 0.19 * (k % 3), TOP + 0.136 * (k / 3), 2.05), 0.17, rng.randf_range(-0.1, 0.1))
	for k in 3:
		barrel(Vector3(3.15 + k * 0.125, TOP, 2.0), 1.0)
	gas_lamp(Vector3(2.85, TOP, 0.68))


func _people() -> void:
	for w in [[-2.75, -1.0, -2.6, "8A8074", false, false], [-3.2, -1.02, 2.9, "4A4038", false, false], [-4.25, -2.6, 1.2, "8A8074", false, false], [-2.3, -2.2, -1.4, "5C4A3A", false, true],
			[3.25, -1.5, 1.2, "5C4A3A", false, false], [2.45, -1.2, 1.5, "3C4238", false, false], [3.9, -4.15, 2.6, "B0A48C", false, false], [5.1, -4.2, 2.9, "8A8074", false, false],
			[4.4, -0.65, -0.4, "7A4A52", true, false], [-3.4, -0.65, 1.4, "5C4A3A", false, false], [2.75, 1.6, 2.4, "3F4A5C", false, false], [-3.5, 1.3, 0.6, "4A4038", false, false], [-5.2, -0.63, 1.5, "6E3B36", true, false]]:
		worker(Vector3(w[0], TOP, w[1]), w[2], w[3], w[4], w[5])
	dog(Vector3(3.0, TOP, -0.62), 2.6, "3A342E")
	for p in [[2.4, 0.6], [2.5, 0.66], [-2.6, 0.85], [-2.35, -0.6]]:
		gull(Vector3(p[0], TOP, p[1]), rng.randf() * TAU)
