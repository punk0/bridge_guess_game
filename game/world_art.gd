extends Control
## A flat 2D picture of a world for the world select screen: faceted ground
## (each facet a slightly different shade), smooth water and made surfaces,
## and the world's signature bridge. Drawn in a 200 x 120 space, scaled to
## cover the control and centred on the bridge. `locked` turns it into a dark
## silhouette.

const W := 200.0
const H := 120.0
const FOCUS_Y := 64.0

const DARK_SHADER := """
shader_type canvas_item;
uniform float amount = 1.0;
uniform float pop = 0.0;
void fragment() {
	// COLOR already holds the picture; times the picture again is the deeper
	// look the silhouettes and the pop were tuned with. Without pop, an opened
	// world ends at its picture's own colours.
	vec4 c = COLOR * texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 lively = mix(COLOR.rgb, mix(vec3(l), c.rgb, 1.2), pop);
	lively = clamp((lively - 0.5) * (1.0 + 0.08 * pop) + 0.5, 0.0, 1.0);
	vec3 dark = vec3(0.075, 0.09, 0.12) + l * vec3(0.13, 0.15, 0.19);
	COLOR = vec4(mix(lively, dark, amount), c.a);
}
"""

static var _dark: ShaderMaterial
static var _pop: ShaderMaterial

var world := "hills"
var locked := false:
	set(v):
		locked = v
		material = dark_material() if v else null
		queue_redraw()


static func dark_material() -> ShaderMaterial:
	if _dark == null:
		_dark = ShaderMaterial.new()
		_dark.shader = Shader.new()
		_dark.shader.code = DARK_SHADER
	return _dark


## The same shader with no darkening and a little more colour and contrast,
## so the pictures of open worlds stand out on the screen.
static func pop_material() -> ShaderMaterial:
	if _pop == null:
		_pop = dark_material().duplicate()
		_pop.set_shader_parameter("amount", 0.0)
		_pop.set_shader_parameter("pop", 1.0)
	return _pop


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var s: float = maxf(size.x / W, size.y / H)
	var off := Vector2((size.x - W * s) / 2.0, size.y / 2.0 - FOCUS_Y * s)
	draw_set_transform(off, 0.0, Vector2(s, s))
	match world:
		"hills": _hills()
		"lab": _lab()
		"toy": _toy()
		"urban": _urban()
		"industrial": _industrial()
		"wasteland": _wasteland()
		"jungle": _jungle()
		"space": _space()


# --- The worlds --------------------------------------------------------------

func _hills() -> void:
	_sky(Color("8EC0EA"), Color("EEF3E6"), 66)
	_disc(Vector2(158, 24), 13, Color(1, 0.95, 0.8, 0.35))
	_disc(Vector2(158, 24), 8, Color("FFEBB0"))
	_ridge([Vector2(-60, 56), Vector2(-10, 44), Vector2(30, 52), Vector2(70, 36), Vector2(108, 50),
		Vector2(146, 38), Vector2(190, 50), Vector2(260, 42)], 90, Color("A9C994"), 1)
	_ridge([Vector2(-60, 64), Vector2(0, 58), Vector2(40, 62), Vector2(80, 56), Vector2(120, 62),
		Vector2(170, 55), Vector2(260, 60)], 90, Color("8DBB74"), 2)
	_ridge([Vector2(-60, 66), Vector2(-10, 64), Vector2(28, 66), Vector2(52, 72), Vector2(100, 80)], 160,
		Color("6FA85A"), 3)
	_ridge([Vector2(100, 80), Vector2(148, 72), Vector2(176, 65), Vector2(260, 64)], 160, Color("6FA85A"), 4)
	# The river, widening toward the viewer.
	_poly([Vector2(62, 78), Vector2(138, 78), Vector2(162, 160), Vector2(38, 160)], Color("5E9FCB"))
	_poly([Vector2(66, 92), Vector2(134, 92), Vector2(135, 95), Vector2(65, 95)], Color("8BC0E2"))
	_poly([Vector2(58, 108), Vector2(142, 108), Vector2(143, 110), Vector2(57, 110)], Color("8BC0E2"))
	# A red barn and a few pines.
	_poly([Vector2(12, 56), Vector2(30, 56), Vector2(30, 66), Vector2(12, 66)], Color("B5452F"))
	_poly([Vector2(10, 57), Vector2(21, 49), Vector2(32, 57)], Color("7E2E22"))
	_poly([Vector2(18, 60), Vector2(24, 60), Vector2(24, 66), Vector2(18, 66)], Color("EADFC8"))
	for p in [Vector2(176, 63), Vector2(186, 61), Vector2(194, 64), Vector2(40, 64)]:
		_pine(p, 9.0, Color("3F7A45"))
	# Stone abutments and a red oxide Warren truss.
	_block(Vector2(48, 70), Vector2(14, 16), Color("A8A49A"))
	_block(Vector2(138, 70), Vector2(14, 16), Color("A8A49A"))
	_truss(55, 145, 70, 14, 6, [Color("A8432F")], 1.6, Color("8E8A84"))
	_van(Vector2(76, 70), Color("E1B23C"))


