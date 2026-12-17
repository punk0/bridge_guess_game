## Green hills in the faceted style: the same valley, farm and roadside as
## the smooth version, but the ground is cut into flat triangles with a
## slight shade change per face, and every round thing is low-poly.
extends "res://world/hills_smooth.gd"

var near_step := 0.17         # ground grid spacing across, near the river
var far_step := 0.32          # and further out
var z_step := 0.22            # along the river, near the bridge
var far_z_step := 0.3         # and from 6 back
var jitter := 0.18            # how far grid points wander, as a share of the spacing
var shore_boulders := true    # boulders along the water's edge (_outcrops)
var near_z := 5.4             # how far toward the camera the ground reaches
## Past the valley's sides (|x| from SHOULDER_FROM to SHOULDER_TO) the ground
## eases down to road height in a few wide columns, so the hills end in a
## rounded shoulder rather than a corner cut against the sky (seen on the
## home screen, whose view is wider than a card's).
const SHOULDER_FROM := 7.0
const SHOULDER_TO := 17.0
## The finer columns end here; wide ones carry the ground to SHOULDER_TO.
const FINE_TO := 9.6


func build() -> void:
	m.flat_shapes = true
	super.build()
	_clouds()
	_outcrops()


## A few low-poly clouds over the far end of the valley.
func _clouds() -> void:
	for c in [[1.0, 1.9, -13.0, 1.0], [2.4, 1.5, -11.0, 0.7], [-0.4, 2.3, -16.0, 1.3], [3.6, 2.0, -15.0, 0.9], [-3.5, 2.6, -17.0, 1.1]]:
		var p := Vector3(c[0], c[1], c[2])
		var s: float = c[3]
		for puff in [[0.0, 0.0, 0.0, 0.42], [0.32, -0.04, 0.05, 0.3], [-0.3, -0.05, -0.03, 0.28], [0.12, 0.13, -0.02, 0.27], [-0.55, -0.1, 0.04, 0.18], [0.58, -0.1, 0.0, 0.17]]:
			var mesh := SphereMesh.new()
			mesh.radius = 0.5
			mesh.height = 1.0
			mesh.radial_segments = 9
			mesh.rings = 6
			var r: float = puff[3] * s * 2.0
			var at := p + Vector3(puff[0], puff[1], puff[2]) * s
			var mi := MeshInstance3D.new()
			mi.mesh = m._flat(mesh, false)
			mi.material_override = m._flat_mat("F8FAFC")
			mi.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.8, r)), at)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.add_child(mi)


## Faceted ground: a jittered grid of flat triangles, each coloured from
## its centre with a small random shade change.
func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := RandomNumberGenerator.new()
	shade.seed = 9
	var xs := []
	var x := x_start
	while x < 2.4:
		xs.append(x)
		x += near_step
	while x <= FINE_TO:
		xs.append(x)
		x += far_step
	for k in 7:
		xs.append(lerpf(FINE_TO, SHOULDER_TO, (k + 1) / 7.0))
	if flush:
		# Columns just inside and at the road end, so the bank can drop
		# straight down there.
		var keep := []
		for v in xs:
			if absf(v - half) > 0.05:
				keep.append(v)
		keep.append(half - 0.006)
		keep.append(half)
		keep.sort()
		xs = keep
	var zs := []
	var z := z_start
	while z <= near_z:
		zs.append(z)
		z += far_z_step if z < -6.0 else z_step
	for side in [-1.0, 1.0]:
		var grid := []
		for j in zs.size():
			var row := []
			for i in xs.size():
				var xx: float = xs[i]
				var zz: float = zs[j]
				# Jitter the inside points, but keep the road and the bridge
				# ends straight.
				if i > 0 and i < xs.size() - 1 and j > 0 and j < zs.size() - 1 and absf(zz) > 0.45:
					var dx: float = (xs[i + 1] - xs[i - 1]) * jitter
					var dz: float = (zs[j + 1] - zs[j - 1]) * jitter
					xx += shade.randf_range(-dx, dx)
					zz += shade.randf_range(-dz, dz)
				row.append(Vector3(side * xx, h(side * xx, zz), zz))
			grid.append(row)
		for j in zs.size() - 1:
			for i in xs.size() - 1:
				var a: Vector3 = grid[j][i]
				var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]
				var d: Vector3 = grid[j + 1][i]
				# Alternate the diagonal so the facets do not all line up.
				if (i + j) % 2 == 0:
					_face(st, a, b, c, shade)
					_face(st, a, c, d, shade)
				else:
					_face(st, a, b, d, shade)
					_face(st, b, c, d, shade)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.mesh.set_meta("bary", true)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mi.material_override = mat
	# Cut into squares when joined (LevelView._merge_static).
	mi.set_meta("terrain", true)
	m.add_child(mi)


## The ground's height, eased down to road height past the valley's sides
## (so trees and rocks there stand on the ground that is drawn).
func h(xs: float, z: float) -> float:
	var y: float = super(xs, z)
	var t := smoothstep(SHOULDER_FROM, SHOULDER_TO, absf(xs))
	return lerpf(y, minf(y, top_at(xs) - 0.004), t)


## The colour of one ground face, from its centre and its normal.
func _face_colour(mid: Vector3, _n: Vector3) -> Color:
	return _colour(mid.x, mid.z)


func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: RandomNumberGenerator) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return
	n = n.normalized()
	if n.y < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var col := _face_colour((a + b + c) / 3.0, n)
	var k := 1.0 + shade.randf_range(-0.035, 0.035)
	col = Color(col.r * k, col.g * k, col.b * k)
	var bary := [Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)]
	var vs := [a, c, b]
	for q in 3:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(bary[q])
		st.add_vertex(vs[q])


## An angular boulder: a few flat-shaded faces, tilted at random.
func boulder(p: Vector3, s: float, key := "A6A9A6") -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 3
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
	m._add(mesh, Transform3D(b.scaled(Vector3(s, s * rng.randf_range(0.55, 0.8), s * rng.randf_range(0.75, 1.0))), p), key, true)


## Boulders along the waterline and grey rock outcrops on the hillsides,
## the kind of shape the faceted look is best at.
func _outcrops() -> void:
	for side in [-1.0, 1.0] if shore_boulders else []:
		var z := -8.0
		while z < 4.8:
			if absf(z) > 0.9 and rng.randf() < 0.45:
				var we := water_edge(side, z)
				boulder(Vector3(we + side * rng.randf_range(-0.05, 0.08), water_y + 0.02, z), rng.randf_range(0.14, 0.3), ["9EA2A0", "B0B3AE", "8F9390"][rng.randi() % 3])
			z += rng.randf_range(0.4, 0.9)
	var placed := 0
	var tries := 0
	while placed < 14 and tries < 400:
		tries += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var xs := side * rng.randf_range(2.6, 8.0)
		var z := rng.randf_range(-12.0, -1.5)
		if _blocked(xs, z):
			continue
		var p := g(xs, z) - Vector3(0, 0.06, 0)
		var s := rng.randf_range(0.3, 0.6)
		boulder(p, s)
		boulder(p + Vector3(s * 0.45, -0.03, s * 0.2), s * 0.6, "B0B3AE")
		boulder(p + Vector3(-s * 0.35, -0.04, -s * 0.25), s * 0.5, "8F9390")
		placed += 1
