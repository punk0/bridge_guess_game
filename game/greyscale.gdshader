shader_type canvas_item;
// Greys out and lightens a drawing: a bridge that is out of the test.

void fragment() {
	float l = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(l), vec3(0.94), 0.35);
}
