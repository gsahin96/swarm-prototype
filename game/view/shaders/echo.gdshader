shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// A wave of sound around the bard: one strong line shaped like a vibrating string, weaker ones following it.
global uniform float horde_time;
#include "calm.gdshaderinc"
instance uniform float back = 0.0;          // 1 on its way home
instance uniform float evolved = 0.0;
instance uniform float fade = 1.0;
instance uniform float metres = 6.0;        // how far out it is: the lines keep their width while the ring grows
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.3;
	float r = length(p);
	float a = atan(p.y, p.x);
	float shake = 0.022 * sin(a * 22.0 + horde_time * 26.0) + 0.012 * sin(a * 9.0 - horde_time * 17.0);
	vec3 c = mix(mix(vec3(0.34, 0.24, 1.0), vec3(1.0, 0.62, 0.1), evolved), vec3(0.1, 0.85, 0.8), back);
	float light = 0.0;
	float solid = 0.0;
	for (int i = 0; i < 4; i++) {
		float gap = float(i) * 0.5 / max(metres, 2.0);
		float way = back > 0.5 ? 1.0 + gap : 1.0 - gap;
		float d = abs(r - way - shake * (1.0 - float(i) * 0.2) * min(6.0 / max(metres, 1.0), 1.4));
		float w = (0.17 - float(i) * 0.035) / max(metres, 2.0);
		solid = max(solid, smoothstep(w, w * 0.55, d) * (0.92 - float(i) * 0.27));
		light = max(light, smoothstep(w * 0.55, w * 0.2, d) * step(float(i), 0.5));
	}
	ALBEDO = softer(mix(c * 1.3, vec3(1.6, 1.5, 1.35), light));
	ALPHA = solid * fade * leave(SCREEN_UV);
}
