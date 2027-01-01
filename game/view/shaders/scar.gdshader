shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// What a blast leaves on the ground: a sooty, icy or dirty patch whose veins glow for a moment.
// INSTANCE_CUSTOM = birth time, radius, lifetime, kind.
#include "tones.gdshaderinc"
#include "calm.gdshaderinc"
global uniform float horde_time;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying flat float age;
varying flat float life;
varying flat int kind;
varying vec2 at;
void vertex() {
	age = horde_time - INSTANCE_CUSTOM.x;
	life = INSTANCE_CUSTOM.z;
	kind = clamp(int(INSTANCE_CUSTOM.w + 0.5), 0, 10);
	VERTEX *= (age < 0.0 || age > life) ? 0.0 : INSTANCE_CUSTOM.y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float cloud = texture(noise, at * 0.11).r;
	float ray = texture(noise, vec2(a * 4.0, 0.2)).r;
	float patch_ = 1.0 - r + (cloud - 0.5) * 0.55 + (ray - 0.5) * 0.35;
	float vein = smoothstep(0.86, 0.95, texture(noise, at * 0.16).b);
	float glow = (1.0 - smoothstep(0.1, 1.3, age)) * smoothstep(0.1, 0.5, patch_);
	ALBEDO = softer(mix(ASH[kind] * 0.8, mix(MID[kind], HOT[kind], 0.3) * 1.7, vein * glow));
	ALPHA = clamp(smoothstep(0.08, 0.5, patch_) * (kind == 4 ? 0.34 : 0.6) + vein * glow, 0.0, 0.95) * (1.0 - smoothstep(life * 0.55, life, age));
}
