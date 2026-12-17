extends SceneTree
## Renders each vehicle as the 3D view builds it (world/level_view.gd), seen
## from the side and a little above, on a transparent background, into
## assets/vehicles/icons/<key>.png for the level screen's test bar. Every icon
## uses the same scale and canvas, so a truck's icon is bigger than a car's.
## Run: godot --path . --script res://tools/make_vehicle_icons.gd -- car van truck pickup bus tractor tanker
##   and again with -- steam_car steam_bus steam_wagon traction_engine

const View := preload("res://world/level_view.gd")
const Sim := preload("res://sim/bridge_sim.gd")
const W := 284
const H := 180
## World units across the canvas: the longest vehicle (the flatbed, 1.15 long)
## fits with a little room.
const SPAN := 1.2015

var vp := SubViewport.new()
var holder := Node3D.new()
## Each world's icons are cropped together, so one world's tall vehicles do not
## make another's icons smaller: "-- steam_car steam_bus ..." makes only those.
var keys: Array = Sim.VEHICLES.keys() if OS.get_cmdline_user_args().is_empty() else Array(OS.get_cmdline_user_args())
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
	box = box.grow(OUTLINE_PX + 1).intersection(Rect2i(0, 0, W, H))
	for k in shots:
		_outlined(shots[k].get_region(box)).save_png("res://assets/vehicles/icons/%s.png" % k)
		print("icon ", k, " ", box.size)


## A thin dark outline around the vehicle, so a white one shows on a pale chip.
const OUTLINE := Color(0.12, 0.14, 0.16, 0.55)
const OUTLINE_PX := 2


func _outlined(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var a := img.get_pixel(x, y).a
			if a >= 0.99:
				continue
			# The most covered pixel within reach.
			var near := 0.0
			for dy in range(-OUTLINE_PX, OUTLINE_PX + 1):
				for dx in range(-OUTLINE_PX, OUTLINE_PX + 1):
					if dx * dx + dy * dy > OUTLINE_PX * OUTLINE_PX + 1:
						continue
					var px := x + dx
					var py := y + dy
					if px >= 0 and py >= 0 and px < w and py < h:
						near = maxf(near, img.get_pixel(px, py).a)
			out.set_pixel(x, y, Color(OUTLINE, OUTLINE.a * near))
	# The vehicle over its outline.
	out.blend_rect(img, Rect2i(0, 0, w, h), Vector2i.ZERO)
	return out
