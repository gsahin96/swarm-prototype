shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// Only under my own hero, and over everything else: the near half of a ring and a point that shows which way he aims.
// The far half is left out, it would lie across his body. The plane is 4.4 m wide and never turns.
#include "calm.gdshaderinc"
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float yaw = 0.0;
instance uniform float strength = 1.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 4.4;
	float r = length(p);
	float ring = abs(r - 0.92) - 0.05;
	float near_side = smoothstep(-0.05, 0.4, p.y / max(r, 0.01));
	vec2 ahead = vec2(sin(yaw), cos(yaw));
	vec2 q = vec2(dot(p, vec2(ahead.y, -ahead.x)), dot(p, ahead) - 1.5);       // x across, y along the way he looks
	float point = max(abs(q.x) * 0.8 + q.y * 0.6 - 0.24, -q.y - 0.1);
	float body = max(smoothstep(0.02, -0.02, ring) * near_side, smoothstep(0.02, -0.02, point));
	float dark = max(smoothstep(0.1, 0.03, ring) * near_side, smoothstep(0.1, 0.03, point));
	ALBEDO = mix(vec3(0.0), mix(tint, vec3(1.0), 0.55), body);
	ALPHA = max(body, dark * 0.75) * strength;
}
