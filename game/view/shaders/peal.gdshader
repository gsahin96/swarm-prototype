shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The wave of the Bell of Doom (Peal). Lying: a bright front with torn streaks dragged along behind it. Upright: the low wall
// of light and dust it pushes ahead of itself. No white flash over the whole screen, however loud the bell.
#include "calm.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float upright = 0.0;
instance uniform float metres = 6.0;        // how far out it is: the front keeps its width while the ring grows
instance uniform float fade = 1.0;
instance uniform float friend = 0.0;        // a friend's is paler than mine
const vec3 HOT = vec3(1.0, 0.93, 0.6);
const vec3 MID = vec3(1.0, 0.64, 0.12);
void fragment() {
	float solid;
	float light;
	if (upright > 0.5) {
		float y = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);           // the side of a cylinder has only the upper half of the picture
		float lick = texture(noise, vec2(UV.x * floor(max(metres, 2.0) * 0.5 + 1.0), y * 0.35 - metres * 0.05)).r;
		float high = 0.35 + 0.75 * lick;
		solid = smoothstep(high, high * 0.35, y) * 0.55;
		light = smoothstep(0.4, 0.0, y) * 0.7;
	} else {
		vec2 p = (UV - vec2(0.5)) * 2.24;
		float r = length(p) * metres;
		float a = atan(p.y, p.x) / TAU;
		float behind = metres - r;                             // metres after the front
		float torn = texture(noise, vec2(a * 9.0, r * 0.035 + metres * 0.02)).r;
		float fine = texture(noise, vec2(a * 23.0, r * 0.06)).r;
		float front = smoothstep(-0.25, 0.1, behind) * smoothstep(1.1 + torn, 0.35, behind);
		float drag = smoothstep(0.0, 0.5, behind) * smoothstep(6.5, 0.8, behind) * smoothstep(0.42, 0.7, torn * 0.6 + fine * 0.4);
		solid = clamp(front * 0.85 + drag * 0.5, 0.0, 1.0);
		light = front;
	}
	ALBEDO = softer(mix(MID * 1.35, HOT * 1.55, light));
	ALPHA = solid * fade * mix(1.0, 0.5, friend) * mix(1.0, 0.75, fray.z) * leave(SCREEN_UV);
}
