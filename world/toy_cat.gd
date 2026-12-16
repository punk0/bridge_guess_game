## Sleeping cat, the Toy room's seventh place: a road from a pile of books to a
## toy chest, past a tabby asleep on a round rug in the afternoon sun. She lies
## just behind the road, so that nothing that falls can reach her, and breathes
## while a card runs a test ("breathe"). Round about is all a cat needs: wool
## to unroll, a bowl, a scratching post, a basket, the armchair by the window.
## Parts shared by the Toy room's places are in toy_base.gd.
extends "res://world/toy_base.gd"

const WALL_Z := -8.2
const FUR := "CBC5BF"
const STRIPE := "9C9592"
const WHITE := "F4EFE6"
const PINK := "DDA0A0"


func build() -> void:
	facets()
	rng.seed = 707
	near_z = 6.4
	sun_patch(Vector2(-2.2, 0.9), Vector2(2.6, 0.3), Vector2(0.9, -2.3), 2, 2)
	sun_patch(Vector2(1.6, 2.9), Vector2(2.4, 0.3), Vector2(0.9, -2.3), 2, 2)
	floor_boards(-11.0, 11.0, WALL_Z, near_z)
	back_wall(WALL_Z, -11.0, 11.0, "DDD3C0")
	_rug()
	_books()
	_chest()
	toy_road()
	_cat(Vector3(-0.02, bed_y + 0.03, -0.98), 1.06)
	_far_side()
	_front()


func water_args() -> Array:
	return []


## A round braided rug, ring in ring.
func _rug() -> void:
	start()
	var c := Vector2(0.0, -0.4)
	var cols := ["B7C4B4", "E9DFC8", "C9B7A4", "E9DFC8", "A9BCC6", "E9DFC8", "CDB3AE"]
	var n := 13
	for k in n:
		var r := 2.75 - k * 0.21
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(c + Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0) * 0.82) * r)
		sunlit(pts, bed_y + 0.01 + k * 0.004, Color(cols[k % cols.size()]))
		# The braid: short slanted stitches round the ring.
		var m_n := int(r * 24.0)
		for i in m_n:
			var a := TAU * i / m_n
			var p := c + Vector2(cos(a), sin(a) * 0.82) * (r - 0.1)
			var t := Vector2(-sin(a), cos(a)) * 0.045 + Vector2(cos(a), sin(a)) * 0.03
			var q := Vector2(-t.y, t.x).normalized() * 0.007
			flat(PackedVector2Array([p - t - q, p + t - q, p + t + q, p - t + q]), bed_y + 0.0125 + k * 0.004, Color(cols[k % cols.size()]).darkened(0.1))
	done(true)


func _books() -> void:
	var top := top_at(-1.0) - 0.032
	var sets := [
		[1.46, [0.2, 0.26, 0.17, 0.24, 0.2], ["3F77A8", "C9703F", "4F8F6A", "D59B3C", "8163A6"], ["TALES OF THE SEA", "THE FOX", "GARDENS", "ONE HUNDRED CATS", "STARS"]],
		[1.5, [0.28, 0.2, 0.24, 0.3], ["8163A6", "2F8C90", "C5554C", "3F77A8"], ["DRAGONS", "BIRDS", "A LONG WINTER", "MAPS"]],
		[1.5, [0.22, 0.3, 0.2, 0.22], ["4F8F6A", "D59B3C", "3F77A8", "C9703F"], ["", "", "", ""]],
		[1.6, [0.3, 0.2, 0.3], ["C5554C", "2F8C90", "8163A6"], ["", "", ""]],
		[1.6, [0.22, 0.25, 0.2], ["D59B3C", "4F8F6A", "3F77A8"], ["", "", ""]]]
	var x := half
	start()
	for q in sets:
		book_pile(-x, -1.0, q[0], 1.04, top, q[1], q[2], q[3])
		x += q[0] + 0.03
	solid()
	# Left on the books: a pencil pot and a mug.
	var y := top
	cyl(0.1, 0.2, Vector3(-2.75, y + 0.1, -0.42), "9DB9CC", 16)
	for k in 4:
		beam(Vector3(-2.75, y + 0.1, -0.42), Vector3(-2.75 + (k - 1.5) * 0.055, y + 0.36 + 0.03 * (k % 2), -0.42 + 0.03 * (k % 3)), 0.014, ["E6CF9A", "D9A79A", "A9C4A2", "BDAECB"][k], 6)
	cyl(0.08, 0.15, Vector3(-3.15, y + 0.075, 0.4), "F4EFE6", 16)
	ring(Vector3(-3.05, y + 0.08, 0.4), 0.045, 0.013, "F4EFE6", Basis(Vector3.RIGHT, PI / 2.0))


