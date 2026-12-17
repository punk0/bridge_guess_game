// The trail of a moving boat (hills_mill.gd wake), one mesh: marks left on the
// water where the boat was, that spread apart and shrink away. Everything
// follows from `time`, the test's clock, as in world/smoke.gdshader; nothing
// shows while the boat stands.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform float time = 0.0;
// The boat: velocity, and for how long (LevelView "glide", "eased").
uniform vec4 glide = vec4(0.0, 0.0, 0.0, 1.0);

// LevelView.glide_at and its speed (0 to 1): off gently, and to a stop.
float run(float t) {
	float r = min(2.0, glide.w / 3.0);
	t = clamp(t, 0.0, glide.w + r);
	if (t < r) {
		return t * t / (2.0 * r);
	}
	if (t < glide.w) {
		return t - r / 2.0;
	}
	float left = glide.w + r - t;
	return glide.w - left * left / (2.0 * r);
}

float pace(float t) {
	float r = min(2.0, glide.w / 3.0);
	return clamp(min(t / r, (glide.w + r - t) / r), 0.0, 1.0);
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec3 from = CUSTOM0.xyz;   // where on the boat it is made
	float k = CUSTOM0.w;       // which mark of the row, 0 the newest
	float n = CUSTOM1.w;
	float every = CUSTOM3.x;
	float beat = time / every + CUSTOM3.y;
	float u = k + fract(beat);
	float id = floor(beat) - k;
	float let_go = time - u * every;
	float s = pace(let_go) * mix(0.8, 1.2, hash(id + from.x * 7.0));
	s *= smoothstep(0.0, 0.8, u) * (1.0 - smoothstep(n * 0.45, n, u));
	vec3 at = from + CUSTOM1.xyz * u + glide.xyz * run(let_go);
	vec2 p = VERTEX.xz * CUSTOM2.xy * s * (1.0 + CUSTOM2.w * u);
	float c = cos(CUSTOM2.z);
	float d = sin(CUSTOM2.z);
	VERTEX = at + vec3(c * p.x + d * p.y, 0.0, -d * p.x + c * p.y);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
