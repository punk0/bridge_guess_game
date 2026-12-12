extends Control
## A short piece of one material between two joints, as it is drawn on the
## bridges (style_test/scenario_card.gd colours and widths), for the intro.

const Card := preload("res://style_test/scenario_card.gd")
const INK := Color("2B3036")

var role := "light"


func _draw() -> void:
	var y := size.y / 2.0
	var a := Vector2(6, y)
	var b := Vector2(size.x - 6, y)
	draw_line(a, b, Card.ROLE_COLOURS[role], Card.ROLE_WIDTHS[role] * 1.6, true)
	for p in [a, b]:
		draw_circle(p, 3.2, INK)