## The right bank: a painted toy chest, then crates and a drum-flat hatbox.
func _chest() -> void:
	var top := top_at(1.0) - 0.032
	var hh := top - bed_y
	var body := Color("8FB3A8")
	start()
	var w := 2.5
	var c := Vector3(half + w / 2.0, bed_y, 0.0)
	bb(Vector3(w, hh - 0.14, 1.0), at(c + Vector3(0, (hh - 0.14) / 2.0 + 0.05, 0)), body, 0.02)
	bb(Vector3(w, 0.11, 1.06), at(c + Vector3(0, hh - 0.055, 0)), body.darkened(0.1), 0.02)
	bb(Vector3(w, 0.1, 1.05), at(c + Vector3(0, 0.05, 0)), body.darkened(0.14), 0.02)
	for k in 3:
		var x := c.x + (k - 1) * 0.8
		bb(Vector3(0.66, hh - 0.42, 0.02), at(Vector3(x, bed_y + hh * 0.46, 0.505)), Color("F1E7D0"), 0.008)
	# A frame round the panel on the end, toward the gap.
	bb(Vector3(0.02, hh - 0.42, 0.7), at(Vector3(half + 0.011, bed_y + hh * 0.46, 0)), Color("A7C6BC"), 0.006)
	for z in [-0.3, 0.3]:
		bb(Vector3(0.1, 0.12, 0.03), at(Vector3(c.x - 0.4 + z * 0.1, top - 0.1, 0.54)) if z > 0.0 else at(Vector3(c.x + 0.42, top - 0.1, 0.54)), Color("D9BE78"), 0.008)
	solid()
	# Painted on the panels: a fish, a paw, a ball of wool.
	start()
	var f := Vector3(c.x - 0.8, bed_y + hh * 0.46, 0.517)
	oval(f, Vector2(0.17, 0.09), Color("7FA6C4"))
	tri3(f + Vector3(-0.14, 0, 0), f + Vector3(-0.27, 0.09, 0), f + Vector3(-0.27, -0.09, 0), Vector3.BACK, Color("7FA6C4"))
	oval(f + Vector3(0.1, 0.02, 0.002), Vector2(0.015, 0.015), Color("4A4F58"))
	var pw := Vector3(c.x, bed_y + hh * 0.43, 0.517)
	oval(pw, Vector2(0.1, 0.085), Color("C98F86"))
	for k in 4:
		oval(pw + Vector3((k - 1.5) * 0.085, 0.135 - 0.03 * absf(k - 1.5), 0), Vector2(0.034, 0.046), Color("C98F86"))
	var wl := Vector3(c.x + 0.8, bed_y + hh * 0.46, 0.517)
	oval(wl, Vector2(0.14, 0.14), Color("D8B36A"))
	for k in 3:
		quad(wl + Vector3(-0.1, -0.05 + k * 0.045, 0.002), Vector3(0.2, 0.03, 0), Vector3(0, 0.011, 0), Vector3.BACK, Color("B8914A"))
	done()
	# Beyond it.
	start()
	var x := half + w + 0.03
	for q in [[1.5, "D9BE93"], [1.7, "C9B0A0"], [2.2, "A9BCC6"]]:
		bb(Vector3(q[0] - 0.03, hh, 1.0), at(Vector3(x + q[0] / 2.0, bed_y + hh / 2.0, 0)), Color(q[1]), 0.02)
		bb(Vector3(q[0] - 0.03, 0.16, 1.04), at(Vector3(x + q[0] / 2.0, top - 0.08, 0)), Color(q[1]).darkened(0.1), 0.015)
		x += q[0]
	solid()
	wood_block(Vector3(2.75, top, -0.4), Vector3.ONE * 0.2, 0.3, "E6CF9A")
	wood_block(Vector3(2.98, top, -0.42), Vector3.ONE * 0.2, -0.2, "9DB9CC")
	wood_block(Vector3(2.86, top + 0.2, -0.41), Vector3.ONE * 0.2, 0.1, "D9A79A")


