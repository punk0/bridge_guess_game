extends SceneTree
## Renders each vehicle as the 3D view builds it (world/level_view.gd), seen
## from the side and a little above, on a transparent background, into
## assets/vehicles/icons/<key>.png for the level screen's test bar. Every icon
## uses the same scale and canvas, so a truck's icon is bigger than a car's.
## Run: godot --path . --script res://tools/make_vehicle_icons.gd

const View := preload("res://world/level_view.gd")
const Sim := preload("res://sim/bridge_sim.gd")
const W := 260
const H := 180
## World units across the canvas: the longest vehicle (the bus, 56 wheelbase)
## fits with a little room.
const SPAN := 1.1

var vp := SubViewport.new()
var holder := Node3D.new()
var keys: Array = Sim.VEHICLES.keys()
var i := -1
var wait := 0
var shots := {}


func _init() -> void:
	vp.size = Vector2i(W, H)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var world := Node3D.new()
	vp.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.4
	sun.shadow_enabled = false
	world.add_child(sun)
	sun.basis = Basis.looking_at(Vector3(-0.5, -0.85, -0.45))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("C9D6EE")
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	world.add_child(holder)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPAN * H / W
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	world.add_child(cam)
	root.add_child(vp)
	# From the front-left side and a little above, as in the level view.
	var target := Vector3(0, 0.24, 0)
	var dir := Vector3(sin(deg_to_rad(14.0)), sin(deg_to_rad(12.0)), cos(deg_to_rad(14.0))).normalized()
	cam.look_at_from_position(target + dir * 5.0, target)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/vehicles/icons"))


func _process(_d: float) -> bool:
	wait -= 1
	if wait > 0:
		return false
	if i >= 0:
		shots[keys[i]] = vp.get_texture().get_image()
	for c in holder.get_children():
		c.free()
	i += 1
	if i >= keys.size():
		_save()
		return true
	var v: Dictionary = View.make_vehicle(keys[i])
	holder.add_child(v.node)
	# Wheels on y 0, centred along its length.
	wait = 3
	return false


## Every icon cropped to the same box (all of them together), so sizes compare.
func _save() -> void:
	var box := Rect2i()
	for k in shots:
		var used: Rect2i = shots[k].get_used_rect()
		box = used if box.size == Vector2i.ZERO else box.merge(used)
	box = box.grow(2).intersection(Rect2i(0, 0, W, H))
	for k in shots:
		shots[k].get_region(box).save_png("res://assets/vehicles/icons/%s.png" % k)
		print("icon ", k, " ", box.size)
