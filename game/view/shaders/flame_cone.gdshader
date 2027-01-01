shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Breath of fire on a flat 2x2 plane; +Z is ahead, the mouth is in the middle. Tongues with hard edges, hottest at the mouth.
global uniform float horde_time;
#include "calm.gdshaderinc"
instance uniform float evolved = 0.0;
instance uniform float strength = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.x, p.y);
	float n = texture(noise, vec2(a * 0.55, r * 0.8 - horde_time * 1.9)).r * 0.6 + texture(noise, vec2(a * 1.3 + 0.4, r * 1.7 - horde_time * 3.1)).r * 0.4;
	float room = (0.5 - abs(a)) / 0.5;
	float body = min(room * 2.2, (1.0 - r) * 2.4) + 0.12 - (1.0 - n) * (0.35 + r * 0.75);
	body *= strength;
	vec3 deep = mix(vec3(0.95, 0.44, 0.01), vec3(0.05, 0.22, 1.0), evolved);
	vec3 warm = mix(vec3(1.0, 0.72, 0.07), vec3(0.2, 0.62, 1.0), evolved);
	vec3 white = mix(vec3(1.0, 0.94, 0.4), vec3(0.8, 0.96, 1.0), evolved);
	ALBEDO = softer(mix(mix(deep * 1.3, warm * 1.5, smoothstep(0.2, 0.24, body)), white * 1.7, smoothstep(0.6, 0.66, body)));
	ALPHA = smoothstep(0.0, 0.05, body) * 0.72 * leave(SCREEN_UV);
}