func _lab() -> void:
	_sky(Color("DDE5E1"), Color("EAEFEC"), 72)
	# Whiteboard with a sketch on it.
	_poly([Vector2(14, 12), Vector2(96, 12), Vector2(96, 50), Vector2(14, 50)], Color("9AA4A6"))
	_poly([Vector2(16, 14), Vector2(94, 14), Vector2(94, 48), Vector2(16, 48)], Color("FBFCFC"))
	var sk := Color("3E6FB8")
	draw_line(Vector2(26, 40), Vector2(84, 40), sk, 0.9, true)
	for i in 4:
		var x := 26.0 + i * 14.5
		draw_line(Vector2(x, 40), Vector2(x + 7.25, 28), sk, 0.8, true)
		draw_line(Vector2(x + 7.25, 28), Vector2(x + 14.5, 40), sk, 0.8, true)
	draw_line(Vector2(33.25, 28), Vector2(76.75, 28), sk, 0.8, true)
	draw_line(Vector2(50, 21), Vector2(60, 21), Color("D04A3A"), 0.9, true)
	draw_line(Vector2(55, 18), Vector2(55, 24), Color("D04A3A"), 0.9, true)
	# Glassware on a shelf.
	_poly([Vector2(122, 40), Vector2(196, 40), Vector2(196, 43), Vector2(122, 43)], Color("B8A88E"))
	_poly([Vector2(132, 22), Vector2(136, 22), Vector2(136, 29), Vector2(143, 40), Vector2(125, 40),
		Vector2(132, 29)], Color(0.85, 0.93, 0.95, 0.9))
	_poly([Vector2(129, 34), Vector2(139, 34), Vector2(143, 40), Vector2(125, 40)], Color("4FB3A6"))
	_poly([Vector2(152, 26), Vector2(164, 26), Vector2(164, 40), Vector2(152, 40)], Color(0.85, 0.93, 0.95, 0.9))
	_poly([Vector2(152, 33), Vector2(164, 33), Vector2(164, 40), Vector2(152, 40)], Color("E7A64A"))
	_poly([Vector2(174, 30), Vector2(182, 30), Vector2(182, 40), Vector2(174, 40)], Color(0.85, 0.93, 0.95, 0.9))
	# Table with a green cutting mat.
	_poly([Vector2(-60, 72), Vector2(260, 72), Vector2(260, 160), Vector2(-60, 160)], Color("C9B08A"))
	_poly([Vector2(-20, 74), Vector2(220, 74), Vector2(232, 108), Vector2(-32, 108)], Color("2F7A61"))
	for i in 12:
		var x := -20.0 + i * 20.0
		draw_line(Vector2(x, 74), Vector2(x + (x - 100) * 0.05, 108), Color(1, 1, 1, 0.16), 0.4, true)
	for y in [82.0, 91.0, 100.0]:
		draw_line(Vector2(-30, y), Vector2(230, y), Color(1, 1, 1, 0.16), 0.4, true)
	# Steel blocks and a balsa truss with a test cart.
	_block(Vector2(48, 60), Vector2(16, 16), Color("8E979E"))
	_block(Vector2(136, 60), Vector2(16, 16), Color("8E979E"))
	_truss(56, 144, 60, 13, 6, [Color("E3C48C")], 1.4, Color("D9B97E"), Color("C27A3E"))
	_poly([Vector2(70, 52), Vector2(84, 52), Vector2(84, 59), Vector2(70, 59)], Color("5D6B76"))
	_disc(Vector2(73, 59.5), 1.6, Color("22272B"))
	_disc(Vector2(81, 59.5), 1.6, Color("22272B"))


