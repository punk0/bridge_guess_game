extends Control
## A small side view of a vehicle for the load bar, in its colour, drawn to
## the same proportions as on the bridges (sim/bridge_sim.gd VEHICLES).

const Sim := preload("res://sim/bridge_sim.gd")
const Card := preload("res://style_test/scenario_card.gd")
const INK := Color("1E2328")

var key := "car"
## Draw as a line drawing in `line` (for blueprint paper) instead of in colour.
var outline := false
var line := Color.WHITE


func _draw() -> void:
	var v: Dictionary = Sim.VEHICLES[key]
	var h: float = Card.VEHICLE_HEIGHTS.get(key, 12.0)
	var r: float = v.r
	var length: float = v.wb + 2.4 * r
	# One scale for every vehicle, so their sizes compare: the bus fills the width.
	var s := minf(size.x / 76.0, size.y / 26.0)
	var base := Vector2((size.x - length * s) / 2.0, size.y - 1.0)
	var w0 := base + Vector2(r * 1.2, -r) * s
	var w1 := w0 + Vector2(v.wb, 0) * s
	var back := w0 + Vector2(-r * 1.2, -r * 0.4) * s
	var front := w1 + Vector2(r * 1.2, -r * 0.4) * s
	var up := Vector2(0, -h * s)
	var body := PackedVector2Array([back, front, front + up, back + up])
	if key == "pickup":
		var mid := back.lerp(front, 0.45)
		body = PackedVector2Array([back, front, front + up, mid + up, mid + up * 0.55, back + up * 0.55])
	if outline:
		draw_colored_polygon(body, Color(line, 0.12))
		draw_polyline(body + PackedVector2Array([body[0]]), line, 1.5, true)
		for c in [w0, w1]:
			draw_circle(c, r * s, Color("1F5799"))
			draw_circle(c, r * s, line, false, 1.5, true)
			draw_circle(c, r * s * 0.3, line)
		return
	draw_colored_polygon(body, Card.VEHICLE_COLOURS.get(key, INK))
	draw_polyline(body + PackedVector2Array([body[0]]), Color(INK, 0.6), 1.0, true)
	for c in [w0, w1]:
		draw_circle(c, r * s, INK)
		draw_circle(c, r * s * 0.45, Color("B8BEC4"))
