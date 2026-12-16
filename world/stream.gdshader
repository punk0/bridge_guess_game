// The water of a stream behind the bridge, one mesh (jungle_base.gd run_water):
// flat faces that stay and glimmer in waves going downstream, and bits of foam
// that each run along their own straight line, over and over. Everything
// follows from `time`, the test's clock, so a replay shows the same water.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform float time = 0.0;

varying flat vec3 tint;

void vertex() {
	vec3 col = COLOR.rgb;
	float phase = CUSTOM0.w;
	float lasts = CUSTOM1.w;   // seconds from one end to the other; 0: it stays
	if (lasts > 0.0) {
		float u = fract(time / lasts + phase);
		float s = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.85, 1.0, u));
		VERTEX = CUSTOM0.xyz + CUSTOM1.xyz * u + VERTEX * s;
	} else {
		// CUSTOM0.z: the middle of the face along the stream (z).
		float wave = sin(CUSTOM0.z * 7.0 - time * 3.2 + phase * 4.0);
		col *= 1.0 + 0.1 * wave;
		col = mix(col, vec3(0.8, 0.93, 0.89), 0.45 * smoothstep(0.82, 1.0, sin(CUSTOM0.z * 4.0 - time * 2.1 + phase * 43.0)));
	}
	if (!OUTPUT_IS_SRGB) {
		col = mix(pow((col + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), col * (1.0 / 12.92), lessThan(col, vec3(0.04045)));
	}
	tint = col;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
