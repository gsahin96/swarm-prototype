shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// One of the keeper's five walls: a pane of drowned light, bars like those of a lantern, souls climbing behind them.
global uniform float horde_time;
#include "calm.gdshaderinc"
instance uniform float strength = 1.0;
instance uniform float evolved = 0.0;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void fragment() {
	float y = 1.0 - UV.y;
	float high = clamp(strength * 1.1, 0.0, 1.0);
	if (y > high) {
		discard;
	}
	float x = UV.x;
	float flame = texture(clouds, vec2(x * 1.6, y * 0.7 - horde_time * 0.55)).r * 0.6 + texture(clouds, vec2(x * 3.1 + 0.4, y * 1.2 - horde_time * 0.9)).r * 0.4;
	float body = smoothstep(0.35, 0.75, flame + (1.0 - y) * 0.42 - y * 0.18);
	float bar = smoothstep(0.035, 0.012, abs(fract(x * 9.0) - 0.5) * 0.22) * smoothstep(1.0, 0.6, y);
	float foot = smoothstep(0.12, 0.0, y);
	float rim = smoothstep(0.05, 0.0, abs(y - high * 0.97));
	float post = smoothstep(0.03, 0.012, min(x, 1.0 - x));
	vec3 tone = mix(vec3(0.12, 0.85, 0.72), vec3(0.45, 0.75, 1.0), evolved);
	ALBEDO = softer(mix(tone, vec3(0.85, 1.0, 0.95), clamp(bar * 0.5 + rim + foot * 0.5 + post, 0.0, 1.0)));
	ALPHA = clamp(body * 0.42 + bar * 0.3 + foot * 0.65 + rim * 0.5 + post * 0.8, 0.0, 0.9) * smoothstep(0.0, 0.25, strength) * mix(leave(SCREEN_UV), 1.0, 0.3);
}