func _toy() -> void:
	_sky(Color("B7D6E0"), Color("D8E8E6"), 70)
	# A framed picture and a skirting board.
	_poly([Vector2(140, 12), Vector2(176, 12), Vector2(176, 38), Vector2(140, 38)], Color("E9C46A"))
	_poly([Vector2(143, 15), Vector2(173, 15), Vector2(173, 35), Vector2(143, 35)], Color("F7F1E3"))
	_disc(Vector2(166, 21), 3, Color("F2A541"))
	_poly([Vector2(146, 34), Vector2(155, 24), Vector2(164, 34)], Color("58B368"))
	_poly([Vector2(-60, 66), Vector2(260, 66), Vector2(260, 70), Vector2(-60, 70)], Color("F4EFE6"))
	# Wooden floor and a blue rug for the river.
	_poly([Vector2(-60, 70), Vector2(260, 70), Vector2(260, 160), Vector2(-60, 160)], Color("D9A86C"))
	for i in 9:
		var y := 74.0 + i * 7.0
		draw_line(Vector2(-60, y), Vector2(260, y), Color("C4925A"), 0.5, true)
	_ellipse(Vector2(100, 94), 54, 14, Color("3D73B8"))
	_ellipse(Vector2(100, 94), 48, 11, Color("5A8FD0"))
	# Toy blocks, a lolly-stick truss and a toy car.
	_block(Vector2(44, 54), Vector2(18, 18), Color("E4572E"))
	_block(Vector2(48, 40), Vector2(12, 14), Color("F2B92E"))
	_block(Vector2(138, 54), Vector2(18, 18), Color("3E8ED0"))
	_truss(58, 142, 54, 15, 5, [Color("E4572E"), Color("3E8ED0"), Color("F2B92E"), Color("58B368")], 2.4,
		Color("F1E3C6"), Color("FFFFFF"))
	_poly([Vector2(90, 46), Vector2(104, 46), Vector2(106, 50), Vector2(106, 53), Vector2(88, 53), Vector2(88, 50)],
		Color("D62F2F"))
	_poly([Vector2(93, 43), Vector2(101, 43), Vector2(103, 46), Vector2(91, 46)], Color("F2F2F2"))
	_disc(Vector2(92, 53.5), 2.2, Color("F2B92E"))
	_disc(Vector2(102, 53.5), 2.2, Color("F2B92E"))
	# A ball.
	_disc(Vector2(176, 78), 8, Color("E4572E"))
	_poly([Vector2(168, 77), Vector2(184, 77), Vector2(184, 80), Vector2(168, 80)], Color("FFFFFF"))


