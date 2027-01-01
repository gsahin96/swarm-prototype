shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The wave a blow sends over the ground: a torn ring running outwards, and at the first moment a star in its middle.
// INSTANCE_CUSTOM = birth time, radius, lifetime, kind = index into the tones, 20 more = a faint one without a star.
#include "tones.gdshaderinc"
#include "calm.gdshaderinc"
global uniform float horde_time;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying float t;
varying flat float wide;
varying flat float slim;             // beyond six metres a ring gets no thicker
varying flat int kind;
varying flat float faint;
varying flat float seed;
void vertex() {
	t = (horde_time - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.z;
	faint = step(19.5, INSTANCE_CUSTOM.w);
	kind = clamp(int(INSTANCE_CUSTOM.w - 20.0 * faint + 0.5), 0, 10);
	wide = clamp((INSTANCE_CUSTOM.y - 1.5) / 5.0, 0.0, 1.0);       // big ones are a thin line, or they would hide the fight
	slim = min(1.0, 6.0 / max(INSTANCE_CUSTOM.y, 0.1));
	seed = fract(INSTANCE_CUSTOM.x * 7.13 + MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61);
	VERTEX *= (t < 0.0 || t > 1.0) ? 0.0 : INSTANCE_CUSTOM.y * 1.08;
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.16;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float torn = texture(noise, vec2(a * 2.0 + seed, r * 0.22 - t * 0.35 + seed)).r;
	float fine = texture(noise, vec2(a * 5.0 - seed, r * 0.4 - t * 0.5)).r;
	float front = mix(0.3, 1.0, 1.0 - pow(1.0 - t, 2.6)) + (torn - 0.5) * 0.09;
	float thick = mix(mix(0.42, 0.1, t), mix(0.17, 0.035, t), wide) * slim;
	float inside = (front - r) / thick;                             // 0 at the edge of the wave, 1 behind it
	float body = (1.0 - inside) - (1.0 - mix(torn, fine, 0.5)) * (0.25 + t * 1.05);
	float ring = smoothstep(0.0, 0.07, body) * smoothstep(-0.03, 0.05, inside);
	// The star: long and short rays that shrink back into the middle.
	float ray = texture(noise, vec2(a * 3.0 + seed * 3.0, 0.37 + seed)).r;
	float reach = (0.12 + 0.62 * ray * ray) * (1.0 - smoothstep(0.0, 0.45, t)) * mix(1.0, 0.75, wide);
	float star = smoothstep(reach, reach * 0.7, r) * step(0.001, reach) * (1.0 - faint);
	vec3 c = mix(MID[kind] * 1.45, HOT[kind] * 1.6, clamp(smoothstep(0.42, 0.62, body) + smoothstep(0.2, 0.0, inside) * (1.0 - t * 1.4), 0.0, 1.0));
	ALBEDO = softer(mix(c, HOT[kind] * 1.7, star));
	ALPHA = max(ring * (1.0 - smoothstep(0.72, 1.0, t)) * mix(0.9, 0.7, wide), star * 0.9) * mix(1.0, 0.35, faint) * mix(1.0, 0.7, fray.z) * leave(SCREEN_UV);
}
