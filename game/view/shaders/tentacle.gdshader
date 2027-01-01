shader_type spatial;
render_mode diffuse_lambert_wrap;
// An arm of the deep. The mesh stands straight up, 4.8 m; here it is bent forward (+Z) and made to sway.
// INSTANCE_CUSTOM = bend (-0.5 drawn back, 0 upright, 1 flat on the ground), how far it is out (0..1), seed, 1 evolved + 2 a friend's.
global uniform float horde_time;
#include "calm.gdshaderinc"
varying vec3 paint;
varying float shine;
varying float gold;
varying float friend;
const float HIGH = 4.8;
float lean(float s, float bend, float seed) {
	float idle = (0.34 * sin(horde_time * 2.1 + seed * 6.28 + s * 3.4) + 0.75 * s * s) * (1.0 - clamp(abs(bend), 0.0, 1.0));
	float back = min(bend, 0.0) * 1.9 * s;
	float down = max(bend, 0.0) * 1.57 * (0.25 + 0.75 * smoothstep(0.0, 0.3, s)) * mix(1.0, 1.06, s);
	return idle + back + down;
}
void vertex() {
	friend = step(1.5, INSTANCE_CUSTOM.w);
	gold = INSTANCE_CUSTOM.w - 2.0 * friend;
	paint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	shine = COLOR.a;
	float up = INSTANCE_CUSTOM.y;
	float t = clamp(VERTEX.y / HIGH, 0.0, 1.0);
	vec2 at = vec2(0.0);                    // y, z along the curve
	float a = 0.0;
	for (int i = 0; i < 9; i++) {
		a = lean((float(i) + 0.5) / 9.0 * t, INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z);
		at += vec2(cos(a), sin(a)) * t * HIGH / 9.0;
	}
	a = lean(t, INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z);
	vec3 v = VERTEX;
	VERTEX = vec3(v.x, at.x - sin(a) * v.z, at.y + cos(a) * v.z);
	NORMAL = vec3(NORMAL.x, cos(a) * NORMAL.y - sin(a) * NORMAL.z, sin(a) * NORMAL.y + cos(a) * NORMAL.z);
	VERTEX.x += 0.12 * sin(horde_time * 1.7 + INSTANCE_CUSTOM.z * 9.0 + t * 5.0) * t * 3.0 * (1.0 - clamp(INSTANCE_CUSTOM.x, 0.0, 1.0));
	VERTEX.y += max(INSTANCE_CUSTOM.x, 0.0) * 0.3 * (1.0 - t);
	VERTEX.y -= (1.0 - up) * (HIGH * mix(1.0, 0.16, clamp(INSTANCE_CUSTOM.x, 0.0, 1.0)) + 0.6);
}
void fragment() {
	if (thins_out(SCREEN_UV, FRAGCOORD.xy)) {
		discard;
	}
	vec3 c = mix(paint, paint * vec3(1.2, 0.95, 1.5) + vec3(0.1, 0.03, 0.22), gold) * mix(1.0, 0.6, friend);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c;
	EMISSION = softer(c * (0.22 + shine * 1.6) + mix(vec3(0.15, 0.85, 0.85), vec3(0.55, 0.45, 1.0), gold) * edge * 0.75 * mix(1.0, 0.5, friend));
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
}
