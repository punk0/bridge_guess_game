extends Control
## A bar: how loaded a bridge's most loaded piece is now, as a share of
## breaking, over a darker bar as far as the highest it has been.

var now := 0.0
var peak := 0.0
var back := Color("E6EAE7")


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), back)
	var f := clampf(now, 0.0, 1.0)
	var colour := Color("4CA36B").lerp(Color("E0A030"), clampf((f - 0.5) / 0.3, 0.0, 1.0))
	colour = colour.lerp(Color("D23A2A"), clampf((f - 0.8) / 0.2, 0.0, 1.0))
	# The highest so far, behind: the same colour, darker (dark green behind
	# the light green).
	draw_rect(Rect2(0, 0, w * clampf(peak, 0.0, 1.0), h), colour.darkened(0.45))
	draw_rect(Rect2(0, 0, w * f, h), colour)
