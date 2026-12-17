## Waterfall, the Mountain jungle's fifth place: turquoise pools one above the
## other over limestone rims, as at Kuang Si in Laos. The lowest rim stands just
## behind the bridge, and its one great fall comes down into the gap right of
## the middle (the scenario's `falls`), so nothing can hang there. Behind: two
## more steps, then a cliff with a tall fall in its own spray; a bamboo water
## wheel, people bathing, macaques, otters on a rock.
extends "res://world/jungle_river.gd"

## The rims: [z, the water's height above each, half its width there].
const RIMS := [[-1.18, -0.2, 2.55], [-3.5, 0.1, 2.75], [-5.3, 0.4, 1.95]]
const CLIFF_Z := -7.5
const CLIFF_H := 3.3
const LIMESTONE := ["9EA894", "8F9B87", "ACB49F", "86927F"]
const STAIN := ["B5AE90", "7F8C74", "C2BB9F"]
const POOL := ["5DBDB4", "6CC8BE", "52B2AB", "78D0C5"]

var fall_x := 0.75
var fall_w := 0.94


func build() -> void:
	facets()
	rng.seed = 417
	unseen_out()
	noise.seed = 63
	noise.frequency = 0.25
	near_z = 5.0
	back_z = -10.5
	out_x = 8.8
	grass_a = Color("4C873B")
	grass_b = Color("3C7338")
	grass_c = Color("69A046")
	litter = Color("8A7A4E")
	rock_a = Color("8F9A87")
	rock_b = Color("7C8876")
	wet_stone = Color("5F7168")
	zones = [[-3.0, -2.85, 0.7], [2.98, -3.05, 0.75], [-2.6, -1.5, 0.3], [3.05, -5.0, 0.6]]
	_land()
	if not no_water:
		m.callv("_water", water_args())
	_pools()
	dirt_road()
	rope_posts()
	_edge_rocks([-1.0, 1.0], -6.9, 4.6)
	_water_wheel()
	_hut()
	_trees()
	_cover(170, -0.7, -6.8, 2.6)
	_cover(46, 0.72, 2.8, 2.3, 0.5, 0.85)
	_front()
	_far()
	_life()


func _stone() -> Color:
	return pick(LIMESTONE)


func water_args() -> Array:
	return [Vector3(11.0, 0.02, 6.6), Vector3(0.0, water_y - 0.01, 1.95), Color("3C9C93")]


func centre(z: float) -> float:
	# A bay at the left of the pool behind the bridge, where the wheel stands.
	var bay := smoothstep(-1.7, -2.5, z) * smoothstep(-4.4, -3.5, z)
	return -0.3 * bay - 0.25 * smoothstep(3.0, 7.0, -z) + 0.08 * sin(z * 0.9) * smoothstep(0.8, 2.0, absf(z))


func cw(z: float) -> float:
	var w := half + 0.07 * sin(z * 1.9) * smoothstep(0.6, 1.2, absf(z))
	w += 0.25 * smoothstep(-1.7, -2.5, z) * smoothstep(-4.4, -3.5, z)
	w += 0.3 * smoothstep(-1.4, -2.1, z) - 0.6 * smoothstep(-3.0, -6.5, z)
	return lerpf(w, 0.35, smoothstep(CLIFF_Z + 0.7, CLIFF_Z, z))


func level(z: float) -> float:
	var y := water_y
	# The bed steps up behind each rim, where the rim hides it.
	for r: Array in RIMS:
		if z < r[0] - 0.42:
			y = r[1]
	return y


func _floor_h(xs: float, z: float) -> float:
	var y := super(xs, z)
	y += 0.62 * smoothstep(-2.4, -6.2, z)
	if z < -5.0:
		# The cliff, bending round the last pool.
		var n := noise.get_noise_2d(xs * 1.1, 7.0)
		var foot := CLIFF_Z + 0.9 * smoothstep(1.2, 5.0, absf(xs - centre(z))) + 0.45 * n
		y = lerpf(y, CLIFF_H + 0.5 * n + 0.1 * maxf(0.0, foot - z), smoothstep(foot, foot - 0.75, z))
	return y


func h(xs: float, z: float) -> float:
	if z < CLIFF_Z - 0.05 and absf(xs - centre(z)) < cw(z) + 0.5:
		return maxf(super(xs, z), _floor_h(xs, z) - 0.12)
	return super(xs, z)


func bank_run(_side: float, z: float) -> float:
	return 0.6 - 0.2 * smoothstep(-1.0, -1.6, z)


# ---------------------------------------------------------------- water

## Where a rim stands at x, seen from above: scalloped, bowed toward the bridge,
## the lowest one furthest where the great fall goes over it.
func _rim_z(i: int, x: float) -> float:
	var r: Array = RIMS[i]
	var u := (x - centre(r[0])) / float(r[2])
	var z: float = r[0] - 0.25 * u * u + 0.07 * sin(x * 3.1 + i * 2.0) + 0.04 * sin(x * 7.7 + i)
	if i == 0:
		z += 0.2 * smoothstep(fall_w * 0.5 + 0.6, fall_w * 0.5 + 0.05, absf(x - fall_x))
		z = minf(z, -0.86)
	return z


