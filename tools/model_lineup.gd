extends SceneTree
## Vehicle models side by side, scaled to the same width, for comparing styles.
## Run: godot --path . --script res://tools/model_lineup.gd -- <out.png> <res paths...>

var vp := SubViewport.new()
var out := ""
var frames := 0


func _init() -> void:
	var paths := OS.get_cmdline_user_args()
	out = paths[0]
	paths = paths.slice(1)
	vp.size = Vector2i(1600, 520)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	var world := Node3D.new()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfe3c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9d6ee")
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var x := 0.0
	for p in paths:
		var m: Node3D = load(p).instantiate()
		var box := _aabb(m, Transform3D())
		# Long axis along x, width 1.5 like the Car Kit.
		var along_z := box.size.z > box.size.x
		var width := box.size.x if along_z else box.size.z
		var length := box.size.z if along_z else box.size.x
		var k := 1.5 / width
		var holder := Node3D.new()
		holder.add_child(m)
		m.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), -box.get_center() * k + Vector3(0, box.size.y * k / 2.0, 0))
		if along_z:
			holder.rotation.y = PI / 2.0
		holder.position.x = x + length * k / 2.0
		x += length * k + 0.6
		world.add_child(holder)
	var cam := Camera3D.new()
	cam.fov = 22
	var mid := Vector3(x / 2.0, 0.8, 0)
	world.add_child(cam)
	vp.add_child(world)
	root.add_child(vp)
	cam.look_at_from_position(mid + Vector3(-x * 0.08, x * 0.12, x * 0.85), mid)


func _process(_d: float) -> bool:
	frames += 1
	if frames == 4:
		vp.get_texture().get_image().save_png(out)
		return true
	return false


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	var out := AABB()
	var first := true
	if n is MeshInstance3D:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _aabb(c, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out