func _urban() -> void:
	_sky(Color("8DB8E4"), Color("E9EEF1"), 70)
	var tones := [Color("A9B6C4"), Color("8E9DAE"), Color("B9C2CB"), Color("7D8C9C")]
	var x := -50.0
	var i := 0
	while x < 250.0:
		var w := 10.0 + float((i * 37) % 13)
		var h := 22.0 + float((i * 53) % 34)
		var c: Color = tones[i % tones.size()]
		_poly([Vector2(x, 70 - h), Vector2(x + w, 70 - h), Vector2(x + w, 70), Vector2(x, 70)], c)
		for wy in range(int(70 - h + 4), 66, 5):
			for wx in range(int(x + 2), int(x + w - 2), 4):
				_poly([Vector2(wx, wy), Vector2(wx + 2, wy), Vector2(wx + 2, wy + 2), Vector2(wx, wy + 2)],
					c.lightened(0.28))
		x += w + 1.0
		i += 1
	# Embankment walls, the canal and the road along the top.
	_poly([Vector2(50, 78), Vector2(150, 78), Vector2(160, 160), Vector2(40, 160)], Color("4A7FA8"))
	_poly([Vector2(60, 92), Vector2(140, 92), Vector2(141, 94), Vector2(59, 94)], Color("78A6C8"))
	_poly([Vector2(-60, 72), Vector2(52, 72), Vector2(52, 160), Vector2(-60, 160)], Color("B7AEA2"))
	_poly([Vector2(148, 72), Vector2(260, 72), Vector2(260, 160), Vector2(148, 160)], Color("B7AEA2"))
	for y in [84.0, 96.0, 108.0]:
		draw_line(Vector2(-60, y), Vector2(52, y), Color("A39A8E"), 0.5, true)
		draw_line(Vector2(148, y), Vector2(260, y), Color("A39A8E"), 0.5, true)
	_poly([Vector2(-60, 69), Vector2(260, 69), Vector2(260, 73), Vector2(-60, 73)], Color("50575E"))
	# A cable-stayed bridge: one pylon and a fan of stays.
	var top := Vector2(100, 28)
	for k in 5:
		var d := 10.0 + k * 9.5
		draw_line(top + Vector2(0, 3 + k * 1.5), Vector2(100 - d, 70), Color("EEF2F5"), 0.6, true)
		draw_line(top + Vector2(0, 3 + k * 1.5), Vector2(100 + d, 70), Color("EEF2F5"), 0.6, true)
	_poly([Vector2(98.2, 28), Vector2(101.8, 28), Vector2(102.6, 80), Vector2(97.4, 80)], Color("E2E6EA"))
	_poly([Vector2(36, 68.5), Vector2(164, 68.5), Vector2(164, 72.5), Vector2(36, 72.5)], Color("7E8B98"))
	for lx in [24.0, 176.0]:
		draw_line(Vector2(lx, 69), Vector2(lx, 54), Color("3A4148"), 0.8, true)
		_disc(Vector2(lx, 54), 1.6, Color("FFE08A"))
	# A taxi.
	_poly([Vector2(70, 63), Vector2(84, 63), Vector2(86, 66), Vector2(86, 68.5), Vector2(68, 68.5), Vector2(68, 66)],
		Color("F2C230"))
	_disc(Vector2(72, 68.8), 1.5, Color("22272B"))
	_disc(Vector2(82, 68.8), 1.5, Color("22272B"))


