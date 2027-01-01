shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The paladin's fortress of light: cells of a honeycomb that glow at the rim, near the ground and in waves climbing up.
global uniform float horde_time;
#include "calm.gdshaderinc"
instance uniform float strength = 1.0;      // 0..1, it rises out of the ground and falls apart
instance uniform float evolved = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
float cells(vec2 p) {
	p.x *= 1.1547;
	p.y += mod(floor(p.x), 2.0) * 0.5;
	p = abs(fract(p) - vec2(0.5));
	return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0);
}
void fragment() {
	float high = clamp(at.y, 0.0, 1.0);
	if (high > strength * 1.05) {
		discard;
	}
	vec2 p = vec2(atan(at.x, at.z) * 5.73, asin(high) * 7.0);
	float line = 1.0 - smoothstep(0.02, 0.09, cells(p));
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float wave = smoothstep(0.86, 1.0, sin(high * 7.0 - horde_time * 3.2));
	float foot = smoothstep(0.16, 0.0, high);
	float born = smoothstep(0.1, 0.0, abs(high - strength)) * step(strength, 0.985);
	vec3 gold = mix(vec3(1.0, 0.62, 0.18), vec3(1.0, 0.8, 0.45), evolved);
	ALBEDO = softer(mix(gold, vec3(1.0, 0.95, 0.8), clamp(line * wave + born, 0.0, 1.0)));
	ALPHA = clamp(edge * 0.24 + line * (0.05 + 0.32 * wave + 0.3 * edge + 0.35 * foot) + foot * 0.08 + born * 0.6, 0.0, 0.9) * clamp(strength * 2.0, 0.0, 1.0);
}
