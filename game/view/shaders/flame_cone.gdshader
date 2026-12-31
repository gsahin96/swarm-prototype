shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Breath of fire on a flat 2x2 plane; +Z is ahead, the mouth is in the middle.
global uniform float horde_time;
instance uniform float evolved = 0.0;
instance uniform float strength = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.x, p.y);
	float n = noise(vec2(a * 6.0, r * 7.0 - horde_time * 11.0)) * 0.6 + noise(vec2(a * 14.0, r * 16.0 - horde_time * 17.0)) * 0.4;
	float inside = smoothstep(0.56, 0.38, abs(a) + (n - 0.5) * 0.25) * smoothstep(1.0, 0.7, r + (n - 0.5) * 0.3);
	vec3 hot = mix(mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.85, 0.35), n * (1.2 - r)), mix(vec3(0.1, 0.35, 1.0), vec3(0.75, 0.95, 1.0), n * (1.2 - r)), evolved);
	ALBEDO = hot * 2.0;
	ALPHA = clamp(inside * (0.35 + n), 0.0, 1.0) * strength;
}
