extends Control
## The home screen's picture, alive: a few vehicles cross the bridge with their
## shadows, their wheels rolling, and the wind turbine turns. No 3D runs: the camera never moves, so
## all of it is pictures rendered beforehand by tools/render_home_bg.gd (see
## there), moved over the still one. The still picture shows at once; the rest
## loads on another thread and joins when it is there.

const PICTURE := "res://assets/home/hills.webp"
const SHEET := "res://assets/home/vehicles.webp"
const FRONT := "res://assets/home/front.webp"
const BEAMS := "res://assets/home/beams.webp"
const SUN := "res://assets/home/sun.webp"
const ROTOR := "res://assets/home/rotor.webp"
const ALL := [SHEET, FRONT, BEAMS, SUN, ROTOR]
const LAYERS := "res://assets/home/layers.json"

## The screen is drawn this often while it shows (user, 2026-12-16: the
## phone should not work hard for it).
const FPS := 30
## Road per second, in the valley's units (the levels' vehicles do 0.7 to 0.9).
const SPEED := {car = 0.85, van = 0.75, tractor = 0.5}
## Seconds with an empty road before the first vehicle and between two.
const FIRST := 0.6
const GAP := [1.5, 4.0]
const TURN := 7.0             # seconds for the blades to go round

## One vehicle: blends the two views nearest to where it is, each laid around
## its point of the road, with the bridge's shadows sliding over it, and
## leaves out what stands in front of the road.
const SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
uniform sampler2D front : filter_linear;
uniform sampler2D beams : filter_linear;     // the bridge as the sun sees it
uniform vec4 beams_at;      // where that lies on the plane along the road
uniform sampler2D sun : filter_nearest;      // each point's shade, and its ray there
uniform vec4 ray;           // the rays' numbers: from, and how far
uniform float x;            // the vehicle's place on the road
uniform vec4 around;        // this quad, around the road's point, at scale 1
uniform vec4 cell_a;        // a view's place in the sheet (pixels)
uniform vec4 cell_b;
uniform vec4 lie_a;         // where it starts from the road's point, its scale
uniform vec4 lie_b;
uniform float mix_b;
uniform vec2 point;         // the road's point in the picture, and the scale there
uniform float big;
uniform vec4 disc_a[2];     // each wheel's disc in the view: a radius forwards, one down
uniform vec4 disc_b[2];
uniform vec4 hub_a;         // and its middle: the back wheel's, the front wheel's
uniform vec4 hub_b;
uniform vec2 spin;          // how far round each is from how it was drawn
uniform vec4 strip;         // the front picture's place in the picture

// The rim, between the cap and the tyre, turned: where this point of it was drawn.
vec2 turned(vec2 p, vec2 hub, vec4 disc, float by) {
	mat2 m = mat2(disc.xy, disc.zw);
	vec2 w = inverse(m) * (p - hub);
	float far = dot(w, w);
	if (far < 0.0625 || far > 0.33) {
		return p;
	}
	float c = cos(by);
	float s = sin(by);
	return hub + m * vec2(w.x * c + w.y * s, w.y * c - w.x * s);
}

vec4 view(sampler2D sheet, vec2 px, vec2 at, vec4 cell, vec4 lie, vec4 hub, vec4 back, vec4 fore) {
	vec2 p = at * lie.z - lie.xy;
	if (p.x < 0.0 || p.y < 0.0 || p.x > cell.z || p.y > cell.w) {
		return vec4(0.0);
	}
	vec2 uv = (cell.xy + clamp(p, vec2(0.5), cell.zw - 0.5)) * px;
	p = turned(turned(p, hub.xy, back, spin.x), hub.zw, fore, spin.y);
	vec4 c = textureLod(sheet, (cell.xy + clamp(p, vec2(0.5), cell.zw - 0.5)) * px, 0.0);
	vec3 s = texture(sun, uv).rgb;
	vec2 q = ray.xy + s.gb * ray.zw + vec2(x, 0.0);
	float shade = texture(beams, (q - beams_at.xy) / beams_at.zw).r;
	return vec4(c.rgb * c.a * mix(1.0, s.r, shade), c.a);
}

