// All the smoke and steam of a place (ind_base.gd build_smoke), one mesh: puffs
// that leave a chimney, rise, drift, swell, then shrink away. Everything
// follows from `time`, the test's clock, so a replay shows the same smoke.
// A puff from a moving chimney (a train) stays where it was let go, and one
// let go while it stands is a small wisp.
shader_type spatial;
render_mode specular_disabled;

uniform float time = 0.0;
// The place's moving chimney: velocity, and for how long (LevelView "glide").
uniform vec4 glide = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 steam_new : source_color = vec3(0.95, 0.94, 0.918);
uniform vec3 steam_old : source_color = vec3(0.816, 0.792, 0.741);
uniform vec3 smoke_new : source_color = vec3(0.431, 0.416, 0.408);
uniform vec3 smoke_old : source_color = vec3(0.808, 0.78, 0.722);

varying vec3 tint;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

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

void vertex() {
	vec3 from = CUSTOM0.xyz;   // the chimney's mouth
	float k = CUSTOM0.w;       // which puff of the plume, 0 the newest
	vec3 a = CUSTOM1.xyz;      // path: a * u + b * u * u, u in puffs
	float n = CUSTOM1.w;
	vec3 b = CUSTOM2.xyz;
	float size = CUSTOM2.w;
	float grow = CUSTOM3.x;
	float every = CUSTOM3.y;   // seconds between puffs
	float phase = CUSTOM3.z;
	float idle = CUSTOM3.w;    // how much of it while standing
	float moves = UV.y;
	float beat = time / every + phase;
	float u = k + fract(beat);
	float id = floor(beat) - k;
	float let_go = time - u * every;
	// How hard it was working when this puff came out.
	float work = mix(idle, 1.0, pace(let_go) * moves);
	float up = u * mix(0.62, 1.0, work);
	vec3 at = from + a * up + b * up * up;
	at += glide.xyz * run(let_go) * moves;
	float s = size * (1.0 + grow * up) * work * mix(0.88, 1.12, hash(id + from.x * 7.0));
	s *= smoothstep(-0.1, 0.7, u) * (1.0 - smoothstep(n * 0.55, n, u));
	float yaw = 6.2832 * hash(id * 1.7 + from.z * 5.0);
	mat3 turn = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	vec3 shape = vec3(1.15, 0.87, 1.0);
	VERTEX = at + turn * (VERTEX * shape) * s;
	NORMAL = normalize(turn * (NORMAL / shape));
	float age = clamp(u / (n - 1.0), 0.0, 1.0);
	tint = UV.x > 0.5 ? mix(smoke_new, smoke_old, age) : mix(steam_new, steam_old, age);
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
