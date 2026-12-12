extends Node3D
## Material showcase: one sample of every world's four bridge materials, all
## in one view on a plain backdrop. A row per world, a column per role.
## Light and strong are shown as two truss panels, pull only as a post with
## two cables down to the deck, push only as a small arch.

const Model := preload("res://world/workbench_model.gd")
const Sets := preload("res://world/material_sets.gd")

const INK := Color("14262B")
const SOFT := Color("5C6E73")
const BACKDROP := "E8E5DF"
const COLS := [-2.85, -0.95, 0.95, 2.85]
const ROW_TOP := 6.15
const ROW_STEP := 2.18
const ROLE_Y := 7.55
const SCALE := 1.15          # samples are drawn a little larger than in a strip
const TURN := -28.0          # each sample is turned this far, in degrees, to show its depth

## Sample shapes, in simulation units (the span runs from x 100 to 200).
const TRUSS := {
	n = [Vector2(100, 0), Vector2(150, 0), Vector2(200, 0), Vector2(125, 44), Vector2(175, 44)],
	b = [[0, 1, "d"], [1, 2, "d"], [0, 3, "w"], [3, 1, "w"], [1, 4, "w"], [4, 2, "w"], [3, 4, "w"]],
}
const PULL := {
	n = [Vector2(100, 0), Vector2(150, 0), Vector2(200, 0), Vector2(100, 70)],
	b = [[0, 1, "d"], [1, 2, "d"], [0, 3, "w"], [3, 1, "s"], [3, 2, "s"]],
}
const ARCH := {
	n = [Vector2(100, 0), Vector2(125, 0), Vector2(150, 0), Vector2(175, 0), Vector2(200, 0),
		Vector2(100, -40), Vector2(125, -17.5), Vector2(150, -10), Vector2(175, -17.5), Vector2(200, -40)],
	b = [[0, 1, "d"], [1, 2, "d"], [2, 3, "d"], [3, 4, "d"],
		[5, 6, "brick"], [6, 7, "brick"], [7, 8, "brick"], [8, 9, "brick"],
		[0, 5, "brick"], [1, 6, "brick"], [3, 8, "brick"], [4, 9, "brick"]],
}
const SHAPES := [TRUSS, TRUSS, PULL, ARCH]

var _cam: Camera3D


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_setup_view()
	for r in Sets.ROLES.size():
		_label(Sets.ROLES[r][0], Vector3(COLS[r], ROLE_Y, 0), 56, SOFT)
	for w in Sets.WORLDS.size():
		var world: Dictionary = Sets.WORLDS[w]
		var y := ROW_TOP - w * ROW_STEP
		_label(world.name, Vector3(-3.72, y + 0.82, 0), 62, INK, HORIZONTAL_ALIGNMENT_LEFT)
		for r in Sets.ROLES.size():
			var entry: Array = world.sets[r]
			_sample(world.faceted, entry[1], SHAPES[r], Vector3(COLS[r], y, 0))
			_label(entry[0], Vector3(COLS[r], y - 0.66, 0), 44, INK)


func _setup_view() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(BACKDROP)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("F4F1EC")
	env.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# A front orthographic view, looking slightly down. The samples are
	# turned instead of the camera, so the rows stay level.
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.size = 8.0
	_cam.near = 1.0
	_cam.far = 80.0
	var yaw := 0.0
	var pitch := deg_to_rad(14.0)
	var target := Vector3(0, -0.05, 0)
	var pos := target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 30.0
	_cam.transform = Transform3D(Basis.looking_at(target - pos), pos)
	add_child(_cam)
	_cam.current = true

	var sun := DirectionalLight3D.new()
	sun.transform = Transform3D(Basis.looking_at(Vector3(0.4, -0.7, -0.6)), Vector3.ZERO)
	sun.light_energy = 0.95
	sun.shadow_opacity = 0.4
	sun.light_color = Color("FFF4E4")
	sun.shadow_enabled = true
	sun.shadow_bias = 0.02
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	# The backdrop: one plain wall behind everything, to catch the shadows.
	var wall := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	plane.orientation = PlaneMesh.FACE_Z
	wall.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(BACKDROP)
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	wall.material_override = mat
	wall.position = Vector3(0, 0, -0.75)
	add_child(wall)


## One material sample, centred on `at`.
func _sample(faceted: bool, keys: Dictionary, shape: Dictionary, at: Vector3) -> void:
	var style := {bridge = "real", steel = Color("A8432F")}
	style.merge(keys, true)
	if not style.has("deck"):
		style.deck = style.get("member", "steel")
	var model := Model.new()
	add_child(model)
	model._style = style
	# The faceted worlds have faceted round parts too.
	model.flat_shapes = faceted
	model._build_bridge(shape)
	var box := AABB()
	var first := true
	for c in model.get_children():
		if c is MeshInstance3D:
			var b: AABB = c.transform * c.get_aabb()
			box = b if first else box.merge(b)
			first = false
	model.rotation.y = deg_to_rad(TURN)
	model.scale = Vector3.ONE * SCALE
	model.position = at - (model.basis * box.get_center()) * Vector3(1, 1, 0)


func _label(text: String, at: Vector3, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.pixel_size = 0.004
	l.modulate = col
	l.horizontal_alignment = align
	l.shaded = false
	l.transform = Transform3D(_cam.global_transform.basis, at)
	add_child(l)