func _industrial() -> void:
	_sky(Color("CDB98E"), Color("ECE0C2"), 72)
	_disc(Vector2(150, 26), 10, Color(1, 0.97, 0.85, 0.6))
	# A brick mill with rows of windows, and two chimneys with smoke.
	_poly([Vector2(4, 30), Vector2(70, 30), Vector2(70, 72), Vector2(4, 72)], Color("8E4A35"))
	_poly([Vector2(2, 30), Vector2(37, 20), Vector2(72, 30)], Color("5A3A30"))
	for row in 4:
		for col in 6:
			var wx := 9.0 + col * 10.0
			var wy := 35.0 + row * 9.0
			_poly([Vector2(wx, wy), Vector2(wx + 5, wy), Vector2(wx + 5, wy + 5), Vector2(wx, wy + 5)],
				Color("E2C27E"))
	for cx in [80.0, 176.0]:
		_poly([Vector2(cx, 6), Vector2(cx + 7, 6), Vector2(cx + 8, 72), Vector2(cx - 1, 72)], Color("7A3E2D"))
		for k in 4:
			_disc(Vector2(cx + 4 + k * 6.5, 2 - k * 2.5), 4.0 + k * 1.2, Color(0.55, 0.52, 0.5, 0.45 - k * 0.08))
	_poly([Vector2(150, 44), Vector2(200, 44), Vector2(200, 72), Vector2(150, 72)], Color("7F4636"))
	_ridge([Vector2(-60, 72), Vector2(260, 72)], 160, Color("6E6A54"), 5)
	# A canal in bottle green, crossed by a brick viaduct.
	_poly([Vector2(-60, 96), Vector2(260, 96), Vector2(260, 160), Vector2(-60, 160)], Color("3C5A4C"))
	_poly([Vector2(-60, 100), Vector2(260, 100), Vector2(260, 102), Vector2(-60, 102)], Color("557A66"))
	var brick := Color("9A5238")
	var spans := [[-30.0, 20.0], [26.0, 76.0], [82.0, 132.0], [138.0, 188.0], [194.0, 244.0]]
	_poly([Vector2(-60, 62), Vector2(260, 62), Vector2(260, 68), Vector2(-60, 68)], brick)
	for sp in spans:
		var a: float = sp[0]
		var b: float = sp[1]
		var pts := PackedVector2Array([Vector2(a, 68), Vector2(b, 68)])
		for k in range(13):
			var t := PI * float(k) / 12.0
			pts.append(Vector2((a + b) / 2.0 + cos(t) * (b - a) / 2.0, 92.0 - sin(t) * 18.0))
		draw_colored_polygon(pts, brick)
		_poly([Vector2(b, 68), Vector2(b + 6, 68), Vector2(b + 6, 104), Vector2(b, 104)], brick.darkened(0.12))
	for k in 30:
		var rx := -60.0 + k * 11.0
		draw_line(Vector2(rx, 56), Vector2(rx, 62), Color("2E4A3A"), 0.7, true)
	draw_line(Vector2(-60, 56), Vector2(260, 56), Color("2E4A3A"), 0.9, true)


func _wasteland() -> void:
	_sky(Color("7FA9B0"), Color("EBC9A0"), 62)
	_disc(Vector2(40, 22), 9, Color(1, 0.98, 0.9, 0.5))
	_disc(Vector2(40, 22), 6, Color("FFF6E0"))
	_ridge([Vector2(-60, 54), Vector2(20, 54), Vector2(26, 46), Vector2(60, 46), Vector2(66, 54),
		Vector2(150, 52), Vector2(156, 42), Vector2(196, 42), Vector2(204, 52), Vector2(260, 52)], 90,
		Color("E2BF98"), 6)
	_poly([Vector2(56, 104), Vector2(144, 104), Vector2(170, 160), Vector2(30, 160)], Color("C9A57C"))
	for k in 5:
		var cx := 70.0 + k * 14.0
		draw_line(Vector2(cx, 112 + k % 2 * 4), Vector2(cx + 8, 116 + k % 3 * 3), Color("AD8962"), 0.6, true)
	_ridge([Vector2(-60, 58), Vector2(-20, 50), Vector2(20, 54), Vector2(50, 56), Vector2(64, 62),
		Vector2(68, 108)], 160, Color("D4A979"), 7)
	_ridge([Vector2(132, 108), Vector2(136, 62), Vector2(152, 56), Vector2(186, 50), Vector2(260, 56)], 160,
		Color("D4A979"), 8)
	# A scrap truss, patched and uneven, and a wreck on the bank.
	var rust := [Color("9C6644"), Color("7E8C8F"), Color("8A5A3C")]
	_truss(64, 136, 58, 13, 5, rust, 1.5, Color("6E4A35"))
	draw_line(Vector2(78, 45), Vector2(92, 58), Color("5C5F60"), 0.6, true)
	_poly([Vector2(8, 50), Vector2(30, 50), Vector2(32, 54), Vector2(32, 57), Vector2(6, 57), Vector2(6, 53)],
		Color("8A5A3C"))
	_poly([Vector2(12, 46), Vector2(24, 46), Vector2(28, 50), Vector2(10, 50)], Color("6E4A35"))
	_disc(Vector2(11, 57), 2.2, Color("3A2E28"))
	_disc(Vector2(27, 57.5), 2.2, Color("3A2E28"))
	_poly([Vector2(84, 50), Vector2(100, 50), Vector2(103, 54), Vector2(103, 57), Vector2(82, 57), Vector2(82, 53)],
		Color("A8763E"))
	_disc(Vector2(86, 57.5), 1.8, Color("2A2420"))
	_disc(Vector2(99, 57.5), 1.8, Color("2A2420"))


