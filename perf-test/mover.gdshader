shader_type spatial;
render_mode unshaded, shadows_disabled;
global uniform float horde_alpha;
uniform vec3 tint : source_color = vec3(0.4, 0.8, 1.0);
uniform float energy = 2.0;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	VERTEX += (transpose(m) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - horde_alpha))) / dot(m[0], m[0]);
}
void fragment() {
	ALBEDO = tint * energy;
}
