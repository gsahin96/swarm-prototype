shader_type spatial;
render_mode unshaded, shadows_disabled;
// COLOR.xy = movement since the last tick, COLOR.z = 1 while the mage's passive is active.
global uniform float tick_alpha;
varying float flow;
void vertex() {
	flow = COLOR.z;
	VERTEX.z *= 2.6;
	VERTEX *= COLOR.w < 0.5 ? 1.0 : 0.0;       // arrows have their own mesh
	mat3 m = mat3(MODEL_MATRIX);
	VERTEX += transpose(m) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha));
}
void fragment() {
	ALBEDO = mix(mix(vec3(0.08, 0.4, 1.0), vec3(0.45, 0.05, 1.0), flow), mix(vec3(0.6, 0.9, 1.0), vec3(0.95, 0.5, 1.0), flow), pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0)) * 2.0;
}
