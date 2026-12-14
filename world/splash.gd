extends Node3D
## A splash where something falls into the water: droplets thrown up and out,
## and a ring spreading on the surface. `size` 1 for a piece, more for a
## vehicle. Frees itself when done.

const LIFE := 0.9
## The layer the reflection camera leaves out (level_view's UNDER_WATER_LAYER).
const MIRRORLESS := 4

var size := 1.0
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _t := 0.0

static var _drop_mesh: SphereMesh
static var _drop_mat: StandardMaterial3D


func _ready() -> void:
	if _drop_mesh == null:
		_drop_mat = StandardMaterial3D.new()
		_drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_drop_mat.albedo_color = Color(0.93, 0.98, 1.0)
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 0.014
		_drop_mesh.height = 0.028
		_drop_mesh.radial_segments = 6
		_drop_mesh.rings = 3
		_drop_mesh.material = _drop_mat
	var p := CPUParticles3D.new()
	p.mesh = _drop_mesh
	p.amount = int(12 + 12 * size)
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.02 * size
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.25 + 0.1 * size
	p.initial_velocity_max = 0.45 + 0.16 * size
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.7 * sqrt(size)
	p.scale_amount_max = 1.4 * sqrt(size)
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.7, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.emitting = true
	# Not in the water's mirror: it would show the spray far off up the river.
	p.layers = MIRRORLESS
	add_child(p)
	# The ring: a flat torus, growing and fading.
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(1, 1, 1, 0.9)
	_ring_mat.no_depth_test = false
	_ring_mat.render_priority = 1
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 4
	torus.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.layers = MIRRORLESS
	add_child(_ring)
	# Just above the surface, so the water does not hide it.
	_ring.position.y = 0.004
	_ring.scale = Vector3(0.01, 0.002, 0.01) * size


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / LIFE, 0.0, 1.0)
	var r := lerpf(0.02, 0.08 + 0.06 * size, 1.0 - pow(1.0 - u, 2.0))
	_ring.scale = Vector3(r, 0.004, r)
	_ring_mat.albedo_color.a = 0.9 * (1.0 - u)
	if _t > LIFE:
		queue_free()
