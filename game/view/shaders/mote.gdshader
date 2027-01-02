shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The small lights of the stones: glints, bubbles, chips and soft sparks in any colour. They fly by themselves, and what belongs
// to somebody streams to where he is now.
// Instance matrix: column 0 = velocity, column 1 = size, life, gravity, column 2 = birth, shape + a fraction as seed, whose (-1 nobody's).
// COLOR = its tone; alpha: a friend's are paler.
#include "calm.gdshaderinc"
global uniform float horde_time;
uniform vec3 homes[5];
varying flat int shape;              // StoneView: 0 glint, 1 bubble, 2 chip, 3 soft
varying flat float t;
void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 body = MODEL_MATRIX[1].xyz;
	vec3 info = MODEL_MATRIX[2].xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	float age = max(horde_time - info.x, 0.0);
	t = (horde_time - info.x) / max(body.y, 0.01);
	shape = int(info.y);
	float seed = fract(info.y);
	at += speed * (1.0 - exp(-3.0 * age)) / 3.0 - vec3(0.0, 0.5 * body.z * age * age, 0.0);
	if (info.z > -0.5) {
		float k = clamp(t, 0.0, 1.0);
		at = mix(at, homes[int(info.z + 0.5)], k * k * k);
	}
	at.y = max(at.y, 0.08);
	float alive = (t < 0.0 || t > 1.0) ? 0.0 : 1.0;
	float size = body.x * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.55, 1.0, t) * 0.85) * alive;
	float a = shape == 2 ? seed * 6.28 + age * 7.0 : (seed - 0.5) * 0.5;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float heart = 0.0;
	float a = 0.0;
	if (shape == 0) {
		float arms = 1.0 - sqrt(abs(p.x)) - sqrt(abs(p.y));          // four points
		heart = smoothstep(0.1, 0.55, arms);
		a = max(smoothstep(0.0, 0.14, arms), 0.4 * pow(max(1.0 - r, 0.0), 2.0));
	} else if (shape == 1) {
		heart = smoothstep(0.26, 0.1, length(p - vec2(-0.32, -0.36)));
		a = smoothstep(0.16, 0.05, abs(r - 0.78)) * 0.85 + step(r, 0.78) * 0.2 + heart * 0.7;
	} else if (shape == 2) {
		float d = abs(p.x) * 2.1 + abs(p.y);
		heart = step(p.x, 0.0) * 0.55;
		a = smoothstep(1.0, 0.9, d);
	} else {
		heart = smoothstep(0.5, 0.0, r) * 0.6;
		a = pow(max(1.0 - r, 0.0), 1.6);
	}
	ALBEDO = softer(mix(COLOR.rgb * 1.35, vec3(1.6), heart));
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, t)) * COLOR.a * mix(1.0, 0.75, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.6);
}
