shader_type spatial;
render_mode shadows_disabled;
// COLOR.z = 1: the casters' magic, anything else what the king of this map throws. Both are red, as everything that flies at the players (Sides).
global uniform float tick_alpha;
global uniform float horde_time;
uniform vec3 body : source_color = vec3(0.95, 0.91, 0.83);       // what the king of this map throws
varying float magic;
void vertex() {
	magic = step(0.5, COLOR.z) * step(COLOR.z, 1.5);
	float a = horde_time * 9.0;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	NORMAL.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.xy;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha));
}
void fragment() {
	ALBEDO = mix(body, vec3(0.5, 0.01, 0.02), magic);
	EMISSION = mix(vec3(1.0, 0.03, 0.05), vec3(1.0, 0.02, 0.03) * 1.7, magic) * (0.5 + 1.6 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5));
}
