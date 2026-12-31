shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
global uniform float horde_time;
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float t = horde_time * 0.35;
	float n = noise(at * 0.35 + vec2(t, 0.0)) * 0.6 + noise(at * 1.1 - vec2(t * 1.6, t)) * 0.4;
	float crust = smoothstep(0.42, 0.62, n);
	ALBEDO = mix(vec3(1.7, 0.5, 0.05), vec3(0.16, 0.02, 0.01), crust) + vec3(1.2, 0.9, 0.3) * smoothstep(0.3, 0.2, n);
}
