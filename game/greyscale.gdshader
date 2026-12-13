shader_type canvas_item;
// Greys out and lightens a drawing: a bridge that is out of the test.
// `amount` fades it in (0 colour, 1 grey).

uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float l = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	vec3 grey = mix(vec3(l), vec3(0.94), 0.35);
	COLOR.rgb = mix(COLOR.rgb, grey, amount);
}
