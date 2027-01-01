shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled;
// One lump of an explosion: a ball swollen by noise. White-hot at first, then dark with fire in its cracks, at last
// eaten full of holes until nothing is left. Solid all the time, so hundreds need no sorting.
// The instance matrix carries no matrix: column 0 = velocity, column 1 = size at birth, size at the end, life,
// column 2 = birth, whole part: how fast it cools (tenths) + fraction: seed, kind. Column 3 is where it was born.
// After the smoke of Binbun's Explosion FX (CC0), moved into one draw call.
#include "tones.gdshaderinc"
#include "calm.gdshaderinc"
global uniform float horde_time;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying flat int kind;
varying flat vec3 state;                // age 0..1, seed, cooling
varying vec3 out_there;
const float DRAG = 4.5;

float lumps(vec3 n, float seed) {
	vec2 a = n.xz * 0.3 + vec2(seed * 7.0, seed * 3.0);
	vec2 b = vec2(n.x + n.z, n.y) * 0.3 + vec2(seed * 5.0, seed * 11.0);
	return mix(texture(noise, b).g, texture(noise, a).g, smoothstep(0.2, 0.7, abs(n.y)));
}

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 shape = MODEL_MATRIX[1].xyz;
	vec3 info = MODEL_MATRIX[2].xyz;
	float age = horde_time - info.x;
	float t = age / max(shape.z, 0.01);
	float seed = fract(info.y);
	kind = clamp(int(info.z + 0.5), 0, 10);
	state = vec3(t, seed, floor(info.y) * 0.1);
	out_there = NORMAL;
	float alive = (t < 0.0 || t > 1.0) ? 0.0 : 1.0;
	float grown = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 3.0);
	float size = mix(shape.x, shape.y, grown) * min(age * 30.0 + 0.4, 1.0) * alive;
	vec3 at = MODEL_MATRIX[3].xyz + speed * (1.0 - exp(-DRAG * max(age, 0.0))) / DRAG;
	at.y += 0.9 * age * age;
	at += NORMAL * size * (0.72 + 0.55 * lumps(NORMAL, seed));
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * NORMAL;
}

void fragment() {
	float t = state.x;
	vec3 n = normalize(out_there);
	float bump = lumps(n, state.y);
	if (bump < (t - 0.42) * 1.75 || thins_out(SCREEN_UV, FRAGCOORD.xy)) {
		discard;
	}
	float heat = 1.35 - bump * 0.8 - t * state.z;            // the cracks between the lumps stay hot longest
	float light = dot(n, vec3(0.42, 0.8, 0.42)) + (bump - 0.5) * 0.7;
	vec3 ash = (ASH[kind] + vec3(0.03)) * (light > 0.62 ? 2.1 : (light > 0.12 ? 1.25 : 0.7));
	ash = mix(MID[kind] * 0.75, ash, smoothstep(0.1, 0.36, t * state.z));      // nothing is burnt yet at the start
	vec3 c = mix(ash, MID[kind] * 1.45, smoothstep(0.42, 0.48, heat));
	c = mix(c, mix(MID[kind], HOT[kind], 0.55) * 1.6, smoothstep(0.64, 0.7, heat));
	c = mix(c, HOT[kind] * 1.9, smoothstep(0.92, 0.99, heat));
	ALBEDO = softer(c);
}
