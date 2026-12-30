shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Short ground-level bursts. INSTANCE_CUSTOM = birth time, radius, lifetime, kind (0 missile, 1 fire, 2 leap, 3 arrow).
global uniform float horde_time;
varying float t;
varying float kind;
void vertex() {
	t = (horde_time - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.z;
	kind = INSTANCE_CUSTOM.w;
	VERTEX *= (t < 0.0 || t > 1.0) ? 0.0 : INSTANCE_CUSTOM.y * (0.45 + 0.55 * sqrt(t));
}
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float ring = smoothstep(0.3, 0.0, abs(r - 0.8));
	float core = smoothstep(0.9, 0.0, r) * (1.0 - t);
	vec3 c = vec3(0.3, 0.75, 1.0);
	if (kind > 2.5) { c = vec3(1.0, 0.85, 0.5); }
	else if (kind > 1.5) { c = vec3(0.3, 1.0, 0.25); }
	else if (kind > 0.5) { c = vec3(1.0, 0.42, 0.1); }
	ALBEDO = c * 2.2;
	ALPHA = clamp((ring * 0.8 + core) * (1.0 - t) * step(r, 1.0), 0.0, 1.0);
}