## The cat, curled up asleep, her head on her paws towards us; p: the middle
## of her bed on the rug.
func _cat(p: Vector3, s: float) -> void:
	# Her cushion.
	cushion(p + Vector3(0, -0.02, 0.04), Vector3(2.0, 0.17, 1.3) * s, "D9C6B4", "B79F8C", 2)
	var o := p + Vector3(0, 0.11, 0)
	var before: int = m.get_child_count()
	var xf := Transform3D(Basis.from_scale(Vector3.ONE * s), o)
	var put := func(size: Vector3, c: Vector3, key: String, rot := Basis(), sides := 7, rows := 4) -> void:
		lump(size, xf * Transform3D(rot, c), Color(key), sides, rows)
	# Body and hip: lumps with their poles along them, so that every other row
	# of faces is a stripe.
	var along := Basis(Vector3.BACK, -PI / 2.0)
	var fur := func(r: int, _mid: Vector3) -> Color: return Color(STRIPE if r % 2 and r > 2 and r < 12 else FUR)
	var fur_hip := func(r: int, _mid: Vector3) -> Color: return Color(STRIPE if r % 2 == 0 and r > 1 and r < 7 else FUR)
	start()
	lump(Vector3(0.77, 1.38, 0.9), xf * Transform3D(along, Vector3(-0.08, 0.33, -0.04)), Color(FUR), 11, 14, fur)
	lump(Vector3(0.63, 0.78, 0.47), xf * Transform3D(Basis(Vector3.BACK, 0.18) * along, Vector3(-0.42, 0.28, 0.24)), Color(FUR), 9, 9, fur_hip)
	put.call(Vector3(0.42, 0.15, 0.21), Vector3(-0.2, 0.06, 0.46), WHITE)
	# Forepaws, one over the other.
	put.call(Vector3(0.48, 0.15, 0.19), Vector3(0.5, 0.06, 0.4), FUR, Basis(Vector3.UP, 0.25), 8)
	put.call(Vector3(0.21, 0.14, 0.19), Vector3(0.32, 0.06, 0.46), WHITE)
	put.call(Vector3(0.23, 0.14, 0.19), Vector3(0.74, 0.06, 0.42), WHITE)
	# The tail, round to her nose.
	tube([Vector3(-0.72, 0.12, 0.02), Vector3(-0.84, 0.1, 0.2), Vector3(-0.8, 0.09, 0.4), Vector3(-0.64, 0.08, 0.53), Vector3(-0.44, 0.08, 0.6), Vector3(-0.22, 0.08, 0.63), Vector3(0.0, 0.08, 0.63), Vector3(0.18, 0.09, 0.61)],
		[0.075, 0.075, 0.075, 0.075, 0.074, 0.073, 0.07, 0.055], xf, [Color(FUR), Color(STRIPE), Color(FUR), Color(STRIPE), Color(FUR), Color(STRIPE), Color(WHITE)], 7)
	solid()
	# Only the body breathes; the head lies still.
	group(before, o, "breathe", Vector4(0.028, 3.4, 0, 0))
	# The head, a little tipped.
	var rot := Basis(Vector3.BACK, -0.13) * Basis(Vector3.UP, 0.1)
	var hc := Vector3(0.55, 0.3, 0.36)
	var head := func(size: Vector3, c: Vector3, key: String, turn := Basis(), sides := 7, rows := 4) -> void:
		lump(size * s, Transform3D(rot * turn, o + (hc + rot * c) * s), Color(key), sides, rows)
	start()
	head.call(Vector3(0.51, 0.43, 0.43), Vector3.ZERO, FUR, Basis(), 10, 6)
	var ears := []
	var lines := []
	var lids := []
	for x in [-1.0, 1.0]:
		head.call(Vector3(0.22, 0.2, 0.2), Vector3(x * 0.13, -0.07, 0.07), FUR)
		for q in [[0.105, 0.2, "CBC5BF", 0.0], [0.066, 0.15, PINK, 0.03]]:
			var eb := rot * Basis(Vector3.BACK, -x * 0.3)
			var ear := Transform3D(eb.scaled_local(Vector3(1.0, 1.0, 0.5)), o + (hc + rot * Vector3(x * 0.155, 0.235, 0.0 + q[3])) * s)
			ears.append([q, ear])
		# Closed eyes: a soft curve.
		var prev := Vector3.INF
		for k in 6:
			var a := PI + PI * k / 5.0
			var e := Vector3(x * 0.115 + cos(a) * 0.05, 0.012 + sin(a) * 0.026, 0.0)
			e.z = 0.21 * sqrt(maxf(0.0, 1.0 - pow(e.x / 0.25, 2.0) - pow(e.y / 0.21, 2.0))) + 0.004
			if prev != Vector3.INF:
				lids.append([o + (hc + rot * prev) * s, o + (hc + rot * e) * s, 0.009 * s, "5A5250"])
			prev = e
		for k in 3:
			lines.append([o + (hc + rot * Vector3(x * 0.09, -0.07 - k * 0.012, 0.215)) * s, o + (hc + rot * Vector3(x * 0.31, -0.03 - k * 0.05, 0.25)) * s, 0.0035 * s, WHITE])
	for x in [-1.0, 1.0]:
		head.call(Vector3(0.15, 0.115, 0.12), Vector3(x * 0.052, -0.085, 0.175), WHITE)
	head.call(Vector3(0.056, 0.038, 0.04), Vector3(0, -0.04, 0.232), PINK)
	# Three marks on the brow.
	for x in [-0.07, 0.0, 0.07]:
		head.call(Vector3(0.032, 0.13, 0.06), Vector3(x, 0.135, 0.135), STRIPE, Basis(Vector3.RIGHT, -0.75), 6)
	solid()
	for q in ears:
		m._cyl(q[0][0] * s, q[0][1] * s, q[1], q[0][2], 4, 0.012)
	for q in lines:
		beam(q[0], q[1], q[2], q[3], 4)
	# Her eyes, closed, and the same open: she wakes when the bridge falls
	# (meta "awake", LevelView._move_scenery).
	before = m.get_child_count()
	for q in lids:
		beam(q[0], q[1], q[2], q[3], 4)
	group(before, o, "awake", Vector4(0, 0, 0, 0))
	before = m.get_child_count()
	start()
	for x in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, x * 0.42) * Basis(Vector3.RIGHT, PI / 2.0)
		# Only half open: a low almond, the lid's dark edge flat across its top.
		head.call(Vector3(0.122, 0.05, 0.068), Vector3(x * 0.115, 0.002, 0.187), "5A5250", face, 8, 4)
		head.call(Vector3(0.1, 0.05, 0.05), Vector3(x * 0.116, 0.0, 0.196), "CDD283", face, 8, 4)
		head.call(Vector3(0.03, 0.03, 0.046), Vector3(x * 0.118, 0.0, 0.212), "2E2A2A", face, 6, 4)
		head.call(Vector3(0.138, 0.06, 0.05), Vector3(x * 0.115, 0.034, 0.192), FUR, face * Basis(Vector3.UP, x * 0.12), 8, 4)
	solid()
	group(before, o, "awake", Vector4(1, 0, 0, 0)).visible = false