## One rim: a wall of limestone curtains in flat faces, stepping out in little
## ledges to its foot, its lip rounded, moss and stains on it, dark where the
## falls wet it. `wet`: [x, half width] of each fall.
func _rim(i: int, wet: Array) -> void:
	var r: Array = RIMS[i]
	var yt: float = r[1]
	var yb: float = water_y - 0.12 if i == 0 else float(RIMS[i - 1][1]) - 0.06
	var hh := yt - yb
	var c := centre(r[0])
	var n := int(float(r[2]) * 2.0 / (0.145 if i == 0 else 0.19))
	var rows := 10 if i == 0 else 4
	var P := func(k: int, j: int) -> Vector3:
		var x: float = c - float(r[2]) + 2.0 * float(r[2]) * k / n
		var t := float(j) / rows
		if k > 0 and k < n and j > 0:
			x += 0.04 * sin(k * 2.7 + j * 4.1)
		# In folds, like a curtain, wider toward the foot.
		var out := 0.05 * absf(sin(k * 1.25 + i)) * (0.4 + t) + 0.16 * t * t * minf(1.0, hh)
		out += 0.035 * (float((j + k / 3) % 2)) * minf(1.0, hh)
		return Vector3(x, yt + 0.028 * sin(k * 1.9 + i) * (1.0 if j == 0 else 0.0) - hh * t, minf(_rim_z(i, x) + out, -0.7 if i == 0 else 9.0))
	start()
	for k in n:
		# The lip, going back under the water above.
		var a0: Vector3 = P.call(k, 0)
		var b0: Vector3 = P.call(k + 1, 0)
		var back := Vector3(0, -0.07, -0.13)
		var lip := pick(STAIN + ["6C9A4E", "7BA455"])
		tri3(a0, b0, b0 + back, Vector3.UP, tint(lip, 1.06))
		tri3(a0, b0 + back, a0 + back, Vector3.UP, lip)
		for j in rows:
			var q := [P.call(k, j), P.call(k + 1, j), P.call(k + 1, j + 1), P.call(k, j + 1)]
			for t in ([[0, 1, 2], [0, 2, 3]] if (k + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector3 = q[t[0]]
				var b: Vector3 = q[t[1]]
				var d: Vector3 = q[t[2]]
				var nn := (b - a).cross(d - a)
				if nn.length_squared() < 1e-14:
					continue
				nn = nn.normalized()
				if nn.z < 0.0:
					nn = -nn
				if i == 0:
					# No black faces beside the great fall, where it stands out.
					nn = (nn + Vector3(-0.1, 0.35, 0.95)).normalized()
				var mid := (a + b + d) / 3.0
				var col := pick(LIMESTONE)
				if noise.get_noise_2d(mid.x * 6.0 + i * 40.0, mid.y * 1.6) > 0.06:
					col = col.lerp(pick(STAIN), 0.7)
				if noise.get_noise_2d(mid.x * 6.5 + 70.0, mid.y * 5.0 + i * 9.0) > 0.17:
					col = pick(["7F9F66", "74955E", "8BAA6C"])
				for w: Array in wet:
					if absf(mid.x - w[0]) < w[1] + 0.06:
						col = col.lerp(Color("6E8E86"), 0.6)
				if i == 0:
					# Quiet behind the bridges' braces.
					col = col.lerp(Color("93A08C"), 0.5)
					if mid.y < yb + 0.22:
						col = wet_stone.lightened(0.1)
				tri3(a, b, d, nn, tint(col, rng.randf_range(0.95, 1.05)))
	done(true, 2 if i > 0 else 1).cast_shadow = SHADOW


## A short fall over a rim: still strands of pale water, more running down them.
func _spill(i: int, x: float, w: float, bits: Array, rw: RandomNumberGenerator) -> void:
	var yt: float = RIMS[i][1]
	var yb: float = water_y if i == 0 else float(RIMS[i - 1][1])
	var hh := yt - yb
	var n := maxi(2, int(w / 0.07))
	var P := func(k: int, t: float) -> Vector3:
		var px := x + w * (float(k) / n - 0.5) * (1.0 + 0.1 * t)
		return Vector3(px, yt + 0.012 - (hh + 0.01) * t, _rim_z(i, px) + 0.1 + 0.2 * sqrt(t) * minf(1.0, hh) + 0.02 * sin(k * 2.3))
	start()
	for k in n:
		var b0: Vector3 = P.call(k, 0.0)
		var b1: Vector3 = P.call(k + 1, 0.0)
		var col := pick(["CDE8E4", "E2F3F0", "BBDDD8"])
		tri3(b0, b1, b1 + Vector3(0, 0.004, -0.2), Vector3.UP, col)
		tri3(b0, b1 + Vector3(0, 0.004, -0.2), b0 + Vector3(0, 0.004, -0.2), Vector3.UP, tint(col, 0.97))
		for j in 4:
			var a: Vector3 = P.call(k, j / 4.0)
			var b: Vector3 = P.call(k + 1, j / 4.0)
			var c: Vector3 = P.call(k + 1, (j + 1) / 4.0)
			var d: Vector3 = P.call(k, (j + 1) / 4.0)
			tri3(a, b, c, Vector3(0, 0.3, 0.95), col)
			tri3(a, c, d, Vector3(0, 0.3, 0.95), tint(col, 0.97))
		for j in (4 if i == 0 else 2):
			var u := rw.randf()
			var t0 := 0.5 * (j % 2)
			var a: Vector3 = P.call(k, t0)
			var d: Vector3 = P.call(k, t0 + 0.5)
			var off := Vector3(u * w / n, 0, 0.02)
			bits.append([a + off, d + off, rw.randf_range(0.5, 0.7) * sqrt(hh + 0.1),
				[Vector3(-0.011, 0, 0), Vector3(0, hh * 0.12, 0), Vector3(0.011, 0, 0), Vector3(0, -hh * 0.2, 0.0)], Vector3(0, 0.3, 0.95), Color("FFFFFF")])
	for k in int(w * 22.0) + 2:
		var q: Vector3 = P.call(rng.randi() % (n + 1), 1.0)
		var s := rng.randf_range(0.05, 0.11) * (1.2 if i == 0 else 0.9)
		lump(Vector3(s * 1.3, s * 0.5, s), at(q + Vector3(rng.randf_range(-0.04, 0.04), 0.005, rng.randf_range(-0.02, 0.1)), rng.randf() * 3.0), Color(FOAM if k % 3 else "D8EFEB"), 5, 3)
	done(true, 2)


## A great fall: from `lip` (its middle) over in a curve and down to y1, in
## ribbons side by side, some standing out from the others; brighter strands run
## down them and it boils where it lands.
func _cascade(lip: Vector3, w: float, y1: float, out: float, bits: Array, rw: RandomNumberGenerator) -> void:
	var hh := lip.y - y1
	var n := int(w / 0.062)
	var rows := 8
	var P := func(k: float, t: float) -> Vector3:
		var rib := 0.035 * absf(sin(floorf(k) * 1.9)) * smoothstep(0.0, 0.2, t)
		return lip + Vector3((k / n - 0.5) * w * (1.0 + 0.14 * t) + 0.008 * sin(k * 3.0 + t * 9.0), -hh * pow(t, 1.25), out * sqrt(t) + rib)
	var cols := ["B2E0EA", "CBEBF5", "9FD4DF", "D9F2FA", "8FC8D5"]
	var face := Vector3(0.1, 0.45, 0.88)
	start()
	for k in n:
		var c0 := Color(cols[(k * 3) % 5])
		var a0: Vector3 = P.call(k, 0.0)
		var b0: Vector3 = P.call(k + 1, 0.0)
		var back := Vector3(0, -0.022, -0.26 - 0.08 * (k % 2))
		tri3(a0, b0, b0 + back, Vector3.UP, c0)
		tri3(a0, b0 + back, a0 + back, Vector3.UP, tint(c0, 0.98))
		for j in rows:
			var a: Vector3 = P.call(k, float(j) / rows)
			var b: Vector3 = P.call(k + 1, float(j) / rows)
			var c: Vector3 = P.call(k + 1, float(j + 1) / rows)
			var d: Vector3 = P.call(k, float(j + 1) / rows)
			var col := c0.lerp(Color("FFFFFF"), 0.22 * absf(sin(k * 4.3 + j * 2.6)))
			var lean := (face + Vector3(0.16 * sin(k * 2.2), 0, 0)).normalized()
			if (k + j) % 2 == 0:
				tri3(a, b, c, lean, col)
				tri3(a, c, d, lean, tint(col, 0.975))
			else:
				tri3(a, b, d, lean, col)
				tri3(b, c, d, lean, tint(col, 0.975))
	# The boil at its foot.
	for k in int(w * 34.0):
		var s := rng.randf_range(0.07, 0.17)
		var q := Vector3(lip.x + rng.randf_range(-0.64, 0.64) * w, y1 + rng.randf_range(0.0, 0.05), lip.z + out + rng.randf_range(-0.04, 0.2))
		lump(Vector3(s, s * 0.55, s * 0.8), at(q, rng.randf() * TAU), Color(FOAM if k % 3 else "DDF2EF"), 6, 4)
	done(true)
	# The strands, each running down its ribbon in two stretches, faster below.
	for k in n:
		for j in 5:
			var u := k + rw.randf_range(0.25, 0.75)
			var top := rw.randf_range(0.02, 0.2)
			var mid := 0.42
			var l := rw.randf_range(0.1, 0.2)
			var wd := rw.randf_range(0.008, 0.014)
			for q in ([[top, mid, 0.62]] if j < 2 else [[mid - 0.12, 0.97, 0.6]]):
				var a: Vector3 = P.call(u, q[0])
				var b: Vector3 = P.call(u, q[1])
				bits.append([a + Vector3(0, 0, 0.035), b + Vector3(0, 0, 0.035), float(q[2]) * sqrt(hh / 1.2) * rw.randf_range(0.85, 1.2),
					[Vector3(-wd, 0, 0), Vector3(0, l * 0.35, 0), Vector3(wd, 0, 0), Vector3(0, -l, 0)], face.normalized(), Color("E4FAFF")])


func _pools() -> void:
	var rw := RandomNumberGenerator.new()
	rw.seed = 23
	var still := []
	var bits := []
	# The pools above the bridge's: flat faces from each rim back to the next.
	for i in 3:
		var y: float = float(RIMS[i][1]) - 0.02
		var z_far: float = RIMS[i + 1][0] if i < 2 else CLIFF_Z - 0.1
		var c0 := centre(RIMS[i][0])
		var w0: float = RIMS[i][2]
		var n := 16 if i == 0 else 12
		var rows := 8
		var Q := func(k: int, j: int) -> Vector3:
			var u := -1.0 + 2.0 * k / n
			var x0 := c0 + u * w0
			var zn := _rim_z(i, x0) - 0.06
			var zz := lerpf(zn, z_far, float(j) / rows)
			var x := lerpf(x0, centre(zz) + u * (cw(zz) + 0.25), minf(1.0, j / 2.0))
			if k > 0 and k < n and j > 0 and j < rows:
				x += 0.05 * sin(k * 3.7 + j * 2.1)
				zz += 0.05 * sin(k * 1.3 + j * 5.0)
			return Vector3(x, y, zz)
		for k in n:
			for j in rows:
				var a: Vector3 = Q.call(k, j)
				var b: Vector3 = Q.call(k + 1, j)
				var c: Vector3 = Q.call(k + 1, j + 1)
				var d: Vector3 = Q.call(k, j + 1)
				var col := Color(POOL[rw.randi() % 4])
				# Paler over the shallows behind the lip.
				if j == 0:
					col = col.lerp(Color("A9DFCF"), 0.45)
				still.append([a, b, c, col])
				still.append([a, c, d, tint(col, 1.03)])
	var falls := [
		[[fall_x, fall_w / 2.0], [-0.22, 0.05]],
		[[-1.5, 0.3], [-0.35, 0.2], [0.62, 0.34], [1.6, 0.16]],
		[[-1.15, 0.34], [0.1, 0.24], [0.95, 0.3]]]
	for i in 3:
		_rim(i, falls[i])
		for f: Array in falls[i]:
			if i > 0 or f[0] != fall_x:
				_spill(i, f[0], f[1] * 2.0, bits, rw)
	glints(still, -1.6, -6.4, 46, ["A9E4DA", "C9F0E8", "8AD6CB"], rw, -0.008)
	glints(still, -0.4, 2.5, 22, ["7CCDC1", "A9E4DA"], rw, 0.006)
	# Bits of foam drifting to each lip, and out of the great fall's pool.
	for i in 2:
		for k in 16:
			var x := rw.randf_range(-0.85, 0.85) * float(RIMS[i][2])
			var z1 := _rim_z(i, x) - 0.12
			var z0 := z1 - rw.randf_range(0.8, 1.5)
			drift(bits, Vector3(x, RIMS[i][1] - 0.008, z0), Vector3(x, RIMS[i][1] - 0.008, z1), rw.randf_range(3.5, 6.0), rw)
	for k in 64:
		var a := rw.randf_range(-0.35, PI + 0.35)
		var d := Vector3(cos(a) * 1.2, 0, absf(sin(a)) + 0.12)
		var from := Vector3(fall_x + cos(a) * 0.42, water_y + 0.012, -0.36 + 0.1 * sin(a))
		var to := from + d * rw.randf_range(0.7, 1.7)
		to.x = clampf(to.x, -half + 0.12, half - 0.12)
		drift(bits, from, to, rw.randf_range(1.6, 3.2), rw, "F2FBF9", 1.1)
	# Spray thrown up at its foot.
	for k in 54:
		var from := Vector3(fall_x + rw.randf_range(-0.6, 0.6) * fall_w, water_y + 0.03, rw.randf_range(-0.6, -0.42))
		var to := from + Vector3(rw.randf_range(-0.16, 0.16), rw.randf_range(0.12, 0.34), rw.randf_range(0.0, 0.1))
		var s := rw.randf_range(0.012, 0.024)
		bits.append([from, to, rw.randf_range(0.5, 0.95), [Vector3(-s, 0, 0), Vector3(0, s, 0), Vector3(s, 0, 0), Vector3(0, -s, 0)], Vector3.BACK, Color("FFFFFF")])
	_cascade(Vector3(fall_x, RIMS[0][1] + 0.014, _rim_z(0, fall_x) + 0.1), fall_w, water_y, -0.5 - _rim_z(0, fall_x) - 0.1, bits, rw)
	_cascade(Vector3(centre(CLIFF_Z), CLIFF_H - 0.12, CLIFF_Z - 0.05), 0.85, RIMS[2][1] - 0.02, 0.4, bits, rw)
	run_water(still, bits)
	# Stones against the rim's ends, where it meets the banks.
	start()
	for q in [[-2.06, -0.98, -1.36, 0.4], [-2.14, -1.0, -1.02, 0.36], [-2.1, -1.02, -0.62, 0.34], [-1.82, -0.9, -1.42, 0.24], [2.08, -0.98, -1.34, 0.4], [2.12, -1.0, -0.96, 0.36], [2.1, -1.02, -0.56, 0.36], [1.8, -0.9, -1.42, 0.26]]:
		mossy(Vector3(q[0], q[2], q[1]), Vector3(q[3] * 1.05, q[3] * 1.15, q[3] * 0.8), 0.45, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	# Stones on the rims between the falls, ferns growing from them.
	start()
	var spots := []
	for i in 3:
		for k in (14 if i == 0 else 11):
			var x: float = centre(RIMS[i][0]) + float(RIMS[i][2]) * (-0.97 + 1.94 * (k + rng.randf()) / (14.0 if i == 0 else 11.0))
			var s := rng.randf_range(0.13, 0.26) * (1.0 if i == 0 else 1.15)
			if falls[i].any(func(f): return absf(f[0] - x) < f[1] + s * 0.6):
				continue
			var p := Vector3(x, float(RIMS[i][1]) + 0.01, _rim_z(i, x) - 0.06)
			mossy(p, Vector3(s * 1.3, s * 0.8, s), 0.7)
			spots.append([p, s, i])
	done(true, 2).cast_shadow = SHADOW
	plants(true)
	for q in spots:
		if rng.randf() < 0.7:
			fern_at(q[0] + Vector3(0, 0.02, 0.06), 0.42 + q[1], Color("6FA84C"), 6) if q[2] > 0 else fern_at(q[0] + Vector3(0, 0.0, 0.07), 0.5, Color("5F9A45"), 6)
	# Ferns and creepers hanging in the lowest rim's face.
	for x in [-1.75, -0.75, 1.55]:
		creepers(Vector3(x - 0.14, RIMS[0][1] + 0.01, _rim_z(0, x) + 0.07), Vector3(x + 0.14, RIMS[0][1] + 0.01, _rim_z(0, x) + 0.07), 4, 0.15, 0.5)
	plants_done()


# ---------------------------------------------------------------- built things

## A bamboo water wheel at the left of the second pool, as on the rivers of
## northern Laos and Vietnam: bamboo tubes round it lift water to a trough.
## It turns with the test's clock.
func _water_wheel() -> void:
	var c := Vector3(-2.2, 0.38, -2.85)
	var yaw := 0.32
	var b := Basis(Vector3.UP, yaw)
	var r := 0.6
	var cane := ["B9AD86", "A89C76", "C6BB96"]
	var before: int = m.get_child_count()
	start()
	for sd in [-0.075, 0.075]:
		for k in 16:
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			var p0 := c + b * Vector3(cos(a0) * r, sin(a0) * r, sd)
			var p1 := c + b * Vector3(cos(a1) * r, sin(a1) * r, sd)
			tube([p0, p1], [0.014, 0.014], Transform3D.IDENTITY, [Color(cane[k % 3])], 5)
			tube([c + b * Vector3(0, 0, sd * 0.4), c + b * Vector3(cos(a0) * (r + 0.03), sin(a0) * (r + 0.03), sd)], [0.011, 0.009], Transform3D.IDENTITY, [Color(cane[(k + 1) % 3])], 4)
	for k in 16:
		var a := TAU * k / 16.0
		var q := c + b * Vector3(cos(a) * (r + 0.02), sin(a) * (r + 0.02), 0)
		var xf := Transform3D(b * Basis(Vector3.BACK, a), q)
		# A woven paddle, and a bamboo tube slung across beside it.
		bb(Vector3(0.1, 0.012, 0.16), xf, Color("A58A50"), 0.002)
		if k % 2 == 0:
			tube([Vector3(0.02, 0.04, -0.13), Vector3(0.0, 0.055, 0.13)], [0.02, 0.02], xf, [Color("8FA24E")], 6)
	solid()
	var parts: Array = m.get_children().slice(before)
	var node := Node3D.new()
	node.position = c
	var ax := b * Vector3.BACK
	node.set_meta("spin", Vector4(ax.x, ax.y, ax.z, -0.55))
	m.add_child(node)
	for q: Node in parts:
		var xf := (q as Node3D).transform
		m.remove_child(q)
		node.add_child(q)
		(q as Node3D).transform = Transform3D(Basis(), -c) * xf
	# What it stands in: two crossed frames, its axle, the trough at its top.
	start()
	for sd in [-0.19, 0.19]:
		for sg in [-1.0, 1.0]:
			tube([c + b * Vector3(0.34 * sg, -0.86, sd * 1.15), c + b * Vector3(-0.035 * sg, 0.07, sd)], [0.02, 0.017], Transform3D.IDENTITY, [Color("7C6544")], 6)
	tube([c + b * Vector3(0, 0, -0.24), c + b * Vector3(0, 0, 0.24)], [0.025, 0.025], Transform3D.IDENTITY, [Color("6E573A")], 7)
	var t0 := c + b * Vector3(-0.28, 0.46, 0.2)
	var t1 := c + b * Vector3(-1.5, 0.3, 0.26)
	tube([t0, t1], [0.034, 0.034], Transform3D.IDENTITY, [Color("B9A65C")], 7)
	for f in [0.3, 0.75]:
		var q := t0.lerp(t1, f)
		tube([Vector3(q.x, h(q.x, q.z) - 0.05, q.z), q + Vector3(0, 0.04, 0)], [0.016, 0.014], Transform3D.IDENTITY, [Color("7C6544")], 5)
	solid()


## An open thatched shelter over the pool at the right, on posts, with mats,
## a low table and a string of lamps.
func _hut() -> void:
	var p := g(2.98, -3.05)
	var xf := at(p + Vector3(0, 0.02, 0), -0.45)
	start()
	for x in [-0.36, 0.36]:
		for z in [-0.28, 0.28]:
			tube([Vector3(x, -0.12, z), Vector3(x, 0.68, z)], [0.026, 0.022], xf, [Color("7F6443")], 6)
	for k in 7:
		bb(Vector3(0.118, 0.03, 0.7), Transform3D(xf.basis, xf * Vector3(-0.36 + k * 0.12, 0.2, 0)), Color(["B58E58", "A9824E", "BF9A64"][k % 3]), 0.003)
	for z in [-0.3, 0.3]:
		tube([Vector3(-0.4, 0.36, z), Vector3(0.4, 0.36, z)], [0.013, 0.013], xf, [Color("B7A258")], 5)
	bb(Vector3(0.26, 0.05, 0.2), Transform3D(xf.basis, xf * Vector3(0.0, 0.27, 0.02)), Color("8A5A38"), 0.004)
	lump(Vector3(0.07, 0.05, 0.07), Transform3D(xf.basis, xf * Vector3(0.05, 0.31, 0.02)), Color("F2B33C"), 6, 4)
	lump(Vector3(0.055, 0.05, 0.055), Transform3D(xf.basis, xf * Vector3(-0.05, 0.31, -0.01)), Color("E5533C"), 6, 4)
	for q in [[-0.24, 0.1, "D8443C"], [0.24, -0.06, "3F8FB0"]]:
		bb(Vector3(0.13, 0.03, 0.15), Transform3D(xf.basis, xf * Vector3(q[0], 0.225, q[1])), Color(q[2]), 0.01)
	# The thatch, in shaggy courses.
	for c in 4:
		var y0 := 0.98 - c * 0.085
		var w0 := 0.05 + c * 0.135
		for sg in [-1.0, 1.0]:
			for k in 8:
				var z0 := -0.44 + k * 0.11
				var col := tint(Color(["CDAA62", "BF9A54", "D8B874"][(k + c) % 3]), rng.randf_range(0.94, 1.06))
				var drop := 0.02 * (k % 2) + 0.012
				two(xf * Vector3(sg * w0, y0, z0), xf * Vector3(sg * w0, y0, z0 + 0.115), xf * Vector3(sg * (w0 + 0.17), y0 - 0.11 - drop, z0 + 0.115), col)
				two(xf * Vector3(sg * w0, y0, z0), xf * Vector3(sg * (w0 + 0.17), y0 - 0.11 - drop, z0 + 0.115), xf * Vector3(sg * (w0 + 0.17), y0 - 0.11 - drop, z0), tint(col, 0.96))
	tube([Vector3(0, 0.99, -0.47), Vector3(0, 0.99, 0.47)], [0.05, 0.05], xf, [Color("A9854A")], 6)
	solid()


# ---------------------------------------------------------------- plants

func _trees() -> void:
	plants()
	for t in [[-3.7, -1.6, 1.0, 3.2], [4.1, -1.7, 1.05, 3.2], [-4.9, -4.3, 1.15, 3.5], [4.7, -4.2, 1.1, 3.4]]:
		giant(Vector3(t[0], h(t[0], t[1]), t[1]), t[2], t[3], true, "", 4)
	for t in [[-2.95, -1.05, 0.85], [2.95, -1.3, 0.9], [-3.4, -4.3, 1.0], [2.7, -4.1, 0.95]]:
		tree_fern(g(t[0], t[1]), t[2])
	for t in [[3.4, -1.0, 0.95], [-3.5, -0.95, 0.9], [3.75, -3.6, 0.85], [-3.1, -5.0, 0.95], [3.7, -5.2, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	for t in [[-3.0, -5.9, 1.35, 0.3], [2.75, -5.9, 1.4, -0.3], [-4.3, -2.7, 1.4, 0.25], [4.3, -3.2, 1.4, -0.2]]:
		palm(g(t[0], t[1]), t[2], Vector3(t[3], 0, 0.06))
	for t in [[2.55, -1.0, 0.75, "E8443C"], [-2.6, -0.82, 0.7, "F0792E"], [3.1, -0.8, 0.75, "E65C93"], [-3.3, -0.8, 0.8, "E8443C"]]:
		ginger(g(t[0], t[1]), t[2], t[3])
	for t in [[2.6, -5.0, 0.85], [-4.0, -3.5, 0.9], [4.9, -2.6, 0.95]]:
		bamboo(g(t[0], t[1]), t[2], 8, 2.1)
	plants_done(true)
	plants()
	var placed := 0
	var tries := 0
	while placed < 24 and tries < 900:
		tries += 1
		var z := rng.randf_range(-6.8, -2.4)
		var x := rng.randf_range(-1.0, 1.0) * (3.6 - z * 0.5)
		if _shut(x, z, 0.6):
			continue
		jungle_tree(g(x, z) - Vector3(0, 0.03, 0), rng.randf_range(0.9, 1.4), LEAF + LEAF_LIGHT)
		placed += 1
	plants_done()


## The cliff's bushes and hanging creepers, forest on its head, hills behind.
func _far() -> void:
	var greens := ["5F9C50", "6FAA59", "528F4B", "7DB465"]
	plants(true)
	for k in 46:
		var x := -8.4 + 16.8 * (k + rng.randf()) / 46.0
		if absf(x - centre(CLIFF_Z)) < 0.62:
			continue
		var y := rng.randf_range(0.7, CLIFF_H - 0.1)
		var z := CLIFF_Z + 1.3
		while z > CLIFF_Z - 1.4 and _floor_h(x, z) < y:
			z -= 0.05
		var s := rng.randf_range(0.28, 0.55)
		crown(Vector3(x, y, z + 0.02), Vector3(s * 1.3, s * 0.75, s * 0.7), greens, 3, 7)
		if k % 2 == 0:
			creepers(Vector3(x - 0.2, y, z + s * 0.4), Vector3(x + 0.2, y, z + s * 0.4), 3, 0.3, 0.9)
	# Along the cliff's foot.
	for k in 30:
		var x := -8.0 + 16.0 * (k + rng.randf()) / 30.0
		if absf(x - centre(-6.8)) < cw(-6.8) + 0.2:
			continue
		var z := -6.75 + 0.7 * smoothstep(1.5, 5.0, absf(x)) + rng.randf_range(-0.15, 0.15)
		crown(Vector3(x, _floor_h(x, z) + 0.15, z), Vector3(0.85, 0.65, 0.7) * rng.randf_range(0.7, 1.1), greens, 4, 7)
	# The forest on its head.
	for k in 40:
		var x := -9.5 + 19.0 * (k + rng.randf()) / 40.0
		if absf(x - centre(CLIFF_Z)) < 0.75:
			continue
		var z := CLIFF_Z - 0.75 - rng.randf_range(0.0, 0.9) + 0.7 * smoothstep(1.2, 5.0, absf(x))
		crown(Vector3(x, _floor_h(x, z) + 0.3, z), Vector3(1.2, 0.9, 1.0) * rng.randf_range(0.7, 1.15), greens, 4, 8)
	for q in [[-2.0, -8.6], [1.4, -8.5], [3.6, -8.3], [-4.4, -8.2]]:
		palm(Vector3(q[0], _floor_h(q[0], q[1]) - 0.05, q[1]), 1.6, Vector3(rng.randf_range(-0.3, 0.3), 0, 0.1), Color("79A95C"))
	for q in [[-6.0, 6.2, 6.0, "A8C7A0"], [1.5, 7.0, 7.0, "B5D0AC"], [7.5, 6.4, 6.5, "A8C7A0"]]:
		lump(Vector3(q[2], q[1], 2.4), at(Vector3(q[0], CLIFF_H - 1.6, -14.5), 0.2), Color(q[3]), 11, 7)
	plants_done()


func _front() -> void:
	start()
	for side: float in [-1.0, 1.0]:
		for q in [[0.06, 0.86, -0.3, 0.4], [0.02, 1.04, -0.75, 0.46], [0.16, 1.15, -0.46, 0.42], [-0.02, 1.22, -1.1, 0.46], [0.12, 0.82, -0.82, 0.36], [0.1, 0.9, -1.25, 0.4]]:
			mossy(Vector3(side * (half + q[0] + 0.1), TOP + q[2], q[1]), Vector3(q[3] * 1.1, q[3], q[3]), 0.6, water_y + 0.05)
	done(true).cast_shadow = SHADOW
	plants(true)
	for side: float in [-1.0, 1.0]:
		creepers(Vector3(side * (half + 0.02), TOP, 0.66), Vector3(side * (half + 0.12), TOP, 1.05), 7, 0.2, 0.65)
		for q in [[0.2, 0.95, 0.0], [0.05, 1.12, -0.42]]:
			fern_at(Vector3(side * (half + q[0]), TOP + q[2] - 0.02, q[1]), 0.8)
	for t in [[-4.3, 1.2, 1.0], [4.5, 1.15, 1.0]]:
		banana(g(t[0], t[1]), t[2])
	plants_done()


# ---------------------------------------------------------------- life

func _life() -> void:
	# The otters' rock in the near pool at the left.
	start()
	mossy(Vector3(-1.3, water_y + 0.03, 1.75), Vector3(0.62, 0.26, 0.42), 0.15, water_y + 0.045)
	mossy(Vector3(1.55, water_y + 0.01, 2.0), Vector3(0.44, 0.26, 0.34), 0.5, water_y + 0.045)
	mossy(Vector3(-0.1, water_y + 0.0, 2.6), Vector3(0.36, 0.2, 0.3), 0.5, water_y + 0.045)
	done(true).cast_shadow = SHADOW
	otter(Vector3(-1.39, water_y + 0.145, 1.74), -0.5, 1.0, true)
	otter(Vector3(-1.15, water_y + 0.115, 1.8), 0.5, 0.95, false)
	_otter_swims(Vector3(-0.6, water_y, 1.45))
	# Bathers in the pool behind the bridge, one drifting on a ring.
	swimmer(Vector3(-0.75, RIMS[0][1] - 0.02, -2.35), -0.5, "E5533C")
	swimmer(Vector3(-1.2, RIMS[0][1] - 0.02, -2.65), 0.3, "3F8FB0")
	var before: int = m.get_child_count()
	_ring(Vector3(1.35, RIMS[0][1] - 0.01, -2.5))
	group(before, Vector3(1.35, RIMS[0][1] - 0.01, -2.5), "glide", Vector4(-0.035, 0.0, 0.0, 14.0))
	villager(g(2.6, -2.0), 2.8, 1.15, "E58A3C")
	# Macaques: two on the rope posts' side, one with its young on a rim stone.
	macaque(Vector3(half + 0.52, TOP + 0.09, -0.62), 2.6, 1.0, false)
	macaque(Vector3(-0.1, RIMS[1][1] + 0.08, _rim_z(1, -0.1) + 0.0), -1.2, 1.1, true)
	hornbill(Vector3(-half - 0.55, TOP + 0.13, 0.32), 0.2, 1.0)
	before = m.get_child_count()
	for q in [[-1.6, 1.25, -5.2], [-1.95, 1.4, -5.5]]:
		parakeet(Vector3(q[0], q[1], q[2]), 0.1, 1.15, 0.3)
	group(before, Vector3(-1.6, 1.25, -5.2), "glide", Vector4(0.45, 0.02, 0.0, 14.0))
	for q in [[-2.65, 0.42, -0.7, "F2A531", 1.4], [2.7, 0.45, -0.75, "3FA3E8", -1.5]]:
		before = m.get_child_count()
		butterfly(Vector3(q[0] + 0.13, q[1], q[2]), -PI / 2.0 * signf(q[4]), q[3], 0.8)
		turning(before, Vector3(q[0], q[1], q[2]), q[4])


## A small-clawed otter: long and low, brown with a pale throat; `up`: sitting
## up to look about.
func otter(p: Vector3, yaw: float, s := 1.0, up := false) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * s)
	var c := Color("7A5A42")
	var pale := Color("E2CFAE")
	start()
	var head := Vector3(0.12, 0.085, 0)
	if up:
		tube([Vector3(-0.07, 0.03, 0), Vector3(-0.015, 0.05, 0), Vector3(0.02, 0.12, 0), Vector3(0.025, 0.18, 0)], [0.03, 0.05, 0.042, 0.027], xf, [c, tint(c, 1.07)], 8)
		lump(Vector3(0.03, 0.1, 0.05), Transform3D(xf.basis, xf * Vector3(0.048, 0.125, 0)), pale, 6, 4)
		head = Vector3(0.037, 0.205, 0)
		for sg in [-1.0, 1.0]:
			tube([Vector3(0.04, 0.14, 0.032 * sg), Vector3(0.072, 0.115, 0.014 * sg)], [0.012, 0.009], xf, [c], 5)
			lump(Vector3(0.05, 0.02, 0.026), Transform3D(xf.basis, xf * Vector3(0.03, 0.01, 0.034 * sg)), tint(c, 0.85), 5, 3)
	else:
		tube([Vector3(-0.11, 0.035, 0), Vector3(-0.03, 0.055, 0), Vector3(0.05, 0.05, 0), Vector3(0.1, 0.075, 0)], [0.03, 0.046, 0.04, 0.027], xf, [c, tint(c, 1.07)], 8)
		for sg in [-1.0, 1.0]:
			for x in [-0.07, 0.055]:
				tube([Vector3(x, 0.035, 0.026 * sg), Vector3(x + 0.012, 0.0, 0.036 * sg)], [0.015, 0.012], xf, [tint(c, 0.85)], 5)
	tube([Vector3(-0.085, 0.035, 0), Vector3(-0.17, 0.012, 0.02), Vector3(-0.25, 0.01, 0.05)], [0.026, 0.017, 0.005], xf, [tint(c, 0.92)], 6)
	_otter_head(xf, head, c, pale)
	solid()


func _otter_head(xf: Transform3D, q: Vector3, c: Color, pale: Color) -> void:
	lump(Vector3(0.072, 0.056, 0.066), Transform3D(xf.basis, xf * q), tint(c, 1.05), 8, 5)
	lump(Vector3(0.042, 0.032, 0.046), Transform3D(xf.basis, xf * (q + Vector3(0.028, -0.011, 0))), pale, 6, 4)
	lump(Vector3(0.014, 0.012, 0.018), Transform3D(xf.basis, xf * (q + Vector3(0.049, -0.002, 0))), Color("2A2222"), 5, 3)
	for sg in [-1.0, 1.0]:
		lump(Vector3.ONE * 0.011, Transform3D(xf.basis, xf * (q + Vector3(0.027, 0.011, 0.022 * sg))), Color("1E1A1C"), 5, 3)
		lump(Vector3(0.012, 0.016, 0.014), Transform3D(xf.basis, xf * (q + Vector3(-0.012, 0.024, 0.026 * sg))), tint(c, 0.85), 5, 3)


## One swimming, its head and back out and a wake behind it, across the pool.
func _otter_swims(p: Vector3) -> void:
	var before: int = m.get_child_count()
	var xf := at(p, -0.35)
	var c := Color("6E503B")
	start()
	lump(Vector3(0.16, 0.05, 0.07), Transform3D(xf.basis, xf * Vector3(-0.05, 0.004, 0)), c, 7, 4)
	_otter_head(xf, Vector3(0.06, 0.028, 0), c, Color("E2CFAE"))
	solid()
	start()
	for sg in [-1.0, 1.0]:
		for k in 3:
			var a := xf * Vector3(0.03 - k * 0.11, 0.008, (0.045 + k * 0.035) * sg)
			var b := xf * Vector3(-0.06 - k * 0.11, 0.008, (0.075 + k * 0.035) * sg)
			tri3(a, b, (a + b) / 2.0 + xf.basis * Vector3(0.02, 0, 0.014 * sg), Vector3.UP, Color("D9F2EC"))
	done(false, 2)
	group(before, p, "glide", Vector4(0.062, 0.0, 0.022, 14.0))


## A child in the water: head and shoulders, an arm up.
func swimmer(p: Vector3, yaw: float, shirt: String) -> void:
	var xf := at(p, yaw).scaled_local(Vector3.ONE * 1.15)
	var skin := Color("B07A50")
	start()
	tube([Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), Vector3(0, 0.075, 0)], [0.036, 0.037, 0.018], xf, [Color(shirt)], 7)
	lump(Vector3(0.056, 0.062, 0.056), Transform3D(xf.basis, xf * Vector3(0, 0.112, 0)), skin, 8, 5)
	lump(Vector3(0.062, 0.042, 0.062), Transform3D(xf.basis, xf * Vector3(-0.004, 0.131, 0)), Color("2B2322"), 8, 4)
	tube([Vector3(0, 0.055, 0.035), Vector3(0.02, 0.1, 0.07), Vector3(0.01, 0.165, 0.085)], [0.013, 0.011, 0.01], xf, [skin], 5)
	tube([Vector3(0, 0.055, -0.035), Vector3(0.05, 0.03, -0.06), Vector3(0.09, 0.01, -0.05)], [0.013, 0.011, 0.01], xf, [skin], 5)
	for k in 7:
		var a := TAU * k / 7.0
		tri3(xf * (dir_of(a) * 0.06 + Vector3(0, 0.006, 0)), xf * (dir_of(a + 0.5) * 0.085 + Vector3(0, 0.006, 0)), xf * (dir_of(a + 0.8) * 0.062 + Vector3(0, 0.006, 0)), Vector3.UP, Color(FOAM))
	solid()


## One afloat on a striped ring.
func _ring(p: Vector3) -> void:
	var xf := at(p, 0.5)
	var skin := Color("A8714A")
	start()
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		tube([dir_of(a0) * 0.1 + Vector3(0, 0.02, 0), dir_of(a1) * 0.1 + Vector3(0, 0.02, 0)], [0.034, 0.034], xf, [Color("F4F0E4" if k % 2 else "E8443C")], 6)
	tube([Vector3(-0.1, 0.07, 0), Vector3(0.02, 0.04, 0)], [0.03, 0.034], xf, [Color("F2C14E")], 6)
	lump(Vector3(0.056, 0.058, 0.056), Transform3D(xf.basis, xf * Vector3(-0.135, 0.11, 0)), skin, 8, 5)
	lump(Vector3(0.062, 0.05, 0.062), Transform3D(xf.basis, xf * Vector3(-0.147, 0.122, 0)), Color("2B2322"), 8, 4)
	for sg in [-1.0, 1.0]:
		tube([Vector3(0.02, 0.045, 0.02 * sg), Vector3(0.1, 0.075, 0.028 * sg), Vector3(0.17, 0.035, 0.03 * sg)], [0.016, 0.013, 0.01], xf, [skin], 5)
		tube([Vector3(-0.09, 0.08, 0.03 * sg), Vector3(-0.05, 0.065, 0.1 * sg), Vector3(0.0, 0.05, 0.12 * sg)], [0.012, 0.011, 0.01], xf, [skin], 5)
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
