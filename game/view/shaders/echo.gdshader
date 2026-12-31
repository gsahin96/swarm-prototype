shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// A wave of sound around the bard: one strong line shaped like a vibrating string, weaker ones following it.
global uniform float horde_time;
instance uniform float back = 0.0;          // 1 on its way home
instance uniform float evolved = 0.0;
instance uniform float fade = 1.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.3;
	float r = length(p);
	float a = atan(p.y, p.x);
	float shake = 0.022 * sin(a * 22.0 + horde_time * 26.0) + 0.012 * sin(a * 9.0 - horde_time * 17.0);
	vec3 c = mix(mix(vec3(1.0, 0.16, 0.5), vec3(1.0, 0.62, 0.1), evolved), vec3(0.1, 0.85, 0.8), back);
	float light = 0.0;
	float solid = 0.0;
	for (int i = 0; i < 4; i++) {
		float way = back > 0.5 ? 1.0 + float(i) * 0.075 : 1.0 - float(i) * 0.085;
		float d = abs(r - way - shake * (1.0 - float(i) * 0.2));
		float w = 0.03 - float(i) * 0.006;
		solid = max(solid, smoothstep(w, w * 0.55, d) * (1.0 - float(i) * 0.24));
		light = max(light, smoothstep(w * 0.55, w * 0.2, d) * step(float(i), 0.5));
	}
	ALBEDO = mix(c * 1.3, vec3(1.6, 1.5, 1.35), light);
	ALPHA = solid * fade;
}