func _far_side() -> void:
	var y := bed_y
	room_window(Vector3(-1.0, 1.15, WALL_Z + 0.06), Vector2(2.6, 2.1))
	_armchair(Vector3(2.15, y, -5.2), -0.35)
	_post(Vector3(-1.75, y, -3.5))
	_basket(Vector3(0.55, y, -5.4))
	_plant(Vector3(-3.1, y, -6.6), 1.2)
	bookcase(Vector3(-5.4, y, WALL_Z + 0.55), 2.6, 3.4, 4)
	framed(Vector3(2.2, 1.65, WALL_Z + 0.06), Vector2(0.95, 0.75), 1)
	framed(Vector3(3.5, 1.4, WALL_Z + 0.06), Vector2(0.7, 0.9), 2)


func _armchair(p: Vector3, yaw: float) -> void:
	var xf := at(p, yaw)
	var c := Color("A9BCA8")
	start()
	var put := func(size: Vector3, q: Vector3, col: Color, b := 0.09) -> void:
		bb(size, xf * Transform3D(Basis(), q), col, b)
	put.call(Vector3(1.9, 0.5, 1.5), Vector3(0, 0.45, 0), c)
	put.call(Vector3(1.9, 1.75, 0.42), Vector3(0, 1.1, -0.62), c.darkened(0.04), 0.16)
	for x in [-0.87, 0.87]:
		put.call(Vector3(0.36, 1.0, 1.5), Vector3(x, 0.66, 0.02), c.darkened(0.07), 0.14)
	put.call(Vector3(1.34, 0.26, 1.2), Vector3(0, 0.8, 0.12), c.lightened(0.12), 0.1)
	for x in [-0.75, 0.75]:
		put.call(Vector3(0.12, 0.2, 0.12), Vector3(x, 0.1, 0.6), Color("8E6B4A"), 0.02)
	# A knitted throw over one arm.
	for k in 6:
		put.call(Vector3(0.4, 0.02, 0.1), Vector3(0.87, 1.17, -0.2 + k * 0.1), Color("E9D9BE" if k % 2 else "CDB3AE"), 0.006)
		put.call(Vector3(0.02, 0.5, 0.1), Vector3(1.062, 0.93, -0.2 + k * 0.1), Color("E9D9BE" if k % 2 else "CDB3AE"), 0.006)
	solid()