func _jungle() -> void:
	_sky(Color("BCD8CB"), Color("E9F1E6"), 60)
	_ridge([Vector2(-60, 50), Vector2(-20, 26), Vector2(10, 40), Vector2(36, 18), Vector2(64, 44),
		Vector2(100, 30), Vector2(128, 46), Vector2(160, 20), Vector2(196, 40), Vector2(260, 30)], 100,
		Color("8FB39C"), 9)
	_poly([Vector2(-60, 44), Vector2(260, 44), Vector2(260, 54), Vector2(-60, 54)], Color(1, 1, 1, 0.35))
	_ridge([Vector2(-60, 52), Vector2(0, 42), Vector2(40, 50), Vector2(90, 40), Vector2(140, 48),
		Vector2(190, 38), Vector2(260, 46)], 110, Color("5F8F6A"), 10)
	_poly([Vector2(60, 100), Vector2(140, 100), Vector2(150, 160), Vector2(50, 160)], Color("2E5A47"))
	_ridge([Vector2(-60, 54), Vector2(10, 50), Vector2(46, 52), Vector2(64, 56), Vector2(70, 110)], 160,
		Color("3C7048"), 11)
	_ridge([Vector2(130, 110), Vector2(136, 56), Vector2(160, 50), Vector2(200, 54), Vector2(260, 50)], 160,
		Color("3C7048"), 12)
	# Rice terraces on the left, a waterfall on the right, mist in the gorge.
	for k in 4:
		var ty := 58.0 + k * 8.0
		draw_line(Vector2(-60, ty), Vector2(50 - k * 2, ty + 1), Color("7FB069"), 1.4, true)
	_poly([Vector2(160, 54), Vector2(168, 54), Vector2(166, 112), Vector2(156, 112)], Color("E6F2F2"))
	_poly([Vector2(162, 54), Vector2(164, 54), Vector2(162, 112), Vector2(160, 112)], Color("FFFFFF"))
	_poly([Vector2(-60, 92), Vector2(260, 92), Vector2(260, 110), Vector2(-60, 110)], Color(1, 1, 1, 0.38))
	# A rope walkway: a sagging deck of planks and two hand ropes.
	var a := Vector2(66, 56)
	var b := Vector2(134, 56)
	var prev := Vector2.ZERO
	for k in range(25):
		var t := float(k) / 24.0
		var p := a.lerp(b, t) + Vector2(0, sin(t * PI) * 10.0)
		_poly([p + Vector2(-0.9, -0.6), p + Vector2(0.9, -0.6), p + Vector2(0.9, 1.2), p + Vector2(-0.9, 1.2)],
			Color("8B6A3E"))
		var r := p + Vector2(0, -8.0 + sin(t * PI) * 1.5)
		if k % 3 == 0:
			draw_line(p, r, Color("C9A66B"), 0.4, true)
		if k > 0:
			draw_line(prev, r, Color("C9A66B"), 0.6, true)
		prev = r
	for p in [Vector2(30, 52), Vector2(44, 54), Vector2(176, 50), Vector2(190, 52)]:
		_palm(p)
	# Old stone ruins.
	_block(Vector2(206, 44), Vector2(14, 10), Color("9A9C88"))
	_block(Vector2(209, 38), Vector2(8, 6), Color("8C8E7C"))


