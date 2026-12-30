shader_type spatial;
render_mode shadows_disabled;
global uniform float tick_alpha;
global uniform float horde_time;
void vertex() {
	float a = horde_time * 9.0;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	NORMAL.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.xy;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha));
}
void fragment() {
	ALBEDO = vec3(0.9, 0.82, 0.66);
	EMISSION = vec3(1.0, 0.06, 0.18) * (0.5 + 1.6 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5));
}