## A scratching post with a shelf, a feather mouse on a string.
func _post(p: Vector3) -> void:
	cyl(0.42, 0.07, p + Vector3(0, 0.035, 0), "C9B7A4", 24)
	for k in 17:
		cyl(0.1 if k % 2 else 0.107, 0.072, p + Vector3(0, 0.105 + k * 0.072, 0), "E0CBA0" if k % 2 else "D3BC8E", 14)
	cyl(0.4, 0.08, p + Vector3(0, 1.34, 0), "C9B7A4", 24)
	ring(p + Vector3(0, 1.38, 0), 0.36, 0.05, "D9C6B4")
	beam(p + Vector3(0.3, 1.3, 0.14), p + Vector3(0.32, 0.86, 0.16), 0.006, "EFE7D6", 4)
	sph(Vector3(0.1, 0.17, 0.1), p + Vector3(0.32, 0.79, 0.16), "9DB9CC", 12)
	for x in [-0.035, 0.035]:
		sph(Vector3(0.05, 0.05, 0.02), p + Vector3(0.32 + x, 0.74, 0.19), "D9A79A", 8)


## A wicker basket full of wool.
func _basket(p: Vector3) -> void:
	for k in 6:
		ring(p + Vector3(0, 0.06 + k * 0.085, 0), 0.42 + k * 0.022, 0.05, "CFAE7E" if k % 2 else "BF9C6C")
	cyl(0.42, 0.4, p + Vector3(0, 0.22, 0), "B18E60", 20, 0.5)
	for q in [[-0.22, 0.56, 0.1, 0.4, "D9A79A"], [0.2, 0.55, 0.14, 0.42, "9DB9CC"], [0.02, 0.6, -0.2, 0.42, "E6CF9A"], [0.0, 0.74, 0.05, 0.34, "A9C4A2"]]:
		_wool(p + Vector3(q[0], q[1], q[2]), q[3] / 2.0, q[4])


