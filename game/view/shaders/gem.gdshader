shader_type spatial;
render_mode shadows_disabled;
// COLOR.xy = movement since the last tick, COLOR.z = value tier (0, 0.5, 1).
global uniform float tick_alpha;
global uniform float horde_time;
varying float tier;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	float size2 = dot(m[0], m[0]);
	float a = horde_time * 2.0 + MODEL_MATRIX[3].x;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
	VERTEX.y += 0.08 * sin(horde_time * 3.0 + MODEL_MATRIX[3].z);
	VERTEX += (transpose(m) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha))) / size2;
	tier = COLOR.z;
}
void fragment() {
	vec3 c = tier < 0.25 ? vec3(0.03, 0.55, 0.1) : (tier < 0.75 ? vec3(0.06, 0.2, 1.0) : vec3(1.0, 0.25, 0.03));
	ALBEDO = c;
	EMISSION = c * 0.9;
	ROUGHNESS = 0.3;
}
