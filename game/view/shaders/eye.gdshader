shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
// The eye over a king who must not see anybody move. It warms up slowly, then it opens.
uniform float open = 0.0;
uniform float warm = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.0, 2.0);
	float lids = mix(0.06, 0.78, open);
	float curve = 1.0 - p.x * p.x;
	float d = abs(p.y) - lids * curve;
	float inside = smoothstep(0.02, -0.02, d) * step(abs(p.x), 1.0);
	float line = smoothstep(0.09, 0.04, abs(d)) * step(abs(p.x), 0.97);
	vec2 q = p * vec2(1.66, 1.0);
	float r = length(q);
	float iris = smoothstep(0.62, 0.58, r);
	float slit = smoothstep(0.02, -0.02, abs(q.x) - 0.1 * (1.0 - q.y * q.y * 2.6));
	vec3 red = vec3(1.0, 0.03, 0.06);
	vec3 c = mix(vec3(0.1, 0.0, 0.01), mix(red * 1.7, vec3(1.9, 0.9, 0.4), smoothstep(0.5, 0.15, r)), iris);
	c = mix(c, vec3(0.01), slit * iris);
	float lashes = smoothstep(0.5, 1.0, sin(p.x * 24.0)) * smoothstep(0.24, 0.04, abs(abs(p.y) - lids * curve - 0.1)) * step(abs(p.x), 0.9) * open;
	ALBEDO = mix(c, mix(vec3(0.55, 0.1, 0.12), red * 1.7, max(open, warm)), line);
	ALPHA = clamp(inside + line + lashes * 0.7, 0.0, 1.0) * mix(0.55, 1.0, max(open, warm));
}
