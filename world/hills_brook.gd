## Green hills, level 1's valley: Brook. The farm, the sheep and the wind
## turbine of the first world picture (world/hills_smooth.gd), on the rich
## landscape (world/hills_land.gd).
extends "res://world/hills_land.gd"

const STREAM := [[0.3, -2.6, 0.2], [-0.35, -3.1, 0.24], [0.2, -4.6, 0.24], [-0.15, -6.2, 0.28], [0.5, 1.9, 0.16], [-0.6, -1.5, 0.13]]


func build() -> void:
	m.flat_shapes = true
	rng.seed = 23
	noise.seed = 6
	noise.frequency = 0.25
	# The farm, its yard, the sheep field, the turbine, the picnic table.
	keep_out = [[-3.7, -3.4, 0.9], [-5.2, -5.2, 1.0], [-4.9, -1.9, 0.7], [-3.5, -1.5, 0.6], [3.0, 1.6, 0.35]]
	_rich_start(23, STREAM)
	_road()
	_abutments()
	_bridge_ends()
	_roadside()
	_piers()
	_farm()
	_sheep_field()
	_turbine(turbine.at, turbine.size, turbine.tower)
	_river_details()
	_near_bridge()
	_scatter()
	_foreground()
	_shore()
	_clouds()
	_outcrops()
	_edge_stones(-9.0, 4.6)
	_far_wood(-9.0, 9.0, -17.0, -12.0, 60, ["A9CF8C", "B7D898", "9CC484", "C2DDA4"])
	_cover_r(400, -8.5, 3.4)
	_cover_r(120, 0.5, 2.6, 0.75, 1.15)
	grow()


func _face_colour(mid: Vector3, n: Vector3) -> Color:
	return _bank_face(_colour(mid.x, mid.z), mid, n, Color("E2CCA8"), Color("CBB08C"), Color("DAD4C2"), Color("7FB54E"))


func _rock_depth(_side: float, _p: Vector3) -> float:
	return 0.085