func _space() -> void:
	_sky(Color("05060E"), Color("12152A"), 70)
	for k in 70:
		var sx := fmod(float(k) * 37.3, 260.0) - 30.0
		var sy := fmod(float(k) * 23.7 + float(k * k) * 0.37, 70.0)
		_disc(Vector2(sx, sy), 0.35 + float(k % 3) * 0.2, Color(1, 1, 1, 0.5 + float(k % 4) * 0.12))
	_disc(Vector2(156, 22), 11, Color("3E7BD1"))
	_poly([Vector2(150, 16), Vector2(158, 14), Vector2(160, 20), Vector2(154, 24)], Color("5FAA62"))
	_poly([Vector2(158, 26), Vector2(164, 24), Vector2(165, 29), Vector2(160, 31)], Color("5FAA62"))
	_poly([Vector2(148, 26), Vector2(152, 24), Vector2(154, 28)], Color("F2F4F8"))
	_ridge([Vector2(-60, 62), Vector2(-10, 54), Vector2(40, 60), Vector2(90, 52), Vector2(140, 58),
		Vector2(200, 50), Vector2(260, 58)], 100, Color("5D616C"), 13)
	_poly([Vector2(62, 70), Vector2(138, 70), Vector2(150, 160), Vector2(50, 160)], Color("1E2029"))
	_ridge([Vector2(-60, 66), Vector2(0, 62), Vector2(40, 64), Vector2(62, 68), Vector2(66, 112)], 160,
		Color("A3A7B1"), 14)
	_ridge([Vector2(134, 112), Vector2(138, 68), Vector2(160, 63), Vector2(200, 64), Vector2(260, 60)], 160,
		Color("A3A7B1"), 15)
	_ellipse(Vector2(20, 78), 9, 2.6, Color("878B95"))
	_ellipse(Vector2(182, 82), 12, 3.2, Color("878B95"))
	_ellipse(Vector2(40, 96), 6, 1.8, Color("878B95"))
	# A white truss with orange joints, and a rover.
	_truss(64, 136, 66, 13, 5, [Color("E6E9EE")], 1.4, Color("AEB6C2"), Color("F08A2C"))
	_poly([Vector2(20, 56), Vector2(38, 56), Vector2(38, 62), Vector2(20, 62)], Color("E8EAEE"))
	_poly([Vector2(24, 52), Vector2(32, 52), Vector2(32, 56), Vector2(24, 56)], Color("C9CDD4"))
	draw_line(Vector2(34, 56), Vector2(36, 47), Color("C9CDD4"), 0.5, true)
	_disc(Vector2(36, 47), 1.4, Color("F08A2C"))
	for wx in [22.0, 29.0, 36.0]:
		_disc(Vector2(wx, 63), 2.2, Color("3A3D45"))


# --- Drawing helpers -----------------------------------------------------------

func _sky(top: Color, horizon: Color, horizon_y: float) -> void:
	var pts := PackedVector2Array([Vector2(-200, -120), Vector2(400, -120), Vector2(400, horizon_y),
		Vector2(-200, horizon_y), Vector2(-200, 200), Vector2(400, 200)])
	draw_polygon(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]),
		PackedColorArray([top, top, horizon, horizon]))
	draw_colored_polygon(PackedVector2Array([pts[3], pts[2], pts[5], pts[4]]), horizon)


func _poly(pts: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)


