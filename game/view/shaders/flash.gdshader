shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Short ground-level bursts. INSTANCE_CUSTOM = birth time, radius, lifetime, kind = index into the colours.
global uniform float horde_time;
// 0 missile, 1 fire, 2 leap, 3 arrow, 4 frost, 5 holy, 6 shadow, 7 poison, 8 spirit, 9 blood, 10 star
const vec3 COLORS[11] = { vec3(0.3, 0.75, 1.0), vec3(1.0, 0.42, 0.1), vec3(0.3, 1.0, 0.25), vec3(1.0, 0.85, 0.5), vec3(0.45, 0.8, 1.0),
		vec3(1.0, 0.82, 0.35), vec3(0.6, 0.2, 1.0), vec3(0.4, 0.9, 0.1), vec3(0.3, 1.0, 0.9), vec3(1.0, 0.1, 0.15), vec3(1.0, 0.6, 0.95) };
varying float t;
varying float wide;
varying flat int kind;
void vertex() {
	t = (horde_time - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.z;
	kind = clamp(int(INSTANCE_CUSTOM.w + 0.5), 0, 10);
	wide = clamp((INSTANCE_CUSTOM.y - 1.5) / 5.0, 0.0, 1.0);       // big ones are a thin ring, or they would blind everybody
	VERTEX *= (t < 0.0 || t > 1.0) ? 0.0 : INSTANCE_CUSTOM.y * (0.45 + 0.55 * sqrt(t));
}
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float ring = smoothstep(mix(0.3, 0.14, wide), 0.0, abs(r - mix(0.8, 0.88, wide)));
	float core = smoothstep(0.9, 0.0, r) * (1.0 - t) * mix(1.0, 0.16, wide);
	float rays = (kind == 5 || kind == 10) ? 0.6 + 0.8 * pow(abs(cos(atan(p.y, p.x) * 4.0)), 8.0) : 1.0;
	ALBEDO = COLORS[kind] * mix(2.2, 1.5, wide);
	ALPHA = clamp((ring * 0.8 + core) * rays * (1.0 - t) * step(r, 1.0), 0.0, 1.0);
}
