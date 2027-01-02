shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;
// Mother-of-pearl closing around somebody: a pale shell whose colours change with the angle, and a light that runs up over it once.
#include "calm.gdshaderinc"
instance uniform float age = 0.0;           // 0..1
instance uniform float strength = 1.0;      // a friend's is paler
varying vec3 at;
void vertex() { at = normalize(VERTEX); }
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 pearl = vec3(0.86) + 0.14 * cos(6.28318 * (edge * 1.1 + at.y * 0.35 + vec3(0.0, 0.33, 0.67)));
	float run = smoothstep(0.3, 0.0, abs(at.y * 0.5 + 0.5 + at.x * 0.12 - mix(-0.3, 1.3, age)));
	ALBEDO = softer(mix(pearl * 1.25, vec3(1.6), run * 0.6));
	ALPHA = clamp(edge * 0.65 + run * (0.14 + 0.5 * edge), 0.0, 0.9) * smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.6, 1.0, age)) * strength * mix(1.0, 0.7, fray.z);
}
