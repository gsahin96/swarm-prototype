shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Notes that hang in the air and always face the camera. INSTANCE_CUSTOM.x = colour, .y = its own rhythm.
global uniform float horde_time;
varying vec3 tint;
void vertex() {
	float w = 0.3 * sin(horde_time * 7.0 + INSTANCE_CUSTOM.y * 6.28);
	vec2 v = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * (VERTEX.xy - vec2(0.0, 0.35));
	float size = length(MODEL_MATRIX[0].xyz);
	mat3 back = transpose(mat3(MODEL_MATRIX)) / max(size * size, 1e-8);
	VERTEX = back * ((INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y) * size);
	tint = INSTANCE_CUSTOM.x < 0.5 ? vec3(0.42, 0.32, 1.0) : (INSTANCE_CUSTOM.x < 1.5 ? vec3(1.0, 0.7, 0.12) : vec3(0.12, 0.85, 0.8));
}
void fragment() {
	ALBEDO = tint * 1.25;
}
