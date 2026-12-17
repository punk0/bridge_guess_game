## Animals, lotus and limestone towers that more than one of the Mountain
## jungle's river places has.
extends "res://world/jungle_river.gd"

const LIME := ["D5D3C4", "C4C4B6", "E2DFD0", "B4B7AB"]
const LIME_STAIN := ["A08F78", "8C948C", "BBA88A"]


## One limestone tower: sheer sides in tall faces, bands and stains, leaning a
## little, overhanging over its foot; forest on its head and on its ledges.
func _tower(c: Vector3, r: float, hh: float, pale := 0.0, sides := 15) -> void:
	var rows := 8
	var P := func(j: int, kk: int) -> Vector3:
		var k := posmod(kk, sides)
		var t := float(j) / rows
		var a := TAU * (k + 0.5 * (j % 2)) / sides
		var w := 1.0 + 0.1 * sin(t * 7.0 + c.x * 3.0) - 0.3 * t * t - 0.14 * pow(t, 8.0) - 0.12 * exp(-t * 14.0)
		w *= 0.86 + 0.22 * noise.get_noise_2d(k * 2.3 + c.x * 9.0, t * 3.0 + c.z * 5.0) + 0.1 * sin(k * 2.4 + c.x)
		if j == rows:
			w *= 0.5
		return c + Vector3(cos(a) * r * w + 0.1 * r * t * sin(c.x * 5.0), hh * (t + (0.03 * sin(k * 3.1 + j) if j > 0 and j < rows else 0.0)), sin(a) * r * w * 0.9)
	start()
	var fade := Color("C9DFDC")
	for j in rows:
		for k in sides:
			var o := j % 2
			for t in [[P.call(j, k), P.call(j, k + 1), P.call(j + 1, k + o)], [P.call(j + 1, k), P.call(j + 1, k + 1), P.call(j, k + 1 - o)]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if n.length_squared() < 1e-14:
					continue
				n = n.normalized()
				var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				if n.dot(mid - Vector3(c.x, mid.y, c.z)) < 0.0:
					n = -n
				var col := pick(LIME)
				var st := noise.get_noise_2d(k * 31.0 + c.x * 7.0, mid.y * 1.3)
				if st > 0.08:
					col = col.lerp(pick(LIME_STAIN), 0.75)
				if n.y > 0.35 or noise.get_noise_2d(mid.x * 4.0 + 70.0, mid.y * 5.0) > 0.2:
					col = pick(["6FA050", "5F9048", "80AE58"])
				tri3(t[0], t[1], t[2], n, tint(col, rng.randf_range(0.95, 1.05)).lerp(fade, pale))
	done(true, 2)
	plants(true)
	var greens := []
	for g_ in ["4E8A42", "5F9B49", "72AC52", "3F7A3E"]:
		greens.append(Color(g_).lerp(fade, pale).to_html(false))
	for k in 7:
		var a := k * 2.4
		var q := c + Vector3(cos(a) * r * 0.36 + 0.1 * r * sin(c.x * 5.0), hh * 0.985 + 0.05 * r * sin(k), sin(a) * r * 0.34)
		crown(q, Vector3(0.78, 0.55, 0.75) * r, greens, 3, 7)
	for k in 5:
		var a := rng.randf_range(0.1, 3.0)
		var t := rng.randf_range(0.15, 0.85)
		crown(c + Vector3(cos(a) * r * 0.7 * (1.0 - 0.34 * t * t), hh * t, sin(a) * r * 0.6 * (1.0 - 0.34 * t * t)), Vector3(0.28, 0.24, 0.26) * r, greens, 4, 6)
	for k in 12:
		var a := TAU * k / 12.0
		crown(c + Vector3(cos(a) * r * 1.05, 0.12 * r, sin(a) * r * 1.0), Vector3(0.6, 0.45, 0.5) * minf(r, 1.1), greens, 2, 7)
	plants_done()


## An Asian elephant, heading along +x before turning: domed head, small ears,
## a humped back. `spray`: the trunk is up, water falling from it.
func elephant(p: Vector3, yaw: float, s := 1.0, spray := false) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("8D8A90")
	var pink := Color("C3A29C")
	start()
	tube([Vector3(-0.31, 0.36, 0), Vector3(-0.2, 0.4, 0), Vector3(-0.02, 0.43, 0), Vector3(0.16, 0.41, 0)], [0.12, 0.175, 0.19, 0.14], xf, [c, tint(c, 1.06), c], 9)
	lump(Vector3(0.25, 0.27, 0.23), Transform3D(xf.basis, xf * Vector3(0.29, 0.48, 0)), tint(c, 1.04), 9, 6)
	for sg in [-1.0, 1.0]:
		lump(Vector3(0.13, 0.13, 0.11), Transform3D(xf.basis, xf * Vector3(0.28, 0.575, 0.045 * sg)), tint(c, 1.07), 7, 4)
		# The ear, hanging, pink at its edge.
		var e := [Vector3(0.245, 0.55, 0.105 * sg), Vector3(0.14, 0.53, 0.17 * sg), Vector3(0.125, 0.41, 0.18 * sg), Vector3(0.2, 0.36, 0.14 * sg), Vector3(0.265, 0.44, 0.11 * sg)]
		for k in range(1, 4):
			two(xf * e[0], xf * e[k], xf * e[k + 1], tint(c.lerp(pink, 0.18 * k), 0.94))
		lump(Vector3.ONE * 0.018, Transform3D(xf.basis, xf * Vector3(0.375, 0.505, 0.075 * sg)), Color("26242A"), 5, 3)
		for x in [-0.22, 0.13]:
			tube([Vector3(x, 0.34, 0.095 * sg), Vector3(x + 0.012, 0.17, 0.1 * sg), Vector3(x, 0.0, 0.1 * sg)], [0.074, 0.054, 0.056], xf, [c, tint(c, 0.9)], 7)
		tube([Vector3(0.38, 0.42, 0.055 * sg), Vector3(0.44, 0.37, 0.065 * sg), Vector3(0.49, 0.385, 0.065 * sg)], [0.014, 0.011, 0.004], xf, [Color("F2EBDA")], 5)
	if spray:
		tube([Vector3(0.38, 0.47, 0), Vector3(0.48, 0.42, 0), Vector3(0.55, 0.5, 0), Vector3(0.53, 0.64, 0), Vector3(0.46, 0.7, 0)], [0.055, 0.042, 0.032, 0.026, 0.021], xf, [tint(c, 1.02), c.lerp(pink, 0.2)], 7)
		for k in 26:
			var t := float(k % 13) / 12.0
			var sd := 1.0 if k < 13 else 0.55
			var q := Vector3(0.45 - 0.42 * t * sd, 0.73 + 0.42 * t - 0.72 * t * t, (0.05 * sin(k * 2.0)))
			lump(Vector3.ONE * (0.03 - 0.012 * t), Transform3D(xf.basis, xf * q), Color("E8F6F4"), 5, 3)
	else:
		tube([Vector3(0.38, 0.47, 0), Vector3(0.455, 0.36, 0), Vector3(0.465, 0.2, 0), Vector3(0.5, 0.1, 0), Vector3(0.55, 0.09, 0)], [0.055, 0.043, 0.031, 0.024, 0.019], xf, [tint(c, 1.02), c.lerp(pink, 0.14)], 7)
	tube([Vector3(-0.36, 0.42, 0), Vector3(-0.4, 0.3, 0), Vector3(-0.395, 0.19, 0)], [0.016, 0.011, 0.018], xf, [tint(c, 0.9)], 5)
	solid()


## A water monitor: long and low, dark with yellow bands.
func monitor(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var a := Color("4F5A48")
	var b := Color("D9BE5E")
	start()
	tube([Vector3(-0.1, 0.028, 0), Vector3(-0.06, 0.034, 0), Vector3(0.0, 0.036, 0), Vector3(0.05, 0.036, 0), Vector3(0.09, 0.04, 0)], [0.02, 0.028, 0.032, 0.027, 0.018], xf, [a, b, a, b], 7)
	tube([Vector3(0.09, 0.045, 0), Vector3(0.135, 0.06, 0), Vector3(0.175, 0.052, 0)], [0.017, 0.018, 0.008], xf, [a], 6)
	tube([Vector3(-0.1, 0.028, 0), Vector3(-0.17, 0.015, 0.02), Vector3(-0.24, 0.01, 0.0), Vector3(-0.31, 0.008, -0.03)], [0.019, 0.013, 0.009, 0.003], xf, [b, a, b], 6)
	for sg in [-1.0, 1.0]:
		for x in [-0.06, 0.06]:
			tube([Vector3(x, 0.03, 0.02 * sg), Vector3(x + 0.012, 0.024, 0.055 * sg), Vector3(x + 0.025, 0.004, 0.062 * sg)], [0.011, 0.009, 0.008], xf, [a], 5)
	solid()


## A kingfisher: blue back, orange breast, a long red bill.
func kingfisher(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	start()
	tube([Vector3(-0.045, 0.0, 0), Vector3(-0.005, 0.035, 0), Vector3(0.012, 0.07, 0)], [0.01, 0.03, 0.024], xf, [Color("2F8FD0"), Color("3BA2E0")], 7)
	lump(Vector3(0.042, 0.062, 0.044), Transform3D(xf.basis, xf * Vector3(0.018, 0.04, 0)), Color("EE8B34"), 7, 4)
	lump(Vector3(0.052, 0.046, 0.046), Transform3D(xf.basis, xf * Vector3(0.018, 0.095, 0)), Color("2F8FD0"), 7, 4)
	lump(Vector3(0.03, 0.018, 0.03), Transform3D(xf.basis, xf * Vector3(0.03, 0.08, 0)), Color("F8F4E8"), 6, 3)
	tube([Vector3(0.04, 0.095, 0), Vector3(0.105, 0.088, 0)], [0.01, 0.002], xf, [Color("D8432F")], 5)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.009, Transform3D(xf.basis, xf * Vector3(0.034, 0.1, 0.018 * sg)), Color("1E1C20"), 5, 3)
	solid()


## A long-tailed macaque sitting, grey-brown with a pink face; `young`: one
## held at its front.
func macaque(p: Vector3, yaw: float, s := 1.0, young := false) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("A08C70")
	var skin := Color("D9A48C")
	start()
	tube([Vector3(-0.02, 0.02, 0), Vector3(-0.025, 0.08, 0), Vector3(0.0, 0.145, 0), Vector3(0.012, 0.17, 0)], [0.045, 0.054, 0.04, 0.026], xf, [tint(c, 0.95), c], 8)
	lump(Vector3(0.03, 0.09, 0.06), Transform3D(xf.basis, xf * Vector3(0.025, 0.095, 0)), Color("CFC0A4"), 6, 4)
	var q := Vector3(0.025, 0.2, 0)
	lump(Vector3(0.07, 0.07, 0.07), Transform3D(xf.basis, xf * q), tint(c, 1.06), 8, 5)
	lump(Vector3(0.034, 0.05, 0.048), Transform3D(xf.basis, xf * (q + Vector3(0.026, -0.006, 0))), skin, 7, 4)
	lump(Vector3(0.026, 0.024, 0.03), Transform3D(xf.basis, xf * (q + Vector3(0.042, -0.018, 0))), tint(skin, 1.06), 6, 3)
	lump(Vector3(0.03, 0.028, 0.02), Transform3D(xf.basis, xf * (q + Vector3(-0.002, 0.038, 0))), tint(c, 0.8), 5, 3)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.01, Transform3D(xf.basis, xf * (q + Vector3(0.042, 0.006, 0.012 * sg))), Color("221C1C"), 5, 3)
		lump(Vector3(0.012, 0.024, 0.018), Transform3D(xf.basis, xf * (q + Vector3(0.0, 0.002, 0.037 * sg))), skin, 5, 3)
		tube([Vector3(0.005, 0.145, 0.036 * sg), Vector3(0.045, 0.1, 0.054 * sg), Vector3(0.065, 0.055, 0.035 * sg)], [0.016, 0.013, 0.01], xf, [c], 5)
		tube([Vector3(-0.015, 0.035, 0.04 * sg), Vector3(0.055, 0.065, 0.06 * sg), Vector3(0.06, 0.008, 0.052 * sg)], [0.025, 0.019, 0.012], xf, [tint(c, 0.96)], 6)
		lump(Vector3(0.042, 0.014, 0.02), Transform3D(xf.basis, xf * Vector3(0.07, 0.006, 0.052 * sg)), Color("6A5546"), 5, 3)
	tube([Vector3(-0.05, 0.02, 0), Vector3(-0.11, 0.01, 0.03), Vector3(-0.15, -0.04, 0.07), Vector3(-0.14, -0.13, 0.09)], [0.013, 0.011, 0.009, 0.007], xf, [tint(c, 0.85)], 5)
	if young:
		lump(Vector3(0.042, 0.06, 0.045), Transform3D(xf.basis, xf * Vector3(0.07, 0.085, 0)), Color("5E4C40"), 6, 4)
		lump(Vector3(0.042, 0.042, 0.042), Transform3D(xf.basis, xf * Vector3(0.078, 0.128, 0.004)), Color("5E4C40"), 7, 4)
		lump(Vector3(0.02, 0.026, 0.028), Transform3D(xf.basis, xf * Vector3(0.096, 0.126, 0.004)), skin, 6, 3)
	solid()


## An egret on the wing, its neck drawn in and its legs behind.
func egret_flying(p: Vector3, yaw: float, s := 1.0) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("F8F8F2")
	start()
	tube([Vector3(-0.06, 0, 0), Vector3(0.0, 0.005, 0), Vector3(0.05, 0.01, 0)], [0.008, 0.022, 0.014], xf, [c], 6)
	tube([Vector3(0.05, 0.01, 0), Vector3(0.085, 0.015, 0)], [0.01, 0.002], xf, [Color("E9B93C")], 4)
	tube([Vector3(-0.06, 0, 0), Vector3(-0.125, -0.006, 0)], [0.004, 0.003], xf, [Color("3C3A38")], 3)
	for sg in [-1.0, 1.0]:
		var q := []
		for v in [[0.035, 0.0, 0.0], [-0.035, 0.0, 0.0], [0.035, 0.09, 0.045], [-0.03, 0.09, 0.045], [-0.005, 0.19, 0.03]]:
			q.append(xf * Vector3(v[0], 0.01 + v[2], sg * (0.014 + v[1])))
		for t in [[0, 1, 2], [1, 3, 2], [2, 3, 4]]:
			two(q[t[0]], q[t[1]], q[t[2]], c)
	solid()


## A lotus leaf lying on the water: a flat eight-sided plate with its notch.
func _pad(c: Vector3, r: float) -> void:
	var a0 := rng.randf() * TAU
	var col := pick(["4E9048", "62A04E", "3F8246", "79AD53"])
	for k in 8:
		var p0 := c + dir_of(a0 + k * 0.74) * r
		var p1 := c + dir_of(a0 + (k + 1) * 0.74) * r
		tri3(c + Vector3(0, 0.004, 0), p0, p1, Vector3.UP, tint(col, 0.92 + 0.05 * (k % 4)))


func _lotus(p: Vector3, s: float, key: String) -> void:
	tube([p, p + Vector3(0.01, 0.1, 0) * s], [0.006 * s, 0.005 * s], Transform3D.IDENTITY, [Color("5E8F48")], 4)
	var q := p + Vector3(0.01, 0.1, 0) * s
	for ring_ in 2:
		for k in 6:
			var d := dir_of(k * TAU / 6.0 + ring_ * 0.5)
			var e := Vector3(-d.z, 0, d.x)
			var r := (0.05 - 0.02 * ring_) * s
			two(q - e * 0.012 * s, q + e * 0.012 * s, q + d * r + Vector3(0, (0.028 + 0.026 * ring_) * s, 0), tint(Color(key), 1.0 - 0.07 * (k % 2)))
	lump(Vector3(0.02, 0.018, 0.02) * s, at(q + Vector3(0, 0.014 * s, 0)), Color("F0C84A"), 6, 3)


func _same(r: float, n: int) -> Array:
	var out := []
	for k in n:
		out.append(r)
	return out


## A bough that reaches out over the road from a tree behind it, with the
## simulation's hook on it (y over the road, at the gap's edge): heavy rope
## bands and a peg at each rib of the bridge. `from`: where it leaves the trunk.
func hook_bough(side: float, y: float, from: Vector3, bark: Array, r := 0.095) -> void:
	var x := side * (half + 0.085)
	var yy := TOP + y
	var pts := [from, Vector3(lerpf(from.x, x, 0.65), lerpf(from.y, yy, 0.8), lerpf(from.z, -0.36, 0.6)), Vector3(x, yy + 0.01, -0.32), Vector3(x, yy + 0.02, 0.02), Vector3(x + side * 0.02, yy + 0.05, 0.36), Vector3(x + side * 0.07, yy + 0.11, 0.5), Vector3(x + side * 0.15, yy + 0.21, 0.6)]
	start()
	tube(pts, [r * 1.7, r * 1.25, r, r * 0.97, r * 0.92, r * 0.6, r * 0.2], Transform3D.IDENTITY, [Color(bark[0]), Color(bark[1]), Color(bark[2])], 9)
	for z: float in [-0.25, 0.25]:
		for turn in 4:
			var p := []
			for k in 11:
				var a := TAU * k / 10.0
				p.append(Vector3(x + cos(a) * (r + 0.012), yy + 0.018 + sin(a) * (r + 0.012), z - 0.048 + turn * 0.032))
			tube(p, _same(0.018, 11), Transform3D.IDENTITY, [Color("D3B67C"), Color("BE9F66")], 5)
		tube([Vector3(x, yy, z), Vector3(side * (half - 0.015), yy, z)], [0.036, 0.027], Transform3D.IDENTITY, [Color("6E4E32"), Color("8A6642")], 7)
	solid()
	plants()
	for k in 9:
		leaf(Vector3(x + side * 0.12, yy + 0.16 + 0.012 * (k % 4), 0.54 + 0.012 * k), dir_of(k * 2.4), 0.15, 0.036, 0.5, 0.9, pick(LEAF_LIGHT + ["4F9040"]), 3)
	plants_done()
