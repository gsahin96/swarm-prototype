shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Lightning and blade flashes on a quad, UV.y along its length.
// INSTANCE_CUSTOM = birth, seed, kind (0 lightning, 1 evolved lightning, 2 cut, 3 evolved cut).
global uniform float horde_time;
#include "calm.gdshaderinc"
varying flat vec4 info;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float jag(float y, float s) {
	float i = floor(y);
	return mix(hash(i + s), hash(i + 1.0 + s), fract(y)) - 0.5;
}
void vertex() {
	info = INSTANCE_CUSTOM;
	float life = info.z > 1.5 ? 0.22 : 0.26;
	float age = horde_time - info.x;
	VERTEX *= (age < 0.0 || age > life) ? 0.0 : 1.0;
}
void fragment() {
	float age = (horde_time - info.x);
	vec3 c;
	float a;
	if (info.z > 1.5) {
		float t = age / 0.22;
		float taper = 1.0 - pow(abs(UV.y - 0.5) * 2.0, 2.0);
		float line = smoothstep(0.5 * taper + 0.001, 0.0, abs(UV.x - 0.5) * (1.0 + 3.0 * t));
		c = info.z > 2.5 ? vec3(0.05, 0.6, 1.0) : vec3(0.36, 0.2, 1.0);
		c = mix(c * 2.0, vec3(2.8), smoothstep(0.55, 0.65, line));
		a = smoothstep(0.12 + t * 0.5, 0.2 + t * 0.5, line) * step(UV.y, t * 5.0);
	} else {
		float s = info.y * 100.0;                     // it keeps its shape: one that jumps about only flickers
		float bend = (jag(UV.y * 9.0, s) * 0.5 + jag(UV.y * 22.0, s + 3.0) * 0.2) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.9, UV.y);
		// A white thread in a coloured sheath, both thinning out, and a few side branches that die first.
		float t = age / 0.26;
		float d = abs(UV.x - 0.5 - bend * 0.6);
		float part = floor(UV.y * 5.0);
		float along = fract(UV.y * 5.0);
		float way = (hash(part + s * 0.37) - 0.5) * 0.9;
		float twig = abs(UV.x - 0.5 - bend * 0.6 - way * along) + along * 0.03 + step(hash(part * 3.1 + s), 0.45) + step(0.55, t);
		float sheath = 0.085 * (1.0 - t * 0.7);
		float core = smoothstep(sheath * 0.42, sheath * 0.3, d);
		float solid = max(smoothstep(sheath, sheath * 0.8, d), smoothstep(0.035, 0.025, twig));
		float halo = smoothstep(0.32, 0.0, d) * 0.28 * (1.0 - t);
		c = mix(vec3(0.08, 0.32, 1.0), vec3(0.26, 0.1, 1.0), step(0.5, info.z));
		c = mix(c * 2.1, vec3(3.0), core);
		a = max(solid * (1.0 - smoothstep(0.75, 1.0, t)), halo);
	}
	ALBEDO = softer(c * 0.8);
	ALPHA = a * mix(0.9, 0.6, fray.z) * leave(SCREEN_UV);
}