func _wool(c: Vector3, r: float, key: String) -> void:
	sph(Vector3.ONE * r * 2.0, c, key, 18)
	var dark := "#" + Color(key).darkened(0.12).to_html(false)
	for k in 7:
		ring(c, r * 0.985, r * 0.045, key if k % 2 else dark, Basis.from_euler(Vector3(0.5 * k, 0.9 * k, 0.35 * k + 0.4)))


func _plant(p: Vector3, s: float) -> void:
	cyl(0.26 * s, 0.46 * s, p + Vector3(0, 0.23 * s, 0), "D2A48C", 18, 0.34 * s)
	cyl(0.31 * s, 0.03, p + Vector3(0, 0.45 * s, 0), "7E6858", 18)
	start()
	for k in 11:
		var a := TAU * k / 11.0 * 2.0
		var l := (0.8 + 0.3 * (k % 3)) * s
		var d := Vector3(cos(a), 0, sin(a))
		var q := Vector3(-d.z, 0, d.x)
		var b := p + Vector3(0, 0.45 * s, 0)
		var mid := b + d * l * 0.28 + Vector3(0, l * 0.75, 0)
		var tip := b + d * l * 0.72 + Vector3(0, l * 0.85, 0)
		var col := Color("9DBB92" if k % 2 else "8CAE86")
		for side in [-1.0, 1.0]:
			tri3(b, mid + q * side * 0.13 * s, mid, (Vector3.UP + q * side * 0.5).normalized(), col)
			tri3(mid, mid + q * side * 0.13 * s, tip, (Vector3.UP + q * side * 0.5).normalized(), col.lightened(0.05))
	done(true)


func _front() -> void:
	var y := bed_y
	# A ball of wool, its thread wandering back over the rug.
	var c := Vector3(1.25, y + 0.2, 1.35)
	_wool(c, 0.19, "D98F8A")
	var last := c + Vector3(-0.1, -0.175, 0.08)
	for k in 26:
		var t := (k + 1) / 26.0
		var next := Vector3(lerpf(1.15, -1.5, t), y + 0.035, 1.45 + 0.28 * sin(t * 9.0) - 0.5 * t)
		beam(last, next, 0.011, "D98F8A", 5)
		last = next
	# Her bowl, and a dish of milk.
	var b := Vector3(-1.75, y, 2.15)
	cyl(0.3, 0.14, b + Vector3(0, 0.07, 0), "9DB9CC", 24, 0.25)
	cyl(0.22, 0.02, b + Vector3(0, 0.135, 0), "A77B58", 20)
	for k in 12:
		sph(Vector3.ONE * 0.06, b + Vector3(cos(k * 2.4) * 0.03 * (k % 6), 0.155, sin(k * 2.4) * 0.03 * (k % 6)), "BE8F66", 6)
	cyl(0.22, 0.07, b + Vector3(0.68, 0.035, 0.12), "F2E6D6", 24, 0.27)
	cyl(0.235, 0.01, b + Vector3(0.68, 0.068, 0.12), "FFFDF6", 20)
	# A felt fish and a bell ball.
	sph(Vector3(0.34, 0.08, 0.17), Vector3(0.15, y + 0.05, 2.1), "E6CF9A", 14, Basis(Vector3.UP, 0.5))
	prism([Vector2(0, 0), Vector2(0.14, 0.1), Vector2(0.14, -0.1)], 0.05, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.27, y + 0.05, 2.03)), "D8BC80")
	sph(Vector3.ONE * 0.2, Vector3(2.35, y + 0.1, 1.9), "D9BE78", 16)
	ring(Vector3(2.35, y + 0.1, 1.9), 0.1, 0.012, "B99A55")