func _disc(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col, true, -1.0, true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var t := TAU * float(k) / 32.0
		pts.append(c + Vector2(cos(t) * rx, sin(t) * ry))
	draw_colored_polygon(pts, col)


## A shade of `col` that varies a little with `n`, for facets.
func _shade(col: Color, n: float) -> Color:
	var h := absf(fmod(sin(n * 12.9898) * 43758.5453, 1.0))
	return col.lightened((h - 0.5) * 0.16) if h > 0.5 else col.darkened((0.5 - h) * 0.16)


## Faceted ground: the outline `pts`, filled down to `base`, cut into
## triangles that each get a slightly different shade.
func _ridge(pts: Array, base: float, col: Color, seed: int) -> void:
	var fill := PackedVector2Array(pts)
	fill.append(Vector2(pts[-1].x, base))
	fill.append(Vector2(pts[0].x, base))
	draw_colored_polygon(fill, col)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var depth := minf(14.0, (base - maxf(a.y, b.y)) * 0.5)
		var m := (a + b) / 2.0 + Vector2((float((seed * 7 + i * 5) % 9) - 4.0), depth)
		var n := float(seed * 31 + i * 7)
		_poly([a, b, m], _shade(col.lightened(0.05), n))
		_poly([a, m, Vector2(a.x, base)], _shade(col, n + 1.0))
		_poly([m, b, Vector2(b.x, base)], _shade(col, n + 2.0))
		_poly([Vector2(a.x, base), m, Vector2(b.x, base)], _shade(col.darkened(0.06), n + 3.0))


## A block with a lit top face, standing on `top_left`.
func _block(top_left: Vector2, sz: Vector2, col: Color) -> void:
	_poly([top_left, top_left + Vector2(sz.x, 0), top_left + sz, top_left + Vector2(0, sz.y)], col)
	_poly([top_left, top_left + Vector2(sz.x, 0), top_left + Vector2(sz.x - 1.5, 2.2),
		top_left + Vector2(1.5, 2.2)], col.lightened(0.18))
	_poly([top_left + Vector2(sz.x * 0.55, 0), top_left + Vector2(sz.x, 0), top_left + sz,
		top_left + Vector2(sz.x * 0.7, sz.y)], col.darkened(0.08))


## A Warren truss over a deck at height `y`; `cols` colours the members in turn.
func _truss(x0: float, x1: float, y: float, h: float, panels: int, cols: Array, w: float,
		deck: Color, pin := Color(0, 0, 0, 0)) -> void:
	var step := (x1 - x0) / float(panels)
	draw_line(Vector2(x0 - 2, y + 0.8), Vector2(x1 + 2, y + 0.8), deck, w * 1.5, true)
	var joints: Array = []
	var k := 0
	for i in panels:
		var p0 := Vector2(x0 + i * step, y)
		var p1 := Vector2(x0 + (i + 0.5) * step, y - h)
		var p2 := Vector2(x0 + (i + 1) * step, y)
		draw_line(p0, p1, cols[k % cols.size()], w, true)
		k += 1
		draw_line(p1, p2, cols[k % cols.size()], w, true)
		k += 1
		if i < panels - 1:
			draw_line(p1, p1 + Vector2(step, 0), cols[k % cols.size()], w, true)
			k += 1
		joints.append(p0)
		joints.append(p1)
	joints.append(Vector2(x1, y))
	draw_line(Vector2(x0, y), Vector2(x1, y), cols[0], w, true)
	if pin.a > 0.0:
		for j in joints:
			_disc(j, w * 0.75, pin)


func _pine(base: Vector2, h: float, col: Color) -> void:
	_poly([base + Vector2(-h * 0.35, 0), base + Vector2(0, -h), base + Vector2(0, 0)], col)
	_poly([base + Vector2(0, 0), base + Vector2(0, -h), base + Vector2(h * 0.35, 0)], col.darkened(0.15))


func _palm(base: Vector2) -> void:
	draw_line(base, base + Vector2(2, -9), Color("6B4E2E"), 0.9, true)
	var top := base + Vector2(2, -9)
	for d in [Vector2(-6, 2), Vector2(6, 2), Vector2(-4, -3), Vector2(4, -3), Vector2(0, -4)]:
		_poly([top, top + d, top + d * 0.6 + Vector2(0, 1.5)], Color("2F6B3A"))


func _van(at: Vector2, col: Color) -> void:
	_poly([at + Vector2(0, -7), at + Vector2(11, -7), at + Vector2(14, -4), at + Vector2(14, -1.5),
		at + Vector2(0, -1.5)], col)
	_poly([at + Vector2(10.5, -6.3), at + Vector2(12.6, -4), at + Vector2(10.5, -4)], Color("CFE3F0"))
	_disc(at + Vector2(3, -1.2), 1.4, Color("22272B"))
	_disc(at + Vector2(11, -1.2), 1.4, Color("22272B"))