void fragment() {
	vec2 at = around.xy + UV * around.zw;
	vec4 c = mix(view(TEXTURE, TEXTURE_PIXEL_SIZE, at, cell_a, lie_a, hub_a, disc_a[0], disc_a[1]),
		view(TEXTURE, TEXTURE_PIXEL_SIZE, at, cell_b, lie_b, hub_b, disc_b[0], disc_b[1]), mix_b);
	vec2 f = (point + at * big - strip.xy) / strip.zw;
	vec2 over = texture(front, f).rg;
	// The shadow is the sheet's black: not where the valley's own lies already.
	float body = clamp(max(c.r, max(c.g, c.b)) / max(c.a, 0.01) * 10.0, 0.0, 1.0);
	COLOR = c * (1.0 - over.r) * mix(1.0 - over.g, 1.0, body);
}
"""

var _data := {}
var _road: Node2D             # in the picture's pixels, laid over it as it covers the screen
var _rotor: Sprite2D
var _turned := 0.0
var _car: Sprite2D            # the one on the road
var _mat: ShaderMaterial
var _key := 0                 # which vehicle
var _x := 0.0                 # where on the road
var _wait := FIRST
var _was_fps := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var pic := TextureRect.new()
	pic.texture = load(PICTURE)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(PRESET_FULL_RECT)
	add_child(pic)
	for path in ALL:
		ResourceLoader.load_threaded_request(path)


func _enter_tree() -> void:
	_was_fps = Engine.max_fps
	Engine.max_fps = FPS


func _exit_tree() -> void:
	Engine.max_fps = _was_fps


func _process(delta: float) -> void:
	if _road == null:
		for path in ALL:
			var status := ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			if status != ResourceLoader.THREAD_LOAD_LOADED:
				set_process(false)      # the still picture stays
				return
		_build()
	delta = minf(delta, 0.1)
	# The blades' picture turned, then laid as their disc shows from here.
	_turned = fmod(_turned + TAU * delta / TURN, TAU)
	var r: Dictionary = _data.rotor
	var disc := Transform2D(Vector2(r.x[0], r.x[1]), Vector2(r.y[0], r.y[1]), Vector2(r.hub[0], r.hub[1]))
	_rotor.transform = disc * Transform2D(_turned, Vector2.ZERO) * Transform2D().scaled(Vector2.ONE * 2.0 / _rotor.texture.get_width())
	if _wait > 0.0:
		_wait -= delta
		return
	_x += float(SPEED.get(_data.vehicles[_key], 0.7)) * delta
	if _x >= float(_data.road.to):
		_car.visible = false
		_x = _data.road.from
		_key = (_key + 1) % _data.vehicles.size()
		_wait = randf_range(GAP[0], GAP[1])
		return
	_place()


func _build() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(LAYERS))
	_road = Node2D.new()
	add_child(_road)
	_rotor = Sprite2D.new()
	_rotor.texture = ResourceLoader.load_threaded_get(ROTOR)
	_road.add_child(_rotor)
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mat.set_shader_parameter("front", ResourceLoader.load_threaded_get(FRONT))
	_mat.set_shader_parameter("beams", ResourceLoader.load_threaded_get(BEAMS))
	_mat.set_shader_parameter("sun", ResourceLoader.load_threaded_get(SUN))
	_mat.set_shader_parameter("beams_at", _vec(_data.beams))
	_mat.set_shader_parameter("ray", _vec(_data.ray))
	_mat.set_shader_parameter("strip", _vec(_data.front))
	_mat.set_shader_parameter("around", _vec(_data.around))
	_car = Sprite2D.new()
	_car.texture = ResourceLoader.load_threaded_get(SHEET)
	_car.material = _mat
	_car.centered = false
	_car.visible = false
	_road.add_child(_car)
	_x = _data.road.from
	_fit()
	resized.connect(_fit)


static func _vec(a: Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


## The layers over the picture as it covers the screen.
func _fit() -> void:
	var s := Vector2(_data.size[0], _data.size[1])
	var k := maxf(size.x / s.x, size.y / s.y)
	_road.scale = Vector2.ONE * k
	_road.position = (size - s * k) / 2.0


## The vehicle at _x: the views before and after it, by how near each is.
func _place() -> void:
	var road: Dictionary = _data.road
	var p := Vector3(road.at[0], road.at[1], road.at[2]) + Vector3(road.step[0], road.step[1], road.step[2]) * _x
	var point := Vector2(p.x, p.y) / p.z
	var big: float = road.at[2] / p.z
	var views: int = _data.views
	var u := clampf((_x - road.from) / (road.to - road.from), 0.0, 1.0) * (views - 1)
	var i := mini(int(u), views - 2)
	# The wheels have rolled as far as it came; of a tyre with lugs, the picture
	# with them nearest to where they are.
	var w: Dictionary = _data.wheels[_key]
	var gone := _x - float(road.from)
	var step := TAU / float(_data.lugs) / float(w.phases)
	var phase := int(roundf(gone / float(w.r[0]) / step)) if int(w.phases) > 1 else 0
	_mat.set_shader_parameter("spin", Vector2(fmod(gone / float(w.r[0]), TAU) - (phase % int(w.phases)) * step,
		fmod(gone / float(w.r[1]), TAU)))
	var first := int(w.first) + (phase % int(w.phases)) * views
	for side in 2:
		var c: Array = _data.cells[first + i + side]
		var h: Array = _data.hubs[first + i + side]
		var tag: String = ["a", "b"][side]
		_mat.set_shader_parameter("cell_" + tag, _vec(c))
		_mat.set_shader_parameter("hub_" + tag, Vector4(h[0], h[1], h[6], h[7]))
		_mat.set_shader_parameter("disc_" + tag, PackedVector4Array([_vec(h.slice(2, 6)), _vec(h.slice(8, 12))]))
		_mat.set_shader_parameter("lie_" + tag, Vector4(c[4], c[5], c[6], 0))
	_mat.set_shader_parameter("mix_b", u - i)
	_mat.set_shader_parameter("x", _x)
	_mat.set_shader_parameter("point", point)
	_mat.set_shader_parameter("big", big)
	var a := _vec(_data.around)
	_car.position = point + Vector2(a.x, a.y) * big
	_car.scale = Vector2(a.z, a.w) * big / _car.texture.get_size()
	_car.visible = true
